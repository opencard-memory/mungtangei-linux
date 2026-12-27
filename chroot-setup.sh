#!/usr/bin/env bash
set -euo pipefail

echo "[*] 빌드용 Debian 13(trixie) 공식 apt 저장소 설정"
# ISO 빌드 중에는 Debian 직접 다운로드: 중계 서버 장애나 대용량 빌드 트래픽에 의존하지 않는다.
cat << 'APT_EOF' > /etc/apt/sources.list
deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://deb.debian.org/debian/ trixie main contrib non-free non-free-firmware
deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware
deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] http://deb.debian.org/debian/ trixie-updates main contrib non-free non-free-firmware
APT_EOF

apt-get update

echo "[*] 커널 및 라이브 부팅 필수 패키지 설치"
apt-get install -y --no-install-recommends \
    ca-certificates \
    linux-image-amd64 \
    live-boot \
    plymouth \
    systemd-sysv \
    network-manager \
    sudo \
    locales \
    tzdata \
    libglib2.0-bin

echo "[*] XFCE4 데스크톱 및 뭉탱이 기본 앱 설치"
apt-get install -y --no-install-recommends \
    xorg \
    xfce4 \
    xfce4-terminal \
    xfce4-goodies \
    xfce4-notifyd \
    lightdm \
    lightdm-gtk-greeter \
    dbus-x11 \
    pkexec \
    polkitd \
    mate-polkit \
    pipewire-audio \
    wireplumber \
    pavucontrol \
    pulseaudio-utils \
    libcanberra-gtk3-module \
    libcanberra-pulse \
    libnotify-bin \
    elementary-xfce-icon-theme \
    librsvg2-common \
    gnome-themes-extra \
    network-manager-gnome \
    firefox-esr \
    vlc \
    btop \
    mousepad \
    retroarch \
    klavaro \
    tuxtype \
    typespeed \
    vim \
    curl \
    git \
    wget \
    fastfetch \
    fonts-noto-cjk \
    fcitx5 \
    fcitx5-hangul \
    fcitx5-config-qt \
    sox \
    libsox-fmt-all \
    wine \
    wine64 \
    obs-studio \
    obs-plugins \
    xcape \
    gvfs \
    xfce4-screensaver

echo "[*] Firefox 아이콘 별칭(firefox.png) 준비 (패널 트레이·런처 아이콘 누락 방지)"
# firefox-esr 패키지는 hicolor 에 firefox-esr.png 만 두는데, Firefox 의 StatusNotifier(트레이) 아이콘 이름은 firefox 다.
for sz in 16x16 22x22 24x24 32x32 48x48 64x64 128x128; do
    src="/usr/share/icons/hicolor/${sz}/apps/firefox-esr.png"
    dst="/usr/share/icons/hicolor/${sz}/apps/firefox.png"
    if [[ -f "$src" && ! -e "$dst" ]]; then
        ln -sf firefox-esr.png "$dst"
    fi
done
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi

echo "[*] 로케일(한국어·영어·일본어) 및 타임존(Asia/Seoul) 설정"
# OOBE에서 고를 수 있는 로케일을 모두 생성해 둔다 (ko_KR.UTF-8 / en_US.UTF-8 / ja_JP.UTF-8)
for LOC in ko_KR.UTF-8 en_US.UTF-8 ja_JP.UTF-8; do
    if grep -qE "^#[[:space:]]*${LOC}[[:space:]]" /etc/locale.gen; then
        sed -i -E "s/^#[[:space:]]*(${LOC}[[:space:]].*)$/\\1/" /etc/locale.gen
    elif ! grep -qE "^${LOC}[[:space:]]" /etc/locale.gen; then
        echo "${LOC} UTF-8" >> /etc/locale.gen
    fi
done
locale-gen
update-locale LANG=ko_KR.UTF-8
ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime
echo "Asia/Seoul" > /etc/timezone

echo "[*] 한글 입력기(fcitx5) 환경변수 설정 (GUI 앱에도 적용되도록 /etc/environment)"
cat << 'ENV_EOF' > /etc/environment
GTK_IM_MODULE=fcitx
QT_IM_MODULE=fcitx
XMODIFIERS=@im=fcitx
SDL_IM_MODULE=fcitx
GTK_MODULES=canberra-gtk-module
ENV_EOF

echo "[*] OS 이름 및 호스트네임 설정"
echo "eunpyeong-mungtaengi" > /etc/hostname
cat << 'HOSTS_EOF' > /etc/hosts
127.0.0.1       localhost
127.0.1.1       eunpyeong-mungtaengi
::1             localhost ip6-localhost ip6-loopback
HOSTS_EOF

cat << 'OS_EOF' > /etc/os-release
PRETTY_NAME="Mungtaengi Linux (뭉탱이 리눅스)"
NAME="Mungtaengi Linux"
VERSION_ID="1.0"
VERSION="1.0 (Yuringesung)"
VERSION_CODENAME=yuringesung
ID=mungtaengi
ID_LIKE=debian
HOME_URL="https://mungtaengi.local"
LOGO=mungtaengi
OS_EOF

echo "[*] 기본 라이브 유저(kane / 비번: kane) 및 기본 폴더 생성"
useradd -m -c "케인인님" -s /bin/bash -G sudo,audio,video,netdev,plugdev kane || true
echo "kane:kane" | chpasswd
echo "root:kane" | chpasswd
mkdir -p /home/kane/방음부스 /home/kane/겨울배창고 /home/kane/오락실
chown -R kane:kane /home/kane

echo "[*] fcitx5 한글 입력기 자동 시작 및 기본 입력 방식(한글) 설정"
mkdir -p /etc/xdg/autostart
cat << 'FCITX_EOF' > /etc/xdg/autostart/org.fcitx.Fcitx5.desktop
[Desktop Entry]
Type=Application
Name=Fcitx 5
Comment=한글 입력기 자동 시작
Exec=/usr/bin/fcitx5 -d
Icon=fcitx
Terminal=false
NoDisplay=true
X-GNOME-Autostart-Phase=Applications
FCITX_EOF
mkdir -p /home/kane/.config/fcitx5 /etc/skel/.config/fcitx5
cat << 'FCITX_PROFILE_EOF' > /home/kane/.config/fcitx5/profile
[Groups/0]
Name=Default
Default Layout=us
DefaultIM=hangul

[Groups/0/Items/0]
Name=keyboard-us
Layout=

[Groups/0/Items/1]
Name=hangul
Layout=

[GroupOrder]
0=Default
FCITX_PROFILE_EOF
cp /home/kane/.config/fcitx5/profile /etc/skel/.config/fcitx5/profile

echo "[*] XFCE polkit 인증 에이전트(mate-polkit) 자동 시작 보강"
# Debian trixie 의 xfce4 는 GUI polkit 인증 에이전트를 기본으로 띄우지 않는다.
#   · lxpolkit.desktop 은 NotShowIn=...;XFCE;... 라 XFCE 에서 안 뜬다
#   · ukui-polkit 는 OnlyShowIn=UKUI;MATE 라 XFCE 에서 안 뜬다
#   · mate-polkit 의 polkit-mate-authentication-agent-1.desktop 은 NotShowIn=GNOME;KDE; 라 XFCE 에서 뜬다
# 패키지 자동시작이 어떤 이유로든 건너뛰어져도 확실히 뜨도록 보강 래퍼를 하나 더 둔다.
# (pkexec·업데이터·설정 앱 등 모든 GUI 관리자 인증이 이 에이전트를 사용한다)
cat << 'POLKIT_BIN_EOF' > /usr/local/bin/mungtaengi-polkit-agent
#!/bin/sh
# XFCE 세션에 polkit GUI 인증 에이전트가 떠 있는지 확인하고, 없으면 띄운다.
AGENTS="polkit-mate-authentication-agent-1|polkit-gnome-authentication-agent-1|polkit-kde-authentication-agent-1|lxpolkit|xfce-polkit|polkit-ukui-authentication-agent-1|hyprpolkitagent"
for _ in 1 2 3 4 5 6; do
    if pgrep -f "$AGENTS" >/dev/null 2>&1; then
        exit 0
    fi
    sleep 0.5
