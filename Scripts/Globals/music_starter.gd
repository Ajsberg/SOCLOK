extends Node
## Plays background music for the scene this node sits in - and the music keeps
## playing after this scene is unloaded, because the playlist is run by the global
## music player (SoundController), not by this node.
##
## The node has no visuals and no logic of its own: it is simply the place where
## you write "this scene uses this song" in the Inspector, so song paths never
## end up inside a menu or gameplay script.
##
## ---------------------------------------------------------------------------
## HOW TO USE IT
## ---------------------------------------------------------------------------
##
##   1. Add a plain Node to the scene (a plain Node is enough - no 2D, 3D or
##      audio node needed). A good name is "MusicNode".
##   2. Drag this script onto it (or use "Attach Script" in the Inspector).
##   3. In the Inspector, click "+ Add Element" under "Playlist" and type a name
##      that exists in the music library (res://Assets/Sound and Music/MusicLibrary.tres)
##      - e.g. menu. Add more rows for more songs.
##   4. Set "Fade Seconds" if the default 1 second change is not what you want
##      (0 = no fade at all, the song switches instantly).
##
## That is the whole setup. A name that is not in the library is reported in the
## Output panel instead of failing silently.
##
## ---------------------------------------------------------------------------
## THE PLAYLIST (one or more songs)
## ---------------------------------------------------------------------------
##
## "Playlist" is the list of songs this scene plays. Click "+ Add Element" in the
## Inspector, type a track name into the new row, and repeat for as many songs as
## you want - a one-row list is a perfectly normal list too.
##
##   Playlist          (size 2)
##     [0]  menu       <- plays first
##     [1]  game       <- plays when menu ends
##
## The rows play once each, in order, and "Fade Seconds" is used between them.
##
## ---------------------------------------------------------------------------
## A PLAYLIST OUTLIVES ITS SCENE
## ---------------------------------------------------------------------------
##
## The list is not run by this node: it is handed to the SoundController autoload
## as soon as the scene starts. An autoload lives as long as the game does, so the
## playlist keeps going after this scene is unloaded - a song that ends in the
## next scene still moves on to the next row, even when that scene has no
## MusicNode at all.
##
## The next MusicNode to start a playlist takes the music over (menu -> game ->
## menu), and every scene without one simply inherits what is already playing.
##
## ---------------------------------------------------------------------------
## LOOP AND SHUFFLE
## ---------------------------------------------------------------------------
##
## "Loop Song" decides what happens when the music runs out:
##
##   off (default) -> the list plays once and stops.
##   on            -> a one-row list repeats seamlessly; a longer list starts over
##                    after its last row.
##
## "Shuffle" only matters for a playlist: off plays the rows in Inspector order,
## on plays them in a random order and picks a new random order every time the
## list starts over.
##
## A one-row list with "Loop Song" on uses the stream's own loop flag, so the
## song repeats with no gap at all. A list with two or more rows must not loop a
## single song - it would never end and the next row would never be reached.
## The Loop tick in a file's Import settings is ignored either way: the song's
## loop behaviour is decided here in the Inspector.
##
## ---------------------------------------------------------------------------
## EMPTY PLAYLIST
## ---------------------------------------------------------------------------
##
## Leaving "Playlist" empty changes nothing: whatever song is already playing
## keeps playing. Use it for a scene that should simply carry on with the current
## music - for example a gameplay scene that has no song of its own yet.

## The songs this scene plays, in order. Each row is a name from
## MusicLibrary.tres. Use the "+ Add Element" button in the Inspector to add rows.
@export var playlist: Array[String] = []

## How long the change takes, in seconds. The old song fades out while the new
## one fades in, both over this same time, so this one number controls the whole
## change:
##
##   0    -> no fade: the old song stops and the new one starts at once.
##   1    -> the default, a soft change.
##   3    -> slow and cinematic.
##
## Used between playlist songs as well, not only for the first one.
@export_range(0.0, 10.0, 0.05) var fade_seconds: float = 1.0

## Off (default): the list plays once and stops.
## On: a one-row list repeats seamlessly, a longer list starts over after its
## last row.
@export var loop_song: bool = false

## Off (default): playlist rows play in the Inspector order.
## On: the order is random, and a new random order is picked every time the
## playlist starts over. Has no effect on a one-row list.
@export var shuffle: bool = false

## The SoundController autoload already exists before any scene starts, so it can
## be called directly by name.
##
## This node keeps no state of its own: it says "this scene plays this list" once
## and is done. The playlist itself lives in the autoload, which is the only
## reason it survives the scene change.
func _ready() -> void:
	# No list at all: this node leaves the music exactly as it is.
	if playlist.is_empty():
		return
	# maxf() keeps a negative Inspector value from becoming a negative fade time.
	SoundController.start_playlist(playlist, maxf(fade_seconds, 0.0), loop_song, shuffle)
