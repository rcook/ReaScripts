local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local lu = require("luaunit")

TestFakeReaper = {}

local function note(startppqpos, pitch)
  return { startppqpos = startppqpos, pitch = pitch }
end

function TestFakeReaper:testMidiSortWithDuplicateNotes()
  local r = FakeReaper.make()
  local take = { notes = {} }
  -- Enough duplicates that an invalid comparator is detected by table.sort
  for _ = 1, 50 do
    table.insert(take.notes, note(0, 60))
    table.insert(take.notes, note(0, 64))
    table.insert(take.notes, note(480, 60))
  end
  r.MIDI_Sort(take)
  for i = 2, #take.notes do
    local a, b = take.notes[i - 1], take.notes[i]
    lu.assertTrue(a.startppqpos < b.startppqpos or (a.startppqpos == b.startppqpos and a.pitch <= b.pitch))
  end
end

function TestFakeReaper:testGetUserInputsAcceptsExtraWidth()
  local r = FakeReaper.make()
  local state = r._getState()
  state.user_inputs = { ["T|1|A|x"] = { called = 0, responses = { "y" } } }
  local ok, s = r.GetUserInputs("T", 1, "A", "x", 0)
  lu.assertTrue(ok)
  lu.assertEquals(s, "y")
end

function TestFakeReaper:testGetUserInputsCancel()
  local r = FakeReaper.make()
  local state = r._getState()
  state.user_inputs = { ["T|1|A|x"] = { called = 0, responses = { false } } }
  local ok, s = r.GetUserInputs("T", 1, "A", "x")
  lu.assertFalse(ok)
  lu.assertEquals(s, "")
end

function TestFakeReaper:testTempoMarkers()
  local r = FakeReaper.make()
  lu.assertEquals(r.CountTempoTimeSigMarkers(0), 0)
  lu.assertTrue(r.SetTempoTimeSigMarker(0, -1, 10.0, -1, -1, 120, 4, 4, false))
  lu.assertTrue(r.SetTempoTimeSigMarker(0, -1, 5.0, -1, -1, 90, 3, 4, false))
  lu.assertEquals(r.CountTempoTimeSigMarkers(0), 2)

  local ok, timepos, _, _, bpm, num, denom = r.GetTempoTimeSigMarker(0, 0)
  lu.assertTrue(ok)
  lu.assertEquals({ timepos, bpm, num, denom }, { 5.0, 90, 3, 4 })

  lu.assertTrue(r.SetTempoTimeSigMarker(0, 1, 10.0, -1, -1, 60, 6, 8, false))
  ok, timepos, _, _, bpm, num, denom = r.GetTempoTimeSigMarker(0, 1)
  lu.assertTrue(ok)
  lu.assertEquals({ timepos, bpm, num, denom }, { 10.0, 60, 6, 8 })

  lu.assertFalse(r.GetTempoTimeSigMarker(0, 2))
  lu.assertFalse(r.DeleteTempoTimeSigMarker(0, 2))
  lu.assertTrue(r.DeleteTempoTimeSigMarker(0, 0))
  lu.assertEquals(r.CountTempoTimeSigMarkers(0), 1)
end

function TestFakeReaper:testTimeSelection()
  local r = FakeReaper.make()
  lu.assertEquals({ r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false) }, { 0, 0 })
  r.GetSet_LoopTimeRange2(0, true, false, 1.5, 3.0, false)
  lu.assertEquals({ r.GetSet_LoopTimeRange2(0, false, false, 0, 0, false) }, { 1.5, 3.0 })
  lu.assertEquals({ r.GetSet_LoopTimeRange2(0, false, true, 0, 0, false) }, { 0, 0 })
end

function TestFakeReaper:testUndoBalance()
  local r = FakeReaper.make()
  local state = r._getState()
  FakeReaper.assertUndoBalanced(state)
  r.Undo_BeginBlock()
  lu.assertFalse(pcall(FakeReaper.assertUndoBalanced, state))
  r.Undo_EndBlock("x", -1)
  FakeReaper.assertUndoBalanced(state)
  lu.assertFalse(pcall(r.Undo_EndBlock, "y", -1))
end

function TestFakeReaper:testMessageBoxResponses()
  local r = FakeReaper.make()
  local state = r._getState()
  state.message_box_responses = { 2 }
  lu.assertEquals(r.ShowMessageBox("a", "t", 1), 2)
  lu.assertEquals(r.ShowMessageBox("b", "t", 1), 1)
end

function TestFakeReaper:testDeferRunsUntilDrained()
  local r = FakeReaper.make()
  local count = 0
  local function loop()
    count = count + 1
    if count < 3 then r.defer(loop) end
  end
  r.defer(loop)
  r._runDeferred(10)
  lu.assertEquals(count, 3)

  local function forever() r.defer(forever) end
  r.defer(forever)
  lu.assertFalse(pcall(r._runDeferred, 5))
end

function TestFakeReaper:testProjExtState()
  local r = FakeReaper.make()
  lu.assertEquals(r.GetProjExtState(0, "ext", "k"), 0)
  r.SetProjExtState(0, "ext", "k", "v")
  lu.assertEquals({ r.GetProjExtState(0, "ext", "k") }, { 1, "v" })
  r.SetProjExtState(0, "ext", "k", "")
  lu.assertEquals(r.GetProjExtState(0, "ext", "k"), 0)
