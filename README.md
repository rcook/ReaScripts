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

## Dev setup

```bash
cd /path/to/ReaScripts
git config core.hooksPath .githooks
./run-tests.sh
```

[rcook-reascripts]: https://github.com/rcook/ReaScripts/raw/main/index.xml
