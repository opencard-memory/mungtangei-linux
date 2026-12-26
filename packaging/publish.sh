#!/usr/bin/env bash
# 뭉탱이 리눅스 APT 저장소 퍼블리시 (dc01: /opt/mungtaengi-apt/publish.sh)
#   pool/ 안의 모든 .deb 를 스캔해 dists/stable 인덱스(Packages/Packages.gz, Release)와
#   GPG 서명(Release.gpg, InRelease)을 한 번에 다시 만든다.
#
# 사용법: sudo /opt/mungtaengi-apt/publish.sh
#   새 .deb 를 /srv/mungtaengi-apt/pool/main/... 에 넣고 이 스크립트만 돌리면 끝.
set -euo pipefail

ROOT="${APT_ROOT:-/srv/mungtaengi-apt}"
DIST="${ROOT}/dists/stable"
GNUPGHOME="${MUNGTAENGI_GNUPGHOME:-/opt/mungtaengi-apt/gnupg}"
export GNUPGHOME
KEY_ID="${MUNGTAENGI_KEY_ID:-apt@opencard.uk}"
SUITE="stable"
CODENAME="stable"
COMPONENT="main"

if [[ $EUID -ne 0 ]]; then
    echo "아이고난! root 권한(sudo)으로 실행해 주십쇼!" >&2
    exit 1
fi
command -v apt-ftparchive >/dev/null || { echo "[!] apt-ftparchive 없음 (apt-get install -y apt-utils)" >&2; exit 1; }
command -v gpg >/dev/null || { echo "[!] gpg 없음" >&2; exit 1; }
[[ -d "${ROOT}/pool" ]] || { echo "[!] 풀 디렉터리 없음: ${ROOT}/pool" >&2; exit 1; }
gpg --list-secret-keys "${KEY_ID}" >/dev/null 2>&1 || { echo "[!] 서명 비밀키 없음: ${KEY_ID} (GNUPGHOME=${GNUPGHOME})" >&2; exit 1; }

cd "${ROOT}"
mkdir -p "${DIST}/main/binary-amd64" "${DIST}/main/binary-all"
TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

echo "[1/5] 공개키 내보내기"
gpg --batch --yes --export "${KEY_ID}" > "${ROOT}/mungtaengi-archive-keyring.gpg"
gpg --batch --yes --armor --export "${KEY_ID}" > "${ROOT}/mungtaengi-archive-keyring.asc"

echo "[2/5] Packages 인덱스 생성 (apt-ftparchive packages pool)"
apt-ftparchive packages pool > "${TMP}/Packages.all"
# binary-amd64: amd64 + all 패키지 모두 (Debian/APT 규칙: arch:all 은 각 arch 인덱스에 포함)
cp "${TMP}/Packages.all" "${DIST}/main/binary-amd64/Packages"
# binary-all: Architecture: all 패키지만
awk 'BEGIN { RS=""; ORS="\n\n" } /(^|\n)Architecture: all(\n|$)/' "${TMP}/Packages.all" > "${DIST}/main/binary-all/Packages"
gzip -9 -n -c "${DIST}/main/binary-amd64/Packages" > "${DIST}/main/binary-amd64/Packages.gz"
gzip -9 -n -c "${DIST}/main/binary-all/Packages" > "${DIST}/main/binary-all/Packages.gz"

echo "[3/5] 구성요소별 Release 생성"
for ARCH in amd64 all; do
    DIR="${DIST}/main/binary-${ARCH}"
    rm -f "${DIR}/Release"
    apt-ftparchive \
        -o APT::FTPArchive::Release::Archive="${SUITE}" \
        -o APT::FTPArchive::Release::Origin="Mungtaengi Linux" \
        -o APT::FTPArchive::Release::Label="Mungtaengi Linux" \
        -o APT::FTPArchive::Release::Suite="${SUITE}" \
        -o APT::FTPArchive::Release::Version="1.0" \
        -o APT::FTPArchive::Release::Component="${COMPONENT}" \
        -o APT::FTPArchive::Release::Architecture="${ARCH}" \
        release "dists/stable/main/binary-${ARCH}" > "${TMP}/Release.binary-${ARCH}"
    mv "${TMP}/Release.binary-${ARCH}" "${DIR}/Release"
    chmod 644 "${DIR}/Release"
done

echo "[4/5] 최상위 Release + GPG 서명 (Release.gpg · InRelease)"
rm -f "${DIST}/Release" "${DIST}/Release.gpg" "${DIST}/InRelease"
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin="Mungtaengi Linux" \
    -o APT::FTPArchive::Release::Label="Mungtaengi Linux" \
    -o APT::FTPArchive::Release::Suite="${SUITE}" \
    -o APT::FTPArchive::Release::Codename="${CODENAME}" \
    -o APT::FTPArchive::Release::Version="1.0" \
    -o APT::FTPArchive::Release::Architectures="amd64" \
    -o APT::FTPArchive::Release::Components="${COMPONENT}" \
    -o APT::FTPArchive::Release::Description="Mungtaengi Linux official APT repository (뭉탱이 리눅스 공식 APT 저장소)" \
    release dists/stable > "${TMP}/Release.top"
mv "${TMP}/Release.top" "${DIST}/Release"

gpg --batch --yes --pinentry-mode loopback --passphrase '' \
    --digest-algo SHA512 -u "${KEY_ID}" \
    --clearsign -o "${DIST}/InRelease" "${DIST}/Release"
gpg --batch --yes --pinentry-mode loopback --passphrase '' \
    --digest-algo SHA512 -u "${KEY_ID}" \
    --armor --detach-sign -o "${DIST}/Release.gpg" "${DIST}/Release"

echo "[5/5] 권한 정리 및 자체 검증"
chmod -R a+rX "${ROOT}"
chmod 644 "${DIST}/Release" "${DIST}/Release.gpg" "${DIST}/InRelease" \
          "${DIST}/main/binary-"*"/Packages" "${DIST}/main/binary-"*"/Packages.gz" \
          "${DIST}/main/binary-"*"/Release"
if gpgv --keyring "${ROOT}/mungtaengi-archive-keyring.gpg" "${DIST}/InRelease" >/dev/null 2>&1; then
    VERIFY="OK"
else
    VERIFY="FAILED"
    echo "[!] gpgv 자체 검증 실패!" >&2
    exit 1
fi

COUNT="$(grep -c '^Package: ' "${DIST}/main/binary-amd64/Packages" || true)"
echo "=========================================="
echo " 뭉탱이 APT 저장소 퍼블리시 완료 — 오옹 나이스!"
echo "   저장소 : ${ROOT}"
echo "   Suite  : ${SUITE} · Components: ${COMPONENT} · Architectures: amd64"
echo "   패키지 : ${COUNT}개"
echo "   서명   : $(gpg --batch --list-keys --with-colons "${KEY_ID}" | awk -F: '/^fpr:/{print $10; exit}') (gpgv ${VERIFY})"
echo "   산출물 : dists/${SUITE}/{InRelease,Release,Release.gpg}, main/binary-{amd64,all}/{Packages,Packages.gz,Release}"
grep '^Package: ' "${DIST}/main/binary-amd64/Packages" | sed 's/^Package: /   - /' || true
echo "=========================================="
