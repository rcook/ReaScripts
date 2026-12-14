local Prelude = require("lib.prelude")
local Maths = require("lib.maths")
local StrUtil = require("lib.str_util")

-- https://www.reaper.fm/sdk/reascript/reascripthelp.html
-- https://deepwiki.com/reaper-oss/sws/3.2-snm_-functions
local FakeReaper = {}

local startsWith = StrUtil.startsWith

local MB_STATUS_OK = Prelude.MB_STATUS_OK
local PPQ = 1920

-- Values REAPER reports for media item parameters that a test has not set
local MEDIA_ITEM_DEFAULTS = {
  C_BEATATTACHMODE = -1,
  D_LENGTH = 0.0,
  D_POSITION = 0.0
}

function FakeReaper.make(opts)
  opts = opts or {}

  local me = {
    obj = nil,
    state = {
      -- isMinor argument of each TrackList_AdjustWindows call
      adjust_windows_calls = {},
      alert_messages = {},
      -- Main_OnCommandEx calls: { name = command name, items = items selected at the time }
      commands = {},
      -- Command IDs handed out by NamedCommandLookup, mapped to their names
      command_names = {},
      console_messages = {},
      error_messages = {},
      projects = {
        {
            -- Project 0
            ext_state = {},
            -- Time timebase for items/envelopes/markers and for the tempo envelope
            sws_config = { itemtimelock = 0, tempoenvtimelock = 0 },
            tracks = {},
        }
      },
      resource_path = opts["resource_path"] or "/path/to/reaper",
      script_path = opts["script_path"] or "/path/to/script",
      undo_blocks = {},
      undo_depth = 0,
      ui_refresh_depth = 0,
      user_inputs = {},
      -- Queue of return values for ShowMessageBox (default MB_STATUS_OK)
      message_box_responses = {},
      -- Set failures[api_name] = true to make that API report failure
      failures = {},
      -- Functions queued by reaper.defer, run by _runDeferred
      deferred = {},
      -- ImGui script: frames[n] = { inputs = { [label] = value }, clicks = { label, ... }, close = bool, collapsed = bool }
      -- texts records every ImGui_Text call, in order
      imgui = { frames = {}, frame = 1, begin_stack = {}, texts = {} }
    }
  }

  -- Tests often replace state.projects with bare tables, so fill in defaults lazily
  local function getProject(proj)
    local project = assert(me.state.projects[proj + 1], string.format("project %s not found", tostring(proj)))
    project.ext_state = project.ext_state or {}
    project.sws_config = project.sws_config or {}
    project.tracks = project.tracks or {}
    project.tempo_markers = project.tempo_markers or {}
    project.time_selection = project.time_selection or { 0, 0 }
    project.loop_range = project.loop_range or { 0, 0 }
    return project
  end

  local function failing(name)
    return me.state.failures ~= nil and me.state.failures[name] == true
  end

  local function currentFrame()
    local imgui = me.state.imgui
    return imgui.frames[imgui.frame] or {}
  end

  local function frameClicked(label)
    for _, l in ipairs(currentFrame().clicks or {}) do
      if l == label then return true end
    end
    return false
  end

  local function insertTempoMarker(markers, marker)
    local idx = #markers + 1
    for i, m in ipairs(markers) do
      if marker.timepos < m.timepos then
        idx = i
        break
      end
    end
    table.insert(markers, idx, marker)
  end

  local obj = {
    _getState = function() return me.state end,
    _setState = function(state) me.state = state end,
    AddMediaItemToTrack = function(tr, ...)
      assert(select("#", ...) == 0)
      local take = { type = "audio", params = {} }
      local item = { type = "audio", params = {}, takes = { take }, active_take = take }
      table.insert(tr.items, item)
      return item
    end,
    APIExists = function(function_name, ...)
      assert(select("#", ...) == 0)
      return me.obj[function_name] ~= nil
    end,
    ClearConsole = function(...)
      assert(select("#", ...) == 0)
      for k, _ in pairs(me.state.console_messages) do
        me.state.console_messages[k] = nil
      end
      assert(#me.state.console_messages == 0)
    end,
    CountMediaItems = function(proj, ...)
      assert(select("#", ...) == 0)
      local project = getProject(proj)
      local count = 0
      for _, track in ipairs(project.tracks) do
        count = count + #track.items
      end
      return count
    end,
    CountTakes = function(item, ...)
      assert(select("#", ...) == 0)
      return #item.takes
    end,
    CountTempoTimeSigMarkers = function(proj, ...)
      assert(select("#", ...) == 0)
      return #getProject(proj).tempo_markers
    end,
    CountTrackMediaItems = function(track, ...)
      assert(select("#", ...) == 0)
      return #track.items
    end,
    CountTracks = function(proj, ...)
      assert(select("#", ...) == 0)
      return #getProject(proj).tracks
    end,
    CreateNewMIDIItemInProj = function(track, starttime, endtime, qnIn, ...)
      assert(select("#", ...) == 0)
      assert(type(qnIn) == "boolean" and not qnIn)
      if failing("CreateNewMIDIItemInProj") then return nil end
      local take = { type = "midi", notes = {}, params = {} }
      local item = { type = "midi", starttime = starttime, endtime = endtime, takes = { take }, active_take = take }
      table.insert(track.items, item)
      return item
    end,
    GetItemStateChunk = function(item, str, isundo, ...)
      assert(select("#", ...) == 0)
      assert(str == "")
      assert(isundo)
      return true, item.rppxml_state
    end,
    GetActiveTake = function(item, ...)
      assert(select("#", ...) == 0)
      return assert(item.active_take)
    end,
    GetMediaItem = function(proj, itemidx, ...)
      assert(select("#", ...) == 0)
      assert(itemidx >= 0, string.format("invalid media item index %d", itemidx))
      local project = getProject(proj)
      local idx = itemidx
      for i, track in ipairs(project.tracks) do
        if idx < #track.items then
          return assert(track.items[idx + 1])
        end
        idx = idx - #track.items
      end
      assert(false, string.format("media item with index %d not found", itemidx))
    end,
    GetMediaItemTake = function(item, tk, ...)
      assert(select("#", ...) == 0)
      return assert(item.takes[tk + 1])
    end,
    GetResourcePath = function(...)
      assert(select("#", ...) == 0)
      return me.state.resource_path
    end,
    GetSetMediaItemInfo_String = function(item, parmname, stringNeedBig, setNewValue, ...)
      assert(select("#", ...) == 0)
      if setNewValue then
        item.params[parmname] = stringNeedBig
        return true, stringNeedBig
      else
        local value = assert(item.params[parmname])
        assert(type(value) == "string")
        return true, value
      end
    end,
    GetSetMediaItemTakeInfo_String = function(tk, parmname, stringNeedBig, setNewValue, ...)
      assert(select("#", ...) == 0)
      if setNewValue then
        tk.params[parmname] = stringNeedBig
        return true, stringNeedBig
      else
        local value = assert(tk.params[parmname])
        assert(type(value) == "string")
        return true, value
      end
    end,
    GetSet_LoopTimeRange2 = function(proj, isSet, isLoop, start, end_, allowautoseek, ...)
      assert(select("#", ...) == 0)
      local project = getProject(proj)
      local key = isLoop and "loop_range" or "time_selection"
      if isSet then
        project[key] = { start, end_ }
      end
      return project[key][1], project[key][2]
    end,
    GetTempoTimeSigMarker = function(proj, ptidx, ...)
      assert(select("#", ...) == 0)
      local m = getProject(proj).tempo_markers[ptidx + 1]
      if not m then
        return false, -1, -1, -1, -1, -1, -1, false
      end
      return true, m.timepos, m.measurepos, m.beatpos, m.bpm, m.timesig_num, m.timesig_denom, m.lineartempo
    end,
    DeleteTempoTimeSigMarker = function(proj, markerindex, ...)
      assert(select("#", ...) == 0)
      local markers = getProject(proj).tempo_markers
      if failing("DeleteTempoTimeSigMarker") then return false end
      if not markers[markerindex + 1] then
        return false
      end
      table.remove(markers, markerindex + 1)
      return true
    end,
    defer = function(fn, ...)
      assert(select("#", ...) == 0)
      assert(type(fn) == "function")
      table.insert(me.state.deferred, fn)
    end,
    format_timestr_pos = function(tpos, buf, modeoverride, ...)
      assert(select("#", ...) == 0)
      return string.format("%.3f", tpos)
    end,
    GetProjExtState = function(proj, extname, key, ...)
      assert(select("#", ...) == 0)
      local project = me.state.projects[proj + 1]
      if not project then
        return 0, nil
      end
      local ext_values = getProject(proj).ext_state[extname]
      if not ext_values then
        return 0, nil
      end
      local ext_value = ext_values[key]
      if not ext_value then
        return 0, nil
      end
      return 1, ext_value
    end,
    GetSetMediaTrackInfo_String = function(tr, parmname, stringNeedBig, setNewValue, ...)
      assert(select("#", ...) == 0)
      if setNewValue then
        tr.params[parmname] = stringNeedBig
        return true, stringNeedBig
      else
        return true, assert(tr.params[parmname])
      end
    end,
    GetTrack = function(proj, trackidx, ...)
      assert(select("#", ...) == 0)
      return assert(getProject(proj).tracks[trackidx + 1])
    end,
    DeleteTrackMediaItem = function(tr, it, ...)
      assert(select("#", ...) == 0)
      for i, item in ipairs(tr.items) do
        if item == it then
          table.remove(tr.items, i)
          return true
        end
      end
      return false
    end,
    GetMediaTrackInfo_Value = function(tr, parmname, ...)
      assert(select("#", ...) == 0)
      if parmname == "IP_TRACKNUMBER" then
        -- 1-based track number, returned as a float like REAPER does; 0 if not found
        for i, track in ipairs(getProject(0).tracks) do
          if track == tr then return i + 0.0 end
        end
        return 0.0
      end
      local value = assert(tr.params[parmname])
      assert(type(value) == "number")
      return value
    end,
    GetMediaItemInfo_Value = function(item, parmname, ...)
      assert(select("#", ...) == 0)
      local value = (item.params or {})[parmname]
      if value == nil then
        value = assert(MEDIA_ITEM_DEFAULTS[parmname], string.format("no value for %s", parmname))
      end
      assert(type(value) == "number")
      return value
    end,
    GetTrackMediaItem = function(tr, itemidx, ...)
      assert(select("#", ...) == 0)
      return tr.items[itemidx + 1]
    end,
    GetTrackName = function(track, ...)
      assert(select("#", ...) == 0)
      local name = track.params["P_NAME"]
      if name then
        return true, name
      else
        return false, nil
      end
    end,
    -- extrawidth is optional in REAPER
    GetUserInputs = function(title, num_inputs, captions_csv, retvals_csv, extrawidth, ...)
      assert(select("#", ...) == 0)
      assert(extrawidth == nil or type(extrawidth) == "number")
      local key = string.format("%s|%s|%s|%s", title, num_inputs, captions_csv, retvals_csv)
      local user_input = assert(me.state.user_inputs[key], string.format("GetUserInputs has no response for %s", key))
      user_input.called = user_input.called + 1
      local response = user_input.responses[user_input.called]
      assert(response ~= nil, string.format("GetUserInputs has no response #%d for %s", user_input.called, key))
      -- A response of false means the user pressed Cancel
      if response == false then
        return false, ""
      end
      return true, response
    end,
    get_action_context = function(...)
      assert(select("#", ...) == 0)
      return true, me.state.script_path, 0, 0, -1, -1, -1, ""
    end,
    -- Deprecated: should use InsertTrackInProject instead
    InsertTrackAtIndex = function(idx, wantDefaults, ...)
      assert(select("#", ...) == 0)
      local flags
      if wantDefaults then
        flags = 1
      else
        flags = 0
      end
      table.insert(getProject(0).tracks, idx + 1, {
        flags = flags,
        items = {},
        params = {}
      })
    end,
    InsertTrackInProject = function(proj, idx, flags, ...)
      assert(select("#", ...) == 0)
      table.insert(getProject(proj).tracks, idx + 1, {
        flags = flags,
        items = {},
        params = {}
      })
    end,
    Main_OnCommandEx = function(command, flag, proj, ...)
      assert(select("#", ...) == 0)
      local selected = {}
      for _, track in ipairs(getProject(proj).tracks) do
        for _, item in ipairs(track.items) do
          if item.selected then
            table.insert(selected, item)
          end
        end
      end
      table.insert(me.state.commands, { name = me.state.command_names[command] or command, items = selected })
    end,
    MIDI_GetPPQPosFromProjTime = function(take, projtime, ...)
      assert(select("#", ...) == 0)
      return projtime * PPQ
    end,
    MIDI_InsertNote = function(take, selected, muted, startppqpos, endppqpos, chan, pitch, vel, noSortIn, ...)
      assert(select("#", ...) == 0)
      assert(type(noSortIn) == "boolean" and noSortIn)
      if failing("MIDI_InsertNote") then return false end
      table.insert(take.notes, {
        selected = selected,
        muted = muted,
        startppqpos = startppqpos,
        endppqpos = endppqpos,
        chan = chan,
        pitch = pitch,
        vel = vel
      })
      return true
    end,
    MIDI_Sort = function(take, ...)
      assert(select("#", ...) == 0)
      table.sort(take.notes, function(a, b)
        if a.startppqpos ~= b.startppqpos then return a.startppqpos < b.startppqpos end
        if a.pitch ~= b.pitch then return a.pitch < b.pitch end
        -- table.sort requires a strict ordering: equal notes must compare false
        return false
      end)
    end,
    -- Are tbd0, tbd1 used for anything?
    -- Documentation says this function takes one argument only
    -- https://www.reaper.fm/sdk/reascript/reascripthelp.html#NamedCommandLookup
    NamedCommandLookup = function(command_name, tbd0, tbd1, ...)
      assert(select("#", ...) == 0)
      if failing("NamedCommandLookup") then return 0 end
      local names = me.state.command_names
      for id, name in pairs(names) do
        if name == command_name then return id end
      end
      local id = 12345678
      while names[id] ~= nil do id = id + 1 end
      names[id] = command_name
      return id
    end,
    PreventUIRefresh = function(prevent_count, ...)
      assert(select("#", ...) == 0)
      me.state.ui_refresh_depth = me.state.ui_refresh_depth + prevent_count
      assert(me.state.ui_refresh_depth >= 0, "PreventUIRefresh count went negative")
    end,
    IsMediaItemSelected = function(item, ...)
      assert(select("#", ...) == 0)
      return item.selected == true
    end,
    SetMediaItemSelected = function(item, selected, ...)
      assert(select("#", ...) == 0)
      item.selected = selected
    end,
    ReaScriptError = function(errmsg, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.error_messages, errmsg)
      if startsWith(errmsg, "!") then
        error(errmsg)
      end
    end,
    SelectAllMediaItems = function(proj, selected, ...)
      assert(select("#", ...) == 0)
      for _, track in ipairs(getProject(proj).tracks) do
        for _, item in ipairs(track.items) do
          item.selected = selected
        end
      end
    end,
    -- An empty value deletes the key; an empty key deletes all keys for extname
    SetProjExtState = function(proj, extname, key, value, ...)
      assert(select("#", ...) == 0)
      local ext_state = getProject(proj).ext_state
      if key == "" then
        ext_state[extname] = nil
        return 1
      end
      ext_state[extname] = ext_state[extname] or {}
      if value == "" then
        ext_state[extname][key] = nil
      else
        ext_state[extname][key] = value
      end
      return 1
    end,
    SetMediaItemInfo_Value = function(item, parmname, newvalue, ...)
      assert(select("#", ...) == 0)
      item.params = item.params or {}
      item.params[parmname] = newvalue
      return true
    end,
    SetMediaTrackInfo_Value = function(tr, parmname, newvalue, ...)
      assert(select("#", ...) == 0)
      tr.params[parmname] = newvalue
      return true
    end,
    SetTempoTimeSigMarker = function(proj, ptidx, timepos, measurepos, beatpos, bpm, timesig_num, timesig_denom, lineartempo, ...)
      assert(select("#", ...) == 0)
      if failing("SetTempoTimeSigMarker") then return false end
      local markers = getProject(proj).tempo_markers
      local marker = {
        timepos = timepos,
        measurepos = measurepos,
        beatpos = beatpos,
        bpm = bpm,
        timesig_num = timesig_num,
        timesig_denom = timesig_denom,
        lineartempo = lineartempo
      }
      if ptidx == -1 then
        insertTempoMarker(markers, marker)
        return true
      end
      if not markers[ptidx + 1] then
        return false
      end
      table.remove(markers, ptidx + 1)
      insertTempoMarker(markers, marker)
      return true
    end,
    ShowConsoleMsg = function(msg, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.console_messages, msg)
    end,
    ShowMessageBox = function(msg, title, type, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.alert_messages, string.format("%s|%s|%s", msg, title, type))
      local responses = me.state.message_box_responses
      if responses and #responses > 0 then
        return table.remove(responses, 1)
      end
      return MB_STATUS_OK
    end,
    TakeIsMIDI = function(take, ...)
      assert(select("#", ...) == 0)
      return take.type == "midi"
    end,
    TimeMap2_timeToQN = function(proj, tpos, ...)
      assert(select("#", ...) == 0)
      return tpos * PPQ
    end,
    time_precise = function(...)
      assert(select("#", ...) == 0)
      return os.time()
    end,
    TrackList_AdjustWindows = function(isMinor, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.adjust_windows_calls, isMinor)
    end,
    Undo_BeginBlock = function(...)
      assert(select("#", ...) == 0)
      me.state.undo_depth = (me.state.undo_depth or 0) + 1
    end,
    Undo_EndBlock = function(descchange, extraflags, ...)
      assert(select("#", ...) == 0)
      assert((me.state.undo_depth or 0) > 0, "Undo_EndBlock without matching Undo_BeginBlock")
      me.state.undo_depth = me.state.undo_depth - 1
      table.insert(me.state.undo_blocks, {
        descchange = descchange,
        extraflags = extraflags
      })
    end,
    UpdateArrange = function(...)
      assert(select("#", ...) == 0)
    end,
    UpdateTimeline = function(...)
      assert(select("#", ...) == 0)
    end,
    -- Runs functions queued by defer, one "frame" per pass, like REAPER's defer loop
    _runDeferred = function(max_frames)
      max_frames = max_frames or 100
      local frames = 0
      while #me.state.deferred > 0 do
        frames = frames + 1
        assert(frames <= max_frames, string.format("deferred queue did not drain within %d frames", max_frames))
        local queue = me.state.deferred
        me.state.deferred = {}
        -- The script's first frame ran synchronously, so each deferred pass is the next frame
        me.state.imgui.frame = me.state.imgui.frame + 1
        for _, fn in ipairs(queue) do fn() end
      end
    end
  }

  if opts["reaimgui_installed"] then
    obj["ImGui_Begin"] = function(ctx, title, open, ...)
      assert(select("#", ...) == 0)
      local frame = currentFrame()
      local visible = not frame.collapsed
      table.insert(me.state.imgui.begin_stack, visible)
      return visible, not frame.close
    end
    obj["ImGui_Button"] = function(ctx, label, ...)
      assert(select("#", ...) <= 2) -- optional size_w, size_h
      return frameClicked(label)
    end
    obj["ImGui_CalcTextSize"] = function(ctx, text, ...)
      assert(select("#", ...) <= 4)
      return #text * 7, 14
    end
    obj["ImGui_Checkbox"] = function(ctx, label, v, ...)
      assert(select("#", ...) == 0)
      local inputs = currentFrame().inputs or {}
      if inputs[label] ~= nil then
        return inputs[label] ~= v, inputs[label]
      end
      return false, v
    end
    obj["ImGui_CreateContext"] = function(title, ...)
      assert(select("#", ...) <= 1) -- optional config flags
      return {}
    end
    -- ReaImGui >= 0.9: End must only be called when Begin returned true
    obj["ImGui_End"] = function(ctx, ...)
      assert(select("#", ...) == 0)
      local stack = me.state.imgui.begin_stack
      assert(#stack > 0, "ImGui_End without matching ImGui_Begin")
      local visible = table.remove(stack)
      assert(visible, "ImGui_End called although ImGui_Begin returned false")
    end
    obj["ImGui_InputText"] = function(ctx, label, buf, ...)
      assert(select("#", ...) <= 2) -- optional flags, callback
      local inputs = currentFrame().inputs or {}
      if inputs[label] ~= nil then
        return inputs[label] ~= buf, inputs[label]
      end
      return false, buf
    end
    obj["ImGui_SameLine"] = function(ctx, ...)
      assert(select("#", ...) <= 2) -- optional offset_from_start_x, spacing
    end
    obj["ImGui_SetNextItemWidth"] = function(ctx, item_width, ...)
      assert(select("#", ...) == 0)
    end
    obj["ImGui_Text"] = function(ctx, text, ...)
      assert(select("#", ...) == 0)
      table.insert(me.state.imgui.texts, text)
    end
    obj["ImGui_GetVersion"] = function(...)
      assert(select("#", ...) == 0)
      return "REAIMGUI_VERSION"
    end
  end

  if opts["sws_installed"] then
    obj["SNM_GetIntConfigVarEx"] = function(proj, varName, errValue, ...)
      assert(select("#", ...) == 0)
      local project = me.state.projects[proj + 1]
      if not project then
        return errValue
      end
      local value = getProject(proj).sws_config[varName]
      if not Maths.isInteger(value) then
        return errValue
      end
      return value
    end
    obj["SNM_SetIntConfigVarEx"] = function(proj, varName, newValue, ...)
      assert(select("#", ...) == 0)
      if failing("SNM_SetIntConfigVarEx") then return false end
      local project = me.state.projects[proj + 1]
      if not project then
        return false
      end
      getProject(proj).sws_config[varName] = newValue
      return true
    end
  end

  me.obj = obj

  return obj
end

function FakeReaper.assertUndoBalanced(state)
  assert((state.undo_depth or 0) == 0, string.format("%d undo block(s) left open", state.undo_depth or 0))
  assert((state.ui_refresh_depth or 0) == 0, string.format("PreventUIRefresh count left at %d", state.ui_refresh_depth or 0))
end

return FakeReaper
