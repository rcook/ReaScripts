-- @description MIDI Multi Trigger Control Panel
-- @version 1.0
-- @about
--   Control panel for MIDI Multi Trigger JSFX effect plugin
--
-- Requirements:
--   * REAPER with ReaImGui installed (via ReaPack / ReaTeam Extensions)
--   * MIDI Multi Trigger JSFX
--

if not reaper.ImGui_GetBuiltinPath then
	reaper.ShowMessageBox(
    "ReaImGui is not installed or is too old.",
    "Missing Dependency",
    0
  )
  return
end

package.path = reaper.ImGui_GetBuiltinPath()
  .. "/?.lua"
  .. ";"
  .. package.path
  .. ";"
  .. debug.getinfo(1, "S").source:match[[^@?(.*[\/])[^\/]-$]] .. "?.lua"

local WINDOW_TITLE <const> = "MIDI Multi Trigger Control Panel"
local FILE_FILTER <const> = "Text files|*.txt;*.text|All files|*.*"
local DEFAULT_TEXT <const> = "# Mode (0 = mute all by default, 1 = passthrough)\n0\n# Map 60 to (60, 64, 67)\n60 60 64 67\n# Map 61 to (50, 51, 52)\n61 50 51 52"

local ImGui <const> = require("imgui")("0.10")
local Buffer <const> = require("lib/Buffer")
local Parser <const> = require("lib/Parser")
local Util <const> = require("lib/Util")
local log <const> = Util.log

local function doValidate(state)
  local mapping, e

  mapping, e = Parser.parseMapping(state.text)
  if e then
    state.status = string.format("Validation failed: %s", e)
  else
    state.status = string.format("Validation succeeded: mode=%d, %d notes mapped", mapping.mode, #mapping.entries)
  end
end

local function doRead(state)
  local mapping, text

  mapping = Buffer.readMapping()

  text = string.format("# Retrieved from MIDI Multi Trigger JSFX (%s)\n\n", os.date())
  text = text .. string.format("# Mode\n%d\n\n# Note mappings\n", mapping.mode)

  for _, entry in ipairs(mapping.entries) do
    text = text .. string.format("%d", entry.in_note)
    if #entry.out_notes > 0 then
      for _, out_note in ipairs(entry.out_notes) do
        text = text .. " " .. string.format("%d", out_note)
      end
    end
    text = text .. "\n"
  end

  state.text = text
  state.status = string.format("Successfully read mappings for %d notes", #mapping.entries)
end

local function doWrite(state)
  local mapping, e, message, proj

  mapping, e = Parser.parseMapping(state.text)
  if e then
    state.status = string.format("Validation failed: %s", e)
    return
  end

  Buffer.writeMapping(mapping)

  -- Mark the current project as dirty
  proj = reaper.EnumProjects(-1, "")
  reaper.MarkProjectDirty(proj)

  state.status = string.format("Successfully wrote mappings for %d notes", #mapping.entries)
end

local function doImport(state)
  local ok, path, file, e, content

  ok, path = reaper.GetUserFileName(
    1,
    "Open text file",
    "",
    FILE_FILTER
  )
  if not ok or not path or #path == 0 then
    return
  end

  file, e = io.open(path, "rb")
  if not file then
    state.status = string.format("Could not import from file %s: %s", path, e)
    return
  end

  content = file:read("*a")
  file:close()

  if not content then
    state.status = string.format("Could not import from file %s", path)
    return
  end

  state.text = content
  doSend(state)
end

local function doExport(state)
  local ok, path, file, e, close_ok, close_e

  ok, path = reaper.GetUserFileName(
    0,
    "Save text file",
    ".txt",
    FILE_FILTER
  )
  if not ok or #path == 0 then
    return
  end

  file, e = io.open(path, "wb")
  if not file then
    state.status = string.format("Could not export to file %s: %s", path, e)
    return
  end

  ok, e = file:write(state.text)
  close_ok, close_e = file:close()

  if not ok then
    state.status = string.format("Could not export to file %s: %s", path, e)
    return
  end

  if not close_ok then
    state.status = string.format("Could not close file %s: %s", path, close_e)
    return
  end

  state.status = string.format("Successfully exported content to %s", path)
end

local function doReset(state)
  state.text = DEFAULT_TEXT
  state.status = "Content reset"
end

local function loop(state)
  local ctx, avail_width, changed

  ctx = state.ctx

  ImGui.SetNextWindowSize(ctx, 640, 520, ImGui.Cond_FirstUseEver)
  local visible, open = ImGui.Begin(ctx, WINDOW_TITLE, true)

  if visible then
    ImGui.Text(ctx, "Mapping")
    avail_width, _ = ImGui.GetContentRegionAvail(ctx)
    changed, state.text = ImGui.InputTextMultiline(
      ctx,
      "##input_text",
      state.text,
      avail_width,
      300
    )

    if ImGui.Button(ctx, "Validate") then
      doValidate(state)
    end

    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Read") then
      doRead(state)
    end

    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Write") then
      doWrite(state)
    end

    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Import...") then
      doImport(state)
    end

    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Export...") then
      doExport(state)
    end

    ImGui.SameLine(ctx)
    if ImGui.Button(ctx, "Reset") then
      doReset(state)
    end

    ImGui.Separator(ctx)
    ImGui.TextWrapped(ctx, state.status)
    ImGui.Text(ctx, string.format("Shared-memory block: %s", Buffer.GMEM_NAME))

    ImGui.End(ctx)
  end

  if open then
    reaper.defer(function() loop(state) end)
  end
end

local function main()
  local state

  state = {
    ctx = ImGui.CreateContext(WINDOW_TITLE),
    text = DEFAULT_TEXT,
    status = "Enter mapping or import from file"
  }
  reaper.defer(function() loop(state) end)
end

main()
