extends CanvasLayer
class_name IntroPart2CutsceneDirector
## PAMANA: Fields of Promise — Intro Part 2 ("Arrival at Elias's Farm" / CS_INTRO_02, V2.3)
## Continuous real-time in-engine Godot cinematic on MAP 01A (Family Farm) across five
## seamlessly connected subscenes (~01:45 total) with 2.65s Heritage Serif overlay titles:
##   01 The Final Steps            (20 s)
##   02 The Unexpected Sight       (20 s)
##   03 Calling for Elias          (25 s)
##   04 Something Isn't Right      (20 s)
##   05 Beginning the Investigation (20 s)
##
## Entry contract:
##   - Armed synchronously inside Map 01A _ready() behind LoadingTransition so HUD/controls never flash.
##   - Stages ONLY the selected MC (PAM-MC-MALE or PAM-MC-FEMALE); NO Elias or Aling Rosa NPC.
##   - Hides HUD, beacons & world markers; pauses ordinary clock & NPC schedules.
## Exit contract (identical for normal completion and skip):
##   - MC settled at verified safe exterior anchor Vector2(598, 346) facing "up" (never opens door).
##   - Camera, HUD, input, markers, audio ("the_silent_farm"), and exact world clock restored.
##   - Marks CS_INTRO_02 played idempotently and activates SQ 1.1 ("A Home Left Behind") with 0/3 clues.

signal cutscene_started(scene_id: String)
signal cutscene_beat_changed(scene_id: String, beat_index: int, total_beats: int)
signal cutscene_finished(scene_id: String, skipped: bool)

const SCENE_ID := "CS_INTRO_02"
const VIEW_W := 640.0
const VIEW_H := 360.0
const TOP_BAR_H := 24.0

# Verified collision-free Map 01A coordinates (audited directly against map01a_family_farm.tscn)
const NORTH_ENTRY_POS := Vector2(368.0, 44.0)
const WAYPOINT_ARCH_SOUTH := Vector2(362.0, 152.0)
const WAYPOINT_OVERLOOK := Vector2(362.0, 232.0)
const WAYPOINT_COURTYARD := Vector2(382.0, 344.0)
const SAFE_EXTERIOR_ANCHOR := Vector2(598.0, 346.0)

# Real live Map 01A neglected landmark camera reveal anchors
const CAM_FENCE_FOCUS := Vector2(452.0, 134.0)
const CAM_NEGLECTED_SHED := Vector2(236.0, 368.0)
const CAM_PORCH_WATERING_CAN := Vector2(672.0, 304.0)
const CAM_OVERGROWN_PLOTS := Vector2(468.0, 424.0)
const CAM_EMPTY_ENTRANCE := Vector2(598.0, 294.0)

# Latest approved V3.0 Category 5 Dialogue & Narration UI assets (matching PamanaDialogueBox 1:1)
const D_DIR := "res://art/dialogue_ui/"
const D_FRAME := D_DIR + "dialogue_frame.png"
const D_BACKING := D_DIR + "dialogue_reading_backing.png"
const D_NARRATION := D_DIR + "dialogue_narration_panel.png"
const D_NAMEPLATE := D_DIR + "dialogue_nameplate.png"
const D_PORTRAIT_FRAME := D_DIR + "dialogue_portrait_frame.png"
const D_CONTINUE := D_DIR + "dialogue_continue_icon.png"

const FONT_REGULAR_PATH := "res://art/fonts/heritage_serif_regular.ttf"
const FONT_BOLD_PATH := "res://art/fonts/heritage_serif_bold.ttf"
const FONT_ITALIC_PATH := "res://art/fonts/heritage_serif_italic.ttf"
const FONT_PESO_FALLBACK_PATH := "res://art/fonts/heritage_serif_peso_fallback.ttf"

const COL_WALNUT := Color("#2b180c")
const COL_SEPIA_HINT := Color("#734d2a")
const COL_CREAM := Color("#fbf3df")
const COL_GOLD := Color("#ffe68a")
const COL_NARR_HINT := Color("#d4c59e")
const COL_OUTLINE := Color("#121e14")

var _world: Node2D = null
var _player: MapExplorerPlayer = null
var _hud: Map01AHud = null
var _on_state_refresh: Callable = Callable()

var _voice_audio: IntroVoiceAudio
var _active: bool = false
var _finishing: bool = false
var _committed: bool = false
var _waiting_for_loading: bool = false
var _hud_was_visible: bool = true
var _cam_snapshot: Dictionary = {}
var _cam_tween: Tween = null
var _cam_follow_player: bool = false
var _active_tweens: Array[Tween] = []
var _fade_tween: Tween = null
var _title_tween: Tween = null
var _hidden_npcs: Array[Dictionary] = []

var _beats: Array[Dictionary] = []
var _beat_idx: int = -1
var _last_subscene_title: String = ""
var _full_text: String = ""
var _shown_chars: float = 0.0
var _is_typing: bool = false
var _auto_advance: bool = true
var _auto_wait: float = 0.0
var _current_beat_hold: float = 4.0
var _bob_t: float = 0.0

# Smooth eased path-walking state (Idle -> Start -> Walk -> Slow -> Idle)
var _player_walking: bool = false
var _walk_segments: Array[Dictionary] = []
var _walk_seg_idx: int = 0
var _walk_seg_elapsed: float = 0.0
var _walk_on_done: Callable = Callable()
var _last_step_frame: int = -1

# Fonts & UI nodes
var _font_regular: Font = null
var _font_bold: Font = null
var _font_italic: Font = null
var _root: Control
var _fade_rect: ColorRect
var _top_bar: ColorRect
var _era_lbl: Label
var _step_lbl: Label
var _auto_btn: Button
var _skip_btn: Button

var _title_overlay: Control
var _title_kicker_lbl: Label
var _title_main_lbl: Label

var _narrator_dock: Control
var _narrator_text_lbl: Label
var _narrator_hint_lbl: Label
var _narrator_cont_icon: TextureRect

var _dlg_dock: Control
var _dlg_speaker_tab: PanelContainer
var _dlg_speaker_lbl: Label
var _dlg_portrait_frame: PanelContainer
var _dlg_portrait_rect: TextureRect
var _dlg_text_lbl: Label
var _dlg_hint_lbl: Label
var _dlg_cont_icon: TextureRect


func _ready() -> void:
	layer = 44
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_load_heritage_fonts()
	_voice_audio = IntroVoiceAudio.new()
	_voice_audio.name = "IntroPart2VoiceAudio"
	add_child(_voice_audio)
	_build_ui()


func _load_heritage_fonts() -> void:
	var peso_fb := FontFile.new()
	if peso_fb.load_dynamic_font(FONT_PESO_FALLBACK_PATH) != OK:
		peso_fb = null
	_font_regular = _load_font_with_fallback(FONT_REGULAR_PATH, peso_fb)
	_font_bold = _load_font_with_fallback(FONT_BOLD_PATH, peso_fb)
	_font_italic = _load_font_with_fallback(FONT_ITALIC_PATH, peso_fb)


func _load_font_with_fallback(path: String, fallback: Font) -> Font:
	var f := FontFile.new()
	if f.load_dynamic_font(path) == OK:
		if fallback != null:
			f.fallbacks = [fallback]
		return f
	return ThemeDB.fallback_font


func _exit_tree() -> void:
	_disconnect_loading_signal()
	_kill_active_tweens()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	if _title_tween and _title_tween.is_valid():
		_title_tween.kill()
	_restore_hidden_npcs()
	if _voice_audio and is_instance_valid(_voice_audio):
		_voice_audio.stop_all()
	if _active and TimeManager:
		TimeManager.remove_pause_reason("cutscene_" + SCENE_ID)
	_active = false