done
for bin in \
    /usr/libexec/polkit-mate-authentication-agent-1 \
    /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 \
    /usr/lib/x86_64-linux-gnu/libexec/polkit-gnome-authentication-agent-1 \
    /usr/bin/lxpolkit \
    /usr/bin/xfce-polkit; do
    if [ -x "$bin" ]; then
        exec "$bin"
    fi
done
exit 0
POLKIT_BIN_EOF
chmod +x /usr/local/bin/mungtaengi-polkit-agent
cat << 'POLKIT_AUTO_EOF' > /etc/xdg/autostart/mungtaengi-polkit-agent.desktop
[Desktop Entry]
Type=Application
Name=Mungtaengi Polkit Agent Guard
Comment=XFCE 세션에서 polkit 관리자 인증 에이전트(polkit)가 항상 떠 있도록 보장
Exec=/usr/local/bin/mungtaengi-polkit-agent
Hidden=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
POLKIT_AUTO_EOF

echo "[*] sudo 커스텀"
cat << 'SUDO_EOF' > /etc/sudoers.d/mungtaengi
Defaults badpass_message="죄송합니다! 다시 한 번만 봐주십쇼!"
kane ALL=(root) NOPASSWD: /usr/local/bin/mungtaengi-set-region
kane ALL=(root) NOPASSWD: /usr/local/bin/mungtaengi-set-locale
SUDO_EOF
chmod 440 /etc/sudoers.d/mungtaengi

echo "[*] 지역(타임존) 적용 헬퍼 (OOBE에서 사용)"
cat << 'REGION_EOF' > /usr/local/bin/mungtaengi-set-region
#!/usr/bin/env bash
# 사용법: mungtaengi-set-region <지역 이름>
# 성공하면 0, 실패하면 0 이 아닌 코드로 종료한다 (OOBE가 반환 코드를 확인함)
set -euo pipefail
region="${1:-}"
case "${region}" in
    *일본*|*日本*|*Japan*|*Tokyo*|Asia/Tokyo) TZ_NAME="Asia/Tokyo" ;;
    *대한민국*|*Korea*|*서울*|*Seoul*|*은평*|*Eunpyeong*|Asia/Seoul) TZ_NAME="Asia/Seoul" ;;
    *) echo "알 수 없는 지역입니다: ${region}" >&2; exit 2 ;;
esac
if [[ ! -f "/usr/share/zoneinfo/${TZ_NAME}" ]]; then
    echo "시간대 데이터가 없습니다: /usr/share/zoneinfo/${TZ_NAME}" >&2
    exit 3
fi
# timedatectl 우선 시도(실패해도 아래 직접 설정으로 폴백)
if command -v timedatectl >/dev/null 2>&1; then
    timedatectl set-timezone "${TZ_NAME}" >/dev/null 2>&1 || true
fi
ln -sf "/usr/share/zoneinfo/${TZ_NAME}" /etc/localtime
echo "${TZ_NAME}" > /etc/timezone
# 결과 검증 — 실패면 완료로 처리하지 않는다
if [[ "$(cat /etc/timezone 2>/dev/null || true)" != "${TZ_NAME}" ]] || \
   [[ "$(readlink -f /etc/localtime 2>/dev/null || true)" != "/usr/share/zoneinfo/${TZ_NAME}" ]]; then
    echo "시간대 설정 검증에 실패했습니다: ${TZ_NAME}" >&2
    exit 4
fi
echo "${TZ_NAME}"
REGION_EOF
chmod +x /usr/local/bin/mungtaengi-set-region

echo "[*] 언어(로케일) 적용 헬퍼 (OOBE에서 사용)"
cat << 'LOCALE_EOF' > /usr/local/bin/mungtaengi-set-locale
#!/usr/bin/env bash
# 사용법: mungtaengi-set-locale <ko|koeo|en|ja|ko_KR.UTF-8|en_US.UTF-8|ja_JP.UTF-8>
# 시스템 기본 로케일(/etc/default/locale)과 로그인 세션 로케일(~/.xprofile,
# ~/.config/environment.d)을 실제로 적용한다. 실패하면 0 이 아닌 코드로 종료.
set -euo pipefail
raw="${1:-}"
case "${raw}" in
    ko|koeo|ko_KR|ko_KR.UTF-8|ko_KR.utf8|ko_KR.utf-8) LOCALE_NAME="ko_KR.UTF-8" ;;
    en|en_US|en_US.UTF-8|en_US.utf8|en_US.utf-8) LOCALE_NAME="en_US.UTF-8" ;;
    ja|ja_JP|ja_JP.UTF-8|ja_JP.utf8|ja_JP.utf-8) LOCALE_NAME="ja_JP.UTF-8" ;;
    *) echo "알 수 없는 언어 코드입니다: ${raw}" >&2; exit 2 ;;
esac

# 1) locale.gen 에 해당 로케일을 활성화하고, 아직 없으면 생성
if [[ -f /etc/locale.gen ]]; then
    if grep -qE "^#[[:space:]]*${LOCALE_NAME}[[:space:]]" /etc/locale.gen; then
        sed -i -E "s/^#[[:space:]]*(${LOCALE_NAME}[[:space:]].*)$/\\1/" /etc/locale.gen
    elif ! grep -qE "^${LOCALE_NAME}[[:space:]]" /etc/locale.gen; then
        echo "${LOCALE_NAME} UTF-8" >> /etc/locale.gen
    fi
fi
if ! locale -a 2>/dev/null | tr 'A-Z' 'a-z' | grep -qx "$(echo "${LOCALE_NAME}" | tr 'A-Z' 'a-z' | sed 's/-//g')"; then
    locale-gen "${LOCALE_NAME}" >/dev/null
fi
if ! locale -a 2>/dev/null | tr 'A-Z' 'a-z' | grep -qx "$(echo "${LOCALE_NAME}" | tr 'A-Z' 'a-z' | sed 's/-//g')"; then
    echo "로케일 생성에 실패했습니다: ${LOCALE_NAME}" >&2
    exit 3
fi

# 2) 시스템 기본 로케일 (다음 로그인부터 PAM 세션 전체에 적용)
update-locale LANG="${LOCALE_NAME}"
if ! grep -qE "^LANG=${LOCALE_NAME}$" /etc/default/locale 2>/dev/null; then
    echo "기본 로케일 저장에 실패했습니다: ${LOCALE_NAME}" >&2
    exit 4
fi

# 3) 로그인 세션 로케일 파일 적용 (대상 사용자: sudo 호출자, 없으면 kane)
TARGET_USER="${SUDO_USER:-}"
if [[ -z "${TARGET_USER}" || "${TARGET_USER}" == "root" ]]; then
    TARGET_USER="kane"
fi
TARGET_HOME="$(getent passwd "${TARGET_USER}" | cut -d: -f6 || true)"
if [[ -n "${TARGET_HOME}" && -d "${TARGET_HOME}" ]]; then
    XPROFILE="${TARGET_HOME}/.xprofile"
    touch "${XPROFILE}"
    # 기존에 헬퍼가 넣은 줄은 지우고 다시 넣는다
    sed -i '/^# >>> mungtaengi-locale >>>$/,/^# <<< mungtaengi-locale <<<$/d' "${XPROFILE}"
    {
        echo '# >>> mungtaengi-locale >>>'
        echo "export LANG=${LOCALE_NAME}"
        echo '# <<< mungtaengi-locale <<<'
    } >> "${XPROFILE}"
    chown "${TARGET_USER}:" "${XPROFILE}" 2>/dev/null || true
    mkdir -p "${TARGET_HOME}/.config/environment.d"
    printf 'LANG=%s\n' "${LOCALE_NAME}" > "${TARGET_HOME}/.config/environment.d/50-mungtaengi-locale.conf"
    chown -R "${TARGET_USER}:" "${TARGET_HOME}/.config/environment.d" 2>/dev/null || true
