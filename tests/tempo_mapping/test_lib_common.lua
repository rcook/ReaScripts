local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "Tempo Mapping/?.lua;" .. package.path

local Common = require("lib.common")
local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestCommon = ReaperTest.class()

local function midiItem(chunk, params)
  return { params = params or {}, rppxml_state = chunk, takes = { { type = "midi" } } }
end

local function audioItem(params)
  return { params = params or {}, takes = { { type = "audio" } } }
end

local function followsTempo(chunk)
  reaper = FakeReaper.make({ sws_installed = true })
  return Common.midiItemFollowsProjectTempo({ rppxml_state = chunk, takes = { { type = "midi" }, { type = "midi" } } })
end

function TestCommon:testMidiItemFollowsProjectTempo()
  lu.assertFalse(followsTempo("IGNTEMPO 1"))
  lu.assertFalse(followsTempo("<SOURCE MIDI\nHASDATA 1 960 QN\nIGNTEMPO 1 120 4 4\n>"))
  lu.assertTrue(followsTempo("IGNTEMPO 0 120 4 4"))
end

function TestCommon:testMidiItemFollowsProjectTempo_non_midi()
  reaper = FakeReaper.make({ sws_installed = true })
  lu.assertFalse(Common.midiItemFollowsProjectTempo(audioItem()))
  lu.assertFalse(Common.midiItemFollowsProjectTempo({ takes = {} }))
end

-- ISS-014: a MIDI item without an IGNTEMPO line used to count as ignoring project tempo
function TestCommon:testMidiItemFollowsProjectTempo_missing_igntempo()
  lu.assertTrue(followsTempo("<SOURCE MIDI\nHASDATA 1 960 QN\n>"))
end

-- ISS-014: "[0|1]" also matched "|", which then failed an assert instead of reporting the problem
function TestCommon:testMidiItemFollowsProjectTempo_odd_igntempo()
  lu.assertTrue(followsTempo("IGNTEMPO |"))
end

function TestCommon:testMidiItemFollowsProjectTempo_igntempo_per_take()
  lu.assertFalse(followsTempo("IGNTEMPO 1 120 4 4\nIGNTEMPO 1 90 3 4"))
  lu.assertTrue(followsTempo("IGNTEMPO 1 120 4 4\nIGNTEMPO 0 90 3 4"))
end

local function makeTimebaseReaper(items)
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()
  local project = state.projects[1]
  project.sws_config["itemtimelock"] = 1
  project.sws_config["tempoenvtimelock"] = 2
  project.tracks = { { items = items } }
  return state, project
end

local function itemModes(items)
  local modes = {}
  for _, item in ipairs(items) do
    table.insert(modes, reaper.GetMediaItemInfo_Value(item, "C_BEATATTACHMODE"))
  end
  return modes
end

local function itemSelection(items)
  local selection = {}
  for _, item in ipairs(items) do
    table.insert(selection, reaper.IsMediaItemSelected(item))
  end
  return selection
end

