-- @noindex
-- @description Tempo Mapping: Delete all project tempo and time signature markers
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Common = require("lib/common")

local function main(ctx)
  Common.delete_all_tempo_time_sig_markers(ctx.project_id)
  reaper.UpdateTimeline()
  Common.message("All project tempo and time signature markers successfully deleted")
end

Common.run("Delete All Project Tempo and Time Signature Markers", main)
