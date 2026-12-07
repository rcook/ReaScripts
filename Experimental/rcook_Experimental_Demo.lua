-- @noindex
-- @description Demo
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Prelude = require("lib/prelude")

local alert = Prelude.alert

local function demoReaperMain()
  alert(string.format("Hello from %s", SRC))
end

if reaper then
  demoReaperMain()
end
