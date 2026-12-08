local GMEM_NAME <const> = "rcook_midi_multi_trigger"
local NOTE_COUNT <const> = 128
local MAX_OUT_NOTES <const> = 8
local NOTE_RECORD_LEN <const> = MAX_OUT_NOTES + 1

local String <const> = require("lib/String")
local parseInt <const> = String.parseInt
local splitLines <const> = String.splitLines
local startsWith <const> = String.startsWith
local trimWhitespace <const> = String.trimWhitespace

local Util <const> = require("lib/Util")
local log <const> = Util.log
local splitHeadTail <const> = Util.splitHeadTail

local Buffer = {}

Buffer.GMEM_NAME = GMEM_NAME
Buffer.MAX_OUT_NOTES = MAX_OUT_NOTES

local function writeNotesAllOff()
  local base

  for i = 0, NOTE_COUNT - 1 do
    base = i * NOTE_RECORD_LEN
    reaper.gmem_write(base, 0)
  end
end

local function writeNotesAllOn()
  local base

  for i = 0, NOTE_COUNT - 1 do
    base = i * NOTE_RECORD_LEN
    reaper.gmem_write(base, 1)
    reaper.gmem_write(base + 1, i)
  end
end

local function writeNotes(in_note, out_notes)
  local base

  assert(in_note >= 0 and in_note <= 127)
  assert(#out_notes <= MAX_OUT_NOTES)

  base = in_note * NOTE_RECORD_LEN
  reaper.gmem_write(base, #out_notes)
  for i, out_note in ipairs(out_notes) do
    assert(out_note >= 0 and out_note <= 127)
    reaper.gmem_write(base + i, out_note)
  end
end

function Buffer.writeMapping(mapping)
  reaper.gmem_attach(GMEM_NAME)

  if mapping.mode == 0 then
    writeNotesAllOff()
  elseif mapping.mode == 1 then
    writeNotesAllOn()
  else
    error("unreachable")
  end

  for _, entry in ipairs(mapping.entries) do
    writeNotes(entry.in_note, entry.out_notes)
  end
end

function Buffer.readMapping()
  local passthrough_count, entries, base, note_count, out_notes, mode, pruned_entries

  reaper.gmem_attach(GMEM_NAME)

  -- Heuristic for determining mode
  passthrough_count = 0

  entries = {}
  for in_note = 0, NOTE_COUNT - 1 do
    base = in_note * NOTE_RECORD_LEN
    note_count = reaper.gmem_read(base)

    if note_count > 0 then
      if note_count == 1 and reaper.gmem_read(base + 1) == in_note then
        passthrough_count = passthrough_count + 1
      end

      out_notes = {}
      for i = 1, note_count do
        table.insert(out_notes, reaper.gmem_read(base + i))
      end

      table.insert(entries, {
        in_note = in_note,
        out_notes = out_notes
      })
    end
  end

  -- If passthrough_count is large, then choose mode=1
  if passthrough_count > 100 then
    mode = 1
    pruned_entries = {}
    for _, entry in ipairs(entries) do
      if #entry.out_notes > 1 or #entry.out_notes == 1 and entry.out_notes[1] ~= entry.in_note then
        table.insert(pruned_entries, entry)
      end
    end
  else
    mode = 0
    pruned_entries = entries
  end

  return {
    mode = mode,
    entries = pruned_entries
  }
end

return Buffer
