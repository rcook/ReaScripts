local function moveEditCursorToLoopRegionMidpoint()
  local proj = 0
  local start_pos, end_pos = reaper.GetSet_LoopTimeRange(false, false, 0, 0, false)

  if not start_pos or not end_pos then
    return
  end

  if end_pos == start_pos then
    return
  end

  local midpoint = (start_pos + end_pos) * 0.5
  reaper.SetEditCurPos(midpoint, true, false)
end

moveEditCursorToLoopRegionMidpoint()
