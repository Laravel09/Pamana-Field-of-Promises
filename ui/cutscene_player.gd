extends CanvasLayer
class_name CutscenePrologueOverlay
## PAMANA Cutscene #1 — "Promise and Separation" (Narrative Prologue)
## Canonical GDD Section III Cutscene #1 with Narrator (Cutscene #1 ONLY),
## live choreographed project characters, orphanage courtyard diorama,
## handwritten letter montage, and phone/SMS years-passing montage.
##
## Strictly uses ONLY canonical characters from res://art/characters/:
##   PAM-CUT-YOUNG-ELIAS, PAM-CUT-YOUNG-MC-MALE / PAM-CUT-YOUNG-MC-FEMALE,
##   PAM-CUT-ADOPTIVE-FATHER, PAM-CUT-ADOPTIVE-MOTHER,
##   PAM-ELIAS, PAM-MC-MALE / PAM-MC-FEMALE.

signal cutscene_finished(skipped: bool)
signal step_changed(step_index: int, total_steps: int)

const TEX_DAWN_LANDSCAPE := "res://art/menu_bg/foundation/clean_landscape_foundation.png"
const TEX_FARM_PANORAMA := "res://art/ui/c16_endings/PAMANA_C16_Source_Restored_Farm_Panorama.png"
const TEX_CLOUD_1 := "res://art/ui/c04_backgrounds/PAMANA_C04_cloud_01.png"
const TEX_CLOUD_2 := "res://art/ui/c04_backgrounds/PAMANA_C04_cloud_02.png"
const TEX_CLOUD_3 := "res://art/ui/c04_backgrounds/PAMANA_C04_cloud_03.png"

const TEX_PALAY_CREST := "res://art/ui/c01_core/PAMANA_C01_panel_crest_palay.png"
const TEX_HEADER_DIV := "res://art/ui/c01_core/PAMANA_C01_header_divider.png"
const TEX_DIAMOND_DIV := "res://art/ui/c01_core/PAMANA_C01_diamond_divider.png"
const TEX_PALAY_FLOURISH := "res://art/ui/c01_core/PAMANA_C01_palay_flourish.png"

# Latest approved V3.0 Category 5 Dialogue & Narration UI assets (matching PamanaDialogueBox 1:1)
const D_DIR := "res://art/dialogue_ui/"
const D_FRAME := D_DIR + "dialogue_frame.png"
const D_BACKING := D_DIR + "dialogue_reading_backing.png"
const D_NARRATION := D_DIR + "dialogue_narration_panel.png"
const D_NAMEPLATE := D_DIR + "dialogue_nameplate.png"
const D_PORTRAIT_FRAME := D_DIR + "dialogue_portrait_frame.png"
const D_CONTINUE := D_DIR + "dialogue_continue_icon.png"
const TEX_PARCHMENT_PAGE := "res://art/ui/c12_journal/PAMANA_C12_parchment_page.png"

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

const TEX_LUSH_GRASS := "res://art/map01a/01_terrain/outer_lush_grass.png"
const TEX_FENCE_WOOD := "res://art/map01a/06_fences_gates/fence_wood_h.png"
const TEX_STONE_WALL := "res://art/map01a/06_fences_gates/stone_wall_low.png"
const TEX_ARCH_LANTERN := "res://art/map01a/06_fences_gates/arch_lantern.png"
const TEX_LANTERN_POST := "res://art/map01a/06_fences_gates/lantern_post.png"
const TEX_TREE_NARRA := "res://art/map01a/07_vegetation/tree_narra_1.png"
const TEX_TREE_MANGO := "res://art/map01a/07_vegetation/tree_mango.png"
const TEX_FLOWERS_PINK := "res://art/map01a/07_vegetation/flower_bed_pink_lg.png"
const TEX_FLOWERS_WHITE := "res://art/map01a/07_vegetation/flower_bed_white_lg.png"
const TEX_BUSH_GREEN := "res://art/map01a/07_vegetation/bush_green.png"
const TEX_BENCH := "res://art/map01a/09_props/bench_backrest.png"
const TEX_ORPHANAGE_HALL := "res://art/map02/03_buildings/santos_house.png"
const TEX_FAMILY_PHOTO := "res://art/map01a/10_interior/family_photo.png"
const TEX_ELIAS_JOURNAL := "res://art/map01a/10_interior/elias_journal.png"

const TEX_SCENE_01_TREE := "res://art/cutscenes/intro/intro_01_orphanage_tree.png"
const TEX_SCENE_02_GATE := "res://art/cutscenes/intro/intro_02_orphanage_gate.png"
const TEX_SCENE_03_DESK := "res://art/cutscenes/intro/intro_03_letters_desk.png"
const TEX_SCENE_04_NIGHT := "res://art/cutscenes/intro/intro_04_fourteen_days_night.png"
const TEX_SCENE_05A_BUS := "res://art/cutscenes/intro/intro_05a_provincial_bus.png"
const TEX_SCENE_05B_TRAIL := "res://art/cutscenes/intro/intro_05b_northern_trail.png"

const HD_YOUNG_ELIAS := "res://art/cutscenes/intro/sprites/young_elias_reassure.png"
const HD_YOUNG_ELIAS_FAREWELL := "res://art/cutscenes/intro/sprites/young_elias_farewell.png"
const HD_YOUNG_MC_MALE := "res://art/cutscenes/intro/sprites/young_mc_male.png"
const HD_YOUNG_MC_FEMALE := "res://art/cutscenes/intro/sprites/young_mc_female.png"
const HD_ADOPTIVE_FATHER := "res://art/cutscenes/intro/sprites/adoptive_father.png"
const HD_ADOPTIVE_MOTHER := "res://art/cutscenes/intro/sprites/adoptive_mother.png"
const HD_ADULT_ELIAS := "res://art/cutscenes/intro/sprites/adult_elias_farm.png"
const HD_ADULT_MC_MALE := "res://art/cutscenes/intro/sprites/adult_mc_male.png"
const HD_ADULT_MC_FEMALE := "res://art/cutscenes/intro/sprites/adult_mc_female.png"
const HD_ADULT_MC_MALE_BACK := "res://art/cutscenes/intro/sprites/adult_mc_male_back.png"
const HD_ADULT_MC_FEMALE_BACK := "res://art/cutscenes/intro/sprites/adult_mc_female_back.png"

const VIEW_W := 640.0
const VIEW_H := 360.0
const TOP_BAR_H := 24.0
const STAGE_H := 214.0
const CRISP_ACTOR_SCALE := 1.5 # Fallback scale for legacy sprites

var _root_ctrl: Control
var _era_lbl: Label
var _step_lbl: Label
var _auto_btn: Button
var _skip_btn: Button
var _voice_audio: IntroVoiceAudio

var _stage_clip: Control
var _stage_fade: ColorRect
var _stage_nodes: Dictionary = {}
var _current_stage_id: String = ""
var _cam_tween: Tween = null
var _title_overlay: Control
var _title_kicker_lbl: Label
var _title_main_lbl: Label
var _title_overlay_tween: Tween = null
var _last_subscene_title: String = ""
var _exit_curtain: ColorRect
var hold_black_on_finish: bool = false
var _finishing: bool = false
var _font_regular: Font = null
var _font_bold: Font = null
var _font_italic: Font = null
var _current_step_hold: float = 4.0
var _journey_step_timer: float = 0.0

# Title stage refs
var _title_bg: TextureRect
var _title_card_box: Control

# Orphanage stage refs (Scene 01 Tree Courtyard -> Scene 02 Golden-Hour Gate)
var _orph_bg: TextureRect
var _orph_backdrop_key: String = ""
var _orph_actors_root: Node2D
var _orph_actor_map: Dictionary = {}

# Letters stage refs
var _letter_body_lbl: Label
var _letter_vignette_sprite: Sprite2D
var _letter_vignette_tag: Label
var _letter_bg: TextureRect

# Phone / Years stage refs
var _phone_bg: TextureRect
var _phone_tint_rect: ColorRect
var _phone_elias_card: PanelContainer
var _phone_elias_bg: TextureRect
var _phone_elias_lbl: Label
var _phone_elias_root: Node2D
var _phone_elias_sprite: Sprite2D
var _phone_mc_card: PanelContainer
var _phone_mc_bg: TextureRect
var _phone_mc_lbl: Label
var _phone_mc_root: Node2D
var _phone_mc_sprite: Sprite2D
var _phone_msg_box: VBoxContainer
var _phone_status_lbl: Label
var _phone_header_avatar: TextureRect

# Journey Back stage refs (Scene 05a Provincial Bus -> Scene 05b Northern Pathway, NO farmhouse reveal)
var _journey_bus_group: Control
var _journey_road_group: Control
var _journey_bus_bg: TextureRect
var _journey_road_bg: TextureRect
var _journey_road_mc_root: Node2D
var _journey_road_mc_sprite: Sprite2D
var _journey_phase: String = "bus"
var _journey_walk_tween: Tween

# Narrator Dock (Cutscene #1 ONLY)
var _narrator_dock: Control
var _narrator_text_lbl: Label
var _narrator_hint_lbl: Label
var _narrator_cont_icon: TextureRect

# Character Dialogue Dock (C11 Heritage Frame + Portraits)
var _dlg_dock: Control
var _dlg_speaker_tab: PanelContainer
var _dlg_speaker_lbl: Label
var _dlg_portrait_frame: PanelContainer
var _dlg_portrait_rect: TextureRect
var _dlg_text_lbl: Label
var _dlg_hint_lbl: Label
var _dlg_cont_icon: TextureRect

# Runtime state
var _steps: Array[Dictionary] = []
var _step_idx: int = 0
var _active: bool = false
var _auto_advance: bool = false
var _auto_wait: float = 0.0

var _full_text: String = ""
var _shown_chars: float = 0.0
var _is_typing: bool = false
var _bob_t: float = 0.0
var _stage_time: float = 0.0
var _cached_mc_gender: String = "male"
var _cached_mc_name: String = "Marco"


func _ready() -> void:
	layer = 42
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_load_heritage_fonts()
	_voice_audio = IntroVoiceAudio.new()
	_voice_audio.name = "IntroPart1VoiceAudio"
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


func hide_after_handoff() -> void:
	visible = false
	if _exit_curtain:
		_exit_curtain.visible = false
		_exit_curtain.modulate.a = 0.0


func _exit_tree() -> void:
	if _voice_audio and is_instance_valid(_voice_audio):
		_voice_audio.stop_all()
	if _active and TimeManager:
		TimeManager.remove_pause_reason("cutscene")
	_active = false


func is_active() -> bool:
	return _active


func get_step_count() -> int:
	return _steps.size()


func get_current_step_index() -> int:
	return _step_idx


func get_scene_art_paths() -> Array[String]:
	return [
		TEX_SCENE_01_TREE,
		TEX_SCENE_02_GATE,
		TEX_SCENE_03_DESK,
		TEX_SCENE_04_NIGHT,
		TEX_SCENE_05A_BUS,
		TEX_SCENE_05B_TRAIL,
	]


func play_cutscene(cutscene_id: String = "cutscene_01") -> void:
	match cutscene_id:
		"cutscene_01", "CS_INTRO_01", "prologue", "":
			play_prologue()
		_:
			push_warning("[CutscenePrologueOverlay] Unknown cutscene_id: %s" % cutscene_id)


