#!/bin/sh
# 뭉탱이 업데이터 — 백그라운드 업데이트 확인 헬퍼 (root · pkexec/sudo 무비번)
#
# 인자를 받지 않는다. apt-get update 로 목록을 갱신한 뒤, 업그레이드 가능한
# 패키지 개수와 이름만 표준출력으로 알려 준다. 그 밖의 일은 하지 않는다.
#   polkit  : uk.opencard.mungtaengi.updater.check (allow_active=yes, 무인증)
#   sudoers : /etc/sudoers.d/mungtaengi-updater-check (NOPASSWD, %sudo)
#
# 출력(한 줄에 KEY=VALUE):
#   MUNGTAENGI_CHECK_UPDATE=0|1     (apt-get update 성공 여부)
#   MUNGTAENGI_UPGRADABLE=<개수>
#   MUNGTAENGI_PACKAGE=<패키지명>   (업그레이드 가능한 패키지마다 한 줄)
#   MUNGTAENGI_CHECK_ERROR=<메시지> (실패 시)
set -u

export DEBIAN_FRONTEND=noninteractive
export LC_ALL=C.UTF-8
export LANG=C.UTF-8
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games

if [ "$(id -u)" -ne 0 ]; then
    echo "이 스크립트는 관리자 권한(pkexec 또는 sudo)으로 실행해야 합니다." >&2
    exit 1
fi

if ! apt-get update -qq >/dev/null 2>&1; then
    echo "MUNGTAENGI_CHECK_UPDATE=1"
    echo "MUNGTAENGI_UPGRADABLE=0"
    echo "MUNGTAENGI_CHECK_ERROR=apt-get update 실패"
    exit 0
fi

sim="$(apt-get -s --with-new-pkgs upgrade 2>/dev/null)"
count="$(printf '%s\n' "$sim" | grep -c '^Inst ' || true)"

echo "MUNGTAENGI_CHECK_UPDATE=0"
echo "MUNGTAENGI_UPGRADABLE=${count}"
printf '%s\n' "$sim" | sed -n 's/^Inst \([^ ]*\) .*/MUNGTAENGI_PACKAGE=\1/p'
exit 0