func bind_world(world: Node2D, player: MapExplorerPlayer, hud: Map01AHud, refresh_cb: Callable = Callable()) -> void:
	_world = world
	_player = player
	_hud = hud
	_on_state_refresh = refresh_cb


func is_playing() -> bool:
	return _active


func get_beat_count() -> int:
	return _beats.size()


func get_current_beat_index() -> int:
	return _beat_idx


func get_all_voice_paths() -> Array[String]:
	var out: Array[String] = []
	for b: Dictionary in _beats:
		var vp := str(b.get("voice", ""))
		if not vp.is_empty():
			out.append(vp)
	return out


func can_play() -> bool:
	if _active or _committed:
		return false
	if not _player or not is_instance_valid(_player):
		return false
	if GameStateManager.has_played_cutscene(SCENE_ID):
		return false
	if not GameStateManager.is_intro_part2_pending():
		return false
	return true


func request_play(force: bool = false) -> bool:
	if _active:
		return false
	if not force and not can_play():
		return false
	if not _player or not is_instance_valid(_player):
		return false

	_active = true
	_finishing = false
	_committed = false
	_waiting_for_loading = false
	_beat_idx = -1
	_last_subscene_title = ""
	_auto_advance = true
	_auto_wait = 0.0
	_player_walking = false
	_walk_segments.clear()
	_last_step_frame = -1

	# Claim exclusive cinematic pause token & snapshot live gameplay state
	if TimeManager:
		TimeManager.add_pause_reason("cutscene_" + SCENE_ID)
	_player.set_physics_process(false)
	_player.velocity = Vector2.ZERO
	_snapshot_camera()

	if _hud and is_instance_valid(_hud):
		_hud_was_visible = _hud.visible
		_hud.visible = false

	# Stage ONLY the selected MC at verified northern approach (hide all other NPCs during quiet arrival!)
	_hide_world_npcs()
	_player.global_position = NORTH_ENTRY_POS
	_set_player_anim("idle", "down", 1.0)
	_set_camera_world_target(NORTH_ENTRY_POS, 0.0)

	if _on_state_refresh.is_valid():
		_on_state_refresh.call()

	var mc_id := GameStateManager.get_mc_char_id()
	var mc_name := GameStateManager.mc_name.strip_edges()
	if mc_name.is_empty():
		mc_name = "Lia" if GameStateManager.mc_gender == "female" else "Marco"
	CharacterLibrary.preload_characters([mc_id])

	# V2.3 Five Continuous Real-Time Subscenes (~01:45 total)
	_beats = [
		# ── SUBSCENE 01 (00:00–00:20 / 20s): THE FINAL STEPS ──
		{
			"subscene_kicker": "SUBSCENE 01  •  ARRIVAL AT ELIAS'S FARM",
			"subscene_title": "The Final Steps",
			"era": "01 • THE FINAL STEPS",
			"mode": "narrator",
			"speaker": "Narrator",
			"music": "the_road_back_reprise",
			"ambient": "farm_countryside",
			"action": "walk_north_approach",
			"hold": 5.5,
			"text": "At last, the journey brought the protagonist to the place Elias had spoken about so many times.",
		},
		# ── SUBSCENE 02 (00:20–00:40 / 20s): THE UNEXPECTED SIGHT ──
		{
			"subscene_kicker": "SUBSCENE 02  •  ARRIVAL AT ELIAS'S FARM",
			"subscene_title": "The Unexpected Sight",
			"era": "02 • THE UNEXPECTED SIGHT",
			"mode": "narrator",
			"speaker": "Narrator",
			"music": "a_forgotten_home",
			"ambient": "farm_countryside",
			"action": "pan_neglected_farm",
			"hold": 7.0,
			"text": "But the farm was nothing like the place Elias had described.",
		},
		{
			"era": "02 • THE UNEXPECTED SIGHT",
			"mode": "dialogue",
			"speaker": mc_name,
			"char_id": mc_id,
			"emotion": "surprised",
			"action": "focus_mc_overlook",
			"hold": 4.2,
			"text": "\"Is this really Kuya's farm?\"",
		},
		# ── SUBSCENE 03 (00:40–01:05 / 25s): CALLING FOR ELIAS (No narration!) ──
		{
			"subscene_kicker": "SUBSCENE 03  •  ARRIVAL AT ELIAS'S FARM",
			"subscene_title": "Calling for Elias",
			"era": "03 • CALLING FOR ELIAS",
			"mode": "dialogue",
			"speaker": mc_name,
			"char_id": mc_id,
			"emotion": "concerned",
			"music": "silence_breeze",
			"ambient": "farm_countryside",
			"action": "walk_to_porch_and_call",
			"hold": 4.5,
			"text": "\"Kuya Elias? I'm here!\"",
		},
		{
			"era": "03 • CALLING FOR ELIAS",
			"mode": "dialogue",
			"speaker": mc_name,
			"char_id": mc_id,
			"emotion": "sad",
			"music": "silence_breeze",
			"ambient": "farm_countryside",
			"action": "look_and_call_again",
			"hold": 5.5,
			"text": "\"Kuya? Are you home?\"",
		},
		# ── SUBSCENE 04 (01:05–01:25 / 20s): SOMETHING ISN'T RIGHT ──
		{
			"subscene_kicker": "SUBSCENE 04  •  ARRIVAL AT ELIAS'S FARM",
			"subscene_title": "Something Isn't Right",
			"era": "04 • SOMETHING ISN'T RIGHT",
			"mode": "narrator",
			"speaker": "Narrator",
			"music": "where_are_you_kuya",
			"ambient": "farm_countryside",
			"action": "pan_abandoned_structures",
			"hold": 6.2,
			"text": "The dream of a place they could call home had been replaced by an unsettling silence.",
		},
		{
			"era": "04 • SOMETHING ISN'T RIGHT",
			"mode": "dialogue",
			"speaker": mc_name,
			"char_id": mc_id,
			"emotion": "serious",
			"action": "focus_mc_porch_turn",
			"hold": 4.8,
			"text": "\"What happened here? This isn't how you described the farm, Kuya.\"",
		},
		# ── SUBSCENE 05 (01:25–01:45 / 20s): BEGINNING THE INVESTIGATION (No narration!) ──
		{
			"subscene_kicker": "SUBSCENE 05  •  ARRIVAL AT ELIAS'S FARM",
			"subscene_title": "Beginning the Investigation",
			"era": "05 • BEGINNING THE INVESTIGATION",
			"mode": "dialogue",
			"speaker": mc_name,
			"char_id": mc_id,
			"emotion": "determined",
			"music": "the_silent_farm",
			"ambient": "farm_countryside",
			"action": "blend_camera_home",
			"hold": 5.2,
			"text": "\"Maybe there's something inside that can tell me where you are.\"",
		},
	]

	_update_auto_button()
	visible = true

	# If LoadingTransition is currently covering the screen, stay poised at black and
	# begin Beat 0 + opening fade cleanly the exact instant the loading screen finishes!
	var lt := get_node_or_null("/root/LoadingTransition")
	if lt and lt.has_method("is_featured_active") and bool(lt.call("is_featured_active")):
		_waiting_for_loading = true
		_fade_rect.visible = true
		_fade_rect.modulate.a = 1.0
		_narrator_dock.visible = false
		_dlg_dock.visible = false
		if lt.has_signal("featured_transition_finished"):
			if not lt.featured_transition_finished.is_connected(_on_loading_finished):
				lt.featured_transition_finished.connect(_on_loading_finished, CONNECT_ONE_SHOT)
		cutscene_started.emit(SCENE_ID)
		return true

	cutscene_started.emit(SCENE_ID)
	_begin_live_sequence()
	return true