end

function TestFakeReaper:testBareProjectGetsDefaults()
  local r = FakeReaper.make()
  r._getState().projects = { {} }
  lu.assertEquals(r.CountTracks(0), 0)
  lu.assertEquals(r.CountTempoTimeSigMarkers(0), 0)
  lu.assertEquals(r.GetProjExtState(0, "ext", "k"), 0)
end

function TestFakeReaper:testImGuiFrames()
  local r = FakeReaper.make({ reaimgui_installed = true })
  local state = r._getState()
  state.imgui.frames = {
    { inputs = { ["##name"] = "new" }, clicks = { "OK" } },
    { close = true }
  }
  local ctx = r.ImGui_CreateContext("t")
  lu.assertEquals({ r.ImGui_Begin(ctx, "t", true) }, { true, true })
  lu.assertEquals({ r.ImGui_InputText(ctx, "##name", "old") }, { true, "new" })
  lu.assertTrue(r.ImGui_Button(ctx, "OK"))
  lu.assertFalse(r.ImGui_Button(ctx, "Clear"))
  r.ImGui_End(ctx)
  state.imgui.frame = 2
  lu.assertEquals({ r.ImGui_Begin(ctx, "t", true) }, { true, false })
  lu.assertEquals({ r.ImGui_InputText(ctx, "##name", "old") }, { false, "old" })
  r.ImGui_End(ctx)
end

-- ReaImGui >= 0.9 rule: End only after a Begin that returned true
function TestFakeReaper:testImGuiEndRequiresVisibleBegin()
  local r = FakeReaper.make({ reaimgui_installed = true })
  local state = r._getState()
  state.imgui.frames = { { collapsed = true } }
  local ctx = r.ImGui_CreateContext("t")
  lu.assertFalse(pcall(r.ImGui_End, ctx))
  lu.assertEquals({ r.ImGui_Begin(ctx, "t", true) }, { false, true })
  lu.assertFalse(pcall(r.ImGui_End, ctx))
end

-- Project-wide item indexes run across tracks in track order
function TestFakeReaper:testGetMediaItemSpansTracks()
  local r = FakeReaper.make()
  local a, b, c, d = { takes = {} }, { takes = {} }, { takes = {} }, { takes = {} }
  r._getState().projects = {
    {
      tracks = {
        { items = { a, b } },
        { items = {} },
        { items = { c } },
        { items = { d } }
      }
    }
  }

  lu.assertEquals(r.CountMediaItems(0), 4)
  lu.assertIs(r.GetMediaItem(0, 0), a)
  lu.assertIs(r.GetMediaItem(0, 1), b)
  lu.assertIs(r.GetMediaItem(0, 2), c)
  lu.assertIs(r.GetMediaItem(0, 3), d)

  -- Deliberate difference from REAPER, which returns nil: out-of-range indexes fail loudly
  lu.assertFalse(pcall(r.GetMediaItem, 0, 4))
  lu.assertFalse(pcall(r.GetMediaItem, 0, -1))
end

function TestFakeReaper:testDeleteTrackMediaItem()
  local r = FakeReaper.make()
  local a, b = { params = {} }, { params = {} }
  local track = { items = { a, b }, params = {} }
  lu.assertTrue(r.DeleteTrackMediaItem(track, a))
  lu.assertEquals(#track.items, 1)
  lu.assertIs(track.items[1], b)
  lu.assertFalse(r.DeleteTrackMediaItem(track, a))
end

function TestFakeReaper:testTrackNumber()
  local r = FakeReaper.make()
  local state = r._getState()
  local t1, t2 = { items = {}, params = {} }, { items = {}, params = { ["D_VOL"] = 1.0 } }
  state.projects[1].tracks = { t1, t2 }
  lu.assertEquals(r.GetMediaTrackInfo_Value(t1, "IP_TRACKNUMBER"), 1.0)
  lu.assertEquals(r.GetMediaTrackInfo_Value(t2, "IP_TRACKNUMBER"), 2.0)
  lu.assertEquals(r.GetMediaTrackInfo_Value({ items = {}, params = {} }, "IP_TRACKNUMBER"), 0.0)
  lu.assertEquals(r.GetMediaTrackInfo_Value(t2, "D_VOL"), 1.0)
end

function TestFakeReaper:testSetMediaTrackInfoValue()
  local r = FakeReaper.make()
  local track = { items = {}, params = {} }
  lu.assertTrue(r.SetMediaTrackInfo_Value(track, "B_TCPPIN", 1))
  lu.assertEquals(r.GetMediaTrackInfo_Value(track, "B_TCPPIN"), 1)
end

function TestFakeReaper:testTrackListAdjustWindows()
  local r = FakeReaper.make()
  r.TrackList_AdjustWindows(false)
  r.TrackList_AdjustWindows(true)
  lu.assertEquals(r._getState().adjust_windows_calls, { false, true })
end

function TestFakeReaper:testFailureInjection()
  local r = FakeReaper.make({ sws_installed = true })
  local state = r._getState()
  lu.assertTrue(r.SNM_SetIntConfigVarEx(0, "x", 0))
  state.failures["SNM_SetIntConfigVarEx"] = true
  lu.assertFalse(r.SNM_SetIntConfigVarEx(0, "x", 0))
end

os.exit(lu.LuaUnit.run())
