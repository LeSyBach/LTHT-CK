# Doc file .conf, kiem tra cu phap va xuat danh sach tac vu neu ca file hop le.
parse_tasks() {
    if [ "$#" -ne 1 ] || [ ! -f "$1" ] || [ ! -r "$1" ]; then
        printf '%s\n' 'Can mot file tac vu co the doc duoc.' >&2
        return 2
    fi

    LC_ALL=C awk -F ':' '
        # Bo dau cach va tab o hai dau mot truong du lieu.
        function trim(value) {
            sub(/^[ \t]+/, "", value)
            sub(/[ \t]+$/, "", value)
            return value
        }

        # In loi kem so dong va danh dau file khong hop le.
        function fail(message) {
            printf "Dong %d: %s\n", NR, message > "/dev/stderr"
            invalid = 1
        }

        {
            sub(/\r$/, "", $0)
            if ($0 ~ /^[ \t]*(#|$)/) next

            operation = trim($1)

            if (operation == "GROUP_DEL") {
                group = trim($2)

                if (NF != 2 || group !~ /^[a-z_][a-z0-9_-]*$/ || length(group) > 31) {
                    fail("Cu phap dung: GROUP_DEL:ten_nhom")
                    next
                }

                tasks[++count] = NR "|" operation "|" group
                next
            }

            if (operation == "USER_DEL") {
                username = trim($2)

                if (NF != 2 || username !~ /^[a-z_][a-z0-9_-]*$/ ||
                    length(username) > 16) {
                    fail("Cu phap dung: USER_DEL:ten_tai_khoan")
                    next
                }

                tasks[++count] = NR "|" operation "|" username
                next
            }

            if (operation == "USER_MOD") {
                if (NF != 4) {
                    fail("Cu phap dung: USER_MOD:ten_user:ADD_GROUP:ten_nhom")
                    next
                }

                username = trim($2)
                action = trim($3)
                group = trim($4)

                if (action != "ADD_GROUP") {
                    fail("USER_MOD hien chi ho tro ADD_GROUP")
                    next
                }

                if (username !~ /^[a-z_][a-z0-9_-]*$/ || length(username) > 16 ||
                    group !~ /^[a-z_][a-z0-9_-]*$/ || length(group) > 31) {
                    fail("Ten tai khoan hoac ten nhom khong hop le")
                    next
                }

                tasks[++count] = NR "|" operation "|" username "|" action "|" group
                next
            }

            if (operation == "DIR_PERM") {
                if (NF != 5) {
                    fail("Cu phap dung: DIR_PERM:duong_dan:chu_so_huu:nhom:quyen")
                    next
                }

                directory = trim($2)
                owner = trim($3)
                group = trim($4)
                mode = trim($5)

                if (directory !~ /^\/[A-Za-z0-9_.-]+(\/[A-Za-z0-9_.-]+)*$/ ||
                    directory ~ /(^|\/)\.\.?($|\/)/) {
                    fail("Can duong dan tuyet doi, khong co thanh phan . hoac ..")
                    next
                }

                if (owner !~ /^[a-z_][a-z0-9_-]*$/ || length(owner) > 16 ||
                    group !~ /^[a-z_][a-z0-9_-]*$/ || length(group) > 31) {
                    fail("Ten chu so huu hoac nhom khong hop le")
                    next
                }

                if (mode !~ /^[0-7][0-7][0-7][0-7]?$/) {
                    fail("Quyen phai gom 3 hoac 4 chu so tu 0 den 7")
                    next
                }

                tasks[++count] = NR "|" operation "|" directory "|" owner "|" group "|" mode
                next
            }

            if (operation == "USER_PROVISION") {
                if (NF != 7) {
                    fail("Can 7 truong: USER_PROVISION:user:ho_ten:nhom_chinh:nhom_phu:home:shell")
                    next
                }

                username = trim($2)
                full_name = trim($3)
                primary_group = trim($4)
                secondary_group = trim($5)
                home_dir = trim($6)
                login_shell = trim($7)

                if (username !~ /^[a-z_][a-z0-9_-]*$/ || length(username) > 16) {
                    fail("Ten dang nhap khong hop le")
                    next
                }

                if (full_name == "" || length(full_name) > 128 ||
                    full_name ~ /[|[:cntrl:]]/) {
                    fail("Ho ten khong hop le")
                    next
                }

                if (primary_group !~ /^[a-z_][a-z0-9_-]*$/ ||
                    length(primary_group) > 31) {
                    fail("Nhom chinh khong hop le")
                    next
                }

                if (secondary_group != "" && secondary_group != "-" &&
                    (secondary_group !~ /^[a-z_][a-z0-9_-]*$/ ||
                     length(secondary_group) > 31)) {
                    fail("Nhom bo sung khong hop le")
                    next
                }

                if (home_dir != "/home/" username || login_shell != "/bin/sh") {
                    fail("Ban nay dung home /home/ten_user va shell /bin/sh")
                    next
                }

                tasks[++count] = NR "|" operation "|" username "|" full_name "|" \
                    primary_group "|" secondary_group "|" home_dir "|" login_shell
                next
            }

            if (operation != "GROUP_ADD") {
                fail("Thao tac chua duoc ho tro: " operation)
                next
            }

            if (NF != 3) {
                fail("Cu phap dung: GROUP_ADD:ten_nhom:gid")
                next
            }

            group = trim($2)
            gid = trim($3)

            if (group !~ /^[a-z_][a-z0-9_-]*$/ || length(group) > 31) {
                fail("Ten nhom khong hop le")
                next
            }

            if (gid != "-") {
                if (gid !~ /^[0-9]+$/ || gid + 0 < 1 || gid + 0 > 2147483647) {
                    fail("GID phai la so tu 1 den 2147483647 hoac dau -")
                    next
                }
                gid = sprintf("%.0f", gid + 0)
            }

            tasks[++count] = NR "|" operation "|" group "|" gid
        }

        END {
            if (invalid) exit 2
            if (count == 0) {
                print "File khong co tac vu." > "/dev/stderr"
                exit 2
            }

            for (i = 1; i <= count; i++) print tasks[i]
        }
    ' < "$1"
}
