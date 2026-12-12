# Code Analysis: rcook ReaScripts

Analysis date: 2026-12-07 (branch `dev`, commit `48a53ba`). Line numbers for open issues are updated to the working tree after the luacheck change; fixed issues keep their original line numbers. A second pass on 2026-12-08 (branch `dev`, commit `1735ebc`) added ISS-023 to ISS-031.

## 1. Summary

The repository ships three ReaPack metapackages (**ChordTrack**, **Tempo Mapping**, **Experimental**) and a set of shared libraries under `shared/lib`. In total that is about 1.7k lines of Lua, not counting tests and `luaunit`. All 16 test files pass under Lua 5.5.0.

Even so, the analysis found **22 bugs** (`ISS-001` to `ISS-022`). The most serious are:

- **Undefined globals in Tempo Mapping** (ISS-001 to ISS-005, **now fixed**, see the table below). Several functions call helpers such as `format_time`, `exit`, `confirm` and `abort` as globals, but they only exist as `Common.*` fields. *Mark measure* crashes as soon as the project already contains a tempo marker at a different position. The tests miss this because the fake REAPER never reports any markers.
- **Flat-root chords are misparsed** (ISS-006, **now fixed**). `Bb9`, `Eb6`, `Ab13` and similar chords are read as a *natural* root plus a flat extension. For example, `Bb9` renders as B + b9 instead of B♭ dominant 9.

The second pass found **9 more bugs** (`ISS-023` to `ISS-031`). The most serious are wrong notes for `min`/`maj` extended chords (ISS-023), *Render* deleting the chord items when the chord and MIDI track names match (ISS-024), and the timebase check ignoring per-item timebases (ISS-025).