func play_prologue() -> void:
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	_cached_mc_gender = str(gsm.get("mc_gender")) if gsm else "male"
	var raw_name := str(gsm.get("mc_name")).strip_edges() if gsm else ""
	if raw_name.is_empty():
		raw_name = "Lia" if _cached_mc_gender == "female" else "Marco"
	_cached_mc_name = raw_name

	var young_mc_id := "PAM-CUT-YOUNG-MC-FEMALE" if _cached_mc_gender == "female" else "PAM-CUT-YOUNG-MC-MALE"
	var adult_mc_id := "PAM-MC-FEMALE" if _cached_mc_gender == "female" else "PAM-MC-MALE"

	CharacterLibrary.preload_characters([
		"PAM-CUT-YOUNG-ELIAS",
		young_mc_id,
		"PAM-CUT-ADOPTIVE-FATHER",
		"PAM-CUT-ADOPTIVE-MOTHER",
		"PAM-ELIAS",
		adult_mc_id,
	])

	_refresh_letter_text()
	_refresh_phone_actors(adult_mc_id)
	_refresh_journey_actors(adult_mc_id)

	_steps = [
		# ── SUBSCENE 01 (00:00–00:25 / 25s): WHERE IT ALL BEGAN ──
		{
			"stage": "orphanage_courtyard",
			"backdrop": "tree",
			"subscene_kicker": "SUBSCENE 01  •  THE PROMISE",
			"subscene_title": "Where It All Began",
			"era": "01 • WHERE IT ALL BEGAN",
			"mode": "narrator",
			"speaker": "Narrator",
			"music": "before_we_parted",
			"hold": 4.2,
			"cam": {"scale": Vector2(1.0, 1.0), "pos": Vector2(0, 0), "dur": 0.0},
			"text": "Before everything changed, two siblings grew up with only each other. Life wasn't always easy, but Elias made sure his younger sibling never felt alone.",
			"cast": [
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "promise_reassure", "dir": "right", "pos": Vector2(342, 194)},
				{"id": young_mc_id, "anim": "listen_promise", "dir": "left", "pos": Vector2(408, 196)},
			],
		},
		{
			"stage": "orphanage_courtyard",
			"backdrop": "tree",
			"era": "01 • WHERE IT ALL BEGAN",
			"mode": "narrator",
			"speaker": "Narrator",
			"sfx": "page",
			"hold": 4.6,
			"cam": {"scale": Vector2(1.16, 1.16), "pos": Vector2(-58, -28), "dur": 1.4},
			"text": "Shared meals, tied shoelaces, and quiet afternoons drawing and playing together beneath the shade of the old orphanage tree.",
			"cast": [
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "promise_reassure", "dir": "right", "pos": Vector2(350, 194)},
				{"id": young_mc_id, "anim": "handshake_offer", "dir": "left", "pos": Vector2(398, 196)},
			],
		},
		{
			"stage": "orphanage_courtyard",
			"backdrop": "tree",
			"era": "01 • WHERE IT ALL BEGAN",
			"mode": "dialogue",
			"speaker": "Young %s" % _cached_mc_name,
			"char_id": young_mc_id,
			"emotion": "neutral",
			"hold": 3.4,
			"cam": {"scale": Vector2(1.20, 1.20), "pos": Vector2(-72, -36), "dur": 0.9},
			"text": "\"Kuya, will we always be together?\"",
			"cast": [
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "idle", "dir": "right", "pos": Vector2(352, 194)},
				{"id": young_mc_id, "anim": "handshake_offer", "dir": "left", "pos": Vector2(396, 196)},
			],
		},
		{
			"stage": "orphanage_courtyard",
			"backdrop": "tree",
			"era": "01 • WHERE IT ALL BEGAN",
			"mode": "dialogue",
			"speaker": "Young Elias",
			"char_id": "PAM-CUT-YOUNG-ELIAS",
			"emotion": "happy",
			"hold": 4.2,
			"cam": {"scale": Vector2(1.0, 1.0), "pos": Vector2(0, 0), "dur": 2.4},
			"text": "\"Of course. We're family.\"",
			"cast": [
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "promise_reassure", "dir": "right", "pos": Vector2(354, 194)},
				{"id": young_mc_id, "anim": "listen_promise", "dir": "left", "pos": Vector2(396, 196)},
			],
		},
		# ── SUBSCENE 02 (00:25–00:55 / 30s): THE PROMISE ──
		{
			"stage": "orphanage_courtyard",
			"backdrop": "gate",
			"subscene_kicker": "SUBSCENE 02  •  THE PROMISE",
			"subscene_title": "The Promise",
			"era": "02 • THE PROMISE",
			"mode": "narrator",
			"speaker": "Narrator",
			"music": "place_called_home",
			"hold": 4.5,
			"cam": {"scale": Vector2(1.0, 1.0), "pos": Vector2(0, 0), "dur": 0.0},
			"text": "One day, Elias was welcomed into a farming family. Before leaving, he made a promise that neither of them would forget.",
			"cast": [
				{"id": young_mc_id, "anim": "idle", "dir": "right", "pos": Vector2(232, 204)},
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "idle", "dir": "right", "pos": Vector2(288, 202)},
				{"id": "PAM-CUT-ADOPTIVE-FATHER", "anim": "reassuring_nod", "dir": "left", "pos": Vector2(452, 196), "from": Vector2(492, 192)},
				{"id": "PAM-CUT-ADOPTIVE-MOTHER", "anim": "welcome_elias", "dir": "left", "pos": Vector2(494, 198), "from": Vector2(528, 194)},
			],
		},
		{
			"stage": "orphanage_courtyard",
			"backdrop": "gate",
			"era": "02 • THE PROMISE",
			"mode": "narrator",
			"speaker": "Narrator",
			"sfx": "page",
			"hold": 3.8,
			"cam": {"scale": Vector2(1.16, 1.16), "pos": Vector2(-28, -28), "dur": 1.2},
			"text": "Gathering his small travel bag, Elias noticed his sibling's quiet sadness. He knelt at eye level and placed a folded promise letter into their hands.",
			"cast": [
				{"id": young_mc_id, "anim": "listen_promise", "dir": "right", "pos": Vector2(236, 204)},
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "promise_reassure", "dir": "left", "pos": Vector2(284, 202)},
				{"id": "PAM-CUT-ADOPTIVE-FATHER", "anim": "reassuring_nod", "dir": "left", "pos": Vector2(452, 196)},
				{"id": "PAM-CUT-ADOPTIVE-MOTHER", "anim": "reassuring_nod", "dir": "left", "pos": Vector2(494, 198)},
			],
		},
		{
			"stage": "orphanage_courtyard",
			"backdrop": "gate",
			"era": "02 • THE PROMISE",
			"mode": "dialogue",
			"speaker": "Young %s" % _cached_mc_name,
			"char_id": young_mc_id,
			"emotion": "sad",
			"hold": 3.2,
			"cam": {"scale": Vector2(1.22, 1.22), "pos": Vector2(-34, -38), "dur": 0.9},
			"text": "\"What if we never see each other again?\"",
			"cast": [
				{"id": young_mc_id, "anim": "listen_promise", "dir": "right", "pos": Vector2(238, 204)},
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "idle", "dir": "left", "pos": Vector2(282, 202)},
				{"id": "PAM-CUT-ADOPTIVE-FATHER", "anim": "idle", "dir": "left", "pos": Vector2(452, 196)},
				{"id": "PAM-CUT-ADOPTIVE-MOTHER", "anim": "idle", "dir": "left", "pos": Vector2(494, 198)},
			],
		},
		{
			"stage": "orphanage_courtyard",
			"backdrop": "gate",
			"era": "02 • THE PROMISE",
			"mode": "dialogue",
			"speaker": "Young Elias",
			"char_id": "PAM-CUT-YOUNG-ELIAS",
			"emotion": "neutral",
			"hold": 4.2,
			"cam": {"scale": Vector2(1.22, 1.22), "pos": Vector2(-42, -38), "dur": 0.9},
			"text": "\"We'll always be family. Someday, we'll have a place we can both call home.\"",
			"cast": [
				{"id": young_mc_id, "anim": "listen_promise", "dir": "right", "pos": Vector2(238, 204)},
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "promise_reassure", "dir": "left", "pos": Vector2(280, 202)},
				{"id": "PAM-CUT-ADOPTIVE-FATHER", "anim": "reassuring_nod", "dir": "left", "pos": Vector2(452, 196)},
				{"id": "PAM-CUT-ADOPTIVE-MOTHER", "anim": "reassuring_nod", "dir": "left", "pos": Vector2(494, 198)},
			],
		},
		{
			"stage": "orphanage_courtyard",
			"backdrop": "gate",
			"era": "02 • THE PROMISE",
			"mode": "dialogue",
			"speaker": "Young %s" % _cached_mc_name,
			"char_id": young_mc_id,
			"emotion": "neutral",
			"duck_music": true,
			"hold": 2.8,
			"cam": {"scale": Vector2(1.25, 1.25), "pos": Vector2(-40, -42), "dur": 0.7},
			"text": "\"Promise?\"   —   Elias: \"Promise.\"",
			"cast": [
				{"id": young_mc_id, "anim": "handshake_offer", "dir": "right", "pos": Vector2(242, 204)},
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "handshake_offer", "dir": "left", "pos": Vector2(278, 202)},
				{"id": "PAM-CUT-ADOPTIVE-FATHER", "anim": "reassuring_nod", "dir": "left", "pos": Vector2(452, 196)},
				{"id": "PAM-CUT-ADOPTIVE-MOTHER", "anim": "reassuring_nod", "dir": "left", "pos": Vector2(494, 198)},
			],
		},
		{
			"stage": "orphanage_courtyard",
			"backdrop": "gate",
			"era": "02 • THE PROMISE",
			"mode": "narrator",
			"speaker": "Narrator",
			"duck_music": false,
			"hold": 4.2,
			"cam": {"scale": Vector2(1.0, 1.0), "pos": Vector2(0, 0), "dur": 1.6},
			"text": "Elias joined his adoptive family, turned back, and waved. Holding the folded letter close, you watched him leave as the years began to turn.",
			"cast": [
				{"id": young_mc_id, "anim": "idle", "dir": "right", "pos": Vector2(242, 204)},
				{"id": "PAM-CUT-YOUNG-ELIAS", "anim": "farewell", "dir": "left", "pos": Vector2(412, 202), "from": Vector2(318, 202)},
				{"id": "PAM-CUT-ADOPTIVE-FATHER", "anim": "reassuring_nod", "dir": "left", "pos": Vector2(456, 196)},
				{"id": "PAM-CUT-ADOPTIVE-MOTHER", "anim": "welcome_elias", "dir": "left", "pos": Vector2(496, 198)},
			],
		},
		# ── SUBSCENE 03 (00:55–01:20 / 25s): ACROSS THE YEARS ──
		{
			"stage": "letters_montage",
			"subscene_kicker": "SUBSCENE 03  •  THE PROMISE",
			"subscene_title": "Across the Years",
			"era": "03 • ACROSS THE YEARS",
			"mode": "narrator",
			"speaker": "Narrator",
			"music": "across_the_years",
			"sfx": "page",
			"letter_phase": "young",
			"hold": 4.6,
			"cam": {"scale": Vector2(1.10, 1.10), "pos": Vector2(-24, -10), "dur": 0.0},
			"text": "Years passed, and their lives took different paths. Elias built a life on the farm, but through letters, photographs and messages, their promise remained.",
		},
		{
			"stage": "letters_montage",
			"era": "03 • ACROSS THE YEARS",
			"mode": "narrator",
			"speaker": "Narrator",
			"sfx": "page",
			"letter_phase": "grown",
			"hold": 4.4,
			"cam": {"scale": Vector2(1.0, 1.0), "pos": Vector2(0, 0), "dur": 1.5},
			"text": "From preparing the soil and watering young seedlings to proudly photographing his first harvest, Elias shared every step of his life in the valley.",
		},
		{
			"stage": "phone_and_years",
			"era": "03 • ACROSS THE YEARS",
			"mode": "dialogue",
			"speaker": "Kuya Elias (Message)",
			"char_id": "PAM-ELIAS",
			"emotion": "happy",
			"sfx": "quest_update",
			"phone_phase": 1,
			"elias_anim": "farming_pose",
			"mc_anim": "idle",
			"hold": 4.0,
			"cam": {"scale": Vector2(1.06, 1.06), "pos": Vector2(-18, -6), "dur": 1.0},
			"text": "\"Come visit when you're free. I'll teach you how to grow crops.\"",
		},
		{
			"stage": "phone_and_years",
			"era": "03 • ACROSS THE YEARS",
			"mode": "dialogue",
			"speaker": "%s (Message)" % _cached_mc_name,
			"char_id": adult_mc_id,
			"emotion": "happy",
			"phone_phase": 1,
			"elias_anim": "farming_pose",
			"mc_anim": "greet" if _cached_mc_gender == "male" else "talk",
			"hold": 3.8,
			"cam": {"scale": Vector2(1.0, 1.0), "pos": Vector2(0, 0), "dur": 1.1},
			"text": "\"I'm looking forward to it, Kuya.\"",
		},
		# ── SUBSCENE 04 (01:20–01:45 / 25s): FOURTEEN DAYS OF SILENCE ──
		{
			"stage": "phone_and_years",
			"subscene_kicker": "SUBSCENE 04  •  THE PROMISE",
			"subscene_title": "Fourteen Days of Silence",
			"era": "04 • FOURTEEN DAYS OF SILENCE",
			"mode": "narrator",
			"speaker": "Narrator",
			"music": "unanswered",
			"sfx": "quest_update",
			"phone_phase": 2,
			"elias_anim": "idle",
			"mc_anim": "idle",
			"hold": 4.2,
			"cam": {"scale": Vector2(1.04, 1.04), "pos": Vector2(-12, -4), "dur": 0.9},
			"text": "Then, the messages stopped. One unanswered call became another. Fourteen days passed without a word from Elias.",
		},
		{
			"stage": "phone_and_years",
			"era": "04 • FOURTEEN DAYS OF SILENCE",
			"mode": "dialogue",
			"speaker": "Kuya Elias (Message)",
			"char_id": "PAM-ELIAS",
			"emotion": "concerned",
			"phone_phase": 3,
			"elias_anim": "idle",
			"mc_anim": "concern",
			"hold": 4.0,
			"cam": {"scale": Vector2(1.10, 1.10), "pos": Vector2(-32, -10), "dur": 1.0},
			"text": "\"There's a meeting I don't feel good about.\"",
		},
		{
			"stage": "phone_and_years",
			"era": "04 • FOURTEEN DAYS OF SILENCE",
			"mode": "dialogue",
			"speaker": "%s (Message)" % _cached_mc_name,
			"char_id": adult_mc_id,
			"emotion": "concerned",
			"phone_phase": 3,
			"elias_anim": "idle",
			"mc_anim": "talk",
			"hold": 4.2,
			"cam": {"scale": Vector2(1.12, 1.12), "pos": Vector2(-38, -12), "dur": 1.0},
			"text": "\"Kuya, are you okay?\"   —   Calls rang into silence as daylight shifted into fourteen unanswered days.",
		},
		{
			"stage": "phone_and_years",
			"era": "04 • FOURTEEN DAYS OF SILENCE",
			"mode": "dialogue",
			"speaker": _cached_mc_name,
			"char_id": adult_mc_id,
			"emotion": "determined",
			"music": "silence_breeze",
			"sfx": "page",
			"phone_phase": 4,
			"elias_anim": "idle",
			"mc_anim": "determined" if _cached_mc_gender == "male" else "talk",
			"hold": 4.2,
			"cam": {"scale": Vector2(1.16, 1.16), "pos": Vector2(-52, -16), "dur": 1.2},
			"text": "\"I'm coming to find you.\"",
		},
		# ── SUBSCENE 05 (01:45–02:15 / 30s): THE JOURNEY BACK (NO FARMHOUSE REVEAL) ──
		{
			"stage": "journey_back",
			"subscene_kicker": "SUBSCENE 05  •  THE PROMISE",
			"subscene_title": "The Journey Back",
			"era": "05 • THE JOURNEY BACK",
			"mode": "narrator",
			"speaker": "Narrator",
			"music": "road_back",
			"sfx": "satchel_open",
			"journey_phase": "bus",
			"hold": 5.2,
			"cam": {"scale": Vector2(1.0, 1.0), "pos": Vector2(0, 0), "dur": 0.0},
			"text": "Carrying a few belongings and a promise kept since childhood, the protagonist set out to find Elias, returning to the countryside where their dream of home awaited.",
		},
		{
			"stage": "journey_back",
			"era": "05 • THE JOURNEY BACK",
			"mode": "narrator",
			"speaker": "Narrator",
			"journey_phase": "bus",
			"hold": 5.0,
			"cam": {"scale": Vector2(1.08, 1.08), "pos": Vector2(-24, -8), "dur": 2.4},
			"text": "Seated by the window of the provincial bus, emerald rice fields, swaying coconut palms, mountains, and quiet barangays rolled past until the roadside stop arrived.",
		},
		{
			"stage": "journey_back",
			"era": "05 • THE JOURNEY BACK",
			"mode": "narrator",
			"speaker": "Narrator",
			"journey_phase": "road",
			"journey_action": "walk",
			"hold": 4.8,
			"cam": {"scale": Vector2(1.0, 1.0), "pos": Vector2(0, 0), "dur": 0.8},
			"text": "Disembarking with the travel bag adjusted and Elias's address checked, you followed the quiet tree-lined countryside pathway toward the northern approach.",
		},
		{
			"stage": "journey_back",
			"era": "05 • THE JOURNEY BACK",
			"mode": "dialogue",
			"speaker": _cached_mc_name,
			"char_id": adult_mc_id,
			"emotion": "determined",
			"journey_phase": "road",
			"journey_action": "pause",
			"hold": 4.2,
			"cam": {"scale": Vector2(1.10, 1.10), "pos": Vector2(-32, -14), "dur": 1.6},
			"text": "\"I'm almost there, Kuya.\"",
		},
	]

	_step_idx = 0
	_finishing = false
	_current_stage_id = ""
	_orph_backdrop_key = ""
	_last_subscene_title = ""
	_auto_advance = true
	_auto_wait = 0.0
	_update_auto_button()
	_active = true
	visible = true
	if _exit_curtain:
		_exit_curtain.visible = false
		_exit_curtain.modulate.a = 0.0
	if TimeManager:
		TimeManager.add_pause_reason("cutscene")
	_root_ctrl.modulate.a = 0.0
	_render_step(true)
	if PamanaUITheme._is_reduced_motion():
		_root_ctrl.modulate.a = 1.0
	else:
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_root_ctrl, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func set_step_for_preview(idx: int) -> void:
	## Helper for automated verification captures: jumps directly to a beat with full text visible.
	if not _active:
		play_prologue()
	_step_idx = clampi(idx, 0, maxi(0, _steps.size() - 1))
	_root_ctrl.modulate.a = 1.0
	_stage_fade.modulate.a = 0.0
	_render_step(true)
	_complete_typing_immediately()


