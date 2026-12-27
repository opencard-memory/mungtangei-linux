# /etc/profile.d/mungtaengi-uac.sh — 뭉탱이 UAC: 데스크톱 터미널의 sudo 를 Windows UAC 스타일 창으로
#
#  · DISPLAY(WAYLAND_DISPLAY 포함) 가 있는 그래픽 세션에서만 동작
#  · root(EUID 0) 가 아니고, 표준입력이 터미널(TTY) 인 대화형 호출에만 동작
#  · -n / -S / -l / -v / -k / -K / -h / -V / --help / --version 등 비대화형·조회 옵션이
#    하나라도 있으면 원래 /usr/bin/sudo 로 그대로 통과 (OOBE 의 sudo -n, check-updates.sh, SSH, 비GUI TTY 안전)
#  · 일반 sudo <cmd>:
#       - 비밀번호 없이 sudo 가 되면(NOPASSWD 또는 유효한 timestamp)
#           mungtaengi-uac --confirm  → [예] 면 command sudo "$@"
#       - 비밀번호가 필요하면
#           SUDO_ASKPASS=sudo-askpass command sudo -A "$@"
#           → sudo 가 띄우는 mungtaengi-uac --askpass 창(비밀번호 입력란 + [예]/[아니요])
#  · /etc/bash.bashrc 에서도 이 파일을 source 한다 (비로그인 대화형 셸용).

if [ -n "${MUNGTAENGI_UAC_SH_LOADED:-}" ]; then
    return 0 2>/dev/null || exit 0
fi
MUNGTAENGI_UAC_SH_LOADED=1

_mungtaengi_uac_available() {
    [ -x /usr/bin/mungtaengi-uac ] || return 1
    [ -x /usr/lib/mungtaengi-uac/sudo-askpass ] || return 1
    [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] || return 1
    [ "$(id -u)" -ne 0 ] || return 1
    [ -t 0 ] || return 1
    [ -x /usr/bin/sudo ] || return 1
}

# 0 을 돌려주면 "UAC 없이 원래 sudo 로" (비대화형/조회 옵션 또는 인자 없음)
_mungtaengi_uac_plain_sudo() {
    [ "$#" -eq 0 ] && return 0
    for _mungtaengi_arg in "$@"; do
        case "${_mungtaengi_arg}" in
            --) break ;;
            -n|-S|-l|-v|-k|-K|-h|-V|--help|--version|--list|--validate|--reset-timestamp|--remove-timestamp|--login|--edit|--other-user)
                return 0 ;;
            --help=*|--version=*|--list=*|--validate=*|--other-user=*|--login=*|--edit=*)
                return 0 ;;
            -[!-]*)
                # 짧은 옵션 묶음(-nk, -Sk 등)에 비대화형/조회 옵션이 들어 있으면 원래 sudo 로
                case "${_mungtaengi_arg#-}" in
                    *[nSlvkKhV]*) return 0 ;;
                esac ;;
        esac
    done
    return 1
}

_mungtaengi_uac_cmdline() {
    _mungtaengi_line="sudo"
    for _mungtaengi_a in "$@"; do
        case "${_mungtaengi_a}" in
            *[!A-Za-z0-9_./:=@%+-]*|'')
                _mungtaengi_line="${_mungtaengi_line} '${_mungtaengi_a}'" ;;
            *)
                _mungtaengi_line="${_mungtaengi_line} ${_mungtaengi_a}" ;;
        esac
    done
    printf '%s' "${_mungtaengi_line}"
}

sudo() {
    if _mungtaengi_uac_available && ! _mungtaengi_uac_plain_sudo "$@"; then
        _mungtaengi_cmd="$(_mungtaengi_uac_cmdline "$@")"
        if /usr/bin/sudo -n true 2>/dev/null; then
            # 비밀번호 없이 통과하는 사용자(NOPASSWD 또는 유효한 timestamp) → 동의 창만 띄운다
            MUNGTAENGI_UAC_CMD="${_mungtaengi_cmd}" \
                /usr/bin/mungtaengi-uac --confirm --app "sudo" --publisher "Mungtaengi Linux" \
                --title "사용자 계정 컨트롤" --cmd "${_mungtaengi_cmd}" || return 1
            command /usr/bin/sudo "$@"
            return $?
        fi
        # 비밀번호가 필요한 사용자 → sudo -A 가 askpass(mungtaengi-uac --askpass)로 비밀번호를 묻는다
        MUNGTAENGI_UAC_CMD="${_mungtaengi_cmd}" \
        SUDO_ASKPASS=/usr/lib/mungtaengi-uac/sudo-askpass \
            command /usr/bin/sudo -A "$@"
        return $?
    fi
    command /usr/bin/sudo "$@"
}
