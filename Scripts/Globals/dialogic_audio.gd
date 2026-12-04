extends Node

## Autoload "DialogicAudio": the timeline-facing helpers for Dialogic's own audio.
##
## Dialogic's Audio event can only start a file or free the player of a channel
## (subsystem_audio.gd:106-124), so it cannot pause or fade smoothly. These methods
## fill that gap and are meant to be called from a timeline with the Call event:
##
##   do DialogicAudio.set_channel_paused("music", true)
##   do DialogicAudio.fade_channel("fading", -80, 3.0)
##
## Both work on the AudioStreamPlayer Dialogic created for the named channel and keep
## its playback position, so nothing restarts.
##
## ---------------------------------------------------------------------------
## CALL-EVENT TEMPLATE
## ---------------------------------------------------------------------------
##
##   do DialogicAudio.<function>("<channel>", <2nd argument>, <3rd argument>)
##
##   <channel>      - Dialogic audio channel name, always a String in quotes:
##                    "music", "fading", "sfx", ... This is the name the Audio
##                    event's channel was given, NOT a file path; the player
##                    Dialogic already created for that channel is looked up and
##                    reused, so its playback position is kept.
##   <2nd argument> - depends on the function (see the list below): usually the
##                    target volume in dB (0 = full, -80 = silent) or the number of
##                    seconds to fade.
##   <3rd argument> - only the fade functions that also take a time use it (seconds).
##
## stop_all_channels() is the one exception: it takes no channel name, its (single,
## optional) argument is the fade time in seconds.
##
## ---------------------------------------------------------------------------
## ALL FUNCTIONS (quick reference)
## ---------------------------------------------------------------------------
##
##   do DialogicAudio.set_channel_paused("channel", true)
##       Pause (true) or resume (false) the channel, keeping its playback position.
##
##   do DialogicAudio.fade_channel("channel", target_db, seconds)
##       Fade from the current volume to target_db over seconds
##       (-80 = silence, 0 = full volume).
##
##   do DialogicAudio.fade_in_channel("channel", target_db, seconds)
##       Drop to silence first, then fade up to target_db over seconds.
##
##   do DialogicAudio.stop_channel("channel")
##       Stop now and free the player, so the next play starts from the beginning.
##
##   do DialogicAudio.fade_out_channel("channel", seconds)
##       Fade out over seconds and free the player once it is silent.
##
##   DialogicAudio.is_channel_playing("channel")
##       Returns true/false (for a condition or a variable); changes no audio.
##
##   do DialogicAudio.stop_all_channels(seconds)
##       Stop every channel, fading them out over seconds (0 = immediate).
##
## Each public function below also carries its own Call-event example. Methods whose
## names start with "_" are internal helpers and are not called from a timeline.

## Channel -> the tween currently fading it, so a new fade replaces the old one
## instead of both writing to the same volume_db.
var _channel_fades := {}


## Pauses or resumes one channel, keeping its playback position. Only that channel
## is touched, so sound effects on other channels keep playing.
##
## Call event:
##   do DialogicAudio.set_channel_paused("<channel>", <paused>)
##   e.g. do DialogicAudio.set_channel_paused("music", true)
##   <channel> = channel name; <paused> = true pauses, false resumes.
func set_channel_paused(channel: String, paused: bool) -> void:
	var player := _channel_player(channel)
	if player == null:
		return
	player.stream_paused = paused


## Fades one channel to the given volume (in dB) over the given time. Use a very low
## target such as -80 for silence, or 0 to bring it back up. The amplitude curve is
## the same linear one Dialogic uses for its own fades.
##
## Call event:
##   do DialogicAudio.fade_channel("<channel>", <target_volume_db>, <seconds>)
##   e.g. do DialogicAudio.fade_channel("fading", -100, 4)
##   <channel> = channel name; <target_volume_db> = dB to reach (-80 = silent,
##   0 = full); <seconds> = fade duration.
func fade_channel(channel: String, target_volume_db: float, seconds: float) -> void:
	var player := _channel_player(channel)
	if player == null:
		return
	_kill_fade(channel)
	var tween := create_tween()
	tween.tween_method(
		_apply_volume.bind(player),
		db_to_linear(player.volume_db),
		db_to_linear(target_volume_db),
		maxf(seconds, 0.001))
	_channel_fades[channel] = tween


