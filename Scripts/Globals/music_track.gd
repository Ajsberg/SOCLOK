class_name MusicTrack
extends Resource
## One song of the game's music library.
##
## A plain data holder: it stores the name you use in music_starter.gd ("Track"
## and "Playlist" rows) and the audio file itself. It is never attached to a
## node - it is created as a row inside res://Assets/Sound and Music/MusicLibrary.tres.
##
## Both fields are filled in on that resource file, in the Inspector:
##
##   Name   - the name you type into a music_starter.gd node, e.g. menu
##   Stream - drag the .mp3 / .ogg file onto it from the FileSystem dock

## The name used by play_music() and by the Track / Playlist fields in the
## Inspector. Case sensitive, and it has to match exactly.
@export var name: String = ""

## The audio file itself - drag it here from the FileSystem dock.
@export var stream: AudioStream
