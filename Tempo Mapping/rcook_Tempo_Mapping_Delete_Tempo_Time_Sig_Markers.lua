-- @noindex
-- @description Tempo Mapping: Delete all project tempo and time signature markers
-- @author Richard Cook
-- @version 0.0

local DIR = debug.getinfo(1, "S").source:match("^@?(.*[/\\])")
package.path = DIR .. "?.lua;" .. DIR .. "../shared/?.lua;" .. package.path

local Common = require("lib.common")

local function main(ctx)
  local count = reaper.CountTempoTimeSigMarkers(ctx.project_id)
  if count == 0 then
    Common.exit("There are no tempo or time signature markers to delete")
  end
  if not Common.confirm(string.format("Delete all %d tempo and time signature marker(s)?", count)) then
    Common.exit()
  end

  -- Always close the undo block, even on failure, so that the user can undo any partial changes
  reaper.Undo_BeginBlock()
  local is_ok, e = pcall(Common.deleteTempoTimeSigMarkers, ctx.project_id)
  reaper.Undo_EndBlock("Delete all tempo and time signature markers", -1)
  if not is_ok then
    error(e, 0)
  end

  reaper.UpdateTimeline()
  Common.message("All project tempo and time signature markers successfully deleted")
end

Common.run("Delete All Project Tempo and Time Signature Markers", main)
