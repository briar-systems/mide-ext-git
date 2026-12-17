#!/bin/sh
# runs a planned rebase in a throwaway repository and checks what it made. local only:
# sh test/unit/rebase.sh from the extension's folder
set -eu
root=$(pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export GIT_AUTHOR_NAME=Ada GIT_AUTHOR_EMAIL=ada@example.com GIT_COMMITTER_NAME=Ada GIT_COMMITTER_EMAIL=ada@example.com
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
# no editor may open, and a person's own sequence editor must not be the one run
export EDITOR=false VISUAL=false GIT_EDITOR=false GIT_SEQUENCE_EDITOR=false

cd "$work" && git init -q -b main r && cd r
for n in base one two three four five; do printf '%s\n' "$n" > "$n.txt" && git add . && git commit -q -m "$n" -m "body of $n"; done
base=$(git rev-parse HEAD~5)

# the list, as the planner reads it
cd "$root"
printf '%s\n' "$base" | mide ext run test/unit/rebase_range.mevl > "$work/range"
cd "$work/r" && tr '\n' '\0' < "$work/range" | xargs -0 git > "$work/list"

# a change left in the folder is stashed around the rebase
printf "left\n" >> base.txt

# the edits: five reworded with quotes and lines, three dropped, four squashed into two,
# one fixed up into five, and five moved first
cd "$root"
printf '%s\n%s\n' "$base" "$work/list" | mide ext run test/unit/rebase_plan.mevl > "$work/plan"
cd "$work/r"
editor=$(tr '\0' '\n' < "$work/plan" | head -n 1)
tail -c +$((${#editor} + 2)) "$work/plan" | GIT_SEQUENCE_EDITOR="$editor" xargs -0 git

got=$(git log --format='%s|%b' --reverse "$base..HEAD" | tr '\n' '~')
want="five's 'new' \"name\"|  indented \\ line~\$HOME \`x\` %s~~two|body of two~~four~~body of four~~"
if [ "$got" != "$want" ]; then
    printf 'got:  %s\nwant: %s\n' "$got" "$want"
    exit 1
fi
[ "$(git ls-files | tr '\n' ' ')" = "base.txt five.txt four.txt one.txt two.txt " ] || { git ls-files; exit 1; }
[ "$(git diff --name-only)" = "base.txt" ] || { echo "the change in the folder was lost"; exit 1; }
echo "rebase: ok"
