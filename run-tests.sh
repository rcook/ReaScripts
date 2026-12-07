#!/usr/bin/env bash
set -u

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*)
    lua=lua.cmd
    ;;
  *)
    lua=lua
    ;;
esac

this_dir="$(cd "$(dirname "$0")" && pwd)"
cd "$this_dir"

shopt -s nullglob
files=(tests/**/test_*.lua)
shopt -u nullglob

if [ ${#files[@]} -eq 0 ]; then
  echo "No test files matching tests/test_*.lua"
  exit 0
fi

failed=0
for file in "${files[@]}"; do
  echo "=== $file ==="
  if ! $lua "$file" "$@"; then
    failed=$((failed + 1))
  fi
  echo
done

if [ "$failed" -eq 0 ]; then
  echo -e "\033[32m${#files[@]} file(s), all tests passed\033[0m"
else
  echo -e "\033[31m${#files[@]} file(s), $failed tests failed\033[0m"
fi

[ "$failed" -eq 0 ]
