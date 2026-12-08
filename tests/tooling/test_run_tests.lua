local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. package.path

local lu = require("luaunit")

TestRunTests = {}

local REPO_DIR = ROOT
local IS_POSIX = package.config:sub(1, 1) == "/"

local function sh(cmd)
  local f = assert(io.popen(cmd .. " 2>&1"))
  local output = f:read("a")
  local _, _, code = f:close()
  return output, code
end

local function quote(s)
  return "'" .. s:gsub("'", [['\'']]) .. "'"
end

local function writeFile(path, content)
  local f = assert(io.open(path, "w"))
  f:write(content)
  f:close()
end

-- Copies a test runner into a scratch directory next to a fixture tests/ tree:
-- one passing test file and one failing test file nested two levels deep
local function makeFixture(runner)
  local dir = os.tmpname()
  os.remove(dir)
  assert(select(2, sh("mkdir -p " .. quote(dir .. "/tests/a/b"))) == 0)
  assert(select(2, sh("cp " .. quote(REPO_DIR .. runner) .. " " .. quote(dir))) == 0)
  writeFile(dir .. "/tests/a/test_pass.lua", "os.exit(0)\n")
  writeFile(dir .. "/tests/a/b/test_fail.lua", "os.exit(1)\n")
  return dir
end

function TestRunTests:tearDown()
  if self.dir then
    sh("rm -rf " .. quote(self.dir))
    self.dir = nil
  end
end

-- ISS-021: tests/**/test_*.lua without globstar only matched one directory level, and the summary counted files as tests
function TestRunTests:testShFindsNestedTestFiles()
  lu.skipIf(not IS_POSIX, "needs a POSIX shell")
  self.dir = makeFixture("run-tests.sh")

  local output, code = sh("bash " .. quote(self.dir .. "/run-tests.sh"))

  lu.assertStrContains(output, "=== tests/a/test_pass.lua ===")
  lu.assertStrContains(output, "=== tests/a/b/test_fail.lua ===")
  lu.assertStrContains(output, "2 file(s), 1 file(s) failed")
  lu.assertNotEquals(code, 0)
end

--[[
local function hasPwsh()
  if not IS_POSIX then
    return false
  end
  local _, code = sh("command -v pwsh")
  return code == 0
end

-- ISS-020: with -Path, $testDir was never assigned, so the search ran in the current directory without recursing
function TestRunTests:testPs1PathFindsNestedTestFile()
  lu.skipIf(not hasPwsh(), "needs pwsh")
  self.dir = makeFixture("run-tests.ps1")

  local output, code = sh("pwsh -NoProfile -File " .. quote(self.dir .. "/run-tests.ps1") .. " -Path test_fail.lua")

  lu.assertStrContains(output, "=== test_fail.lua ===")
  lu.assertNotStrContains(output, "test_pass.lua")
  lu.assertStrContains(output, "1 file(s), 1 failed")
  lu.assertNotEquals(code, 0)
end
]]

os.exit(lu.LuaUnit.run())
