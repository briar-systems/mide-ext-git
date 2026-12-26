# mide-ext-git

Git in [mide](https://github.com/briar-systems/mide): a panel of where the branch stands and what changed, a graph of the commits with what is done with them, hunk staging and interactive rebase. It needs mide 0.23.0 or later.

- **Several folders.** In a project that has more than one, the panel and the graph show the repository of the folder you're working in, named on the panel's first row. That row is a dropdown: a click or `Enter` on it, or `w` in the panel or the graph, lists the folders with the branch and the number of changes of each. Picking one pins it, and the first choice goes back to following. A command stays in the repository it began in: a commit message you started in one is committed there, whatever you open meanwhile, and a diff's hunks go to the repository the diff is of.
- **The panel** (`Git: Show the Panel`, `Ctrl+Shift+G`): the branch, its upstream with ahead and behind, the HEAD commit and the last tag. Conflicts, Staged, Changes and Untracked, each file and section with its `+/−` counts, then folding sections of Stashes, Branches, Recent commits and Remotes. Enter on a file opens its diff, on a stash its page, and on a commit or branch the graph there. When a rebase, merge, cherry-pick or revert stops on a conflict it says so, and `Shift+C`, `Shift+S` and `Shift+X` continue, skip or give it up. A right click in the panel lists what its keys do: stage, unstage, throw away, open, commit, amend, switch or make a branch, pull, push and fetch.
- **Git: Graph**, a tab (`g` in the panel): the lanes of every branch, remote and tag, or of HEAD alone (`a`), with the message, labels, author, date and hash in columns. In a narrower pane the hash goes first, then the author, then the date, so the message stays readable. The lanes take the room the commits on screen need, however deep branches nest elsewhere. The cursor rests on a commit's message or on one of its labels. Beside it is the commit's detail (message, author, date, parents, the branches holding it, its files with counts) and its buttons. In a view under 100 columns `Tab` opens them in a box, and a line under the graph says the hash, date and author. A right click lists what can be done with the commit. The message is wrapped to fit, one wrapped by hand put back together first. On a commit: checkout, branch here, cherry-pick, revert, reset (soft, mixed or hard), tag, copy the hash, and rebase interactively from here. On a branch's label: checkout, merge into HEAD, rebase HEAD onto it, delete, push and pull. `/` searches message, author and hash, and `n` goes to the next match.
- **Diffs** are pages. On a file's changes `s`, `u` and `d` stage, unstage or throw away the hunk the cursor is on, and on a stash `a`, `p` and `d` apply, pop or drop it.
- **The rebase planner** lists the commits after the base, oldest first. Each is picked, reworded, squashed, fixed up or dropped and moved up or down, and `a` applies the plan with no editor.

It may start: git. mide names these when it asks before installing.

## Installing

From the Extensions panel in mide (`Extensions: Show`).

## Developing

The parts that read git and plan what it runs are plain modules under `lib/`, tested with no editor. The fixtures are carried in a module, so the tests read them from any folder they run in:

```sh
mide ext run test/unit/all.mevl        # the tests
sh test/unit/make.sh                   # rebuilds the git output they read, in test/unit/fixtures
mide ext run test/unit/draw.mevl       # redraws the graphs they compare with, after a lane change
mide ext run test/unit/embed.mevl      # puts the fixtures in test/unit/fixtures.mevl, after either
sh test/unit/rebase.sh                 # runs a planned rebase in a throwaway repository, with mide 0.16.0 or later
mide ext test .                        # plays test/*.test against test/*.out
MIDE=mide sh test/steps/make.sh        # writes test/*.test from test/steps/*.steps and real git
```

The views are `lib/panel`, `lib/graph`, `lib/pages` and `lib/planner`. They run git through `lib/git`, read its output with `lib/status`, `lib/refs`, `lib/log` and `lib/diff`, draw lanes with `lib/lanes`, and take their command lines from `lib/actions` and `lib/rebase`.

## License

MIT, see `LICENSE`.
