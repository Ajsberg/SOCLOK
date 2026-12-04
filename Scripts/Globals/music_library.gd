class_name MusicLibrary
extends Resource
## The single list of every song the game can play.
##
## The game reads it from res://Assets/Sound and Music/MusicLibrary.tres, which
## sound_controller.gd preloads. To add a song:
##
##   1. open that .tres file in the Inspector
##   2. click "+ Add Element" under "Tracks"
##   3. type the name into "Name" and drag the audio file onto "Stream"
##
## No code change and no path strings: the Inspector holds the reference itself,
## so moving or renaming an audio file updates it automatically.
##
## These names are what music_starter.gd nodes use in their "Track" and
## "Playlist" fields, so the two have to match exactly.

## Every song of the game, in one place.
@export var tracks: Array[MusicTrack] = []


## Whether a song with this name is in the list.
func has_track(track_name: String) -> bool:
	for entry in tracks:
		if entry != null and entry.name == track_name:
			return true
	return false


## The audio file of a song, or null when the name is not in the list or its row
## has no file assigned yet.
func get_stream(track_name: String) -> AudioStream:
	for entry in tracks:
		if entry != null and entry.name == track_name:
			return entry.stream
	return null
