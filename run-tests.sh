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

# find rather than tests/**/test_*.lua: ** needs globstar, which needs bash 4, and macOS ships bash 3.2
files=()
while IFS= read -r file; do
  files+=("$file")
done < <(find tests -type f -name 'test_*.lua' | sort)

if [ ${#files[@]} -eq 0 ]; then
  echo "No test files named test_*.lua under tests/"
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
  echo -e "\033[31m${#files[@]} file(s), $failed file(s) failed\033[0m"
fi

[ "$failed" -eq 0 ]
