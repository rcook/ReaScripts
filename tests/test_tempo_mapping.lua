local p = arg and arg[0] and arg[0]:match("(.*[/\\])") or "./"
package.path = p .. "?.lua;" .. package.path
local lu = require("luaunit")
local TempoMapping = require("../Tempo and Time Signature/rcook_Tempo_Mapping")
local FakeReaper = require("fake_reaper")

TestTempoMapping = {}

function TestTempoMapping:setUp()
  self.had_reaper = rawget(_G, "reaper") ~= nil
  self.saved_reaper = rawget(_G, "reaper")
end

function TestTempoMapping:tearDown()
  if self.had_reaper then
    rawset(_G, "reaper", self.saved_reaper)
  else
    rawset(_G, "reaper", nil)
  end
end

function TestTempoMapping:test_check_project_configured_for_tempo_mapping_no_tracks()
  reaper = FakeReaper.make()

  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0

  check_project_configured_for_tempo_mapping(0)

  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.message_box_messages, 0)
end

function TestTempoMapping:test_check_project_configured_for_tempo_mapping_no_items()
  reaper = FakeReaper.make()

  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  project.tracks = {
    { items = {} }
  }

  check_project_configured_for_tempo_mapping(0)

  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.message_box_messages, 0)
end

function TestTempoMapping:test_check_project_configured_for_tempo_mapping_valid_items()
  reaper = FakeReaper.make()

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

  check_project_configured_for_tempo_mapping(0)

  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.message_box_messages, 0)
end

function TestTempoMapping:test_check_project_configured_for_tempo_mapping_fails_1()
  reaper = FakeReaper.make()
  local state = reaper._getState()

  local ok, e = pcall(function()
    check_project_configured_for_tempo_mapping(0)
  end)

  lu.assertFalse(ok)
  lu.assertStrContains(e, "Timebase for items/envelopes/markers must be set to \"Time\"")
  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.message_box_messages, 1)
  lu.assertStrContains(state.message_box_messages[1], "Timebase for items/envelopes/markers must be set to \"Time\"")
end

function TestTempoMapping:test_check_project_configured_for_tempo_mapping_fails_2()
  reaper = FakeReaper.make()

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
    check_project_configured_for_tempo_mapping(0)
  end)

  lu.assertFalse(ok)
  lu.assertStrContains(e, "One or more MIDI media items does not ignore project tempo.")
  lu.assertEquals(#state.console_messages, 0)
  lu.assertEquals(#state.message_box_messages, 1)
  lu.assertStrContains(state.message_box_messages[1], "One or more MIDI media items does not ignore project tempo.")
end

os.exit(lu.LuaUnit.run())
