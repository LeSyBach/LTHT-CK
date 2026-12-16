# Tao nhom voi GID yeu cau hoac de NetBSD tu cap GID.
group_add() {
    group_name=$1
    requested_gid=$2

    if group_entry=$(getent group "$group_name"); then
        actual_gid=$(printf '%s\n' "$group_entry" | cut -d ':' -f 3)

        if [ "$requested_gid" = "-" ] || [ "$requested_gid" = "$actual_gid" ]; then
            printf 'Bo qua: nhom %s da ton tai voi GID %s.\n' \
                "$group_name" "$actual_gid"
            return 2
        fi

        printf 'Loi: nhom %s dang co GID %s, yeu cau GID %s.\n' \
            "$group_name" "$actual_gid" "$requested_gid" >&2
        return 1
    fi

    if [ "$requested_gid" = "-" ]; then
        groupadd "$group_name" || return 1
    else
        groupadd -g "$requested_gid" "$group_name" || return 1
    fi

    return 0
}

# Xoa nhom sau khi kiem tra nhom khong con duoc tai khoan nao su dung.
group_del() (
    group_name=${1-}

    case "$group_name" in
        ''|[!a-z_]*|*[!a-z0-9_-]*)
            printf '%s\n' 'Loi: ten nhom khong hop le.' >&2
            return 1
            ;;
    esac

    if group_entry=$(getent group "$group_name"); then
        group_gid=$(printf '%s\n' "$group_entry" | cut -d ':' -f 3)
        members=$(printf '%s\n' "$group_entry" | cut -d ':' -f 4)
    else
        lookup_status=$?
        if [ "$lookup_status" -eq 2 ]; then
            printf 'Bo qua: nhom %s khong ton tai.\n' "$group_name"
            return 2
        fi

        printf 'Loi: khong tra cuu duoc nhom %s.\n' "$group_name" >&2
        return 1
    fi

    if [ "$group_gid" = 0 ] || [ -n "$members" ]; then
        printf 'Loi: nhom %s co GID 0 hoac con thanh vien bo sung.\n' \
            "$group_name" >&2
        return 1
    fi

    accounts=$(getent passwd) || return 1
    primary_user=$(printf '%s\n' "$accounts" |
        awk -F ':' -v gid="$group_gid" '$4 == gid { print $1; exit }') ||
        return 1

    if [ -n "$primary_user" ]; then
        printf 'Loi: %s van dung %s lam nhom chinh.\n' \
            "$primary_user" "$group_name" >&2
        return 1
    fi

    groupdel "$group_name" || return 1
    printf 'Da xoa nhom %s.\n' "$group_name"
    return 0
)
