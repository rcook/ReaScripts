local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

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

function TestPrelude:testDumpScalars()
  lu.assertEquals(Prelude.dump(nil), "nil")
  lu.assertEquals(Prelude.dump(42), "42")
  lu.assertEquals(Prelude.dump(true), "true")
  lu.assertEquals(Prelude.dump("hi"), "\"hi\"")
  lu.assertEquals(Prelude.dump({}), "{  }")
end

function TestPrelude:testDumpSortsKeys()
  lu.assertEquals(Prelude.dump({ 60, 64, 67 }), "{ [1] = 60, [2] = 64, [3] = 67 }")
  lu.assertEquals(Prelude.dump({ b = 2, a = 1, c = 3 }), "{ [\"a\"] = 1, [\"b\"] = 2, [\"c\"] = 3 }")
  lu.assertEquals(Prelude.dump({ [2] = "y", x = 1, [1] = "z" }), "{ [1] = \"z\", [2] = \"y\", [\"x\"] = 1 }")
end

function TestPrelude:testDumpNonStringNumberKeys()
  lu.assertEquals(Prelude.dump({ [true] = 1, [false] = 0 }), "{ [false] = 0, [true] = 1 }")
  local s = Prelude.dump({ [{}] = 1 })
  lu.assertStrMatches(s, "{ %[table: .+%] = 1 }")
end

function TestPrelude:testDumpEscapesStrings()
  lu.assertEquals(Prelude.dump("say \"hi\""), "\"say \\\"hi\\\"\"")
  lu.assertEquals(Prelude.dump({ ["a\"b"] = "c" }), "{ [\"a\\\"b\"] = \"c\" }")
end

function TestPrelude:testDumpCycle()
  local t = { name = "t" }
  t.self = t
  lu.assertEquals(Prelude.dump(t), "{ [\"name\"] = \"t\", [\"self\"] = [cycle] }")
end

function TestPrelude:testDumpSharedSubtableIsNotACycle()
  local shared = { 1 }
  lu.assertEquals(Prelude.dump({ shared, shared }), "{ [1] = { [1] = 1 }, [2] = { [1] = 1 } }")
end

os.exit(lu.LuaUnit.run())
