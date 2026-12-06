local Util = {}

function Util.is_number(obj)
  return type(obj) == "number"
end

function Util.is_integer(obj)
  return is_number(obj) and math.tointeger(obj) == obj
end

return Util
