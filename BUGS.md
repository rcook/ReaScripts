# ~~BUG-001: Setting `B_TCPPIN` prevents tracks from being updated~~

1. Start REAPER
2. Run rcook_ChordTrack_Add.lua
3. Click OK (creates a pinned track named "Chords")
4. Run rcook_ChordTrack_Render.lua
5. Click OK (creates a pinned track named "ChordMidi" containing MIDI, "Chords" is left unchanged)
6. Run rcook_ChordTrack_Project.lua
7. Change "MIDI track" to "ChordMidi2"
8. Click OK
9. Run rcook_ChordTrack_Render.lua
10. Click OK (creates a pinned tracked named "ChordMidi2" containing MIDI, leaves "ChordMidi" but removes MIDI from it, "Chords" is left unchanged)

## Observations

A new track ChordMidi2 is created and populated with the MIDI as expected. However, the existing MIDI item on the original ChordMidi track is removed.

## Expected/desired behaviour

The existing track ChordMidi should be left untouched. The new track ChordMidi2 should be created and populated with the MIDI.

## More information
If I save the project and reopen it, "ChordMidi" comes back with the MIDI intact.

## Notes

I have determined that this is a result of setting the `B_TCPPIN` property on the tracks. This is why in the current version of the scripts, the `B_TCPPIN` code is commented out.

## Next steps

* Determine root cause of the bug and develop fix
* If we can't determine the root cause or fix, then develop a minimal reproducer as a single standalone script if possible
* We'll need a proper implementation for `SetMediaTrackInfo_Value` eventually

## Reproducer

[examples/repro_bug001_tcppin.lua](examples/repro_bug001_tcppin.lua)