func _on_loading_finished(_scene_path: String) -> void:
	if not _active or not _waiting_for_loading:
		return
	_waiting_for_loading = false
	_begin_live_sequence()


func _disconnect_loading_signal() -> void:
	var lt := get_node_or_null("/root/LoadingTransition")
	if lt and lt.has_signal("featured_transition_finished"):
		if lt.featured_transition_finished.is_connected(_on_loading_finished):
			lt.featured_transition_finished.disconnect(_on_loading_finished)


func _begin_live_sequence() -> void:
	_step_to(0)
	# Dedicated fade tween so beat choreography (_kill_active_tweens) NEVER traps the screen in black
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	if not PamanaUITheme._is_reduced_motion():
		_fade_rect.visible = true
		_fade_rect.modulate.a = 1.0
		_fade_tween = create_tween()
		_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fade_tween.tween_property(_fade_rect, "modulate:a", 0.0, 0.70).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_fade_tween.tween_callback(func():
			if _fade_rect and is_instance_valid(_fade_rect):
				_fade_rect.visible = false
		)
	else:
		_fade_rect.modulate.a = 0.0
		_fade_rect.visible = false


func set_beat_for_preview(idx: int) -> void:
	if not _active:
		request_play(true)
	_waiting_for_loading = false
	_disconnect_loading_signal()
	_kill_active_tweens()
	_stop_path_walk(false)
	_fade_rect.visible = false
	_fade_rect.modulate.a = 0.0
	var clamped := clampi(idx, 0, maxi(0, _beats.size() - 1))
	if clamped >= 3 and _player:
		_player.global_position = SAFE_EXTERIOR_ANCHOR
		_set_player_anim("idle", "up", 1.0)
	elif _player:
		_player.global_position = WAYPOINT_OVERLOOK
		_set_player_anim("idle", "right", 1.0)
	_step_to(clamped, true)
	_complete_typing_immediately()


func advance_step() -> void:
	if not _active or _finishing or _waiting_for_loading:
		return
	if _is_typing:
		_complete_typing_immediately()
		return
	PamanaUITheme.play_sfx("click")
	if _beat_idx + 1 >= _beats.size():
		finish(false)
	else:
		_step_to(_beat_idx + 1)


func trigger_skip() -> void:
	if not _active or _finishing:
		return
	PamanaUITheme.play_sfx("click")
	finish(true)


func finish(skipped: bool) -> void:
	if not _active or _finishing:
		return
	_finishing = true
	_active = false
	_waiting_for_loading = false
	_disconnect_loading_signal()
	_is_typing = false
	_stop_path_walk(false)
	_kill_active_tweens()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	if _title_tween and _title_tween.is_valid():
		_title_tween.kill()

	# Smoothly transition audio into The Silent Farm gameplay ambience (never abrupt stop)
	var am := get_node_or_null("/root/AudioManager")
	if am:
		if am.has_method("set_dialogue_ducked"):
			am.call("set_dialogue_ducked", false)
		if am.has_method("sync_area_audio"):
			am.call("sync_area_audio", "map01a_farm", false)

	# Converge normal end and skip onto the EXACT same safe exterior porch anchor
	_restore_hidden_npcs()
	if _player and is_instance_valid(_player):
		_player.global_position = SAFE_EXTERIOR_ANCHOR
		_player.velocity = Vector2.ZERO
		_set_player_anim("idle", "up", 1.0)
		_restore_camera()
		_player.set_physics_process(true)

	visible = false
	_fade_rect.visible = false
	if _title_overlay:
		_title_overlay.visible = false

	# Idempotent persistence & SQ 1.1 activation (zero clue flags credited!)
	if not _committed:
		_committed = true
		GameStateManager.mark_cutscene_played(SCENE_ID)
		GameStateManager.set_intro_part2_pending(false)
		var cc := get_node_or_null("/root/CinematicCoordinator")
		if cc != null:
			if "completed_scenes" in cc:
				cc.completed_scenes[SCENE_ID] = true
			if cc.has_method("clear_pending_scene"):
				cc.call("clear_pending_scene", SCENE_ID)
		if GameStateManager.has_method("set_last_exterior_return"):
			GameStateManager.call("set_last_exterior_return", SAFE_EXTERIOR_ANCHOR, "up")
		if not QuestManager.completed_subquests.has("1.1"):
			QuestManager.activate_subquest("1.1")
		GameStateManager.save_game(false, _player)

	if TimeManager:
		TimeManager.remove_pause_reason("cutscene_" + SCENE_ID)

	if _hud and is_instance_valid(_hud):
		_hud.visible = _hud_was_visible
		_hud.refresh()
		_hud.show_toast("Subquest 1.1 Active: Enter Elias's farmhouse [E] to search for clues.")

	if _on_state_refresh.is_valid():
		_on_state_refresh.call()

	_finishing = false
	cutscene_finished.emit(SCENE_ID, skipped)


func _step_to(idx: int, instant_camera: bool = false) -> void:
	_beat_idx = idx
	if _beat_idx < 0 or _beat_idx >= _beats.size():
		finish(false)
		return

	var b: Dictionary = _beats[_beat_idx]
	_era_lbl.text = str(b.get("era", ""))
	_step_lbl.text = "%d / %d" % [_beat_idx + 1, _beats.size()]
	_current_beat_hold = float(b.get("hold", 4.2))

	if b.has("ambient"):
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_ambient"):
			am.call("play_ambient", str(b["ambient"]), 0.75)
	if b.has("music") and _voice_audio:
		var cue := str(b["music"])
		_voice_audio.play_cue_music(cue, 0.20)

	# V2.3 Subscene 2.65s overlay title over live scene (no black screen!)
	var sub_title := str(b.get("subscene_title", ""))
	if not sub_title.is_empty() and (sub_title != _last_subscene_title or instant_camera):
		_last_subscene_title = sub_title
		_show_subscene_title(str(b.get("subscene_kicker", "")), sub_title, instant_camera)
	elif instant_camera and _title_overlay:
		if _title_tween and _title_tween.is_valid():
			_title_tween.kill()
		_title_overlay.visible = false

	_run_beat_choreography(str(b.get("action", "")), instant_camera)

	var is_narrator := (str(b.get("mode", "narrator")) == "narrator")
	_narrator_dock.visible = is_narrator
	_dlg_dock.visible = not is_narrator

	_full_text = str(b.get("text", ""))
	if is_narrator:
		_narrator_text_lbl.text = _full_text
	else:
		_dlg_speaker_lbl.text = str(b.get("speaker", ""))
		_dlg_speaker_tab.size = Vector2.ZERO # Re-fit width cleanly to speaker name
		_dlg_text_lbl.text = _full_text
		var ptex := CharacterLibrary.get_portrait(str(b.get("char_id", "")), str(b.get("emotion", "neutral")))
		if ptex:
			_dlg_portrait_rect.texture = ptex
			_dlg_portrait_frame.visible = true
			_dlg_speaker_tab.position = Vector2(166, 223)
		else:
			_dlg_portrait_rect.texture = null
			_dlg_portrait_frame.visible = false
			_dlg_speaker_tab.position = Vector2(78, 223)

	var cps := _get_cps()
	if cps >= 1000.0 or PamanaUITheme._is_reduced_motion() or _full_text.is_empty():
		_is_typing = false
		_active_text_label().visible_characters = -1
	else:
		_is_typing = true
		_shown_chars = 0.0
		_active_text_label().visible_characters = 0

	_auto_wait = 0.0
	_update_hints()
	cutscene_beat_changed.emit(SCENE_ID, _beat_idx, _beats.size())


