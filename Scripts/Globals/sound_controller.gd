extends Node
## Global sound: UI click effects plus background music.
##
## Attach this script to the root node "SoundController" of
## res://Scenes/Globals/SoundController.tscn, which is registered as an autoload
## in project.godot. An autoload exists exactly once for the whole game and is
## never freed when the scene changes, so the click and the music both survive
## every scene change.
##
## The file has two labelled sections:
##
##   SECTION 1 - UI SOUND : one click sound for every button, fully automatic.
##   SECTION 2 - MUSIC    : a table of songs plus play_music() / stop_music().
##
## ---------------------------------------------------------------------------
## MUSIC IN THREE STEPS
## ---------------------------------------------------------------------------
##
##   1. Open res://Assets/Sound and Music/MusicLibrary.tres, click "+ Add Element"
##      under "Tracks", type a name and drag the audio file onto "Stream".
##   2. In the scene, add a plain Node, attach music_starter.gd to it and type
##      that name into the "Track" field in the Inspector.
##   3. Done. That node calls play_music() for you when the scene starts.
##
## So adding a song never means editing a script, and every song lives in one
## place: the MusicLibrary resource.
##
## A playlist lives in this autoload, not in the scene that started it: the rows
## keep coming after a scene change, in scenes that have no MusicNode at all,
## until another MusicNode starts a playlist of its own.
##
## ---------------------------------------------------------------------------
## HOW THE BUTTON SOUND WORKS (section 1, nothing to wire by hand)
## ---------------------------------------------------------------------------
##
##   1. Every button type (Button, CheckButton, TextureButton, LinkButton, ...)
##      inherits from BaseButton and emits the signal "pressed" when clicked.
##   2. SceneTree emits the signal "node_added" for every node that enters the
##      scene tree - including every node of every new scene you open.
##
## So this script listens once and connects any BaseButton that ever shows up,
## now or later, in this scene or in any future one.
##
## The $UISound player itself is set up in the scene: Menu Selection Click.wav is
## assigned as its stream and its bus is "SFX", so the SFX volume slider on the
## SFX bus controls this sound. max_polyphony is 4, which lets fast clicks overlap
## instead of cutting each other off.

# ============================================================
# SECTION 1 - UI SOUND (buttons)
# ============================================================

## The AudioStreamPlayer child defined in SoundController.tscn.
@onready var ui_sound: AudioStreamPlayer = $UISound


func _ready() -> void:
	# The first player carries the first song; the second one is the crossfade
	# partner that play_music() uses for the next song.
	_active_music = _music_a
	# Both players must report when a song reaches its end (playlist support).
	_connect_music_players()
	# A signal can be connected from code exactly like from the editor's Node
	# dock. This one fires for every future node, so new buttons need no work.
	get_tree().node_added.connect(_on_node_added)
	# Buttons that already exist at this moment (none in practice, autoloads are
	# ready before the main scene loads) are covered by one walk of the tree.
	_wire_buttons_in(get_tree().root)


## Runs for every node that is added to the scene tree from now on.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		_connect_button(node)


## Walks an existing branch of the tree once and connects every button in it.
func _wire_buttons_in(root: Node) -> void:
	if root is BaseButton:
		_connect_button(root)
	for child in root.get_children():
		_wire_buttons_in(child)


## Hooks one button up to the click sound.
func _connect_button(button: BaseButton) -> void:
	# node_added fires again if a node is moved to another parent, and connecting
	# the very same callable twice is an engine error - so check first.
	if not button.pressed.is_connected(_play_click):
		button.pressed.connect(_play_click)


## The one place that actually makes a sound. play() restarts the stream if it
## is not already playing; with max_polyphony > 1 extra voices are layered.
func _play_click() -> void:
	ui_sound.play()


## Plays the button click once, for callers that are not buttons themselves.
## The settings menu uses it to let the player hear the SFX volume while the
## SFX slider is being dragged.
func play_ui_click() -> void:
	_play_click()


# ============================================================
# SECTION 2 - MUSIC (tracks, play/stop, crossfade)
# ============================================================

## Emitted when a song reaches its natural end. A looping song never reaches it,
## and a song that is stopped (stop_music() or the fade-out half of a crossfade)
## does not report either - so this signal really means "the song is over".
## The playlist of section 3 advances its own rows when a song ends; the signal
## stays in case something else wants to know that a song just finished.
signal track_finished(track: String)

