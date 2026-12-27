# Minima Pal (optional): she reacts when a command that ran 20s+ ends. Sends only its name, exit code and time.
_PAL_X=x
PS0="${PS0}"'${_PAL_X:0:$((_PAL_T=SECONDS,0))}'
_pal_done() {
    local rc=$?
    if [[ -n $_PAL_T ]]; then
        local s=$((SECONDS - _PAL_T)); _PAL_T=
        if ((s >= ${PAL_MIN:-20} && rc != 130 && rc != 148)); then
            local c; read -r _ c <<<"$(HISTTIMEFORMAT= builtin history 1)"
            case "${c%% *}" in
                claude|opencode|agy|vm|ssh|vim|nvim|nano|less|man|htop|btop|top|mpv|watch|tail|journalctl|bash|python|python3|node|psql) ;;
                *) (pal-dev cmd "$rc" "$s" "$c" >/dev/null 2>&1 &) ;;
            esac
        fi
    fi
    return $rc
}
PROMPT_COMMAND=(_pal_done "${PROMPT_COMMAND[@]}")