fi

echo "${LOCALE_NAME}"
LOCALE_EOF
chmod +x /usr/local/bin/mungtaengi-set-locale

echo "[*] RVELO ASCII 로고 배치"
mkdir -p /etc/mungtaengi
if [[ -f /tmp/assets/logo.txt ]]; then
    cp /tmp/assets/logo.txt /etc/mungtaengi/logo.txt
fi

echo "[*] 앱 .desktop 리네이밍 (뭉탱이 에디션)"
rename_app() {
    local file="/usr/share/applications/$1"
    local new_name="$2"
    [[ -f "$file" ]] || return 0
    # sed 는 치환 문자열의 & 를 특수문자로 먹으므로 awk 로 안전하게 처리
    # (Name[ko] 줄이 여러 개면 전부 교체, 없으면 첫 Name= 줄 뒤에 삽입)
    awk -v ko="$new_name" '
        { line[NR] = $0; if ($0 ~ /^Name\[ko\]=/) kocnt++; if ($0 ~ /^Name=/ && !nameidx) nameidx = NR }
        END {
            for (i = 1; i <= NR; i++) {
                if (line[i] ~ /^Name\[ko\]=/) print "Name[ko]=" ko;
                else print line[i];
                if (i == nameidx && !kocnt) print "Name[ko]=" ko;
            }
        }
    ' "$file" > "$file.tmp" && mv "$file.tmp" "$file"
}
rename_app "vlc.desktop" "영도 감상실"
rename_app "org.xfce.mousepad.desktop" "법회 판결문 작성기"
rename_app "mousepad.desktop" "법회 판결문 작성기"
rename_app "btop.desktop" "비밀경제 상황판"
rename_app "com.libretro.RetroArch.desktop" "정인오락실 아카이브"
rename_app "klavaro.desktop" "노량진 타자 훈련소"
rename_app "tuxtype.desktop" "노량진 타자 훈련소 - 터즈"
rename_app "typespeed.desktop" "노량진 타자 훈련소 - 타입스피드"
rename_app "firefox-esr.desktop" "코무위키 & 치지직"

echo "[*] KOF 노인전 경기장 (Fightcade 런처) 추가"
mkdir -p /usr/share/applications /etc/skel/Desktop /home/kane/Desktop
cat << 'KOF_BIN_EOF' > /usr/local/bin/kof-arena
#!/usr/bin/env bash
# KOF 노인전 경기장: Fightcade가 설치돼 있으면 실행, 없으면 안내만 띄운다 (ROM은 사용자가 직접 준비)
if command -v flatpak >/dev/null 2>&1 && flatpak info com.fightcade.Fightcade >/dev/null 2>&1; then
    exec flatpak run com.fightcade.Fightcade "$@"
fi
if command -v fightcade >/dev/null 2>&1; then
    exec fightcade "$@"
fi
notify-send "KOF 노인전 경기장" "케인인님 한판 해요! (Fightcade가 아직 설치되지 않았습니다 - ROM은 직접 준비하세요)" 2>/dev/null \
    || echo "케인인님 한판 해요! Fightcade가 아직 설치되지 않았습니다."
exit 0
KOF_BIN_EOF
chmod +x /usr/local/bin/kof-arena
cat << 'KOF_DESK_EOF' > /usr/share/applications/kof-noninjeon.desktop
[Desktop Entry]
Version=1.0
Type=Application
Name=KOF 노인전 경기장
Comment=오메가 케인 각성 모드 - Fightcade 넷플레이 (ROM은 직접 준비)
Exec=/usr/local/bin/kof-arena
Icon=applications-games
Terminal=false
Categories=Game;Emulator;
KOF_DESK_EOF
cp /usr/share/applications/kof-noninjeon.desktop /etc/skel/Desktop/
cp /usr/share/applications/kof-noninjeon.desktop /home/kane/Desktop/

echo "[*] jok-check (오늘의 노인전 승률 각 확인) 유틸리티 생성"
cat << 'JOK_EOF' > /usr/local/bin/jok-check
#!/usr/bin/env bash
if (( RANDOM % 2 == 0 )); then
    MSG="노랑맨 (컨디션 최상! 오늘 게임 1등 각)"
else
    MSG="빨개맨 (위험! 실험 실패 확률 높음)"
fi
if command -v notify-send >/dev/null 2>&1; then
    notify-send "노인전 컨디션 체크" "$MSG"
fi
echo "$MSG"
JOK_EOF
chmod +x /usr/local/bin/jok-check

echo "[*] bashrc 커스텀 (오타 리액션, alias, fastfetch)"
cat << 'BASH_EOF' >> /etc/bash.bashrc

# === Mungtaengi Linux 1.0 (Yuringesung) ===
export GTK_IM_MODULE=fcitx
export QT_IM_MODULE=fcitx
export XMODIFIERS=@im=fcitx

command_not_found_handle() {
    local msgs=(
        "아이고난! 그런 명령어 없그냥~ ('$1')"
        "나는! '$1'을(를) 했다! (근데 없네요)"
        "자~ 잠시 소란이 있었어요~ ('$1' 미확인)"
        "얘는 뭐 이딴 명령어를 치고 있어! ('$1')"
        "안감사합니다~ '$1'은 없는 명령어입니다."
    )
    echo "${msgs[$RANDOM % ${#msgs[@]}]}"
    return 127
}

alias 겨울배='echo "배 먹어, 배! 얘, 겨울 배가 맛있단다? 배가 달아."'
alias 가을게='echo "따악-딱해서 동물이 먹을 수 없기에 킹반갓레기입니다."'
alias 뭉탱이='fastfetch --logo /etc/mungtaengi/logo.txt --logo-color-1 magenta --logo-color-2 cyan'
alias 묶음='tar -czvf'
alias 오메가케인='sudo -i'
alias 정품맞아='apt-cache policy'
alias 파악다했다='echo "뭐야? 왜 그만둬? 인제 지금 파악 다 했는데 왜 그만둬 왜." && sleep 1 && exit'
alias 비밀경제='btop'
alias 조용='pactl set-sink-mute @DEFAULT_SINK@ toggle && notify-send "케황 통제실" "자~ 다들 조용~ (음소거 토글)"'
alias 광고뿅='clear'
alias 안죄송해='echo "안죄송해 임마!"'
alias 한판해요='echo "케인인님 한판 해요!"'
alias 조이고='echo "케인조이고!"'

if [[ $- == *i* ]] && command -v fastfetch >/dev/null 2>&1; then
    fastfetch --logo /etc/mungtaengi/logo.txt --logo-color-1 magenta --logo-color-2 cyan
    welcomes=(
        "케인인님 한판 해요!"
        "만물의 원천은 뭉탱이로다."
        "가나다 가나다 가나다~ 고노도 고노도~ 마이크 테스트 정상!"
        "유튜브 트위치 그지 빵구쟁이들 안녕안녕~"
    )
    echo ">>> ${welcomes[$RANDOM % ${#welcomes[@]}]}"
fi
# ==========================================
BASH_EOF

echo "[*] 터미널 다크 퍼플 팔레트 적용 (kane 계정)"
mkdir -p /home/kane/.config/xfce4/terminal
cat << 'TERM_EOF' > /home/kane/.config/xfce4/terminal/terminalrc
[Configuration]
ColorBackground=#14101D
ColorForeground=#EAE4F2
ColorCursor=#00D2CD
ColorPalette=#1A1426;#FF4D6D;#2E9F00;#F4D35E;#768CE1;#C8B6E2;#00D2CD;#EAE4F2;#4A3F6B;#FF6B8B;#3EC400;#FFE17D;#98AAEE;#DECFF2;#33EAE5;#FFFFFF
FontName=Noto Sans Mono CJK KR 11
TERM_EOF
chown -R kane:kane /home/kane/.config

