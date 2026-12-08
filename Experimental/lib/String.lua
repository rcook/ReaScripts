local String = {}

function String.splitLines(s)
  local lines

  assert(s)

  lines = {}
  for line in (s .. "\n"):gmatch("(.-)\n") do
    lines[#lines + 1] = line:gsub("\r$", "")
  end
  return lines
end

function String.startsWith(s, prefix)
  assert(s)
  assert(prefix)

  return s:sub(1, #prefix) == prefix
end

function String.trimWhitespace(s)
  assert(s)

  return s:match("^%s*(.-)%s*$")
end

function String.parseInt(s)
  local value

  assert(s)

  value = tonumber(s)
  if not value or value % 1 ~= 0 then
    return nil, string.format("%s is not an integer", s)
  end
  return value
end

return String
