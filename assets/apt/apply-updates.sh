#!/bin/sh
# 뭉탱이 업데이터 — 관리자(pkexec) 권한으로 실행되는 업데이트 헬퍼
# apt-get update && apt-get --with-new-pkgs upgrade 를 실행하고 진행 로그를 그대로 흘려보낸다.
#   --with-new-pkgs: mungtaengi-release 가 새 의존성(Wine·OBS Studio 등)을 끌어올 때
#   일반 upgrade 처럼 kept back 으로 넘기지 않고 새 패키지까지 함께 설치한다.
set -u

export DEBIAN_FRONTEND=noninteractive
export LC_ALL=C.UTF-8
export LANG=C.UTF-8
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games

if [ "$(id -u)" -ne 0 ]; then
    echo "이 스크립트는 관리자 권한(pkexec 또는 sudo)으로 실행해야 합니다." >&2
    exit 1
fi

# stdout/stderr 줄 버퍼링을 꺼서 GUI 로그에 바로바로 뜨게 한다 (stdbuf 가 있으면)
run_live() {
    if command -v stdbuf >/dev/null 2>&1; then
        stdbuf -oL -eL "$@"
    else
        "$@"
    fi
}

echo "== 뭉탱이 업데이터: apt-get update =="
run_live apt-get update
rc_update=$?
if [ "$rc_update" -ne 0 ]; then
    echo "== apt-get update 실패 (exit $rc_update) — 빨개맨! =="
    exit "$rc_update"
fi

echo "== 뭉탱이 업데이터: apt-get upgrade (--with-new-pkgs) =="
run_live apt-get -y \
    -o Dpkg::Options::=--force-confdef \
    -o Dpkg::Options::=--force-confold \
    --with-new-pkgs \
    upgrade
rc_upgrade=$?
if [ "$rc_upgrade" -ne 0 ]; then
    echo "== apt-get upgrade 실패 (exit $rc_upgrade) — 빨개맨! =="
    exit "$rc_upgrade"
fi

echo "== 뭉탱이 업데이터: 끝! 오옹 나이스! 정품 맞아~ =="
exit 0