function TestCommon:testWithTimeTimebases_sets_and_restores()
  local midi = midiItem("IGNTEMPO 0 120 4 4", { C_BEATATTACHMODE = 1, D_POSITION = 5.0, D_LENGTH = 10.0 })
  local items = {
    audioItem({ C_BEATATTACHMODE = 1 }),
    audioItem({ C_BEATATTACHMODE = 2 }),
    audioItem({ C_BEATATTACHMODE = -1 }),
    audioItem({ C_BEATATTACHMODE = 0 }),
    midi
  }
  items[1].selected = true
  local state, project = makeTimebaseReaper(items)

  local inside = nil
  local result = Common.withTimeTimebases(0, 10.0, function()
    inside = {
      itemtimelock = project.sws_config["itemtimelock"],
      tempoenvtimelock = project.sws_config["tempoenvtimelock"],
      modes = itemModes(items),
      commands = #state.commands
    }
    return 42
  end)

  lu.assertEquals(result, 42)
  lu.assertEquals(inside, {
    itemtimelock = 0,
    tempoenvtimelock = 0,
    modes = { 0, 0, -1, 0, 0 },
    commands = 1
  })
  lu.assertEquals(project.sws_config["itemtimelock"], 1)
  lu.assertEquals(project.sws_config["tempoenvtimelock"], 2)
  lu.assertEquals(itemModes(items), { 1, 2, -1, 0, 1 })
  lu.assertEquals(itemSelection(items), { true, false, false, false, false })
  lu.assertEquals(#state.commands, 2)
  lu.assertEquals(state.commands[1].name, "_BR_MIDI_PROJ_TEMPO_ENB_TIME")
  lu.assertEquals(state.commands[1].items, { midi })
  lu.assertEquals(state.commands[2].name, "_BR_MIDI_PROJ_TEMPO_DIS")
  lu.assertEquals(state.commands[2].items, { midi })
  FakeReaper.assertUndoBalanced(state)
end

function TestCommon:testWithTimeTimebases_skips_unaffected_midi()
  local items = {
    -- Ends exactly where the tempo change starts
    midiItem("IGNTEMPO 0 120 4 4", { D_POSITION = 0.0, D_LENGTH = 10.0 }),
    -- Already ignores project tempo
    midiItem("IGNTEMPO 1 120 4 4", { D_POSITION = 5.0, D_LENGTH = 10.0 }),
    audioItem({ D_POSITION = 5.0, D_LENGTH = 10.0 })
  }
  local state = makeTimebaseReaper(items)

  Common.withTimeTimebases(0, 10.0, function() end)

  lu.assertEquals(#state.commands, 0)
end

function TestCommon:testWithTimeTimebases_restores_on_failure()
  local midi = midiItem("IGNTEMPO 0 120 4 4", { C_BEATATTACHMODE = 2, D_LENGTH = 10.0 })
  local items = { audioItem({ C_BEATATTACHMODE = 1 }), midi }
  local state, project = makeTimebaseReaper(items)

  local ok, e = pcall(Common.withTimeTimebases, 0, 0.0, function() error("boom") end)

  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "boom")
  lu.assertEquals(project.sws_config["itemtimelock"], 1)
  lu.assertEquals(project.sws_config["tempoenvtimelock"], 2)
  lu.assertEquals(itemModes(items), { 1, 2 })
  lu.assertEquals(#state.commands, 2)
  lu.assertEquals(state.commands[2].name, "_BR_MIDI_PROJ_TEMPO_DIS")
  FakeReaper.assertUndoBalanced(state)
end

function TestCommon:testWithTimeTimebases_restores_when_sws_action_missing()
  local items = { audioItem({ C_BEATATTACHMODE = 1 }), midiItem("IGNTEMPO 0 120 4 4", { D_LENGTH = 10.0 }) }
  local state, project = makeTimebaseReaper(items)
  state.failures["NamedCommandLookup"] = true
  local called = false

  local ok, e = pcall(Common.withTimeTimebases, 0, 0.0, function() called = true end)

  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "NamedCommandLookup failed for command _BR_MIDI_PROJ_TEMPO_ENB_TIME")
  lu.assertFalse(called)
  lu.assertEquals(project.sws_config["itemtimelock"], 1)
  lu.assertEquals(itemModes(items), { 1, -1 })
  lu.assertEquals(#state.commands, 0)
  FakeReaper.assertUndoBalanced(state)
end

function TestCommon:testWithTimeTimebases_unreadable_config()
  local state, project = makeTimebaseReaper({ audioItem({ C_BEATATTACHMODE = 1 }) })
  project.sws_config["tempoenvtimelock"] = nil
  local called = false

  local ok, e = pcall(Common.withTimeTimebases, 0, 0.0, function() called = true end)

  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "SNM_GetIntConfigVarEx failed for tempoenvtimelock")
  lu.assertFalse(called)
  lu.assertEquals(project.sws_config["itemtimelock"], 1)
  FakeReaper.assertUndoBalanced(state)
end

function TestCommon:testWithUndoBlock_closes_on_failure()
  reaper = FakeReaper.make({ sws_installed = true })
  local state = reaper._getState()

  local ok, e = pcall(Common.withUndoBlock, "Thing", function() error("boom") end)

  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "boom")
  lu.assertEquals(state.undo_blocks, { { descchange = "Thing", extraflags = -1 } })
  FakeReaper.assertUndoBalanced(state)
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
  reaper = FakeReaper.make({ sws_installed = true })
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
