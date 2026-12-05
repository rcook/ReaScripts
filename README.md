# rcook-reascripts&mdash;Richard's ReaScripts Repository

ReaPack repository URL: [https://github.com/rcook/ReaScripts/raw/main/index.xml][rcook-reascripts]

Released under [MIT License](LICENSE)

## Install in REAPER using ReaPack

1. Start REAPER
2. Go to _Extensions_ | _ReaPack_ | _Manage repositories..._
3. Click on _Import/export..._
4. Click on _Import repositories..._
5. Enter [https://github.com/rcook/ReaScripts/raw/main/index.xml][rcook-reascripts]
6. Click _OK_

## Dev guide

### Developing and releasing changes

* Changes to `main` are automatically published by a GitHub workflow running [reapack-index][reapack-index] and immediately available in [ReaPack][reapack] in REAPER
* Develop changes on the `dev` branch first, then merge `dev` to `main` once the change is ready to publish
* Do not develop directly on `main`

### Initial setup and sanity check

```bash
cd /path/to/ReaScripts
git config core.hooksPath .githooks
./run-tests.sh
```

This will also set up a Git [pre-commit](.githooks/pre-commit) hook that will run on commit.

[rcook-reascripts]: https://github.com/rcook/ReaScripts/raw/main/index.xml
[reapack]: https://reapack.com/
[reapack-index]: https://github.com/cfillion/reapack-index
