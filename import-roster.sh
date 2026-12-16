#!/bin/sh

input=''

while getopts 'f:' option; do
    case "$option" in
        f)
            input=$OPTARG
            ;;
        *)
            printf 'Cach dung: sh import-roster.sh -f FILE.csv\n' >&2
            exit 2
            ;;
    esac
done
shift "$((OPTIND - 1))"

if [ -z "$input" ] || [ "$#" -ne 0 ]; then
    printf 'Cach dung: sh import-roster.sh -f FILE.csv\n' >&2
    exit 2
fi

if [ ! -f "$input" ] || [ ! -r "$input" ]; then
    printf 'Loi: khong doc duoc file CSV %s.\n' "$input" >&2
    exit 2
fi

base_dir=$(CDPATH= cd -P "$(dirname "$0")" && pwd) || exit 2

LC_ALL=C awk -f "$base_dir/lib/roster.awk" < "$input"