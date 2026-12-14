# Validating temporary timebases in the Tempo Mapping actions

The Mark and Delete all markers actions no longer need you to run _Set project and media item timebases_ first. While they change the tempo map, they temporarily:

* switch the project timebases (`itemtimelock`, `tempoenvtimelock`) and every Beats item to Time
* make MIDI items that follow project tempo, and end after the marker, ignore it (`_BR_MIDI_PROJ_TEMPO_ENB_TIME`)

Afterwards they restore everything: MIDI goes back to following project tempo (`_BR_MIDI_PROJ_TEMPO_DIS`), and the item timebases, project timebases and item selection are put back.

The luaunit tests use a fake `reaper` API, so they can't prove any of the following. Work through these checks in a real REAPER before merging to `main`.

## Before you start

- [ ] `luacheck .` and `./run-tests.sh` pass on Windows.
- [ ] `reapack-index --check` passes.
- [ ] Use a recent REAPER and SWS/S&M. Note both versions here: REAPER ______, SWS ______.
- [ ] Load the actions from the repo checkout in a portable REAPER: _Actions_ > _New action_ > _Load ReaScript_, then pick `Tempo Mapping/rcook_Tempo_Mapping_Mark_4_4.lua`, `rcook_Tempo_Mapping_Mark.lua` and `rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers.lua`.
- [ ] If you can, also check the ReaPack-installed layout, where the `shared/lib` files are copied into `Tempo Mapping/lib/`. No files were added or removed, so `@provides` is unchanged, but the scripts should still load from there.

## 1. The SWS action names exist

- [ ] In the _Actions_ list, search for `_BR_MIDI_PROJ_TEMPO_ENB_TIME`. It should be "SWS/BR: Enable "Ignore project tempo" for selected MIDI items preserving time position of MIDI events (use tempo at item's start)".
- [ ] Search for `_BR_MIDI_PROJ_TEMPO_DIS`. It should be "SWS/BR: Disable "Ignore project tempo" for selected MIDI items preserving time position of MIDI events".
  - The `DIS` name is the most likely thing to be wrong. If it is, a mark run on a project with tempo-following MIDI fails with `NamedCommandLookup failed for command _BR_MIDI_PROJ_TEMPO_DIS`, after the marker has been added and with that MIDI still set to ignore project tempo. Fix the `FOLLOW_TEMPO_COMMAND` constant in `Tempo Mapping/lib/common.lua`.

## 2. Test project

Build a project, save a copy so you can go back to it, and set it up as follows:

- [ ] _Project settings_: _Timebase for items/envelopes/markers_ = **Beats (position, length, rate)**, and _Timebase for tempo/time signature envelope_ = **Beats**.
- [ ] Audio item A, timebase _Project default_.
- [ ] Audio item B, item timebase **Beats (position only)**.
- [ ] Audio item C, item timebase **Beats (position, length, rate)**.
- [ ] If your REAPER has the extra item timebase **Beats (auto-stretch at tempo changes)**, add an item that uses it.
- [ ] MIDI item M1, project default timebase, _Ignore project tempo_ **off**, with several notes spread across it. It should extend past the point you will mark.
- [ ] MIDI item M2, _Ignore project tempo_ **on**.
- [ ] MIDI item M3, which ends **before** the point you will mark.
- [ ] A project marker, a region and a track automation envelope with a few points, all after the point you will mark.
- [ ] An existing tempo marker **after** the point you will mark.
- [ ] Select items A and M2 only.
- [ ] Write down the start time of every item, marker, region and envelope point, and of a few M1 notes. Using _Edit cursor_ snap with the time ruler in seconds or samples makes this easier.

## 3. Mark a measure

- [ ] Set a time selection, then run _Mark measure 4/4_.
- [ ] A tempo/time signature marker appears at the start of the selection with the expected tempo. For example, a 2 s selection at 4/4 gives 120 BPM.
- [ ] **Nothing moved in time:** every item, project marker, region, envelope point and M1 note is where you wrote it down. Also check that items B and C haven't changed length or stretch.
- [ ] **Settings restored:**
  - _Project settings_ still show both Beats timebases.
  - Items A, B and C, and the auto-stretch item if any, still show their original item timebase.
  - M1's _Ignore project tempo_ is off again.
  - M2 is still on.
- [ ] **Selection restored:** A and M2 are selected, nothing else.
- [ ] The existing tempo marker after the new one hasn't moved.
- [ ] The display didn't flicker through intermediate states. All of the work happens under `PreventUIRefresh`.
- [ ] Run _Mark measure_ (the dialog version) with, say, 7/8 and check the same things.

## 4. Undo and redo

- [ ] _Edit_ > _Undo history_ shows a single entry, "Mark measure 4/4", for the mark.
- [ ] Undo it. The marker is gone, nothing else moved, and the timebases and the M1 setting are as they were.
- [ ] Redo it. The marker is back and nothing else moved.
- [ ] Undo and redo a few times in a row. Nothing should drift.

## 5. Items now follow the new tempo map

This is the point of restoring Beats. After marking:

- [ ] Drag the new tempo marker, or change its BPM. Items B and C and the M1 notes should now move or stretch with the tempo map. This is expected: the protection only applies while a script runs.
- [ ] Undo that hand edit.

## 6. Cancel and errors leave the project untouched

- [ ] Put a time selection whose start is a few milliseconds from an existing tempo marker, then run a Mark action. At the "There is a tempo/time signature marker nearby: continue?" prompt, choose **Cancel**. Nothing should change: no undo entry, the timebases are unchanged and the M1 setting is unchanged.
- [ ] Run it again and choose **OK**. The nearby marker is replaced, and the rest of section 3 still holds.
- [ ] With an empty time selection, the action shows "Selected time range is empty" and changes nothing.

## 7. Delete all markers

- [ ] Add a few markers with the Mark actions, then run _Delete all project tempo and time signature markers_ and confirm.
- [ ] All tempo markers are gone, nothing else moved, and the timebases, the M1 setting and the selection are restored.
- [ ] There is a single undo entry for the deletion, and undo restores the markers without moving items.

## 8. MIDI timing over many marks

Each mark converts M1 to ignore project tempo and back, rounding its events to ticks.

- [ ] Tempo map a whole song, at least 30 measures, on a project with dense tempo-following MIDI, such as a drum part.
- [ ] Compare a few note start times before and after. They should be within about a millisecond, with no audible flamming against the audio.

## 9. Performance

- [ ] On a large project (hundreds of items, several long MIDI items), each mark should still feel instant. If it doesn't, note roughly how long it takes. The cost grows with the number of tempo-following MIDI items after the marker.

## 10. Set project and media item timebases still works

- [ ] On a fresh copy of the test project, run _Set project and media item timebases_. Both project timebases become Time, items B and C become _Project default_, and M1 ignores project tempo.
- [ ] The Mark actions still work on a project prepared this way, and leave it as it was. They should run no SWS commands, because no MIDI follows project tempo any more.

## Before merging to `main`

- [ ] Every check above passes, or you have filed an issue for it.
- [ ] Bump the Tempo Mapping package version and update its `@changelog`, for example "Mark and delete actions no longer require setting timebases first".
- [ ] Delete this file, or move anything worth keeping into `docs/tempo-mapping.md`.