func _build_ui() -> void:
	_root_ctrl = Control.new()
	_root_ctrl.name = "CutsceneRoot"
	_root_ctrl.position = Vector2.ZERO
	_root_ctrl.size = Vector2(VIEW_W, VIEW_H)
	_root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root_ctrl)

	# Fullscreen deep cinema backing
	var full_bg := ColorRect.new()
	full_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	full_bg.color = Color("#0b1410")
	full_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(full_bg)

	# ── TOP LETTERBOX HEADER BAR (y = 0..24) ──
	var top_bar := ColorRect.new()
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(VIEW_W, TOP_BAR_H)
	top_bar.color = Color("#0c1712")
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(top_bar)

	var top_rule := ColorRect.new()
	top_rule.position = Vector2(0, TOP_BAR_H - 1)
	top_rule.size = Vector2(VIEW_W, 1)
	top_rule.color = Color("#b88636", 0.72)
	top_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(top_rule)

	var title_lbl := Label.new()
	title_lbl.position = Vector2(10, 4)
	title_lbl.size = Vector2(204, 16)
	title_lbl.text = "INTRO PART I  •  THE PROMISE"
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_bold:
		title_lbl.add_theme_font_override("font", _font_bold)
	title_lbl.add_theme_font_size_override("font_size", 8)
	title_lbl.add_theme_color_override("font_color", COL_GOLD)
	title_lbl.add_theme_color_override("font_outline_color", COL_OUTLINE)
	title_lbl.add_theme_constant_override("outline_size", 1)
	_root_ctrl.add_child(title_lbl)

	_era_lbl = Label.new()
	_era_lbl.position = Vector2(216, 4)
	_era_lbl.size = Vector2(216, 16)
	_era_lbl.text = "01 • WHERE IT ALL BEGAN"
	_era_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_era_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_italic:
		_era_lbl.add_theme_font_override("font", _font_italic)
	_era_lbl.add_theme_font_size_override("font_size", 8)
	_era_lbl.add_theme_color_override("font_color", Color("#e3d4b2"))
	_root_ctrl.add_child(_era_lbl)

	_step_lbl = Label.new()
	_step_lbl.position = Vector2(436, 4)
	_step_lbl.size = Vector2(44, 16)
	_step_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_step_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_regular:
		_step_lbl.add_theme_font_override("font", _font_regular)
	_step_lbl.add_theme_font_size_override("font_size", 8)
	_step_lbl.add_theme_color_override("font_color", Color("#c6ba9f"))
	_root_ctrl.add_child(_step_lbl)

	_auto_btn = Button.new()
	_auto_btn.position = Vector2(486, 3)
	_auto_btn.size = Vector2(68, 18)
	_auto_btn.text = "Auto: On"
	_style_cinema_button(_auto_btn, true)
	PamanaUITheme.wire_button_motion(_auto_btn, "click")
	_auto_btn.pressed.connect(_toggle_auto)
	_root_ctrl.add_child(_auto_btn)

	_skip_btn = Button.new()
	_skip_btn.position = Vector2(560, 3)
	_skip_btn.size = Vector2(70, 18)
	_skip_btn.text = "Skip [Esc]"
	_style_cinema_button(_skip_btn, true)
	PamanaUITheme.wire_button_motion(_skip_btn, "click")
	_skip_btn.pressed.connect(func():
		PamanaUITheme.play_sfx("click")
		finish(true)
	)
	_root_ctrl.add_child(_skip_btn)

	# ── MAIN VISUAL STAGE (y = 24..238, 640x214) ──
	_stage_clip = Control.new()
	_stage_clip.name = "StageViewport"
	_stage_clip.position = Vector2(0, TOP_BAR_H)
	_stage_clip.size = Vector2(VIEW_W, STAGE_H)
	_stage_clip.clip_contents = true
	_stage_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_stage_clip)

	_stage_nodes["title_card"] = _build_stage_title_card()
	_stage_nodes["orphanage_courtyard"] = _build_stage_orphanage()
	_stage_nodes["letters_montage"] = _build_stage_letters()
	_stage_nodes["phone_and_years"] = _build_stage_phone_years()
	_stage_nodes["journey_back"] = _build_stage_journey_back()

	for k: String in _stage_nodes.keys():
		var st := _stage_nodes[k] as Control
		st.visible = false
		_stage_clip.add_child(st)

	# Subtle edge vignette below actors' feet (never darkening legs/sprites)
	var bot_grad := _make_vertical_gradient(
		PackedColorArray([Color(0.04, 0.08, 0.06, 0.0), Color(0.04, 0.08, 0.06, 0.32)]),
		PackedFloat32Array([0.0, 1.0])
	)
	var stage_bot_shade := TextureRect.new()
	stage_bot_shade.position = Vector2(0, STAGE_H - 14)
	stage_bot_shade.size = Vector2(VIEW_W, 14)
	stage_bot_shade.texture = bot_grad
	stage_bot_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stage_bot_shade.stretch_mode = TextureRect.STRETCH_SCALE
	stage_bot_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.add_child(stage_bot_shade)

	# Stage crossfade curtain
	_stage_fade = ColorRect.new()
	_stage_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage_fade.color = Color("#0b1410")
	_stage_fade.modulate.a = 0.0
	_stage_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_clip.add_child(_stage_fade)

	# V2.3 Non-blocking Subscene Overlay Title (2.65s fade in/out over moving picture, unobstructed)
	_title_overlay = Control.new()
	_title_overlay.name = "SubsceneTitleOverlay"
	_title_overlay.position = Vector2(18, 10)
	_title_overlay.size = Vector2(304, 46)
	_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_overlay.visible = false
	_title_overlay.modulate.a = 0.0
	_stage_clip.add_child(_title_overlay)

	var t_bg := PanelContainer.new()
	t_bg.position = Vector2.ZERO
	t_bg.custom_minimum_size = Vector2(210, 42)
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
	_title_main_lbl.text = "Where It All Began"
	if _font_bold:
		_title_main_lbl.add_theme_font_override("font", _font_bold)
	_title_main_lbl.add_theme_font_size_override("font_size", 13)
	_title_main_lbl.add_theme_color_override("font_color", COL_CREAM)
	_title_main_lbl.add_theme_color_override("font_outline_color", Color("#0b1410"))
	_title_main_lbl.add_theme_constant_override("outline_size", 2)
	tvb.add_child(_title_main_lbl)

	# Divider hairline between stage and bottom dock
	var dock_rule := ColorRect.new()
	dock_rule.position = Vector2(0, TOP_BAR_H + STAGE_H)
	dock_rule.size = Vector2(VIEW_W, 1)
	dock_rule.color = Color("#b88636", 0.52)
	dock_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(dock_rule)

	# ── BOTTOM DOCKS: NARRATOR (Cutscene #1 ONLY) & C11 CHARACTER DIALOGUE ──
	_build_narrator_dock()
	_build_dialogue_dock()

	# Full-screen seamless fade-to-black curtain for Loading Screen handoff
	_exit_curtain = ColorRect.new()
	_exit_curtain.name = "Part1ExitCurtain"
	_exit_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit_curtain.color = Color("#080e0b")
	_exit_curtain.modulate.a = 0.0
	_exit_curtain.visible = false
	_exit_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_exit_curtain)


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