echo "[*] 배경화면 및 로그인 사운드 에셋 적용"
mkdir -p /usr/share/backgrounds/mungtaengi
if [[ -f /tmp/assets/wallpaper.png ]]; then
    cp /tmp/assets/wallpaper.png /usr/share/backgrounds/mungtaengi/wallpaper.png
fi
if [[ -d /tmp/assets/media ]]; then
    cp -f /tmp/assets/media/wallpaper_*.jpg /usr/share/backgrounds/mungtaengi/ 2>/dev/null || true
fi

cat << 'LDM_EOF' > /etc/lightdm/lightdm-gtk-greeter.conf
[greeter]
theme-name=Adwaita-dark
font-name=Noto Sans CJK KR 11
indicators=~host;~spacer;~clock;~spacer;~power
LDM_EOF
if [[ -f /tmp/assets/lightdm-greeting.png ]]; then
    cp /tmp/assets/lightdm-greeting.png /usr/share/backgrounds/mungtaengi/lightdm-greeting.png
    echo "background=/usr/share/backgrounds/mungtaengi/lightdm-greeting.png" >> /etc/lightdm/lightdm-gtk-greeter.conf
elif [[ -f /usr/share/backgrounds/mungtaengi/wallpaper.png ]]; then
    echo "background=/usr/share/backgrounds/mungtaengi/wallpaper.png" >> /etc/lightdm/lightdm-gtk-greeter.conf
fi
if [[ -f /tmp/assets/face.png ]]; then
    cp /tmp/assets/face.png /usr/share/pixmaps/mungtaengi-face.png
    cp /tmp/assets/face.png /home/kane/.face
    cp /tmp/assets/face.png /etc/skel/.face
    echo "default-user-image=/usr/share/pixmaps/mungtaengi-face.png" >> /etc/lightdm/lightdm-gtk-greeter.conf
fi

echo "[*] lightdm 자동 로그인 설정 (kane, XFCE 세션)"
groupadd -f autologin
usermod -aG autologin kane
mkdir -p /etc/lightdm/lightdm.conf.d
cat << 'AUTO_EOF' > /etc/lightdm/lightdm.conf.d/50-mungtaengi.conf
[Seat:*]
greeter-session=lightdm-gtk-greeter
user-session=xfce
autologin-user=kane
autologin-user-timeout=0
autologin-session=xfce
AUTO_EOF

if [[ -f /tmp/assets/login.wav ]]; then
    cp /tmp/assets/login.wav /etc/mungtaengi/login.wav
    cat << 'SND_BIN_EOF' > /usr/local/bin/mungtaengi-login-sound
#!/usr/bin/env bash
# 로그인 사운드: 오디오 서버(PipeWire/PulseAudio)가 뜰 때까지 잠깐 기다렸다가 재생
WAV=/etc/mungtaengi/login.wav
[[ -f "$WAV" ]] || exit 0
for _ in 1 2 3 4 5 6 7 8 9 10; do
    if command -v paplay >/dev/null 2>&1 && timeout 5 paplay "$WAV" >/dev/null 2>&1; then
        exit 0
    fi
    sleep 0.5
done
command -v play >/dev/null 2>&1 && play -q "$WAV" >/dev/null 2>&1 || true
exit 0
SND_BIN_EOF
    chmod +x /usr/local/bin/mungtaengi-login-sound
    mkdir -p /etc/xdg/autostart
    cat << 'SND_EOF' > /etc/xdg/autostart/mungtaengi-sound.desktop
[Desktop Entry]
Type=Application
Name=Mungtaengi Login Sound
Exec=/usr/local/bin/mungtaengi-login-sound
Hidden=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
SND_EOF
fi

echo "[*] 세션 초기화 스크립트 (사운드 테마·배경화면·패널·인사 알림·디스크 경고)"
cat << 'SESSION_BIN_EOF' > /usr/local/bin/mungtaengi-session-init
#!/usr/bin/env bash
# 뭉탱이 리눅스 XFCE 세션 시작 시 밈 OS 설정을 적용한다
for _ in $(seq 1 60); do
    xfconf-query -c xfce4-desktop -l >/dev/null 2>&1 && break
    sleep 0.25
done

set_xprop() { # channel prop value type
    local c="$1" p="$2" v="$3" t="$4"
    if xfconf-query -c "$c" -p "$p" -n -t "$t" -s "$v" >/dev/null 2>&1; then
        return 0
    fi
    xfconf-query -c "$c" -p "$p" -s "$v" >/dev/null 2>&1 || true
}

# 1) 뭉탱이 사운드 테마 활성화
set_xprop xsettings /Net/SoundThemeName mungtaengi string
set_xprop xsettings /Net/EnableEventSounds true bool
set_xprop xsettings /Net/EnableInputFeedbackSounds true bool
# 아이콘 테마: ISO 에 실제로 설치된 elementary-xfce 를 쓰도록 고정 (미설치 테마면 아이콘이 빈다)
set_xprop xsettings /Net/IconThemeName elementary-xfce string

# 2) XFCE 데스크톱 배경화면 (연결된 모니터 이름마다 적용)
IMG=/usr/share/backgrounds/mungtaengi/wallpaper.png
if [[ -f "$IMG" ]]; then
    MONITORS="$(xrandr --query 2>/dev/null | awk '/ connected/{print $1}') monitor0"
    for mon in $MONITORS; do
        base="/backdrop/screen0/monitor${mon}"
        set_xprop xfce4-desktop "${base}/workspace0/last-image" "$IMG" string
        set_xprop xfce4-desktop "${base}/workspace0/image-style" 5 int
    done
fi

# 3) 상단 패널: 반투명 다크 퍼플 (#1A1426, alpha 0.85)
if xfconf-query -c xfce4-panel -l 2>/dev/null | grep -q '^/panels/panel-1/'; then
    set_xprop xfce4-panel /panels/panel-1/background-style 1 int
    xfconf-query -c xfce4-panel -p /panels/panel-1/background-rgba \
        -n -t double -t double -t double -t double \
        -s 0.102 -s 0.078 -s 0.149 -s 0.85 >/dev/null 2>&1 || true
fi

# 3-1) 바탕화면 휴지통·홈 아이콘 표시 (휴지통은 기본으로 켜 둔다)
set_xprop xfce4-desktop /desktop-icons/file-icons/show-trash true bool
set_xprop xfce4-desktop /desktop-icons/file-icons/show-home true bool

