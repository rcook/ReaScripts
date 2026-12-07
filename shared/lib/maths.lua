-- @noindex
-- @description Mathematical Functions
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Maths = {}

function Maths.to_integer(obj)
  local value = math.tointeger(obj)
  assert(Maths.is_integer(value))
  return value
end

function Maths.is_number(obj)
  return type(obj) == "number"
end

function Maths.is_integer(obj)
  return Maths.is_number(obj) and math.tointeger(obj) == obj
end

return Maths
