# Shared by import-wallpaper and set-avatar, not run by itself.
# take_picture ADDRESS: finds the dropped or chosen picture, a file:// or http(s)://
# address or a path. Sets $src to the file and $ext to its type.
# The caller defines fail MESSAGE, which has to exit.
take_picture() {
    # shellcheck disable=SC2001
    case ${1:-} in
        file://*) src=$(printf '%b' "$(sed 's|^file://[^/]*||; s/\\/\\\\/g; s/%\([0-9A-Fa-f][0-9A-Fa-f]\)/\\x\1/g' <<< "$1")") ;;
        http://*|https://*)
            src=$(mktemp --tmpdir rice-XXXXXX)
            trap 'rm -f -- "$src"' EXIT
            curl -sfL --max-time 60 --max-filesize 100M -o "$src" -- "$1" || fail "The download failed." ;;
        /*) src=$1 ;;
        *) fail "Drop a picture file or a picture from a web page." ;;
    esac
    [[ -f $src ]] || fail "File not found."
    case $(file --brief --dereference --mime-type -- "$src") in
        image/jpeg) ext=jpg ;;
        image/png) ext=png ;;
        image/webp) ext=webp ;;
        *) fail "Only JPG, PNG and WebP work." ;;
    esac
}
