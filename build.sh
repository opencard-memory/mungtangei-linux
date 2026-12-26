#!/usr/bin/env bash
set -euo pipefail

if [[ $EUID -ne 0 ]]; then
   echo "아이고난! root 권한(sudo)으로 실행해주십쇼!"
   exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${SCRIPT_DIR}/mungtaengi-build"
CHROOT_DIR="${WORK_DIR}/chroot"
ISO_DIR="${WORK_DIR}/iso"
OUTPUT_ISO="${SCRIPT_DIR}/mungtaengi-linux-amd64.iso"

cleanup() {
    echo "[*] chroot 마운트 해제 중..."
    umount -lf "${CHROOT_DIR}/dev/pts" 2>/dev/null || true
    umount -lf "${CHROOT_DIR}/dev" 2>/dev/null || true
    umount -lf "${CHROOT_DIR}/proc" 2>/dev/null || true
    umount -lf "${CHROOT_DIR}/sys" 2>/dev/null || true
    umount -lf "${CHROOT_DIR}/run" 2>/dev/null || true
}
trap cleanup EXIT
trap 'echo "[!] 중단(INT) 신호 수신"; cleanup; exit 130' INT
trap 'echo "[!] 종료(TERM) 신호 수신"; cleanup; exit 143' TERM

echo "=========================================="
echo "   뭉탱이 리눅스 (Mungtaengi Linux) 빌드"
echo "=========================================="

echo "[1/6] 호스트 빌드 도구 확인 중..."
DEPS=(debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin grub-common mtools dosfstools)
apt-get update -qq
apt-get install -y --no-install-recommends "${DEPS[@]}"

echo "[2/6] Debian 13 (trixie, amd64) 베이스 시스템 다운로드 중..."
rm -rf "${WORK_DIR}"
mkdir -p "${CHROOT_DIR}" "${ISO_DIR}/live" "${ISO_DIR}/boot/grub"

debootstrap --arch=amd64 --variant=minbase trixie "${CHROOT_DIR}" http://deb.debian.org/debian/

echo "[3/6] chroot 환경 준비 및 스크립트 복사 중..."
cp "${SCRIPT_DIR}/chroot-setup.sh" "${CHROOT_DIR}/tmp/chroot-setup.sh"
chmod +x "${CHROOT_DIR}/tmp/chroot-setup.sh"

mkdir -p "${CHROOT_DIR}/tmp/assets"
if [[ -d "${SCRIPT_DIR}/assets" ]]; then
    cp -r "${SCRIPT_DIR}/assets/"* "${CHROOT_DIR}/tmp/assets/" 2>/dev/null || true
fi

mount --bind /dev "${CHROOT_DIR}/dev"
mount --bind /dev/pts "${CHROOT_DIR}/dev/pts"
mount -t proc proc "${CHROOT_DIR}/proc"
mount -t sysfs sysfs "${CHROOT_DIR}/sys"
mount -t tmpfs tmpfs "${CHROOT_DIR}/run"

cp /etc/resolv.conf "${CHROOT_DIR}/etc/resolv.conf"

echo "[4/6] chroot 내부 설정 실행 중..."
chroot "${CHROOT_DIR}" /usr/bin/env -i \
    HOME=/root \
    TERM="${TERM:-xterm}" \
    PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    DEBIAN_FRONTEND=noninteractive \
    /bin/bash /tmp/chroot-setup.sh

rm -rf "${CHROOT_DIR}/tmp/chroot-setup.sh" "${CHROOT_DIR}/tmp/assets"
cleanup

echo "[5/6] 커널 복사 및 filesystem.squashfs 압축 중..."
KERNEL_IMG="$(ls -1 "${CHROOT_DIR}"/boot/vmlinuz-* 2>/dev/null | sort -V | tail -n1 || true)"
INITRD_IMG="$(ls -1 "${CHROOT_DIR}"/boot/initrd.img-* 2>/dev/null | sort -V | tail -n1 || true)"
if [[ -z "${KERNEL_IMG}" || -z "${INITRD_IMG}" ]]; then
    echo "[!] chroot /boot 에서 커널 또는 initrd를 찾지 못했습니다."
    exit 1
fi
cp "${KERNEL_IMG}" "${ISO_DIR}/live/vmlinuz"
cp "${INITRD_IMG}" "${ISO_DIR}/live/initrd"

mksquashfs "${CHROOT_DIR}" "${ISO_DIR}/live/filesystem.squashfs" \
    -noappend -no-xattrs -comp xz -b 1M -Xbcj x86 -Xdict-size 100% \
    -e boot

