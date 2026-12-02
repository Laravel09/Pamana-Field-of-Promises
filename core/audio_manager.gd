extends Node
## PAMANA Centralized Music, Ambience & Foley, Gameplay SFX & Voice Audio Coordinator (V4.0)
## Strict 5-child bus hierarchy under Master: BGM, Ambience (Ambience & Foley), SFX (Gameplay & Action),
## Voice (Narration & Voice), UI (UI & Notifications).
## Single-track crossfaded BGM with natural extended-gameplay ambience breathers, TimeManager-synced Ambience,
## multi-variant Gameplay SFX & Foley with per-event cooldowns, and dynamic Dialogue/Voice/Pause/Interior ducking.
## Zero procedural fallback noise; loads curated .wav/.ogg assets from res://audio/.

signal music_changed(cue_id: String)
signal ambient_changed(ambient_id: String)

## Authoritative 13-track acoustic Filipino-inspired soundtrack mapped cleanly to all 30+ story/map cue IDs
const CORE_MUSIC_PATHS: Dictionary = {
	"fields_of_promise": "res://audio/music/pam_bgm_menu_fields_of_promise.wav",
	"farm_day": "res://audio/music/pam_bgm_farm_day.wav",
	"farmhouse_interior": "res://audio/music/pam_bgm_farmhouse_interior.wav",
	"evening_quiet": "res://audio/music/pam_bgm_evening_quiet.wav",
	"barangay": "res://audio/music/pam_bgm_barangay.wav",
	"river_forest": "res://audio/music/pam_bgm_river_forest.wav",
	"newdawn": "res://audio/music/pam_bgm_newdawn.wav",
	"farm_restored": "res://audio/music/pam_bgm_farm_restored.wav",
	"prologue_warm": "res://audio/music/pam_bgm_prologue_warm.wav",
	"prologue_silence": "res://audio/music/pam_bgm_prologue_silence.wav",
	"road_back": "res://audio/music/pam_bgm_road_back.wav",
	"ending_good": "res://audio/music/pam_bgm_ending_good.wav",
	"ending_bad": "res://audio/music/pam_bgm_ending_bad.wav",
}

## Working soundtrack registry (Appendix G + Master Plan V1.0) — preserves all 30+ cue IDs
## and falls back cleanly to their matching core composition until dedicated overrides exist.
const MUSIC_CUES: Dictionary = {
	# Menu & Global
	"fields_of_promise": {"title": "Fields of Promise", "path": "res://audio/music/pam_bgm_menu_fields_of_promise.wav", "core": "fields_of_promise", "loop": true},
	"farmhouse_interior": {"title": "Hearth & Memory", "path": "res://audio/music/pam_bgm_farmhouse_interior.wav", "core": "farmhouse_interior", "loop": true},
	"evening_quiet": {"title": "Dusk Over the Valley", "path": "res://audio/music/pam_bgm_evening_quiet.wav", "core": "evening_quiet", "loop": true},
	"farm_restored": {"title": "Fields of Tomorrow", "path": "res://audio/music/pam_bgm_farm_restored.wav", "core": "farm_restored", "loop": true},
	# Part 1 — The Promise
	"before_we_parted": {"title": "Before We Parted", "path": "res://audio/music/before_we_parted.ogg", "core": "prologue_warm", "loop": true},
	"a_place_called_home": {"title": "A Place Called Home", "path": "res://audio/music/a_place_called_home.ogg", "core": "prologue_warm", "loop": true},
	"place_called_home": {"title": "A Place Called Home", "path": "res://audio/music/a_place_called_home.ogg", "core": "prologue_warm", "loop": true},
	"across_the_years": {"title": "Across the Years", "path": "res://audio/music/across_the_years.ogg", "core": "prologue_warm", "loop": true},
	"unanswered": {"title": "Unanswered", "path": "res://audio/music/unanswered.ogg", "core": "prologue_silence", "loop": true},
	"the_road_back": {"title": "The Road Back", "path": "res://audio/music/the_road_back.ogg", "core": "road_back", "loop": true},
	"road_back": {"title": "The Road Back", "path": "res://audio/music/the_road_back.ogg", "core": "road_back", "loop": true},
	# Part 2 / MQ1
	"the_road_back_reprise": {"title": "The Road Back — Reprise", "path": "res://audio/music/the_road_back_reprise.ogg", "core": "road_back", "loop": true},
	"a_forgotten_home": {"title": "A Forgotten Home", "path": "res://audio/music/a_forgotten_home.ogg", "core": "road_back", "loop": true},
	"forgotten_home": {"title": "A Forgotten Home", "path": "res://audio/music/a_forgotten_home.ogg", "core": "road_back", "loop": true},
	"where_are_you_kuya": {"title": "Where Are You, Kuya?", "path": "res://audio/music/where_are_you_kuya.ogg", "core": "prologue_silence", "loop": true},
	"the_silent_farm": {"title": "The Silent Farm", "path": "res://audio/music/the_silent_farm.ogg", "core": "farm_day", "loop": true},
	"a_home_worth_saving": {"title": "A Home Worth Saving", "path": "res://audio/music/a_home_worth_saving.ogg", "core": "farm_day", "loop": true},
	"seeds_of_tomorrow": {"title": "Seeds of Tomorrow", "path": "res://audio/music/seeds_of_tomorrow.ogg", "core": "farm_day", "loop": true},
	"unspoken_concerns": {"title": "Unspoken Concerns", "path": "res://audio/music/unspoken_concerns.ogg", "core": "prologue_silence", "loop": true},
	"the_promise_we_keep": {"title": "The Promise We Keep", "path": "res://audio/music/the_promise_we_keep.ogg", "core": "farm_day", "loop": true},
	"promise_we_keep": {"title": "The Promise We Keep", "path": "res://audio/music/the_promise_we_keep.ogg", "core": "farm_day", "loop": true},
	# MQ2
	"roots_of_the_barangay": {"title": "Roots of the Barangay", "path": "res://audio/music/roots_of_the_barangay.ogg", "core": "barangay", "loop": true},
	"divided_voices": {"title": "Divided Voices", "path": "res://audio/music/divided_voices.ogg", "core": "barangay", "loop": true},
	"beyond_the_barangay": {"title": "Beyond the Barangay", "path": "res://audio/music/beyond_the_barangay.ogg", "core": "barangay", "loop": true},
	# MQ3
	"growing_hope": {"title": "Growing Hope", "path": "res://audio/music/growing_hope.ogg", "core": "river_forest", "loop": true},
	"a_familiar_path": {"title": "A Familiar Path", "path": "res://audio/music/a_familiar_path.ogg", "core": "river_forest", "loop": true},
	"beneath_the_surface": {"title": "Beneath the Surface", "path": "res://audio/music/beneath_the_surface.ogg", "core": "river_forest", "loop": true},
	"beyond_the_river": {"title": "Beyond the River", "path": "res://audio/music/beyond_the_river.ogg", "core": "river_forest", "loop": true},
	# MQ4
	"fields_under_pressure": {"title": "Fields Under Pressure", "path": "res://audio/music/fields_under_pressure.ogg", "core": "newdawn", "loop": true},
	"the_unspoken_memory": {"title": "The Unspoken Memory", "path": "res://audio/music/the_unspoken_memory.ogg", "core": "newdawn", "loop": true},
	"fragments_of_truth": {"title": "Fragments of Truth", "path": "res://audio/music/fragments_of_truth.ogg", "core": "newdawn", "loop": true},
	"the_truth_behind_the_silence": {"title": "The Truth Behind the Silence", "path": "res://audio/music/the_truth_behind_the_silence.ogg", "core": "prologue_silence", "loop": true},
	# MQ5
	"the_weight_of_the_truth": {"title": "The Weight of the Truth", "path": "res://audio/music/the_weight_of_the_truth.ogg", "core": "prologue_silence", "loop": true},
	"a_glimmer_of_hope": {"title": "A Glimmer of Hope", "path": "res://audio/music/a_glimmer_of_hope.ogg", "core": "road_back", "loop": true},
	"before_the_promise_breaks": {"title": "Before the Promise Breaks", "path": "res://audio/music/before_the_promise_breaks.ogg", "core": "prologue_silence", "loop": true},
	# MQ6 & Endings
	"before_everything_changes": {"title": "Before Everything Changes", "path": "res://audio/music/before_everything_changes.ogg", "core": "prologue_silence", "loop": true},
	"the_weight_of_our_choices": {"title": "The Weight of Our Choices", "path": "res://audio/music/the_weight_of_our_choices.ogg", "core": "prologue_silence", "loop": true},
	"good_reunion": {"title": "Together Again", "path": "res://audio/music/pam_bgm_ending_good.wav", "core": "ending_good", "loop": true},
	"bad_aftermath": {"title": "A Promise Unfinished", "path": "res://audio/music/pam_bgm_ending_bad.wav", "core": "ending_bad", "loop": true},
	"credits_reprise": {"title": "Fields of Promise — Reprise", "path": "res://audio/music/pam_bgm_ending_good.wav", "core": "ending_good", "loop": true},
}

