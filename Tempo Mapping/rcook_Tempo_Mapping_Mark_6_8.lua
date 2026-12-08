-- @noindex
-- @description Tempo Mapping: Mark measure 6/8
-- @author Richard Cook
-- @version 0.0

local DIR = debug.getinfo(1, "S").source:match("^@?(.*[/\\])")
package.path = DIR .. "?.lua;" .. DIR .. "../shared/?.lua;" .. package.path

local Common = require("lib.common")

Common.run("Mark Measure", Common.markMeasureAction)
