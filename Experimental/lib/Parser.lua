local Buffer <const> = require("lib/Buffer")

local String <const> = require("lib/String")
local parseInt <const> = String.parseInt
local splitLines <const> = String.splitLines
local startsWith <const> = String.startsWith
local trimWhitespace <const> = String.trimWhitespace

local Util <const> = require("lib/Util")
local log <const> = Util.log
local splitHeadTail <const> = Util.splitHeadTail

local Parser = {}

local function fetchLine(lines, i)
  local line

  assert(i >= 1)

  while true do
    if i > #lines then
      return nil
    end
    line = trimWhitespace(lines[i])
    i = i + 1
    if #line > 0 and not startsWith(line, "#") then
      return line, i
    end
  end
  return nil
end

local function parseEntry(s, delimiter)
  local notes, start, first, last, token, note, in_note, out_notes

  delimiter = delimiter or " "
  assert(delimiter ~= "")

  notes = {}
  start = 1

  while true do
 
    first, last = s:find(delimiter, start, true)
    token = trimWhitespace(s:sub(start, first and first - 1 or #s))

    note = parseInt(token)
    if not note or note % 1 ~= 0 then
      return nil, string.format("%s is not a MIDI note number", token)
    end
    if note < 0 or note > 127 then
      return nil, string.format("token  %s is not a MIDI note number", item)
    end

    table.insert(notes, note)

    if not first then
      break
    end
    start = last + 1
  end

  if #notes < 1 then
    return nil, string.format("invalid entry %s", s)
  end

  in_note, out_notes = splitHeadTail(notes)
  if #out_notes > Buffer.MAX_OUT_NOTES then
    return nil, string.format("too many notes in entry for %d", in_note)
  end
  return {
    in_note = in_note,
    out_notes = out_notes
  }
end

function Parser.parseMapping(s)
  local lines, i, line, mode, e, entries, entry

  lines = splitLines(s)
  i = 1
  line, i = fetchLine(lines, i)  

  mode, e = parseInt(line)
  if e then
    return nil, e
  end
  if mode ~= 0 and mode ~= 1 then
    return nil, string.format("invalid mode %d", mode)
  end

  entries = {}
  while true do
    line, i = fetchLine(lines, i)
    if not line then
      break
    end
    entry, e = parseEntry(line)
    if e then
      return nil, e
    end
    table.insert(entries, entry)
  end

  return {
    mode = mode,
    entries = entries
  }
end

return Parser
