local ROOT = debug.getinfo(1, "S").source:match("^@?(.*[/\\])") .. "../../"
package.path = ROOT .. "tests/?.lua;" .. ROOT .. "shared/?.lua;" .. ROOT .. "ChordTrack/?.lua;" .. package.path

local FakeReaper = require("test_lib.fake_reaper")
local ReaperTest = require("test_lib.reaper_test")
local lu = require("luaunit")

TestRender = ReaperTest.class({ unload_packages = true })

function TestRender:testBasics()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = {
    {
      ext_state = {
        ["rcook_ChordTrack"] = {
          ["ChordTrackName"] = "CHORD_TRACK",
          ["MidiTrackName"] = "MIDI_TRACK",
          ["AlwaysPromptToOverwrite"] = "##false##"
        }
      },
      tracks = {
        {
          ["flags"] = 1,
          ["items"] = {
            { ["params"] = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 0, ["P_NOTES"] = "D" } },
            { ["params"] = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 2.0, ["P_NOTES"] = "Bm" } },
            { ["params"] = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 4.0, ["P_NOTES"] = "G" } },
            { ["params"] = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 6.0, ["P_NOTES"] = "A" } }
          },
          ["params"] = {
            ["P_NAME"] = "CHORD_TRACK"
          }
        }
      }
    }
  }

  local module = require("rcook_ChordTrack_Render")

  lu.assertNotIsNil(module)
  lu.assertEquals(#state.projects[1].tracks, 2)
  local midi_track = state.projects[1].tracks[2]
  lu.assertEquals(midi_track.flags, 1)
  lu.assertEquals(midi_track.params["P_NAME"], "MIDI_TRACK")
  lu.assertEquals(#midi_track.items, 1)
  local item = midi_track.items[1]
  lu.assertEquals(item.type, "midi")
  lu.assertEquals(item.starttime, 0)
  lu.assertEquals(item.endtime, 8.0)
  local take = item.active_take
  lu.assertEquals(take.params["P_NAME"], "ChordTrack Take")
  lu.assertEquals(take.type, "midi")
  local notes = take.notes
  lu.assertEquals(#notes, 12)
  lu.assertEquals(notes[1].pitch, 62)
  lu.assertEquals(notes[1].startppqpos, 0)
  lu.assertEquals(notes[1].endppqpos, 3840.0)
  lu.assertEquals(notes[2].pitch, 66)
  lu.assertEquals(notes[2].startppqpos, 0)
  lu.assertEquals(notes[2].endppqpos, 3840.0)
  lu.assertEquals(notes[3].pitch, 69)
  lu.assertEquals(notes[3].startppqpos, 0)
  lu.assertEquals(notes[3].endppqpos, 3840.0)
  lu.assertEquals(notes[4].pitch, 71)
  lu.assertEquals(notes[4].startppqpos, 3840.0)
  lu.assertEquals(notes[4].endppqpos, 7680.0)
  lu.assertEquals(notes[5].pitch, 74)
  lu.assertEquals(notes[5].startppqpos, 3840.0)
  lu.assertEquals(notes[5].endppqpos, 7680.0)
  lu.assertEquals(notes[6].pitch, 78)
  lu.assertEquals(notes[6].startppqpos, 3840.0)
  lu.assertEquals(notes[6].endppqpos, 7680.0)
  lu.assertEquals(notes[7].pitch, 67)
  lu.assertEquals(notes[7].startppqpos, 7680.0)
  lu.assertEquals(notes[7].endppqpos, 11520.0)
  lu.assertEquals(notes[8].pitch, 71)
  lu.assertEquals(notes[8].startppqpos, 7680.0)
  lu.assertEquals(notes[8].endppqpos, 11520.0)
  lu.assertEquals(notes[9].pitch, 74)
  lu.assertEquals(notes[9].startppqpos, 7680.0)
  lu.assertEquals(notes[9].endppqpos, 11520.0)
  lu.assertEquals(notes[10].pitch, 69)
  lu.assertEquals(notes[10].startppqpos, 11520.0)
  lu.assertEquals(notes[10].endppqpos, 15360.0)
  lu.assertEquals(notes[11].pitch, 73)
  lu.assertEquals(notes[11].startppqpos, 11520.0)
  lu.assertEquals(notes[11].endppqpos, 15360.0)
  lu.assertEquals(notes[12].pitch, 76)
  lu.assertEquals(notes[12].startppqpos, 11520.0)
  lu.assertEquals(notes[12].endppqpos, 15360.0)
  FakeReaper.assertUndoBalanced(state)
end

local MODULE = "rcook_ChordTrack_Render"
local PROMPT_KEY = "Render Chords to MIDI Track|2|Chord track,MIDI track|Chords,ChordMidi"
local MB_CANCEL = 2

local function chordTrack(name)
  return {
    flags = 1,
    items = {
      { params = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = 0, ["P_NOTES"] = "C" } }
    },
    params = { ["P_NAME"] = name }
  }
end

-- No project settings: Render prompts with GetUserInputs, passing the optional extrawidth argument
function TestRender:testPromptsWhenNoProjectSettings()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { tracks = { chordTrack("Chords") } } }
  local user_input = { called = 0, responses = { "Chords,ChordMidi" } }
  state.user_inputs = { [PROMPT_KEY] = user_input }

  require(MODULE)

  lu.assertEquals(user_input.called, 1)
  local tracks = state.projects[1].tracks
  lu.assertEquals(#tracks, 2)
  lu.assertEquals(tracks[2].params["P_NAME"], "ChordMidi")
  lu.assertEquals(#tracks[2].items[1].active_take.notes, 3)
  FakeReaper.assertUndoBalanced(state)
end

function TestRender:testCancelPrompt()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { tracks = { chordTrack("Chords") } } }
  state.user_inputs = { [PROMPT_KEY] = { called = 0, responses = { false } } }

  require(MODULE)

  lu.assertEquals(#state.projects[1].tracks, 1)
  lu.assertEquals(#state.undo_blocks, 0)
  lu.assertEquals(#state.alert_messages, 0)
end

function TestRender:testCancelOverwrite()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  local existing = { type = "midi", params = {}, takes = {} }
  state.projects = {
    {
      ext_state = {
        ["rcook_ChordTrack"] = {
          ["ChordTrackName"] = "Chords",
          ["MidiTrackName"] = "ChordMidi",
          ["AlwaysPromptToOverwrite"] = "##true##"
        }
      },
      tracks = {
        chordTrack("Chords"),
        { flags = 1, items = { existing }, params = { ["P_NAME"] = "ChordMidi" } }
      }
    }
  }
  state.message_box_responses = { MB_CANCEL }

  require(MODULE)

  lu.assertEquals(state.alert_messages, { "Replace existing 1 item(s) on track \"ChordMidi\"?|Render Chords to MIDI Track|1" })
  local midi_items = state.projects[1].tracks[2].items
  lu.assertEquals(#midi_items, 1)
  lu.assertIs(midi_items[1], existing)
  lu.assertEquals(#state.undo_blocks, 0)
end

local function runRenderPrompt(response)
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { tracks = { chordTrack("Chords") } } }
  state.user_inputs = { [PROMPT_KEY] = { called = 0, responses = { response } } }
  local ok, e = pcall(require, MODULE)
  lu.assertTrue(ok, tostring(e))
  lu.assertEquals(#state.error_messages, 0)
  FakeReaper.assertUndoBalanced(state)
  return state
end

-- ISS-008: an empty field used to fail assert(#values == 2)
function TestRender:testPromptEmptyMidiTrack()
  local state = runRenderPrompt("Chords,")
  lu.assertEquals(state.alert_messages, {
    "Please enter both a chord track name and a MIDI track name.|Render Chords to MIDI Track|0"
  })
  lu.assertEquals(#state.projects[1].tracks, 1)
end

function TestRender:testPromptEmptyChordTrack()
  local state = runRenderPrompt(" ,ChordMidi")
  lu.assertEquals(state.alert_messages, {
    "Please enter both a chord track name and a MIDI track name.|Render Chords to MIDI Track|0"
  })
  lu.assertEquals(#state.projects[1].tracks, 1)
end

function TestRender:testPromptNamesAreTrimmed()
  local state = runRenderPrompt(" Chords , My Midi ")
  lu.assertEquals(#state.alert_messages, 0)
  lu.assertEquals(state.projects[1].tracks[2].params["P_NAME"], "My Midi")
end

-- pin_tracks = nil leaves PinTracks unset, as in projects saved before the setting existed
local function savedProps(always_prompt, pin_tracks, midi_track_name)
  local pin_value = nil
  if pin_tracks ~= nil then
    pin_value = pin_tracks and "##true##" or "##false##"
  end
  return {
    ["rcook_ChordTrack"] = {
      ["ChordTrackName"] = "Chords",
      ["MidiTrackName"] = midi_track_name or "ChordMidi",
      ["AlwaysPromptToOverwrite"] = always_prompt and "##true##" or "##false##",
      ["PinTracks"] = pin_value
    }
  }
end

local function namedTrack(name, items)
  return { flags = 1, items = items or {}, params = { ["P_NAME"] = name } }
end

local function chordItem(pos, name)
  return { params = { ["D_LENGTH"] = 2.0, ["D_POSITION"] = pos, ["P_NOTES"] = name } }
end

local function renderWithInvalidChords(responses, existing_midi_items)
  reaper = FakeReaper.make()
  local state = reaper._getState()
  local tracks = {
    namedTrack("Chords", { chordItem(0, "C"), chordItem(2.0, "Cx"), chordItem(4.0, "G"), chordItem(6.0, "H7") })
  }
  if existing_midi_items then
    table.insert(tracks, namedTrack("ChordMidi", existing_midi_items))
  end
  state.projects = { { ext_state = savedProps(true), tracks = tracks } }
  state.message_box_responses = responses

  require(MODULE)

  return state
end

local INVALID_CHORDS_PROMPT =
  "2 chord item(s) have invalid chord names and will be skipped:\n\n\"Cx\" at 2.000\n\"H7\" at 6.000\n\nRender anyway?|"
  .. "Render Chords to MIDI Track|1"

-- ISS-028: invalid chord names used to be skipped silently
function TestRender:testInvalidChordsConfirmed()
  local state = renderWithInvalidChords({})

  lu.assertEquals(state.alert_messages, { INVALID_CHORDS_PROMPT })
  local tracks = state.projects[1].tracks
  lu.assertEquals(#tracks, 2)
  lu.assertEquals(#tracks[2].items[1].active_take.notes, 6)
  FakeReaper.assertUndoBalanced(state)
end

-- ISS-028: Cancel must leave the project unchanged, and come before the overwrite prompt
function TestRender:testInvalidChordsCancelled()
  local old_items = { { type = "midi", params = {}, takes = {} } }
  local state = renderWithInvalidChords({ MB_CANCEL }, old_items)

  lu.assertEquals(state.alert_messages, { INVALID_CHORDS_PROMPT })
  local tracks = state.projects[1].tracks
  lu.assertEquals(#tracks, 2)
  lu.assertEquals(tracks[2].items, old_items)
  lu.assertEquals(#state.undo_blocks, 0)
end

function TestRender:testManyInvalidChordsAreTruncated()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  local items = {}
  for i = 0, 11 do
    table.insert(items, chordItem(i * 2.0, "X" .. i))
  end
  state.projects = { { ext_state = savedProps(false), tracks = { namedTrack("Chords", items) } } }
  state.message_box_responses = { MB_CANCEL }

  require(MODULE)

  lu.assertEquals(#state.alert_messages, 1)
  local message = state.alert_messages[1]
  lu.assertStrContains(message, "12 chord item(s) have invalid chord names")
  lu.assertStrContains(message, "\"X9\" at 18.000\n... and 2 more\n")
  lu.assertNotStrContains(message, "X10")
  lu.assertEquals(#state.projects[1].tracks, 1)
end

-- ISS-016: a new MIDI track used to be inserted at index 1, wherever the chord track was
function TestRender:testMidiTrackInsertedAfterChordTrack()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = {
    { ext_state = savedProps(false), tracks = { namedTrack("Drums"), namedTrack("Bass"), chordTrack("Chords"), namedTrack("Vocals") } }
  }

  require(MODULE)

  local names = {}
  for i, track in ipairs(state.projects[1].tracks) do names[i] = track.params["P_NAME"] end
  lu.assertEquals(names, { "Drums", "Bass", "Chords", "ChordMidi", "Vocals" })
  lu.assertEquals(state.projects[1].tracks[4].flags, 1)
  FakeReaper.assertUndoBalanced(state)
end

function TestRender:testReplacesExistingItems()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  local old_items = { { type = "midi", params = {}, takes = {} }, { type = "midi", params = {}, takes = {} } }
  state.projects = {
    { ext_state = savedProps(false), tracks = { chordTrack("Chords"), namedTrack("ChordMidi", old_items) } }
  }

  require(MODULE)

  local midi_items = state.projects[1].tracks[2].items
  lu.assertEquals(#midi_items, 1)
  lu.assertEquals(#midi_items[1].active_take.notes, 3)
  FakeReaper.assertUndoBalanced(state)
end

-- ISS-016: a failure inside the undo block used to leave it open, after the existing MIDI items were deleted
function TestRender:testCreateItemFailureClosesUndoBlockAndKeepsItems()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  local existing = { type = "midi", params = {}, takes = {} }
  state.projects = {
    { ext_state = savedProps(false), tracks = { chordTrack("Chords"), namedTrack("ChordMidi", { existing }) } }
  }
  state.failures["CreateNewMIDIItemInProj"] = true

  local ok, e = pcall(require, MODULE)

  lu.assertFalse(ok)
  lu.assertStrContains(tostring(e), "CreateNewMIDIItemInProj failed")
  FakeReaper.assertUndoBalanced(state)
  lu.assertEquals(#state.undo_blocks, 1)
  local midi_items = state.projects[1].tracks[2].items
  lu.assertEquals(#midi_items, 1)
  lu.assertIs(midi_items[1], existing)
end

function TestRender:testCreateItemFailureWithNewTrackClosesUndoBlock()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { ext_state = savedProps(false), tracks = { chordTrack("Chords") } } }
  state.failures["CreateNewMIDIItemInProj"] = true

  local ok = pcall(require, MODULE)

  lu.assertFalse(ok)
  FakeReaper.assertUndoBalanced(state)
  lu.assertEquals(#state.undo_blocks, 1)
end

function TestRender:testEmptyChordTrackDoesNotCreateMidiTrack()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { ext_state = savedProps(false), tracks = { namedTrack("Chords") } } }

  require(MODULE)

  lu.assertEquals(state.alert_messages, { "Chord track \"Chords\" contains no chords.|Render Chords to MIDI Track|0" })
  lu.assertEquals(#state.projects[1].tracks, 1)
  lu.assertEquals(#state.undo_blocks, 0)
end

-- ISS-024: with the same name for both tracks, the chord track was found as the MIDI track, so its chord items were deleted
local SAME_NAME_MESSAGE = "The chord track and the MIDI track must have different names.|Render Chords to MIDI Track|0"

function TestRender:testSameSavedTrackNamesKeepsChords()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  local chord_track = chordTrack("Chords")
  local chord_item = chord_track.items[1]
  state.projects = {
    {
      ext_state = {
        ["rcook_ChordTrack"] = {
          ["ChordTrackName"] = "Chords",
          ["MidiTrackName"] = "Chords",
          ["AlwaysPromptToOverwrite"] = "##false##"
        }
      },
      tracks = { chord_track }
    }
  }

  require(MODULE)

  lu.assertEquals(state.alert_messages, { SAME_NAME_MESSAGE })
  lu.assertEquals(#state.projects[1].tracks, 1)
  lu.assertEquals(#chord_track.items, 1)
  lu.assertIs(chord_track.items[1], chord_item)
  lu.assertEquals(#state.undo_blocks, 0)
end

function TestRender:testPromptSameTrackNames()
  local state = runRenderPrompt(" Chords ,Chords")
  lu.assertEquals(state.alert_messages, { SAME_NAME_MESSAGE })
  lu.assertEquals(#state.projects[1].tracks, 1)
  lu.assertEquals(#state.projects[1].tracks[1].items, 1)
  lu.assertEquals(#state.undo_blocks, 0)
end

local function renderNewMidiTrack(ext_state)
  reaper = FakeReaper.make()
  local state = reaper._getState()
  state.projects = { { ext_state = ext_state, tracks = { chordTrack("Chords") } } }
  require(MODULE)
  FakeReaper.assertUndoBalanced(state)
  lu.assertEquals(#state.projects[1].tracks, 2)
  return state, state.projects[1].tracks[2]
end

function TestRender:testPinTracksPinsNewMidiTrack()
  local state, midi_track = renderNewMidiTrack(savedProps(false, true))
  lu.assertEquals(midi_track.params["B_TCPPIN"], 1)
  lu.assertEquals(state.adjust_windows_calls, { false })
end

function TestRender:testNoPinTracksDoesNotPinNewMidiTrack()
  local state, midi_track = renderNewMidiTrack(savedProps(false, false))
  lu.assertNil(midi_track.params["B_TCPPIN"])
  lu.assertEquals(state.adjust_windows_calls, { false })
end

function TestRender:testMissingPinTracksPinsNewMidiTrack()
  local _, midi_track = renderNewMidiTrack(savedProps(false, nil))
  lu.assertEquals(midi_track.params["B_TCPPIN"], 1)
end

function TestRender:testPromptPinsNewMidiTrack()
  local state = runRenderPrompt("Chords,ChordMidi")
  lu.assertEquals(state.projects[1].tracks[2].params["B_TCPPIN"], 1)
  lu.assertEquals(state.adjust_windows_calls, { false })
end

local function renderExistingMidiTrack(pin_tracks, initial_pin)
  reaper = FakeReaper.make()
  local state = reaper._getState()
  local midi_track = namedTrack("ChordMidi")
  midi_track.params["B_TCPPIN"] = initial_pin
  state.projects = { { ext_state = savedProps(false, pin_tracks), tracks = { chordTrack("Chords"), midi_track } } }
  require(MODULE)
  lu.assertEquals(#state.projects[1].tracks, 2)
  lu.assertEquals(#midi_track.items, 1)
  return midi_track
end

function TestRender:testPinTracksDoesNotPinExistingMidiTrack()
  lu.assertEquals(renderExistingMidiTrack(true, 0).params["B_TCPPIN"], 0)
end

function TestRender:testNoPinTracksDoesNotUnpinExistingMidiTrack()
  lu.assertEquals(renderExistingMidiTrack(false, 1).params["B_TCPPIN"], 1)
end

-- BUG-001: rendering to a second MIDI track below pinned tracks must leave the first MIDI track's item alone
function TestRender:testSecondPinnedMidiTrackKeepsFirst()
  reaper = FakeReaper.make()
  local state = reaper._getState()
  local chord_track = chordTrack("Chords")
  chord_track.params["B_TCPPIN"] = 1
  local existing = { type = "midi", params = {}, takes = {} }
  local first_midi_track = namedTrack("ChordMidi", { existing })
  first_midi_track.params["B_TCPPIN"] = 1
  state.projects = {
    { ext_state = savedProps(false, true, "ChordMidi2"), tracks = { chord_track, first_midi_track } }
  }

  require(MODULE)

  local tracks = state.projects[1].tracks
  lu.assertEquals(#tracks, 3)
  lu.assertIs(tracks[1], chord_track)
  lu.assertEquals(tracks[2].params["P_NAME"], "ChordMidi2")
  lu.assertEquals(tracks[2].params["B_TCPPIN"], 1)
  lu.assertEquals(#tracks[2].items, 1)
  lu.assertIs(tracks[3], first_midi_track)
  lu.assertEquals(first_midi_track.params["P_NAME"], "ChordMidi")
  lu.assertEquals(#first_midi_track.items, 1)
  lu.assertIs(first_midi_track.items[1], existing)
  lu.assertEquals(state.adjust_windows_calls, { false })
  FakeReaper.assertUndoBalanced(state)
end

os.exit(lu.LuaUnit.run())
