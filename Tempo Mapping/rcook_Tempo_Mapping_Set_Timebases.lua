-- @noindex
-- @description Tempo Mapping: Set project and media item timebases
-- @author Richard Cook
-- @version 0.0

local DIR = debug.getinfo(1, "S").source:match("^@?(.*[/\\])")
package.path = DIR .. "?.lua;" .. DIR .. "../shared/?.lua;" .. package.path

local Common = require("lib.common")

local function main(ctx)
  if not reaper.SNM_SetIntConfigVarEx(ctx.project_id, "itemtimelock", 0) then
    Common.abort("SNM_SetIntConfigVarEx failed")
  end
  if not reaper.SNM_SetIntConfigVarEx(ctx.project_id, "tempoenvtimelock", 0) then
    Common.abort("SNM_SetIntConfigVarEx failed")
  end

  reaper.SelectAllMediaItems(ctx.project_id, true)
  Common.runActionCommand(ctx.project_id, "_BR_MIDI_PROJ_TEMPO_ENB_TIME")

  reaper.UpdateTimeline()

  Common.message("Project and media item timebases successfully set")
end

Common.run("Set Project and Media Item Timebases", main)
