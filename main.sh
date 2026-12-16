#!/bin/sh

PATH=/usr/sbin:/usr/bin:/sbin:/bin
export PATH

input=''

while getopts 'f:' option; do
    case "$option" in
        f)
            input=$OPTARG
            ;;
        *)
            printf 'Cach dung: sh main.sh -f FILE.conf\n' >&2
            exit 2
            ;;
    esac
done
shift "$((OPTIND - 1))"

if [ -z "$input" ] || [ "$#" -ne 0 ]; then
    printf 'Cach dung: sh main.sh -f FILE.conf\n' >&2
    exit 2
fi

if [ "$(id -u)" -ne 0 ]; then
    printf 'Hay chay bang quyen root.\n' >&2
    exit 2
fi

base_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd) || exit 2

. "$base_dir/lib/parser.sh" || exit 2
. "$base_dir/lib/group_ops.sh" || exit 2
. "$base_dir/lib/user_ops.sh" || exit 2
. "$base_dir/lib/perm_ops.sh" || exit 2

# Kiem tra toan bo file truoc khi thuc hien tac vu dau tien.
tasks=$(parse_tasks "$input") || exit 2

succeeded=0
skipped=0
failed=0

# Doc tung tac vu da kiem tra va goi ham xu ly tuong ung.
while IFS='|' read -r line_number operation target field2 field3 field4 field5 field6; do
    case "$operation" in
        GROUP_ADD)
            group_add "$target" "$field2"
            result=$?
            ;;
        USER_PROVISION)
            user_provision "$target" "$field2" "$field3" \
                "$field4" "$field5" "$field6"
            result=$?
            ;;
        DIR_PERM)
            dir_perm "$target" "$field2" "$field3" "$field4"
            result=$?
            ;;
        USER_MOD)
            user_add_group "$target" "$field3"
            result=$?
            ;;
        USER_DEL)
            user_delete_keep_home "$target"
            result=$?
            ;;
        GROUP_DEL)
            group_del "$target"
            result=$?
            ;;
        *)
            printf 'Dong %s: thao tac chua duoc ho tro: %s\n' \
                "$line_number" "$operation" >&2
            result=1
            ;;
    esac

    case "$result" in
        0)
            succeeded=$((succeeded + 1))
            printf 'Dong %s: %s %s thanh cong.\n' \
                "$line_number" "$operation" "$target"
            ;;
        2)
            skipped=$((skipped + 1))
            ;;
        *)
            failed=$((failed + 1))
            printf 'Dong %s: %s %s that bai.\n' \
                "$line_number" "$operation" "$target" >&2
            ;;
    esac
done <<EOF
$tasks
EOF

printf 'Thanh cong: %s | Bo qua: %s | Loi: %s\n' \
    "$succeeded" "$skipped" "$failed"

if [ "$failed" -gt 0 ]; then
    exit 1
fi

exit 0