## Fades one channel up from silence to the given volume (in dB) over the given time:
## the fade-in counterpart of fade_channel(). The channel is dropped to silence first,
## so the whole ramp is heard instead of only the tail from its current volume.
##
## Call event:
##   do DialogicAudio.fade_in_channel("<channel>", <target_volume_db>, <seconds>)
##   e.g. do DialogicAudio.fade_in_channel("music", 0, 3)
##   <channel> = channel name; <target_volume_db> = dB to reach; <seconds> = duration
##   of the fade-in.
func fade_in_channel(channel: String, target_volume_db: float, seconds: float) -> void:
	var player := _channel_player(channel)
	if player == null:
		return
	_kill_fade(channel)
	_apply_volume(0.0, player)
	var tween := create_tween()
	tween.tween_method(
		_apply_volume.bind(player),
		0.0,
		db_to_linear(target_volume_db),
		maxf(seconds, 0.001))
	_channel_fades[channel] = tween


## Stops a channel immediately: its player is freed, so a later play starts from the
## beginning. This goes through Dialogic's own stop (subsystem_audio.gd:106-124), so
## its bookkeeping stays correct.
##
## Call event:
##   do DialogicAudio.stop_channel("<channel>")
##   e.g. do DialogicAudio.stop_channel("music")
##   <channel> = channel name; there are no other arguments.
func stop_channel(channel: String) -> void:
	_kill_fade(channel)
	var audio: Variant = _audio_subsystem()
	if audio != null:
		audio.call("update_audio", channel, "", {"fade_length": 0.0})


## Fades a channel out over the given time and frees its player once it is silent -
## the same path Dialogic's own fade uses, so nothing keeps running inaudibly.
##
## Call event:
##   do DialogicAudio.fade_out_channel("<channel>", <seconds>)
##   e.g. do DialogicAudio.fade_out_channel("music", 2.5)
##   <channel> = channel name; <seconds> = fade-out duration.
func fade_out_channel(channel: String, seconds: float) -> void:
	_kill_fade(channel)
	var audio: Variant = _audio_subsystem()
	if audio != null:
		audio.call("update_audio", channel, "", {"fade_length": maxf(seconds, 0.0)})


## Whether the given channel is playing right now. Returns a bool, so it is meant for
## a condition or a variable, not as a `do` action on its own.
##
## Call event:
##   DialogicAudio.is_channel_playing("<channel>")
##   e.g. DialogicAudio.is_channel_playing("music")
##   <channel> = channel name; there are no other arguments.
func is_channel_playing(channel: String) -> bool:
	var audio: Variant = _audio_subsystem()
	if audio == null:
		return false
	return bool(audio.call("is_channel_playing", channel))


## Stops every Dialogic channel, optionally fading them out first.
##
## Call event (no channel argument - its first argument is the fade time):
##   do DialogicAudio.stop_all_channels(<seconds>)
##   e.g. do DialogicAudio.stop_all_channels(2.0)
##   <seconds> = fade-out duration; omit it (or pass 0) to stop immediately.
func stop_all_channels(seconds: float = 0.0) -> void:
	var audio: Variant = _audio_subsystem()
	if audio != null:
		audio.call("stop_all_channels", seconds)


## A fade still running for this channel would keep writing volume_db to a player that
## is about to be freed, so it is dropped first.
func _kill_fade(channel: String) -> void:
	var previous: Variant = _channel_fades.get(channel)
	if previous is Tween and previous.is_valid():
		previous.kill()
	_channel_fades.erase(channel)


## The Audio subsystem of the Dialogic autoload, or null when it is missing.
func _audio_subsystem() -> Variant:
	var dialogic := get_node_or_null("/root/Dialogic")
	if dialogic == null:
		return null
	return dialogic.get("Audio")


## The AudioStreamPlayer Dialogic is using for the given channel, or null when that
## channel is not playing right now.
func _channel_player(channel: String) -> AudioStreamPlayer:
	var audio: Variant = _audio_subsystem()
	if audio == null:
		return null
	var channels: Dictionary = audio.get("current_audio_channels")
	var player: Variant = channels.get(channel)
	if player is AudioStreamPlayer and is_instance_valid(player):
		return player
	return null


## Tween callback: Dialogic's own fades convert the linear value back to decibel too.
func _apply_volume(value: float, player: AudioStreamPlayer) -> void:
	if is_instance_valid(player):
		player.volume_db = linear_to_db(value)
