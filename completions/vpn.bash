_vpn() {
    local cur
    cur="${COMP_WORDS[COMP_CWORD]}"
    if [ "$COMP_CWORD" -eq 1 ]
    then
        COMPREPLY=( $(compgen -W "on off status edit update engine setup help version" -- "$cur") )
        return 0
    fi
    if [ "${COMP_WORDS[1]}" = engine ]
    then
        COMPREPLY=( $(compgen -W "status install" -- "$cur") )
    fi
}
complete -o default -F _vpn vpn
