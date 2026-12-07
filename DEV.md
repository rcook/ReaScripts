# Developer Guide

## Prerequisites

* [Lua 5.4][lua], which is the Lua version embedded in REAPER
* [luacheck][luacheck], installed with [LuaRocks][luarocks]: `luarocks --lua-version=5.4 install luacheck`
* [reapack-index][reapack-index] and its dependencies:
  * [Ruby][ruby-installer]
  * [Pandoc][pandoc]

## Setup and sanity check

```bash
cd /path/to/ReaScripts
git config core.hooksPath .githooks
reapack-index --check
luacheck .
./run-tests.sh
```

This also sets up a Git [pre-commit](.githooks/pre-commit) hook that lints (if luacheck is installed) and runs the tests on every commit.

The [check](.github/workflows/check.yml) GitHub workflow runs `reapack-index --check`, `luacheck .` and the tests on Lua 5.4 on every push and pull request.

## Branches and release

* Changes to `main` are automatically published by a GitHub workflow running [reapack-index][reapack-index] and immediately available in [ReaPack][reapack] in REAPER
* Develop changes on the `dev` branch first, then merge `dev` to `main` once the change is ready to publish
* Do not develop directly on `main`

[lua]: https://www.lua.org/
[luacheck]: https://github.com/lunarmodules/luacheck
[luarocks]: https://luarocks.org/
[pandoc]: https://pandoc.org/installing.html
[reapack]: https://reapack.com/
[reapack-index]: https://github.com/cfillion/reapack-index
[ruby-installer]: https://rubyinstaller.org/downloads/