const AMBIENT_CUES: Dictionary = {
	"farm_countryside": {"title": "Farm Birds & Breeze", "path": "res://audio/ambient/pam_amb_farm_day.wav", "db": -10.0, "oneshots": ["bird_01", "bird_02", "bird_03", "leaves_01"]},
	"farmhouse_interior": {"title": "Quiet Farmhouse Room", "path": "res://audio/ambient/pam_amb_interior_quiet.wav", "db": -14.0, "oneshots": []},
	"barangay_village": {"title": "Barangay Warm Atmosphere", "path": "res://audio/ambient/pam_amb_barangay_day.wav", "db": -10.5, "oneshots": ["bird_01", "bird_03", "leaves_01"]},
	"barangay_hall": {"title": "Barangay Hall Room", "path": "res://audio/ambient/pam_amb_interior_quiet.wav", "db": -14.0, "oneshots": []},
	"riverside_forest": {"title": "Flowing River & Leaves", "path": "res://audio/ambient/pam_amb_river_forest.wav", "db": -9.5, "oneshots": ["bird_02", "bird_03", "leaves_01"]},
	"newdawn_site": {"title": "Open Development Site Wind", "path": "res://audio/ambient/pam_amb_newdawn_site.wav", "db": -11.0, "oneshots": []},
	"night_quiet": {"title": "Quiet Evening Crickets", "path": "res://audio/ambient/pam_amb_evening_crickets.wav", "db": -11.0, "oneshots": ["cricket_01"]},
	"silence_breeze": {"title": "Soft Countryside Breeze", "path": "res://audio/ambient/pam_amb_farm_day.wav", "db": -13.0, "oneshots": []},
}

const AMBIENT_ONESHOTS: Dictionary = {
	"bird_01": "res://audio/ambient/pam_amb_bird_01.wav",
	"bird_02": "res://audio/ambient/pam_amb_bird_02.wav",
	"bird_03": "res://audio/ambient/pam_amb_bird_03.wav",
	"leaves_01": "res://audio/ambient/pam_amb_leaves_01.wav",
	"cricket_01": "res://audio/ambient/pam_amb_cricket_01.wav",
}

const LANDMARK_AMBIENCE: Dictionary = {
	"river": "res://audio/ambient/pam_amb_landmark_river.wav",
	"well": "res://audio/ambient/pam_amb_landmark_river.wav",
	"workshop": "res://audio/ambient/pam_amb_landmark_workshop.wav",
	"machinery": "res://audio/ambient/pam_amb_landmark_workshop.wav",
}