func _show_subscene_title(kicker: String, title_txt: String, immediate: bool = false) -> void:
	if not _title_overlay:
		return
	if _title_tween and _title_tween.is_valid():
		_title_tween.kill()
	_title_kicker_lbl.text = kicker if not kicker.is_empty() else "ARRIVAL AT ELIAS'S FARM"
	_title_main_lbl.text = title_txt
	_title_overlay.visible = true
	if immediate or PamanaUITheme._is_reduced_motion():
		_title_overlay.modulate.a = 1.0
		if not immediate:
			_title_tween = create_tween()
			_title_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_title_tween.tween_interval(2.4)
			_title_tween.tween_callback(func():
				if _title_overlay and is_instance_valid(_title_overlay):
					_title_overlay.visible = false
			)
		return
	_title_overlay.modulate.a = 0.0
	_title_tween = create_tween()
	_title_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_title_tween.tween_property(_title_overlay, "modulate:a", 1.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_title_tween.tween_interval(1.75)
	_title_tween.tween_property(_title_overlay, "modulate:a", 0.0, 0.50).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_title_tween.tween_callback(func():
		if _title_overlay and is_instance_valid(_title_overlay):
			_title_overlay.visible = false
	)


func _run_beat_choreography(action_id: String, instant: bool) -> void:
	_kill_active_tweens()
	_stop_path_walk(false)
	if not _player or not is_instance_valid(_player):
		return

	var reduced := instant or PamanaUITheme._is_reduced_motion()
	var base_zoom: Vector2 = _cam_snapshot.get("zoom", Vector2(1.15, 1.15)) as Vector2

	match action_id:
		"walk_north_approach":
			# Subscene 01: Idle -> Start -> Walk -> Slow -> Idle down northern path
			_player.global_position = NORTH_ENTRY_POS
			if reduced:
				_player.global_position = WAYPOINT_OVERLOOK
				_set_player_anim("idle", "down", 1.0)
				_set_camera_world_target(WAYPOINT_OVERLOOK, 0.0, base_zoom)
			else:
				_set_camera_world_target(_player.global_position, 0.0, base_zoom)
				_cam_follow_player = true
				_start_path_walk([
					{"from": NORTH_ENTRY_POS, "to": WAYPOINT_ARCH_SOUTH, "dir": "down", "dur": 2.4, "ease_in": true, "ease_out": false},
					{"from": WAYPOINT_ARCH_SOUTH, "to": WAYPOINT_OVERLOOK, "dir": "down", "dur": 2.2, "ease_in": false, "ease_out": true},
				], func():
					_cam_follow_player = false
					_set_player_anim("idle", "right", 1.0)
				)
		"pan_neglected_farm":
			# Subscene 02: Turn right first, then smoothly pan fence -> plots -> farmhouse with unified camera tween
			_player.global_position = WAYPOINT_OVERLOOK
			_set_player_anim("idle", "right", 1.0)
			if reduced:
				_set_camera_world_target(CAM_EMPTY_ENTRANCE, 0.0, base_zoom * 0.96)
			else:
				_cam_follow_player = false
				_kill_cam_tween()
				var cam := _player.cam
				if cam:
					var z_wide := base_zoom * 0.96
					var p_fence := _clamp_camera_target(CAM_FENCE_FOCUS, z_wide)
					var p_plots := _clamp_camera_target(CAM_OVERGROWN_PLOTS, z_wide)
					var p_house := _clamp_camera_target(CAM_EMPTY_ENTRANCE, z_wide)
					_cam_tween = create_tween()
					_cam_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
					_cam_tween.tween_interval(0.45)
					_cam_tween.tween_property(cam, "zoom", z_wide, 1.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
					_cam_tween.parallel().tween_property(cam, "global_position", p_fence, 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
					_cam_tween.tween_interval(0.55)
					_cam_tween.tween_property(cam, "global_position", p_plots, 2.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
					_cam_tween.tween_interval(0.50)
					_cam_tween.tween_property(cam, "global_position", p_house, 2.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		"focus_mc_overlook":
			_player.global_position = WAYPOINT_OVERLOOK
			_set_player_anim("idle", "right", 1.0)
			_set_camera_world_target(WAYPOINT_OVERLOOK + Vector2(28.0, 10.0), 0.0 if reduced else 1.25, base_zoom * 1.04)
		"walk_to_porch_and_call":
			# Subscene 03: Walk smoothly to porch, stop & settle into idle facing door before calling
			if reduced:
				_player.global_position = SAFE_EXTERIOR_ANCHOR
				_set_player_anim("idle", "up", 1.0)
				_set_camera_world_target(SAFE_EXTERIOR_ANCHOR + Vector2(0.0, -24.0), 0.0, base_zoom)
			else:
				_tween_cam_zoom(base_zoom, 0.95)
				_cam_follow_player = true
				_start_path_walk([
					{"from": WAYPOINT_OVERLOOK, "to": WAYPOINT_COURTYARD, "dir": "down", "dur": 1.8, "ease_in": true, "ease_out": false},
					{"from": WAYPOINT_COURTYARD, "to": SAFE_EXTERIOR_ANCHOR, "dir": "right", "dur": 2.9, "ease_in": false, "ease_out": true},
				], func():
					_cam_follow_player = false
					_set_player_anim("idle", "up", 1.0)
					_set_camera_world_target(SAFE_EXTERIOR_ANCHOR + Vector2(0.0, -24.0), 0.95, base_zoom)
				)
		"look_and_call_again":
			# Subscene 03 part 2: Attentive turns left/right observing yard, then face door & hold silence
			_player.global_position = SAFE_EXTERIOR_ANCHOR
			if reduced:
				_set_player_anim("idle", "up", 1.0)
				_set_camera_world_target(CAM_EMPTY_ENTRANCE, 0.0, base_zoom)
			else:
				_set_player_anim("idle", "left", 1.0)
				var tw := _track_tween(create_tween())
				tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_interval(1.1)
				tw.tween_callback(func(): _set_player_anim("idle", "right", 1.0))
				tw.tween_interval(1.1)
				tw.tween_callback(func():
					_set_player_anim("idle", "up", 1.0)
					_set_camera_world_target(CAM_EMPTY_ENTRANCE, 1.4, base_zoom)
				)
		"pan_abandoned_structures":
			# Subscene 04: Distinct restrained pan toward neglected toolshed & dry watering can (unified smooth camera)
			_player.global_position = SAFE_EXTERIOR_ANCHOR
			_set_player_anim("idle", "left", 1.0)
			if reduced:
				_set_camera_world_target(CAM_PORCH_WATERING_CAN, 0.0, base_zoom)
			else:
				_cam_follow_player = false
				_kill_cam_tween()
				var cam := _player.cam
				if cam:
					var p_shed := _clamp_camera_target(CAM_NEGLECTED_SHED, cam.zoom)
					var p_can := _clamp_camera_target(CAM_PORCH_WATERING_CAN, cam.zoom)
					_cam_tween = create_tween()
					_cam_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
					_cam_tween.tween_interval(0.45)
					_cam_tween.tween_property(cam, "global_position", p_shed, 2.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
					_cam_tween.tween_interval(0.70)
					_cam_tween.tween_property(cam, "global_position", p_can, 2.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		"focus_mc_porch_turn":
			_player.global_position = SAFE_EXTERIOR_ANCHOR
			_set_player_anim("idle", "down", 1.0)
			_set_camera_world_target(SAFE_EXTERIOR_ANCHOR + Vector2(0.0, -14.0), 0.0 if reduced else 1.05, base_zoom * 1.04)
			if not reduced:
				var tw := _track_tween(create_tween())
				tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
				tw.tween_interval(2.4)
				tw.tween_callback(func(): _set_player_anim("idle", "up", 1.0))
		"blend_camera_home":
			# Subscene 05: Focused turn toward door & smooth ease to exact normal gameplay camera & zoom
			_player.global_position = SAFE_EXTERIOR_ANCHOR
			_set_player_anim("idle", "up", 1.0)
			_set_camera_world_target(SAFE_EXTERIOR_ANCHOR, 0.0 if reduced else 1.4, base_zoom)


func _start_path_walk(segments: Array[Dictionary], on_done: Callable) -> void:
	_walk_segments = segments
	_walk_seg_idx = 0
	_walk_seg_elapsed = 0.0
	_walk_on_done = on_done
	_last_step_frame = -1
	_player_walking = not _walk_segments.is_empty()
	if _player_walking:
		var seg := _walk_segments[0]
		_set_player_anim("walk", str(seg.get("dir", "down")), 0.72)


func _stop_path_walk(fire_done: bool = false) -> void:
	_player_walking = false
	_walk_segments.clear()
	_walk_seg_idx = 0
	_walk_seg_elapsed = 0.0
	_last_step_frame = -1
	var cb := _walk_on_done
	_walk_on_done = Callable()
	if fire_done and cb.is_valid():
		cb.call()


func _step_smooth_walk(delta: float) -> void:
	if not _player_walking or _walk_seg_idx >= _walk_segments.size() or not _player or not is_instance_valid(_player):
		return
	var seg: Dictionary = _walk_segments[_walk_seg_idx]
	var p0: Vector2 = seg["from"] as Vector2
	var p1: Vector2 = seg["to"] as Vector2
	var dur := maxf(0.1, float(seg.get("dur", 1.5)))
	var do_in := bool(seg.get("ease_in", false))
	var do_out := bool(seg.get("ease_out", false))

	_walk_seg_elapsed += delta
	var t := clampf(_walk_seg_elapsed / dur, 0.0, 1.0)
	var u := t
	var ease_deriv := 1.0
	if do_in and do_out:
		u = t * t * (3.0 - 2.0 * t)
		ease_deriv = 6.0 * t * (1.0 - t)
	elif do_in:
		u = 1.0 - cos(t * PI * 0.5)
		ease_deriv = sin(t * PI * 0.5) * (PI * 0.5)
	elif do_out:
		u = sin(t * PI * 0.5)
		ease_deriv = cos(t * PI * 0.5) * (PI * 0.5)

	# Synchronize animation cadence with real ground pixel speed (prevents cutscene foot sliding)
	var avg_px_speed := p0.distance_to(p1) / dur
	var inst_px_speed := avg_px_speed * ease_deriv
	var base_move_speed := maxf(1.0, float(_player.move_speed)) if _player else 98.0
	var speed_factor := clampf(inst_px_speed / base_move_speed, 0.48, 1.12)

	_player.global_position = p0.lerp(p1, u)
	_set_player_anim("walk", str(seg.get("dir", "down")), speed_factor)

	# Smooth frame-rate-independent camera follow while walking (zero conflict with Camera2D smoothing)
	if _cam_follow_player and _player.cam:
		var target_c := _clamp_camera_target(_player.global_position, _player.cam.zoom)
		var alpha := 1.0 - exp(-6.5 * delta)
		_player.cam.global_position = _player.cam.global_position.lerp(target_c, alpha)

	# Stride-frame synchronized footsteps (zero timer drift, stops the exact instant walk stops)
	var sp := _player.get_node_or_null("AnimatedSprite") as AnimatedSprite2D
	if sp and sp.frame != _last_step_frame and (sp.frame % 4 == 0) and speed_factor > 0.52:
		_last_step_frame = sp.frame
		if _voice_audio:
			var surf := "gravel" if _player.global_position.y < 320.0 else "grass"
			_voice_audio.play_soft_footstep(surf)

	if t >= 1.0:
		_player.global_position = p1
		_walk_seg_idx += 1
		_walk_seg_elapsed = 0.0
		if _walk_seg_idx >= _walk_segments.size():
			_stop_path_walk(true)
		else:
			var next_seg := _walk_segments[_walk_seg_idx]
			_set_player_anim("walk", str(next_seg.get("dir", "down")), 0.95)


func _process(delta: float) -> void:
	if not _active or _waiting_for_loading:
		return

	if _player_walking:
		_step_smooth_walk(delta)

	if _is_typing:
		_shown_chars += delta * _get_cps()
		var cnt := int(_shown_chars)
		var lbl := _active_text_label()
		if cnt >= _full_text.length():
			_complete_typing_immediately()
		else:
			lbl.visible_characters = cnt
	else:
		if not PamanaUITheme._is_reduced_motion():
			_bob_t += delta * 4.8
			var off_y := sin(_bob_t) * 1.4
			if _narrator_cont_icon and _narrator_cont_icon.visible:
				_narrator_cont_icon.position.y = off_y
			if _dlg_cont_icon and _dlg_cont_icon.visible:
				_dlg_cont_icon.position.y = off_y
		if _auto_advance:
			if _player_walking:
				_auto_wait = 0.0
			else:
				_auto_wait += delta
				var hold := maxf(_current_beat_hold, clampf(1.8 + float(_full_text.length()) * 0.020, 2.4, 5.5))
				if _auto_wait >= hold:
					_auto_wait = 0.0
					advance_step()


func _input(event: InputEvent) -> void:
	if not _active or _finishing or _waiting_for_loading:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			trigger_skip()
		elif event.keycode in [KEY_SPACE, KEY_E, KEY_ENTER]:
			get_viewport().set_input_as_handled()
			advance_step()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := (event as InputEventMouseButton).position
		if pos.y <= TOP_BAR_H:
			return
		get_viewport().set_input_as_handled()
		advance_step()


# ============================================================================
# CAMERA & PLAYER HELPERS (Single-owner detached cinematic camera, zero jitter)
# ============================================================================
func _kill_cam_tween() -> void:
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = null


func _snapshot_camera() -> void:
	if not _player or not _player.cam:
		return
	var cam := _player.cam
	var start_gpos := cam.get_screen_center_position()
	_cam_snapshot = {
		"top_level": cam.top_level,
		"position": cam.position,
		"zoom": cam.zoom,
		"offset": cam.offset,
		"position_smoothing_enabled": cam.position_smoothing_enabled,
		"ll": cam.limit_left,
		"lt": cam.limit_top,
		"lr": cam.limit_right,
		"lb": cam.limit_bottom,
	}
	# Detach camera & disable internal smoothing so ONLY our single cinematic tween/follow drives it
	cam.top_level = true
	cam.position_smoothing_enabled = false
	cam.offset = Vector2.ZERO
	cam.global_position = start_gpos


func _restore_camera() -> void:
	_cam_follow_player = false
	_kill_cam_tween()
	if not _player or not _player.cam or _cam_snapshot.is_empty():
		return
	var cam := _player.cam
	cam.top_level = bool(_cam_snapshot.get("top_level", false))
	cam.position = _cam_snapshot.get("position", Vector2.ZERO) as Vector2
	cam.zoom = _cam_snapshot.get("zoom", Vector2.ONE) as Vector2
	cam.offset = _cam_snapshot.get("offset", Vector2.ZERO) as Vector2
	cam.limit_left = int(_cam_snapshot.get("ll", -16))
	cam.limit_top = int(_cam_snapshot.get("lt", -16))
	cam.limit_right = int(_cam_snapshot.get("lr", 1028))
	cam.limit_bottom = int(_cam_snapshot.get("lb", 910))
	cam.position_smoothing_enabled = bool(_cam_snapshot.get("position_smoothing_enabled", true))
	cam.reset_smoothing()


func _clamp_camera_target(pos: Vector2, zoom_val: Vector2) -> Vector2:
	var half_w := (VIEW_W * 0.5) / maxf(zoom_val.x, 0.25)
	var half_h := (VIEW_H * 0.5) / maxf(zoom_val.y, 0.25)
	var ll := float(_cam_snapshot.get("ll", -16))
	var lt := float(_cam_snapshot.get("lt", -16))
	var lr := float(_cam_snapshot.get("lr", 1028))
	var lb := float(_cam_snapshot.get("lb", 910))
	return Vector2(
		clampf(pos.x, ll + half_w, maxf(ll + half_w, lr - half_w)),
		clampf(pos.y, lt + half_h, maxf(lt + half_h, lb - half_h))
	)


func _tween_cam_zoom(target_zoom: Vector2, dur: float) -> void:
	if not _player or not _player.cam:
		return
	_kill_cam_tween()
	if dur <= 0.02 or PamanaUITheme._is_reduced_motion():
		_player.cam.zoom = target_zoom
		return
	_cam_tween = create_tween()
	_cam_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_cam_tween.tween_property(_player.cam, "zoom", target_zoom, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _set_camera_world_target(world_pos: Vector2, dur: float, target_zoom: Variant = null) -> void:
	if not _player or not _player.cam:
		return
	_cam_follow_player = false
	_kill_cam_tween()
	var cam := _player.cam
	var end_zoom: Vector2 = (target_zoom as Vector2) if (target_zoom is Vector2) else cam.zoom
	var clamped := _clamp_camera_target(world_pos, end_zoom)
	if dur <= 0.01 or PamanaUITheme._is_reduced_motion():
		cam.global_position = clamped
		if target_zoom is Vector2:
			cam.zoom = end_zoom
	else:
		_cam_tween = create_tween().set_parallel(true)
		_cam_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_cam_tween.tween_property(cam, "global_position", clamped, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		if target_zoom is Vector2:
			_cam_tween.tween_property(cam, "zoom", end_zoom, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _set_player_anim(state: String, dir: String, speed_sc: float = 1.0) -> void:
	if not _player or not is_instance_valid(_player):
		return
	_player.facing = dir
	if _player.has_method("_play_locomotion_anim"):
		_player.call("_play_locomotion_anim", state == "walk", speed_sc)
		return
	var sp := _player.get_node_or_null("AnimatedSprite") as AnimatedSprite2D
	if not sp:
		return
	var cid := GameStateManager.get_mc_char_id()
	var resolved := CharacterLibrary.resolve_animation(cid, state, dir)
	if sp.sprite_frames and sp.sprite_frames.has_animation(resolved):
		sp.speed_scale = speed_sc
		sp.sprite_frames.set_animation_loop(resolved, true)
		sp.play(resolved)


func _hide_world_npcs() -> void:
	_hidden_npcs.clear()
	if not _world or not is_instance_valid(_world):
		return
	for n: Node in _world.find_children("*", "PamanaNPC", true, false):
		var npc := n as CanvasItem
		if npc:
			_hidden_npcs.append({"node": npc, "was_visible": npc.visible})
			npc.visible = false


func _restore_hidden_npcs() -> void:
	for rec: Dictionary in _hidden_npcs:
		var npc: Variant = rec.get("node", null)
		if npc != null and is_instance_valid(npc):
			(npc as CanvasItem).visible = bool(rec.get("was_visible", false))
	_hidden_npcs.clear()


func _track_tween(tw: Tween) -> Tween:
	_active_tweens.append(tw)
	return tw


func _kill_active_tweens() -> void:
	_cam_follow_player = false
	_kill_cam_tween()
	for tw: Tween in _active_tweens:
		if tw and tw.is_valid():
			tw.kill()
	_active_tweens.clear()


func _active_text_label() -> Label:
	return _narrator_text_lbl if _narrator_dock.visible else _dlg_text_lbl


func _complete_typing_immediately() -> void:
	_is_typing = false
	_active_text_label().visible_characters = -1
	_update_hints()


func _update_hints() -> void:
	var is_last := (_beat_idx >= _beats.size() - 1)
	var txt := "[Space / E / Click] Finish Line" if _is_typing else ("[Space / E / Click] Explore Farm" if is_last else "[Space / E / Click] Continue")
	_narrator_hint_lbl.text = txt
	_dlg_hint_lbl.text = txt
	_narrator_cont_icon.visible = not _is_typing
	_dlg_cont_icon.visible = not _is_typing


func _toggle_auto() -> void:
	_auto_advance = not _auto_advance
	_auto_wait = 0.0
	PamanaUITheme.play_sfx("click")
	_update_auto_button()


func _update_auto_button() -> void:
	if _auto_btn:
		_auto_btn.text = "Auto: On" if _auto_advance else "Auto: Off"
		_style_cinema_button(_auto_btn, _auto_advance)


func _get_cps() -> float:
	var ml := Engine.get_main_loop() as SceneTree
	var sm := ml.root.get_node_or_null("SettingsManager") if ml else null
	if sm and sm.has_method("get_text_cps"):
		return float(sm.call("get_text_cps"))
	return 38.0


# ============================================================================
# CINEMATIC LETTERBOX + SUBSCENE TITLE OVERLAY + V3.0 NARRATOR & DIALOGUE DOCKS
# (Exact 1:1 visual parity with ui/pamana_dialogue_box.gd Category 5 assets)
# ============================================================================
func _build_ui() -> void:
	_root = Control.new()
	_root.name = "IntroPart2Root"
	_root.position = Vector2.ZERO
	_root.size = Vector2(VIEW_W, VIEW_H)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Top Cinema Bar
	_top_bar = ColorRect.new()
	_top_bar.position = Vector2(0, 0)
	_top_bar.size = Vector2(VIEW_W, TOP_BAR_H)
	_top_bar.color = Color("#0c1712", 0.94)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_top_bar)

	var top_rule := ColorRect.new()
	top_rule.position = Vector2(0, TOP_BAR_H - 1)
	top_rule.size = Vector2(VIEW_W, 1)
	top_rule.color = Color("#b88636", 0.72)
	top_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_rule)

	var title_lbl := Label.new()
	title_lbl.position = Vector2(10, 4)
	title_lbl.size = Vector2(214, 16)
	title_lbl.text = "INTRO PART II  •  ARRIVAL AT ELIAS'S FARM"
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_bold:
		title_lbl.add_theme_font_override("font", _font_bold)
	title_lbl.add_theme_font_size_override("font_size", 7)
	title_lbl.add_theme_color_override("font_color", COL_GOLD)
	title_lbl.add_theme_color_override("font_outline_color", COL_OUTLINE)
	title_lbl.add_theme_constant_override("outline_size", 1)
	_root.add_child(title_lbl)

	_era_lbl = Label.new()
	_era_lbl.position = Vector2(226, 4)
	_era_lbl.size = Vector2(204, 16)
	_era_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_era_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_italic:
		_era_lbl.add_theme_font_override("font", _font_italic)
	_era_lbl.add_theme_font_size_override("font_size", 8)
	_era_lbl.add_theme_color_override("font_color", Color("#e3d4b2"))
	_root.add_child(_era_lbl)

	_step_lbl = Label.new()
	_step_lbl.position = Vector2(436, 4)
	_step_lbl.size = Vector2(44, 16)
	_step_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_step_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_regular:
		_step_lbl.add_theme_font_override("font", _font_regular)
	_step_lbl.add_theme_font_size_override("font_size", 8)
	_step_lbl.add_theme_color_override("font_color", Color("#c6ba9f"))
	_root.add_child(_step_lbl)

	_auto_btn = Button.new()
	_auto_btn.position = Vector2(486, 3)
	_auto_btn.size = Vector2(68, 18)
	_auto_btn.text = "Auto: On"
	_style_cinema_button(_auto_btn, true)
	PamanaUITheme.wire_button_motion(_auto_btn, "click")
	_auto_btn.pressed.connect(_toggle_auto)
	_root.add_child(_auto_btn)

	_skip_btn = Button.new()
	_skip_btn.position = Vector2(560, 3)
	_skip_btn.size = Vector2(70, 18)
	_skip_btn.text = "Skip [Esc]"
	_style_cinema_button(_skip_btn, true)
	PamanaUITheme.wire_button_motion(_skip_btn, "click")
	_skip_btn.pressed.connect(trigger_skip)
	_root.add_child(_skip_btn)

	# V2.3 Non-blocking Subscene Overlay Title (2.65s fade in/out over live gameplay map)
	_title_overlay = Control.new()
	_title_overlay.name = "Part2SubsceneTitleOverlay"
	_title_overlay.position = Vector2(18, TOP_BAR_H + 10)
	_title_overlay.size = Vector2(316, 46)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.visible = false
	_title_overlay.modulate.a = 0.0
	_root.add_child(_title_overlay)

	var t_bg := PanelContainer.new()
	t_bg.position = Vector2.ZERO
	t_bg.custom_minimum_size = Vector2(224, 42)
	t_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color("#0e1c15", 0.84)
	tsb.border_color = Color("#d8a64a", 0.86)
	tsb.border_width_left = 2
	tsb.border_width_top = 1
	tsb.border_width_bottom = 1
	tsb.border_width_right = 1
	tsb.set_corner_radius_all(3)
	tsb.content_margin_left = 10
	tsb.content_margin_right = 14
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 5
	t_bg.add_theme_stylebox_override("panel", tsb)
	_title_overlay.add_child(t_bg)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 1)
	tvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_bg.add_child(tvb)

	_title_kicker_lbl = Label.new()
	_title_kicker_lbl.text = "SUBSCENE 01"
	if _font_italic:
		_title_kicker_lbl.add_theme_font_override("font", _font_italic)
	_title_kicker_lbl.add_theme_font_size_override("font_size", 7)
	_title_kicker_lbl.add_theme_color_override("font_color", Color("#dfc284"))
	tvb.add_child(_title_kicker_lbl)

	_title_main_lbl = Label.new()
	_title_main_lbl.text = "The Final Steps"
	if _font_bold:
		_title_main_lbl.add_theme_font_override("font", _font_bold)
	_title_main_lbl.add_theme_font_size_override("font_size", 13)
	_title_main_lbl.add_theme_color_override("font_color", COL_CREAM)
	_title_main_lbl.add_theme_color_override("font_outline_color", Color("#0b1410"))
	_title_main_lbl.add_theme_constant_override("outline_size", 2)
	tvb.add_child(_title_main_lbl)

	# Bottom V3.0 Velvet Emerald Narrator Dock (floating cleanly over live Map 01A)
	_narrator_dock = Control.new()
	_narrator_dock.name = "NarratorDock"
	_narrator_dock.position = Vector2.ZERO
	_narrator_dock.size = Vector2(VIEW_W, VIEW_H)
	_narrator_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_narrator_dock)

	var nhost := Control.new()
	nhost.name = "NarratorPanelHost"
	nhost.position = Vector2(56, 226)
	nhost.size = Vector2(528, 120)
	nhost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narrator_dock.add_child(nhost)

	var narr_tex := TextureRect.new()
	narr_tex.name = "DialogueNarrationPanel"
	narr_tex.position = Vector2(8, 8)
	narr_tex.size = Vector2(512, 104)
	narr_tex.texture = PamanaUITheme.load_tex(D_NARRATION)
	narr_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	narr_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	narr_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	narr_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nhost.add_child(narr_tex)

	var nvb := VBoxContainer.new()
	nvb.position = Vector2(48, 28)
	nvb.size = Vector2(432, 60)
	nvb.add_theme_constant_override("separation", 3)
	nvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nhost.add_child(nvb)

	_narrator_text_lbl = Label.new()
	_narrator_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narrator_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_narrator_text_lbl.clip_text = true
	_narrator_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_narrator_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_italic:
		_narrator_text_lbl.add_theme_font_override("font", _font_italic)
	_narrator_text_lbl.add_theme_font_size_override("font_size", 10)
	_narrator_text_lbl.add_theme_constant_override("line_spacing", 2)
	_narrator_text_lbl.add_theme_color_override("font_color", COL_CREAM)
	_narrator_text_lbl.add_theme_color_override("font_outline_color", Color("#0c170f"))
	_narrator_text_lbl.add_theme_constant_override("outline_size", 1)
	nvb.add_child(_narrator_text_lbl)

	var nbot := HBoxContainer.new()
	nbot.alignment = BoxContainer.ALIGNMENT_END
	nbot.add_theme_constant_override("separation", 6)
	nbot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nvb.add_child(nbot)

	_narrator_hint_lbl = Label.new()
	_narrator_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_italic:
		_narrator_hint_lbl.add_theme_font_override("font", _font_italic)
	_narrator_hint_lbl.add_theme_font_size_override("font_size", 8)
	_narrator_hint_lbl.add_theme_color_override("font_color", COL_NARR_HINT)
	_narrator_hint_lbl.add_theme_color_override("font_outline_color", Color("#0c170f"))
	_narrator_hint_lbl.add_theme_constant_override("outline_size", 1)
	nbot.add_child(_narrator_hint_lbl)

	var ncont_wrap := Control.new()
	ncont_wrap.custom_minimum_size = Vector2(12, 12)
	ncont_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nbot.add_child(ncont_wrap)

	_narrator_cont_icon = TextureRect.new()
	_narrator_cont_icon.position = Vector2.ZERO
	_narrator_cont_icon.size = Vector2(12, 12)
	_narrator_cont_icon.texture = PamanaUITheme.load_tex(D_CONTINUE)
	_narrator_cont_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_narrator_cont_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_narrator_cont_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_narrator_cont_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ncont_wrap.add_child(_narrator_cont_icon)

	var badge := PanelContainer.new()
	badge.name = "NarratorNameplate"
	badge.position = Vector2(246, 228)
	badge.custom_minimum_size = Vector2(148, 22)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var narr_np_tex := PamanaUITheme.load_scaled_tex(D_NAMEPLATE, 0.24)
	if narr_np_tex:
		badge.add_theme_stylebox_override("panel", PamanaUITheme.make_9slice(narr_np_tex, 22, 22, 5, 5, 22, 22, 3, 3))
	else:
		var bsb := StyleBoxFlat.new()
		bsb.bg_color = Color("#162c1e", 0.96)
		bsb.border_color = COL_GOLD
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(3)
		badge.add_theme_stylebox_override("panel", bsb)
	_narrator_dock.add_child(badge)

	var bl := Label.new()
	bl.text = "✦  NARRATOR  ✦"
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_bold:
		bl.add_theme_font_override("font", _font_bold)
	bl.add_theme_font_size_override("font_size", 9)
	bl.add_theme_color_override("font_color", COL_GOLD)
	bl.add_theme_color_override("font_outline_color", COL_OUTLINE)
	bl.add_theme_constant_override("outline_size", 2)
	badge.add_child(bl)

	# Bottom V3.0 Character Dialogue Dock (1:1 parity with PamanaDialogueBox)
	_dlg_dock = Control.new()
	_dlg_dock.name = "CharacterDialogueDock"
	_dlg_dock.position = Vector2.ZERO
	_dlg_dock.size = Vector2(VIEW_W, VIEW_H)
	_dlg_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_dock.visible = false
	_root.add_child(_dlg_dock)

	var host := Control.new()
	host.name = "DialoguePanelRoot"
	host.position = Vector2(56, 226)
	host.size = Vector2(528, 120)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_dock.add_child(host)

	var bg_tex := TextureRect.new()
	bg_tex.name = "DialogueReadingBacking"
	bg_tex.position = Vector2(12, 10)
	bg_tex.size = Vector2(504, 100)
	bg_tex.texture = PamanaUITheme.load_tex(D_BACKING)
	bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(bg_tex)

	var hbox := HBoxContainer.new()
	hbox.position = Vector2(26, 22)
	hbox.size = Vector2(476, 76)
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(hbox)

	_dlg_portrait_frame = PanelContainer.new()
	_dlg_portrait_frame.name = "DialoguePortraitFrame"
	_dlg_portrait_frame.custom_minimum_size = Vector2(76, 76)
	_dlg_portrait_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_dlg_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_dlg_portrait_frame)

	var p_host := Control.new()
	p_host.custom_minimum_size = Vector2(76, 76)
	p_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_portrait_frame.add_child(p_host)

	var p_fill := ColorRect.new()
	p_fill.position = Vector2(7, 7)
	p_fill.size = Vector2(62, 62)
	p_fill.color = Color("#f3e3bd", 1.0)
	p_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_host.add_child(p_fill)

	_dlg_portrait_rect = TextureRect.new()
	_dlg_portrait_rect.position = Vector2(7, 7)
	_dlg_portrait_rect.size = Vector2(62, 62)
	_dlg_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dlg_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_host.add_child(_dlg_portrait_rect)

	var p_border := TextureRect.new()
	p_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	p_border.texture = PamanaUITheme.load_tex(D_PORTRAIT_FRAME)
	p_border.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p_border.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_border.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_host.add_child(p_border)

	var dvb := VBoxContainer.new()
	dvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dvb.add_theme_constant_override("separation", 3)
	dvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(dvb)

	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, 2)
	top_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dvb.add_child(top_pad)

	_dlg_text_lbl = Label.new()
	_dlg_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dlg_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dlg_text_lbl.clip_text = true
	if _font_regular:
		_dlg_text_lbl.add_theme_font_override("font", _font_regular)
	_dlg_text_lbl.add_theme_font_size_override("font_size", 10)
	_dlg_text_lbl.add_theme_constant_override("line_spacing", 2)
	_dlg_text_lbl.add_theme_color_override("font_color", COL_WALNUT)
	dvb.add_child(_dlg_text_lbl)

	var dbot := HBoxContainer.new()
	dbot.alignment = BoxContainer.ALIGNMENT_END
	dbot.add_theme_constant_override("separation", 6)
	dbot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dvb.add_child(dbot)

	_dlg_hint_lbl = Label.new()
	_dlg_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_italic:
		_dlg_hint_lbl.add_theme_font_override("font", _font_italic)
	_dlg_hint_lbl.add_theme_font_size_override("font_size", 8)
	_dlg_hint_lbl.add_theme_color_override("font_color", COL_SEPIA_HINT)
	dbot.add_child(_dlg_hint_lbl)

	var dcont_wrap := Control.new()
	dcont_wrap.custom_minimum_size = Vector2(12, 12)
	dcont_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dbot.add_child(dcont_wrap)

	_dlg_cont_icon = TextureRect.new()
	_dlg_cont_icon.position = Vector2.ZERO
	_dlg_cont_icon.size = Vector2(12, 12)
	_dlg_cont_icon.texture = PamanaUITheme.load_tex(D_CONTINUE)
	_dlg_cont_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_dlg_cont_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_cont_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_cont_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dcont_wrap.add_child(_dlg_cont_icon)

	var frame_tex := TextureRect.new()
	frame_tex.name = "DialogueOuterFrame"
	frame_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_tex.texture = PamanaUITheme.load_tex(D_FRAME)
	frame_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(frame_tex)

	_dlg_speaker_tab = PanelContainer.new()
	_dlg_speaker_tab.name = "DialogueNameplate"
	_dlg_speaker_tab.position = Vector2(166, 223)
	_dlg_speaker_tab.custom_minimum_size = Vector2(174, 27)
	_dlg_speaker_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var np_tex := PamanaUITheme.load_scaled_tex(D_NAMEPLATE, 0.28)
	if np_tex:
		_dlg_speaker_tab.add_theme_stylebox_override("panel", PamanaUITheme.make_9slice(np_tex, 25, 25, 6, 6, 28, 28, 4, 4))
	else:
		_dlg_speaker_tab.add_theme_stylebox_override("panel", PamanaUITheme.make_panel_style("tooltip"))
	_dlg_dock.add_child(_dlg_speaker_tab)

	_dlg_speaker_lbl = Label.new()
	_dlg_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_speaker_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_bold:
		_dlg_speaker_lbl.add_theme_font_override("font", _font_bold)
	_dlg_speaker_lbl.add_theme_font_size_override("font_size", 10)
	_dlg_speaker_lbl.add_theme_color_override("font_color", COL_GOLD)
	_dlg_speaker_lbl.add_theme_color_override("font_outline_color", COL_OUTLINE)
	_dlg_speaker_lbl.add_theme_constant_override("outline_size", 2)
	_dlg_speaker_tab.add_child(_dlg_speaker_lbl)

	# Opening black fade curtain (above world & cinema UI, cleanly fades out on arrival)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "OpeningFadeCurtain"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color("#080e0b")
	_fade_rect.visible = false
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_rect)


func _style_cinema_button(btn: Button, warm_gold: bool) -> void:
	var n := StyleBoxFlat.new()
	n.bg_color = Color("#1c3327") if warm_gold else Color("#14231c")
	n.border_color = Color("#d89a3c") if warm_gold else Color("#5c7a66")
	n.set_border_width_all(1)
	n.set_corner_radius_all(3)
	n.content_margin_left = 5
	n.content_margin_right = 5
	n.content_margin_top = 1
	n.content_margin_bottom = 1

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color("#284837")
	h.border_color = COL_GOLD

	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if _font_bold:
		btn.add_theme_font_override("font", _font_bold)
	btn.add_theme_font_size_override("font_size", 8)
	btn.add_theme_color_override("font_color", COL_GOLD if warm_gold else COL_CREAM)
	btn.add_theme_color_override("font_hover_color", COL_GOLD)
	btn.add_theme_color_override("font_pressed_color", COL_CREAM)
	btn.add_theme_color_override("font_outline_color", COL_OUTLINE)
	btn.add_theme_constant_override("outline_size", 1)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
