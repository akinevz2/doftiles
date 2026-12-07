#!/bin/bash
# Proves the four checks of the rigor guard (depends/.local/bin/rigor) on
# failing and passing samples. Run it after changing the guard: sh depends/.local/share/rigor/proof.sh
set -uo pipefail
RIGOR=/home/kine/dots/depends/.local/bin/rigor
DOTS="$(cd "$(dirname "$0")/../../../.." && pwd)"
T=$(mktemp -d /tmp/opencode/rigor-sample.XXXXXX)
fail=0
check() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got [$2] want [$3]"; fail=1; fi; }

new_repo() {
    rm -rf "$T"/* "$T"/.git
    git -C "$T" init -q
    cp "$DOTS/Makefile" "$DOTS/README.md" "$T/"
    git -C "$T" add -A
    git -C "$T" -c user.name=sample -c user.email=sample@example.invalid commit -q -m base
}
out() { sh "$RIGOR" "$T" 2>&1; }
count() { out | grep -cE "$1"; }

# ---- the clean sample: everything passes ----
new_repo
check "clean sample: four checks pass" "$(count '^ok ')" 4
check "clean sample: nothing fails" "$(count '^FAIL ')" 0
check "clean sample exits 0" "$(out >/dev/null; echo $?)" 0

# ---- check 1 and 2: a tracked credentials file and a unit with a home path ----
mkdir -p "$T/a" "$T/units"
printf '{"token":"x"}\n' > "$T/a/credentials.json"
printf 'ExecStart=/home/alice/bin/x\n' > "$T/units/one.service"
git -C "$T" add -A && git -C "$T" -c user.name=sample -c user.email=sample@example.invalid commit -q -m bad
check "credentials: a tracked credentials.json fails" "$(count '^FAIL tracked-credentials:')" 1
check "credentials: the file is named" "$(count 'a/credentials.json')" 1
check "home path: a written-out /home/<name>/ fails" "$(count '^FAIL unit-home-paths:')" 1
check "home path: file and line are named" "$(count 'units/one.service:1:')" 1
check "the two failures do not affect the other checks" "$(count '^ok ')" 2
check "the sample exits 1" "$(out >/dev/null; echo $?)" 1
rm "$T/a/credentials.json" "$T/units/one.service"
printf 'ExecStart=%%h/.local/bin/x\n' > "$T/units/one.service"
git -C "$T" add -A && git -C "$T" -c user.name=sample -c user.email=sample@example.invalid commit -q -m good
check "home path: the %h form passes" "$(count '^ok   unit-home-paths')" 1
check "credentials: an untracked copy does not trip the guard" "$(count '^ok   tracked-credentials')" 1

# ---- check 3: a make command in the README that is not a target ----
cp "$DOTS/README.md" "$T/README.md"
printf '\nmake no-such-target\n' >> "$T/README.md"
check "readme targets: an unknown target fails and is named" "$(count '^FAIL readme-make-targets:.* no-such-target')" 1
cp "$DOTS/README.md" "$T/README.md"
printf 'See `make stow` and `make all`.\n' >> "$T/README.md"
check "readme targets: targets defined together on one line pass" "$(count '^ok   readme-make-targets')" 1

# ---- check 4: a reload recipe that no longer skips the X server ----
sed -i 's/check-x-server|xwayland) :;;/check-x-server) :;;/' "$T/Makefile"
check "livereload: a recipe that restarts xwayland fails" "$(count '^FAIL livereload-keeps-x-server')" 1
cp "$DOTS/Makefile" "$T/Makefile"
check "livereload: the real recipe passes" "$(count '^ok   livereload-keeps-x-server')" 1

rm -rf "$T"
exit $fail
