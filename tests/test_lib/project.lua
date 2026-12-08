local StrUtil = require("lib.str_util")

local Project = {}

local startsWith = StrUtil.startsWith

local function isUserPackage(p)
  if startsWith(p, "lib.") then return true end
  if startsWith(p, "test_lib.") then return true end
  if string.find(p, "rcook") then return true end
  return false
end

function Project.unloadPackages()
  for p in pairs(package.loaded) do
    if isUserPackage(p) then
      package.loaded[p] = nil
    end
  end
end

return Project