## Every song the game can play lives in one resource file:
## res://Assets/Sound and Music/MusicLibrary.tres. The preload below is only a
## convenient default - the Inspector field lets you point at a different library
## without touching this code.
@export var library: MusicLibrary = preload("res://Assets/Sound and Music/MusicLibrary.tres")

## The quietest volume a fade ever reaches; -80 dB is effectively silence.
const MUSIC_SILENT_DB := -80.0

## The two AudioStreamPlayer nodes from SoundController.tscn. Music needs two
## because a crossfade plays both songs for a moment: the old one fades down on
## one player while the new one fades up on the other. With a single player you
## would have to cut, or wait in silence between songs.
@onready var _music_a: AudioStreamPlayer = $MusicA
@onready var _music_b: AudioStreamPlayer = $MusicB

## The player that is currently carrying the song (swaps on every change).
var _active_music: AudioStreamPlayer
## Name of the track that is playing; empty means "nothing started yet".
var _current_track := ""
## The fade that is running right now, so a new one can cancel it first.
var _music_fade: Tween
## Progress of every playlist that has played, so a scene loaded again can carry
## on where the music left off instead of shuffling a new order. Key = the
## playlist's songs; value = { "order": Array[int], "position": int }.
var _playlist_memory := {}
## True while the music is paused. Kept as a flag so that a song starting during
## a pause also starts paused (for example after a scene change).
var _music_paused := false

## The playlist that is running right now. It lives here, in the autoload, and not
## in the scene: a scene node is freed when the next scene loads, together with
## everything it was listening to, so a playlist kept there would stop advancing
## while the song itself kept playing.
var _playlist_tracks: Array[String] = []
## The rows in the order they play (plain 0, 1, 2, ... or shuffled).
var _playlist_order: Array[int] = []
## Which entry of _playlist_order is playing; -1 means "no playlist running".
var _playlist_position := -1
## What makes the running playlist recognisable: its row names joined together.
var _playlist_key := ""
## The settings of the running playlist, taken from the MusicNode that started
## it, so the next row fades the same way and follows the same loop rules.
var _playlist_fade := 1.0
var _playlist_loop := false
var _playlist_shuffle := false


## Plays a track from the MusicLibrary, crossfading from whatever is playing.
##
##   SoundController.play_music("menu")             # plays once, 1 s fade
##   SoundController.play_music("menu", 1.0, true)  # same, but loops forever
##   SoundController.play_music("game", 3.0)        # slower, 3 second fade
##
## Asking for the track that is already playing does nothing at all, which is
## what keeps the menu music running menu -> settings -> menu instead of
## restarting it every time.
##
## loop_song decides whether this one song repeats. The file's own Loop import
## setting is overridden either way, so the code (or the Inspector) is the only
## place that decides. A looping song never reaches its end, so it never emits
## track_finished() - keep it false for songs in a playlist.
func play_music(track: String, fade_seconds: float = 1.0, loop_song: bool = false) -> void:
	# Already playing this very song? Leave it alone. A paused song counts as still
	# playing, otherwise changing scene during a pause would restart it.
	if track == _current_track and _active_music != null and (_active_music.playing or _active_music.stream_paused):
		return

	# No library at all is a setup mistake, not a typo - report it separately.
	if library == null:
		push_warning("SoundController has no MusicLibrary resource assigned.")
		return

	# A typo in the Inspector lands here and is reported in the Output panel.
	if not library.has_track(track):
		push_warning("Unknown music track '%s' - add it in res://Assets/Sound and Music/MusicLibrary.tres." % track)
		return

	var song: AudioStream = library.get_stream(track)
	if song == null:
		push_warning("Music track '%s' has no audio file in MusicLibrary.tres." % track)
		return

	song = _with_loop(song, loop_song)

	_kill_music_fade()

	# The player that is silent right now takes the new song; the other one keeps
	# the old song until it has faded out.
	var idle := _music_a if _active_music == _music_b else _music_b
	var previous := _active_music
	_active_music = idle
	_current_track = track

	idle.stream = song
	idle.volume_db = MUSIC_SILENT_DB
	idle.play()
	# A song that starts while the music is paused must not become audible.
	idle.stream_paused = _music_paused

	var fade := create_tween()
	fade.set_parallel(true)
	fade.tween_property(idle, "volume_db", 0.0, fade_seconds)
	if previous != null:
		fade.tween_property(previous, "volume_db", MUSIC_SILENT_DB, fade_seconds)
		# When the old song is quiet, stop it so it is not left playing unseen.
		fade.chain().tween_callback(previous.stop)
	_music_fade = fade