# ============================================================================
# STAGE 1: PROLOGUE TITLE CARD
# ============================================================================
func _build_stage_title_card() -> Control:
	var c := Control.new()
	c.name = "Stage_TitleCard"
	c.size = Vector2(VIEW_W, STAGE_H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_title_bg = TextureRect.new()
	_title_bg.position = Vector2(-16, -24)
	_title_bg.size = Vector2(VIEW_W + 32, STAGE_H + 54)
	_title_bg.texture = PamanaUITheme.load_tex(TEX_DAWN_LANDSCAPE)
	_title_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_title_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_title_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_title_bg.modulate = Color(0.76, 0.72, 0.64, 1.0)
	_title_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_title_bg)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.05, 0.10, 0.08, 0.64)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(veil)

	var motes := _make_sun_motes(Vector2(320, 108), Vector2(280, 90), 22, Color(1.0, 0.92, 0.66, 0.42))
	c.add_child(motes)

	_title_card_box = Control.new()
	_title_card_box.size = Vector2(VIEW_W, STAGE_H)
	_title_card_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_title_card_box)

	var crest := TextureRect.new()
	crest.position = Vector2(256, 20)
	crest.size = Vector2(128, 42)
	crest.texture = PamanaUITheme.load_tex(TEX_PALAY_CREST)
	crest.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	crest.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_box.add_child(crest)

	var chap := Label.new()
	chap.position = Vector2(80, 64)
	chap.size = Vector2(480, 18)
	chap.text = "PROLOGUE  •  INTRO PART I"
	chap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chap.add_theme_font_size_override("font_size", 8)
	chap.add_theme_color_override("font_color", Color("#e7c985"))
	chap.add_theme_color_override("font_outline_color", Color("#0b1410"))
	chap.add_theme_constant_override("outline_size", 2)
	_title_card_box.add_child(chap)

	var main_t := Label.new()
	main_t.position = Vector2(40, 84)
	main_t.size = Vector2(560, 34)
	main_t.text = "THE PROMISE"
	main_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_t.add_theme_font_size_override("font_size", 18)
	main_t.add_theme_color_override("font_color", PamanaUITheme.COLOR_GOLD)
	main_t.add_theme_color_override("font_outline_color", Color("#16110a"))
	main_t.add_theme_constant_override("outline_size", 3)
	_title_card_box.add_child(main_t)

	var div := TextureRect.new()
	div.position = Vector2(190, 120)
	div.size = Vector2(260, 22)
	div.texture = PamanaUITheme.load_tex(TEX_HEADER_DIV)
	div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	div.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card_box.add_child(div)

	var sub := Label.new()
	sub.position = Vector2(80, 146)
	sub.size = Vector2(480, 22)
	sub.text = "\"Someday, we'll have a place we can call home.\""
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 10)
	sub.add_theme_color_override("font_color", PamanaUITheme.COLOR_CREAM)
	sub.add_theme_color_override("font_outline_color", Color("#0e1713"))
	sub.add_theme_constant_override("outline_size", 2)
	_title_card_box.add_child(sub)

	return c


# ============================================================================
# STAGE 2: ORPHANAGE SCENES (01 Courtyard Tree -> 02 Golden-Hour Gate)
# ============================================================================
func _build_stage_orphanage() -> Control:
	var c := Control.new()
	c.name = "Stage_OrphanageCourtyard"
	c.size = Vector2(VIEW_W, STAGE_H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_orph_bg = TextureRect.new()
	_orph_bg.name = "OrphanageBackdrop"
	_orph_bg.position = Vector2.ZERO
	_orph_bg.size = Vector2(VIEW_W, STAGE_H)
	_orph_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_01_TREE)
	_orph_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_orph_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_orph_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_orph_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_orph_bg)

	# Live Y-sorted choreographed actors layer standing on the open foreground dirt yard
	_orph_actors_root = Node2D.new()
	_orph_actors_root.name = "OrphanageActors"
	_orph_actors_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_orph_actors_root.y_sort_enabled = true
	c.add_child(_orph_actors_root)

	# Drifting golden afternoon dust motes
	c.add_child(_make_sun_motes(Vector2(320, 118), Vector2(300, 88), 16, Color(1.0, 0.93, 0.72, 0.42)))

	return c


# ============================================================================
# STAGE 3: HANDWRITTEN LETTERS MONTAGE (Sunlit Capiz Window Desk)
# ============================================================================
func _build_stage_letters() -> Control:
	var c := Control.new()
	c.name = "Stage_LettersMontage"
	c.size = Vector2(VIEW_W, STAGE_H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_letter_bg = TextureRect.new()
	_letter_bg.position = Vector2(-12, -14)
	_letter_bg.size = Vector2(VIEW_W + 24, STAGE_H + 30)
	_letter_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_03_DESK)
	_letter_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_letter_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_letter_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_letter_bg.modulate = Color(0.96, 0.92, 0.86, 1.0)
	_letter_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_letter_bg)

	var sepia_veil := ColorRect.new()
	sepia_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	sepia_veil.color = Color(0.08, 0.06, 0.04, 0.28)
	sepia_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(sepia_veil)

	# Left-Center Handwritten Letter Card (using PAMANA C12 parchment page)
	var letter_holder := Control.new()
	letter_holder.position = Vector2(56, 8)
	letter_holder.size = Vector2(326, 198)
	letter_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(letter_holder)

	var page_tex := TextureRect.new()
	page_tex.position = Vector2(0, 0)
	page_tex.size = Vector2(322, 196)
	page_tex.texture = PamanaUITheme.load_tex(TEX_PARCHMENT_PAGE)
	page_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	page_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	page_tex.stretch_mode = TextureRect.STRETCH_SCALE
	page_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letter_holder.add_child(page_tex)

	var postmark := Label.new()
	postmark.position = Vector2(54, 20)
	postmark.size = Vector2(228, 14)
	postmark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	postmark.text = "POSTMARKED: BARANGAY MASIGLA • NO. 04"
	if _font_bold:
		postmark.add_theme_font_override("font", _font_bold)
	postmark.add_theme_font_size_override("font_size", 7)
	postmark.add_theme_color_override("font_color", Color("#5a3519"))
	letter_holder.add_child(postmark)

	var rule := ColorRect.new()
	rule.position = Vector2(54, 35)
	rule.size = Vector2(228, 1)
	rule.color = Color("#9b6f3f", 0.55)
	letter_holder.add_child(rule)

	_letter_body_lbl = Label.new()
	_letter_body_lbl.position = Vector2(54, 41)
	_letter_body_lbl.size = Vector2(228, 114)
	_letter_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_italic:
		_letter_body_lbl.add_theme_font_override("font", _font_italic)
	_letter_body_lbl.add_theme_font_size_override("font_size", 8)
	_letter_body_lbl.add_theme_constant_override("line_spacing", 2)
	_letter_body_lbl.add_theme_color_override("font_color", COL_WALNUT)
	letter_holder.add_child(_letter_body_lbl)

	var sprig := TextureRect.new()
	sprig.position = Vector2(184, 152)
	sprig.size = Vector2(88, 20)
	sprig.texture = PamanaUITheme.load_tex(TEX_PALAY_FLOURISH)
	sprig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sprig.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprig.modulate = Color(1.0, 0.94, 0.80, 0.85)
	sprig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	letter_holder.add_child(sprig)

	# Right-Side Memory Vignette Panel (shows Young Elias -> Grown Elias tending the valley)
	var vig_panel := PanelContainer.new()
	vig_panel.position = Vector2(414, 22)
	vig_panel.size = Vector2(174, 170)
	var vsb := StyleBoxFlat.new()
	vsb.bg_color = Color("#182b22", 0.92)
	vsb.border_color = Color("#d89a3c")
	vsb.set_border_width_all(2)
	vsb.set_corner_radius_all(5)
	vig_panel.add_theme_stylebox_override("panel", vsb)
	c.add_child(vig_panel)

	var vig_inner := Control.new()
	vig_inner.custom_minimum_size = Vector2(170, 166)
	vig_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_panel.add_child(vig_inner)

	var vig_bg := TextureRect.new()
	vig_bg.position = Vector2(8, 8)
	vig_bg.size = Vector2(154, 118)
	vig_bg.texture = PamanaUITheme.load_tex(TEX_FARM_PANORAMA)
	vig_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vig_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	vig_bg.modulate = Color(0.92, 0.86, 0.74, 0.90)
	vig_inner.add_child(vig_bg)

	# Grounded shadow + crisp HD Elias sprite inside vignette
	var v_shadow := Polygon2D.new()
	v_shadow.position = Vector2(85, 118)
	v_shadow.polygon = _make_ellipse(16.0, 5.0)
	v_shadow.color = Color(0.05, 0.08, 0.06, 0.45)
	vig_inner.add_child(v_shadow)

	_letter_vignette_sprite = Sprite2D.new()
	_letter_vignette_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_letter_vignette_sprite.position = Vector2(85, 118)
	vig_inner.add_child(_letter_vignette_sprite)

	# Small keepsake props below vignette
	var photo_mini := TextureRect.new()
	photo_mini.position = Vector2(12, 132)
	photo_mini.size = Vector2(36, 24)
	photo_mini.texture = PamanaUITheme.load_tex(TEX_FAMILY_PHOTO)
	photo_mini.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	photo_mini.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo_mini.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vig_inner.add_child(photo_mini)

	_letter_vignette_tag = Label.new()
	_letter_vignette_tag.position = Vector2(52, 134)
	_letter_vignette_tag.size = Vector2(114, 24)
	_letter_vignette_tag.text = "Keeping the Promise"
	_letter_vignette_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_bold:
		_letter_vignette_tag.add_theme_font_override("font", _font_bold)
	_letter_vignette_tag.add_theme_font_size_override("font_size", 8)
	_letter_vignette_tag.add_theme_color_override("font_color", COL_GOLD)
	vig_inner.add_child(_letter_vignette_tag)

	c.add_child(_make_sun_motes(Vector2(320, 108), Vector2(300, 90), 14, Color(1.0, 0.90, 0.65, 0.34)))
	return c


