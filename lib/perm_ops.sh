# Tao thu muc, dat chu so huu, nhom so huu va quyen truy cap.
dir_perm() (
    directory=$1
    owner=$2
    group=$3
    mode=$4

    if ! getent passwd "$owner" >/dev/null; then
        printf 'Loi: tai khoan %s chua ton tai.\n' "$owner" >&2
        return 1
    fi

    if ! getent group "$group" >/dev/null; then
        printf 'Loi: nhom %s chua ton tai.\n' "$group" >&2
        return 1
    fi

    current_path=$directory
    while [ -n "$current_path" ]; do
        if [ -L "$current_path" ]; then
            printf 'Loi: duong dan di qua lien ket mem: %s\n' \
                "$current_path" >&2
            return 1
        fi
        current_path=${current_path%/*}
    done

    umask 077
    mkdir -p "$directory" || return 1
    chown "$owner:$group" "$directory" || return 1
    chmod "$mode" "$directory" || return 1
    return 0
)
