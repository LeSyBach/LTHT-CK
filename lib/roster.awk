BEGIN {
    FS = ","
}

function fail(message) {
    printf "Dong %d: %s\n", NR, message > "/dev/stderr"
    invalid = 1
}

function valid_name(value, limit) {
    return value ~ /^[a-z_][a-z0-9_-]*$/ && length(value) <= limit
}

function remember_group(name) {
    if (name != "-" && !(name in seen_groups)) {
        seen_groups[name] = 1
        groups[++group_count] = name
    }
}

{
    if (NR == 1) sub(/^\357\273\277/, "", $0)
    sub(/\r$/, "", $0)

    if (NR == 1) {
        if ($0 != "username,full_name,class,role") {
            fail("Can tieu de username,full_name,class,role")
            exit 2
        }
        next
    }

    if ($0 ~ /^[ \t]*$/) next

    if (NF != 4 || $0 ~ /"/) {
        fail("Can dung 4 cot CSV khong co dau nhay kep")
        next
    }

    username = $1
    full_name = $2
    primary_group = $3
    secondary_group = ($4 == "" ? "-" : $4)

    if (!valid_name(username, 16) || !valid_name(primary_group, 31) ||
        (secondary_group != "-" && !valid_name(secondary_group, 31))) {
        fail("Ten tai khoan hoac ten nhom khong hop le")
        next
    }

    if (full_name == "" || length(full_name) > 128 ||
        full_name ~ /[:|[:cntrl:]]/) {
        fail("Ho ten khong hop le")
        next
    }

    if (username in seen_users) {
        fail("Ten tai khoan bi trung: " username)
        next
    }

    seen_users[username] = 1
    remember_group(primary_group)
    remember_group(secondary_group)

    users[++user_count] = "USER_PROVISION:" username ":" full_name ":" \
        primary_group ":" secondary_group ":/home/" username ":/bin/sh"
}

END {
    if (invalid) exit 2

    if (user_count == 0) {
        print "CSV khong co tai khoan nao." > "/dev/stderr"
        exit 2
    }

    for (i = 1; i <= group_count; i++) print "GROUP_ADD:" groups[i] ":-"
    for (i = 1; i <= user_count; i++) print users[i]
}