# ============================================================================
# STAGE 4: PHONE / SMS MONTAGE & PASSAGE OF YEARS
# ============================================================================
func _build_stage_phone_years() -> Control:
	var c := Control.new()
	c.name = "Stage_PhoneYears"
	c.size = Vector2(VIEW_W, STAGE_H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_phone_bg = TextureRect.new()
	_phone_bg.position = Vector2.ZERO
	_phone_bg.size = Vector2(VIEW_W, STAGE_H)
	_phone_bg.texture = PamanaUITheme.load_tex(TEX_FARM_PANORAMA)
	_phone_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_phone_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_phone_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_phone_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_phone_bg)

	_phone_tint_rect = ColorRect.new()
	_phone_tint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_phone_tint_rect.color = Color(0.06, 0.10, 0.08, 0.38)
	_phone_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_phone_tint_rect)

	# Left Heritage Character Vignette Card: Adult Kuya Elias (PAM-ELIAS)
	_phone_elias_card = PanelContainer.new()
	_phone_elias_card.position = Vector2(22, 22)
	_phone_elias_card.size = Vector2(156, 170)
	var ec_sb := StyleBoxFlat.new()
	ec_sb.bg_color = Color("#14231c", 0.94)
	ec_sb.border_color = Color("#c8943c")
	ec_sb.set_border_width_all(2)
	ec_sb.set_corner_radius_all(5)
	_phone_elias_card.add_theme_stylebox_override("panel", ec_sb)
	_phone_elias_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_phone_elias_card)

	var ec_inner := Control.new()
	ec_inner.custom_minimum_size = Vector2(152, 166)
	ec_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_elias_card.add_child(ec_inner)

	_phone_elias_bg = TextureRect.new()
	_phone_elias_bg.position = Vector2(6, 6)
	_phone_elias_bg.size = Vector2(140, 128)
	_phone_elias_bg.texture = PamanaUITheme.load_tex(TEX_FARM_PANORAMA)
	_phone_elias_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_phone_elias_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_phone_elias_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_phone_elias_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ec_inner.add_child(_phone_elias_bg)

	_phone_elias_root = Node2D.new()
	_phone_elias_root.position = Vector2(76, 126)
	_phone_elias_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ec_inner.add_child(_phone_elias_root)
	var sh_e := Polygon2D.new()
	sh_e.polygon = _make_ellipse(18.0, 5.2)
	sh_e.color = Color(0.04, 0.06, 0.05, 0.45)
	_phone_elias_root.add_child(sh_e)
	_phone_elias_sprite = Sprite2D.new()
	_phone_elias_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_phone_elias_root.add_child(_phone_elias_sprite)

	_phone_elias_lbl = Label.new()
	_phone_elias_lbl.position = Vector2(6, 138)
	_phone_elias_lbl.size = Vector2(140, 22)
	_phone_elias_lbl.text = "Kuya Elias • Valley"
	_phone_elias_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_elias_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_bold:
		_phone_elias_lbl.add_theme_font_override("font", _font_bold)
	_phone_elias_lbl.add_theme_font_size_override("font_size", 8)
	_phone_elias_lbl.add_theme_color_override("font_color", COL_GOLD)
	ec_inner.add_child(_phone_elias_lbl)

	# Right Heritage Character Vignette Card: Adult Protagonist (PAM-MC-MALE / PAM-MC-FEMALE)
	_phone_mc_card = PanelContainer.new()
	_phone_mc_card.position = Vector2(462, 22)
	_phone_mc_card.size = Vector2(156, 170)
	var mc_sb := ec_sb.duplicate() as StyleBoxFlat
	_phone_mc_card.add_theme_stylebox_override("panel", mc_sb)
	_phone_mc_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_phone_mc_card)

	var mc_inner := Control.new()
	mc_inner.custom_minimum_size = Vector2(152, 166)
	mc_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone_mc_card.add_child(mc_inner)

	_phone_mc_bg = TextureRect.new()
	_phone_mc_bg.position = Vector2(6, 6)
	_phone_mc_bg.size = Vector2(140, 128)
	_phone_mc_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_03_DESK)
	_phone_mc_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_phone_mc_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_phone_mc_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_phone_mc_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc_inner.add_child(_phone_mc_bg)

	_phone_mc_root = Node2D.new()
	_phone_mc_root.position = Vector2(76, 126)
	_phone_mc_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mc_inner.add_child(_phone_mc_root)
	var sh_m := Polygon2D.new()
	sh_m.polygon = _make_ellipse(17.0, 5.0)
	sh_m.color = Color(0.04, 0.06, 0.05, 0.45)
	_phone_mc_root.add_child(sh_m)
	_phone_mc_sprite = Sprite2D.new()
	_phone_mc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_phone_mc_root.add_child(_phone_mc_sprite)

	_phone_mc_lbl = Label.new()
	_phone_mc_lbl.position = Vector2(6, 138)
	_phone_mc_lbl.size = Vector2(140, 22)
	_phone_mc_lbl.text = "%s • City" % _cached_mc_name
	_phone_mc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phone_mc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_bold:
		_phone_mc_lbl.add_theme_font_override("font", _font_bold)
	_phone_mc_lbl.add_theme_font_size_override("font_size", 8)
	_phone_mc_lbl.add_theme_color_override("font_color", COL_CREAM)
	mc_inner.add_child(_phone_mc_lbl)

	# Center Retro-Modern Phone Messaging Frame
	var phone_bezel := PanelContainer.new()
	phone_bezel.position = Vector2(198, 4)
	phone_bezel.size = Vector2(244, 186)
	var pb := StyleBoxFlat.new()
	pb.bg_color = Color("#131c1a", 0.96)
	pb.border_color = Color("#94a79e")
	pb.set_border_width_all(2)
	pb.set_corner_radius_all(8)
	pb.content_margin_left = 7
	pb.content_margin_right = 7
	pb.content_margin_top = 6
	pb.content_margin_bottom = 6
	phone_bezel.add_theme_stylebox_override("panel", pb)
	c.add_child(phone_bezel)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	phone_bezel.add_child(pv)

	# Phone Header Row
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 6)
	pv.add_child(ph)

	_phone_header_avatar = TextureRect.new()
	_phone_header_avatar.custom_minimum_size = Vector2(20, 20)
	_phone_header_avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_phone_header_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_phone_header_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ph.add_child(_phone_header_avatar)

	var ph_name := Label.new()
	ph_name.text = "Kuya Elias"
	ph_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_bold:
		ph_name.add_theme_font_override("font", _font_bold)
	ph_name.add_theme_font_size_override("font_size", 9)
	ph_name.add_theme_color_override("font_color", COL_GOLD)
	ph.add_child(ph_name)

	var ph_sig := Label.new()
	ph_sig.text = "SMS / CHAT"
	if _font_regular:
		ph_sig.add_theme_font_override("font", _font_regular)
	ph_sig.add_theme_font_size_override("font_size", 7)
	ph_sig.add_theme_color_override("font_color", Color("#93b5a4"))
	ph.add_child(ph_sig)

	var ph_div := ColorRect.new()
	ph_div.custom_minimum_size = Vector2(0, 1)
	ph_div.color = Color("#3d574c")
	pv.add_child(ph_div)

	# Message thread container
	_phone_msg_box = VBoxContainer.new()
	_phone_msg_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_phone_msg_box.add_theme_constant_override("separation", 3)
	pv.add_child(_phone_msg_box)

	# Bottom phone delivery status bar
	_phone_status_lbl = Label.new()
	_phone_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _font_italic:
		_phone_status_lbl.add_theme_font_override("font", _font_italic)
	_phone_status_lbl.add_theme_font_size_override("font_size", 7)
	_phone_status_lbl.add_theme_color_override("font_color", Color("#a9bfb4"))
	pv.add_child(_phone_status_lbl)

	return c


# ============================================================================
# STAGE 5: THE JOURNEY BACK (05a Provincial Bus -> 05b Northern Trail, NO Farmhouse)
# ============================================================================
func _build_stage_journey_back() -> Control:
	var c := Control.new()
	c.name = "Stage_JourneyBack"
	c.size = Vector2(VIEW_W, STAGE_H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# --- Sub-phase A: Illustrated Philippine Provincial Bus Interior ---
	_journey_bus_group = Control.new()
	_journey_bus_group.name = "JourneyBusPhase"
	_journey_bus_group.size = Vector2(VIEW_W, STAGE_H)
	_journey_bus_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_journey_bus_group)

	_journey_bus_bg = TextureRect.new()
	_journey_bus_bg.position = Vector2(-16, -14)
	_journey_bus_bg.size = Vector2(VIEW_W + 32, STAGE_H + 30)
	_journey_bus_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_05A_BUS)
	_journey_bus_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_journey_bus_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_journey_bus_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_journey_bus_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journey_bus_group.add_child(_journey_bus_bg)

	var letter_pill := PanelContainer.new()
	letter_pill.position = Vector2(36, STAGE_H - 46)
	letter_pill.size = Vector2(292, 22)
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color("#13211a", 0.90)
	lsb.border_color = Color("#d89a3c")
	lsb.set_border_width_all(1)
	lsb.set_corner_radius_all(4)
	lsb.content_margin_left = 8
	lsb.content_margin_right = 8
	letter_pill.add_theme_stylebox_override("panel", lsb)
	_journey_bus_group.add_child(letter_pill)

	var l_lbl := Label.new()
	l_lbl.text = "PROVINCIAL BUS  •  Folded Promise Letter tucked in bag"
	l_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_italic:
		l_lbl.add_theme_font_override("font", _font_italic)
	l_lbl.add_theme_font_size_override("font_size", 8)
	l_lbl.add_theme_color_override("font_color", COL_CREAM)
	letter_pill.add_child(l_lbl)

	# --- Sub-phase B: Illustrated Quiet Countryside Northern Pathway (NO Farmhouse!) ---
	_journey_road_group = Control.new()
	_journey_road_group.name = "JourneyRoadPhase"
	_journey_road_group.size = Vector2(VIEW_W, STAGE_H)
	_journey_road_group.visible = false
	_journey_road_group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_journey_road_group)

	_journey_road_bg = TextureRect.new()
	_journey_road_bg.position = Vector2.ZERO
	_journey_road_bg.size = Vector2(VIEW_W, STAGE_H)
	_journey_road_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_05B_TRAIL)
	_journey_road_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_journey_road_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_journey_road_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_journey_road_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_journey_road_group.add_child(_journey_road_bg)

	# Crisp HD Adult MC (back view) walking forward along the sunlit northern dirt trail
	_journey_road_mc_root = Node2D.new()
	_journey_road_mc_root.position = Vector2(320, 186)
	_journey_road_mc_root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_journey_road_group.add_child(_journey_road_mc_root)
	var rsh := Polygon2D.new()
	rsh.polygon = _make_ellipse(15.0, 4.8)
	rsh.color = Color(0.05, 0.08, 0.05, 0.44)
	_journey_road_mc_root.add_child(rsh)
	_journey_road_mc_sprite = Sprite2D.new()
	_journey_road_mc_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_journey_road_mc_root.add_child(_journey_road_mc_sprite)

	_journey_road_group.add_child(_make_sun_motes(Vector2(320, 110), Vector2(280, 88), 14, Color(1.0, 0.95, 0.76, 0.36)))

	return c


# ============================================================================
# BOTTOM DOCKS: V3.0 VELVET NARRATOR PANEL & V3.0 HERITAGE DIALOGUE PANEL
# (Exact 1:1 visual parity with ui/pamana_dialogue_box.gd Category 5 assets)
# ============================================================================
func _build_narrator_dock() -> void:
	_narrator_dock = Control.new()
	_narrator_dock.name = "NarratorDock"
	_narrator_dock.position = Vector2.ZERO
	_narrator_dock.size = Vector2(VIEW_W, VIEW_H)
	_narrator_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_ctrl.add_child(_narrator_dock)

	var host := Control.new()
	host.name = "NarratorPanelHost"
	host.position = Vector2(56, 232)
	host.size = Vector2(528, 120)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_narrator_dock.add_child(host)

	# Dedicated V3.0 Velvet Dark-Emerald Narration Panel (512x104 exact 1/3 of 1536x312)
	var narr_tex := TextureRect.new()
	narr_tex.name = "DialogueNarrationPanel"
	narr_tex.position = Vector2(8, 8)
	narr_tex.size = Vector2(512, 104)
	narr_tex.texture = PamanaUITheme.load_tex(D_NARRATION)
	narr_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	narr_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	narr_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	narr_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(narr_tex)

	# Inner content strictly inside the velvet emerald cavity (clear of gold rims & corner sprigs)
	var vb := VBoxContainer.new()
	vb.position = Vector2(48, 28)
	vb.size = Vector2(432, 60)
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(vb)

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
	vb.add_child(_narrator_text_lbl)

	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_END
	bot.add_theme_constant_override("separation", 6)
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bot)

	_narrator_hint_lbl = Label.new()
	_narrator_hint_lbl.text = "[Space / E / Click] Continue"
	_narrator_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_italic:
		_narrator_hint_lbl.add_theme_font_override("font", _font_italic)
	_narrator_hint_lbl.add_theme_font_size_override("font_size", 8)
	_narrator_hint_lbl.add_theme_color_override("font_color", COL_NARR_HINT)
	_narrator_hint_lbl.add_theme_color_override("font_outline_color", Color("#0c170f"))
	_narrator_hint_lbl.add_theme_constant_override("outline_size", 1)
	bot.add_child(_narrator_hint_lbl)

	var cont_wrap := Control.new()
	cont_wrap.custom_minimum_size = Vector2(12, 12)
	cont_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(cont_wrap)

	_narrator_cont_icon = TextureRect.new()
	_narrator_cont_icon.position = Vector2.ZERO
	_narrator_cont_icon.size = Vector2(12, 12)
	_narrator_cont_icon.texture = PamanaUITheme.load_tex(D_CONTINUE)
	_narrator_cont_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_narrator_cont_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_narrator_cont_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_narrator_cont_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cont_wrap.add_child(_narrator_cont_icon)

	# Palay-crested V3.0 Narrator Nameplate seated flush atop the narration frame rail
	var badge := PanelContainer.new()
	badge.name = "NarratorNameplate"
	badge.position = Vector2(246, 234)
	badge.custom_minimum_size = Vector2(148, 22)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var np_tex := PamanaUITheme.load_scaled_tex(D_NAMEPLATE, 0.24)
	if np_tex:
		badge.add_theme_stylebox_override("panel", PamanaUITheme.make_9slice(np_tex, 22, 22, 5, 5, 22, 22, 3, 3))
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


