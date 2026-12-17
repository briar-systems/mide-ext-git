# mide-ext-git

A panel of what changed in the folder: stage, unstage, discard, commit, switch branch, push and pull. A [mide](https://github.com/briar-systems/mide) extension.

It may start: git. mide names these when it asks before installing.

## Installing

From the Extensions panel in mide (`Extensions: Show`).

## Developing

The parts that read git and plan what it runs are plain modules under `lib/`, tested with no editor:

```sh
mevl run --use . tests/run.mevl   # the tests
sh tests/make.sh                  # rebuilds the git output they read, in tests/fixtures
mevl run --use . tests/draw.mevl  # redraws the graphs they compare with, after a lane change
sh tests/rebase.sh                # runs a planned rebase in a throwaway repository
```

## License

MIT, see `LICENSE`.