# 3-2) 바탕화면 .desktop 런처를 XFCE에서 신뢰(실행 가능) 상태로 유지
#      (실행 비트 + gio metadata::xfce-exe-checksum / metadata::trusted)
if command -v gio >/dev/null 2>&1; then
    for f in "$HOME"/Desktop/*.desktop; do
        [[ -f "$f" ]] || continue
        chmod +x "$f" 2>/dev/null || true
        sum="$(sha256sum "$f" | awk '{print $1}')"
        gio set -t string "$f" metadata::xfce-exe-checksum "$sum" >/dev/null 2>&1 || true
        gio set -t string "$f" metadata::trusted true >/dev/null 2>&1 || true
    done
fi

# 4) 로그인 인사 알림 (케인인님 한판 해요!)
if command -v notify-send >/dev/null 2>&1; then
    WELCOME=$(shuf -n1 << 'WEL_EOF'
케인인님 한판 해요!
웰!컴투더 뭉!탱이 월드~
유튜브 트위치 그지 빵구쟁이들 안녕안녕~
WEL_EOF
)
    notify-send -a "뭉탱이 리눅스" -i /usr/share/pixmaps/mungtaengi-face.png \
        "뭉탱이 리눅스 1.0 (유링게슝 아니그냥~)" "$WELCOME" >/dev/null 2>&1 || true

    # 5) 디스크 용량 경고
    USED=$(df --output=pcent / 2>/dev/null | tail -n1 | tr -dc '0-9')
    if [[ -n "$USED" ]] && (( USED >= 90 )); then
        notify-send -a "뭉탱이 리눅스" "아이고난! 저장공간 부족!" "~/방음부스 정리가 필요합니다." >/dev/null 2>&1 || true
    fi
fi
exit 0
SESSION_BIN_EOF
chmod +x /usr/local/bin/mungtaengi-session-init
cat << 'SESSION_DESK_EOF' > /etc/xdg/autostart/mungtaengi-session-init.desktop
[Desktop Entry]
Type=Application
Name=Mungtaengi Session Init
Exec=/usr/local/bin/mungtaengi-session-init
Hidden=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
SESSION_DESK_EOF

echo "[*] 뭉탱이 사운드 테마 적용"
if [[ -d /tmp/assets/sound-theme ]]; then
    mkdir -p /usr/share/sounds/mungtaengi
    cp -r /tmp/assets/sound-theme/. /usr/share/sounds/mungtaengi/
    XSET=/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml
    if [[ -f "$XSET" ]]; then
        sed -i \
            -e 's|name="SoundThemeName" type="string" value="[^"]*"|name="SoundThemeName" type="string" value="mungtaengi"|' \
            -e 's|name="EnableEventSounds" type="bool" value="[^"]*"|name="EnableEventSounds" type="bool" value="true"|' \
            -e 's|name="EnableInputFeedbackSounds" type="bool" value="[^"]*"|name="EnableInputFeedbackSounds" type="bool" value="true"|' \
            -e 's|name="ThemeName" type="string" value="[^"]*"|name="ThemeName" type="string" value="Adwaita-dark"|' \
            -e 's|name="IconThemeName" type="string" value="[^"]*"|name="IconThemeName" type="string" value="elementary-xfce"|' \
            -e 's|name="FontName" type="string" value="[^"]*"|name="FontName" type="string" value="Noto Sans CJK KR 10"|' \
            "$XSET"
        # 기본값이 달라 sed 가 못 찾았어도 뭉탱이 사운드 테마 3종은 반드시 켜지게 보장
        if ! grep -q 'name="SoundThemeName" type="string" value="mungtaengi"' "$XSET"; then
            sed -i 's|<property name="Net" type="empty">|<property name="Net" type="empty">\n    <property name="SoundThemeName" type="string" value="mungtaengi"/>|' "$XSET"
        fi
        if ! grep -q 'name="EnableEventSounds" type="bool" value="true"' "$XSET"; then
            sed -i 's|name="SoundThemeName" type="string" value="mungtaengi"/>|name="SoundThemeName" type="string" value="mungtaengi"/>\n    <property name="EnableEventSounds" type="bool" value="true"/>|' "$XSET"
        fi
        if ! grep -q 'name="EnableInputFeedbackSounds" type="bool" value="true"' "$XSET"; then
            sed -i 's|name="EnableEventSounds" type="bool" value="true"/>|name="EnableEventSounds" type="bool" value="true"/>\n    <property name="EnableInputFeedbackSounds" type="bool" value="true"/>|' "$XSET"
        fi
    fi
    cat << 'GS_EOF' > /usr/share/glib-2.0/schemas/99_mungtaengi.gschema.override
[org.gnome.desktop.sound]
theme-name='mungtaengi'
event-sounds=true
input-feedback-sounds=true
GS_EOF
    glib-compile-schemas /usr/share/glib-2.0/schemas
fi

echo "[*] Plymouth 부트 테마 적용 (무빙맨 16프레임 + '마하 9 속도로 부팅 중...')"
if [[ -d /tmp/assets/plymouth ]]; then
    PDIR=/usr/share/plymouth/themes/mungtaengi
    mkdir -p "$PDIR"
    cp -f /tmp/assets/plymouth/*.png "$PDIR/"
    cat << 'PLY_EOF' > "$PDIR/mungtaengi.plymouth"
[Plymouth Theme]
Name=Mungtaengi
Description=뭉탱이 리눅스 부팅 화면 (마하 9 속도로 부팅 중...)
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/mungtaengi
ScriptFile=/usr/share/plymouth/themes/mungtaengi/mungtaengi.script
PLY_EOF
    cat << 'PLY_SCRIPT_EOF' > "$PDIR/mungtaengi.script"
# 뭉탱이 리눅스 Plymouth 부트 스플래시
Window.SetBackgroundTopColor(0.078, 0.063, 0.114);
Window.SetBackgroundBottomColor(0.102, 0.078, 0.149);

screen.w = Window.GetWidth();
screen.h = Window.GetHeight();
frame.count = 16;
frames = [];
sprite = Sprite();

for (i = 0; i < frame.count; i++) {
    img = Image("frame_" + i + ".png");
    if (img != null) {
        if (frames[0] == null) {
            ratio = img.GetWidth() / img.GetHeight();
            target.h = screen.h * 0.5;
            target.w = target.h * ratio;
            if (target.w > screen.w * 0.6) {
                target.w = screen.w * 0.6;
                target.h = target.w / ratio;
            }
            sprite.SetX((screen.w - target.w) / 2);
            sprite.SetY((screen.h - target.h) / 2 - screen.h * 0.05);
        }
        frames[i] = img.Scale(target.w, target.h);
    }
}

state.frame = 0;
state.tick = 0;
if (frames[0] != null) {
    sprite.SetImage(frames[0]);
}

# "마하 9 속도로 부팅 중..." 텍스트 (initramfs에 한글 폰트가 없어도 보이도록 PNG로 미리 렌더링)
text.img = Image("mach9.png");
if (text.img != null) {
    text.w = screen.w * 0.42;
    text.h = text.w * text.img.GetHeight() / text.img.GetWidth();
    text.sprite = Sprite(text.img.Scale(text.w, text.h));
    text.sprite.SetX((screen.w - text.w) / 2);
    text.sprite.SetY(screen.h * 0.80);
}

fun refresh_callback () {
    state.tick = state.tick + 1;
    if (state.tick >= 4) {
        state.tick = 0;
        state.frame = (state.frame + 1) % frame.count;
        if (frames[state.frame] != null) {
            sprite.SetImage(frames[state.frame]);
        }
    }
}
Plymouth.SetRefreshFunction(refresh_callback);
PLY_SCRIPT_EOF
    plymouth-set-default-theme mungtaengi
fi


echo "[*] 초기 셋팅 마법사(BGM + 일본 모국 + 코언어) 설치"
apt-get install -y --no-install-recommends python3-tk mpv
mkdir -p /etc/mungtaengi /etc/xdg/autostart
if [[ -f /tmp/assets/setup-bgm.oga ]]; then
    cp /tmp/assets/setup-bgm.oga /etc/mungtaengi/setup-bgm.oga
fi
if [[ -f /tmp/assets/mungtaengi-oobe.py ]]; then
    cp /tmp/assets/mungtaengi-oobe.py /usr/local/bin/mungtaengi-oobe
    chmod +x /usr/local/bin/mungtaengi-oobe
    cat << 'OOBE_BIN_EOF' > /usr/local/bin/mungtaengi-oobe-session
#!/usr/bin/env bash
# 첫 로그인 때만 초기 설정 마법사를 실행 (완료 마커가 있으면 건너뜀)
sleep 2
[[ -f "$HOME/.config/mungtaengi-lang" ]] && exit 0
exec /usr/local/bin/mungtaengi-oobe
OOBE_BIN_EOF
    chmod +x /usr/local/bin/mungtaengi-oobe-session
    cat << 'OOBE_AUTO_EOF' > /etc/xdg/autostart/mungtaengi-oobe.desktop
[Desktop Entry]
Type=Application
Name=Mungtaengi OOBE Setup
Exec=/usr/local/bin/mungtaengi-oobe-session
Hidden=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
OOBE_AUTO_EOF
fi


echo "[*] 데비안 기본 안내 문구 → 케인인님 말투 개정"

# 1. /etc/motd (로그인 기본 안내)
cat << 'MOTD_EOF' > /etc/motd

  __  __                    _                        _ 
 |  \/  |_   _ _ __   __ _| |_ __ _  ___ _ __   __ _(_)
 | |\/| | | | | '_ \ / _` | __/ _` |/ _ \ '_ \ / _` | |
 | |  | | |_| | | | | (_| | || (_| |  __/ | | | (_| | |
 |_|  |_|\__,_|_| |_|\__, |\__\__,_|\___|_| |_|\__, |_|
                     |___/                     |___/   

여기 깔린 프로그램들은 전부 공짜(자유) 소프트웨어라 이말이야~
자세한 저작권? 아이고난! /usr/share/doc/*/copyright 여기 가서 보십쇼!
뭉탱이 리눅스는 보증 같은 거 절대 없그냥~ (법이 허용하는 선에서!)

