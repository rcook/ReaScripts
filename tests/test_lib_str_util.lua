local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local StrUtil = require("lib/str_util")
local lu = require("luaunit")

TestStrUtil = {}

function TestStrUtil:testSplitDefaultDelim()
  lu.assertEquals(StrUtil.split("hello world"), {"hello", "world"})
end

function TestStrUtil:testSplitDelim()
  lu.assertEquals(StrUtil.split("hello,world", ","), {"hello", "world"})
end

function TestStrUtil:testStartsWith()
  lu.assertTrue(StrUtil.startsWith("hello", "he"))
  lu.assertFalse(StrUtil.startsWith("hello", "x"))
end

os.exit(lu.LuaUnit.run())
