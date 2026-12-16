# Tao tai khoan va thu muc home, gan nhom chinh va nhom bo sung neu co.
user_provision() (
    username=$1
    full_name=$2
    primary_group=$3
    secondary_group=$4
    home_dir=$5
    login_shell=$6

    if getent passwd "$username" >/dev/null; then
        printf 'Bo qua: tai khoan %s da ton tai.\n' "$username"
        return 2
    fi

    if ! getent group "$primary_group" >/dev/null; then
        printf 'Loi: nhom chinh %s chua ton tai.\n' "$primary_group" >&2
        return 1
    fi

    if [ -e "$home_dir" ] || [ -L "$home_dir" ]; then
        printf 'Loi: duong dan home %s da ton tai.\n' "$home_dir" >&2
        return 1
    fi

    set -- -m -c "$full_name" -g "$primary_group" \
        -d "$home_dir" -s "$login_shell"

    if [ -n "$secondary_group" ] && [ "$secondary_group" != "-" ]; then
        if ! getent group "$secondary_group" >/dev/null; then
            printf 'Loi: nhom bo sung %s chua ton tai.\n' "$secondary_group" >&2
            return 1
        fi
        set -- "$@" -G "$secondary_group"
    fi

    useradd "$@" "$username" || return 1
    return 0
)

# Them tai khoan vao nhom bo sung va giu cac nhom hien co.
user_add_group() (
    username=$1
    group_name=$2

    if ! getent passwd "$username" >/dev/null; then
        printf 'Loi: tai khoan %s chua ton tai.\n' "$username" >&2
        return 1
    fi

    if ! group_entry=$(getent group "$group_name"); then
        printf 'Loi: nhom %s chua ton tai.\n' "$group_name" >&2
        return 1
    fi

    group_gid=$(printf '%s\n' "$group_entry" | cut -d ':' -f 3)
    if ! current_gids=$(id -G "$username"); then
        printf 'Loi: khong doc duoc cac nhom cua %s.\n' "$username" >&2
        return 1
    fi

    case " $current_gids " in
        *" $group_gid "*)
            printf 'Bo qua: %s da thuoc nhom %s.\n' "$username" "$group_name"
            return 2
            ;;
    esac

    usermod -G "$group_name" "$username" || return 1
    return 0
)

# Xoa tai khoan va giu lai thu muc home.
user_delete_keep_home() (
    username=${1-}

    case "$username" in
        ''|[!a-z_]*|*[!a-z0-9_-]*)
            printf '%s\n' 'Loi: ten tai khoan khong hop le.' >&2
            return 1
            ;;
    esac

    if account=$(getent passwd "$username"); then
        user_uid=$(printf '%s\n' "$account" | cut -d ':' -f 3)
    else
        lookup_status=$?
        if [ "$lookup_status" -eq 2 ]; then
            printf 'Bo qua: tai khoan %s khong ton tai.\n' "$username"
            return 2
        fi

        printf 'Loi: khong tra cuu duoc tai khoan %s.\n' "$username" >&2
        return 1
    fi

    if [ "$user_uid" = 0 ]; then
        printf 'Loi: tu choi xoa tai khoan co UID 0.\n' >&2
        return 1
    fi

    userdel -p no "$username" || return 1
    printf 'Da xoa tai khoan %s va giu lai thu muc home.\n' "$username"
    return 0
)
