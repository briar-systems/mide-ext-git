#!/bin/sh
# builds the repositories the tests read git's output from, and writes that output to test/unit/fixtures
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out="$here/fixtures"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$out"
export GIT_AUTHOR_NAME=Ada GIT_AUTHOR_EMAIL=ada@example.com GIT_COMMITTER_NAME=Ada GIT_COMMITTER_EMAIL=ada@example.com
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
t=1700000000
commit() {
    t=$((t + 60))
    GIT_AUTHOR_DATE="@$t +0000" GIT_COMMITTER_DATE="@$t +0000" git commit -q --allow-empty "$@"
}
merge() {
    t=$((t + 60))
    GIT_AUTHOR_DATE="@$t +0000" GIT_COMMITTER_DATE="@$t +0000" git merge -q --no-ff --no-edit "$@"
}
log() {
    git log --all --topo-order -z --decorate=full --format='%H%x00%P%x00%D%x00%an%x00%ae%x00%at%x00%s' > "$out/$1.log"
    git log --all --topo-order --graph --format='%s' > "$out/$1.graph"
}
init() {
    rm -rf "$work/$1" && git init -q -b main "$work/$1" && cd "$work/$1"
}

# status: ahead and behind its upstream, a conflict, a staged rename, changes, untracked files and a stash
init far
printf 'one\n' > a.txt && printf 'c\n' > c.txt && printf '1\n2\n3\n' > old.txt && printf 'x\n' > m.txt
git add . && commit -m base
cd "$work" && git clone -q far near && cd far
printf 'two\n' >> a.txt && git add a.txt && commit -m far1
commit -m far2
cd "$work/near"
git switch -q -c other && printf 'theirs\n' > c.txt && git add c.txt && commit -m theirs
git switch -q main && printf 'ours\n' > c.txt && git add c.txt && commit -m ours
git fetch -q
printf 'stash\n' > m.txt && GIT_AUTHOR_DATE="@$t +0000" GIT_COMMITTER_DATE="@$t +0000" git stash -q
git merge -q other || true
git mv old.txt 'new name.txt'
printf 'y\ny\n' > m.txt && git add m.txt && printf 'z\n' >> m.txt
printf 'two\nthree\n' >> a.txt
printf 'new\n' > 'fresh file.txt'
git status --porcelain=v2 --branch --show-stash -z > "$out/status.z"
git diff --numstat -z > "$out/numstat.z"
git diff --cached --numstat -z -M > "$out/numstat-cached.z"
git stash list -z --format='%gd%x00%H%x00%at%x00%gs' > "$out/stash.z"
git for-each-ref --format='%(refname)%00%(objectname)%00%(HEAD)%00%(upstream)%00%(upstream:remotename)%00%(upstream:remoteref)%00%(upstream:track,nobracket)%00%(committerdate:unix)%00%(subject)' refs/heads refs/remotes > "$out/refs.txt"
git remote set-url origin https://example.com/far.git
git remote add mirror https://example.com/mirror.git
git remote set-url --push mirror ssh://example.com/mirror.git
git remote -v > "$out/remotes.txt"

# graphs: each history's log, and git's own drawing of it to hold the lanes up against

init linear
commit -m one && commit -m two && commit -m three
log linear

# a feature branch merged, and one still open
init feature
commit -m base
git switch -q -c feat && commit -m f1 && commit -m f2
git switch -q main && commit -m m1
merge feat -m 'merge feat'
git switch -q -c open && commit -m o1
git switch -q main && commit -m m2
git tag v1.0
log feature
git describe --tags --long > "$out/describe.txt"

# an octopus merge of three branches
init octopus
commit -m base
for b in a b c; do git switch -q -c "$b" main && commit -m "$b"1 && commit -m "$b"2; done
git switch -q main && commit -m m1
merge a b c -m octopus
commit -m after
log octopus

# two branches that live side by side and merge into each other both ways
init parallel
commit -m base
git switch -q -c dev
for i in 1 2 3; do
    git switch -q main && commit -m "main$i"
    git switch -q dev && commit -m "dev$i.a" && commit -m "dev$i.b"
    if [ "$i" = 2 ]; then merge main -m 'merge main into dev'; fi
done
git switch -q main && merge dev -m 'merge dev into main'
git switch -q dev && commit -m dev4
git switch -q main && commit -m main4
log parallel

# short branches merged one after another, whose lanes are used again
init reuse
commit -m base
for b in x y z; do
    git switch -q -c "$b" && commit -m "$b"1 && commit -m "$b"2
    git switch -q main && commit -m "before $b" && merge "$b" -m "merge $b"
done
log reuse

# criss-cross merges, a second root, and branches forked from one commit
init tangle
commit -m base
git switch -q -c p && commit -m p1
git switch -q main && commit -m m1
git switch -q -c q && commit -m q1
git switch -q p && merge q -m 'p takes q'
git switch -q q && merge p -m 'q takes p'
git switch -q main && merge p -m 'main takes p'
git switch -q --orphan lone && commit -m lone1 && commit -m lone2
git switch -q main && merge --allow-unrelated-histories lone -m 'main takes lone'
for b in r s t; do git switch -q -c "$b" main~1 && commit -m "$b"1; done
git switch -q main
log tangle

# diffs: a file with two hunks, one with no newline at its end, a deleted one and a binary one
init hunks
seq 1 30 > two.txt && printf 'a\nb' > tail.txt && printf 'gone\n' > gone.txt && printf '\000\001' > blob.bin
git add . && commit -m base
sed -i 's/^3$/three/; s/^27$/twenty-seven/' two.txt && printf 'a\nc' > tail.txt && git rm -q gone.txt && printf '\000\002' > blob.bin
git diff > "$out/hunks.diff"
git add two.txt && git diff --cached > "$out/hunks-cached.diff"

cd "$here" && ls fixtures | grep -v '^list$' > fixtures/list
