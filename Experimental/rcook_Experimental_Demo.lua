-- @noindex
-- @description Demo
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) .. "shared/?.lua"
local Example = require("lib/example")

Example.alert(string.format("Hello from %s", SRC))