echo "[6/6] 부팅 가능한 ISO 생성 중..."
GRUB_ENTRIES="$(mktemp)"
cat << 'GRUB_EOF' > "${GRUB_ENTRIES}"
menuentry "Mungtaengi Linux Live (뭉탱이로 있다가 유링게슝 아니그냥~)" {
    linux /live/vmlinuz boot=live components quiet splash locales=ko_KR.UTF-8 timezone=Asia/Seoul
    initrd /live/initrd
}

menuentry "Omega Kane Mode (오메가 케인 각성 모드 - 성능 우선)" {
    linux /live/vmlinuz boot=live components quiet splash processor.max_cstate=1 idle=poll locales=ko_KR.UTF-8 timezone=Asia/Seoul
    initrd /live/initrd
}

menuentry "Safe Mode (할아방탱이 보호 모드 - nomodeset)" {
    linux /live/vmlinuz boot=live components nomodeset
    initrd /live/initrd
}

menuentry "Diagnostic Mode (잠시 소란이 있었어요 - 점검 모드)" {
    linux /live/vmlinuz boot=live components systemd.unit=rescue.target
    initrd /live/initrd
}
GRUB_EOF

# GRUB 메뉴용 한글 폰트 생성 (chroot의 Noto Sans CJK KR에서 메뉴에 쓰인 글자만 추출)
KO_FONT_LOAD=""
FONT_SRC="$(ls -1 "${CHROOT_DIR}"/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc 2>/dev/null | head -n1 || true)"
if [[ -n "${FONT_SRC}" ]] && command -v grub-mkfont >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    mkdir -p "${ISO_DIR}/boot/grub/fonts"
    FONT_RANGES="$(python3 - "${GRUB_ENTRIES}" << 'PY_EOF'
import sys
text = open(sys.argv[1], encoding="utf-8").read()
cps = sorted(set(ord(c) for c in text if ord(c) > 0x7e))
ranges = ["0x20-0x7e"]
start = prev = None
for cp in cps:
    if prev is not None and cp == prev + 1:
        prev = cp
        continue
    if start is not None:
        ranges.append(f"0x{start:04x}-0x{prev:04x}")
    start = prev = cp
if start is not None:
    ranges.append(f"0x{start:04x}-0x{prev:04x}")
print(",".join(ranges))
PY_EOF
)"
    if grub-mkfont -s 20 -i 1 -n "Mungtaengi KR" -r "${FONT_RANGES}" \
        -o "${ISO_DIR}/boot/grub/fonts/mungtaengi-ko.pf2" "${FONT_SRC}"; then
        KO_FONT_LOAD="/boot/grub/fonts/mungtaengi-ko.pf2"
    else
        echo "[!] GRUB 한글 폰트 생성 실패 - 영문/기본 폰트로 진행합니다."
    fi
fi

SPLASH_LOAD=""
if [[ -f "${SCRIPT_DIR}/assets/boot-splash.png" ]]; then
    cp "${SCRIPT_DIR}/assets/boot-splash.png" "${ISO_DIR}/boot/grub/splash.png"
    SPLASH_LOAD="/boot/grub/splash.png"
fi

# 그래픽 GRUB 메뉴(gfxterm) 설정 + 메뉴 엔트리
{
    echo 'insmod all_video'
    echo 'insmod png'
    echo 'insmod gfxterm'
    # gfxmode=auto 만 쓰면 일부 펌웨어/QEMU 에서 텍스트 모드로 남으므로 명시 모드를 먼저 나열한다
    # (gfxpayload=keep 는 BIOS 부팅 시 efifb 오탐으로 커널이 멈출 수 있어 넣지 않는다)
    echo 'set gfxmode=1024x768x32,800x600x32,auto'
    echo 'loadfont /boot/grub/fonts/unicode.pf2'
    if [[ -n "${KO_FONT_LOAD}" ]]; then
        echo "loadfont ${KO_FONT_LOAD}"
    fi
    echo 'terminal_output gfxterm'
    if [[ -n "${SPLASH_LOAD}" ]]; then
        echo "background_image ${SPLASH_LOAD}"
    fi
    # 뭉탱이 팔레트: 선택 하이라이트 = 연보라(#C8B6E2 계열 light-magenta), 기본 글자 = light-gray/black
    echo 'set color_normal=light-gray/black'
    echo 'set menu_color_normal=light-gray/black'
    echo 'set menu_color_highlight=black/light-magenta'
    echo 'set default="0"'
    echo 'set timeout=5'
    echo
    cat "${GRUB_ENTRIES}"
} > "${ISO_DIR}/boot/grub/grub.cfg"
rm -f "${GRUB_ENTRIES}"

grub-mkrescue -o "${OUTPUT_ISO}" "${ISO_DIR}" -- -volid "MUNGTAENGI"

echo "=========================================="
echo " 🎉 오옹 나이스! 빌드 성공!"
echo " 최종 ISO: ${OUTPUT_ISO}"
echo "=========================================="