## Gameplay & Action SFX (Bus: SFX) and World Foley / Footsteps (Bus: Ambience)
const SFX_CATALOG: Dictionary = {
	"farm_hoe_dry": {"bus": "SFX", "paths": [
		"res://audio/sfx/farming/pam_sfx_farm_hoe_dry.wav",
		"res://audio/sfx/farming/pam_sfx_farm_hoe_dry_02.wav",
		"res://audio/sfx/farming/pam_sfx_farm_hoe_dry_03.wav",
	], "db": -3.0, "cd_ms": 120, "jitter": 0.05},
	"farm_hoe_wet": {"bus": "SFX", "paths": [
		"res://audio/sfx/farming/pam_sfx_farm_hoe_wet.wav",
		"res://audio/sfx/farming/pam_sfx_farm_hoe_wet_02.wav",
		"res://audio/sfx/farming/pam_sfx_farm_hoe_wet_03.wav",
	], "db": -3.0, "cd_ms": 120, "jitter": 0.05},
	"farm_plant": {"bus": "SFX", "paths": [
		"res://audio/sfx/farming/pam_sfx_farm_plant.wav",
		"res://audio/sfx/farming/pam_sfx_farm_plant_02.wav",
		"res://audio/sfx/farming/pam_sfx_farm_plant_03.wav",
	], "db": -3.5, "cd_ms": 100, "jitter": 0.06},
	"farm_water": {"bus": "SFX", "paths": [
		"res://audio/sfx/farming/pam_sfx_farm_water.wav",
		"res://audio/sfx/farming/pam_sfx_farm_water_02.wav",
		"res://audio/sfx/farming/pam_sfx_farm_water_03.wav",
	], "db": -2.5, "cd_ms": 140, "jitter": 0.05},
	"farm_well_refill": {"bus": "SFX", "paths": ["res://audio/sfx/farming/pam_sfx_farm_well_refill.wav"], "db": -2.0, "cd_ms": 200, "jitter": 0.04},
	"farm_harvest": {"bus": "SFX", "paths": [
		"res://audio/sfx/farming/pam_sfx_farm_harvest.wav",
		"res://audio/sfx/farming/pam_sfx_farm_harvest_02.wav",
		"res://audio/sfx/farming/pam_sfx_farm_harvest_03.wav",
	], "db": -2.5, "cd_ms": 120, "jitter": 0.05},
	"farm_weeds": {"bus": "SFX", "paths": [
		"res://audio/sfx/farming/pam_sfx_farm_weeds.wav",
		"res://audio/sfx/farming/pam_sfx_farm_weeds_02.wav",
		"res://audio/sfx/farming/pam_sfx_farm_weeds_03.wav",
	], "db": -3.0, "cd_ms": 140, "jitter": 0.06},
	"tool_debris": {"bus": "SFX", "paths": [
		"res://audio/sfx/tools/pam_sfx_tool_debris.wav",
		"res://audio/sfx/tools/pam_sfx_tool_debris_02.wav",
		"res://audio/sfx/tools/pam_sfx_tool_debris_03.wav",
	], "db": -2.5, "cd_ms": 140, "jitter": 0.05},
	"tool_hammer": {"bus": "SFX", "paths": [
		"res://audio/sfx/tools/pam_sfx_tool_hammer.wav",
		"res://audio/sfx/tools/pam_sfx_tool_hammer_02.wav",
		"res://audio/sfx/tools/pam_sfx_tool_hammer_03.wav",
	], "db": -2.0, "cd_ms": 160, "jitter": 0.05},
	"tool_restore_done": {"bus": "SFX", "paths": ["res://audio/sfx/tools/pam_sfx_tool_restore_done.wav"], "db": -1.5, "cd_ms": 300, "jitter": 0.0},
	"tool_upgrade": {"bus": "SFX", "paths": ["res://audio/sfx/tools/pam_sfx_tool_upgrade.wav"], "db": -1.5, "cd_ms": 250, "jitter": 0.0},
	"tool_equip": {"bus": "SFX", "paths": ["res://audio/sfx/tools/pam_sfx_tool_equip.wav"], "db": -6.0, "cd_ms": 80, "jitter": 0.04},
	"econ_coin": {"bus": "SFX", "paths": [
		"res://audio/sfx/economy/pam_sfx_econ_coin.wav",
		"res://audio/sfx/economy/pam_sfx_econ_coin_02.wav",
		"res://audio/sfx/economy/pam_sfx_econ_coin_03.wav",
	], "db": -2.5, "cd_ms": 90, "jitter": 0.04},
	"econ_level_up": {"bus": "SFX", "paths": ["res://audio/sfx/economy/pam_sfx_econ_level_up.wav"], "db": -1.0, "cd_ms": 400, "jitter": 0.0},
	"foley_door_wood": {"bus": "Ambience", "paths": ["res://audio/foley/objects/pam_foley_door_wood.wav"], "db": -3.0, "cd_ms": 250, "jitter": 0.03},
	"foley_gate_lock": {"bus": "Ambience", "paths": ["res://audio/foley/objects/pam_foley_gate_lock.wav"], "db": -3.0, "cd_ms": 250, "jitter": 0.03},
	"foley_paper": {"bus": "Ambience", "paths": ["res://audio/foley/objects/pam_foley_paper.wav"], "db": -4.0, "cd_ms": 120, "jitter": 0.05},
	"foley_impact_muffled": {"bus": "Ambience", "paths": ["res://audio/foley/objects/pam_foley_impact_muffled.wav"], "db": -2.0, "cd_ms": 250, "jitter": 0.02},
	"step_grass": {"bus": "Ambience", "paths": [
		"res://audio/foley/footsteps/pam_foley_step_grass_01.wav",
		"res://audio/foley/footsteps/pam_foley_step_grass_02.wav",
		"res://audio/foley/footsteps/pam_foley_step_grass_03.wav",
	], "db": -9.0, "cd_ms": 185, "jitter": 0.06},
	"step_soil": {"bus": "Ambience", "paths": [
		"res://audio/foley/footsteps/pam_foley_step_soil_01.wav",
		"res://audio/foley/footsteps/pam_foley_step_soil_02.wav",
		"res://audio/foley/footsteps/pam_foley_step_soil_03.wav",
	], "db": -8.5, "cd_ms": 185, "jitter": 0.06},
	"step_gravel": {"bus": "Ambience", "paths": [
		"res://audio/foley/footsteps/pam_foley_step_gravel_01.wav",
		"res://audio/foley/footsteps/pam_foley_step_gravel_02.wav",
		"res://audio/foley/footsteps/pam_foley_step_gravel_03.wav",
	], "db": -8.5, "cd_ms": 185, "jitter": 0.06},
	"step_stone": {"bus": "Ambience", "paths": [
		"res://audio/foley/footsteps/pam_foley_step_stone_01.wav",
		"res://audio/foley/footsteps/pam_foley_step_stone_02.wav",
		"res://audio/foley/footsteps/pam_foley_step_stone_03.wav",
	], "db": -8.0, "cd_ms": 185, "jitter": 0.06},
	"step_wood": {"bus": "Ambience", "paths": [
		"res://audio/foley/footsteps/pam_foley_step_wood_01.wav",
		"res://audio/foley/footsteps/pam_foley_step_wood_02.wav",
		"res://audio/foley/footsteps/pam_foley_step_wood_03.wav",
	], "db": -8.0, "cd_ms": 185, "jitter": 0.05},
}

