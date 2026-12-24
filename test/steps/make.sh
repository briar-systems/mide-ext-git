#!/bin/sh
# writes the program fixtures of each test/steps/<name>.steps into test/<name>.test: plays the
# steps, runs each git look the extension started in a repository built here, and puts what
# git wrote in front of the steps, until every command line has its fixture. a command that
# changes something is taken to go well. then writes the .out files. local only, with the
# mide to test with: MIDE=<path> sh test/steps/make.sh from the extension's folder
set -eu
mide=${MIDE:-mide}
root=$(pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export GIT_AUTHOR_NAME=Ada GIT_AUTHOR_EMAIL=ada@example.com GIT_COMMITTER_NAME=Ada GIT_COMMITTER_EMAIL=ada@example.com
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 TZ=UTC
t=1700000000
at() {
    t=$((t + 60))
    export GIT_AUTHOR_DATE="@$t +0000" GIT_COMMITTER_DATE="@$t +0000"
}

# the repository: main ahead of origin, a merged feature, a side branch, tags, a stash, a
# staged rename, a file changed in two hunks and an untracked one
git init -q --bare "$work/far.git"
git init -q -b main "$work/repo" && cd "$work/repo"
git remote add origin ../far.git
seq 1 30 > nums.txt && printf 'hello\n' > a.txt && printf 'o\n' > old.txt
git add . && at && git commit -qm "base: numbers and a" && git tag v0.1
git push -q -u origin main 2>/dev/null
git switch -q -c feat && printf 'f1\n' >> a.txt && at && git commit -qam "feat: one"
printf 'f2\n' > f.txt && git add f.txt && at && git commit -qm "feat: two" && git push -q -u origin feat 2>/dev/null
git switch -q main && sed -i 's/^5$/five/' nums.txt && at && git commit -qam "main: five"
at && git merge -q --no-ff --no-edit feat -m "Merge feat"
git switch -q -c side HEAD~1 && printf 's\n' > s.txt && git add s.txt && at && git commit -qm "side: s"
git switch -q main
for i in 1 2 3; do echo $i > r$i.txt && git add r$i.txt && at && git commit -qm "main: r$i"; done
at && git tag -a v0.2 -m "second"
echo stash > a.txt && at && git stash -q
git mv old.txt 'new name.txt'
sed -i 's/^3$/three/; s/^27$/twenty-seven/' nums.txt
printf 'new\n' > 'new file.txt'

# a word as a test script writes it: in quotes, with escapes
quoted() {
    od -An -v -tu1 | tr -s ' \n' '\n\n' | awk 'BEGIN { printf "\"" }
        $0 == "" { next }
        { n = $0 + 0
          if (n == 0) printf "\\0"; else if (n == 10) printf "\\n"; else if (n == 9) printf "\\t"
          else if (n == 34) printf "\\\""; else if (n == 92) printf "\\\\"
          else if (n >= 32 && n < 127) printf "%c", n; else printf "\\x%02x", n }
        END { printf "\"" }'
}

# a line of words as the script writes them, each plain or quoted, as nul-ended words
split_words() {
    awk 'BEGIN { RS = "\001" } {
        n = length($0); w = ""; q = 0; any = 0
        for (i = 1; i <= n; i++) {
            c = substr($0, i, 1)
            if (q && c == "\\") {
                i++; e = substr($0, i, 1)
                if (e == "n") w = w "\n"; else if (e == "t") w = w "\t"; else if (e == "r") w = w "\r"
                else if (e == "x") { w = w sprintf("%c", strtonum("0x" substr($0, i + 1, 2))); i += 2 }
                else w = w e
            } else if (c == "\"") { q = !q; any = 1 }
            else if (c == " " && !q) { if (any || w != "") printf "%s%c", w, 0; w = ""; any = 0 }
            else w = w c
        }
        if (any || w != "") printf "%s%c", w, 0
    }'
}

for steps in "$root"/test/steps/*.steps; do
    name=$(basename "$steps" .steps)
    test="$root/test/$name.test"
    fixtures="$work/$name.fixtures"
    : > "$fixtures"
    for round in 1 2 3 4 5 6 7 8; do
        { printf '# written by test/steps/make.sh from %s.steps\n\n' "$name"; cat "$fixtures"; cat "$steps"; } > "$test"
        rm -f "$root/test/$name.out"
        "$mide" ext test "$root" --write > "$work/said" 2>&1 || true
        # a test that failed says what it did, and one that ran wrote it
        [ -f "$root/test/$name.out" ] && cat "$root/test/$name.out" >> "$work/said"
        # the command lines started with no fixture
        missing=$(awk '/^start / { last = substr($0, 7) } /^ no program in the script is these words/ { print last }' "$work/said" | sed 's/ in \/[^ ]\{1,\}//; s/ env "\{0,1\}[A-Z_]*=.*$//' | sort -u)
        [ -n "$missing" ] || break
        printf '%s\n' "$missing" | while IFS= read -r words; do
            # a look is run in a copy of the repository, and a command that changes
            # something is taken to have gone well, saying nothing
            code=0
            : > "$work/out" && : > "$work/err"
            case "$words" in
                *" --no-optional-locks "*)
                    rm -rf "$work/run" && cp -a "$work/repo" "$work/run"
                    printf '%s' "$words" | split_words | (cd "$work/run" && xargs -0 env > "$work/out" 2> "$work/err") || code=$? ;;
            esac
            {
                printf 'program %s\n' "$words"
                printf 'out %s\n' "$(quoted < "$work/out")"
                [ -s "$work/err" ] && printf 'err %s\n' "$(quoted < "$work/err")"
                printf 'code %s\n\n' "$code"
            } >> "$fixtures"
        done
    done
done
"$mide" ext test "$root" --write
