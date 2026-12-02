extends CanvasLayer
class_name MQ1CutsceneDirector
## PAMANA: Fields of Promise — Main Quest 1 ("The Silent Farm") Real-Time Cutscene Director
## Orchestrates:
##   - CS_MQ01_02: "Aling Rosa's Warning" (30–45s real-time encounter on Map 01A)
##   - CS_MQ01_03: "Renewing the Promise" (25–35s real-time finale at the farmhouse reflection point)
##
## Presentation style inspired by PAMANA_Godot_4.7_polished (cinematic letterbox framing,
## dual-portrait slide-in with speaker-lit / listener-dimmed focus, smooth camera glides,
## typewriter dialogue, double-Esc safe skip, chapter completion card, crossfading music cues)
## while strictly using ONLY the latest canonical PAMANA_Godot4_v2 character sprites, portraits,
## Heritage C11/C12 UI art, and the live Map 01A world state (actual repaired fence & planted pechay).

signal cutscene_started(scene_id: String)
signal cutscene_beat_changed(scene_id: String, beat_index: int, total_beats: int)
signal cutscene_finished(scene_id: String, skipped: bool)

const VIEW_W := 640.0
const VIEW_H := 360.0
const TOP_BAR_H := 26.0
const BOT_BAR_H := 26.0

const C11_FRAME := "res://art/ui/c11_dialogue/PAMANA_C11_dialogue_frame.png"
const C11_BACKING := "res://art/ui/c11_dialogue/PAMANA_C11_reading_backing.png"
const C11_NAMEPLATE := "res://art/ui/c11_dialogue/PAMANA_C11_nameplate.png"
const C11_PORTRAIT_FRAME := "res://art/ui/c11_dialogue/PAMANA_C11_portrait_frame.png"
const C01_CONTINUE := "res://art/ui/c01_core/PAMANA_C01_icon_continue.png"
const C01_PALAY_CREST := "res://art/ui/c01_core/PAMANA_C01_panel_crest_palay.png"
const C01_HEADER_DIV := "res://art/ui/c01_core/PAMANA_C01_header_divider.png"
const C01_FLOURISH := "res://art/ui/c01_core/PAMANA_C01_palay_flourish.png"
const C12_PARCHMENT := "res://art/ui/c12_journal/PAMANA_C12_parchment_page.png"

const PORTRAIT_LIT := Color(1.0, 1.0, 1.0, 1.0)
const PORTRAIT_DIM := Color(0.54, 0.54, 0.62, 0.94)
const LEFT_PORTRAIT_HOME := Vector2(22, 134)
const RIGHT_PORTRAIT_HOME := Vector2(526, 134)

const MUSIC_SAMPLE_RATE := 22050

# Bound world references (never duplicated!)
var _world: Node2D = null
var _player: MapExplorerPlayer = null
var _hud: Map01AHud = null
var _npc_coord: NpcSceneCoordinator = null
var _farm_grid: FarmPlotGrid = null
var _fence_anchor: Vector2 = Vector2(452, 114)
var _reflection_anchor: Vector2 = Vector2(598, 356)
var _on_state_refresh: Callable = Callable()

# Exclusive cinematic lock & snapshots
var _active_scene_id: String = ""
var _attempt_id: int = 0
var _committed_keys: Dictionary = {}
var _cam_snapshot: Dictionary = {}
var _hud_was_visible: bool = true
var _active_rosa: PamanaNPC = null
var _rosa_snapshot_pos: Vector2 = Vector2.ZERO
var _player_snapshot_facing: String = "down"

# Beat playback state
var _beats: Array[Dictionary] = []
var _beat_idx: int = -1
var _waiting_for_advance: bool = false
var _is_typing: bool = false
var _full_text: String = ""
var _shown_chars: float = 0.0
var _skip_armed_timer: float = 0.0
var _beat_hold_timer: float = 0.0
var _bob_t: float = 0.0
var _finishing: bool = false
var _active_tweens: Array[Tween] = []

# Cinematic UI nodes
var _root: Control
var _top_bar: ColorRect
var _top_accent: ColorRect
var _bot_bar: ColorRect
var _scene_tag_lbl: Label
var _hint_lbl: Label
var _skip_btn: Button
var _sun_wash: ColorRect

# Dual Expressive Portraits (4.7_polished speaker-lit / listener-dimmed presentation, v2 canonical portraits)
var _left_portrait_box: PanelContainer
var _left_portrait_tex: TextureRect
var _right_portrait_box: PanelContainer
var _right_portrait_tex: TextureRect

# Aged Promise Letter Insert (CS_MQ01_03, built from approved C12 parchment & C01 flourishes)
var _letter_panel: Control
var _letter_body: Label
var _letter_doc_refs: Dictionary = {}

# Heritage C11 Dialogue Dock
var _dlg_panel: Control
var _dlg_speaker_tab: PanelContainer
var _dlg_speaker_lbl: Label
var _dlg_text_lbl: Label
var _dlg_hint_lbl: Label
var _dlg_cont_icon: TextureRect

# Chapter Completion Card (inspired by 4.7_polished chapter_card)
var _chapter_card: Control
var _chapter_title_lbl: Label
var _chapter_sub_lbl: Label

# Gentle Procedural Cue Audio (headless-safe, SettingsManager volume-aware, crossfaded)
var _music_player: AudioStreamPlayer
var _music_gain: float = 0.0
var _music_streams: Dictionary = {}


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	_build_audio()


func bind_world(
	world: Node2D,
	player: MapExplorerPlayer,
	hud: Map01AHud,
	npc_coord: NpcSceneCoordinator,
	farm_grid: FarmPlotGrid,
	fence_pos: Vector2,
	reflection_pos: Vector2,
	refresh_cb: Callable = Callable()
) -> void:
	_world = world
	_player = player
	_hud = hud
	_npc_coord = npc_coord
	_farm_grid = farm_grid
	_fence_anchor = fence_pos
	_reflection_anchor = reflection_pos
	_on_state_refresh = refresh_cb


func is_playing() -> bool:
	return not _active_scene_id.is_empty()


func get_current_scene_id() -> String:
	return _active_scene_id


func get_current_beat_index() -> int:
	return _beat_idx


