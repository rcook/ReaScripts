local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "Tempo Mapping/?.lua;" .. package.path

local Common = require("lib.common")
local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestCommon = ReaperTest.class()

function TestCommon:testCheckProjectConfiguredForTempoMapping_no_tracks()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0

  Common.checkProjectConfiguredForTempoMapping(0)

  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(#state.console_messages, 0)
end

function TestCommon:testCheckProjectConfiguredForTempoMapping_no_items()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  project.tracks = {
    { items = {} }
  }

  Common.checkProjectConfiguredForTempoMapping(0)

  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(#state.console_messages, 0)
end

function TestCommon:testCheckProjectConfiguredForTempoMapping_valid_items()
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
          rppxml_state = "<SOURCE MIDI\nHASDATA 1 960 QN\nIGNTEMPO 1 120 4 4\n>",
          takes = { { type = "midi" } }
        }
      }
    }
  }

  Common.checkProjectConfiguredForTempoMapping(0)

  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(#state.console_messages, 0)
end

function TestCommon:testCheckProjectConfiguredForTempoMapping_fails_1()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local ok, e = pcall(function()
    Common.checkProjectConfiguredForTempoMapping(0)
  end)

  lu.assertFalse(ok, string.format("Failed: %s", e))
  lu.assertStrContains(e, "Timebase for items/envelopes/markers must be set to \"Time\"")
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertStrContains(state.alert_messages[1], "Timebase for items/envelopes/markers must be set to \"Time\"")
  lu.assertEquals(#state.console_messages, 0)
end

-- ISS-019: the instructions used to name a script that no longer exists
function TestCommon:testCheckProjectConfiguredForTempoMapping_names_set_timebases_action()
  local f = assert(io.open(ROOT .. "Tempo Mapping/rcook_Tempo_Mapping_Set_Timebases.lua"))
  local description = f:read("a"):match("%-%- @description ([^\r\n]+)")
  f:close()
  lu.assertNotIsNil(description)

  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  pcall(Common.checkProjectConfiguredForTempoMapping, 0)

  lu.assertEquals(#state.alert_messages, 1)
  lu.assertStrContains(state.alert_messages[1], "\"" .. description .. "\"")
end

function TestCommon:testCheckProjectConfiguredForTempoMapping_fails_2()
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
    Common.checkProjectConfiguredForTempoMapping(0)
  end)

  lu.assertFalse(ok, string.format("Failed: %s", e))
  lu.assertStrContains(e, "One or more MIDI media items does not ignore project tempo.")
  lu.assertEquals(#state.alert_messages, 1)
  lu.assertStrContains(state.alert_messages[1], "One or more MIDI media items does not ignore project tempo.")
  lu.assertEquals(#state.console_messages, 0)
end

local function checkMidiItemChunk(chunk)
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  project.tracks = {
    { items = { { rppxml_state = chunk, takes = { { type = "midi" }, { type = "midi" } } } } }
  }
  local ok, e = pcall(Common.checkProjectConfiguredForTempoMapping, 0)
  return ok, tostring(e), state
end

-- ISS-014: a MIDI item without an IGNTEMPO line used to count as ignoring project tempo
function TestCommon:testCheckProjectConfiguredForTempoMapping_missing_igntempo()
  local ok, e, state = checkMidiItemChunk("<SOURCE MIDI\nHASDATA 1 960 QN\n>")
  lu.assertFalse(ok)
  lu.assertStrContains(e, "One or more MIDI media items does not ignore project tempo.")
  lu.assertEquals(#state.alert_messages, 1)
end

-- ISS-014: "[0|1]" also matched "|", which then failed an assert instead of reporting the problem
function TestCommon:testCheckProjectConfiguredForTempoMapping_odd_igntempo()
  local ok, e = checkMidiItemChunk("IGNTEMPO |")
  lu.assertFalse(ok)
  lu.assertStrContains(e, "One or more MIDI media items does not ignore project tempo.")
end

function TestCommon:testCheckProjectConfiguredForTempoMapping_igntempo_per_take()
  lu.assertTrue((checkMidiItemChunk("IGNTEMPO 1 120 4 4\nIGNTEMPO 1 90 3 4")))
  lu.assertFalse((checkMidiItemChunk("IGNTEMPO 1 120 4 4\nIGNTEMPO 0 90 3 4")))
end

local function checkItemTimebase(mode, type)
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  project.tracks = {
    {
      items = {
        {
          params = { C_BEATATTACHMODE = mode },
          rppxml_state = "IGNTEMPO 1 120 4 4",
          takes = { { type = type } }
        }
      }
    }
  }
  local ok, e = pcall(Common.checkProjectConfiguredForTempoMapping, 0)
  return ok, tostring(e), state
end

-- ISS-025: items with a Beats timebase used to pass the check
function TestCommon:testCheckProjectConfiguredForTempoMapping_item_timebase()
  for _, type in ipairs({ "audio", "midi" }) do
    for _, mode in ipairs({ -1, 0 }) do
      lu.assertTrue((checkItemTimebase(mode, type)), string.format("%s %d", type, mode))
    end
    for _, mode in ipairs({ 1, 2 }) do
      local ok, e, state = checkItemTimebase(mode, type)
      lu.assertFalse(ok, string.format("%s %d", type, mode))
      lu.assertStrContains(e, "One or more media items has a timebase other than")
      lu.assertEquals(#state.alert_messages, 1)
    end
  end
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
