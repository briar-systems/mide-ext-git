# mide-ext-git

A panel of what changed in the folder: stage, unstage, discard, commit, switch branch, push and pull. A [mide](https://github.com/briar-systems/mide) extension.

It may start: git. mide names these when it asks before installing.

## Installing

From the Extensions panel in mide (`Extensions: Show`).

## Developing

The parts that read git and plan what it runs are plain modules under `lib/`, tested with no editor. The fixtures are carried in a module, so the tests read them from any folder they run in:

```sh
mevl run --use . test/unit/all.mevl    # the tests
sh test/unit/make.sh                   # rebuilds the git output they read, in test/unit/fixtures
mevl run --use . test/unit/draw.mevl   # redraws the graphs they compare with, after a lane change
mevl run --use . test/unit/embed.mevl  # puts the fixtures in test/unit/fixtures.mevl, after either
sh test/unit/rebase.sh                 # runs a planned rebase in a throwaway repository
mide ext test .                        # plays test/*.test against test/*.out
```

## License

MIT, see `LICENSE`.
