local BASE = debug.getinfo(1, "S").source:match([[^@?(.*[/\])[^/\]+$]])
package.path = package.path .. ";" .. BASE .. "../?.lua"
package.path = package.path .. ";" .. BASE .. "../../shared/?.lua"

local StrUtil = require("lib/str_util")
local lu = require("luaunit")

TestStrUtil = {}

function TestStrUtil:testSplitDefaultDelim()
  lu.assertEquals(StrUtil.split("hello world"), {"hello", "world"})
end

function TestStrUtil:testSplitDelim()
  lu.assertEquals(StrUtil.split("hello,world", ","), {"hello", "world"})
end

function TestStrUtil:testSplitKeepsEmptyFields()
  lu.assertEquals(StrUtil.split(",a", ","), {"", "a"})
  lu.assertEquals(StrUtil.split("a,,b", ","), {"a", "", "b"})
  lu.assertEquals(StrUtil.split("a,", ","), {"a", ""})
  lu.assertEquals(StrUtil.split(",", ","), {"", ""})
  lu.assertEquals(StrUtil.split("", ","), {""})
end

function TestStrUtil:testSplitMultiCharDelim()
  lu.assertEquals(StrUtil.split("a::b::", "::"), {"a", "b", ""})
end

function TestStrUtil:testSplitRejectsEmptyDelim()
  lu.assertErrorMsgContains("delimiter must not be empty", StrUtil.split, "abc", "")
end

function TestStrUtil:testStartsWith()
  lu.assertTrue(StrUtil.startsWith("hello", "he"))
  lu.assertFalse(StrUtil.startsWith("hello", "x"))
end

function TestStrUtil:testTrim()
  lu.assertEquals(StrUtil.trim("  hello world  "), "hello world")
  lu.assertEquals(StrUtil.trim("hello"), "hello")
  lu.assertEquals(StrUtil.trim("\t\n hello \r\n"), "hello")
  lu.assertEquals(StrUtil.trim("a  b"), "a  b")
end

function TestStrUtil:testTrimEmptyAndBlank()
  lu.assertEquals(StrUtil.trim(""), "")
  lu.assertEquals(StrUtil.trim("   "), "")
  lu.assertEquals(StrUtil.trim("\t\n"), "")
end

function TestStrUtil:testTrimReturnsOneValue()
  lu.assertEquals(select("#", StrUtil.trim("  x  ")), 1)
end

os.exit(lu.LuaUnit.run())
