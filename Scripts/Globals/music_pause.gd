extends Node
## Silences the music while the scene this node sits in is running.
##
## Add a plain Node to a scene, attach this script and leave both fields ticked:
## the music pauses when the scene starts and continues from exactly the same
## spot when the scene is left. No code in the scene, nothing to wire.
##
## It pauses "the music", because only one song plays at a time in the whole
## game. There is no playlist to name and no ID to match.
##
## ---------------------------------------------------------------------------
## WHEN TO USE THIS NODE, AND WHEN TO CALL THE FUNCTIONS
## ---------------------------------------------------------------------------
##
##   The scene should be silent for its whole lifetime (a cutscene, a pause menu
##   built as its own scene): use this node.
##
##   The music should go quiet for a moment inside the same scene (an overlay, a
##   music box, a button held down): call
##       SoundController.pause_music()
##       SoundController.resume_music()
##   because a node only knows "scene entered" and "scene left".
##
## Note: this uses a simple flag, not a counter, so overlapping pause nodes do
## not stack - put one per scene.

## Pause the music when this scene starts. Untick it to use the node only as a
## "resume the music when leaving" marker.
@export var pause_while_active: bool = true

## Resume the music when this scene is left. Untick it if the next scene should
## stay silent too (for example a pause scene leading into credits).
@export var resume_on_exit: bool = true


## The SoundController autoload already exists before any scene starts, so it can
## be called directly by name.
func _ready() -> void:
	if pause_while_active:
		SoundController.pause_music()


## Runs when the scene is unloaded, which happens before the next scene becomes
## active - so the next scene's music_starter sees a song that is already playing
## and leaves it alone instead of restarting it.
func _exit_tree() -> void:
	if resume_on_exit:
		SoundController.resume_music()