## Fades the song that is playing down to silence and forgets it, so the next
## play_music() starts from the beginning again.
##
## The playlist is dropped as well: a stopped song must not jump back in later.
##
##   SoundController.stop_music()       # 1 second fade
##   SoundController.stop_music(1.5)    # custom fade
func stop_music(fade_seconds: float = 1.0) -> void:
	_current_track = ""
	# A stopped song also ends the playlist, so it cannot continue later.
	_playlist_position = -1
	forget_playlist(_playlist_key)
	if _active_music == null:
		return
	_kill_music_fade()
	var player := _active_music
	var fade := create_tween()
	fade.tween_property(player, "volume_db", MUSIC_SILENT_DB, fade_seconds)
	fade.tween_callback(player.stop)
	_music_fade = fade


## Pauses the song that is playing. It keeps its position, so resume_music()
## continues from exactly the same spot.
##
## The playlist cannot advance while paused, because a paused song never reaches
## its end and track_finished() therefore never fires.
##
##   SoundController.pause_music()
func pause_music() -> void:
	_music_paused = true
	if _active_music != null:
		_active_music.stream_paused = true
	# A crossfade that is still running must not keep changing volumes while the
	# music is silent.
	if _music_fade != null and _music_fade.is_valid():
		_music_fade.pause()


## Continues a paused song from where it stopped.
##
##   SoundController.resume_music()
func resume_music() -> void:
	_music_paused = false
	if _active_music != null:
		_active_music.stream_paused = false
	if _music_fade != null and _music_fade.is_valid():
		_music_fade.play()


## Whether the music is paused right now - used by music_pause.gd, and by any UI
## that wants to show a pause state.
func is_music_paused() -> bool:
	return _music_paused


## A fade that is still running keeps writing volume_db to the players, so it is
## cancelled before a new fade starts.
func _kill_music_fade() -> void:
	if _music_fade != null and _music_fade.is_valid():
		_music_fade.kill()
	_music_fade = null


## The two players announce when a song reaches its natural end, so a playlist
## can start the next one. stop() does not announce, which is why the fade-out
## half of a crossfade never counts as "the song ended".
func _connect_music_players() -> void:
	_music_a.finished.connect(_on_music_player_finished.bind(_music_a))
	_music_b.finished.connect(_on_music_player_finished.bind(_music_b))


## Only the player that is in charge right now may report its end; the one that
## was just faded out stays silent about it.
func _on_music_player_finished(player: AudioStreamPlayer) -> void:
	if player == _active_music and not _current_track.is_empty():
		# Remember the name before the playlist swaps it for the next song.
		var ended := _current_track
		track_finished.emit(ended)
		_advance_playlist(ended)


## Sets the loop flag of the stream a player is about to use.
##
## The stream is duplicated first because load() hands out one shared resource
## for the whole game: changing the original would also change the same track
## everywhere else. MP3 and Ogg have a "loop" property, WAV has the loop_mode
## enum instead; has_method() says which one this stream understands.
func _with_loop(song: AudioStream, should_loop: bool) -> AudioStream:
	var copy := song.duplicate() as AudioStream
	if copy.has_method(&"set_loop"):
		copy.call(&"set_loop", should_loop)
	elif copy.has_method(&"set_loop_mode"):
		# 0 = Disabled, 1 = Forward (plain "repeat from the start").
		copy.call(&"set_loop_mode", 1 if should_loop else 0)
	return copy


## Remembers where a playlist is, so the same music continues after a scene
## change. An autoload lives as long as the game does, which is exactly what a
## scene node cannot offer: it is freed and re-created on every scene change, so
## its shuffle would start over each time.
##
## key      = what makes this playlist recognisable - music_starter.gd passes the
##            row names joined together, so identical rows share one progress.
## order    = the playing order (plain 0, 1, 2, ... or shuffled).
## position = which entry of that order is playing right now.
func remember_playlist(key: String, order: Array[int], position: int) -> void:
	_playlist_memory[key] = {"order": order.duplicate(), "position": position}


## The saved progress of a playlist, or an empty Dictionary when it has none.
func recall_playlist(key: String) -> Dictionary:
	return _playlist_memory.get(key, {})


## Forgets a playlist, so the next scene that starts it begins from the top (and
## shuffles a new order when Shuffle is on).
func forget_playlist(key: String) -> void:
	_playlist_memory.erase(key)


# ============================================================
# SECTION 3 - PLAYLIST (keeps running across scene changes)
# ============================================================