func can_play_scene(scene_id: String) -> bool:
	if is_playing():
		return false
	var cc := get_node_or_null("/root/CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return false
	if GameStateManager.has_played_cutscene(scene_id):
		return false
	match scene_id:
		"CS_INTRO_02":
			return not QuestManager.is_subquest_completed("1.1") and QuestManager.current_subquest_id.is_empty()
		"CS_MQ01_ROSA_INTRO":
			return QuestManager.is_rosa_intro_eligible()
		"CS_MQ01_02":
			return QuestManager.is_sq14_rosa_eligible()
		"CS_MQ01_03":
			return QuestManager.is_mq1_reflection_ready()
		_:
			return false


func request_scene(scene_id: String, rosa_override: PamanaNPC = null) -> bool:
	if not can_play_scene(scene_id):
		return false
	if not _player or not is_instance_valid(_player):
		return false

	# 1. Claim exclusive cinematic token & record durable pending attempt
	_active_scene_id = scene_id
	_finishing = false
	_attempt_id = GameStateManager.set_pending_cutscene(scene_id)
	_skip_armed_timer = 0.0
	_beat_idx = -1
	_waiting_for_advance = false
	_is_typing = false

	# 2. Snapshot controls, clock, camera, HUD, and NPC schedules
	TimeManager.add_pause_reason("cutscene_" + scene_id)
	_player_snapshot_facing = _player.facing
	if _player.has_method("set_input_locked"):
		_player.set_input_locked(true)
	_player.set_physics_process(false)
	_player.velocity = Vector2.ZERO
	_snapshot_camera()

	if _hud and is_instance_valid(_hud):
		_hud_was_visible = _hud.visible
		_hud.visible = false

	if _on_state_refresh.is_valid():
		_on_state_refresh.call()

	# Preload canonical character portraits & frames upfront
	var mc_id := GameStateManager.get_mc_char_id()
	CharacterLibrary.preload_characters([mc_id, "PAM-ALING-ROSA"])

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("push_cinematic_snapshot"):
		am.call("push_cinematic_snapshot")

	# 3. Stage verified scene actors & build ordered beats
	if scene_id == "CS_INTRO_02":
		_active_rosa = null
		_beats = _build_cs_intro_02_beats(mc_id)
		_scene_tag_lbl.text = "PROLOGUE PART 2  •  ARRIVAL AT THE SILENT FARM"
		if am and am.has_method("play_music"):
			am.call("play_music", "the_road_back_reprise", 0.6)
		if am and am.has_method("play_ambient"):
			am.call("play_ambient", "farm_countryside", 0.6)
		_start_cue_music("promise_we_keep")
	elif scene_id == "CS_MQ01_ROSA_INTRO":
		_active_rosa = rosa_override
		if _active_rosa == null and _npc_coord:
			_active_rosa = _npc_coord.get_npc("rosa_farm_visit")
		if _active_rosa == null or not is_instance_valid(_active_rosa):
			abort_and_restore("Missing Aling Rosa actor for CS_MQ01_ROSA_INTRO")
			return false
		# Spawn Aling Rosa from verified east farm lane (walkable corridor y=374, x=780)
		_active_rosa.global_position = Vector2(780.0, 374.0)
		_rosa_snapshot_pos = Vector2(426.0, 368.0)
		_active_rosa.suspend_for_cutscene()
		_active_rosa.play_cutscene_pose("idle", "left")
		_beats = _build_cs_mq01_rosa_intro_beats(mc_id)
		_scene_tag_lbl.text = "MAIN QUEST 1  •  A FAMILIAR NEIGHBOR"
		if am and am.has_method("play_music"):
			am.call("play_music", "a_forgotten_home", 0.6)
		if am and am.has_method("play_ambient"):
			am.call("play_ambient", "farm_countryside", 0.5)
		_start_cue_music("unspoken_concerns")
	elif scene_id == "CS_MQ01_02":
		_active_rosa = rosa_override
		if _active_rosa == null and _npc_coord:
			_active_rosa = _npc_coord.get_npc("rosa_farm_visit")
		if _active_rosa == null or not is_instance_valid(_active_rosa):
			abort_and_restore("Missing Aling Rosa actor for CS_MQ01_02")
			return false
		_rosa_snapshot_pos = _active_rosa.global_position
		_active_rosa.suspend_for_cutscene()
		_beats = _build_cs_mq01_02_beats(mc_id)
		_scene_tag_lbl.text = "MAIN QUEST 1  •  ALING ROSA'S WARNING"
		if am and am.has_method("play_music"):
			am.call("play_music", "unspoken_concerns", 0.6)
		_start_cue_music("unspoken_concerns")
	elif scene_id == "CS_MQ01_03":
		_active_rosa = null
		_beats = _build_cs_mq01_03_beats(mc_id)
		_scene_tag_lbl.text = "MAIN QUEST 1  •  RENEWING THE PROMISE"
		if am and am.has_method("play_music"):
			am.call("play_music", "the_promise_we_keep", 0.6)
		_start_cue_music("promise_we_keep")
	else:
		abort_and_restore("Unknown scene_id: " + scene_id)
		return false

	# 4. Animate cinematic letterbox entry
	visible = true
	_letter_panel.visible = false
	_chapter_card.visible = false
	_dlg_panel.visible = false
	_left_portrait_box.visible = false
	_right_portrait_box.visible = false
	_sun_wash.modulate.a = 0.0
	_hint_lbl.text = "E / Space / Click: next   •   Esc: skip"

	_animate_letterbox(true)
	cutscene_started.emit(scene_id)
	_next_beat()
	return true


func advance_step() -> void:
	## Public advance handler (used by input and automated Godot runtime tests).
	if not is_playing() or _finishing:
		return
	if _is_typing:
		_complete_typing()
		return
	if _waiting_for_advance:
		PamanaUITheme.play_sfx("click")
		_waiting_for_advance = false
		_next_beat()


func trigger_skip() -> void:
	## Public safe skip (routes directly into the same single idempotent finish transaction).
	if not is_playing() or _finishing:
		return
	PamanaUITheme.play_sfx("click")
	_finish_scene(true)


func abort_and_restore(reason: String = "") -> void:
	## Safe interruption/error handler: releases lock and restores snapshot without committing completion.
	if not reason.is_empty():
		push_warning("[MQ1CutsceneDirector] Aborted: %s" % reason)
	var sid := _active_scene_id
	_kill_active_tweens()
	_stop_cue_music(0.25)
	_restore_world_snapshot()
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("pop_cinematic_snapshot"):
		am.call("pop_cinematic_snapshot")
	visible = false
	_active_scene_id = ""
	_finishing = false
	if not sid.is_empty():
		TimeManager.remove_pause_reason("cutscene_" + sid)
	if _on_state_refresh.is_valid():
		_on_state_refresh.call()


# ============================================================================
# SCENE BEAT DEFINITIONS (Intro Part 2, Aling Rosa Intro, SQ 1.4 & MQ1 Finale)
# ============================================================================
func _build_cs_intro_02_beats(mc_id: String) -> Array[Dictionary]:
	var mc_name := GameStateManager.mc_name
	return [
		{
			"kind": "camera_pan",
			"stage_mc_pos": Vector2(368.0, 224.0),
			"mc_dir": "down",
			"mc_anim": "idle",
			"cam_pos": Vector2(560.0, 268.0),
			"cam_zoom": Vector2(1.16, 1.16),
			"cam_dur": 1.25,
			"hold_sec": 0.55,
			"sun_alpha": 0.12,
		},
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "concerned",
			"npc_id": "",
			"text": "The yard is completely quiet... weeds along the paths, the fence leaning, and Kuya Elias's lantern still unlit.",
			"mc_dir": "right",
			"mc_anim": "concern",
			"cam_pos": Vector2(468.0, 252.0),
			"cam_zoom": Vector2(1.22, 1.22),
			"cam_dur": 0.75,
			"slide_portraits": true,
			"sun_alpha": 0.10,
		},
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "determined",
			"npc_id": "",
			"text": "I should check inside Kuya's farmhouse first. Maybe he left a note—or something on his desk that explains where he went.",
			"mc_dir": "right",
			"mc_anim": "determined",
			"cam_pos": Vector2(566.0, 294.0),
			"cam_zoom": Vector2(1.24, 1.24),
			"cam_dur": 0.75,
			"sun_alpha": 0.08,
		},
	]


