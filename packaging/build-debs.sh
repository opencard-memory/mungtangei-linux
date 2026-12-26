#!/usr/bin/env bash
# 뭉탱이 리눅스 APT 저장소(apt.opencard.uk)용 .deb 3종 빌드
#   mungtaengi-archive-keyring · mungtaengi-release · mungtaengi-updater
#
# 사용법 (dc01 등 dpkg-deb 가 있는 Debian/Ubuntu 호스트에서 root 로):
#   sudo ./packaging/build-debs.sh
# 환경변수: POOL_DIR (기본 /srv/mungtaengi-apt/pool/main), BUILD_DIR, 버전 3종
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
ASSETS="${REPO_ROOT}/assets/apt"

KEYRING_VERSION="${KEYRING_VERSION:-2026.12.27}"
RELEASE_VERSION="${RELEASE_VERSION:-1.0}"
UPDATER_VERSION="${UPDATER_VERSION:-1.0.0}"

POOL_DIR="${POOL_DIR:-/srv/mungtaengi-apt/pool/main}"
BUILD_DIR="${BUILD_DIR:-/opt/mungtaengi-apt/build}"
MAINTAINER="Mungtaengi Linux Archive <apt@opencard.uk>"
HOMEPAGE="https://apt.opencard.uk/"
KEY_FPR="${MUNGTAENGI_KEY_FPR:-18F1D7859B5F2D3276045394AC11CBFA485040E0}"

if [[ $EUID -ne 0 ]]; then
    echo "아이고난! root 권한(sudo)으로 실행해 주십쇼!" >&2
    exit 1
fi
for f in mungtaengi-archive-keyring.gpg mungtaengi-archive-keyring.asc mungtaengi.sources \
         mungtaengi-updater apply-updates.sh mungtaengi-updater.desktop mungtaengi-updater.svg; do
    [[ -f "${ASSETS}/${f}" ]] || { echo "[!] 누락: ${ASSETS}/${f}" >&2; exit 1; }
done

WORK="${BUILD_DIR}"
rm -rf "${WORK}"
mkdir -p "${WORK}"

copyright_text() {
    local pkg="$1"
    cat <<EOF
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: ${pkg}
Upstream-Contact: Mungtaengi Linux Archive <apt@opencard.uk>
Source: ${HOMEPAGE}

Files: *
Copyright: 2026 Mungtaengi Linux Project (이지훈)
License: MIT
 Permission is hereby granted, free of charge, to any person obtaining a copy
 of this software and associated documentation files (the "Software"), to deal
 in the Software without restriction, including without limitation the rights
 to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 copies of the Software, and to permit persons to whom the Software is
 furnished to do so, subject to the following conditions:
 .
 The above copyright notice and this permission notice shall be included in
 all copies or substantial portions of the Software.
 .
 THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 THE SOFTWARE.
EOF
}

installed_size() {
    local dir="$1"
    local kb
    kb="$(du -sk --exclude=DEBIAN "${dir}" | awk '{print $1}')"
    echo "${kb}"
}

finalize() {
    local pkg="$1"
    local staging="$2"
    local outdir="$3"
    local debname="$4"
    mkdir -p "${outdir}"
    chmod 755 "${staging}" "${staging}/DEBIAN"
    chmod 644 "${staging}/DEBIAN/control"
    # DEBIAN 스크립트 퍼미션 정리
    for s in preinst postinst prerm postrm; do
        [[ -f "${staging}/DEBIAN/${s}" ]] && chmod 755 "${staging}/DEBIAN/${s}"
    done
    dpkg-deb --root-owner-group -Zxz --build "${staging}" "${outdir}/${debname}" >/dev/null
    echo "[deb] ${outdir}/${debname} ($(stat -c%s "${outdir}/${debname}") B)"
}

