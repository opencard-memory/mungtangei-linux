#!/bin/sh
# 뭉탱이 리눅스 공식 APT 저장소 한 줄 설치 스크립트
#   sudo sh -c "$(curl -fsSL https://apt.opencard.uk/install.sh)"
# 또는
#   curl -fsSL https://apt.opencard.uk/install.sh | sudo bash
#
# 하는 일: GPG 공개키 설치 → DEB822 소스 등록 → apt update → mungtaengi-updater 설치
set -eu

REPO_URL="${MUNGTAENGI_APT_URL:-https://apt.opencard.uk}"
KEY_URL="${REPO_URL}/mungtaengi-archive-keyring.gpg"
KEYRING_PATH="/usr/share/keyrings/mungtaengi-archive-keyring.gpg"
SOURCES_PATH="/etc/apt/sources.list.d/mungtaengi.sources"
PACKAGES="${MUNGTAENGI_PACKAGES:-mungtaengi-archive-keyring mungtaengi-release mungtaengi-updater}"

say() { printf '%s\n' "$*"; }

if [ "$(id -u)" -ne 0 ]; then
    say "아이고난! root 권한이 필요합니다. 이렇게 실행해 주십쇼:"
    say "  sudo sh -c \"\$(curl -fsSL ${REPO_URL}/install.sh)\""
    exit 1
fi

if command -v curl >/dev/null 2>&1; then
    fetch() { curl -fsSL --retry 3 --connect-timeout 15 "$1" -o "$2"; }
elif command -v wget >/dev/null 2>&1; then
    fetch() { wget -q -O "$2" "$1"; }
else
    say "[!] curl 또는 wget 이 필요합니다. (apt-get install -y curl)"
    exit 1
fi

if [ ! -r /etc/os-release ]; then
    say "[!] /etc/os-release 가 없습니다 — Debian 계열 배포판이어야 합니다."
    exit 1
fi
. /etc/os-release
say "[뭉탱이 APT] ${PRETTY_NAME:-unknown} 에서 저장소를 연결합니다…"

TMP="$(mktemp -d)"
trap 'rm -rf "${TMP}"' EXIT

say "[1/4] GPG 공개키 내려받기: ${KEY_URL}"
fetch "${KEY_URL}" "${TMP}/keyring.gpg"
if [ ! -s "${TMP}/keyring.gpg" ]; then
    say "[!] 공개키를 받지 못했습니다 (빈 파일)."
    exit 1
fi
install -d -m 755 /usr/share/keyrings
install -m 644 "${TMP}/keyring.gpg" "${KEYRING_PATH}"

say "[2/4] 소스 등록: ${SOURCES_PATH} (DEB822, Signed-By=${KEYRING_PATH})"
install -d -m 755 /etc/apt/sources.list.d
cat > "${SOURCES_PATH}" <<EOF
Types: deb
URIs: ${REPO_URL}
Suites: stable
Components: main
Architectures: amd64
Signed-By: ${KEYRING_PATH}
EOF
chmod 644 "${SOURCES_PATH}"

say "[3/4] apt-get update (뭉탱이 저장소 서명 검증)"
apt-get update \
    -o Dir::Etc::sourcelist="${SOURCES_PATH}" \
    -o Dir::Etc::sourceparts="-" \
    -o APT::Get::List-Cleanup="0"

say "[4/4] 패키지 설치: ${PACKAGES}"
# shellcheck disable=SC2086
apt-get install -y --no-install-recommends ${PACKAGES}

say ""
say "오옹 나이스! 뭉탱이 리눅스 저장소(${REPO_URL})가 연결됐습니다. 정품 맞아~"
say "  · 앱 메뉴 > 시스템 > 뭉탱이 업데이터  (또는 터미널에서 mungtaengi-updater)"
say "  · 수동 업데이트: sudo apt update && sudo apt upgrade"
