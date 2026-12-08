-- @noindex
-- @description Mathematical Functions
-- @author Richard Cook
-- @version 0.0

local Maths = {}

function Maths.toInteger(obj)
  local value = math.tointeger(obj)
  assert(Maths.isInteger(value))
  return value
end

function Maths.isNumber(obj)
  return type(obj) == "number"
end

function Maths.isInteger(obj)
  return Maths.isNumber(obj) and math.tointeger(obj) == obj
end

return Maths