const SFX_POOL_SIZE := 6
const BASE_BGM_DB := -5.5
const DIALOGUE_BGM_DUCK_DB := -5.5
const VOICE_BGM_DUCK_DB := -7.5
const PAUSE_BGM_DUCK_DB := -6.0
const INTERIOR_BGM_OFFSET_DB := -1.5
const STINGER_BGM_DUCK_DB := -3.5

const DIALOGUE_AMB_DUCK_DB := -4.0
const VOICE_AMB_DUCK_DB := -5.5
const PAUSE_AMB_DUCK_DB := -8.0

const BREATHER_INTERVAL_SEC := 265.0
const BREATHER_DURATION_SEC := 12.0
const BREATHER_ELIGIBLE_AREAS := ["map01a_farm", "map01b_free_farm", "map02_barangay", "map03_riverside"]

var active_music_cue: String = ""
var active_music_path: String = ""
var active_ambient_cue: String = ""
var active_ambient_path: String = ""
var active_area_id: String = ""

var is_dialogue_ducked: bool = false
var is_pause_ducked: bool = false
var is_interior_mode: bool = false
var _is_stinger_ducked: bool = false
var _is_voice_ducked: bool = false
var _in_ambience_breather: bool = false
var _bgm_breather_timer: float = BREATHER_INTERVAL_SEC
var _bgm_breather_remaining: float = 0.0

var _bgm_players: Array[AudioStreamPlayer] = []
var _bgm_active_idx: int = 0
var _bgm_tween: Tween = null

var _amb_players: Array[AudioStreamPlayer] = []
var _amb_active_idx: int = 0
var _amb_tween: Tween = null
var _amb_base_db: float = -10.0

var _amb_oneshot_player: AudioStreamPlayer
var _amb_oneshot_timer: float = 9.0

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _voice_player: AudioStreamPlayer
var _preview_player: AudioStreamPlayer
var _stinger_duck_tween: Tween = null

var _stream_cache: Dictionary = {}
var _last_play_ms: Dictionary = {}
var _last_variant_idx: Dictionary = {}
var _snapshot_stack: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()

	for i in range(2):
		var bp := AudioStreamPlayer.new()
		bp.name = "BGMPlayer%d" % i
		bp.bus = &"BGM"
		bp.volume_db = -80.0
		add_child(bp)
		_bgm_players.append(bp)

		var ap := AudioStreamPlayer.new()
		ap.name = "AmbiencePlayer%d" % i
		ap.bus = &"Ambience"
		ap.volume_db = -80.0
		add_child(ap)
		_amb_players.append(ap)

	_amb_oneshot_player = AudioStreamPlayer.new()
	_amb_oneshot_player.name = "AmbienceOneShot"
	_amb_oneshot_player.bus = &"Ambience"
	_amb_oneshot_player.volume_db = -14.0
	add_child(_amb_oneshot_player)

	for i in range(SFX_POOL_SIZE):
		var sp := AudioStreamPlayer.new()
		sp.name = "GameplaySfx%d" % i
		sp.bus = &"SFX"
		sp.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(sp)
		_sfx_pool.append(sp)

	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "NarrationVoicePlayer"
	_voice_player.bus = &"Voice"
	_voice_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_voice_player.finished.connect(_on_voice_finished)
	add_child(_voice_player)

	_preview_player = AudioStreamPlayer.new()
	_preview_player.name = "SettingsPreviewPlayer"
	_preview_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_preview_player)

	var sm := get_node_or_null("/root/SettingsManager")
	if sm and sm.has_method("apply_all"):
		sm.call("apply_all")

	var tm := get_node_or_null("/root/TimeManager")
	if tm and tm.has_signal("phase_changed"):
		if not tm.phase_changed.is_connected(_on_time_phase_changed):
			tm.phase_changed.connect(_on_time_phase_changed)

	var wr := get_node_or_null("/root/WorldRouter")
	if wr and wr.has_signal("area_changed"):
		if not wr.area_changed.is_connected(_on_area_changed):
			wr.area_changed.connect(_on_area_changed)


