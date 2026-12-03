rm -Recurse -Force ChordTrack
Copy-Item -Path $env:APPDATA\REAPER\Scripts\rcook-reascripts\ChordTrack -Destination ChordTrack -Recurse
dos2unix ChordTrack/*.lua
dos2unix ChordTrack/lib/*.lua