func _build_cs_mq01_rosa_intro_beats(mc_id: String) -> Array[Dictionary]:
	var mc_name := GameStateManager.mc_name
	# Verified obstacle-free courtyard coordinates:
	# MC exits porch at (598, 336) -> walks to (612, 368) facing right
	# Aling Rosa spawns on east lane (780, 374) -> walks to (706, 370), then (656, 368) facing left
	var mc_meet_pos := Vector2(612.0, 368.0)
	var rosa_notice_pos := Vector2(706.0, 370.0)
	var rosa_meet_pos := Vector2(656.0, 368.0)
	var mid_cam := Vector2(634.0, 392.0)

	return [
		# Steps 1-2: Aling Rosa enters from the east lane and walks toward the farmhouse porch
		{
			"kind": "camera_pan",
			"mc_dir": "down",
			"mc_anim": "idle",
			"stage_rosa_pos": rosa_notice_pos,
			"rosa_move_dur": 0.95,
			"rosa_dir": "left",
			"rosa_anim": "idle",
			"cam_pos": Vector2(676.0, 366.0),
			"cam_zoom": Vector2(1.20, 1.20),
			"cam_dur": 0.85,
			"hold_sec": 0.25,
			"sun_alpha": 0.08,
		},
		# Steps 3-5: Protagonist notices Aling Rosa (subtle camera shake + surprised reaction), then both walk to meet
		{
			"kind": "camera_pan",
			"stage_mc_pos": mc_meet_pos,
			"mc_move_delay": 0.34,
			"mc_dir": "right",
			"mc_anim": "surprise",
			"mc_end_anim": "idle",
			"mc_emote": "!",
			"stage_rosa_pos": rosa_meet_pos,
			"rosa_move_dur": 0.72,
			"rosa_dir": "left",
			"rosa_anim": "idle",
			"camera_shake_amp": 3.0,
			"camera_shake_dur": 0.26,
			"sfx": "hover",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.28, 1.28),
			"cam_dur": 0.65,
			"hold_sec": 0.38,
			"sun_alpha": 0.12,
		},
		# Steps 6-8: Meaningful introductory dialogue establishing identity, bond with Elias, concern & farm encouragement
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "surprised",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "Oh—excuse me, po! I didn't hear anyone coming up the path.",
			"mc_dir": "right",
			"mc_anim": "surprise",
			"rosa_dir": "left",
			"rosa_anim": "idle",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.30, 1.30),
			"cam_dur": 0.45,
			"slide_portraits": true,
		},
		{
			"kind": "dialogue",
			"speaker": "Aling Rosa",
			"speaker_side": "right",
			"mc_id": mc_id,
			"mc_emotion": "neutral",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "Naku, I didn't mean to startle you, anak! I'm Aling Rosa—your Kuya Elias's neighbor from just up the barangay lane, and the retired barangay secretary.",
			"mc_dir": "right",
			"mc_anim": "idle",
			"rosa_dir": "left",
			"rosa_anim": "conversation",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.30, 1.30),
			"cam_dur": 0.40,
		},
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "concerned",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "concerned",
			"text": "I'm %s, Elias's younger sibling. His letters stopped weeks ago, and inside... his desk and journal looked like he left in a hurry." % mc_name,
			"mc_dir": "right",
			"mc_anim": "talk",
			"rosa_dir": "left",
			"rosa_anim": "idle",
			"cam_pos": mid_cam + Vector2(0.0, -4.0),
			"cam_zoom": Vector2(1.32, 1.32),
			"cam_dur": 0.45,
		},
		{
			"kind": "dialogue",
			"speaker": "Aling Rosa",
			"speaker_side": "right",
			"mc_id": mc_id,
			"mc_emotion": "sad",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "concerned",
			"text": "So you really are his little sibling... Elias spoke about you with so much pride. When his lamp went dark fourteen days ago, I came by every morning hoping he'd just gone to help a friend.",
			"mc_dir": "right",
			"mc_anim": "concern",
			"rosa_dir": "left",
			"rosa_anim": "conversation",
			"cam_pos": mid_cam + Vector2(0.0, -4.0),
			"cam_zoom": Vector2(1.34, 1.34),
			"cam_dur": 0.50,
		},
		{
			"kind": "dialogue",
			"speaker": "Aling Rosa",
			"speaker_side": "right",
			"mc_id": mc_id,
			"mc_emotion": "neutral",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "Don't carry all that worry alone today, anak. Elias poured his heart into this soil—start by clearing the yard, patching the broken fence, and getting a few starter seeds watered.",
			"mc_dir": "right",
			"mc_anim": "nod_yes",
			"rosa_dir": "left",
			"rosa_anim": "meeting_gesture",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.26, 1.26),
			"cam_dur": 0.55,
		},
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "determined",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "relieved",
			"text": "Thank you, Aling Rosa. I'll get the farm back on its feet first—and once I've tended the beds, I'd like to talk more about Kuya.",
			"mc_dir": "right",
			"mc_anim": "greet",
			"rosa_dir": "left",
			"rosa_anim": "idle",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.24, 1.24),
			"cam_dur": 0.45,
		},
	]


func _build_cs_mq01_02_beats(mc_id: String) -> Array[Dictionary]:
	var mc_name := GameStateManager.mc_name
	var rosa_pos := _active_rosa.global_position
	# Pick a verified walkable approach anchor beside Aling Rosa (never overlapping)
	var mc_on_left := _player.global_position.x <= rosa_pos.x
	var mc_anchor := rosa_pos + (Vector2(-38.0, 4.0) if mc_on_left else Vector2(38.0, 4.0))
	mc_anchor.x = clampf(mc_anchor.x, 120.0, 860.0)
	mc_anchor.y = clampf(mc_anchor.y, 160.0, 740.0)
	var mid_cam := (rosa_pos + mc_anchor) * 0.5 + Vector2(0.0, 34.0)
	var crops_focus := _compute_planted_pechay_center()
	var fence_focus := _fence_anchor + Vector2(0.0, 22.0)
	var progress_pan := mid_cam.lerp(fence_focus * 0.5 + crops_focus * 0.5, 0.28)
	progress_pan.y = clampf(progress_pan.y, mid_cam.y - 12.0, mid_cam.y + 18.0)
	var east_glance := Vector2(minf(mid_cam.x + 68.0, 780.0), mid_cam.y)
	var mc_dir := "right" if mc_anchor.x < rosa_pos.x else "left"
	var rosa_dir := "left" if mc_dir == "right" else "right"

	return [
		# 01: Aling Rosa praises the farm progress; camera briefly pans smoothly over repaired fence & planted crops
		{
			"kind": "dialogue",
			"speaker": "Aling Rosa",
			"speaker_side": "right",
			"mc_id": mc_id,
			"mc_emotion": "neutral",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "You've done quite a lot for the farm already. Elias would be proud to see it looking this way again.",
			"stage_mc_pos": mc_anchor,
			"mc_dir": mc_dir,
			"mc_anim": "idle",
			"rosa_dir": rosa_dir,
			"rosa_anim": "conversation",
			"cam_pos": progress_pan,
			"cam_zoom": Vector2(1.16, 1.16),
			"cam_dur": 1.25,
			"slide_portraits": true,
		},
		# 02: Return to balanced two-character framing as MC reflects on Kuya Elias
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "sad",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "Thank you, Aling Rosa. I just wish Kuya were here.",
			"mc_dir": mc_dir,
			"mc_anim": "concern",
			"rosa_dir": rosa_dir,
			"rosa_anim": "idle",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.26, 1.26),
			"cam_dur": 0.95,
		},
		# 03: Rosa recalls Elias's reputation in the barangay
		{
			"kind": "dialogue",
			"speaker": "Aling Rosa",
			"speaker_side": "right",
			"mc_id": mc_id,
			"mc_emotion": "neutral",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "Your brother was well known in our barangay. He often helped the farmers and brought his harvest to the market.",
			"mc_dir": mc_dir,
			"mc_anim": "idle",
			"rosa_dir": rosa_dir,
			"rosa_anim": "conversation",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.28, 1.28),
			"cam_dur": 0.65,
		},
		# 04: MC asks if the villagers know what happened
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "concerned",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "neutral",
			"text": "Do you think the villagers know anything about what happened to him?",
			"mc_dir": mc_dir,
			"mc_anim": "talk",
			"rosa_dir": rosa_dir,
			"rosa_anim": "idle",
			"cam_pos": mid_cam + Vector2(0.0, -2.0),
			"cam_zoom": Vector2(1.30, 1.30),
			"cam_dur": 0.55,
		},
		# 05: Rosa shares cautious, unverified community sentiment
		{
			"kind": "dialogue",
			"speaker": "Aling Rosa",
			"speaker_side": "right",
			"mc_id": mc_id,
			"mc_emotion": "concerned",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "concerned",
			"text": "Some are worried, while others have their own ideas. People have been talking, but no one knows the whole story.",
			"mc_dir": mc_dir,
			"mc_anim": "concern",
			"rosa_dir": rosa_dir,
			"rosa_anim": "conversation",
			"cam_pos": mid_cam + Vector2(0.0, -2.0),
			"cam_zoom": Vector2(1.30, 1.30),
			"cam_dur": 0.55,
		},
		# 06: MC expresses resolve to hear the villagers
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "determined",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "concerned",
			"text": "I would like to hear what they have to say.",
			"mc_dir": mc_dir,
			"mc_anim": "nod_yes",
			"rosa_dir": rosa_dir,
			"rosa_anim": "idle",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.28, 1.28),
			"cam_dur": 0.55,
		},
		# 07: Rosa invites MC to Barangay Village with a gentle glance east
		{
			"kind": "dialogue",
			"speaker": "Aling Rosa",
			"speaker_side": "right",
			"mc_id": mc_id,
			"mc_emotion": "determined",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "Come visit our barangay whenever you're ready. I'll introduce you to the people there. Perhaps together, we can find some answers.",
			"mc_dir": mc_dir,
			"mc_anim": "idle",
			"rosa_dir": "right",
			"rosa_anim": "meeting_gesture",
			"cam_pos": east_glance,
			"cam_zoom": Vector2(1.22, 1.22),
			"cam_dur": 0.90,
		},
		# 08: MC thanks Aling Rosa warmly
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "happy",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "Maraming salamat po, Aling Rosa.",
			"mc_dir": mc_dir,
			"mc_anim": "greet",
			"rosa_dir": rosa_dir,
			"rosa_anim": "idle",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.24, 1.24),
			"cam_dur": 0.70,
		},
		# 09: Aling Rosa's warm farewell before turning naturally east toward the village exit
		{
			"kind": "dialogue",
			"speaker": "Aling Rosa",
			"speaker_side": "right",
			"mc_id": mc_id,
			"mc_emotion": "relieved",
			"npc_id": "PAM-ALING-ROSA",
			"npc_emotion": "happy",
			"text": "Take care of yourself, anak. I'll see you in the village.",
			"mc_dir": mc_dir,
			"mc_anim": "idle",
			"rosa_dir": rosa_dir,
			"rosa_anim": "conversation",
			"cam_pos": mid_cam,
			"cam_zoom": Vector2(1.22, 1.22),
			"cam_dur": 0.65,
		},
	]


