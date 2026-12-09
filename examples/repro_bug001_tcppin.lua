-- @noindex
-- BUG-001 reproducer: run from REAPER's Actions > ReaScript > Load. Opens a new project tab.
-- Mirrors the Add/Render flow with no dialogs and logs the track list after each step.
-- Set PIN = false to compare against the unpinned behaviour.

local PIN = true
-- Set ADJUST = true to call TrackList_AdjustWindows after pinning (candidate fix)
local ADJUST = false

local function log(fmt, ...)
  reaper.ShowConsoleMsg(string.format(fmt, ...) .. "\n")
end

local function dump(label)
  log("--- %s", label)
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    local _, name = reaper.GetTrackName(tr)
    log("  [%d] %-12s pin=%d items=%d guid=%s",
      i, name,
      math.tointeger(reaper.GetMediaTrackInfo_Value(tr, "B_TCPPIN")),
      reaper.CountTrackMediaItems(tr),
      reaper.GetTrackGUID(tr))
    for j = 0, reaper.CountTrackMediaItems(tr) - 1 do
      local _, item_guid = reaper.GetSetMediaItemInfo_String(reaper.GetTrackMediaItem(tr, j), "GUID", "", false)
      log("      item %s", item_guid)
    end
  end
end

local function insertBelow(above, name)
  local idx = math.tointeger(reaper.GetMediaTrackInfo_Value(above, "IP_TRACKNUMBER"))
  reaper.InsertTrackInProject(0, idx, 1)
  dump(string.format("after InsertTrackInProject(0, %d, 1) for %s", idx, name))
  local tr = reaper.GetTrack(0, idx)
  log("  GetTrack(0, %d) -> guid=%s", idx, reaper.GetTrackGUID(tr))
  reaper.GetSetMediaTrackInfo_String(tr, "P_NAME", name, true)
  if PIN then
    reaper.SetMediaTrackInfo_Value(tr, "B_TCPPIN", 1)
    if ADJUST then
      reaper.TrackList_AdjustWindows(false)
    end
  end
  dump("after naming/pinning " .. name)
  return tr
end

local function render(tr)
  local old_items = {}
  for i = 0, reaper.CountTrackMediaItems(tr) - 1 do
    old_items[#old_items + 1] = reaper.GetTrackMediaItem(tr, i)
  end
  log("  render: %d old item(s) on target", #old_items)
  reaper.CreateNewMIDIItemInProj(tr, 0, 4, false)
  dump("after CreateNewMIDIItemInProj")
  for _, item in ipairs(old_items) do
    reaper.DeleteTrackMediaItem(tr, item)
  end
  dump("after deleting old items")
end

reaper.ClearConsole()
reaper.Main_OnCommand(40859, 0) -- New project tab
log("PIN = %s, ADJUST = %s, REAPER %s", tostring(PIN), tostring(ADJUST), reaper.GetAppVersion())

reaper.InsertTrackInProject(0, 0, 1)
local chord = reaper.GetTrack(0, 0)
reaper.GetSetMediaTrackInfo_String(chord, "P_NAME", "Chord", true)
if PIN then
  reaper.SetMediaTrackInfo_Value(chord, "B_TCPPIN", 1)
end
local item = reaper.AddMediaItemToTrack(chord)
reaper.SetMediaItemInfo_Value(item, "D_LENGTH", 4)
dump("after Add")

render(insertBelow(chord, "ChordMidi"))
render(insertBelow(chord, "ChordMidi2"))

reaper.UpdateArrange()