func _build_dialogue_dock() -> void:
	_dlg_dock = Control.new()
	_dlg_dock.name = "CharacterDialogueDock"
	_dlg_dock.position = Vector2.ZERO
	_dlg_dock.size = Vector2(VIEW_W, VIEW_H)
	_dlg_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_dock.visible = false
	_root_ctrl.add_child(_dlg_dock)

	var host := Control.new()
	host.name = "DialoguePanelRoot"
	host.position = Vector2(56, 232)
	host.size = Vector2(528, 120)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dlg_dock.add_child(host)

	# 1. Warm Antique Parchment Reading Backing (504x100 exact 1/3 of 1512x300)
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

	# 2. Inner Content Row (exact PamanaDialogueBox geometry: y=22, h=76, clear of mahogany rails)
	var hbox := HBoxContainer.new()
	hbox.position = Vector2(26, 22)
	hbox.size = Vector2(476, 76)
	hbox.add_theme_constant_override("separation", 12)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(hbox)

	# Exact 1:1 76x76 V3.0 Portrait Frame (transparent outer so zero beige halo behind ornate corners)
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

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(vb)

	var top_pad := Control.new()
	top_pad.custom_minimum_size = Vector2(0, 2)
	top_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_pad)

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
	vb.add_child(_dlg_text_lbl)

	var bot := HBoxContainer.new()
	bot.alignment = BoxContainer.ALIGNMENT_END
	bot.add_theme_constant_override("separation", 6)
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bot)

	_dlg_hint_lbl = Label.new()
	_dlg_hint_lbl.text = "[Space / E / Click] Continue"
	_dlg_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font_italic:
		_dlg_hint_lbl.add_theme_font_override("font", _font_italic)
	_dlg_hint_lbl.add_theme_font_size_override("font_size", 8)
	_dlg_hint_lbl.add_theme_color_override("font_color", COL_SEPIA_HINT)
	bot.add_child(_dlg_hint_lbl)

	var dcont_wrap := Control.new()
	dcont_wrap.custom_minimum_size = Vector2(12, 12)
	dcont_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(dcont_wrap)

	_dlg_cont_icon = TextureRect.new()
	_dlg_cont_icon.position = Vector2.ZERO
	_dlg_cont_icon.size = Vector2(12, 12)
	_dlg_cont_icon.texture = PamanaUITheme.load_tex(D_CONTINUE)
	_dlg_cont_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_dlg_cont_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dlg_cont_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_dlg_cont_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dcont_wrap.add_child(_dlg_cont_icon)

	# 3. Ornate V3.0 Mahogany & Palay Dialogue Outer Frame (528x120 exact 1/3 of 1584x360)
	var frame_tex := TextureRect.new()
	frame_tex.name = "DialogueOuterFrame"
	frame_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame_tex.texture = PamanaUITheme.load_tex(D_FRAME)
	frame_tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(frame_tex)

	# 4. Overlapping V3.0 Dark-Emerald Speaker Nameplate Ribbon seated flush atop mahogany rail
	_dlg_speaker_tab = PanelContainer.new()
	_dlg_speaker_tab.name = "DialogueNameplate"
	_dlg_speaker_tab.position = Vector2(166, 229)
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


# ============================================================================
# STEP RENDERING & CHOREOGRAPHY
# ============================================================================
func _render_step(immediate_stage: bool = false) -> void:
	if _step_idx >= _steps.size():
		finish(false)
		return

	var st: Dictionary = _steps[_step_idx]
	var stage_id := str(st.get("stage", "orphanage_courtyard"))
	_era_lbl.text = str(st.get("era", ""))
	_step_lbl.text = "%d / %d" % [_step_idx + 1, _steps.size()]
	_current_step_hold = float(st.get("hold", 4.0))

	if st.has("sfx"):
		PamanaUITheme.play_sfx(str(st["sfx"]))
	if st.has("music") and _voice_audio:
		_voice_audio.play_cue_music(str(st["music"]), 0.20)
	if st.has("duck_music"):
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("set_dialogue_ducked"):
			am.call("set_dialogue_ducked", bool(st["duck_music"]))

	# Stage transition with soft crossfade
	if stage_id != _current_stage_id:
		_switch_stage(stage_id, immediate_stage)

	# V2.3 Subscene 2.65s overlay title over the moving picture (never blocks dialogue)
	var sub_title := str(st.get("subscene_title", ""))
	if not sub_title.is_empty() and (sub_title != _last_subscene_title or immediate_stage):
		_last_subscene_title = sub_title
		_show_subscene_title(str(st.get("subscene_kicker", "")), sub_title, immediate_stage)
	elif immediate_stage and _title_overlay:
		if _title_overlay_tween and _title_overlay_tween.is_valid():
			_title_overlay_tween.kill()
		_title_overlay.visible = false

	# Cinematic shot framing (wide / medium / close-up / pullback)
	_apply_stage_camera(stage_id, st.get("cam", {}) as Dictionary, immediate_stage)

	# Stage-specific choreography updates
	match stage_id:
		"orphanage_courtyard":
			_update_orphanage_backdrop(str(st.get("backdrop", "tree")), immediate_stage)
			_update_orphanage_cast(st.get("cast", []) as Array, immediate_stage)
		"letters_montage":
			_update_letter_phase(str(st.get("letter_phase", "young")))
		"phone_and_years":
			_update_phone_phase(
				int(st.get("phone_phase", 1)),
				str(st.get("elias_anim", "idle")),
				str(st.get("mc_anim", "idle"))
			)
		"journey_back":
			_update_journey_phase(
				str(st.get("journey_phase", "bus")),
				immediate_stage,
				str(st.get("journey_action", "walk"))
			)

	# Narrator vs Character Dialogue dock switch
	var is_narrator := (str(st.get("mode", "narrator")) == "narrator")
	_narrator_dock.visible = is_narrator
	_dlg_dock.visible = not is_narrator

	_full_text = str(st.get("text", ""))
	if is_narrator:
		_narrator_text_lbl.text = _full_text
	else:
		var spk := str(st.get("speaker", ""))
		var cid := str(st.get("char_id", ""))
		var emo := str(st.get("emotion", "neutral"))
		_dlg_speaker_lbl.text = spk
		_dlg_speaker_tab.size = Vector2.ZERO # Re-fit width cleanly to speaker name
		_dlg_text_lbl.text = _full_text
		var ptex := CharacterLibrary.get_portrait(cid, emo)
		if ptex:
			_dlg_portrait_rect.texture = ptex
			_dlg_portrait_frame.visible = true
			_dlg_speaker_tab.position = Vector2(166, 229)
		else:
			_dlg_portrait_rect.texture = null
			_dlg_portrait_frame.visible = false
			_dlg_speaker_tab.position = Vector2(78, 229)

	# Typewriter initialization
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
	step_changed.emit(_step_idx, _steps.size())


func _show_subscene_title(kicker: String, title_txt: String, immediate: bool = false) -> void:
	if not _title_overlay:
		return
	if _title_overlay_tween and _title_overlay_tween.is_valid():
		_title_overlay_tween.kill()
	_title_kicker_lbl.text = kicker if not kicker.is_empty() else "THE PROMISE"
	_title_main_lbl.text = title_txt
	_title_overlay.visible = true
	if immediate or PamanaUITheme._is_reduced_motion():
		_title_overlay.modulate.a = 1.0
		if not immediate:
			_title_overlay_tween = create_tween()
			_title_overlay_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			_title_overlay_tween.tween_interval(2.4)
			_title_overlay_tween.tween_callback(func():
				if _title_overlay and is_instance_valid(_title_overlay):
					_title_overlay.visible = false
			)
		return
	_title_overlay.modulate.a = 0.0
	_title_overlay_tween = create_tween()
	_title_overlay_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_title_overlay_tween.tween_property(_title_overlay, "modulate:a", 1.0, 0.40).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_title_overlay_tween.tween_interval(1.75)
	_title_overlay_tween.tween_property(_title_overlay, "modulate:a", 0.0, 0.50).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	_title_overlay_tween.tween_callback(func():
		if _title_overlay and is_instance_valid(_title_overlay):
			_title_overlay.visible = false
	)


