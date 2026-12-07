local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local Common = require("../Tempo Mapping/lib/common")
local FakeReaper = require("test_lib/fake_reaper")
local lu = require("luaunit")

TestCommon = {}

function TestCommon:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestCommon:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestCommon:test_check_project_configured_for_tempo_mapping_no_tracks()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0

  Common.check_project_configured_for_tempo_mapping(0)

  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(#state.console_messages, 0)
end

function TestCommon:test_check_project_configured_for_tempo_mapping_no_items()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  project.tracks = {
    { items = {} }
  }

  Common.check_project_configured_for_tempo_mapping(0)

  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(#state.console_messages, 0)
end

function TestCommon:test_check_project_configured_for_tempo_mapping_valid_items()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  project.tracks = {
    {
      items = {
        { takes = { { type = "audio" } } },
        { takes = { { type = "audio" }, { type = "audio" } } }
      }
    },
    {
      items = {
        { takes = {} },
        { takes = { { type = "audio" }, { type = "audio" }, { type = "audio" } } },
        { takes = { { type = "audio" } } },
        {
          rppxml_state = "IGNTEMPO 1",
          takes = { { type = "midi" }, { type = "midi" } }
        },
        {
          rppxml_state = "",
          takes = { { type = "midi" } }
        }
      }
    }
  }

  Common.check_project_configured_for_tempo_mapping(0)

  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(#state.console_messages, 0)
end

function TestCommon:test_check_project_configured_for_tempo_mapping_fails_1()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local ok, e = pcall(function()
    Common.check_project_configured_for_tempo_mapping(0)
  end)

  lu.assertFalse(ok, string.format("Failed: %s", e))
  lu.assertStrContains(e, "Timebase for items/envelopes/markers must be set to \"Time\"")
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertStrContains(state.alert_messages[1], "Timebase for items/envelopes/markers must be set to \"Time\"")
  lu.assertEquals(#state.console_messages, 0)
end

-- ISS-019: the instructions used to name a script that no longer exists
function TestCommon:test_check_project_configured_for_tempo_mapping_names_set_timebases_action()
  local f = assert(io.open(BASE .. "../../Tempo Mapping/rcook_Tempo_Mapping_Set_Timebases.lua"))
  local description = f:read("a"):match("%-%- @description ([^\r\n]+)")
  f:close()
  lu.assertNotIsNil(description)

  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  pcall(Common.check_project_configured_for_tempo_mapping, 0)

  lu.assertEquals(#state.alert_messages, 1)
  lu.assertStrContains(state.alert_messages[1], "\"" .. description .. "\"")
end

function TestCommon:test_check_project_configured_for_tempo_mapping_fails_2()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  project.tracks = {
    {
      items = {
   {
          rppxml_state = "IGNTEMPO 0",
          takes = { { type = "midi" } }
        }
      }
    }
  }

  local ok, e = pcall(function()
    Common.check_project_configured_for_tempo_mapping(0)
  end)

  lu.assertFalse(ok, string.format("Failed: %s", e))
  lu.assertStrContains(e, "One or more MIDI media items does not ignore project tempo.")
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertStrContains(state.alert_messages[1], "One or more MIDI media items does not ignore project tempo.")
  lu.assertEquals(#state.console_messages, 0)
end

-- Lua 5.5 replaces a nil error object returned by an xpcall message handler with
-- the string "<no error object>" (Lua 5.4 keeps nil). Emulate that on any version.
local function withLua55Xpcall(fn)
  local real_xpcall = xpcall
  -- luacheck: push ignore 121
  xpcall = function(f, handler, ...)
    local results = table.pack(real_xpcall(f, handler, ...))
    if not results[1] and results[2] == nil then
      return false, "<no error object>"
    end
    return table.unpack(results, 1, results.n)
  end
  local ok, e = pcall(fn)
  xpcall = real_xpcall
  -- luacheck: pop
  if not ok then error(e, 0) end
end

local function makeRunReaper()
  reaper = FakeReaper.make({ sws_installed = true, js_reascript_api_installed = true })
  return reaper._getState()
end

function TestCommon:test_run_silent_exit()
  local state = makeRunReaper()
  Common.run("Title", function() Common.exit() end)
  lu.assertEquals(#state.error_messages, 0)
  lu.assertEquals(#state.alert_messages, 0)
end

function TestCommon:test_run_exit_with_message()
  local state = makeRunReaper()
  Common.run("Title", function() Common.exit("Bye") end)
  lu.assertEquals(state.alert_messages, { "Bye|Title|0" })
  lu.assertEquals(#state.error_messages, 0)
end

-- ISS-022: silent exits used to surface as "<no error object>" script errors on Lua 5.5
function TestCommon:test_run_silent_exit_lua55_xpcall()
  local state = makeRunReaper()
  withLua55Xpcall(function()
    Common.run("Title", function() Common.exit() end)
    Common.run("Title", function() Common.exit("Bye") end)
  end)
  lu.assertEquals(state.alert_messages, { "Bye|Title|0" })
  lu.assertEquals(#state.error_messages, 0)
end

function TestCommon:test_run_reports_real_errors()
  local state = makeRunReaper()
  local ok, e = pcall(Common.run, "Title", function() error("boom") end)
  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "boom")
  lu.assertEquals(#state.error_messages, 1)
  lu.assertStrContains(state.error_messages[1], "boom")
end

function TestCommon:test_run_returns_result()
  makeRunReaper()
  lu.assertEquals(Common.run("Title", function() return 42 end), 42)
end

os.exit(lu.LuaUnit.run())