func _process(delta: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cc := get_node_or_null("/root/CinematicCoordinator")
	var in_cinematic := cc != null and cc.has_method("is_active") and bool(cc.call("is_active"))

	# Natural ambience-only breather during extended outdoor gameplay (prevents listener fatigue)
	if not is_pause_ducked and not in_cinematic and not is_dialogue_ducked and not active_music_cue.is_empty():
		if active_area_id in BREATHER_ELIGIBLE_AREAS:
			if _in_ambience_breather:
				_bgm_breather_remaining -= delta
				if _bgm_breather_remaining <= 0.0:
					_in_ambience_breather = false
					_bgm_breather_timer = BREATHER_INTERVAL_SEC
					_refresh_bgm_mix(2.2)
			else:
				_bgm_breather_timer -= delta
				if _bgm_breather_timer <= 0.0:
					_in_ambience_breather = true
					_bgm_breather_remaining = BREATHER_DURATION_SEC
					_refresh_bgm_mix(2.6)
		elif _in_ambience_breather:
			_in_ambience_breather = false
			_bgm_breather_timer = BREATHER_INTERVAL_SEC
			_refresh_bgm_mix(1.0)
	elif _in_ambience_breather and (in_cinematic or active_area_id == "main_menu"):
		_in_ambience_breather = false
		_bgm_breather_timer = BREATHER_INTERVAL_SEC
		_refresh_bgm_mix(0.6)

	if is_pause_ducked or is_interior_mode or active_ambient_cue.is_empty():
		return
	if in_cinematic:
		return
	if _amb_oneshot_player and _amb_oneshot_player.playing:
		return
	var meta: Dictionary = AMBIENT_CUES.get(active_ambient_cue, {}) as Dictionary
	var pool: Array = meta.get("oneshots", []) as Array
	if pool.is_empty():
		return
	_amb_oneshot_timer -= delta
	if _amb_oneshot_timer <= 0.0:
		var is_morn := _is_morning()
		var is_dusk_now := _is_dusk()
		_amb_oneshot_timer = randf_range(6.5, 13.0) if is_morn else randf_range(10.0, 19.0)
		var pick_id := ""
		if is_morn and pool.has("bird_01"):
			var birds := ["bird_01", "bird_02", "bird_03"]
			pick_id = str(birds[randi() % birds.size()])
		elif is_dusk_now:
			pick_id = "cricket_01" if (randi() % 3 != 0) else str(pool[randi() % pool.size()])
		else:
			pick_id = str(pool[randi() % pool.size()])
		var path := str(AMBIENT_ONESHOTS.get(pick_id, ""))
		var st := _load_stream(path)
		if st and _amb_oneshot_player:
			_amb_oneshot_player.stream = st
			_amb_oneshot_player.pitch_scale = randf_range(0.95, 1.05)
			_amb_oneshot_player.volume_db = _compute_target_amb_db() - 3.5
			_amb_oneshot_player.play()


func _ensure_audio_buses() -> void:
	for bus_name: String in ["BGM", "Ambience", "SFX", "Voice", "UI"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func _load_stream(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var st := load(path) as AudioStream
	if st:
		_stream_cache[path] = st
	return st


func _resolve_music_path(cue_id: String) -> String:
	if cue_id.is_empty():
		return ""
	if MUSIC_CUES.has(cue_id):
		var meta := MUSIC_CUES[cue_id] as Dictionary
		var direct := str(meta.get("path", ""))
		if not direct.is_empty() and ResourceLoader.exists(direct):
			return direct
		var core_id := str(meta.get("core", ""))
		if not core_id.is_empty() and CORE_MUSIC_PATHS.has(core_id):
			var core_path := str(CORE_MUSIC_PATHS[core_id])
			if ResourceLoader.exists(core_path):
				return core_path
	if CORE_MUSIC_PATHS.has(cue_id):
		var p := str(CORE_MUSIC_PATHS[cue_id])
		if ResourceLoader.exists(p):
			return p
	return ""


func has_music_file(cue_id: String) -> bool:
	return not _resolve_music_path(cue_id).is_empty()


func has_ambient_file(ambient_id: String) -> bool:
	if not AMBIENT_CUES.has(ambient_id):
		return false
	var p := str((AMBIENT_CUES[ambient_id] as Dictionary).get("path", ""))
	return not p.is_empty() and ResourceLoader.exists(p)


func _compute_target_bgm_db() -> float:
	if _in_ambience_breather:
		return -46.0
	var db := BASE_BGM_DB
	if is_dialogue_ducked:
		db += DIALOGUE_BGM_DUCK_DB
	if _is_voice_ducked:
		db += VOICE_BGM_DUCK_DB
	if is_pause_ducked:
		db += PAUSE_BGM_DUCK_DB
	if is_interior_mode and active_music_cue != "farmhouse_interior":
		db += INTERIOR_BGM_OFFSET_DB
	if _is_stinger_ducked:
		db += STINGER_BGM_DUCK_DB
	return db


func _compute_target_amb_db() -> float:
	var db := _amb_base_db
	if is_dialogue_ducked:
		db += DIALOGUE_AMB_DUCK_DB
	if _is_voice_ducked:
		db += VOICE_AMB_DUCK_DB
	if is_pause_ducked:
		db += PAUSE_AMB_DUCK_DB
	return db


func _refresh_bgm_mix(fade_sec: float = 0.28) -> void:
	if _bgm_players.is_empty():
		return
	var cur := _bgm_players[_bgm_active_idx]
	if not cur.playing:
		return
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	var target := _compute_target_bgm_db()
	if fade_sec <= 0.04 or DisplayServer.get_name() == "headless":
		cur.volume_db = target
	else:
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(cur, "volume_db", target, fade_sec).set_trans(Tween.TRANS_SINE)


func _refresh_amb_mix(fade_sec: float = 0.28) -> void:
	if _amb_players.is_empty():
		return
	var cur := _amb_players[_amb_active_idx]
	if not cur.playing:
		return
	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()
	var target := _compute_target_amb_db()
	if fade_sec <= 0.04 or DisplayServer.get_name() == "headless":
		cur.volume_db = target
	else:
		_amb_tween = create_tween()
		_amb_tween.tween_property(cur, "volume_db", target, fade_sec).set_trans(Tween.TRANS_SINE)


func play_music(cue_id: String, fade_sec: float = 0.85) -> void:
	var resolved_path := _resolve_music_path(cue_id)
	var cur_player := _bgm_players[_bgm_active_idx]

	# Never restart if the same cue or same underlying core track is already playing cleanly
	if cue_id == active_music_cue and not cue_id.is_empty():
		if cur_player.playing or resolved_path.is_empty():
			return
	if not resolved_path.is_empty() and resolved_path == active_music_path and cur_player.playing:
		active_music_cue = cue_id
		music_changed.emit(cue_id)
		_refresh_bgm_mix(0.35)
		return

	active_music_cue = cue_id
	active_music_path = resolved_path
	_in_ambience_breather = false
	_bgm_breather_timer = BREATHER_INTERVAL_SEC
	_bgm_breather_remaining = 0.0
	music_changed.emit(cue_id)

	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()

	if cue_id.is_empty() or resolved_path.is_empty():
		for p in _bgm_players:
			if p.playing:
				p.stop()
		return

	var stream := _load_stream(resolved_path)
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() / (2 * (2 if wav.stereo else 1))

	if DisplayServer.get_name() == "headless":
		return

	var old_player := _bgm_players[_bgm_active_idx]
	var next_idx := 1 - _bgm_active_idx
	var next_player := _bgm_players[next_idx]
	_bgm_active_idx = next_idx

	next_player.stream = stream
	var target_db := _compute_target_bgm_db()
	if fade_sec > 0.05:
		next_player.volume_db = -42.0
		next_player.play()
		_bgm_tween = create_tween().set_parallel(true)
		_bgm_tween.tween_property(next_player, "volume_db", target_db, fade_sec).set_trans(Tween.TRANS_SINE)
		if old_player.playing:
			_bgm_tween.tween_property(old_player, "volume_db", -46.0, fade_sec * 0.9).set_trans(Tween.TRANS_SINE)
			_bgm_tween.chain().tween_callback(old_player.stop)
	else:
		if old_player.playing:
			old_player.stop()
		next_player.volume_db = target_db
		next_player.play()


func stop_music(fade_sec: float = 0.55) -> void:
	active_music_cue = ""
	active_music_path = ""
	music_changed.emit("")
	if _bgm_tween and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if fade_sec > 0.05 and DisplayServer.get_name() != "headless":
		var any_playing := false
		for p in _bgm_players:
			if p.playing:
				any_playing = true
		if not any_playing:
			return
		_bgm_tween = create_tween().set_parallel(true)
		for p in _bgm_players:
			if p.playing:
				_bgm_tween.tween_property(p, "volume_db", -48.0, fade_sec)
		_bgm_tween.chain().tween_callback(func():
			for p in _bgm_players:
				p.stop()
		)
	else:
		for p in _bgm_players:
			p.stop()


func play_ambient(ambient_id: String, fade_sec: float = 0.75) -> void:
	var meta: Dictionary = AMBIENT_CUES.get(ambient_id, {}) as Dictionary
	var path := str(meta.get("path", ""))
	var base_db := float(meta.get("db", -10.0))
	var cur_player := _amb_players[_amb_active_idx]

	if ambient_id == active_ambient_cue and not ambient_id.is_empty():
		if cur_player.playing or not ResourceLoader.exists(path):
			return
	if not path.is_empty() and path == active_ambient_path and cur_player.playing:
		active_ambient_cue = ambient_id
		_amb_base_db = base_db
		ambient_changed.emit(ambient_id)
		_refresh_amb_mix(0.35)
		return

	active_ambient_cue = ambient_id
	active_ambient_path = path
	_amb_base_db = base_db
	ambient_changed.emit(ambient_id)

	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()

	if ambient_id.is_empty() or not has_ambient_file(ambient_id):
		for p in _amb_players:
			if p.playing:
				p.stop()
		return

	var stream := _load_stream(path)
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() / (2 * (2 if wav.stereo else 1))

	if DisplayServer.get_name() == "headless":
		return

	var old_player := _amb_players[_amb_active_idx]
	var next_idx := 1 - _amb_active_idx
	var next_player := _amb_players[next_idx]
	_amb_active_idx = next_idx

	next_player.stream = stream
	var target_db := _compute_target_amb_db()
	if fade_sec > 0.05:
		next_player.volume_db = -42.0
		next_player.play()
		_amb_tween = create_tween().set_parallel(true)
		_amb_tween.tween_property(next_player, "volume_db", target_db, fade_sec).set_trans(Tween.TRANS_SINE)
		if old_player.playing:
			_amb_tween.tween_property(old_player, "volume_db", -46.0, fade_sec * 0.9).set_trans(Tween.TRANS_SINE)
			_amb_tween.chain().tween_callback(old_player.stop)
	else:
		if old_player.playing:
			old_player.stop()
		next_player.volume_db = target_db
		next_player.play()


func stop_ambient(fade_sec: float = 0.45) -> void:
	active_ambient_cue = ""
	active_ambient_path = ""
	ambient_changed.emit("")
	if _amb_oneshot_player and _amb_oneshot_player.playing:
		_amb_oneshot_player.stop()
	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()
	if fade_sec > 0.05 and DisplayServer.get_name() != "headless":
		var any_playing := false
		for p in _amb_players:
			if p.playing:
				any_playing = true
		if not any_playing:
			return
		_amb_tween = create_tween().set_parallel(true)
		for p in _amb_players:
			if p.playing:
				_amb_tween.tween_property(p, "volume_db", -48.0, fade_sec)
		_amb_tween.chain().tween_callback(func():
			for p in _amb_players:
				p.stop()
		)
	else:
		for p in _amb_players:
			p.stop()


func play_sfx(event_id: String, vol_offset_db: float = 0.0, pitch_override: float = -1.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if not SFX_CATALOG.has(event_id):
		return
	var meta := SFX_CATALOG[event_id] as Dictionary
	var cd_ms := int(meta.get("cd_ms", 80))
	var now_ms := Time.get_ticks_msec()
	if _last_play_ms.has(event_id) and (now_ms - int(_last_play_ms[event_id])) < cd_ms:
		return
	_last_play_ms[event_id] = now_ms

	var paths: Array = meta.get("paths", []) as Array
	if paths.is_empty():
		return
	var pick_idx := 0
	if paths.size() > 1:
		var prev_idx := int(_last_variant_idx.get(event_id, -1))
		pick_idx = randi() % paths.size()
		if pick_idx == prev_idx:
			pick_idx = (pick_idx + 1) % paths.size()
		_last_variant_idx[event_id] = pick_idx

	var st := _load_stream(str(paths[pick_idx]))
	if st == null:
		return
	var pl := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	pl.bus = StringName(str(meta.get("bus", "SFX")))
	pl.stream = st
	pl.volume_db = float(meta.get("db", -2.0)) + vol_offset_db
	if pitch_override > 0.0:
		pl.pitch_scale = pitch_override
	else:
		var jit := float(meta.get("jitter", 0.04))
		pl.pitch_scale = randf_range(1.0 - jit, 1.0 + jit) if jit > 0.0 else 1.0
	pl.play()


func play_voice(stream_or_path: Variant, vol_db: float = 0.0) -> void:
	## Plays narration or voiced dialogue cleanly on the dedicated Voice bus (zero overlap),
	## automatically ducking BGM & Ambience and smoothly restoring them when speech ends.
	if not _voice_player:
		return
	var st: AudioStream = null
	if stream_or_path is AudioStream:
		st = stream_or_path as AudioStream
	elif stream_or_path is String:
		st = _load_stream(str(stream_or_path))
	if st == null:
		return
	if _voice_player.playing:
		_voice_player.stop()
	_voice_player.bus = &"Voice"
	_voice_player.stream = st
	_voice_player.volume_db = vol_db
	_is_voice_ducked = true
	_refresh_bgm_mix(0.24)
	_refresh_amb_mix(0.24)
	if DisplayServer.get_name() != "headless":
		_voice_player.play()


func stop_voice() -> void:
	if _voice_player and _voice_player.playing:
		_voice_player.stop()
	if _is_voice_ducked:
		_is_voice_ducked = false
		_refresh_bgm_mix(0.45)
		_refresh_amb_mix(0.45)


func is_voice_playing() -> bool:
	return _voice_player != null and _voice_player.playing


func _on_voice_finished() -> void:
	if _is_voice_ducked:
		_is_voice_ducked = false
		_refresh_bgm_mix(0.50)
		_refresh_amb_mix(0.50)


func play_footstep(surface: String = "grass") -> void:
	var key := "step_" + surface
	if not SFX_CATALOG.has(key):
		key = "step_grass"
	play_sfx(key)


func attach_landmark_ambience(parent: Node, landmark_id: String, local_pos: Vector2, max_dist: float = 280.0, vol_db: float = -10.0) -> AudioStreamPlayer2D:
	if parent == null or not LANDMARK_AMBIENCE.has(landmark_id):
		return null
	var p := AudioStreamPlayer2D.new()
	p.name = "LandmarkAmb_%s" % landmark_id
	p.position = local_pos
	p.bus = &"Ambience"
	p.max_distance = max_dist
	p.attenuation = 1.8
	p.volume_db = vol_db
	p.process_mode = Node.PROCESS_MODE_PAUSABLE
	var st := _load_stream(str(LANDMARK_AMBIENCE[landmark_id]))
	if st:
		if st is AudioStreamWAV:
			var wav := st as AudioStreamWAV
			if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = wav.data.size() / (2 * (2 if wav.stereo else 1))
		p.stream = st
	parent.add_child(p)
	if st and DisplayServer.get_name() != "headless":
		p.play()
	return p


func pulse_stinger_duck(duration_sec: float = 1.2) -> void:
	if _stinger_duck_tween and _stinger_duck_tween.is_valid():
		_stinger_duck_tween.kill()
	_is_stinger_ducked = true
	_refresh_bgm_mix(0.14)
	_stinger_duck_tween = create_tween()
	_stinger_duck_tween.tween_interval(duration_sec)
	_stinger_duck_tween.tween_callback(func():
		_is_stinger_ducked = false
		_refresh_bgm_mix(0.45)
	)


func preview_bus_sound(bus_name: String) -> void:
	## Plays a subtle, throttled preview sound on the target bus when adjusting sliders in Settings.
	if DisplayServer.get_name() == "headless" or not _preview_player:
		return
	var key := "preview_" + bus_name
	var now_ms := Time.get_ticks_msec()
	if _last_play_ms.has(key) and (now_ms - int(_last_play_ms[key])) < 140:
		return
	_last_play_ms[key] = now_ms

	var path := "res://audio/ui/pam_ui_slider_tick.wav"
	var db := -4.0
	var bus := &"UI"
	match bus_name:
		"BGM":
			path = "res://audio/ui/pam_ui_confirm.wav"
			bus = &"BGM"
			db = -5.0
		"Ambience":
			path = "res://audio/ambient/pam_amb_bird_01.wav"
			bus = &"Ambience"
			db = -7.0
		"SFX":
			path = "res://audio/sfx/farming/pam_sfx_farm_plant.wav"
			bus = &"SFX"
			db = -4.0
		"Voice":
			path = "res://audio/ui/pam_ui_voice_preview.wav"
			bus = &"Voice"
			db = -3.5
		"Master":
			path = "res://audio/ui/pam_ui_confirm.wav"
			bus = &"Master"
			db = -5.0
		_:
			path = "res://audio/ui/pam_ui_slider_tick.wav"
			bus = &"UI"
			db = -4.0
	var st := _load_stream(path)
	if not st:
		return
	_preview_player.bus = bus
	_preview_player.stream = st
	_preview_player.volume_db = db
	_preview_player.pitch_scale = 1.0
	_preview_player.play()


func set_dialogue_ducked(ducked: bool) -> void:
	if is_dialogue_ducked == ducked:
		return
	is_dialogue_ducked = ducked
	_refresh_bgm_mix(0.30)
	_refresh_amb_mix(0.30)


func set_pause_ducked(ducked: bool) -> void:
	if is_pause_ducked == ducked:
		return
	is_pause_ducked = ducked
	_refresh_bgm_mix(0.25)
	_refresh_amb_mix(0.25)
	for sp in _sfx_pool:
		sp.stream_paused = ducked


func set_interior_mode(interior: bool) -> void:
	if is_interior_mode == interior:
		return
	is_interior_mode = interior
	_refresh_bgm_mix(0.45)


func sync_area_audio(area_id: String, force: bool = false) -> void:
	## Authoritative map + TimeManager music & ambience router.
	var cc := get_node_or_null("/root/CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return
	if area_id.is_empty():
		return
	active_area_id = area_id
	var is_evening := _is_evening_or_night()
	var interior := area_id.ends_with("interior")
	set_interior_mode(interior)

	var target_music := "the_silent_farm"
	var target_amb := "farm_countryside"
	match area_id:
		"main_menu":
			target_music = "fields_of_promise"
			target_amb = "farm_countryside"
		"map01a_farm":
			target_music = "evening_quiet" if is_evening else "the_silent_farm"
			target_amb = "night_quiet" if is_evening else "farm_countryside"
		"map01a_interior":
			target_music = "evening_quiet" if is_evening else "farmhouse_interior"
			target_amb = "farmhouse_interior"
		"map01b_free_farm":
			target_music = "evening_quiet" if is_evening else "farm_restored"
			target_amb = "night_quiet" if is_evening else "farm_countryside"
		"map02_barangay":
			target_music = "evening_quiet" if is_evening else "roots_of_the_barangay"
			target_amb = "night_quiet" if is_evening else "barangay_village"
		"map02_barangay_interior":
			target_music = "evening_quiet" if is_evening else "roots_of_the_barangay"
			target_amb = "barangay_hall"
		"map03_riverside":
			target_music = "evening_quiet" if is_evening else "growing_hope"
			target_amb = "night_quiet" if is_evening else "riverside_forest"
		"map04_newdawn":
			target_music = "fields_under_pressure"
			target_amb = "night_quiet" if is_evening else "newdawn_site"

	var fade := 0.9 if not force else 0.55
	play_music(target_music, fade)
	play_ambient(target_amb, fade)


func play_morning_birdsong() -> void:
	if DisplayServer.get_name() == "headless" or not _amb_oneshot_player:
		return
	var st := _load_stream(str(AMBIENT_ONESHOTS.get("bird_01", "")))
	if st:
		_amb_oneshot_player.stream = st
		_amb_oneshot_player.pitch_scale = randf_range(0.97, 1.03)
		_amb_oneshot_player.volume_db = -10.5
		_amb_oneshot_player.play()


func _is_morning() -> bool:
	var tm := get_node_or_null("/root/TimeManager")
	if tm:
		var mins: Variant = tm.get("current_minutes")
		if mins is float or mins is int:
			var m := fposmod(float(mins), 1440.0)
			return m >= 360.0 and m < 720.0 # 6:00 AM – 11:59 AM
	return false


func _is_dusk() -> bool:
	var tm := get_node_or_null("/root/TimeManager")
	if tm:
		var mins: Variant = tm.get("current_minutes")
		if mins is float or mins is int:
			var m := fposmod(float(mins), 1440.0)
			return m >= 1020.0 and m < 1140.0 # 5:00 PM – 6:59 PM
	return false


func _is_evening_or_night() -> bool:
	var tm := get_node_or_null("/root/TimeManager")
	if tm:
		var mins: Variant = tm.get("current_minutes")
		if mins is float or mins is int:
			var m := fposmod(float(mins), 1440.0)
			return m >= 1140.0 or m < 360.0 # 7:00 PM – 5:59 AM (Night phase)
	return false


func _on_time_phase_changed(_new_phase: String) -> void:
	if not active_area_id.is_empty() and active_area_id != "main_menu":
		sync_area_audio(active_area_id, false)


func _on_area_changed(area_id: String, _title: String) -> void:
	sync_area_audio(area_id, false)


func push_cinematic_snapshot() -> void:
	_snapshot_stack.append({
		"music": active_music_cue,
		"ambient": active_ambient_cue,
		"ducked": is_dialogue_ducked,
		"interior": is_interior_mode,
		"area": active_area_id,
	})


func pop_cinematic_snapshot() -> void:
	if _snapshot_stack.is_empty():
		set_dialogue_ducked(false)
		return
	var snap: Dictionary = _snapshot_stack.pop_back() as Dictionary
	set_dialogue_ducked(bool(snap.get("ducked", false)))
	set_interior_mode(bool(snap.get("interior", false)))
	active_area_id = str(snap.get("area", active_area_id))
	var prev_music := str(snap.get("music", ""))
	var prev_amb := str(snap.get("ambient", ""))
	if prev_music.is_empty():
		stop_music(0.45)
	else:
		play_music(prev_music, 0.55)
	if prev_amb.is_empty():
		stop_ambient(0.45)
	else:
		play_ambient(prev_amb, 0.55)


func reset_for_new_game() -> void:
	_snapshot_stack.clear()
	is_dialogue_ducked = false
	is_pause_ducked = false
	is_interior_mode = false
	_is_stinger_ducked = false
	_is_voice_ducked = false
	_in_ambience_breather = false
	_bgm_breather_timer = BREATHER_INTERVAL_SEC
	_bgm_breather_remaining = 0.0
	active_area_id = ""
	stop_voice()
	stop_music(0.0)
	stop_ambient(0.0)