func _apply_stage_camera(stage_id: String, cam_cfg: Dictionary, immediate: bool) -> void:
	var st := _stage_nodes.get(stage_id, null) as Control
	if not st:
		return
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
	var target_sc: Vector2 = cam_cfg.get("scale", Vector2.ONE) as Vector2
	var target_pos: Vector2 = cam_cfg.get("pos", Vector2.ZERO) as Vector2
	# Clamp pos strictly inside clipped viewport so background edges never expose
	var max_neg_x := -(VIEW_W * (target_sc.x - 1.0))
	var max_neg_y := -(STAGE_H * (target_sc.y - 1.0))
	target_pos.x = clampf(target_pos.x, max_neg_x, 0.0)
	target_pos.y = clampf(target_pos.y, max_neg_y, 0.0)
	var dur := float(cam_cfg.get("dur", 0.85))
	if immediate or dur <= 0.02 or PamanaUITheme._is_reduced_motion():
		st.scale = target_sc
		st.position = target_pos
	else:
		_cam_tween = create_tween().set_parallel(true)
		_cam_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_cam_tween.tween_property(st, "scale", target_sc, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_cam_tween.tween_property(st, "position", target_pos, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _switch_stage(stage_id: String, immediate: bool) -> void:
	var had_prev := not _current_stage_id.is_empty()
	_current_stage_id = stage_id
	for k: String in _stage_nodes.keys():
		(_stage_nodes[k] as Control).visible = (k == stage_id)

	if immediate or not had_prev or PamanaUITheme._is_reduced_motion():
		_stage_fade.modulate.a = 0.0
	else:
		_stage_fade.modulate.a = 0.88
		var tw := create_tween()
		tw.tween_property(_stage_fade, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _update_orphanage_backdrop(backdrop_key: String, immediate: bool) -> void:
	if not _orph_bg:
		return
	var target_tex := TEX_SCENE_02_GATE if backdrop_key == "gate" else TEX_SCENE_01_TREE
	var changed := (backdrop_key != _orph_backdrop_key)
	_orph_backdrop_key = backdrop_key
	_orph_bg.texture = PamanaUITheme.load_tex(target_tex)
	if changed and not immediate and not PamanaUITheme._is_reduced_motion():
		_stage_fade.modulate.a = 0.72
		var tw := create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_stage_fade, "modulate:a", 0.0, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _update_orphanage_cast(cast_list: Array, immediate: bool) -> void:
	var seen_ids: Dictionary = {}
	for entry: Dictionary in cast_list:
		var cid := str(entry["id"])
		seen_ids[cid] = true
		var target_pos: Vector2 = (entry["pos"] as Vector2).round()
		var dir := str(entry.get("dir", "down"))
		var anim_req := str(entry.get("anim", "idle"))
		var holder: Node2D = _orph_actor_map.get(cid, null) as Node2D
		var is_new := (holder == null or not is_instance_valid(holder))

		if is_new:
			holder = Node2D.new()
			holder.name = "Actor_" + cid
			holder.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var sh := Polygon2D.new()
			sh.name = "Shadow"
			var rx := 15.0 if cid.contains("ADOPTIVE") else (13.0 if cid.contains("ELIAS") else 11.0)
			sh.polygon = _make_ellipse(rx, rx * 0.34)
			sh.color = Color(0.05, 0.07, 0.05, 0.42)
			holder.add_child(sh)

			var sp := Sprite2D.new()
			sp.name = "Sprite"
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sp.set_meta("hd_base_pos", Vector2.ZERO)
			holder.add_child(sp)

			_orph_actors_root.add_child(holder)
			_orph_actor_map[cid] = holder
			if entry.has("from") and not immediate and not PamanaUITheme._is_reduced_motion():
				holder.position = (entry["from"] as Vector2).round()
				holder.modulate.a = 0.0
			else:
				holder.position = target_pos
				holder.modulate.a = 1.0

		var sprite := holder.get_node("Sprite") as Sprite2D
		_apply_hd_actor(sprite, cid, anim_req, dir)

		if immediate or PamanaUITheme._is_reduced_motion():
			holder.position = target_pos
			holder.modulate.a = 1.0
		else:
			var tw := create_tween().set_parallel(true)
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(holder, "position", target_pos, 0.52).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(holder, "modulate:a", 1.0, 0.35)

	# Clean up actors not in this beat
	var to_remove: Array[String] = []
	for cid: String in _orph_actor_map.keys():
		if not seen_ids.has(cid):
			to_remove.append(cid)
	for cid: String in to_remove:
		var node := _orph_actor_map[cid] as Node
		_orph_actor_map.erase(cid)
		if is_instance_valid(node):
			node.queue_free()


func _refresh_letter_text() -> void:
	if not _letter_body_lbl:
		return
	_letter_body_lbl.text = (
		"Dear %s,\n\n"
		+ "The valley smells like rain and fresh palay. Today I helped tend our first rows of rice. "
		+ "Every evening I look across the yard and remember the handshake we made at the gate.\n\n"
		+ "Take care of yourself. Someday, we'll have a place we can call home.\n\n"
		+ "— Your Kuya Elias"
	) % _cached_mc_name


func _update_letter_phase(phase: String) -> void:
	if not _letter_vignette_sprite:
		return
	var cid := "PAM-ELIAS" if phase == "grown" else "PAM-CUT-YOUNG-ELIAS"
	var anim_req := "farming_pose" if phase == "grown" else "promise_reassure"
	_letter_vignette_sprite.set_meta("hd_base_pos", Vector2(85, 118))
	_apply_hd_actor(_letter_vignette_sprite, cid, anim_req, "down", 96.0)
	if _letter_vignette_tag:
		_letter_vignette_tag.text = "Elias on the Farm" if phase == "grown" else "Young Elias's Promise"


func _refresh_phone_actors(adult_mc_id: String) -> void:
	if _phone_header_avatar:
		_phone_header_avatar.texture = CharacterLibrary.get_portrait("PAM-ELIAS", "happy")
	if _phone_elias_sprite:
		_phone_elias_sprite.set_meta("hd_base_pos", Vector2.ZERO)
		_apply_hd_actor(_phone_elias_sprite, "PAM-ELIAS", "farming_pose", "right", 104.0)
	if _phone_mc_sprite:
		_phone_mc_sprite.set_meta("hd_base_pos", Vector2.ZERO)
		_apply_hd_actor(_phone_mc_sprite, adult_mc_id, "idle", "left", 104.0)


func _update_phone_phase(phase: int, elias_anim: String = "idle", mc_anim: String = "idle") -> void:
	if not _phone_msg_box:
		return
	for ch: Node in _phone_msg_box.get_children():
		_phone_msg_box.remove_child(ch)
		ch.queue_free()

	var adult_mc_id := "PAM-MC-FEMALE" if _cached_mc_gender == "female" else "PAM-MC-MALE"

	if phase == 1:
		_phone_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_03_DESK)
		_phone_bg.modulate = Color(1.0, 0.98, 0.94, 1.0)
		_phone_tint_rect.color = Color(0.06, 0.08, 0.06, 0.24)
		_phone_elias_bg.modulate = Color(0.98, 0.94, 0.86, 1.0)
		_phone_mc_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_03_DESK)
		_phone_mc_bg.modulate = Color(0.98, 0.94, 0.86, 1.0)
		_phone_elias_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_phone_mc_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_phone_elias_lbl.text = "Kuya Elias • Valley"
		_phone_elias_lbl.add_theme_color_override("font_color", PamanaUITheme.COLOR_GOLD)
		_phone_mc_lbl.text = "%s • City" % _cached_mc_name
		_phone_mc_lbl.add_theme_color_override("font_color", PamanaUITheme.COLOR_CREAM)
		_phone_header_avatar.texture = CharacterLibrary.get_portrait("PAM-ELIAS", "happy")
		_apply_hd_actor(_phone_elias_sprite, "PAM-ELIAS", elias_anim, "right", 104.0)
		_apply_hd_actor(_phone_mc_sprite, adult_mc_id, mc_anim, "left", 104.0)

		_add_chat_bubble("Kuya Elias", "Come visit when you're free. I'll teach you how to grow crops.", false, false)
		_add_chat_bubble(_cached_mc_name, "I'm looking forward to it, Kuya.", true, false)
		_phone_status_lbl.text = "Connected  •  Across the Years"
		_phone_status_lbl.add_theme_color_override("font_color", Color("#93c4a7"))

	elif phase == 2:
		_phone_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_04_NIGHT)
		_phone_bg.modulate = Color(0.96, 0.96, 1.0, 1.0)
		_phone_tint_rect.color = Color(0.04, 0.06, 0.11, 0.28)
		_phone_elias_bg.modulate = Color(0.68, 0.74, 0.84, 1.0)
		_phone_mc_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_04_NIGHT)
		_phone_mc_bg.modulate = Color(0.94, 0.95, 1.0, 1.0)
		_phone_elias_root.modulate = Color(0.92, 0.94, 1.0, 0.92)
		_phone_mc_root.modulate = Color(0.96, 0.98, 1.0, 1.0)
		_phone_elias_lbl.text = "Kuya Elias • Valley"
		_phone_elias_lbl.add_theme_color_override("font_color", Color("#d8c292"))
		_phone_mc_lbl.text = "%s • Evening" % _cached_mc_name
		_phone_mc_lbl.add_theme_color_override("font_color", PamanaUITheme.COLOR_CREAM)
		_phone_header_avatar.texture = CharacterLibrary.get_portrait("PAM-ELIAS", "neutral")
		_apply_hd_actor(_phone_elias_sprite, "PAM-ELIAS", elias_anim, "right", 104.0)
		_apply_hd_actor(_phone_mc_sprite, adult_mc_id, mc_anim, "left", 104.0)

		_add_chat_bubble("Kuya Elias", "Come visit when you're free. I'll teach you how to grow crops.", false, false)
		_add_chat_bubble(_cached_mc_name, "I'm looking forward to it, Kuya.", true, false)
		_phone_status_lbl.text = "One Quiet Evening  •  New Message"
		_phone_status_lbl.add_theme_color_override("font_color", Color("#e2be82"))

	elif phase == 3:
		_phone_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_04_NIGHT)
		_phone_bg.modulate = Color(0.92, 0.94, 1.0, 1.0)
		_phone_tint_rect.color = Color(0.04, 0.06, 0.12, 0.34)
		_phone_elias_bg.modulate = Color(0.48, 0.54, 0.66, 1.0)
		_phone_mc_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_04_NIGHT)
		_phone_mc_bg.modulate = Color(0.92, 0.94, 1.0, 1.0)
		_phone_elias_root.modulate = Color(0.86, 0.90, 1.0, 0.85)
		_phone_mc_root.modulate = Color(0.98, 0.98, 1.0, 1.0)
		_phone_elias_lbl.text = "Kuya Elias • Uneasy"
		_phone_elias_lbl.add_theme_color_override("font_color", Color("#f2b166"))
		_phone_mc_lbl.text = "%s • Worried" % _cached_mc_name
		_phone_mc_lbl.add_theme_color_override("font_color", PamanaUITheme.COLOR_CREAM)
		_phone_header_avatar.texture = CharacterLibrary.get_portrait("PAM-ELIAS", "concerned")
		_apply_hd_actor(_phone_elias_sprite, "PAM-ELIAS", elias_anim, "down", 104.0)
		_apply_hd_actor(_phone_mc_sprite, adult_mc_id, mc_anim, "left", 104.0)

		_add_chat_bubble("Kuya Elias", "There's a meeting I don't feel good about.", false, true)
		_add_chat_bubble(_cached_mc_name, "Kuya, are you okay?", true, false)
		_phone_status_lbl.text = "Last Message  •  No Reply"
		_phone_status_lbl.add_theme_color_override("font_color", Color("#f2b166"))

	else:
		_phone_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_04_NIGHT)
		_phone_bg.modulate = Color(0.86, 0.90, 0.98, 1.0)
		_phone_tint_rect.color = Color(0.03, 0.05, 0.10, 0.42)
		_phone_elias_bg.modulate = Color(0.28, 0.34, 0.44, 1.0)
		_phone_mc_bg.texture = PamanaUITheme.load_tex(TEX_SCENE_04_NIGHT)
		_phone_mc_bg.modulate = Color(0.90, 0.92, 1.0, 1.0)
		_phone_elias_root.modulate = Color(0.70, 0.78, 0.92, 0.28)
		_phone_mc_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
		_phone_elias_lbl.text = "Kuya Elias • No Signal"
		_phone_elias_lbl.add_theme_color_override("font_color", Color("#e87b6b"))
		_phone_mc_lbl.text = "%s • Resolved" % _cached_mc_name
		_phone_mc_lbl.add_theme_color_override("font_color", PamanaUITheme.COLOR_GOLD)
		_phone_header_avatar.texture = CharacterLibrary.get_portrait("PAM-ELIAS", "serious")
		_apply_hd_actor(_phone_elias_sprite, "PAM-ELIAS", elias_anim, "down", 104.0)
		_apply_hd_actor(_phone_mc_sprite, adult_mc_id, mc_anim, "left", 104.0)

		_add_chat_bubble("Kuya Elias", "There's a meeting I don't feel good about.", false, true)
		_add_chat_bubble(_cached_mc_name, "Kuya, are you okay?", true, false)
		_add_chat_bubble(_cached_mc_name, "Fourteen days... I'm coming to find you.", true, false)
		_phone_status_lbl.text = "● Unanswered  •  Fourteen Days of Silence"
		_phone_status_lbl.add_theme_color_override("font_color", Color("#e87b6b"))


func _refresh_journey_actors(adult_mc_id: String) -> void:
	if _journey_road_mc_sprite:
		_journey_road_mc_sprite.set_meta("hd_base_pos", Vector2.ZERO)
		_apply_hd_actor(_journey_road_mc_sprite, adult_mc_id, "walk", "up", 82.0)


