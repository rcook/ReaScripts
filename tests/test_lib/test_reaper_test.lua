local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. package.path

local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestReaperTest = {}

function TestReaperTest:tearDown()
  rawset(_G, "reaper", nil)
  package.loaded["lib.str_util"] = nil
end

function TestReaperTest:testRestoresAbsentReaper()
  local case = ReaperTest.class()
  case:setUp()
  reaper = {}
  case:tearDown()
  lu.assertNil(rawget(_G, "reaper"))
end

function TestReaperTest:testRestoresPreviousReaper()
  local previous = {}
  reaper = previous
  local case = ReaperTest.class()
  case:setUp()
  reaper = {}
  case:tearDown()
  lu.assertIs(rawget(_G, "reaper"), previous)
end

function TestReaperTest:testUnloadPackagesOnlyWhenRequested()
  require("lib.str_util")
  ReaperTest.class():setUp()
  lu.assertNotIsNil(package.loaded["lib.str_util"])
  ReaperTest.class({ unload_packages = true }):setUp()
  lu.assertNil(package.loaded["lib.str_util"])
end

function TestReaperTest:testSubclassFieldsAndOverridesWin()
  local case = ReaperTest.class({ unload_packages = true })
  function case.setUp(c) c.custom = true end
  case:setUp()
  lu.assertTrue(case.custom)
  lu.assertIs(case.tearDown, ReaperTest.tearDown)
end

os.exit(lu.LuaUnit.run())
