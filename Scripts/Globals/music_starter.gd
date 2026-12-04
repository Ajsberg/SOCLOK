extends Node
## Plays background music for the scene this node sits in.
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

## The playlist rows in the order they will play (plain 0, 1, 2, ... or shuffled).
var _order: Array[int] = []
## Where we are inside _order; -1 means "no playlist running".
var _position := -1


## The SoundController autoload already exists before any scene starts, so it can
## be called directly by name. play_music() ignores a song that is already
## playing, which is what makes menu -> settings -> menu seamless.
func _ready() -> void:
	# No list at all: this node leaves the music exactly as it is.
	if playlist.is_empty():
		return
	SoundController.track_finished.connect(_on_track_finished)
	_start_playlist()


## Builds or restores the playing order and starts the row it points at.
##
## start_over = false (a scene just loaded): if this playlist was already playing
## before, its order and position are reused, so entering the scene again neither
## shuffles nor restarts anything.
##
## start_over = true (the last row finished and Loop Song is on): a new order is
## picked - the only moment where the shuffle actually changes.
func _start_playlist(start_over: bool = false) -> void:
	var key := "|".join(playlist)

	if start_over:
		SoundController.forget_playlist(key)

	var saved := {} if start_over else SoundController.recall_playlist(key)
	if saved.is_empty():
		# Remember the song that just played, before the old order is thrown away.
		var last_played := ""
		if _position >= 0 and _position < _order.size():
			last_played = playlist[_order[_position]]

		_order.clear()
		for i in playlist.size():
			_order.append(i)

		if shuffle:
			_order.shuffle()
			# A shuffled list should not begin with the song that just finished:
			# to the ear that sounds like the shuffle is broken.
			if playlist.size() > 1 and playlist[_order[0]] == last_played:
				var swap_to := 1 + randi() % (playlist.size() - 1)
				var first := _order[0]
				_order[0] = _order[swap_to]
				_order[swap_to] = first

		_position = 0
	else:
		# Carry on exactly where the music was when the old scene was left.
		_order.assign(saved["order"])
		_position = saved["position"]

	_play_current_row()


## Plays the row _position points at.
##
## A one-row list with "Loop Song" on is played with the stream's own loop flag,
## which repeats the song with no gap. A longer list must not loop a single song,
## because it would never end and the next row would never be reached.
##
## Saving the position here (instead of only when a round starts) keeps the memory
## correct when the scene is left right after a song changed.
func _play_current_row() -> void:
	SoundController.remember_playlist("|".join(playlist), _order, _position)
	var single_song := playlist.size() == 1 and loop_song
	SoundController.play_music(playlist[_order[_position]], maxf(fade_seconds, 0.0), single_song)


## SoundController reports every song that ends. This moves to the next row, and
## then either starts the list over (Loop Song on) or stops (Loop Song off).
func _on_track_finished(ended_track: String) -> void:
	# Not running a playlist, or somebody else changed the music? Leave it alone.
	if _position < 0 or _position >= _order.size():
		return
	if playlist[_order[_position]] != ended_track:
		return

	# More rows left in this round: just move on.
	if _position + 1 < _order.size():
		_position += 1
		_play_current_row()
		return

	# Last row finished: start the playlist over, or stop for good.
	if loop_song:
		_start_playlist(true)
	else:
		# Nothing plays now, so the next scene starts a new round (and shuffles).
		_position = -1
		SoundController.forget_playlist("|".join(playlist))
