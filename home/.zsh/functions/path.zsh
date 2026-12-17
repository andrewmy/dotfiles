# Reads optional_paths from ~/.zshrc.
path_check() {
    local p
    for p in $optional_paths; do
        if [[ -d $p ]]; then
            print -P "%F{green}ok%f       $p"
        else
            print -P "%F{red}missing%f  $p"
        fi
    done
}
