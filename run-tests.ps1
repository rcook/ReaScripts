param(
  [Parameter(Mandatory = $false)]
  [object] $Path = $null,
  [Parameter(ValueFromRemainingArguments)]
  [string[]] $ExtraArgs
)

function Get-LuaPath {
  $cmd = Get-Command -Name lua54 -ErrorAction SilentlyContinue
  if ($null -ne $cmd) {
    return $cmd.Source
  }

  $cmd = Get-Command -Name lua -ErrorAction SilentlyContinue
  if ($null -ne $cmd) {
    return $cmd.Source
  }

  throw 'Cannot find lua'
}

function Get-LuacheckPath {
  $cmd = Get-Command -Name luacheck -ErrorAction SilentlyContinue
  if ($null -ne $cmd) {
    return $cmd.Source
  }

  throw 'Cannot find luacheck'
}

$ErrorActionPreference = 'Stop'

$lua = Get-LuaPath
$luacheck = Get-LuacheckPath

$testDir = Join-Path -Path $PSScriptRoot -ChildPath tests
if ($null -eq $Path) {
  $files = Get-ChildItem -Path $testDir -Filter test_*.lua -Recurse
} else {
  $files = Get-ChildItem -Path $testDir -Filter $Path -Recurse
}

if ($files.Count -eq 0) {
  Write-Output -InputObject 'No test files matching tests/test_*.lua'
  exit 0
}

& $luacheck $PSScriptRoot
$status = $LastExitCode
if ($status -ne 0) {
  Write-Output -InputObject "luacheck failed"
  exit $status
}

$failed = 0
foreach ($file in $files) {
  Write-Output -InputObject "=== $($file.Name) ==="
  & $lua $file @ExtraArgs
  $status = $LastExitCode
  if ($status -ne 0) {
    ++$failed
  }
  Write-Output -InputObject ''
}

Write-Output -InputObject "$($files.Count) file(s), $failed failed"
if ($failed -eq 0) {
  exit 0
} else {
  exit 1
}