func _build_cs_mq01_03_beats(mc_id: String) -> Array[Dictionary]:
	var mc_name := GameStateManager.mc_name
	var crops_focus := _compute_planted_pechay_center()
	var fence_focus := _fence_anchor + Vector2(0.0, 26.0)
	var earned_overview := (fence_focus + crops_focus + _reflection_anchor) / 3.0

	return [
		# 00-07s: MC stops at reflection anchor and looks toward actual repaired fence
		{
			"kind": "camera_pan",
			"stage_mc_pos": _reflection_anchor,
			"mc_dir": "up",
			"mc_anim": "idle",
			"cam_pos": fence_focus,
			"cam_zoom": Vector2(1.24, 1.24),
			"cam_dur": 1.35,
			"hold_sec": 0.90,
			"sun_alpha": 0.14,
		},
		# 07-16s: Show aged promise letter insert & MC thoughtful portrait
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "sad",
			"npc_id": "",
			"text": "You never gave up on our promise, Kuya. Neither will I.",
			"mc_dir": "down",
			"mc_anim": "read_document",
			"cam_pos": _reflection_anchor + Vector2(0.0, -14.0),
			"cam_zoom": Vector2(1.30, 1.30),
			"cam_dur": 0.90,
			"show_letter": true,
			"slide_portraits": true,
			"sun_alpha": 0.22,
		},
		# 16-25s: Return camera to actual planted starter pechay & repaired farm; modest earned improvement
		{
			"kind": "dialogue",
			"speaker": mc_name,
			"speaker_side": "left",
			"mc_id": mc_id,
			"mc_emotion": "determined",
			"npc_id": "",
			"text": "I'll take care of this place. And I'll find you.",
			"mc_dir": "down",
			"mc_anim": "determined",
			"cam_pos": crops_focus + Vector2(36.0, 22.0),
			"cam_zoom": Vector2(1.16, 1.16),
			"cam_dur": 1.05,
			"show_letter": false,
			"sun_alpha": 0.18,
		},
		# 25-35s: Hold on modest improvement, settle camera back to player & display chapter complete card
		{
			"kind": "chapter_card",
			"mc_dir": "down",
			"mc_anim": "idle",
			"cam_pos": earned_overview.lerp(_reflection_anchor, 0.55),
			"cam_zoom": Vector2(1.15, 1.15),
			"cam_dur": 0.85,
			"card_title": "MAIN QUEST COMPLETED",
			"card_sub": "Main Quest 1 — The Silent Farm  •  Barangay Village Unlocked",
			"hold_sec": 2.10,
		},
	]


func _compute_planted_pechay_center() -> Vector2:
	if _farm_grid and is_instance_valid(_farm_grid):
		var acc := Vector2.ZERO
		var cnt := 0
		for cell: Vector2i in QuestManager.MQ1_DESIGNATED_SOIL_CELLS:
			acc += _farm_grid.get_cell_center(cell)
			cnt += 1
		if cnt > 0:
			return acc / float(cnt)
	return Vector2(223.0, 576.0)


