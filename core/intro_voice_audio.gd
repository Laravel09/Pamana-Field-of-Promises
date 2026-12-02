extends Node
class_name IntroVoiceAudio
## PAMANA Shared Narrative Music & Ambient SFX Delegate for Intro Part 1 & Part 2
## Delegates 100% to centralized AudioManager (BGM, Ambience, SFX buses) with zero
## legacy procedural synthesis and zero double-attenuation. Text-only narrative (no VO).

var _current_cue: String = ""
var _owns_snapshot: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	stop_all()


func play_cue_music(cue_id: String, _target_gain: float = 0.22) -> void:
	if cue_id == _current_cue:
		return
	_current_cue = cue_id
	var am := _get_audio_manager()
	if not am:
		return
	if cue_id.is_empty():
		fade_music_out(0.55)
		return
	if cue_id == "silence_breeze":
		am.call("stop_music", 0.65)
		am.call("play_ambient", "silence_breeze", 0.65)
		return
	var mapped := cue_id
	match cue_id:
		"place_called_home": mapped = "a_place_called_home"
		"road_back": mapped = "the_road_back"
		"forgotten_home": mapped = "a_forgotten_home"
	am.call("play_music", mapped, 0.75)


func fade_music_out(duration: float = 0.55) -> void:
	_current_cue = ""
	var am := _get_audio_manager()
	if am:
		am.call("stop_music", duration)


func play_soft_footstep(surface: String = "gravel") -> void:
	var am := _get_audio_manager()
	if am and am.has_method("play_footstep"):
		am.call("play_footstep", surface)


func stop_all() -> void:
	_current_cue = ""
	var am := _get_audio_manager()
	if am:
		am.call("stop_music", 0.35)


func _get_audio_manager() -> Node:
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null("AudioManager") if ml else null