Most of these would have been caught by a linter for undefined globals (`luacheck`) and by running the tests in CI. Today CI only runs `reapack-index --check`. See [§6](#6-recommendations).

## 2. Project structure

```
ChordTrack/        rcook_ChordTrack.pkg.lua (metapackage) + 4 actions + lib/{constants,music,project_props,reaper_util,ui}.lua
Tempo Mapping/     rcook_Tempo_Mapping.pkg.lua + 11 actions + lib/common.lua
Experimental/      rcook_Experimental.pkg.lua + 1 demo action
shared/lib/        config, maths, prelude, str_util (installed into each package's lib/ via @provides "../shared/lib/x.lua > lib/x.lua")
tests/             luaunit + test_lib/fake_reaper.lua (REAPER API double) + test_lib/project.lua (module unloader)
docs/              GitHub Pages user guides
.github/workflows  check.yml (reapack-index --check on push/PR), deploy.yml (reapack-index --commit on main)
.githooks/         pre-commit → run-tests.sh (opt-in via core.hooksPath)
```

The design notes below matter for the findings that follow:

- **Module resolution.** Every non-test source file (26 files) starts with the same three-line bootstrap. It appends to `package.path` the script's own directory and the `shared/` directory two levels up. In the repo, `require("lib/prelude")` resolves to `shared/lib/prelude.lua`. After ReaPack installs the package, the same call resolves to `<pkg>/lib/prelude.lua`. The scheme works, but it is fragile (see [§4](#4-code-quality-issues)).
- **Scripts as modules.** Each action runs its main function at load time, and only when the global `reaper` exists. That is how tests can `require` an action against a fake `reaper` table.
- **Tempo Mapping** uses `Common.run(title, main)`, which wraps `main` in `xpcall` and treats errors ending in `[EXIT]` as a normal, silent exit.

## 3. Bugs

| ID | Severity | Location | Title | Status |
|---|---|---|---|---|
| ~~[ISS-001](#iss-001-format_time-is-an-undefined-global)~~ | ~~High~~ | ~~`Tempo Mapping/lib/common.lua:247`~~ | ~~`format_time` is an undefined global~~ | Fixed |
| ~~[ISS-002](#iss-002-confirm-and-exit-are-undefined-globals-in-create_measure_tempo_time_sig_marker)~~ | ~~High~~ | ~~`Tempo Mapping/lib/common.lua:273-274`~~ | ~~`confirm`/`exit` undefined in `create_measure_tempo_time_sig_marker`~~ | Fixed |
| ~~[ISS-003](#iss-003-exit-is-an-undefined-global-in-parse_user_integer-and-mark_measure_action)~~ | ~~High~~ | ~~`Tempo Mapping/lib/common.lua:218, 300`~~ | ~~`exit` undefined in `parse_user_integer` / `mark_measure_action`~~ | Fixed |
| ~~[ISS-004](#iss-004-mark-measure-passes-undefined-validators)~~ | ~~High~~ | ~~`Tempo Mapping/rcook_Tempo_Mapping_Mark.lua:29, 34`~~ | ~~*Mark measure* passes undefined validators~~ | Fixed |
| ~~[ISS-005](#iss-005-set-timebases-calls-undefined-abort)~~ | ~~Medium~~ | ~~`Tempo Mapping/rcook_Tempo_Mapping_Set_Timebases.lua:14, 17`~~ | ~~*Set timebases* calls undefined `abort`~~ | Fixed |
| ~~[ISS-006](#iss-006-flat-root-chords-misparsed-as-natural-root--flat-extension)~~ | ~~High~~ | ~~`ChordTrack/lib/music.lua:255-259`~~ | ~~Flat-root chords (`Bb9`, `Eb6`, `Ab13`) misparsed~~ | Fixed |
| ~~[ISS-007](#iss-007-commonexit-called-outside-xpcall)~~ | ~~Medium~~ | ~~`Tempo Mapping/lib/common.lua:44-50`~~ | ~~`Common.exit` called outside `xpcall` gives a raw `[EXIT]` script error~~ | Fixed |
| ~~[ISS-008](#iss-008-add-chords-asserts-on-an-empty-trailing-field)~~ | ~~Medium~~ | ~~`ChordTrack/rcook_ChordTrack_Add.lua:32-33`~~ | ~~*Add chords* asserts on an empty trailing field~~ | Fixed |
| ~~[ISS-009](#iss-009-add-chords-creates-empty-chord-items-for-repeated-spaces)~~ | ~~Medium~~ | ~~`ChordTrack/rcook_ChordTrack_Add.lua:36`~~ | ~~Repeated spaces create empty chord items~~ | Fixed |
| ~~[ISS-010](#iss-010-c11-and-c13-lack-the-flat-seventh)~~ | ~~Low~~ | ~~`ChordTrack/lib/music.lua:12-37`~~ | ~~`C11` / `C13` lack the ♭7~~ | Fixed |
| ~~[ISS-011](#iss-011-allowfallback-silently-drops-an-invalid-slash-bass)~~ | ~~Low~~ | ~~`ChordTrack/lib/music.lua:116, 242-247`~~ | ~~`allowFallback` turns `C/H` into C major~~ | Fixed |
| ~~[ISS-012](#iss-012-time-signature-parsed-from-the-full-script-path)~~ | ~~Low~~ | ~~`Tempo Mapping/lib/common.lua:293`~~ | ~~Time signature parsed from the full script path~~ | Fixed |
| ~~[ISS-013](#iss-013-get_user_inputs-cannot-handle-empty-fields)~~ | ~~Low~~ | ~~`Tempo Mapping/lib/common.lua:189, 194`~~ | ~~`get_user_inputs` cannot handle empty fields~~ | Fixed |
| ~~[ISS-014](#iss-014-igntempo-detection-is-loose)~~ | ~~Low~~ | ~~`Tempo Mapping/lib/common.lua:116-124`~~ | ~~`IGNTEMPO` detection is loose~~ | Fixed |
| ~~[ISS-015](#iss-015-imgui_end-called-when-imgui_begin-returned-false)~~ | ~~Medium (verify)~~ | ~~`ChordTrack/lib/ui.lua:45-95`~~ | ~~`ImGui_End` called when `ImGui_Begin` returned false~~ | Fixed |
| ~~[ISS-016](#iss-016-render-undo-block-can-be-left-open-midi-track-inserted-at-a-fixed-index)~~ | ~~Low~~ | ~~`ChordTrack/rcook_ChordTrack_Render.lua:112-113, 137-168`~~ | ~~Render: undo block can be left open; MIDI track at fixed index~~ | Fixed |
| ~~[ISS-017](#iss-017-strutilsplit-loops-forever-on-an-empty-delimiter)~~ | ~~Low~~ | ~~`shared/lib/str_util.lua:12-27`~~ | ~~`StrUtil.split` loops forever on an empty delimiter; inconsistent empty fields~~ | Fixed |
| ~~[ISS-018](#iss-018-preludedump-crashes-on-non-stringnumber-keys)~~ | ~~Low~~ | ~~`shared/lib/prelude.lua:42-68`~~ | ~~`Prelude.dump` crashes on non-string/number keys; no cycle guard~~ | Fixed |
| ~~[ISS-019](#iss-019-stale-script-name-in-instructions-message)~~ | ~~Low~~ | ~~`Tempo Mapping/lib/common.lua:138`~~ | ~~Stale script name in user-facing instructions~~ | Fixed |
| ~~[ISS-020](#iss-020-run-testsps1-testdir-undefined-when--path-is-given)~~ | ~~Low~~ | ~~`run-tests.ps1:10-15`~~ | ~~`$testDir` undefined when `-Path` is given~~ | Fixed |
| ~~[ISS-021](#iss-021-run-testssh-glob-and-summary-message)~~ | ~~Low~~ | ~~`run-tests.sh:17, 37`~~ | ~~`**` without `globstar`; misleading failure count message~~ | Fixed |
| ~~[ISS-022](#iss-022-silent-exit-breaks-on-lua-55)~~ | ~~Low~~ | ~~`Tempo Mapping/lib/common.lua:30-64`~~ | ~~Silent exit relies on a `nil` error object; breaks on Lua 5.5~~ | Fixed |
| ~~[ISS-023](#iss-023-min-and-maj-aliases-only-work-for-triads)~~ | ~~Medium~~ | ~~`ChordTrack/lib/music.lua:12-44`~~ | ~~`min`/`maj` aliases only work for triads~~ | Fixed |
| ~~[ISS-024](#iss-024-render-deletes-the-chords-when-the-chord-and-midi-track-names-match)~~ | ~~Medium~~ | ~~`ChordTrack/rcook_ChordTrack_Render.lua:127-140, 183`~~ | ~~Render deletes the chords when the chord and MIDI track names match~~ | Fixed |
| ~~[ISS-025](#iss-025-per-item-timebase-is-not-checked)~~ | ~~Medium~~ | ~~`Tempo Mapping/lib/common.lua:107-123`~~ | ~~Per-item timebase is not checked~~ | Fixed |
| ~~[ISS-026](#iss-026-ok-on-the-default-settings-saves-nothing)~~ | ~~Low~~ | ~~`ChordTrack/rcook_ChordTrack_Project.lua:29`, `ChordTrack/lib/ui.lua:72`~~ | ~~OK on the default settings saves nothing~~ | Fixed |
| ~~[ISS-027](#iss-027-an-empty-track-name-resets-all-settings)~~ | ~~Low~~ | ~~`ChordTrack/lib/project_props.lua:33-55, 105-126`~~ | ~~An empty track name resets all settings~~ | Fixed |
| ~~[ISS-028](#iss-028-invalid-chord-names-are-reported-only-in-debug-mode)~~ | ~~Low~~ | ~~`ChordTrack/rcook_ChordTrack_Render.lua:105`~~ | ~~Invalid chord names are reported only in debug mode~~ | Fixed |
| ~~[ISS-029](#iss-029-debuginfo-never-lists-loaded-packages)~~ | ~~Low~~ | ~~`Experimental/rcook_Experimental_DebugInfo.lua:62-65`~~ | ~~DebugInfo never lists loaded packages~~ | Fixed |
| ~~[ISS-030](#iss-030-js_reascriptapi-required-but-never-used)~~ | ~~Low~~ | ~~`Tempo Mapping/lib/common.lua:44`~~ | ~~js_ReaScriptAPI required but never used~~ | Fixed |
| ~~[ISS-031](#iss-031-delete-markers-does-not-confirm)~~ | ~~Low~~ | ~~`Tempo Mapping/rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers.lua:11`~~ | ~~*Delete markers* does not confirm~~ | Fixed |

### ~~ISS-001: `format_time` is an undefined global~~

- **Status:** Fixed (2026-12-07). The call now goes through `Common.*`, and luacheck (W113) in CI guards against regressions.
- **Location:** `Tempo Mapping/lib/common.lua:247` in `Common.get_tempo_time_sig_marker`.
- **Problem:** The fuzzy-match branch calls `format_time(...)`, but only `Common.format_time` exists.
- **Impact:** This branch runs for every existing marker whose time does not exactly equal the selection start. So *any* Mark action (including all the `Mark_N_M` scripts) fails with `attempt to call a nil value (global 'format_time')` once the project already contains a tempo/time-signature marker somewhere else. That is the normal state after marking the first measure.
- **Why tests miss it:** `fake_reaper.lua:65-68` always returns 0 from `CountTempoTimeSigMarkers`.
- **Fix:** Call `Common.format_time`, or add a `local format_time = Common.format_time` after its definition.

### ~~ISS-002: `confirm` and `exit` are undefined globals in `create_measure_tempo_time_sig_marker`~~

- **Status:** Fixed (2026-12-07). The call now goes through `Common.*`, and luacheck (W113) in CI guards against regressions.
- **Location:** `Tempo Mapping/lib/common.lua:273-274`.
- **Problem:** When a nearby (fuzzy) marker is found, the code calls `confirm(...)` and then `exit()`. Neither exists as a global.
- **Impact:** This is masked by ISS-001 today. Once ISS-001 is fixed, the "marker nearby" prompt crashes instead of asking the user.
- **Fix:** Use `Common.confirm` and `Common.exit`.

### ~~ISS-003: `exit` is an undefined global in `parse_user_integer` and `mark_measure_action`~~

- **Status:** Fixed (2026-12-07). The call now goes through `Common.*`, and luacheck (W113) in CI guards against regressions.
- **Location:** `Tempo Mapping/lib/common.lua:218` (`exit(label .. " ... is not valid")`) and `:300` (`exit("Selected time range is empty")`).
- **Impact:** Two cases are affected:
  - A user who runs *Mark* with no time selection should see "Selected time range is empty". Instead they get a nil-call script error.
  - A value that fails the validator (once ISS-004 is fixed) also crashes.
- **Fix:** Use `Common.exit`.

### ~~ISS-004: *Mark measure* passes undefined validators~~

- **Status:** Fixed (2026-12-07). The call now goes through `Common.*`, and luacheck (W113) in CI guards against regressions.
- **Location:** `Tempo Mapping/rcook_Tempo_Mapping_Mark.lua:29, 34`.
- **Problem:** `is_time_sig_num` and `is_time_sig_denom` are passed as validators, but they are globals that don't exist (the real ones are `Common.is_time_sig_num` and `Common.is_time_sig_denom`). They evaluate to `nil`, so `parse_user_integer` skips validation completely.
- **Impact:** Entering a denominator of `3` gets past input parsing and then trips `assert(Common.is_time_sig_denom(...))` inside `mark_measure_action` (`common.lua:286`). The user sees an assertion failure instead of "Time signature denominator "3" is not valid".
- **Fix:** Pass `Common.is_time_sig_num` and `Common.is_time_sig_denom`.

### ~~ISS-005: *Set timebases* calls undefined `abort`~~

- **Status:** Fixed (2026-12-07). The call now goes through `Common.*`, and luacheck (W113) in CI guards against regressions.
- **Location:** `Tempo Mapping/rcook_Tempo_Mapping_Set_Timebases.lua:14, 17`.
- **Impact:** If `SNM_SetIntConfigVarEx` fails, the script raises "attempt to call a nil value (global 'abort')" instead of the intended message.
- **Fix:** Use `Common.abort`.

### ~~ISS-006: Flat-root chords misparsed as natural root + flat extension~~

- **Status:** Fixed (2026-12-07). A `b` straight after the root letter is now always the root's flat, so `Bb9` is B♭9 and `Cb6` is C♭6. A triad plus a flat tension is written with parentheses or `add`: `B(b9)`, `Baddb9`, `Badd(b9)`, and lists such as `C7(b9,#11)` work too. Regression tests are in `tests/chordtrack/test_lib_music.lua` (`TestMusic_parseChord_FlatRoots`, `TestMusic_parseChord_Tensions`).
- **Location:** `ChordTrack/lib/music.lua:250-259`.
- **Problem:** The "Cb6" disambiguation works like this: when a root of the form `Xb` is followed by a digit, the parser first tries `X` + `b<digits>`, and it prefers that reading whenever it parses cleanly. `b9`, `b6`, `b13` and `b11` are all valid extensions. So this kicks in for some of the most common chords in flat keys:

  | Input | Expected | Actual (MIDI) | Interpreted as |
  |---|---|---|---|
  | `Bb9` | B♭ D F A♭ C | `71 75 78 84` | B major + ♭9 |
  | `Eb6` | E♭ G B♭ C | `64 68 71 72` | E major + ♭6 |
  | `Ab13` | A♭ C E♭ G♭ … F | `69 73 76 89` | A major + ♭13 |

  (Repro: `lua -e 'package.path=package.path..";./ChordTrack/?.lua;./shared/?.lua" local M=require("lib/music") print(table.concat(M.parseChord("Bb9")," "))'`.)

  `Bb7` happens to come out right only because `b7` is not an extension token.
- **Impact:** *Render* writes wrong notes for common chord symbols, and does it silently.
- **Fix:** Use the opposite priority. Parse with the accidental-bearing root first, and use the natural-root + `b`-extension reading only if the first reading fails. This keeps `Cb6` unambiguous only for the rare enharmonic roots (`Cb`, `Fb`) if you want that, and you could limit the special case to those roots explicitly. The existing tests `test_Cb6_parses_as_C_plus_flat6` / `test_Cb9_parses_as_C_plus_flat9` (`tests/chordtrack/test_lib_music.lua:105-123`) encode the current behaviour and will need to be revisited.

### ~~ISS-007: `Common.exit` called outside `xpcall`~~

- **Status:** Fixed (2026-12-07). The dependency checks now run inside the same `xpcall` as the action, so a missing extension shows only the message box. The tests in `tests/tempo_mapping/test_delete_tempo_time_sig_markers.lua` now expect a clean exit, and check that the action doesn't run.
- **Location:** `Tempo Mapping/lib/common.lua:44-50`.
- **Problem:** The SWS and js_ReaScriptAPI dependency checks call `Common.exit(...)` *before* `xpcall(main, ...)` at line 58. The `[EXIT]`-swallowing handler never sees the error.
- **Impact:** The user gets the message box, then a second REAPER script-error dialog showing `Please install ... [EXIT]`. `tests/tempo_mapping/test_delete_tempo_time_sig_markers.lua:37-63` currently asserts that the error propagates, which locks the bug in.
- **Fix:** Move the dependency checks inside the protected function, or wrap them in the same `xpcall`.

### ~~ISS-008: *Add chords* asserts on an empty trailing field~~

- **Status:** Fixed (2026-12-07). *Add chords* and Render's prompt now split the dialog result on its field separator, trim the fields, and show a message when a required field is empty. Tests are in `tests/chordtrack/test_add.lua` and `tests/chordtrack/test_render.lua`.
- **Location:** `ChordTrack/rcook_ChordTrack_Add.lua:32-33`.
- **Problem:** `StrUtil.split` drops a trailing empty field (see ISS-017). If the user clears the *Chord track* box, `"C Am F G,"` splits into one element and `assert(#values == 2)` fails.
- **Impact:** The user gets an assertion failure dialog instead of a validation message. The same pattern exists in `rcook_ChordTrack_Render.lua:34-35`.
- **Fix:** Validate both fields and show a message. Don't `assert` on user input.

### ~~ISS-009: *Add chords* creates empty chord items for repeated spaces~~

- **Status:** Fixed (2026-12-07). *Add chords* now splits the chord list on any run of whitespace (`%S+`), so repeated spaces or tabs no longer create empty items. The test is in `tests/chordtrack/test_add.lua`.
- **Location:** `ChordTrack/rcook_ChordTrack_Add.lua:36`.
- **Problem:** `split(values[1])` uses a literal single-space delimiter, so `"C  Am"` gives `{"C", "", "Am"}`. Leading spaces also produce an empty first element.
- **Impact:** Each empty element becomes an empty item on the chord track. *Render* then skips it, leaving a silent gap.
- **Fix:** Tokenise with `s:gmatch("%S+")`.

### ~~ISS-010: `C11` and `C13` lack the flat seventh~~

- **Status:** Fixed (2026-12-07). Added `11`, `m11`, `13`, `maj13` and `m13` core formulas with the ♭7 (major 7 for `maj13`) and the 9th. 13th chords omit the 11th, like the existing `13sus4`. `Cadd11` and `Cadd13` are still triads. `C5`, `Csus`, `C6/9` and `C7alt` remain unsupported and are listed in `docs/chordtrack.md`. Tests are in `tests/chordtrack/test_lib_music.lua`.
- **Location:** `ChordTrack/lib/music.lua:12-37` (no `11` / `13` core entries) and `EXT_OFFSETS`.
- **Problem:** By convention `C11` and `C13` are dominant chords (they include ♭7, and usually 9). The parser treats `11` and `13` as add-tones on a major triad: `C13` gives `60 64 67 81`. `9` is a core entry, which makes the behaviour inconsistent.
- **Related gaps:** `C5`, `Csus`, `C6/9`, `Cmaj13`, `Cm11` and `C7alt` are unsupported (they return nil).
- **Fix:** Add `11`, `13`, `m11`, `m13` and `maj13` core formulas, and decide the policy for the others.

### ~~ISS-011: `allowFallback` silently drops an invalid slash bass~~

- **Status:** Fixed (2026-12-07). `parseChord` returns `nil` when a `/` is left after the bass note is split off, so `allowFallback` can no longer hide an invalid bass. Tests are in `tests/chordtrack/test_lib_music.lua`.
- **Location:** `ChordTrack/lib/music.lua:116` and `:242-247`.
- **Problem:** `splitSlashChord` only recognises `/[A-G][#b]?`. With an invalid bass such as `C/H`, the whole string goes to the suffix parser, and `allowFallback` then reduces it to plain C major (`60 64 67`).
- **Impact:** This is minor, since no production caller passes `allowFallback`. But it is a trap for anyone who turns it on later.
- **Fix:** Reject any remaining `/` before falling back.

### ~~ISS-012: Time signature parsed from the full script path~~

- **Status:** Fixed (2026-12-07). The time signature is matched only against the `_N_D.lua` suffix of the script filename. `testMarkScriptIgnoresNumbersInDirectoryNames` in `tests/tempo_mapping/test_other.lua` covers it.
- **Location:** `Tempo Mapping/lib/common.lua:293`.
- **Problem:** `ctx.script_path:match("_(%d+)_(%d+)")` runs on the absolute path, and the first match wins. A directory such as `.../REAPER_7_0/Scripts/...` would be read as 7/0.
- **Impact:** Either the time signature is wrong or `to_time_sig_denom` fails an assert.
- **Fix:** Match on the basename and anchor the pattern: `script_path:match("_(%d+)_(%d+)%.lua$")`.

### ~~ISS-013: `get_user_inputs` cannot handle empty fields~~

- **Status:** Fixed (2026-12-07). The result pattern is anchored and allows empty fields. `parse_user_integer` reports an empty field as "must not be empty", and `get_user_inputs` reports a comma typed into a field instead of returning `nil`. Tests are in `tests/tempo_mapping/test_mark.lua`.
- **Location:** `Tempo Mapping/lib/common.lua:189, 194`.
- **Problem:** The result pattern is `([^,]+),([^,]+)` with no anchors. An empty field makes the match fail, and the function returns `true, nil`.
- **Impact:** The `nil` then reaches `parse_user_integer`, where `"\"" .. s .. "\""` throws "attempt to concatenate a nil value".
- **Fix:** Anchor the pattern and use `([^,]*)`, then validate each field.

### ~~ISS-014: `IGNTEMPO` detection is loose~~

- **Status:** Fixed (2026-12-07). Any `IGNTEMPO` value other than `1` (including malformed ones) now counts as following project tempo, and so does a MIDI item with no `IGNTEMPO` line at all. Tests are in `tests/tempo_mapping/test_lib_common.lua`.
- **Location:** `Tempo Mapping/lib/common.lua:116-124`.
- **Problems:**
  - `[0|1]` is a character class that also matches `|`. It should be `[01]`.
  - A MIDI item whose chunk contains no `IGNTEMPO` line falls through to `return true`, so it is treated as "ignores project tempo". Whether a missing line means the default (0) depends on the REAPER version, so the conservative answer is `false`.
  - The `IGNTEMPO` line has extra fields (`IGNTEMPO 1 120 4 4`), which is fine for the current pattern, but nothing tests it.
- **Fix:** Use `[01]`, and track whether any `IGNTEMPO` token was seen.

### ~~ISS-015: `ImGui_End` called when `ImGui_Begin` returned false~~

- **Status:** Fixed (2026-12-07). `ImGui_End` is now called only when `ImGui_Begin` returns true. The fake enforces the ReaImGui ≥0.9 rule, and `tests/chordtrack/test_project.lua` has a collapsed-window test. Still worth a manual check in REAPER: collapse the *Project settings* window, expand it again, and click OK.
- **Location:** `ChordTrack/lib/ui.lua:45-95`.
- **Problem:** `reaper.ImGui_End(ctx)` is called every frame, whatever `visible` is. In ReaImGui 0.9 and later, `End` must only be called when `Begin` returns true. Calling it otherwise raises an error, for example when the window is collapsed.
- **Verify:** Check this against the ReaImGui version installed in REAPER. It is not reproducible with the current fake.
- **Fix:** Move `ImGui_End` inside `if visible then`. Also consider the `require 'imgui' '0.9'` API shim to pin behaviour.

### ~~ISS-016: Render: undo block can be left open, MIDI track inserted at a fixed index~~

- **Status:** Fixed (2026-12-07). Render now reads and parses every chord item before `Undo_BeginBlock`. It runs the edits under `pcall` and always calls `Undo_EndBlock`, and it creates the new MIDI item before deleting the old ones, so a failed `CreateNewMIDIItemInProj` keeps them. A new MIDI track goes directly below the chord track (`IP_TRACKNUMBER`) and is created inside the undo block, and no track is created when the chord track is empty. The fake gained `DeleteTrackMediaItem` and `GetMediaTrackInfo_Value`. Tests are in `tests/chordtrack/test_render.lua`.
- **Location:** `ChordTrack/rcook_ChordTrack_Render.lua:112-113` and `:137-168`.
- **Problems:**
  - Several `assert`s sit between `Undo_BeginBlock` and `Undo_EndBlock`: `CreateNewMIDIItemInProj`, `GetActiveTake`, `TakeIsMIDI`, and `assert(is_ok and notes)` for each chord item. Any failure leaves the undo block open and the project half-modified, because existing MIDI items are already deleted at line 139.
  - When the MIDI track doesn't exist, it is always inserted at index 1, wherever the chord track is.
- **Fix:** Validate and collect everything before `Undo_BeginBlock`, and use `pcall` with a guaranteed `Undo_EndBlock`. Insert the MIDI track at `GetMediaTrackInfo_Value(chord_track, "IP_TRACKNUMBER")`.

### ~~ISS-017: `StrUtil.split` loops forever on an empty delimiter~~

- **Status:** Fixed (2026-12-07). `StrUtil.split` asserts that the delimiter is non-empty and always emits the trailing field, so `"a,"` gives `{"a", ""}`. Tests are in `tests/shared_lib/test_str_util.lua`.
- **Location:** `shared/lib/str_util.lua:12-27`.
- **Problems:**
  - `split(s, "")` never terminates. `find("", i, true)` returns `i, i-1`, so `last_idx` never advances.
  - Empty fields are handled inconsistently. Leading and middle empty fields are kept (`",a"` gives `{"", "a"}`), but a trailing one is dropped (`"a,"` gives `{"a"}`). This is the root cause of ISS-008.
- **Fix:** Reject an empty delimiter (`assert(#delim > 0)`), and always emit the trailing field.

### ~~ISS-018: `Prelude.dump` crashes on non-string/number keys~~

- **Status:** Fixed (2026-12-07). `Prelude.dump` formats keys of any type, escapes strings with `%q`, sorts keys so the output is stable, and prints `[cycle]` for a table that contains itself. Tests are in `tests/shared_lib/test_prelude.lua`.
- **Location:** `shared/lib/prelude.lua:42-68`.
- **Problems:**
  - `"\"" .. k .. "\""` errors for boolean or table keys.
  - Self-referencing tables recurse without limit.
  - Strings are not escaped (use `string.format("%q", s)`).
  - Output order follows `pairs`, so it varies between runs. That matters if the output is ever compared in tests.
- **Fix:** Use `tostring` for non-string keys, add a `seen` set, use `%q`, and sort the keys.

### ~~ISS-019: Stale script name in instructions message~~

- **Status:** Fixed (2026-12-07). The message now names the *Tempo Mapping: Set project and media item timebases* action. A test in `tests/tempo_mapping/test_lib_common.lua` reads the `@description` from the script, so the two cannot drift apart again. `docs/tempo-mapping.md` still uses old script names throughout.
- **Location:** `Tempo Mapping/lib/common.lua:138`.
- **Problem:** The message tells users to run `rcook_Set_Project_Media_Item_Timebases.lua`. The script is now `rcook_Tempo_Mapping_Set_Timebases.lua`, and the action list shows it as *Tempo Mapping: Set project and media item timebases*.
- **Fix:** Update the text. Reference the action's description rather than its filename.

### ~~ISS-020: `run-tests.ps1` `$testDir` undefined when `-Path` is given~~

- **Status:** Fixed (2026-12-07). `$testDir` is set before the `if`, and both branches recurse. `testPs1PathFindsNestedTestFile` in `tests/tooling/test_run_tests.lua` covers it, but only where `pwsh` is installed (for example GitHub's ubuntu runners). It was not run on the machine used for the fix.
- **Location:** `run-tests.ps1:10-15`.
- **Problem:** `$testDir` is only assigned in the `if` branch. `Get-ChildItem -Path $null -Filter $Path` then searches the current directory, not `tests/`, and does not recurse.
- **Fix:** Assign `$testDir` before the `if`, and add `-Recurse` in both branches.

### ~~ISS-021: `run-tests.sh` glob and summary message~~

- **Status:** Fixed (2026-12-07). `run-tests.sh` finds test files with `find`, so nested directories work on bash 3.2, and the summary counts failed files. `tests/tooling/test_run_tests.lua` runs a copy of the script against a fixture with a nested failing test.
- **Location:** `run-tests.sh:17, 37`.
- **Problems:**
  - Without `shopt -s globstar`, `tests/**/test_*.lua` matches only one directory level. The current layout happens to fit, but a nested test directory would be skipped silently. (`globstar` also requires bash 4+, and macOS ships bash 3.2, so `find` is the portable option.)
  - The failure summary says "`$failed tests failed`" when it is counting *files*.
- **Fix:** Use `find tests -name 'test_*.lua'`, and fix the wording.

### ~~ISS-022: Silent exit breaks on Lua 5.5~~

- **Status:** Fixed (2026-12-07). The handler now returns a sentinel table; `tests/tempo_mapping/test_lib_common.lua` emulates Lua 5.5's `xpcall` so the regression test runs on any version.
- **Location:** `Tempo Mapping/lib/common.lua:30-64` (`Common.run` and its `on_terminated` handler).
- **Problem:** `Common.exit` raises an error ending in `[EXIT]`. The `xpcall` handler returns `nil` for those errors, and `Common.run` treats a `nil` error value as a clean exit. Lua 5.4 passes the handler's `nil` through (`xpcall` returns `false, nil`). Lua 5.5 replaces it with the string `"<no error object>"`.
- **Impact:** None on REAPER today, because REAPER embeds Lua 5.4. Under Lua 5.5, every silent-exit path shows a `<no error object>` script error, including cancel, invalid input, empty selection and the "nearby marker" prompt. That's why 5 tests in `tests/tempo_mapping/test_mark.lua` fail when run on 5.5. It would also break the scripts if REAPER ever moves to 5.5.
- **Repro:** `lua5.5 -e 'print(xpcall(function() error("x") end, function() return nil end))'` prints `false <no error object>`. On 5.4 it prints `false nil`.
- **Fix:** Don't rely on a `nil` error value. Have the handler return a unique sentinel table for exits, and compare against it with `result ~= EXIT_SENTINEL`.

### ~~ISS-023: `min` and `maj` aliases only work for triads~~

- **Status:** Fixed (2026-12-08). A `min` prefix is now read as `m`, so every minor quality also accepts `min` (`Cmin7`, `Cmin9`, `Cmin7b5`, ...), and a `maj11` formula was added. `docs/chordtrack.md` no longer lists `Cmin7` as unsupported. Regression tests are in `tests/chordtrack/test_lib_music.lua` (`test_min_matches_m_for_every_quality`, `test_min7_slash`, `test_maj11`).
- **Location:** `ChordTrack/lib/music.lua:12-44` (`CHORD_FORMULAS`).
- **Problem:** `min` and `maj` are core entries, but only as triads. The longest-prefix match takes `min` or `maj` and hands the rest to the extension parser. Extensions are add-tones, so the 7th is lost, and `7` is not an extension token at all:

  | Input | Expected | Actual (MIDI) | Interpreted as |
  |---|---|---|---|
  | `Cmin7` | C E♭ G B♭ | `nil` | rejected |
  | `Cmin9` | C E♭ G B♭ D | `60 63 67 74` | Cm add9 |
  | `Cmin11` | C E♭ G B♭ D F | `60 63 67 77` | Cm add11 |
  | `Cmaj11` | C E G B D F | `60 64 67 77` | C add11 |

  `Cm9` and `Cmaj9` are correct, so `Cmin9` and `Cm9` give different chords.
- **Impact:** *Render* writes wrong notes for common spellings, with no error.
- **Fix:** Treat `min` as an alias of `m` before the core lookup, so every `m*` formula also works as `min*`. Add a `maj11` formula.

### ~~ISS-024: Render deletes the chords when the chord and MIDI track names match~~

- **Status:** Fixed (2026-12-08). *Render* now shows a message and stops before changing anything when the two names are the same, whether they come from the saved settings or from its prompt. The Project settings dialog also refuses to save equal names. Regression tests are in `tests/chordtrack/test_render.lua` (`testSameSavedTrackNamesKeepsChords`, `testPromptSameTrackNames`) and `tests/chordtrack/test_project.lua` (`testSameTrackNamesAreRejected`).
- **Location:** `ChordTrack/rcook_ChordTrack_Render.lua:127-140, 183`.
- **Problem:** `getTrackByName(props.midi_track_name)` returns the chord track when both names are the same. *Render* then collects the chord items as the "old items" to replace, and deletes them after it creates the MIDI item.
- **Impact:** The chord track loses all its chord items. Undo restores them. When *Always prompt to overwrite* is off, there is no prompt first.
- **Fix:** Reject equal names in *Render*, in the Project settings dialog, and in Render's prompt.

### ~~ISS-025: Per-item timebase is not checked~~

- **Status:** Fixed (2026-12-11). The check now fails on any item (audio or MIDI) whose `C_BEATATTACHMODE` is not -1 or 0, and *Set timebases* resets such items to -1 (project default). The fake `GetMediaItemInfo_Value` now returns REAPER's default -1 for an unset `C_BEATATTACHMODE`. Regression tests are in `tests/tempo_mapping/test_lib_common.lua` (`testCheckProjectConfiguredForTempoMapping_item_timebase`) and `tests/tempo_mapping/test_other.lua` (`testSetTimebasesResetsItemTimebases`).
- **Location:** `Tempo Mapping/lib/common.lua:107-123` (`mediaItemIgnoresProjectTempo`), and `rcook_Tempo_Mapping_Set_Timebases.lua`.
- **Problem:** Any item that is not MIDI passes the check, on the assumption that the project timebase (`itemtimelock`) controls it. But an item can override the project timebase (`C_BEATATTACHMODE` 1 or 2 means Beats). *Set timebases* does not reset it either.
- **Impact:** Audio items with a Beats timebase move or stretch when *Mark* adds tempo markers. That is the outcome the check exists to prevent.
- **Fix:** Have the check also fail on items whose `C_BEATATTACHMODE` is not -1 (project default) or 0 (time). Have *Set timebases* set it to -1 or 0.

### ~~ISS-026: OK on the default settings saves nothing~~

- **Status:** Fixed (2026-12-11). The Project settings dialog now saves on `ACCEPTED_UNCHANGED` too. `setProps` skips values that are already saved, so OK on saved settings writes nothing, while OK on the defaults saves them. `testAcceptUnchangedDoesNotWrite` asserted the bug and was removed. Regression tests are in `tests/chordtrack/test_project.lua` (`testAcceptDefaultsSavesThem`, `testAcceptSavedPropsUnchanged`).
- **Location:** `ChordTrack/rcook_ChordTrack_Project.lua:29`, `ChordTrack/lib/ui.lua:72`.
- **Problem:** With no saved settings, the dialog opens on `Constants.DEFAULT_PROJECT_PROPS`. Clicking OK without changes returns `ACCEPTED_UNCHANGED`, which only logs.
- **Impact:** The user has confirmed the settings, but `getProps()` still returns nil, so *Render* asks for the track names again.
- **Fix:** Save on `ACCEPTED_UNCHANGED` when nothing is saved yet, or compare against the saved props instead of the dialog's initial values.

### ~~ISS-027: An empty track name resets all settings~~

- **Status:** Fixed (2026-12-08). The Project settings dialog now trims both names. If either is empty, OK shows a message and the dialog stays open, so nothing is saved. The fake `ImGui_Text` now records its text. Regression tests are in `tests/chordtrack/test_project.lua` (`testEmptyChordTrackNameIsRejected`, `testBlankMidiTrackNameIsRejected`, `testEmptyNameCanBeCorrected`).
- **Location:** `ChordTrack/lib/project_props.lua:33-55` (`setProp`) and `:105-126` (`getProps`).
- **Problem:** The Project settings dialog accepts an empty chord or MIDI track name. `SetProjExtState` with an empty value deletes the key. `getProps()` returns nil whenever any key is missing.
- **Impact:** Clearing one name throws away all three settings without telling the user. The actions then fall back to the defaults.
- **Fix:** Reject empty names (after trimming) before saving.

### ~~ISS-028: Invalid chord names are reported only in debug mode~~

- **Status:** Fixed (2026-12-11). *Render* now lists the chord items with invalid names, with their positions (up to 10, then "... and N more"), and asks whether to render anyway. It asks before the overwrite prompt and before changing anything, and Cancel leaves the project unchanged. Regression tests are in `tests/chordtrack/test_render.lua` (`testInvalidChordsConfirmed`, `testInvalidChordsCancelled`, `testManyInvalidChordsAreTruncated`).
- **Location:** `ChordTrack/rcook_ChordTrack_Render.lua:105` (`readChords`).
- **Problem:** A chord item whose name doesn't parse is skipped, with only a `debugLog`.
- **Impact:** A typo leaves a silent gap in the rendered MIDI.
- **Fix:** Collect the invalid names and report them to the user, for example in a message box after rendering or as a prompt before it.

### ~~ISS-029: DebugInfo never lists loaded packages~~

- **Status:** Fixed (2026-12-11). DebugInfo now collects the `package.loaded` keys with `pairs`, sorts them, and prints each name with the type of its value. A regression test is in `tests/experimental/test_debug_info.lua` (`testListsLoadedPackages`).
- **Location:** `Experimental/rcook_Experimental_DebugInfo.lua:62-65`.
- **Problem:** `package.loaded` is keyed by module name, so `#package.loaded` is always 0 and the loop never runs.
- **Impact:** The output always shows `#package.loaded=0`, which is the line that should help diagnose module-loading problems.
- **Fix:** Collect the keys with `pairs`, sort them, and print them.

### ~~ISS-030: js_ReaScriptAPI required but never used~~

- **Status:** Fixed (2026-12-11). `Common.run` no longer checks for js_ReaScriptAPI, and `docs/tempo-mapping.md` no longer lists it. The fake REAPER no longer offers `JS_Dialog_BrowseForSaveFile`, so every Tempo Mapping test now runs without it. A regression test is in `tests/tempo_mapping/test_delete_tempo_time_sig_markers.lua` (`testRunsWithoutJsReaScriptApi`).
- **Location:** `Tempo Mapping/lib/common.lua:44`.
- **Problem:** `Common.run` exits unless `JS_Dialog_BrowseForSaveFile` exists, but no script calls any `JS_*` function.
- **Impact:** Users without js_ReaScriptAPI can't run any Tempo Mapping action, for no reason.
- **Fix:** Remove the check.

### ~~ISS-031: *Delete markers* does not confirm~~

- **Status:** Fixed (2026-12-11). *Delete markers* now says so and stops when there are no markers. Otherwise it shows the marker count and asks for confirmation, and Cancel leaves the markers alone. The deletion runs under `pcall` inside an undo block, which is always closed. The fake `DeleteTempoTimeSigMarker` now supports failure injection. Regression tests are in `tests/tempo_mapping/test_delete_tempo_time_sig_markers.lua` (`testNoMarkers`, `testDeletesAllMarkers`, `testCancelKeepsMarkers`, `testFailureClosesUndoBlock`).
- **Location:** `Tempo Mapping/rcook_Tempo_Mapping_Delete_Tempo_Time_Sig_Markers.lua:11`.
- **Problem:** The action deletes every tempo and time signature marker straight away. It has no undo block either (see §4).
- **Impact:** One misclick in the action list wipes a whole tempo map.
- **Fix:** Show the marker count and ask for confirmation first. Wrap the deletion in an undo block.

## 4. Code quality issues

- **Duplicated bootstrap.** The same three `package.path` lines appear in 26 files.
  - Every load appends to `package.path` again, so the path grows each time a module is required.
  - If `debug.getinfo(1,"S").source` is ever not a file path, line 7 concatenates `nil` and crashes.
  - Consider one bootstrap line per *entry* script only. Library modules should not touch `package.path`.
- **The same module under two names.** `project_props.lua` and `reaper_util.lua` call `require("constants")`, while the actions call `require("lib/constants")`. These are separate `package.loaded` entries, which means **two distinct tables**. It is harmless while the constants are immutable, but surprising if a test or script mutates one. Standardise on `lib/...`.
- **Two debug flags.** `Constants.DEBUG_MODE` (`ChordTrack/lib/constants.lua:18`) is never read. `Config.DEBUG` is the one that matters. Remove one.
- **Inconsistent naming.** ChordTrack and `shared` use camelCase (`debugLog`, `startsWith`, `getTrackByName`), while Tempo Mapping and `maths` use snake_case (`to_integer`, `run_action_command`). Pick one convention.
- **Unused parameters and locals** *(fixed 2026-12-07 as part of the luacheck clean-up)*:
  - `track` in `renderReaperMain(track)` and `dumpReaperMain(track)`.
  - `dump` in Render, and `appendEmptyItems` in Dump.
  - `split` and `Prelude` in `project_props.lua`.
  - `start_qn` and `end_qn` in `create_measure_tempo_time_sig_marker`.
  - `root_name` in `parseCoreAndExtensions`, and `changed` in `ui.lua`.
- **Shadowed local** *(fixed 2026-12-07; renamed to `chord_item`)*. In Render, the loop variable `item` (line 145) shadows the newly created MIDI `item` (line 134).
- **Missing undo blocks.** *Mark* and *Set timebases* change the project with no `Undo_BeginBlock`/`Undo_EndBlock`, so their undo history entries are missing or badly named. (*Delete markers* got one with ISS-031.)
- **Selection side effect.** *Set timebases* calls `SelectAllMediaItems(…, true)` and never restores the user's selection.
- **Error context lost.** `Common.run`'s `xpcall` handler returns the bare message with no `debug.traceback`, which makes field bug reports hard to act on.
- **Asserts used for runtime validation.** The scripts often `assert` on REAPER return values and user input. That is fine for programmer errors, but users get unfriendly dialogs. `assert(reaper.GetProjExtState(...))` is also a no-op, because it returns an integer and `0` is truthy in Lua.
- **Hard-coded musical defaults.** New chords are 2.0 *seconds* long (`reaper_util.lua:56`) rather than tempo-relative, and velocity (100) and channel (0) are hard-coded. These are design choices worth documenting.
- **Build hygiene:**
  - `.githooks/pre-commit:6` has a leftover `echo $repo_dir`.
  - Both workflows use `actions/checkout@v2`, which runs on a deprecated Node runtime.
  - `DEV.md` asks for "Lua 5.5 or later", but REAPER embeds **Lua 5.4**, so local tests run on a different interpreter from production.

## 5. Test coverage gaps

The current suite has solid unit tests for `music.lua` (90 cases) and a reasonable fake REAPER. But most action-level tests only check that the module loads without error, and the fake hard-codes the happy path.

| Gap | Hides | Status |
|---|---|---|
| ~~`CountTempoTimeSigMarkers` always returns 0; `SetTempoTimeSigMarker`, `DeleteTempoTimeSigMarker` and `GetTempoTimeSigMarker` are stubs or missing~~ | ~~ISS-001, ISS-002~~ | Closed |
| ~~`GetSet_LoopTimeRange2` is fixed at 100–200, so an empty selection is never tested~~ | ~~ISS-003~~ | Closed |
| ~~No invalid-input tests for *Mark* (bad numerator/denominator, non-integer, cancel)~~ | ~~ISS-003, ISS-004~~ | Closed |
| ~~No empty-field input test for *Mark*~~ | ~~ISS-013~~ | Closed |
| ~~`SNM_SetIntConfigVarEx` failure path is untested~~ | ~~ISS-005~~ | Closed |
| ~~No flat-root chord tests (`Bb9`, `Eb6`, `Ab13`, `Db7`…)~~ | ~~ISS-006~~ | Closed |
| ~~Tests assert that dependency-check errors propagate~~ | ~~ISS-007~~ | Closed |
| ~~The fake's `GetUserInputs` can never return *cancel*~~ | ~~(cancel paths)~~ | Closed |
| ~~No edge-case CSV inputs for Add/Render~~ | ~~ISS-008, ISS-009~~ | Closed |
| ~~No dominant-11/13 or slash-chord-with-fallback cases~~ | ~~ISS-010, ISS-011~~ | Closed |
| ~~No tests of script-path parsing with odd directories~~ | ~~ISS-012~~ | Closed |
| ~~No chunk-parsing tests with a missing or odd `IGNTEMPO` line~~ | ~~ISS-014~~ | Closed |
| ~~The fake ImGui `Begin` returns nothing (falsy); no checks of Begin/End pairing~~ | ~~ISS-015~~ | Closed: the fake enforces the ReaImGui ≥0.9 rule; `testCollapsedWindow` covers ISS-015 |
| ~~The fake doesn't check that undo blocks are balanced (`Undo_BeginBlock` is a no-op)~~ | ~~ISS-016~~ | Closed: `FakeReaper.assertUndoBalanced`; `testCreateItemFailureClosesUndoBlockAndKeepsItems` covers ISS-016 |
| ~~`str_util` and `prelude.dump` have only happy-path tests~~ | ~~ISS-017, ISS-018~~ | Closed |
| ~~`tests/tempo_mapping/test_other.lua:11-20` omits `rcook_Tempo_Mapping_Mark_7_8`~~ | ~~(regression risk)~~ | Closed |
| ~~No test of the tempo formula `240 * num / (denom * len)`~~ | ~~(regression risk)~~ | Closed |

**FakeReaper update (2026-12-07).** `tests/test_lib/fake_reaper.lua` now models tempo markers, time selection and loop range, `SetProjExtState`, a message-box response queue, undo depth, failure injection (`state.failures`), `defer` with `_runDeferred`, and frame-driven ImGui. Its own tests are in `tests/test_lib/test_fake_reaper.lua`. Two bugs in the fake were fixed, each with a test that failed beforehand:
- `GetUserInputs` rejected REAPER's optional 5th argument `extrawidth`. Render passes it, so Render's no-settings prompt path could not be tested.
- The `MIDI_Sort` comparator returned `true` for equal notes, which made `table.sort` raise "invalid order function for sorting" when duplicate notes were present.

Behaviour tests now cover ISS-001 to ISS-005. Each one was checked to fail against the code from before the fix.

Suggested test additions:

1. *(Done 2026-12-07.)* **A stateful fake.** Store tempo markers in `state.projects[n].tempo_markers`, make the loop range configurable, and record undo begin/end calls. Then add an `assertUndoBalanced(state)` helper to every action test.
2. *(Done 2026-12-07.)* **Fake failure modes.** Give `GetUserInputs` a way to return `false` (cancel), and let `SNM_SetIntConfigVarEx` and `CreateNewMIDIItemInProj` fail on request.
3. **Table-driven chord tests.** Build them from a reference list of chord symbols and expected pitch classes, covering every root (including all five flat roots) × every supported quality. Comparing pitch-class sets keeps the tests independent of voicing.
4. **Behavioural action tests.** For example: *Mark 4/4* over 2 s produces a marker at 100 s with 120 BPM and 4/4. *Render* on a chord track with `"C"` and `"G7"` produces the expected notes and positions.
5. **A metapackage consistency test.** Parse each `*.pkg.lua` `@provides` list and assert that every listed file exists and every action script in the folder is listed. It could also generate the module lists used by `test_other.lua`, so new scripts are never forgotten.

## 6. Recommendations

Listed in order of payoff versus effort.

1. **Add `luacheck`.** *(Done 2026-12-07: `.luacheckrc`, pre-commit hook and CI.)* This single change would have caught ISS-001 to ISS-005 and most of the unused-variable findings. Add it to the pre-commit hook and to CI. A suggested `.luacheckrc`:
   ```lua
   std = "lua54"
   read_globals = { "reaper" }
   exclude_files = { "tests/luaunit.lua" }
   files["tests/"] = { globals = { "reaper" }, allow_defined_top = true }
   max_line_length = false
   ```
2. **Run the tests in CI** *(done 2026-12-07: `lint` and `test` jobs on Lua 5.4 in `check.yml`)*, not just `reapack-index --check`. Add a job using `leafo/gh-actions-lua` (or `apt install lua5.4`) and `leafo/gh-actions-luarocks` for luacheck and luacov. Make **Lua 5.4** the primary version, because that is what REAPER runs, and optionally add 5.5. Bump `actions/checkout` to v4. If you keep `run-tests.ps1`, add a `windows-latest` job so it stays working (ISS-020).
3. **Add a strict-globals guard to the tests** as a runtime backstop. Put it in a test-lib helper loaded by every test file:
   ```lua
   setmetatable(_G, { __index = function(_, k) error("undefined global: " .. tostring(k), 2) end })
   ```
   Allow `reaper` explicitly.
4. **Add type stubs for editor diagnostics.** Use `lua-language-server` (sumneko) with ReaScript API type definitions. Community-maintained `reaper` stubs exist, or you can generate a `---@meta` file from REAPER's *Help ▸ ReaScript documentation* export. This gives editor-time warnings for undefined globals, wrong argument counts and misspelled API names. Add `---@param`/`---@return` annotations to the `lib/` modules.
5. **Measure coverage with `luacov`.** Wire it into `run-tests.sh` (`lua -lluacov ...`) and publish the report as a CI artifact. Coverage will point straight at the untested Tempo Mapping branches.
6. **Format consistently with StyLua**, using a `stylua.toml` with two-space indentation to match the current style. Check it in CI with `stylua --check .`.
7. **Make the fake more faithful** as described in §5. The fake is where most of the hidden bugs live, so it deserves to be a first-class component. Consider keeping its signatures in sync with the type stubs from item 4.
8. **Refactor the module bootstrap.** Use one consistent `require` naming scheme (`lib/...` everywhere) and one debug flag, and stop library modules from changing `package.path`.
9. **Use a release checklist** before merging `dev` → `main`, because merging to `main` publishes straight to ReaPack users. The checklist should cover lint, tests on 5.4, `reapack-index --check`, and a short manual smoke test in REAPER for each action, including the ReaImGui settings window (ISS-015).
10. *(Done 2026-12-07.)* **Update `DEV.md`** to require Lua 5.4 (matching REAPER) and to list the new tools.