MOTD_EOF

# 2. /etc/issue & /etc/issue.net (콘솔 로그인 배너)
cat << 'ISSUE_EOF' > /etc/issue
Mungtaengi Linux 1.0 (유링게슝 아니그냥~) \n \l
>>> 케인인님 한판 해요!

ISSUE_EOF
cp /etc/issue /etc/issue.net

# 3. apt 실행 시 케인인님 말투 멘트 래퍼 (/usr/local/bin/apt)
cat << 'APT_WRAP_EOF' > /usr/local/bin/apt
#!/usr/bin/env bash
if [[ "$1" == "update" ]]; then
    echo ">>> 자~ 패키지 목록 파악 들어갑니다~"
elif [[ "$1" == "install" ]]; then
    echo ">>> 오옹 나이스! 새로 깔아부려~"
elif [[ "$1" == "remove" || "$1" == "purge" ]]; then
    echo ">>> 뭐야? 왜 그만둬? 지워부려 그냥~"
elif [[ "$1" == "upgrade" ]]; then
    echo ">>> 오메가 케인 각성 업그레이드 시작!"
fi
/usr/bin/apt "$@"
RC=$?
if [[ $RC -eq 0 ]]; then
    echo ">>> 파악 다 했다! (작업 완료)"
else
    echo ">>> 아이고난! 뭔가 단단히 꼬였그냥~ (에러 코드: $RC)"
fi
exit $RC
APT_WRAP_EOF
chmod +x /usr/local/bin/apt

echo "[*] 알림 문구 (notify-send) — 네트워크/업데이트"
cat << 'NOTIFY_BIN_EOF' > /usr/local/bin/mungtaengi-notify-user
#!/usr/bin/env bash
# 어느 컨텍스트(root 훅/디스패처 포함)에서든 kane 세션으로 notify-send 를 보낸다
TITLE="${1:-뭉탱이 리눅스}"
BODY="${2:-}"
if [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]] && command -v notify-send >/dev/null 2>&1; then
    notify-send -a "뭉탱이 리눅스" "$TITLE" "$BODY" >/dev/null 2>&1 && exit 0
fi
for uid in 1000; do
    if [[ -S "/run/user/${uid}/bus" ]]; then
        runuser -u kane -- env XDG_RUNTIME_DIR="/run/user/${uid}" \
            DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/${uid}/bus" \
            notify-send -a "뭉탱이 리눅스" "$TITLE" "$BODY" >/dev/null 2>&1 || true
    fi
done
exit 0
NOTIFY_BIN_EOF
chmod +x /usr/local/bin/mungtaengi-notify-user

mkdir -p /etc/NetworkManager/dispatcher.d
cat << 'NM_DISP_EOF' > /etc/NetworkManager/dispatcher.d/90-mungtaengi-notify
#!/usr/bin/env bash
# NetworkManager 연결/해제를 케인인님 말투로 알림
INTERFACE="$1"
ACTION="$2"
case "$ACTION" in
    up)
        if [[ "$INTERFACE" != "lo" ]]; then
            /usr/local/bin/mungtaengi-notify-user "동인천역 도착" "인터넷이 뭉탱이로 연결되었습니다."
        fi
        ;;
    down)
        if [[ "$INTERFACE" != "lo" ]]; then
            /usr/local/bin/mungtaengi-notify-user "도망가지마! 맞서 싸워!" "네트워크 연결이 끊어졌습니다. 재접속을 시도하세요."
        fi
        ;;
esac
exit 0
NM_DISP_EOF
chmod +x /etc/NetworkManager/dispatcher.d/90-mungtaengi-notify

cat << 'APT_HOOK_EOF' > /etc/apt/apt.conf.d/99mungtaengi-notify
APT::Update::Post-Invoke-Success { "/usr/local/bin/mungtaengi-notify-user '오옹 나이스!' '패키지 정비가 완료되었습니다. 정품 맞아~' || true"; };
DPkg::Post-Invoke { "/usr/local/bin/mungtaengi-notify-user '오옹 나이스!' '패키지 정비가 완료되었습니다. 정품 맞아~' || true"; };
APT_HOOK_EOF

echo "[*] 파이어폭스 기본 북마크 (코무위키 & 치지직)"
FF_DIST=/usr/lib/firefox-esr/distribution
if [[ -d "$FF_DIST" ]]; then
    mkdir -p "$FF_DIST"
    cat << 'FF_EOF' > "$FF_DIST/policies.json"
{
  "policies": {
    "Homepage": { "URL": "https://www.joygonews.com", "StartPage": "homepage" },
    "Bookmarks": [
      { "Title": "코무위키 (나무위키)", "URL": "https://namu.wiki" },
      { "Title": "치지직", "URL": "https://chzzk.naver.com" },
      { "Title": "조이고뉴스", "URL": "https://www.joygonews.com" },
      { "Title": "조이고뉴스 2", "URL": "https://www.joygonews.uk" },
      { "Title": "JEGA TV", "URL": "https://jegatv.joygonews.uk" },
      { "Title": "데비안 위키", "URL": "https://wiki.debian.org" }
    ]
  }
}
FF_EOF
fi

echo "[*] 기본 웹앱 3종 설치 (조이고뉴스, 조이고뉴스 2, JEGA TV)"
mkdir -p /usr/share/applications /etc/skel/Desktop /home/kane/Desktop

make_webapp() {
    local id="$1"
    local name="$2"
    local url="$3"
    local icon="$4"

    # 전용 실행 래퍼 (Firefox ESR 새 창 앱 스타일)
    cat << WRAP_EOF > "/usr/local/bin/webapp-${id}"
#!/usr/bin/env bash
exec firefox-esr --class="WebApp-${id}" --new-window "${url}" "\$@"
WRAP_EOF
    chmod +x "/usr/local/bin/webapp-${id}"

    # 애플리케이션 메뉴 .desktop
    cat << DESK_EOF > "/usr/share/applications/mungtaengi-${id}.desktop"
[Desktop Entry]
Version=1.0
Type=Application
Name=${name}
Comment=뭉탱이 리눅스 기본 웹앱 - ${name}
Exec=/usr/local/bin/webapp-${id}
Icon=${icon}
Terminal=false
Categories=Network;WebBrowser;
StartupWMClass=WebApp-${id}
DESK_EOF

    cp "/usr/share/applications/mungtaengi-${id}.desktop" "/etc/skel/Desktop/"
    cp "/usr/share/applications/mungtaengi-${id}.desktop" "/home/kane/Desktop/"
}