## Starts a playlist, or keeps the one that is already running. Called by
## music_starter.gd from every scene whose MusicNode has rows in it.
##
## The playlist lives here, in the autoload, for one reason: a scene node is freed
## on every scene change, so a playlist kept in the scene would stop advancing as
## soon as the next scene loads - while the song itself keeps playing. From here
## on the rows keep coming in ANY scene, including scenes with no MusicNode.
##
##   SoundController.start_playlist(["battle", "hype"])           # once, 1 s fade
##   SoundController.start_playlist(["menu", "chill"], 2.0, true) # looping list
##
## The same list that is already running changes nothing (only the fade/loop/
## shuffle settings are refreshed), which is what keeps the music seamless when a
## scene is entered again (menu -> settings -> menu) or reloaded (Game Over ->
## Restart). A different list simply takes over: its first row fades in over the
## song that was playing - that is how the menu playlist becomes the game one.
func start_playlist(tracks: Array[String], fade_seconds: float = 1.0, loop_song: bool = false, shuffle: bool = false) -> void:
	# No rows: this scene has nothing to say about the music, leave it alone.
	if tracks.is_empty():
		return

	var key := "|".join(tracks)

	# The list that is already running: keep the song and the position, only take
	# the (possibly edited) settings of this node.
	if key == _playlist_key and _playlist_position >= 0:
		_playlist_fade = maxf(fade_seconds, 0.0)
		_playlist_loop = loop_song
		_playlist_shuffle = shuffle
		return

	# A new list takes the music over from its first row.
	_playlist_tracks.assign(tracks)
	_playlist_fade = maxf(fade_seconds, 0.0)
	_playlist_loop = loop_song
	_playlist_shuffle = shuffle
	_playlist_key = key

	var saved := recall_playlist(key)
	if saved.is_empty():
		_build_playlist_order()
		_playlist_position = 0
	else:
		# The same list played before: carry on where it was left, without
		# shuffling a fresh order.
		_playlist_order.assign(saved["order"])
		_playlist_position = saved["position"]

	_play_playlist_row()


## Builds a playing order for a new round: plain 0, 1, 2, ... or a shuffled one.
##
## A shuffled round does not begin with the song that just finished - to the ear
## that sounds like the shuffle is broken.
func _build_playlist_order() -> void:
	var last_played := _current_track

	_playlist_order.clear()
	for i in _playlist_tracks.size():
		_playlist_order.append(i)

	if not _playlist_shuffle:
		return

	_playlist_order.shuffle()
	if _playlist_tracks.size() > 1 and _playlist_tracks[_playlist_order[0]] == last_played:
		var swap_to := 1 + randi() % (_playlist_tracks.size() - 1)
		var first := _playlist_order[0]
		_playlist_order[0] = _playlist_order[swap_to]
		_playlist_order[swap_to] = first


## Plays the row _playlist_position points at.
##
## A one-row list with Loop Song on is played with the stream's own loop flag, so
## it repeats with no gap at all. A longer list must not loop a single song,
## because it would never end and the next row would never be reached.
##
## Saving the position here (instead of only when a round starts) keeps the memory
## correct when the scene is left right after a song changed.
func _play_playlist_row() -> void:
	remember_playlist(_playlist_key, _playlist_order, _playlist_position)
	var single_song := _playlist_tracks.size() == 1 and _playlist_loop
	play_music(_playlist_tracks[_playlist_order[_playlist_position]], _playlist_fade, single_song)


## Moves the playlist on when a song reaches its end. Runs for every finished
## song but only acts when the song that ended is the row the playlist waits for,
## so music started by hand is never cut short by the playlist.
func _advance_playlist(ended_track: String) -> void:
	# Not running a playlist, or somebody else changed the music? Leave it alone.
	if _playlist_position < 0 or _playlist_position >= _playlist_order.size():
		return
	if _playlist_tracks[_playlist_order[_playlist_position]] != ended_track:
		return

	# More rows left in this round: just move on.
	if _playlist_position + 1 < _playlist_order.size():
		_playlist_position += 1
		_play_playlist_row()
		return

	# Last row finished: start the list over, or stop for good.
	if not _playlist_loop:
		# Nothing plays now, so the next scene starts a new round (and shuffles).
		_playlist_position = -1
		forget_playlist(_playlist_key)
		return

	# Loop Song on: a new order (a new shuffle) and back to the first row.
	forget_playlist(_playlist_key)
	_build_playlist_order()
	_playlist_position = 0
	_play_playlist_row()
