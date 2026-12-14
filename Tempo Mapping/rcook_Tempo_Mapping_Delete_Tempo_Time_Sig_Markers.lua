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

  Common.withUndoBlock("Delete all tempo and time signature markers", function()
    Common.withTimeTimebases(ctx.project_id, 0.0, function()
      Common.deleteTempoTimeSigMarkers(ctx.project_id)
    end)
  end)

  reaper.UpdateTimeline()
  Common.message("All project tempo and time signature markers successfully deleted")
end

Common.run("Delete All Project Tempo and Time Signature Markers", main)