# ---------------------------------------------------------------------------
# 1) mungtaengi-archive-keyring
# ---------------------------------------------------------------------------
build_keyring() {
    local pkg="mungtaengi-archive-keyring"
    local dir="${WORK}/${pkg}"
    local outdir="${POOL_DIR}/m/${pkg}"
    mkdir -p "${dir}/DEBIAN" "${dir}/usr/share/keyrings" \
             "${dir}/etc/apt/sources.list.d" \
             "${dir}/usr/share/doc/${pkg}"
    install -m 644 "${ASSETS}/mungtaengi-archive-keyring.gpg" "${dir}/usr/share/keyrings/mungtaengi-archive-keyring.gpg"
    install -m 644 "${ASSETS}/mungtaengi-archive-keyring.asc" "${dir}/usr/share/keyrings/mungtaengi-archive-keyring.asc"
    install -m 644 "${ASSETS}/mungtaengi.sources" "${dir}/etc/apt/sources.list.d/mungtaengi.sources"
    copyright_text "${pkg}" > "${dir}/usr/share/doc/${pkg}/copyright"
    cat > "${dir}/usr/share/doc/${pkg}/README" <<EOF
뭉탱이 리눅스 공식 APT 저장소 (https://apt.opencard.uk) 서명 공개키

  키 지문: ${KEY_FPR}
  이름    : Mungtaengi Linux Archive Signing Key <apt@opencard.uk>
  키링    : /usr/share/keyrings/mungtaengi-archive-keyring.gpg
  소스    : /etc/apt/sources.list.d/mungtaengi.sources (DEB822, Signed-By 지정)
EOF
    cat > "${dir}/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ]; then
    chmod 644 /usr/share/keyrings/mungtaengi-archive-keyring.gpg /usr/share/keyrings/mungtaengi-archive-keyring.asc 2>/dev/null || true
    chmod 644 /etc/apt/sources.list.d/mungtaengi.sources 2>/dev/null || true
fi
exit 0
EOF
    cat > "${dir}/DEBIAN/control" <<EOF
Package: ${pkg}
Version: ${KEYRING_VERSION}
Architecture: all
Maintainer: ${MAINTAINER}
Installed-Size: $(installed_size "${dir}")
Section: misc
Priority: optional
Homepage: ${HOMEPAGE}
Description: Mungtaengi Linux APT archive signing key and repository config
 뭉탱이 리눅스 공식 APT 저장소(https://apt.opencard.uk)의 GPG 서명 공개키와
 DEB822 소스 설정(/etc/apt/sources.list.d/mungtaengi.sources)을 설치합니다.
 .
 키: Mungtaengi Linux Archive Signing Key <apt@opencard.uk>
 지문: ${KEY_FPR}
EOF
    finalize "${pkg}" "${dir}" "${outdir}" "${pkg}_${KEYRING_VERSION}_all.deb"
}

# ---------------------------------------------------------------------------
# 2) mungtaengi-release (버전 메타 패키지)
# ---------------------------------------------------------------------------
build_release() {
    local pkg="mungtaengi-release"
    local dir="${WORK}/${pkg}"
    local outdir="${POOL_DIR}/m/${pkg}"
    mkdir -p "${dir}/DEBIAN" "${dir}/etc" "${dir}/usr/share/doc/${pkg}"
    cat > "${dir}/etc/mungtaengi-release" <<EOF
MUNGTAENGI_NAME="뭉탱이 리눅스"
MUNGTAENGI_ID=mungtaengi
MUNGTAENGI_VERSION_ID=1.0
MUNGTAENGI_VERSION="1.0 (Yuringesung)"
MUNGTAENGI_CODENAME=yuringesung
MUNGTAENGI_APT_URL="https://apt.opencard.uk"
MUNGTAENGI_APT_SUITE=stable
MUNGTAENGI_ARCHIVE_KEY=${KEY_FPR}
EOF
    copyright_text "${pkg}" > "${dir}/usr/share/doc/${pkg}/copyright"
    cat > "${dir}/usr/share/doc/${pkg}/README" <<EOF
mungtaengi-release ${RELEASE_VERSION} — 뭉탱이 리눅스 버전 메타 패키지

뭉탱이 리눅스 릴리즈 메타 정보(/etc/mungtaengi-release)를 설치하고
공식 APT 저장소 키링(mungtaengi-archive-keyring)과 업데이터(mungtaengi-updater)를
함께 끌어옵니다.
EOF
    cat > "${dir}/DEBIAN/control" <<EOF
Package: ${pkg}
Version: ${RELEASE_VERSION}
Architecture: all
Maintainer: ${MAINTAINER}
Installed-Size: $(installed_size "${dir}")
Section: metapackages
Priority: optional
Homepage: ${HOMEPAGE}
Depends: mungtaengi-archive-keyring (>= ${KEYRING_VERSION}), mungtaengi-updater (>= ${UPDATER_VERSION})
Description: Mungtaengi Linux release metapackage
 뭉탱이 리눅스 릴리즈 메타 패키지입니다. 버전 정보(/etc/mungtaengi-release)를
 설치하고 공식 APT 저장소 키링과 뭉탱이 업데이터를 함께 설치합니다.
 .
  VERSION="1.0 (Yuringesung)" · Suite=stable · https://apt.opencard.uk
EOF
    finalize "${pkg}" "${dir}" "${outdir}" "${pkg}_${RELEASE_VERSION}_all.deb"
}

# ---------------------------------------------------------------------------
# 3) mungtaengi-updater (케인 밈 컨셉 GUI 업데이터)
# ---------------------------------------------------------------------------
build_updater() {
    local pkg="mungtaengi-updater"
    local dir="${WORK}/${pkg}"
    local outdir="${POOL_DIR}/m/${pkg}"
    mkdir -p "${dir}/DEBIAN" "${dir}/usr/bin" "${dir}/usr/lib/mungtaengi-updater" \
             "${dir}/usr/share/applications" \
             "${dir}/usr/share/icons/hicolor/scalable/apps" \
             "${dir}/usr/share/doc/${pkg}"
    install -m 755 "${ASSETS}/mungtaengi-updater" "${dir}/usr/bin/mungtaengi-updater"
    install -m 755 "${ASSETS}/apply-updates.sh" "${dir}/usr/lib/mungtaengi-updater/apply-updates.sh"
    install -m 644 "${ASSETS}/mungtaengi-updater.desktop" "${dir}/usr/share/applications/mungtaengi-updater.desktop"
    install -m 644 "${ASSETS}/mungtaengi-updater.svg" "${dir}/usr/share/icons/hicolor/scalable/apps/mungtaengi-updater.svg"
    copyright_text "${pkg}" > "${dir}/usr/share/doc/${pkg}/copyright"
    cat > "${dir}/usr/share/doc/${pkg}/README" <<EOF
뭉탱이 업데이터 (mungtaengi-updater ${UPDATER_VERSION})

케인 밈 컨셉의 뭉탱이 리눅스 공식 업데이트 GUI.
  실행    : 앱 메뉴 > 시스템 > 뭉탱이 업데이터  (또는 터미널에서 mungtaengi-updater)
  확인만  : mungtaengi-updater --check
  하는 일 : apt.opencard.uk(stable) 패키지 변경사항 확인 → pkexec 로
            apt-get update && apt-get upgrade 실행 · 진행 로그 표시
  저장소  : https://apt.opencard.uk/dists/stable/InRelease (PGP 서명 검증)
EOF
    cat > "${dir}/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ]; then
    chmod 755 /usr/bin/mungtaengi-updater /usr/lib/mungtaengi-updater/apply-updates.sh 2>/dev/null || true
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database -q /usr/share/applications || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
    fi
fi
exit 0
EOF
    cp "${dir}/DEBIAN/postinst" "${dir}/DEBIAN/postrm"
    cat > "${dir}/DEBIAN/control" <<EOF
Package: ${pkg}
Version: ${UPDATER_VERSION}
Architecture: all
Maintainer: ${MAINTAINER}
Installed-Size: $(installed_size "${dir}")
Section: admin
Priority: optional
Homepage: ${HOMEPAGE}
Depends: python3 (>= 3.9), python3-tk, apt, pkexec | policykit-1
Recommends: polkitd
Description: Mungtaengi Updater — 뭉탱이 리눅스 공식 업데이트 GUI
 케인 밈 컨셉의 뭉탱이 리눅스 업데이트 관리자입니다.
 apt.opencard.uk 저장소의 패키지 변경사항을 확인하고, pkexec 권한으로
 apt-get update && apt-get upgrade 를 실행하며 진행 로그를 보여 줍니다.
 .
  · 앱 메뉴 > 시스템 > 뭉탱이 업데이터
  · Python3 + Tkinter(데비안 XFCE 기본 의존성) · 추가 런타임 의존성 없음
EOF
    finalize "${pkg}" "${dir}" "${outdir}" "${pkg}_${UPDATER_VERSION}_all.deb"
}

build_keyring
build_updater
build_release

echo "[done] .deb 3종 빌드 완료 → ${POOL_DIR}"
find "${POOL_DIR}" -name '*.deb' -printf '  %p\n' | sort
