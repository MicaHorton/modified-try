#!/bin/sh

TRY_TOP="${TRY_TOP-$(git rev-parse --show-toplevel --show-superproject-working-tree 2>/dev/null || echo "${0%/*}")}"
TRY="$TRY_TOP/try"

cleanup() {
    cd /

    if [ -d "$try_workspace" ]
    then
        rm -rf "$try_workspace" >/dev/null 2>&1
    fi

    if [ -d "$try_example_dir" ]
    then
        rm -rf "$try_example_dir"
    fi
}

trap 'cleanup' EXIT

try_workspace="$(mktemp -d)"
cd "$try_workspace" || exit 9

printf 'one\ntwo\nthree\n' >modified.txt
echo 'bye' >deleted.txt
touch target

try_example_dir=$(mktemp -d)
"$TRY" -N "$try_example_dir" "echo four >>modified.txt; echo hi >added.txt; rm deleted.txt; rm target; mkdir target; mkdir new_dir" || exit 1
"$TRY" diff "$try_example_dir" >diff.out || exit 2

cat diff.out

# Modified file gets a real unified diff
grep -qx -e "--- a$PWD/modified.txt"   diff.out || exit 3
grep -qx -e "+++ b$PWD/modified.txt"   diff.out || exit 4
grep -qx -e "+four"                    diff.out || exit 5

# Added and deleted files diff against /dev/null
grep -qx -e "+++ b$PWD/added.txt"      diff.out || exit 6
grep -qx -e "+hi"                      diff.out || exit 7
grep -qx -e "--- a$PWD/deleted.txt"    diff.out || exit 8
grep -qx -e "-bye"                     diff.out || exit 9

# Non-file changes are described
grep -qx -e "Replaced with directory: $PWD/target" diff.out || exit 10
grep -qx -e "Created directory: $PWD/new_dir"      diff.out || exit 11

# An empty sandbox reports no changes
empty_dir=$(mktemp -d)
mkdir "$empty_dir/upperdir"
"$TRY" diff "$empty_dir" >/dev/null && exit 12
rm -rf "$empty_dir"
exit 0
