local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "Experimental/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestDebugInfo = ReaperTest.class({ unload_packages = true })

function TestDebugInfo:testBasics()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  lu.assertEquals(#state.console_messages, 0)
  reaper.ShowConsoleMsg("hello")
  lu.assertEquals(#state.console_messages, 1)
  lu.assertEquals(state.console_messages[1], "hello")
  local module = require("rcook_Experimental_DebugInfo")
  lu.assertNotNil(module)
  lu.assertNotEquals(state.console_messages[1], "hello")
  lu.assertTrue(#state.console_messages > 0)
end

-- ISS-029: #package.loaded is always 0 because the table is keyed by module name
function TestDebugInfo:testListsLoadedPackages()
  reaper = FakeReaper.make()
  local state = reaper._getState()

  require("rcook_Experimental_DebugInfo")

  local output = table.concat(state.console_messages)
  local count = tonumber(output:match("#package.loaded=(%d+)"))
  lu.assertNotIsNil(count)
  lu.assertTrue(count > 0)
  lu.assertStrContains(output, "  package.loaded[string] [table]\n")
  lu.assertStrContains(output, "  package.loaded[luaunit] [table]\n")
  local listed = select(2, output:gsub("\n  package%.loaded%[", ""))
  lu.assertEquals(listed, count)
end

os.exit(lu.LuaUnit.run())
