local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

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

  -- Sanity-check fake GetMediaItem implementation
  lu.assertEquals(reaper.CountMediaItems(0), 7)
  lu.assertEquals(#reaper.GetMediaItem(0, 0).takes, 1)
  lu.assertEquals(#reaper.GetMediaItem(0, 1).takes, 2)
  lu.assertEquals(#reaper.GetMediaItem(0, 2).takes, 0)
  lu.assertEquals(#reaper.GetMediaItem(0, 3).takes, 3)
  lu.assertEquals(#reaper.GetMediaItem(0, 4).takes, 1)
  lu.assertEquals(#reaper.GetMediaItem(0, 5).takes, 2)
  lu.assertEquals(#reaper.GetMediaItem(0, 6).takes, 1)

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

os.exit(lu.LuaUnit.run())