# ============================================================================
# BEAT EXECUTION ENGINE
# ============================================================================
func _next_beat() -> void:
	if not is_playing() or _finishing:
		return
	_beat_idx += 1
	if _beat_idx >= _beats.size():
		_finish_scene(false)
		return

	var b: Dictionary = _beats[_beat_idx]
	cutscene_beat_changed.emit(_active_scene_id, _beat_idx, _beats.size())

	# 1. Actor staging & canonical animations
	if b.has("mc_emote") and _player and is_instance_valid(_player) and _player.has_method("show_reaction_emote"):
		_player.show_reaction_emote(str(b["mc_emote"]), 0.90)
	if b.has("sfx"):
		PamanaUITheme.play_sfx(str(b["sfx"]))

	if b.has("stage_mc_pos") and _player and is_instance_valid(_player):
		var target_mc := b["stage_mc_pos"] as Vector2
		var move_delay := float(b.get("mc_move_delay", 0.0))
		var end_anim := str(b.get("mc_end_anim", b.get("mc_anim", "idle")))
		if _player.global_position.distance_to(target_mc) > 4.0:
			if move_delay > 0.01 and not PamanaUITheme._is_reduced_motion():
				_player.play_cutscene_anim(str(b.get("mc_anim", "idle")), str(b.get("mc_dir", _player.facing)), false)
				var move_dur := clampf(_player.global_position.distance_to(target_mc) / 76.0, 0.25, 0.75)
				var tw_p := _new_tween()
				tw_p.tween_interval(move_delay)
				tw_p.tween_callback(func():
					if _player and is_instance_valid(_player):
						_player.face_toward(target_mc)
						_player.play_cutscene_anim("walk", _player.facing, true)
				)
				tw_p.tween_property(_player, "global_position", target_mc, move_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tw_p.tween_callback(func():
					if _player and is_instance_valid(_player):
						_player.play_cutscene_anim(end_anim, str(b.get("mc_dir", _player.facing)), true)
				)
			else:
				_player.face_toward(target_mc)
				_player.play_cutscene_anim("walk", _player.facing, true)
				var move_dur := clampf(_player.global_position.distance_to(target_mc) / 92.0, 0.18, 0.70)
				var tw_p := _new_tween()
				tw_p.tween_property(_player, "global_position", target_mc, move_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				tw_p.tween_callback(func():
					if _player and is_instance_valid(_player):
						_player.play_cutscene_anim(end_anim, str(b.get("mc_dir", _player.facing)), true)
				)
		else:
			_player.play_cutscene_anim(end_anim, str(b.get("mc_dir", _player.facing)), true)
	elif _player and is_instance_valid(_player) and b.has("mc_anim"):
		_player.play_cutscene_anim(str(b.get("mc_anim", "idle")), str(b.get("mc_dir", _player.facing)), true)

	if b.has("stage_rosa_pos") and _active_rosa and is_instance_valid(_active_rosa):
		var target_r := b["stage_rosa_pos"] as Vector2
		if _active_rosa.global_position.distance_to(target_r) > 4.0:
			_active_rosa.face_toward(target_r)
			_active_rosa.play_cutscene_pose("walk", _active_rosa.facing)
			var r_dur := float(b.get("rosa_move_dur", clampf(_active_rosa.global_position.distance_to(target_r) / 72.0, 0.25, 1.1)))
			if PamanaUITheme._is_reduced_motion():
				r_dur = 0.20
			var tw_r := _new_tween()
			tw_r.tween_property(_active_rosa, "global_position", target_r, r_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw_r.tween_callback(func():
				if _active_rosa and is_instance_valid(_active_rosa):
					_active_rosa.play_cutscene_pose(str(b.get("rosa_anim", "idle")), str(b.get("rosa_dir", _active_rosa.facing)))
			)
		else:
			_active_rosa.play_cutscene_pose(str(b.get("rosa_anim", "idle")), str(b.get("rosa_dir", _active_rosa.facing)))
	elif _active_rosa and is_instance_valid(_active_rosa) and b.has("rosa_anim"):
		_active_rosa.play_cutscene_pose(str(b.get("rosa_anim", "idle")), str(b.get("rosa_dir", _active_rosa.facing)))

	# 2. Smooth camera choreography (clamped strictly to Map 01A limits) + optional brief shake
	if b.has("cam_pos"):
		_glide_camera(
			b["cam_pos"] as Vector2,
			b.get("cam_zoom", Vector2(1.20, 1.20)) as Vector2,
			float(b.get("cam_dur", 0.70))
		)
	if b.has("camera_shake_amp"):
		_apply_subtle_camera_shake(float(b["camera_shake_amp"]), float(b.get("camera_shake_dur", 0.26)))

	# 3. Subtle warm sunlight veil
	if b.has("sun_alpha"):
		var tw_s := _new_tween()
		tw_s.tween_property(_sun_wash, "modulate:a", float(b["sun_alpha"]), 0.65)

	# 4. Aged Promise Letter Insert toggle (CS_MQ01_03)
	var want_letter := bool(b.get("show_letter", false))
	_set_letter_visible(want_letter)

	# 5. Dispatch beat type
	var kind := str(b.get("kind", "dialogue"))
	if kind == "camera_pan":
		_dlg_panel.visible = false
		_left_portrait_box.visible = false
		_right_portrait_box.visible = false
		_chapter_card.visible = false
		_waiting_for_advance = false
		var wait_dur := float(b.get("cam_dur", 1.0)) + float(b.get("hold_sec", 0.6))
		if PamanaUITheme._is_reduced_motion():
			wait_dur = 0.35
		_beat_hold_timer = wait_dur
		return

	if kind == "chapter_card":
		_dlg_panel.visible = false
		_left_portrait_box.visible = false
		_right_portrait_box.visible = false
		_show_chapter_card(str(b.get("card_title", "")), str(b.get("card_sub", "")), float(b.get("hold_sec", 2.0)))
		return

	# Dialogue beat
	_chapter_card.visible = false
	_present_dialogue_beat(b)


func _present_dialogue_beat(b: Dictionary) -> void:
	var mc_id := str(b.get("mc_id", GameStateManager.get_mc_char_id()))
	var mc_emo := str(b.get("mc_emotion", "neutral"))
	var npc_id := str(b.get("npc_id", ""))
	var npc_emo := str(b.get("npc_emotion", "neutral"))
	var side := str(b.get("speaker_side", "left"))
	var slide := bool(b.get("slide_portraits", false))

	var mc_tex := CharacterLibrary.get_portrait(mc_id, mc_emo)
	_left_portrait_tex.texture = mc_tex
	_left_portrait_box.visible = (mc_tex != null)

	var npc_tex: Texture2D = CharacterLibrary.get_portrait(npc_id, npc_emo) if not npc_id.is_empty() else null
	_right_portrait_tex.texture = npc_tex
	_right_portrait_box.visible = (npc_tex != null)

	if slide and not PamanaUITheme._is_reduced_motion():
		if _left_portrait_box.visible:
			_left_portrait_box.position = LEFT_PORTRAIT_HOME + Vector2(-46.0, 0.0)
			var tw_l := _new_tween()
			tw_l.tween_property(_left_portrait_box, "position", LEFT_PORTRAIT_HOME, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if _right_portrait_box.visible:
			_right_portrait_box.position = RIGHT_PORTRAIT_HOME + Vector2(46.0, 0.0)
			var tw_r := _new_tween()
			tw_r.tween_property(_right_portrait_box, "position", RIGHT_PORTRAIT_HOME, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_left_portrait_box.position = LEFT_PORTRAIT_HOME
		_right_portrait_box.position = RIGHT_PORTRAIT_HOME

	# Active speaker lit & subtly raised; listener dimmed cleanly (4.7_polished style)
	var left_lit := (side == "left") or not _right_portrait_box.visible
	var right_lit := (side == "right") and _right_portrait_box.visible
	var tw_f := _new_tween()
	tw_f.set_parallel(true)
	if _left_portrait_box.visible:
		tw_f.tween_property(_left_portrait_box, "modulate", PORTRAIT_LIT if left_lit else PORTRAIT_DIM, 0.18)
	if _right_portrait_box.visible:
		tw_f.tween_property(_right_portrait_box, "modulate", PORTRAIT_LIT if right_lit else PORTRAIT_DIM, 0.18)

	_dlg_panel.visible = true
	var sp := str(b.get("speaker", ""))
	_dlg_speaker_lbl.text = sp
	_dlg_speaker_tab.visible = not sp.is_empty()
	_dlg_speaker_tab.position = Vector2(376, 214) if side == "right" else Vector2(114, 214)

	_full_text = str(b.get("text", ""))
	_dlg_text_lbl.text = _full_text
	_shown_chars = 0.0
	var cps := _get_cps()
	if cps >= 1000.0 or PamanaUITheme._is_reduced_motion() or _full_text.is_empty():
		_is_typing = false
		_dlg_text_lbl.visible_characters = -1
		_dlg_cont_icon.visible = true
		_dlg_hint_lbl.text = "[E / Space / Click] Continue"
	else:
		_is_typing = true
		_dlg_text_lbl.visible_characters = 0
		_dlg_cont_icon.visible = false
		_dlg_hint_lbl.text = "[E / Space / Click] Complete"
	_waiting_for_advance = true


func _complete_typing() -> void:
	_is_typing = false
	_dlg_text_lbl.visible_characters = -1
	_dlg_cont_icon.visible = true
	_dlg_hint_lbl.text = "[E / Space / Click] Continue"


func _show_chapter_card(title_txt: String, sub_txt: String, hold_sec: float) -> void:
	_chapter_title_lbl.text = title_txt
	_chapter_sub_lbl.text = sub_txt
	_chapter_card.visible = true
	_chapter_card.modulate.a = 0.0
	_waiting_for_advance = true
	PamanaUITheme.play_sfx("success")
	var tw := _new_tween()
	tw.tween_property(_chapter_card, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	_beat_hold_timer = hold_sec + 0.55


func _set_letter_visible(show_letter: bool) -> void:
	if show_letter:
		var body_txt := (
			"To my younger sibling %s,\n\n"
			+ "The roof leaks when the rains come, and the north fence still leans after the storm—but this soil remembers every hand that cares for it.\n\n"
			+ "Come home whenever you're ready. Our promise still stands."
		) % GameStateManager.mc_name
		PamanaUITheme.set_parchment_document_content(
			_letter_doc_refs,
			"ELIAS'S PROMISE LETTER",
			body_txt,
			"— Kuya Elias"
		)
		_letter_panel.visible = true
		_letter_panel.modulate.a = 0.0
		PamanaUITheme.play_sfx("page")
		var tw := _new_tween()
		tw.tween_property(_letter_panel, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	elif _letter_panel.visible:
		var tw := _new_tween()
		tw.tween_property(_letter_panel, "modulate:a", 0.0, 0.30)
		tw.tween_callback(func(): _letter_panel.visible = false)


# ============================================================================
# SINGLE IDEMPOTENT FINISH / SKIP TRANSACTION (Appendix H)
# ============================================================================
func _finish_scene(skipped: bool) -> void:
	if _finishing or _active_scene_id.is_empty():
		return
	_finishing = true
	var sid := _active_scene_id
	_kill_active_tweens()
	_stop_cue_music(0.70 if not skipped else 0.20)

	# Apply authorized narrative state commit EXACTLY ONCE (normal & skip parity!)
	_commit_finish_transaction(sid)

	# Smoothly settle camera back to player & open letterbox
	_dlg_panel.visible = false
	_left_portrait_box.visible = false
	_right_portrait_box.visible = false
	_letter_panel.visible = false
	_chapter_card.visible = false
	_sun_wash.modulate.a = 0.0

	if not skipped and not PamanaUITheme._is_reduced_motion():
		_animate_letterbox(false)
		_settle_camera_back(0.45)
		await get_tree().create_timer(0.46).timeout

	var rosa_for_walkback := _active_rosa if sid == "CS_MQ01_ROSA_INTRO" else null
	var rosa_for_departure := _active_rosa if sid == "CS_MQ01_02" else null
	if sid == "CS_MQ01_ROSA_INTRO" or sid == "CS_MQ01_02":
		_active_rosa = null # Hand off cleanly to post-cutscene return or east-path departure

	_restore_world_snapshot()

	if rosa_for_walkback and is_instance_valid(rosa_for_walkback):
		if skipped:
			rosa_for_walkback.global_position = Vector2(426.0, 368.0)
			rosa_for_walkback.restore_from_cutscene()
			rosa_for_walkback.facing = "right"
			rosa_for_walkback.default_facing = "right"
		else:
			rosa_for_walkback.walk_cutscene_return_to(
				[Vector2(540.0, 368.0), Vector2(426.0, 368.0)],
				"right",
				"reading_records"
			)
	elif rosa_for_departure and is_instance_valid(rosa_for_departure):
		if skipped:
			rosa_for_departure.restore_from_cutscene()
			rosa_for_departure.set("_cutscene_departed", true)
			rosa_for_departure.is_present = false
			rosa_for_departure.visible = false
			rosa_for_departure.current_slot_id = "rosa_departed"
		else:
			# Natural walk along verified obstacle-free east lane out the Barangay Village exit
			rosa_for_departure.walk_cutscene_exit_to(
				[Vector2(690.0, 380.0), Vector2(852.0, 380.0), Vector2(972.0, 380.0)],
				"rosa_departed"
			)

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("pop_cinematic_snapshot"):
		am.call("pop_cinematic_snapshot")

	visible = false
	_active_scene_id = ""
	_finishing = false
	TimeManager.remove_pause_reason("cutscene_" + sid)

	if _on_state_refresh.is_valid():
		_on_state_refresh.call()
	if _hud and is_instance_valid(_hud):
		_hud.refresh()
		if sid == "CS_INTRO_02":
			_hud.show_toast("Subquest 1.1 Active: Enter Elias's farmhouse [E] to search for clues.")
		elif sid == "CS_MQ01_ROSA_INTRO":
			if QuestManager.is_subquest_completed("1.1"):
				_hud.show_toast("Aling Rosa is nearby! Next: Clear yard debris, gather wood & repair the north fence (1.2).")
			else:
				_hud.show_toast("You met Aling Rosa! Finish inspecting the farmhouse or tend the yard.")
		elif sid == "CS_MQ01_02":
			_hud.show_toast("Aling Rosa is heading back to Barangay Village. Return to the farmhouse reflection marker.")
		elif sid == "CS_MQ01_03":
			_hud.show_toast("Main Quest 1 Completed! Barangay Village unlocked — visit Aling Rosa and meet the community.")

	# Persist durable flags cleanly (never alters crop growth or day/time)
	if _world and _world.has_method("sync_farm_plots_to_router"):
		_world.call("sync_farm_plots_to_router")
	GameStateManager.save_game(false, _player)

	cutscene_finished.emit(sid, skipped)


func _commit_finish_transaction(scene_id: String) -> void:
	var idemp_key := "%s#%d" % [scene_id, _attempt_id]
	if _committed_keys.has(idemp_key):
		return
	_committed_keys[idemp_key] = true
	GameStateManager.clear_pending_cutscene()

	if scene_id == "CS_INTRO_02":
		if not GameStateManager.has_played_cutscene("CS_INTRO_02"):
			GameStateManager.mark_cutscene_played("CS_INTRO_02")
		var cc := get_node_or_null("/root/CinematicCoordinator")
		if cc:
			cc.completed_scenes["CS_INTRO_02"] = true
			if cc.has_method("clear_pending_scene"):
				cc.call("clear_pending_scene", "CS_INTRO_02")
		if QuestManager.current_subquest_id.is_empty() and not QuestManager.is_subquest_completed("1.1"):
			QuestManager.activate_subquest("1.1")
	elif scene_id == "CS_MQ01_ROSA_INTRO":
		if not GameStateManager.has_played_cutscene("CS_MQ01_ROSA_INTRO"):
			GameStateManager.mark_cutscene_played("CS_MQ01_ROSA_INTRO")
		GameStateManager.mq1_state["rosa_intro_done"] = true
		GameStateManager.mark_npc_first_meeting("aling_rosa")
		QuestManager.set_objective_flag("mq1_rosa_intro_done", true)
	elif scene_id == "CS_MQ01_02":
		if not GameStateManager.has_played_cutscene("CS_MQ01_02"):
			GameStateManager.mark_cutscene_played("CS_MQ01_02")
		var cc := get_node_or_null("/root/CinematicCoordinator")
		if cc:
			cc.completed_scenes["CS_MQ01_02"] = true
		GameStateManager.mq1_state["cs_mq01_02_done"] = true
		GameStateManager.mq1_state["rosa_met"] = true
		GameStateManager.mq1_state["rosa_departed_to_barangay"] = true
		GameStateManager.quest_overrides["mq1_rosa_visit_done"] = true
		InventoryManager.log_evidence(
			"ev_rosa_warning",
			"Aling Rosa's Testimony",
			"Aling Rosa remembers Elias helping his neighbors, says something troubled him lately, and notes people in the barangay have differing accounts."
		)
		QuestManager.complete_subquest("1.4")
		# Village gate intentionally remains LOCKED until CS_MQ01_03 commits!
	elif scene_id == "CS_MQ01_03":
		# Preserves exact starter crop state & repaired fence; unlocks village & activates SQ 2.1 once.
		QuestManager.commit_mq1_finale()
		var cc := get_node_or_null("/root/CinematicCoordinator")
		if cc:
			cc.completed_scenes["CS_MQ01_03"] = true


# ============================================================================
# CAMERA & WORLD SNAPSHOT / RESTORE
# ============================================================================
func _snapshot_camera() -> void:
	_cam_snapshot.clear()
	if not _player or not _player.cam:
		return
	var cam := _player.cam
	_cam_snapshot = {
		"top_level": cam.top_level,
		"pos": cam.position,
		"global_pos": cam.get_screen_center_position(),
		"zoom": cam.zoom,
		"smoothing": cam.position_smoothing_enabled,
		"ll": cam.limit_left,
		"lt": cam.limit_top,
		"lr": cam.limit_right,
		"lb": cam.limit_bottom,
	}
	cam.top_level = true
	cam.position_smoothing_enabled = false
	cam.global_position = _cam_snapshot["global_pos"] as Vector2


var _cam_tween: Tween = null


func _glide_camera(target_pos: Vector2, target_zoom: Vector2, dur: float) -> void:
	if not _player or not _player.cam:
		return
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
		_cam_tween = null
	var cam := _player.cam
	var clamped := _clamp_camera_target(target_pos, target_zoom)
	if dur <= 0.02 or PamanaUITheme._is_reduced_motion():
		cam.global_position = clamped
		cam.zoom = target_zoom
		return
	_cam_tween = _new_tween()
	_cam_tween.set_parallel(true)
	_cam_tween.tween_property(cam, "global_position", clamped, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(cam, "zoom", target_zoom, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _apply_subtle_camera_shake(amplitude: float = 3.0, duration: float = 0.26) -> void:
	## Brief subtle camera shake respecting SettingsManager.reduced_motion.
	if PamanaUITheme._is_reduced_motion() or not _player or not _player.cam:
		return
	var cam := _player.cam
	var tw := _new_tween()
	var steps := 6
	var step_t := maxf(0.02, duration / float(steps))
	for i in range(steps):
		var decay := 1.0 - (float(i) / float(steps))
		var sign_x := 1.0 if (i % 2 == 0) else -1.0
		var sign_y := -0.6 if (i % 3 == 0) else 0.5
		tw.tween_property(cam, "offset", Vector2(sign_x * amplitude * decay, sign_y * amplitude * 0.65 * decay), step_t)
	tw.tween_property(cam, "offset", Vector2.ZERO, 0.04)


func _settle_camera_back(dur: float) -> void:
	if not _player or not _player.cam or _cam_snapshot.is_empty():
		return
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
		_cam_tween = null
	var cam := _player.cam
	var home_zoom := _cam_snapshot.get("zoom", Vector2(1.15, 1.15)) as Vector2
	var home_pos := _clamp_camera_target(_player.global_position, home_zoom)
	_cam_tween = _new_tween()
	_cam_tween.set_parallel(true)
	_cam_tween.tween_property(cam, "global_position", home_pos, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(cam, "zoom", home_zoom, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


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


func _restore_world_snapshot() -> void:
	if _player and is_instance_valid(_player):
		_player.restore_after_cutscene()
		_player.set_physics_process(true)
		if _player.cam and not _cam_snapshot.is_empty():
			var cam := _player.cam
			cam.top_level = bool(_cam_snapshot.get("top_level", false))
			cam.offset = Vector2.ZERO
			cam.position = _cam_snapshot.get("pos", Vector2.ZERO) as Vector2
			cam.zoom = _cam_snapshot.get("zoom", Vector2(1.15, 1.15)) as Vector2
			cam.limit_left = int(_cam_snapshot.get("ll", -16))
			cam.limit_top = int(_cam_snapshot.get("lt", -16))
			cam.limit_right = int(_cam_snapshot.get("lr", 1028))
			cam.limit_bottom = int(_cam_snapshot.get("lb", 910))
			cam.position_smoothing_enabled = bool(_cam_snapshot.get("smoothing", true))
			cam.reset_smoothing()
	_cam_snapshot.clear()

	if _active_rosa and is_instance_valid(_active_rosa):
		_active_rosa.restore_from_cutscene()
	_active_rosa = null

	if _hud and is_instance_valid(_hud):
		_hud.visible = _hud_was_visible


# ============================================================================
# PROCESS & INPUT ROUTING
# ============================================================================
func _process(delta: float) -> void:
	if not is_playing() or _finishing:
		return

	if _skip_armed_timer > 0.0:
		_skip_armed_timer -= delta
		if _skip_armed_timer <= 0.0 and _hint_lbl:
			_hint_lbl.text = "E / Space / Click: next   •   Esc: skip"

	if _beat_hold_timer > 0.0:
		_beat_hold_timer -= delta
		if _beat_hold_timer <= 0.0:
			_waiting_for_advance = false
			_next_beat()
			return

	if _is_typing:
		_shown_chars += delta * _get_cps()
		var cnt := int(_shown_chars)
		if cnt >= _full_text.length():
			_complete_typing()
		else:
			_dlg_text_lbl.visible_characters = cnt
	elif _dlg_cont_icon and _dlg_cont_icon.visible and not PamanaUITheme._is_reduced_motion():
		_bob_t += delta * 5.2
		_dlg_cont_icon.position.y = sin(_bob_t) * 1.5


func _input(event: InputEvent) -> void:
	if not is_playing() or _finishing:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if _skip_armed_timer > 0.0:
				trigger_skip()
			else:
				_skip_armed_timer = 2.0
				_hint_lbl.text = "Press Esc again to skip cutscene"
			return
		if kc in [KEY_E, KEY_SPACE, KEY_ENTER]:
			get_viewport().set_input_as_handled()
			advance_step()
			return
		# Block gameplay movement/hotkeys during active cutscene
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp := (event as InputEventMouseButton).position
		if _skip_btn and _skip_btn.get_global_rect().has_point(mp):
			return
		get_viewport().set_input_as_handled()
		advance_step()


func _get_cps() -> float:
	var ml := Engine.get_main_loop() as SceneTree
	var sm := ml.root.get_node_or_null("SettingsManager") if ml else null
	if sm and sm.has_method("get_text_cps"):
		return float(sm.call("get_text_cps"))
	return 36.0


func _new_tween() -> Tween:
	var tw := create_tween()
	_active_tweens.append(tw)
	return tw


func _kill_active_tweens() -> void:
	for tw: Tween in _active_tweens:
		if tw and tw.is_valid():
			tw.kill()
	_active_tweens.clear()


# ============================================================================
# UI CONSTRUCTION (PAMANA v2 Heritage C11/C12 + 4.7_polished Cinema Layout)
# ============================================================================
func _build_ui() -> void:
	_root = Control.new()
	_root.name = "MQ1CutsceneRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# Warm golden atmospheric wash (subtle, only during reflection beats)
	_sun_wash = ColorRect.new()
	_sun_wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sun_wash.color = Color(1.0, 0.90, 0.62, 1.0)
	_sun_wash.modulate.a = 0.0
	_sun_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_sun_wash)

	# Top & bottom cinema letterbox bars with rice-gold accent hairline
	_top_bar = ColorRect.new()
	_top_bar.position = Vector2(0, -TOP_BAR_H)
	_top_bar.size = Vector2(VIEW_W, TOP_BAR_H)
	_top_bar.color = Color("#0c1712", 0.96)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_bar)

	_top_accent = ColorRect.new()
	_top_accent.position = Vector2(0, TOP_BAR_H - 1)
	_top_accent.size = Vector2(VIEW_W, 1)
	_top_accent.color = Color("#d89a3c", 0.85)
	_top_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_top_accent)

	_scene_tag_lbl = Label.new()
	_scene_tag_lbl.position = Vector2(12, 6)
	_scene_tag_lbl.size = Vector2(276, 14)
	PamanaUITheme.apply_heritage_label(_scene_tag_lbl, "bold", 8, PamanaUITheme.COLOR_GOLD, 1)
	_top_bar.add_child(_scene_tag_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.position = Vector2(294, 6)
	_hint_lbl.size = Vector2(262, 14)
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	PamanaUITheme.apply_heritage_label(_hint_lbl, "italic", 7, Color("#d8ccb0"), 0)
	_top_bar.add_child(_hint_lbl)

	_skip_btn = Button.new()
	_skip_btn.position = Vector2(564, 4)
	_skip_btn.size = Vector2(66, 18)
	_skip_btn.text = "Skip [Esc]"
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color("#1c3327")
	sb_n.border_color = Color("#d89a3c")
	sb_n.set_border_width_all(1)
	sb_n.set_corner_radius_all(3)
	sb_n.content_margin_left = 4
	sb_n.content_margin_right = 4
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color("#2a4a38")
	sb_h.border_color = PamanaUITheme.COLOR_GOLD
	_skip_btn.add_theme_stylebox_override("normal", sb_n)
	_skip_btn.add_theme_stylebox_override("hover", sb_h)
	_skip_btn.add_theme_stylebox_override("pressed", sb_h)
	_skip_btn.add_theme_stylebox_override("focus", sb_h)
	_skip_btn.add_theme_font_size_override("font_size", 7)
	_skip_btn.add_theme_color_override("font_color", PamanaUITheme.COLOR_GOLD)
	_skip_btn.pressed.connect(trigger_skip)
	_top_bar.add_child(_skip_btn)

	_bot_bar = ColorRect.new()
	_bot_bar.position = Vector2(0, VIEW_H)
	_bot_bar.size = Vector2(VIEW_W, BOT_BAR_H)
	_bot_bar.color = Color("#0c1712", 0.96)
	_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bot_bar)

	var bot_accent := ColorRect.new()
	bot_accent.position = Vector2(0, 0)
	bot_accent.size = Vector2(VIEW_W, 1)
	bot_accent.color = Color("#d89a3c", 0.65)
	bot_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bot_bar.add_child(bot_accent)

	# Dual Expressive Portraits (Left = MC, Right = Aling Rosa)
	_left_portrait_box = _make_portrait_box("LeftPortraitBox", LEFT_PORTRAIT_HOME)
	_left_portrait_tex = _left_portrait_box.get_node("InnerHost/PortraitTex") as TextureRect
	_root.add_child(_left_portrait_box)

	_right_portrait_box = _make_portrait_box("RightPortraitBox", RIGHT_PORTRAIT_HOME)
	_right_portrait_tex = _right_portrait_box.get_node("InnerHost/PortraitTex") as TextureRect
	_root.add_child(_right_portrait_box)

	# Aged Promise Letter Insert (CS_MQ01_03 — Margin-calibrated Heritage Parchment Card)
	_letter_doc_refs = PamanaUITheme.build_parchment_document_card(
		"PromiseLetterInsert",
		Vector2(158, 30),
		Vector2(324, 184),
		"ELIAS'S PROMISE LETTER"
	)
	_letter_panel = _letter_doc_refs["panel"] as Control
	_letter_body = _letter_doc_refs["body_lbl"] as Label
	_root.add_child(_letter_panel)

	# Heritage C11 Dialogue Dock
	_dlg_panel = Control.new()
	_dlg_panel.name = "CinematicDialogueDock"
	_dlg_panel.position = Vector2(0, 0)
	_dlg_panel.size = Vector2(VIEW_W, VIEW_H)
	_dlg_panel.visible = false
	_dlg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_dlg_panel)

	var box_host := Control.new()
	box_host.position = Vector2(96, 230)
	box_host.size = Vector2(448, 100)
	box_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_panel.add_child(box_host)

	var bg_tex := TextureRect.new()
	bg_tex.position = Vector2(12, 10)
	bg_tex.size = Vector2(424, 80)
	bg_tex.texture = PamanaUITheme.load_tex(C11_BACKING)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box_host.add_child(bg_tex)

	var vb := VBoxContainer.new()
	vb.position = Vector2(38, 28)
	vb.size = Vector2(372, 48)
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box_host.add_child(vb)

	_dlg_text_lbl = Label.new()
	_dlg_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_text_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dlg_text_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dlg_text_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	PamanaUITheme.apply_heritage_label(_dlg_text_lbl, "regular", 9, Color("#2a1a10"), 0)
	vb.add_child(_dlg_text_lbl)

	var bot_row := HBoxContainer.new()
	bot_row.alignment = BoxContainer.ALIGNMENT_END
	bot_row.add_theme_constant_override("separation", 4)
	bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bot_row)

	_dlg_hint_lbl = Label.new()
	_dlg_hint_lbl.text = "[E / Space / Click] Continue"
	PamanaUITheme.apply_heritage_label(_dlg_hint_lbl, "italic", 7, Color("#6a4222"), 0)
	bot_row.add_child(_dlg_hint_lbl)

	_dlg_cont_icon = TextureRect.new()
	_dlg_cont_icon.custom_minimum_size = Vector2(11, 11)
	_dlg_cont_icon.texture = PamanaUITheme.load_tex(C01_CONTINUE)
	_dlg_cont_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dlg_cont_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_cont_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bot_row.add_child(_dlg_cont_icon)

	var frame_tex := TextureRect.new()
	frame_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_tex.texture = PamanaUITheme.load_tex(C11_FRAME)
	frame_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_tex.stretch_mode = TextureRect.STRETCH_SCALE
	frame_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box_host.add_child(frame_tex)

	_dlg_speaker_tab = PanelContainer.new()
	_dlg_speaker_tab.position = Vector2(114, 214)
	_dlg_speaker_tab.custom_minimum_size = Vector2(150, 22)
	var np_tex := PamanaUITheme.load_scaled_tex(C11_NAMEPLATE, 0.25)
	if np_tex:
		_dlg_speaker_tab.add_theme_stylebox_override("panel", PamanaUITheme.make_9slice(np_tex, 18, 18, 6, 6, 12, 12, 2, 2))
	else:
		_dlg_speaker_tab.add_theme_stylebox_override("panel", PamanaUITheme.make_panel_style("tooltip"))
	_dlg_panel.add_child(_dlg_speaker_tab)

	_dlg_speaker_lbl = Label.new()
	_dlg_speaker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PamanaUITheme.apply_heritage_label(_dlg_speaker_lbl, "bold", 9, PamanaUITheme.COLOR_GOLD, 2, PamanaUITheme.COLOR_INK)
	_dlg_speaker_tab.add_child(_dlg_speaker_lbl)

	# Stylized Chapter Complete Card (CS_MQ01_03 ending beat)
	_chapter_card = Control.new()
	_chapter_card.name = "ChapterCompleteCard"
	_chapter_card.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chapter_card.visible = false
	_chapter_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_chapter_card)

	var card_veil := ColorRect.new()
	card_veil.position = Vector2(0, 108)
	card_veil.size = Vector2(VIEW_W, 144)
	card_veil.color = Color("#0b1611", 0.80)
	card_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_card.add_child(card_veil)

	var card_top_line := ColorRect.new()
	card_top_line.position = Vector2(96, 108)
	card_top_line.size = Vector2(448, 2)
	card_top_line.color = PamanaUITheme.COLOR_GOLD
	_chapter_card.add_child(card_top_line)

	var card_bot_line := ColorRect.new()
	card_bot_line.position = Vector2(96, 250)
	card_bot_line.size = Vector2(448, 2)
	card_bot_line.color = PamanaUITheme.COLOR_GOLD
	_chapter_card.add_child(card_bot_line)

	var crest := TextureRect.new()
	crest.position = Vector2(268, 114)
	crest.size = Vector2(104, 34)
	crest.texture = PamanaUITheme.load_tex(C01_PALAY_CREST)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chapter_card.add_child(crest)

	_chapter_title_lbl = Label.new()
	_chapter_title_lbl.position = Vector2(40, 152)
	_chapter_title_lbl.size = Vector2(560, 28)
	_chapter_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PamanaUITheme.apply_heritage_label(_chapter_title_lbl, "bold", 16, PamanaUITheme.COLOR_GOLD, 3, Color("#0b1410"))
	_chapter_card.add_child(_chapter_title_lbl)

	var div := TextureRect.new()
	div.position = Vector2(204, 182)
	div.size = Vector2(232, 18)
	div.texture = PamanaUITheme.load_tex(C01_HEADER_DIV)
	div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	div.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_chapter_card.add_child(div)

	_chapter_sub_lbl = Label.new()
	_chapter_sub_lbl.position = Vector2(40, 206)
	_chapter_sub_lbl.size = Vector2(560, 24)
	_chapter_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PamanaUITheme.apply_heritage_label(_chapter_sub_lbl, "italic", 9, PamanaUITheme.COLOR_CREAM, 2, Color("#0b1410"))
	_chapter_card.add_child(_chapter_sub_lbl)


func _make_portrait_box(box_name: String, pos: Vector2) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.name = box_name
	pc.position = pos
	pc.size = Vector2(92, 96)
	pc.custom_minimum_size = Vector2(92, 96)
	pc.visible = false
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxEmpty.new()
	pc.add_theme_stylebox_override("panel", sb)

	var inner_host := Control.new()
	inner_host.name = "InnerHost"
	inner_host.custom_minimum_size = Vector2(92, 96)
	inner_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(inner_host)

	var inner_bg := ColorRect.new()
	inner_bg.position = Vector2(12, 15)
	inner_bg.size = Vector2(68, 68)
	inner_bg.color = Color("#EAD7B0", 0.98)
	inner_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_host.add_child(inner_bg)

	var tex := TextureRect.new()
	tex.name = "PortraitTex"
	tex.position = Vector2(13, 16)
	tex.size = Vector2(66, 66)
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_host.add_child(tex)

	var border := TextureRect.new()
	border.position = Vector2(0, 0)
	border.size = Vector2(92, 96)
	border.texture = PamanaUITheme.load_tex(C11_PORTRAIT_FRAME)
	border.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	border.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	border.stretch_mode = TextureRect.STRETCH_SCALE
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_host.add_child(border)
	return pc


func _animate_letterbox(enter: bool) -> void:
	var top_target := 0.0 if enter else -TOP_BAR_H
	var bot_target := (VIEW_H - BOT_BAR_H) if enter else VIEW_H
	if PamanaUITheme._is_reduced_motion():
		_top_bar.position.y = top_target
		_bot_bar.position.y = bot_target
		return
	var tw := _new_tween()
	tw.set_parallel(true)
	tw.tween_property(_top_bar, "position:y", top_target, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bot_bar, "position:y", bot_target, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


# ============================================================================
# UNIFIED CUTSCENE AUDIO (Routed cleanly via AudioManager — zero local synths)
# ============================================================================
func _build_audio() -> void:
	pass


func _start_cue_music(cue_name: String) -> void:
	# MQ1 scenes already set AudioManager.play_music() directly before calling this;
	# only delegate if AudioManager has no active music cue yet to avoid redundant restarts.
	var ml := Engine.get_main_loop() as SceneTree
	var am := ml.root.get_node_or_null("AudioManager") if ml else null
	if am and am.has_method("play_music") and str(am.get("active_music_cue")).is_empty() and not cue_name.is_empty():
		am.call("play_music", cue_name, 0.75)


func _stop_cue_music(_fade_sec: float = 0.5) -> void:
	# Handled smoothly by AudioManager.pop_cinematic_snapshot() on cutscene exit
	pass