make_webapp "joygonews"  "조이고뉴스"   "https://www.joygonews.com"    "internet-web-browser"
make_webapp "joygonews2" "조이고뉴스 2" "https://www.joygonews.uk"     "internet-news-reader"
make_webapp "jegatv"     "JEGA TV"      "https://jegatv.joygonews.uk"  "video-display"

chown -R kane:kane /home/kane/Desktop
chmod +x /home/kane/Desktop/*.desktop /etc/skel/Desktop/*.desktop

echo "[*] 뭉탱이 APT 저장소(apt.opencard.uk) · 키링 · 뭉탱이 업데이터 설치"
# assets/apt/ 오버레이: GPG 공개키 + DEB822 소스 + 업데이터 GUI(python3-tk Tkinter)
if [[ -f /tmp/assets/apt/mungtaengi-archive-keyring.gpg && -f /tmp/assets/apt/mungtaengi.sources ]]; then
    install -d -m 755 /usr/share/keyrings /etc/apt/sources.list.d /etc/skel/Desktop
    install -m 644 /tmp/assets/apt/mungtaengi-archive-keyring.gpg /usr/share/keyrings/mungtaengi-archive-keyring.gpg
    if [[ -f /tmp/assets/apt/mungtaengi-archive-keyring.asc ]]; then
        install -m 644 /tmp/assets/apt/mungtaengi-archive-keyring.asc /usr/share/keyrings/mungtaengi-archive-keyring.asc
    fi
    install -m 644 /tmp/assets/apt/mungtaengi.sources /etc/apt/sources.list.d/mungtaengi.sources

    # HTTPS 저장소 검증용 CA 번들 + pkexec 가 데스크톱에서 실제로 인증 창을 띄울 수 있게 polkitd + mate-polkit(인증 에이전트) 준비
    apt-get install -y --no-install-recommends ca-certificates pkexec polkitd mate-polkit lxpolkit || true
    update-ca-certificates || true

    # 공식 저장소(apt.opencard.uk)에서 서명 검증을 거쳐 패키지로 설치 (성공하면 dpkg 등록됨)
    MUNGTAENGI_APT_OK=0
    echo "  · apt.opencard.uk 저장소로 mungtaengi-archive-keyring · mungtaengi-release · mungtaengi-updater · mungtaengi-defender 설치 시도"
    if apt-get update -qq \
            -o Dir::Etc::sourcelist=/etc/apt/sources.list.d/mungtaengi.sources \
            -o Dir::Etc::sourceparts=- \
            -o APT::Get::List-Cleanup=0 && \
       DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
            mungtaengi-archive-keyring mungtaengi-release mungtaengi-updater mungtaengi-defender; then
        MUNGTAENGI_APT_OK=1
    fi

    # 뭉탱이 업데이터 1.0.3+ 오버레이(로그인 자동 시작 · 1시간 주기 백그라운드 확인 · --with-new-pkgs) 보장
    #   · apt.opencard.uk 에서 mungtaengi-updater 1.0.3 이상을 설치하면 그 패키지가 이미
    #     /etc/xdg/autostart/mungtaengi-updater-autostart.desktop (로그인 시 1회 창 + 1시간 주기 확인),
    #     /usr/lib/mungtaengi-updater/check-updates.sh (무비번 확인 헬퍼), polkit 정책, sudoers 규칙을
    #     같은 이름·경로로 담고 있다. ISO 가 다른 이름의 오토스타트 파일을 하나 더 깔면 로그인 때
    #     업데이터 창이 두 번 뜨므로, 패키지가 오래됐거나(구버전) 오프라인 빌드처럼 파일이 빠졌을 때만
    #     패키지와 똑같은 이름·경로로 채워 넣는다.
    install_mungtaengi_updater_overlay() {
        install -D -m 755 /tmp/assets/apt/mungtaengi-updater /usr/bin/mungtaengi-updater
        install -D -m 755 /tmp/assets/apt/apply-updates.sh /usr/lib/mungtaengi-updater/apply-updates.sh
        install -D -m 755 /tmp/assets/apt/check-updates.sh /usr/lib/mungtaengi-updater/check-updates.sh
        install -D -m 644 /tmp/assets/apt/mungtaengi-updater-autostart.desktop /etc/xdg/autostart/mungtaengi-updater-autostart.desktop
        install -D -m 644 /tmp/assets/apt/mungtaengi-updater.desktop /usr/share/applications/mungtaengi-updater.desktop
        install -D -m 644 /tmp/assets/apt/mungtaengi-updater.svg /usr/share/icons/hicolor/scalable/apps/mungtaengi-updater.svg
        install -D -m 644 /tmp/assets/apt/uk.opencard.mungtaengi.updater.policy /usr/share/polkit-1/actions/uk.opencard.mungtaengi.updater.policy
        if [[ -f /tmp/assets/apt/uk.opencard.mungtaengi.updater.check.policy ]]; then
            install -D -m 644 /tmp/assets/apt/uk.opencard.mungtaengi.updater.check.policy /usr/share/polkit-1/actions/uk.opencard.mungtaengi.updater.check.policy
        fi
        if [[ -f /tmp/assets/apt/mungtaengi-updater-check.sudoers ]]; then
            install -D -m 440 /tmp/assets/apt/mungtaengi-updater-check.sudoers /etc/sudoers.d/mungtaengi-updater-check
        fi
    }
    _need_updater_overlay=0
    [[ "${MUNGTAENGI_APT_OK}" -eq 1 ]] || _need_updater_overlay=1
    [[ -x /usr/bin/mungtaengi-updater ]] || _need_updater_overlay=1
    grep -q -- '--autostart' /usr/bin/mungtaengi-updater 2>/dev/null || _need_updater_overlay=1
    grep -q -- '--with-new-pkgs' /usr/lib/mungtaengi-updater/apply-updates.sh 2>/dev/null || _need_updater_overlay=1
    [[ -x /usr/lib/mungtaengi-updater/check-updates.sh ]] || _need_updater_overlay=1
    [[ -f /etc/xdg/autostart/mungtaengi-updater-autostart.desktop ]] || _need_updater_overlay=1
    [[ -f /etc/sudoers.d/mungtaengi-updater-check ]] || _need_updater_overlay=1
    if [[ "${_need_updater_overlay}" -eq 1 && -f /tmp/assets/apt/mungtaengi-updater && -f /tmp/assets/apt/mungtaengi-updater-autostart.desktop ]]; then
        echo "  · mungtaengi-updater 1.0.3 오버레이(로그인 자동 시작 · 1시간 주기 확인 · --with-new-pkgs) 설치"
        install_mungtaengi_updater_overlay
    fi
    # 혹시 남아 있을 수 있는 중복 업데이터 오토스타트(다른 파일명) 정리 — 반드시 하나만
    find /etc/xdg/autostart -maxdepth 1 -type f -name 'mungtaengi-*update*.desktop' ! -name 'mungtaengi-updater-autostart.desktop' -delete 2>/dev/null || true

    # 앱 메뉴: 시스템 > 뭉탱이 업데이터 (+ 바탕화면 바로가기)
    if [[ -f /usr/share/applications/mungtaengi-updater.desktop ]]; then
        mkdir -p /etc/skel/Desktop /home/kane/Desktop
        cp -f /usr/share/applications/mungtaengi-updater.desktop /etc/skel/Desktop/
        cp -f /usr/share/applications/mungtaengi-updater.desktop /home/kane/Desktop/
        chmod +x /etc/skel/Desktop/mungtaengi-updater.desktop /home/kane/Desktop/mungtaengi-updater.desktop
    fi

    # 뭉탱이 Defender(보안 센터) + mungtaengi-uac(사용자 계정 컨트롤) 오버레이 보장
    #   · apt.opencard.uk 패키지(mungtaengi-defender 1.0.0+)가 설치되면 그 패키지가
    #     /usr/bin/mungtaengi-defender · /usr/bin/mungtaengi-uac · /usr/lib/mungtaengi-uac/sudo-askpass ·
    #     /etc/profile.d/mungtaengi-uac.sh · 클로버 방패 아이콘 · /etc/bash.bashrc UAC 래퍼 연결(postinst)을 담당한다.
    #   · 저장소에 닿지 못한 오프라인 빌드에서만 assets/apt/ 오버레이로 같은 파일을 채워 넣는다.
    install_mungtaengi_defender_overlay() {
        install -D -m 755 /tmp/assets/apt/mungtaengi-defender /usr/bin/mungtaengi-defender
        install -D -m 755 /tmp/assets/apt/mungtaengi-uac /usr/bin/mungtaengi-uac
        install -D -m 755 /tmp/assets/apt/mungtaengi-uac-sudo-askpass /usr/lib/mungtaengi-uac/sudo-askpass
        install -D -m 644 /tmp/assets/apt/mungtaengi-uac.sh /etc/profile.d/mungtaengi-uac.sh
        install -D -m 644 /tmp/assets/apt/mungtaengi-defender.desktop /usr/share/applications/mungtaengi-defender.desktop
        install -D -m 644 /tmp/assets/apt/mungtaengi-defender.svg /usr/share/icons/hicolor/scalable/apps/mungtaengi-defender.svg
    }
    _need_defender_overlay=0
    [[ "${MUNGTAENGI_APT_OK}" -eq 1 ]] || _need_defender_overlay=1
    [[ -x /usr/bin/mungtaengi-defender ]] || _need_defender_overlay=1
    [[ -x /usr/bin/mungtaengi-uac ]] || _need_defender_overlay=1
    [[ -x /usr/lib/mungtaengi-uac/sudo-askpass ]] || _need_defender_overlay=1
    [[ -f /etc/profile.d/mungtaengi-uac.sh ]] || _need_defender_overlay=1
    [[ -f /usr/share/applications/mungtaengi-defender.desktop ]] || _need_defender_overlay=1
    if [[ "${_need_defender_overlay}" -eq 1 && -f /tmp/assets/apt/mungtaengi-defender && -f /tmp/assets/apt/mungtaengi-uac ]]; then
        echo "  · mungtaengi-defender 1.0.0 오버레이(보안 센터 · mungtaengi-uac) 설치"
        install_mungtaengi_defender_overlay
    fi
    chmod 755 /usr/bin/mungtaengi-defender /usr/bin/mungtaengi-uac /usr/lib/mungtaengi-uac/sudo-askpass 2>/dev/null || true
    # 비로그인 대화형 bash(XFCE 터미널 기본)에도 UAC sudo 래퍼 연결 — 패키지 postinst 와 같은 블록, 중복 방지
    if [[ -f /etc/profile.d/mungtaengi-uac.sh && -f /etc/bash.bashrc ]] && ! grep -q "mungtaengi-uac.sh" /etc/bash.bashrc; then
        printf '\n# >>> mungtaengi-uac >>>\n[ -r /etc/profile.d/mungtaengi-uac.sh ] && . /etc/profile.d/mungtaengi-uac.sh\n# <<< mungtaengi-uac <<<\n' >> /etc/bash.bashrc || true
    fi
    # 앱 메뉴: 시스템 > 뭉탱이 Defender (+ 바탕화면 바로가기, Icon=mungtaengi-defender 클로버 방패)
    if [[ -f /usr/share/applications/mungtaengi-defender.desktop ]]; then
        mkdir -p /etc/skel/Desktop /home/kane/Desktop
        cp -f /usr/share/applications/mungtaengi-defender.desktop /etc/skel/Desktop/
        cp -f /usr/share/applications/mungtaengi-defender.desktop /home/kane/Desktop/
        chmod +x /etc/skel/Desktop/mungtaengi-defender.desktop /home/kane/Desktop/mungtaengi-defender.desktop
    fi

    if [[ -f /usr/share/icons/hicolor/scalable/apps/mungtaengi-updater.svg ]] && command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
    fi
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database -q /usr/share/applications || true
    fi
    chown -R kane:kane /home/kane/Desktop 2>/dev/null || true
fi

echo "[*] 윈도우 스타일 단축키 · 시작 메뉴 · 휴지통 아이콘 설정"
# 1) XFCE 기본 단축키(xfce4-keyboard-shortcuts.xml)를 윈도우 표준 단축키로 교체
#    libxfce4ui-common 이 설치한 기본값 파일을 덮어쓴다. 첫 로그인 때 xfconf 와 xfwm4 가
#    이 default 값을 사용자 custom 으로 복사해 실제 단축키로 등록한다.
install -d /etc/xdg/xfce4/xfconf/xfce-perchannel-xml
if [[ -f /tmp/assets/xfce/xfce4-keyboard-shortcuts.xml ]]; then
    install -m 644 /tmp/assets/xfce/xfce4-keyboard-shortcuts.xml \
        /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml
fi
# 2) 바탕화면 휴지통(show-trash) · 화면 잠금 기본값
if [[ -f /tmp/assets/xfce/xfce4-desktop.xml ]]; then
    install -m 644 /tmp/assets/xfce/xfce4-desktop.xml \
        /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml
fi
if [[ -f /tmp/assets/xfce/xfce4-screensaver.xml ]]; then
    install -m 644 /tmp/assets/xfce/xfce4-screensaver.xml \
        /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-screensaver.xml
fi
# 3) 시작 메뉴 래퍼 + 단독 Super(윈도우) 키 xcape 오토스타트
if [[ -f /tmp/assets/xfce/mungtaengi-start-menu ]]; then
    install -D -m 755 /tmp/assets/xfce/mungtaengi-start-menu /usr/local/bin/mungtaengi-start-menu
fi
if [[ -f /tmp/assets/xfce/mungtaengi-xcape ]]; then
    install -D -m 755 /tmp/assets/xfce/mungtaengi-xcape /usr/local/bin/mungtaengi-xcape
fi
mkdir -p /etc/xdg/autostart
if [[ -f /tmp/assets/xfce/mungtaengi-xcape.desktop ]]; then
    install -m 644 /tmp/assets/xfce/mungtaengi-xcape.desktop /etc/xdg/autostart/mungtaengi-xcape.desktop
fi

echo "[*] 미디어/사운드 클립 배치 (겨울배창고, 방음부스)"
if [[ -d /tmp/assets/media ]]; then
    cp -f /tmp/assets/media/* /home/kane/겨울배창고/ 2>/dev/null || true
fi
if [[ -d /tmp/assets/raw_kane/kane ]]; then
    cp -f /tmp/assets/raw_kane/kane/* /home/kane/방음부스/ 2>/dev/null || true
fi
chown -R kane:kane /home/kane

echo "[*] initramfs 갱신 (Plymouth 테마 반영)"
update-initramfs -u -k all

echo "[*] apt 캐시 정리"
apt-get clean
rm -rf /var/lib/apt/lists/*

echo "[*] 설치된 OS의 기본 Debian 패키지 중계 저장소 설정"
# 빌드는 직접 미러를 사용하지만, 새 ISO의 Debian 패키지와 업데이트는 OpenCard 중계로 받는다.
# 같은 도메인의 별도 경로 및 원본 서명 키로 Debian 보안·포인트 업데이트와 뭉탱이 전용 OS 저장소를 구분한다.
# 부팅 후 APT가 HTTPS 서버와 공식 Debian 서명을 검증할 수 있어야 한다.
test -s /etc/ssl/certs/ca-certificates.crt
test -s /usr/share/keyrings/debian-archive-keyring.gpg
cat << 'APT_RUNTIME_EOF' > /etc/apt/sources.list
deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://apt.opencard.uk/debian trixie main contrib non-free non-free-firmware
deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://apt.opencard.uk/debian-security trixie-security main contrib non-free non-free-firmware
deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://apt.opencard.uk/debian trixie-updates main contrib non-free non-free-firmware
APT_RUNTIME_EOF
