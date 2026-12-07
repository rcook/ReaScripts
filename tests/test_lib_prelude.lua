local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local FakeReaper = require("test_lib/fake_reaper")
local Prelude = require("lib/prelude")
local lu = require("luaunit")

TestPrelude = {}

local MB_STATUS_OK = Prelude.MB_STATUS_OK

function TestPrelude:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestPrelude:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestPrelude:testAlert()
  reaper = FakeReaper.make()
  local state = reaper._getState()

  state.alert_messages = {}
  Prelude.alert("Hello World")
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertEquals(state.alert_messages[1], "Hello World|rcook-reascripts|0")

  state.alert_messages = {}
  lu.assertEquals(Prelude.alert("Hello World", "Title"), MB_STATUS_OK)
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertEquals(state.alert_messages[1], "Hello World|Title|0")

  state.alert_messages = {}
  lu.assertEquals(  Prelude.alert("Hello World", "Title", 1), MB_STATUS_OK)
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertEquals(state.alert_messages[1], "Hello World|Title|1")
end

function TestPrelude:testLog()
  reaper = FakeReaper.make()
  local state = reaper._getState()

  state.console_messages = {}
  Prelude.log("Hello World")
  lu.assertEquals(#state.console_messages, 1)
  lu.assertEquals(state.console_messages[1], "Hello World\n")
end

function TestPrelude:testDebugLog()
  reaper = FakeReaper.make()
  local state = reaper._getState()

  state.console_messages = {}
  Prelude.debugLog("Hello World")
  lu.assertEquals(#state.console_messages, 0)
end

os.exit(lu.LuaUnit.run())
