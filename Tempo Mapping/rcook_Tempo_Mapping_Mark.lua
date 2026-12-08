-- @noindex
-- @description Tempo Mapping: Mark measure
-- @author Richard Cook
-- @version 0.0

local SRC = debug.getinfo(1, "S").source
package.path = package.path .. ";" .. SRC:match([[^@?(.*[/\])[^/\]+$]]) .. "?.lua"
package.path = package.path .. ";" .. (SRC:match([[^@?(.*[/\])[^/\]+[/\][^/\]+$]]) or "") .. "shared/?.lua"

local Common = require("lib/common")

local TIME_SIG_NUM_LABEL = "Time signature numerator"
local TIME_SIG_DENOM_LABEL = "Time signature denominator"

local function main(ctx)
  local status,
    time_sig_num_str,
    time_sig_denom_str = Common.getUserInputs({
    {TIME_SIG_NUM_LABEL, 4},
    {TIME_SIG_DENOM_LABEL, 4}
  })
  if not status then
    return
  end

  local time_sig_num = Common.parseUserInteger(
    time_sig_num_str,
    TIME_SIG_NUM_LABEL,
    Common.isTimeSigNum)

  local time_sig_denom = Common.parseUserInteger(
    time_sig_denom_str,
    TIME_SIG_DENOM_LABEL,
    Common.isTimeSigDenom)

  Common.markMeasureAction(ctx, time_sig_num, time_sig_denom)
end

Common.run("Mark Measure", main)