func _update_journey_phase(phase: String, immediate: bool, action: String = "walk") -> void:
	_journey_phase = phase
	if _journey_walk_tween and _journey_walk_tween.is_valid():
		_journey_walk_tween.kill()
		_journey_walk_tween = null
	var adult_mc_id := "PAM-MC-FEMALE" if _cached_mc_gender == "female" else "PAM-MC-MALE"
	if _journey_bus_group:
		_journey_bus_group.visible = (phase == "bus")
	if _journey_road_group:
		_journey_road_group.visible = (phase != "bus")
	if phase != "bus":
		if action == "pause":
			var pause_anim := "determined" if _cached_mc_gender == "male" else "idle"
			_apply_hd_actor(_journey_road_mc_sprite, adult_mc_id, pause_anim, "up", 82.0)
			if _journey_road_mc_root:
				_journey_road_mc_root.position = Vector2(320, 178)
		else:
			_apply_hd_actor(_journey_road_mc_sprite, adult_mc_id, "walk", "up", 82.0)
			if _journey_road_mc_root:
				if immediate or PamanaUITheme._is_reduced_motion():
					_journey_road_mc_root.position = Vector2(320, 188)
				else:
					_journey_road_mc_root.position = Vector2(320, 204)
					_journey_walk_tween = create_tween()
					_journey_walk_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
					_journey_walk_tween.tween_property(_journey_road_mc_root, "position", Vector2(320, 178), 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
					_journey_walk_tween.tween_callback(func():
						if is_instance_valid(_journey_road_mc_sprite):
							_apply_hd_actor(_journey_road_mc_sprite, adult_mc_id, "idle", "up", 82.0)
					)


func _add_chat_bubble(sender: String, msg: String, from_mc: bool, alert: bool) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END if from_mc else BoxContainer.ALIGNMENT_BEGIN
	_phone_msg_box.add_child(row)

	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(182, 0)
	var sb := StyleBoxFlat.new()
	if alert:
		sb.bg_color = Color("#3a231c", 0.96)
		sb.border_color = Color("#e09145")
	elif from_mc:
		sb.bg_color = Color("#204133", 0.96)
		sb.border_color = Color("#5d997b")
	else:
		sb.bg_color = Color("#1e2d29", 0.96)
		sb.border_color = Color("#4d695f")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	row.add_child(p)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	p.add_child(vb)

	var sl := Label.new()
	sl.text = sender
	if _font_bold:
		sl.add_theme_font_override("font", _font_bold)
	sl.add_theme_font_size_override("font_size", 7)
	sl.add_theme_color_override("font_color", Color("#f4c97a") if alert else (Color("#9ee0bc") if from_mc else COL_GOLD))
	vb.add_child(sl)

	var ml := Label.new()
	ml.text = msg
	ml.custom_minimum_size = Vector2(170, 0)
	ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_regular:
		ml.add_theme_font_override("font", _font_regular)
	ml.add_theme_font_size_override("font_size", 7)
	ml.add_theme_color_override("font_color", COL_CREAM)
	vb.add_child(ml)


func _resolve_hd_sprite_info(cid: String, anim_req: String, dir: String) -> Dictionary:
	# All 8 PAMANA_02 Character Reference Bible full-body artworks natively face 3/4 RIGHT.
	match cid:
		"PAM-CUT-YOUNG-ELIAS":
			if anim_req == "farewell":
				return {"path": HD_YOUNG_ELIAS_FAREWELL, "flip_h": (dir == "left"), "default_h": 72.0}
			return {"path": HD_YOUNG_ELIAS, "flip_h": (dir == "left"), "default_h": 72.0}
		"PAM-CUT-YOUNG-MC-MALE":
			return {"path": HD_YOUNG_MC_MALE, "flip_h": (dir == "left"), "default_h": 60.0}
		"PAM-CUT-YOUNG-MC-FEMALE":
			return {"path": HD_YOUNG_MC_FEMALE, "flip_h": (dir == "left"), "default_h": 60.0}
		"PAM-CUT-ADOPTIVE-FATHER":
			return {"path": HD_ADOPTIVE_FATHER, "flip_h": (dir == "left"), "default_h": 84.0}
		"PAM-CUT-ADOPTIVE-MOTHER":
			return {"path": HD_ADOPTIVE_MOTHER, "flip_h": (dir == "left"), "default_h": 80.0}
		"PAM-ELIAS":
			return {"path": HD_ADULT_ELIAS, "flip_h": (dir == "left"), "default_h": 96.0}
		"PAM-MC-MALE":
			if dir == "up":
				return {"path": HD_ADULT_MC_MALE_BACK, "flip_h": false, "default_h": 82.0}
			return {"path": HD_ADULT_MC_MALE, "flip_h": (dir == "left"), "default_h": 96.0}
		"PAM-MC-FEMALE":
			if dir == "up":
				return {"path": HD_ADULT_MC_FEMALE_BACK, "flip_h": false, "default_h": 82.0}
			return {"path": HD_ADULT_MC_FEMALE, "flip_h": (dir == "left"), "default_h": 96.0}
		_:
			return {"path": HD_ADULT_ELIAS, "flip_h": false, "default_h": 80.0}


func _apply_hd_actor(sp: Sprite2D, cid: String, state: String, dir: String, target_h: float = 0.0) -> void:
	if not sp:
		return
	var info := _resolve_hd_sprite_info(cid, state, dir)
	var tex := PamanaUITheme.load_tex(str(info["path"]))
	if not tex:
		return
	sp.texture = tex
	sp.flip_h = bool(info["flip_h"])
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sp.centered = true
	var tex_h := maxf(1.0, float(tex.get_height()))
	var use_h := target_h if target_h > 0.0 else float(info["default_h"])
	var sc := use_h / tex_h
	sp.scale = Vector2(sc, sc)
	sp.offset = Vector2(0.0, -(tex_h * 0.5) + 2.0)
	var base_pos := sp.get_meta("hd_base_pos", Vector2.ZERO) as Vector2
	sp.position = base_pos
	sp.rotation = 0.0
	sp.set_meta("hd_base_scale", sc)
	sp.set_meta("hd_action", state)
	sp.set_meta("hd_dir_sign", 1.0 if dir == "right" else (-1.0 if dir == "left" else 0.0))
	sp.set_meta("hd_phase", float(abs(cid.hash()) % 628) * 0.01)


func _animate_hd_sprite(sp: Sprite2D, t: float) -> void:
	if not sp or not is_instance_valid(sp) or not sp.has_meta("hd_base_scale"):
		return
	var base_sc := float(sp.get_meta("hd_base_scale", 0.3))
	var base_pos := sp.get_meta("hd_base_pos", Vector2.ZERO) as Vector2
	var act := str(sp.get_meta("hd_action", "idle"))
	var dir_s := float(sp.get_meta("hd_dir_sign", 0.0))
	var ph := float(sp.get_meta("hd_phase", 0.0))

	var sx := base_sc
	var sy := base_sc
	var ox := 0.0
	var oy := 0.0
	var rot := 0.0

	match act:
		"walk":
			var stride := sin((t + ph) * 9.0)
			oy = -absf(stride) * 2.2
			rot = stride * 0.032
			sy = base_sc * (1.0 + absf(stride) * 0.018)
		"farewell":
			var w := sin((t + ph) * 6.0)
			oy = -absf(w) * 0.9
			rot = -0.015 + w * 0.04
		"handshake_offer":
			var p := sin((t + ph) * 4.5)
			ox = dir_s * (1.8 + p * 0.7)
			rot = dir_s * (0.024 + p * 0.01)
		"promise_reassure", "talk", "greet":
			var talk_b := absf(sin((t + ph) * 5.0))
			oy = -talk_b * 1.1
			rot = dir_s * 0.02
			sy = base_sc * (1.0 + talk_b * 0.014)
		"listen_promise", "reassuring_nod", "welcome_elias":
			var nod := sin((t + ph) * 2.8)
			rot = dir_s * (0.014 + nod * 0.016)
			sy = base_sc * (1.0 + nod * 0.012)
		"determined":
			sy = base_sc * (1.01 + sin((t + ph) * 2.0) * 0.008)
		"concern":
			rot = -0.012
			sy = base_sc * (0.992 + sin((t + ph) * 1.6) * 0.006)
		_:
			var br := sin((t + ph) * 2.2)
			sy = base_sc * (1.0 + br * 0.012)
			sx = base_sc * (1.0 - br * 0.006)

	sp.scale = Vector2(sx, sy)
	sp.position = base_pos + Vector2(ox, oy)
	sp.rotation = rot


# ============================================================================
# AMBIENT MOTION, TYPEWRITER & INPUT
# ============================================================================
func _process(delta: float) -> void:
	if not _active:
		return

	_stage_time += delta
	var reduced := PamanaUITheme._is_reduced_motion()

	if not reduced:
		# Subtle gentle camera drift on non-grounded backdrops only (grounded stages stay rock-steady)
		if _current_stage_id == "title_card" and _title_bg:
			_title_bg.position.x = -16.0 + sin(_stage_time * 0.25) * 8.0
		elif _current_stage_id == "letters_montage" and _letter_bg:
			_letter_bg.position.x = -12.0 + sin(_stage_time * 0.20) * 6.0
		elif _current_stage_id == "journey_back" and _journey_phase == "bus" and _journey_bus_bg:
			_journey_bus_bg.position.x = -16.0 + sin(_stage_time * 0.35) * 10.0
			_journey_bus_bg.position.y = -14.0 + sin(_stage_time * 1.6) * 1.2

		# Living expressive animation on active HD cutscene sprites
		match _current_stage_id:
			"orphanage_courtyard":
				for holder_v: Variant in _orph_actor_map.values():
					var holder := holder_v as Node2D
					if holder and is_instance_valid(holder):
						_animate_hd_sprite(holder.get_node_or_null("Sprite") as Sprite2D, _stage_time)
			"letters_montage":
				_animate_hd_sprite(_letter_vignette_sprite, _stage_time)
			"phone_and_years":
				_animate_hd_sprite(_phone_elias_sprite, _stage_time)
				_animate_hd_sprite(_phone_mc_sprite, _stage_time)
			"journey_back":
				if _journey_phase != "bus":
					_animate_hd_sprite(_journey_road_mc_sprite, _stage_time)
					if _journey_walk_tween and _journey_walk_tween.is_valid() and _journey_walk_tween.is_running():
						_journey_step_timer += delta
						if _journey_step_timer >= 0.36:
							_journey_step_timer = 0.0
							if _voice_audio:
								_voice_audio.play_soft_footstep("gravel")

	if _is_typing:
		_shown_chars += delta * _get_cps()
		var cnt := int(_shown_chars)
		var lbl := _active_text_label()
		if cnt >= _full_text.length():
			_complete_typing_immediately()
		else:
			lbl.visible_characters = cnt
	else:
		if not reduced:
			_bob_t += delta * 4.8
			var off_y := sin(_bob_t) * 1.4
			if _narrator_cont_icon and _narrator_cont_icon.visible:
				_narrator_cont_icon.position.y = off_y
			if _dlg_cont_icon and _dlg_cont_icon.visible:
				_dlg_cont_icon.position.y = off_y
		if _auto_advance:
			_auto_wait += delta
			var hold := maxf(_current_step_hold, clampf(1.8 + float(_full_text.length()) * 0.020, 2.2, 5.2))
			if _auto_wait >= hold:
				_auto_wait = 0.0
				_advance_step()


func _active_text_label() -> Label:
	return _narrator_text_lbl if _narrator_dock.visible else _dlg_text_lbl


func _complete_typing_immediately() -> void:
	_is_typing = false
	_active_text_label().visible_characters = -1
	_update_hints()


func _update_hints() -> void:
	var is_last := (_step_idx >= _steps.size() - 1)
	var txt := "[Space / E / Click] Finish Line" if _is_typing else ("[Space / E / Click] Arrive at Farm" if is_last else "[Space / E / Click] Continue")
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


func _advance_step() -> void:
	if not _active:
		return
	if _is_typing:
		_complete_typing_immediately()
		return
	PamanaUITheme.play_sfx("click")
	_step_idx += 1
	_render_step(false)


func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			PamanaUITheme.play_sfx("click")
			finish(true)
		elif event.keycode in [KEY_SPACE, KEY_E, KEY_ENTER]:
			get_viewport().set_input_as_handled()
			_advance_step()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var pos := (event as InputEventMouseButton).position
		# Let top bar buttons handle clicks directly
		if pos.y <= TOP_BAR_H:
			return
		get_viewport().set_input_as_handled()
		_advance_step()


func finish(skipped: bool) -> void:
	if not _active or _finishing:
		return
	_finishing = true
	_active = false
	_is_typing = false
	_auto_advance = false
	if _cam_tween and _cam_tween.is_valid():
		_cam_tween.kill()
	if _title_overlay_tween and _title_overlay_tween.is_valid():
		_title_overlay_tween.kill()
	if _journey_walk_tween and _journey_walk_tween.is_valid():
		_journey_walk_tween.kill()
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("set_dialogue_ducked"):
		am.call("set_dialogue_ducked", false)
	if _voice_audio:
		_voice_audio.fade_music_out(0.55)
	if TimeManager:
		TimeManager.remove_pause_reason("cutscene")
	var ml := Engine.get_main_loop() as SceneTree
	var gsm := ml.root.get_node_or_null("GameStateManager") if ml else null
	if gsm:
		gsm.set("prologue_completed", true)
		if gsm.has_method("mark_cutscene_played"):
			gsm.call("mark_cutscene_played", "cutscene_01")
			gsm.call("mark_cutscene_played", "CS_INTRO_01")
		if gsm.has_method("set_intro_part2_pending") and not bool(gsm.call("has_played_cutscene", "CS_INTRO_02")):
			gsm.call("set_intro_part2_pending", true)
	if hold_black_on_finish and _exit_curtain:
		# Smoothly fade Part 1 into black, then hold full black curtain behind LoadingTransition
		_exit_curtain.visible = true
		if PamanaUITheme._is_reduced_motion():
			_exit_curtain.modulate.a = 1.0
			_finishing = false
			cutscene_finished.emit(skipped)
		else:
			_exit_curtain.modulate.a = 0.0
			var fade_dur := 0.22 if skipped else 0.45
			var tw := create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(_exit_curtain, "modulate:a", 1.0, fade_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_callback(func():
				_finishing = false
				cutscene_finished.emit(skipped)
			)
	else:
		visible = false
		_finishing = false
		cutscene_finished.emit(skipped)


func _get_cps() -> float:
	var ml := Engine.get_main_loop() as SceneTree
	var sm := ml.root.get_node_or_null("SettingsManager") if ml else null
	if sm and sm.has_method("get_text_cps"):
		return float(sm.call("get_text_cps"))
	return 38.0


# ============================================================================
# GEOMETRY & PROP HELPERS
# ============================================================================
func _add_stage_prop(parent: Node2D, tex_path: String, pos: Vector2, sc: Vector2, tint: Color = Color.WHITE) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = PamanaUITheme.load_tex(tex_path)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = pos
	sp.scale = sc
	sp.modulate = tint
	parent.add_child(sp)
	return sp


func _make_vertical_gradient(colors: PackedColorArray, offsets: PackedFloat32Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = colors
	g.offsets = offsets
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 4
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_LINEAR
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	return gt


func _make_ellipse(rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(14):
		var a := float(i) * TAU / 14.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _make_circle(r: float, segs: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(segs):
		var a := float(i) * TAU / float(segs)
		pts.append(Vector2(cos(a) * r, sin(a) * r))
	return pts


func _make_sun_motes(center: Vector2, extents: Vector2, amount: int, col: Color) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = center
	p.amount = amount
	p.lifetime = 5.0
	p.preprocess = 2.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = Vector2(0.35, -0.4)
	p.spread = 45.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.5
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = col
	return p
