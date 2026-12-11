local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "Tempo Mapping/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local Project = require("test_lib.project")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestOther = ReaperTest.class()

-- Script, time signature numerator, denominator
local MARK_MODULES = {
  { "Tempo Mapping/rcook_Tempo_Mapping_Mark_1_4", 1, 4 },
  { "Tempo Mapping/rcook_Tempo_Mapping_Mark_2_4", 2, 4 },
  { "Tempo Mapping/rcook_Tempo_Mapping_Mark_3_4", 3, 4 },
  { "Tempo Mapping/rcook_Tempo_Mapping_Mark_4_4", 4, 4 },
  { "Tempo Mapping/rcook_Tempo_Mapping_Mark_5_4", 5, 4 },
  { "Tempo Mapping/rcook_Tempo_Mapping_Mark_6_8", 6, 8 },
  { "Tempo Mapping/rcook_Tempo_Mapping_Mark_7_8", 7, 8 },
  { "Tempo Mapping/rcook_Tempo_Mapping_Mark_9_8", 9, 8 }
}
local SET_TIMEBASES = "Tempo Mapping/rcook_Tempo_Mapping_Set_Timebases"

local function makeReaper(script, dir)
  Project.unloadPackages()
  reaper = FakeReaper.make({
    script_path = string.format("%s/%s.lua", dir or "/path/to", script),
    sws_installed = true,
    js_reascript_api_installed = true
  })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 0
  project.sws_config["tempoenvtimelock"] = 0
  project.time_selection = { 10.0, 12.0 }
  return state, project
end

function TestOther:testMarkScriptsUseTimeSignatureFromFilename()
  for _, m in ipairs(MARK_MODULES) do
    local script, num, denom = m[1], m[2], m[3]
    local state, project = makeReaper(script)

    local ok, e = pcall(function() require(script:match("[^/]+$")) end)
    lu.assertTrue(ok, string.format("Failed to run %s (%s)", script, e))

    lu.assertEquals(#state.alert_messages, 0, script)
    lu.assertEquals(#state.error_messages, 0, script)
    lu.assertEquals(#project.tempo_markers, 1, script)
    local marker = project.tempo_markers[1]
    lu.assertEquals(marker.timepos, 10.0, script)
    lu.assertEquals(marker.timesig_num, num, script)
    lu.assertEquals(marker.timesig_denom, denom, script)
    lu.assertEquals(marker.bpm, 240.0 * num / (denom * 2.0), script)
  end
end

-- ISS-012: digits in a directory name such as REAPER_7_0 used to be read as the time signature
function TestOther:testMarkScriptIgnoresNumbersInDirectoryNames()
  local script = "Tempo Mapping/rcook_Tempo_Mapping_Mark_6_8"
  for _, dir in ipairs({ "/Users/me/REAPER_7_0/Scripts", [[C:\REAPER_3_4\Scripts]] }) do
    local state, project = makeReaper(script, dir)

    local ok, e = pcall(function() require(script:match("[^/]+$")) end)
    lu.assertTrue(ok, string.format("Failed to run %s in %s (%s)", script, dir, e))

    lu.assertEquals(#state.error_messages, 0, dir)
    lu.assertEquals(#project.tempo_markers, 1, dir)
    lu.assertEquals(project.tempo_markers[1].timesig_num, 6, dir)
    lu.assertEquals(project.tempo_markers[1].timesig_denom, 8, dir)
  end
end

function TestOther:testSetTimebases()
  local state, project = makeReaper(SET_TIMEBASES)
  project.sws_config["itemtimelock"] = 1
  project.sws_config["tempoenvtimelock"] = 1

  require(SET_TIMEBASES:match("[^/]+$"))

  lu.assertEquals(project.sws_config["itemtimelock"], 0)
  lu.assertEquals(project.sws_config["tempoenvtimelock"], 0)
  lu.assertEquals(state.alert_messages, {
    "Project and media item timebases successfully set|Set Project and Media Item Timebases|0"
  })
  lu.assertEquals(#state.error_messages, 0)
end

-- ISS-025: Set timebases used to leave per-item Beats timebases in place
function TestOther:testSetTimebasesResetsItemTimebases()
  local state, project = makeReaper(SET_TIMEBASES)
  local modes = { -1, 0, 1, 2 }
  local items = {}
  for _, mode in ipairs(modes) do
    table.insert(items, { params = { C_BEATATTACHMODE = mode }, takes = { { type = "audio" } } })
  end
  table.insert(items, { takes = { { type = "audio" } } })
  project.tracks = { { items = items } }

  require(SET_TIMEBASES:match("[^/]+$"))

  lu.assertEquals(#state.error_messages, 0)
  local actual = {}
  for _, item in ipairs(items) do
    table.insert(actual, reaper.GetMediaItemInfo_Value(item, "C_BEATATTACHMODE"))
  end
  lu.assertEquals(actual, { -1, 0, -1, -1, -1 })
end

-- ISS-005: a failed SNM_SetIntConfigVarEx used to crash on the undefined global abort
function TestOther:testSetTimebasesFailure()
  local state = makeReaper(SET_TIMEBASES)
  state.failures["SNM_SetIntConfigVarEx"] = true

  local ok, e = pcall(function() require(SET_TIMEBASES:match("[^/]+$")) end)

  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "SNM_SetIntConfigVarEx failed")
  lu.assertEquals(#state.error_messages, 1)
  lu.assertStrContains(state.error_messages[1], "SNM_SetIntConfigVarEx failed")
end

os.exit(lu.LuaUnit.run())
