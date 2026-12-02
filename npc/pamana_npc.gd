extends CharacterBody2D
class_name PamanaNPC
## Canonical PAMANA NPC Actor Controller
## Features:
## - Collision-aware multi-ray steering & deterministic NPC-to-NPC / Player avoidance
## - Walking animation strictly synchronized to actual physical displacement (no moonwalking/walk-in-place)
## - Zero visible teleportation; smooth doorway/trailhead arrivals & departures
## - Mid-dialogue schedule protection (never walks away or vanishes while conversing)
## - Structured occupational sequences (Prepare -> Work cycles -> Rest -> Next activity)
## - Staggered minute-of-day timeline evaluation + legacy phase compatibility

signal interaction_requested(npc: PamanaNPC)
signal waypoint_tour_step_reached(npc: PamanaNPC, step_index: int)
signal guide_waiting_for_player(npc: PamanaNPC, is_waiting: bool)
signal schedule_arrived(npc: PamanaNPC, phase: String)
signal departed_scene(npc: PamanaNPC)

enum BehaviorMode {
	ACTIVITY_LOOP,
	MOVING_TO_SCHEDULE,
	PATROL_WAYPOINTS,
	GUIDED_TOUR,
	TALKING,
	EXITING_SCENE,
}

enum WorkStage {
	PREPARE,
	WORK,
	REST,
}

@export var char_id: String = "PAM-ALING-ROSA"
@export var npc_key: String = "aling_rosa"
@export var display_name: String = "Aling Rosa"
@export var role_subtitle: String = ""
@export var area_id: String = "map02_barangay"
@export var move_speed: float = 54.0
@export var interact_radius: float = 48.0
@export var solid_collision: bool = true

var facing: String = "down"
var default_facing: String = "down"
var default_activity: String = "idle"
var default_work_cycle: Array[String] = []
var schedule_table: Dictionary = {}
var timeline_entries: Array[Dictionary] = []
var current_phase: String = "day"
var current_slot_id: String = ""
var mode: BehaviorMode = BehaviorMode.ACTIVITY_LOOP
var is_present: bool = true
var social_partner_pos: Variant = null
var last_actual_speed: float = 0.0

var _shadow: CharacterShadow
var _sprite: AnimatedSprite2D
var _col: CollisionShape2D
var _prompt_lbl: Label
var _badge_lbl: Label
var _coordinator: Node = null

var _route_queue: Array[Vector2] = []
var _route_final_facing: String = "down"
var _route_final_activity: String = "idle"
var _route_final_work_cycle: Array[String] = []
var _patrol_points: Array[Vector2] = []
var _patrol_idx: int = 0
var _patrol_pause: float = 0.0
var _tour_index: int = 0
var _tour_wait_for_player: bool = false
var _tour_require_player_at_wp: bool = false
var _tour_waiting_for_player: bool = false
var _tour_max_lead_dist: float = 152.0
var _tour_resume_dist: float = 104.0
var _tour_wp_player_radius: float = 108.0

# Structured occupational sequence (Prepare -> Work cycles -> Calm Rest)
var _work_stage: WorkStage = WorkStage.PREPARE
var _work_timer: float = 1.4
var _work_cycles_left: int = 2
var _work_step_idx: int = 0
var _is_ambient_stationary: bool = true

# Avoidance, yielding & stuck recovery (ZERO visible teleportation!)
var _talk_restore_mode: BehaviorMode = BehaviorMode.ACTIVITY_LOOP
var _talk_restore_facing: String = "down"
var _pending_slot: Dictionary = {}
var _pending_slot_key: String = ""
var _yield_timer: float = 0.0
var _deadlock_timer: float = 0.0
var _polite_pass_timer: float = 0.0
var _wait_retry_timer: float = 0.0
var _stuck_timer: float = 0.0
var _stationary_anim_timer: float = 0.0
var _last_dist_to_target: float = 999999.0
var _detour_sign: float = 1.0
var _detour_commit_timer: float = 0.0
var _detour_commit_dir: Vector2 = Vector2.ZERO
var _facing_lock_timer: float = 0.0
var _cutscene_suspended: bool = false
var _cutscene_departed: bool = false
var _cutscene_restore_mode: BehaviorMode = BehaviorMode.ACTIVITY_LOOP
var _dispersal_active: bool = false
var _dispersal_delay: float = 0.0


func _ready() -> void:
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	collision_layer = 2
	collision_mask = 3
	_detour_sign = 1.0 if (absi(npc_key.hash()) % 2 == 0) else -1.0
	_ensure_nodes()
	_refresh_sprite_frames()

	if Engine.is_editor_hint():
		return

	# Stagger initial occupational timer cleanly so villagers don't act in robotic lockstep
	_work_timer = 1.2 + float(absi(npc_key.hash()) % 9) * 0.42
	if _sprite and _sprite.sprite_frames:
		var idle_a := CharacterLibrary.resolve_animation(char_id, "idle", facing)
		if idle_a != &"" and _sprite.sprite_frames.get_frame_count(idle_a) > 0:
			_sprite.frame = absi(npc_key.hash()) % _sprite.sprite_frames.get_frame_count(idle_a)


func _ensure_nodes() -> void:
	_shadow = get_node_or_null("FootShadow") as CharacterShadow
	if _shadow == null:
		_shadow = CharacterShadow.new()
		_shadow.name = "FootShadow"
		add_child(_shadow)

	_sprite = get_node_or_null("AnimatedSprite") as AnimatedSprite2D
	if _sprite == null:
		_sprite = AnimatedSprite2D.new()
		_sprite.name = "AnimatedSprite"
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.centered = true
		add_child(_sprite)
	if not _sprite.animation_finished.is_connected(_on_sprite_anim_finished):
		_sprite.animation_finished.connect(_on_sprite_anim_finished)

	_col = get_node_or_null("FootCollider") as CollisionShape2D
	if _col == null:
		_col = CollisionShape2D.new()
		_col.name = "FootCollider"
		var rect := RectangleShape2D.new()
		rect.size = Vector2(13.0, 7.5)
		_col.shape = rect
		_col.position = Vector2(0.0, -1.5)
		add_child(_col)
	_col.disabled = (not solid_collision) or (not is_present)

	_prompt_lbl = get_node_or_null("InteractPrompt") as Label
	if _prompt_lbl == null:
		_prompt_lbl = Label.new()
		_prompt_lbl.name = "InteractPrompt"
		_prompt_lbl.text = display_name
		_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt_lbl.position = Vector2(-36, -54)
		_prompt_lbl.size = Vector2(72, 16)
		_prompt_lbl.z_index = 25
		_prompt_lbl.add_theme_font_size_override("font_size", 8)
		_prompt_lbl.add_theme_color_override("font_color", Color("#FFF6DC"))
		_prompt_lbl.add_theme_color_override("font_outline_color", Color("#0F1E14"))
		_prompt_lbl.add_theme_constant_override("outline_size", 1)
		_prompt_lbl.modulate.a = 0.0
		add_child(_prompt_lbl)
	PamanaUITheme.attach_prompt_decor_to_label(_prompt_lbl)
	PamanaUITheme.fit_prompt_label(_prompt_lbl, display_name, true)

	_badge_lbl = get_node_or_null("QuestBadge") as Label
	if _badge_lbl == null:
		_badge_lbl = Label.new()
		_badge_lbl.name = "QuestBadge"
		_badge_lbl.text = ""
		_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_badge_lbl.position = Vector2(-12, -52)
		_badge_lbl.size = Vector2(24, 14)
		_badge_lbl.z_index = 24
		_badge_lbl.add_theme_font_size_override("font_size", 10)
		_badge_lbl.add_theme_color_override("font_color", Color("#FFE27A"))
		_badge_lbl.add_theme_color_override("font_outline_color", Color("#3A200E"))
		_badge_lbl.add_theme_constant_override("outline_size", 3)
		_badge_lbl.visible = false
		add_child(_badge_lbl)


func _refresh_sprite_frames() -> void:
	if _shadow and not char_id.is_empty():
		_shadow.configure_size(CharacterLibrary.get_shadow_rx(char_id))
	if _sprite == null or char_id.is_empty():
		return
	_sprite.sprite_frames = CharacterLibrary.get_sprite_frames(char_id)
	_play_resolved_state(default_activity, facing)


func _to_string_array(raw: Variant, fallback: String) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for v: Variant in raw as Array:
			var s := str(v).strip_edges()
			if not s.is_empty():
				out.append(s)
	if out.is_empty() and not fallback.is_empty():
		out.append(fallback)
	return out


func configure(cfg: Dictionary) -> void:
	npc_key = str(cfg.get("key", cfg.get("char_id", "npc")))
	char_id = str(cfg.get("char_id", "PAM-ALING-ROSA"))
	display_name = str(cfg.get("display_name", char_id))
	role_subtitle = str(cfg.get("role", ""))
	area_id = str(cfg.get("area_id", area_id))
	move_speed = float(cfg.get("move_speed", 54.0))
	solid_collision = bool(cfg.get("solid", true))
	schedule_table = (cfg.get("schedule", {}) as Dictionary).duplicate(true)
	timeline_entries.clear()
	if cfg.has("timeline") and cfg["timeline"] is Array:
		for item: Variant in cfg["timeline"] as Array:
			if item is Dictionary:
				timeline_entries.append((item as Dictionary).duplicate(true))
		timeline_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return float(a.get("start_min", 0.0)) < float(b.get("start_min", 0.0))
		)
	default_facing = str(cfg.get("facing", "down"))
	default_activity = str(cfg.get("activity", "idle"))
	default_work_cycle = _to_string_array(cfg.get("work_cycle", []), default_activity)
	facing = default_facing
	name = "NPC_" + npc_key
	_detour_sign = 1.0 if (absi(npc_key.hash()) % 2 == 0) else -1.0

	_ensure_nodes()
	if _prompt_lbl:
		PamanaUITheme.fit_prompt_label(_prompt_lbl, display_name, true)
	_refresh_sprite_frames()

	var tm := _get_autoload("TimeManager")
	if not timeline_entries.is_empty() and tm != null:
		evaluate_timeline_at(float(tm.get("current_minutes")), true)
	else:
		var phase_now := str(tm.call("get_phase_name")) if tm else "day"
		apply_schedule_immediate(phase_now)


func _get_autoload(node_name: String) -> Node:
	var ml := Engine.get_main_loop() as SceneTree
	return ml.root.get_node_or_null(node_name) if ml else null


func set_coordinator(coord: Node) -> void:
	_coordinator = coord


func set_quest_badge(badge_text: String, badge_color: Color = Color("#FFE27A")) -> void:
	if _badge_lbl == null:
		return
	_badge_lbl.text = badge_text
	_badge_lbl.add_theme_color_override("font_color", badge_color)
	_badge_lbl.visible = (not badge_text.is_empty()) and is_present


func apply_schedule_immediate(phase: String) -> void:
	current_phase = phase
	current_slot_id = "legacy:" + phase
	var entry := _resolve_phase_entry(phase)
	_apply_slot_immediate(entry)


func evaluate_timeline_at(minutes_of_day: float, immediate: bool = false) -> void:
	if _cutscene_suspended or _cutscene_departed or _dispersal_active or mode == BehaviorMode.EXITING_SCENE or mode == BehaviorMode.GUIDED_TOUR:
		return
	var tm := _get_autoload("TimeManager")
	var legacy_phase := str(tm.call("get_phase_name")) if tm else current_phase
	current_phase = legacy_phase

	if timeline_entries.is_empty():
		var slot_k := "legacy:" + legacy_phase
		if not immediate and slot_k == current_slot_id:
			return
		var entry := _resolve_phase_entry(legacy_phase)
		if immediate:
			current_slot_id = slot_k
			_apply_slot_immediate(entry)
		else:
			_transition_to_entry(entry, slot_k)
		return

	var picked := _resolve_timeline_entry(minutes_of_day)
	if picked.is_empty():
		return
	var slot_id := str(picked.get("slot_id", "t_" + str(int(picked.get("start_min", 0)))))
	if not immediate and slot_id == current_slot_id:
		return

	if immediate:
		current_slot_id = slot_id
		_apply_slot_immediate(picked)
	else:
		_transition_to_entry(picked, slot_id)


func _resolve_timeline_entry(minutes_of_day: float) -> Dictionary:
	var m := fposmod(minutes_of_day, 1440.0)
	var gsm := _get_autoload("GameStateManager")
	var rescued := bool(gsm.call("is_elias_rescued")) if (gsm and gsm.has_method("is_elias_rescued")) else false
	var qm := _get_autoload("QuestManager")
	var rosa_unlocked := bool(qm.call("is_rosa_farm_unlocked")) if (qm and qm.has_method("is_rosa_farm_unlocked")) else false
	var mq2_welcome_pending := bool(qm.call("is_mq2_welcome_pending")) if (qm and qm.has_method("is_mq2_welcome_pending")) else false
	var mq5_hall_active := false
	var mq6_active_now := false
	var mq6_ready_now := false
	if qm != null:
		var mq4_done := bool(qm.call("is_mq4_complete")) if qm.has_method("is_mq4_complete") else false
		mq6_active_now = bool(qm.call("is_mq6_active")) if qm.has_method("is_mq6_active") else false
		var mq6_done := bool(qm.call("is_mq6_complete")) if qm.has_method("is_mq6_complete") else false
		mq6_ready_now = bool(qm.call("is_mq6_available_not_active")) if qm.has_method("is_mq6_available_not_active") else false
		mq5_hall_active = mq4_done and not mq6_active_now and not mq6_done

	# Filter eligible timeline entries matching story flags (rescue/normal/rosa_intro/mq2_welcome/mq5_hall/mq6_active)
	var pool: Array[Dictionary] = []
	for item: Dictionary in timeline_entries:
		if item.has("requires_rescued"):
			if bool(item["requires_rescued"]) != rescued:
				continue
		if item.has("requires_rosa_unlocked"):
			if bool(item["requires_rosa_unlocked"]) != rosa_unlocked:
				continue
		if item.has("requires_mq2_welcome_pending"):
			if bool(item["requires_mq2_welcome_pending"]) != mq2_welcome_pending:
				continue
		if item.has("requires_mq5_hall_active"):
			if bool(item["requires_mq5_hall_active"]) != mq5_hall_active:
				continue
		if item.has("requires_mq6_active"):
			if bool(item["requires_mq6_active"]) != mq6_active_now:
				continue
		pool.append(item)
	if pool.is_empty():
		return {}

	# Quest availability schedule overrides (prevent time-of-day softlocks without duplicating NPCs!)
	var force_present_override := false
	if qm != null:
		if npc_key == "riverside_guide" and (bool(qm.call("is_cs_mq03_01_eligible")) or bool(qm.call("is_sq32_active")) or bool(qm.call("is_sq33_active")) or bool(qm.call("is_cs_mq03_03_eligible"))):
			force_present_override = true
		elif npc_key == "nico_reyes" and (bool(qm.call("is_sq42_active")) or bool(qm.call("is_sq43_active"))):
			force_present_override = true
		elif npc_key in ["dario_reyes", "ramil_santos"] and bool(qm.call("is_sq41_active")):
			force_present_override = true
		elif npc_key == "guide_companion" and (bool(qm.call("is_sq43_active")) or bool(qm.call("is_cs_mq04_04_eligible"))):
			force_present_override = true
		elif npc_key in ["kapitana_teresa", "hall_custodian_rosa", "hall_guide_companion"] and mq5_hall_active:
			force_present_override = true
		elif npc_key in ["mang_tomas", "aling_rosa"] and mq6_ready_now:
			force_present_override = true
		elif npc_key in ["mq6_official", "mq6_kapitana", "mq6_guide", "rogelio_vargas"] and mq6_active_now:
			force_present_override = true

	var chosen: Dictionary = pool[-1]
	for item: Dictionary in pool:
		if float(item.get("start_min", 0.0)) <= m:
			chosen = item
	if force_present_override and not bool(chosen.get("present", true)):
		# Pick the primary daytime present entry from pool so the NPC remains safely reachable at their canonical anchor
		for item: Dictionary in pool:
			if bool(item.get("present", false)):
				chosen = item
				break
	return chosen


func _apply_slot_immediate(entry: Dictionary) -> void:
	is_present = bool(entry.get("present", true))
	visible = is_present
	_pending_slot.clear()
	_pending_slot_key = ""
	if _col:
		_col.disabled = (not solid_collision) or (not is_present)
	if not is_present:
		mode = BehaviorMode.ACTIVITY_LOOP
		return

	var gsm := _get_autoload("GameStateManager")
	var saved: Dictionary = {}
	if gsm and gsm.has_method("get_npc_saved_state"):
		saved = gsm.call("get_npc_saved_state", npc_key, area_id, current_slot_id) as Dictionary
		if saved.is_empty():
			saved = gsm.call("get_npc_saved_state", npc_key, area_id, current_phase) as Dictionary

	var target_pos := entry.get("anchor", global_position) as Vector2
	if not saved.is_empty() and saved.has("x") and saved.has("y"):
		target_pos = Vector2(float(saved["x"]), float(saved["y"]))

	global_position = target_pos
	default_facing = str(entry.get("facing", default_facing))
	facing = str(saved.get("facing", default_facing))
	default_activity = str(entry.get("activity", default_activity))
	default_work_cycle = _to_string_array(entry.get("work_cycle", []), default_activity)
	_patrol_points.clear()
	for wp: Variant in entry.get("patrol", []) as Array:
		if wp is Vector2:
			_patrol_points.append(wp as Vector2)

	_reset_work_sequence()
	if not _patrol_points.is_empty():
		mode = BehaviorMode.PATROL_WAYPOINTS
		_patrol_idx = 0
		_patrol_pause = 2.6 + float(absi(npc_key.hash()) % 5) * 0.65
		_play_resolved_state("idle", facing)
	else:
		mode = BehaviorMode.ACTIVITY_LOOP
		_play_resolved_state("idle" if _work_stage == WorkStage.PREPARE else default_activity, facing)


func transition_to_phase(phase: String) -> void:
	current_phase = phase
	var tm := _get_autoload("TimeManager")
	if not timeline_entries.is_empty() and tm != null:
		evaluate_timeline_at(float(tm.get("current_minutes")), false)
		return
	var entry := _resolve_phase_entry(phase)
	_transition_to_entry(entry, "legacy:" + phase)


func _transition_to_entry(entry: Dictionary, slot_id: String) -> void:
	if mode == BehaviorMode.TALKING:
		_pending_slot = entry.duplicate(true)
		_pending_slot_key = slot_id
		return

	if slot_id == current_slot_id and mode != BehaviorMode.EXITING_SCENE:
		return
	current_slot_id = slot_id
	var should_be_present := bool(entry.get("present", true))

	if not is_present and not should_be_present:
		return

	if not is_present and should_be_present:
		# Spawn ONLY at building door or off-edge entry portal, then walk naturally in!
		var spawn_door := entry.get("entry_door", entry.get("anchor", global_position)) as Vector2
		global_position = spawn_door
		is_present = true
		visible = true
		if _col:
			_col.disabled = not solid_collision
		_start_route_to(entry, false)
		return

	if is_present and not should_be_present:
		# Never vanish outdoors! Walk smoothly along route waypoints to house door / map exit first.
		var exit_door := entry.get("exit_door", global_position) as Vector2
		if global_position.distance_to(exit_door) <= 10.0:
			is_present = false
			visible = false
			if _col:
				_col.disabled = true
			mode = BehaviorMode.ACTIVITY_LOOP
			return
		_route_queue.clear()
		for pt: Variant in entry.get("exit_route", []) as Array:
			if pt is Vector2:
				_route_queue.append(pt as Vector2)
		_route_queue.append(exit_door)
		mode = BehaviorMode.EXITING_SCENE
		_reset_nav_timers()
		return

	_start_route_to(entry, true)


func start_guided_tour(
	waypoints: Array[Vector2],
	speed_override: float = 74.0,
	start_index: int = 0,
	wait_for_player: bool = true,
	require_player_at_waypoint: bool = true
) -> void:
	_route_queue = waypoints.duplicate()
	move_speed = speed_override
	_tour_index = maxi(0, start_index)
	_tour_wait_for_player = wait_for_player
	_tour_require_player_at_wp = require_player_at_waypoint
	_tour_waiting_for_player = false
	is_present = true
	visible = true
	if _col:
		_col.disabled = not solid_collision
	mode = BehaviorMode.GUIDED_TOUR
	_reset_nav_timers()


func is_waiting_for_player() -> bool:
	return mode == BehaviorMode.GUIDED_TOUR and _tour_waiting_for_player


func get_current_tour_target() -> Variant:
	if mode == BehaviorMode.GUIDED_TOUR and not _route_queue.is_empty():
		return _route_queue[0]
	return null


func _start_route_to(entry: Dictionary, include_anchor: bool = true) -> void:
	_route_queue.clear()
	for pt: Variant in entry.get("route", []) as Array:
		if pt is Vector2:
			_route_queue.append(pt as Vector2)
	var target_anchor := entry.get("anchor", global_position) as Vector2
	if include_anchor or _route_queue.is_empty():
		_route_queue.append(target_anchor)
	_route_final_facing = str(entry.get("facing", default_facing))
	_route_final_activity = str(entry.get("activity", default_activity))
	_route_final_work_cycle = _to_string_array(entry.get("work_cycle", []), _route_final_activity)
	default_facing = _route_final_facing
	default_activity = _route_final_activity
	default_work_cycle = _route_final_work_cycle
	_patrol_points.clear()
	for wp: Variant in entry.get("patrol", []) as Array:
		if wp is Vector2:
			_patrol_points.append(wp as Vector2)
	if global_position.distance_to(_route_queue[-1]) <= 6.0 and _route_queue.size() == 1:
		_finish_schedule_arrival()
		return
	mode = BehaviorMode.MOVING_TO_SCHEDULE
	_reset_nav_timers()


func _reset_nav_timers() -> void:
	_stuck_timer = 0.0
	_deadlock_timer = 0.0
	_yield_timer = 0.0
	_wait_retry_timer = 0.0
	_stationary_anim_timer = 0.0
	_detour_commit_timer = 0.0
	_detour_commit_dir = Vector2.ZERO
	_facing_lock_timer = 0.0
	_last_dist_to_target = 999999.0


func _resolve_phase_entry(phase: String) -> Dictionary:
	var gsm := _get_autoload("GameStateManager")
	if gsm and gsm.has_method("is_elias_rescued") and bool(gsm.call("is_elias_rescued")):
		var pr_key := "post_rescue_" + phase
		if schedule_table.has(pr_key):
			return schedule_table[pr_key] as Dictionary
		if schedule_table.has("post_rescue"):
			return schedule_table["post_rescue"] as Dictionary
	if schedule_table.has(phase):
		return schedule_table[phase] as Dictionary
	if schedule_table.has("day"):
		return schedule_table["day"] as Dictionary
	if not schedule_table.is_empty():
		for k: String in schedule_table.keys():
			return schedule_table[k] as Dictionary
	return {
		"present": true,
		"anchor": global_position,
		"facing": default_facing,
		"activity": default_activity,
	}


func begin_conversation(player_pos: Vector2) -> void:
	if mode != BehaviorMode.TALKING:
		_talk_restore_mode = mode
		_talk_restore_facing = facing
	mode = BehaviorMode.TALKING
	velocity = Vector2.ZERO
	face_toward(player_pos)
	_play_resolved_state("conversation", facing)


func end_conversation() -> void:
	facing = _talk_restore_facing
	if _talk_restore_mode == BehaviorMode.TALKING:
		_talk_restore_mode = BehaviorMode.ACTIVITY_LOOP
	mode = _talk_restore_mode
	if not _pending_slot.is_empty():
		var pending := _pending_slot.duplicate(true)
		var pk := _pending_slot_key
		_pending_slot.clear()
		_pending_slot_key = ""
		_transition_to_entry(pending, pk)
		return
	if mode == BehaviorMode.ACTIVITY_LOOP or mode == BehaviorMode.PATROL_WAYPOINTS:
		_play_resolved_state(default_activity if _work_stage == WorkStage.WORK else "idle", facing)


func face_toward(target_pos: Vector2) -> void:
	var diff := target_pos - global_position
	if diff.length_squared() < 1.0:
		return
	if absf(diff.x) > absf(diff.y):
		facing = "right" if diff.x > 0.0 else "left"
	else:
		facing = "down" if diff.y > 0.0 else "up"


func update_proximity_prompt(player_pos: Vector2, dialogue_open: bool, delta: float) -> void:
	if not _prompt_lbl:
		return
	var show := is_present and (not dialogue_open) and (global_position.distance_to(player_pos) <= interact_radius + 10.0)
	_prompt_lbl.modulate.a = move_toward(_prompt_lbl.modulate.a, 1.0 if show else 0.0, delta * 10.0)


func suspend_for_cutscene() -> void:
	if not _cutscene_suspended:
		_cutscene_restore_mode = mode
	_cutscene_suspended = true
	is_present = true
	visible = true
	velocity = Vector2.ZERO
	last_actual_speed = 0.0
	if _col:
		_col.disabled = true
	if _prompt_lbl:
		_prompt_lbl.modulate.a = 0.0


func play_cutscene_pose(anim_state: String, dir: String = "", loop_override: bool = true) -> void:
	if not dir.is_empty():
		facing = dir
	if not _sprite or not _sprite.sprite_frames:
		return
	var anim_name := CharacterLibrary.resolve_animation(char_id, anim_state, facing)
	if anim_name == &"":
		anim_name = CharacterLibrary.resolve_animation(char_id, "idle", facing)
	if anim_name != &"":
		_sprite.sprite_frames.set_animation_loop(anim_name, loop_override)
		_play_resolved_state(anim_state, facing, 1.0)


func restore_from_cutscene() -> void:
	_cutscene_suspended = false
	velocity = Vector2.ZERO
	last_actual_speed = 0.0
	if _col:
		_col.disabled = (not solid_collision) or (not is_present)
	mode = _cutscene_restore_mode if _cutscene_restore_mode != BehaviorMode.TALKING else BehaviorMode.ACTIVITY_LOOP
	_play_resolved_state("idle", facing)


func walk_cutscene_return_to(waypoints: Array[Vector2], final_facing: String = "right", final_activity: String = "reading_records") -> void:
	_cutscene_suspended = false
	is_present = true
	visible = true
	if _col:
		_col.disabled = not solid_collision
	_route_queue = waypoints.duplicate()
	_route_final_facing = final_facing
	_route_final_activity = final_activity
	default_facing = final_facing
	default_activity = final_activity
	default_work_cycle = [final_activity, "idle"]
	current_slot_id = "rosa_arrive"
	mode = BehaviorMode.MOVING_TO_SCHEDULE
	_reset_nav_timers()


func walk_cutscene_exit_to(waypoints: Array[Vector2], exit_slot_id: String = "rosa_departed") -> void:
	## Walks this NPC naturally along verified waypoints with full directional walk animations
	## out of the scene boundary, then hides cleanly (zero teleportation or obstacle snagging).
	_cutscene_suspended = false
	is_present = true
	visible = true
	if _col:
		_col.disabled = true
	collision_mask = 0
	if _prompt_lbl:
		_prompt_lbl.modulate.a = 0.0
	_route_queue = waypoints.duplicate()
	current_slot_id = exit_slot_id
	mode = BehaviorMode.EXITING_SCENE
	_reset_nav_timers()
	if not _route_queue.is_empty():
		face_toward(_route_queue[0])
		_play_resolved_state("walk", facing, 1.0)


func walk_cutscene_disperse_to(waypoints: Array[Vector2], final_facing: String = "down", final_activity: String = "idle", delay_sec: float = 0.0) -> void:
	## Staggered natural dispersal from a community cutscene to this NPC's verified daily anchor.
	_cutscene_suspended = false
	_dispersal_active = true
	_dispersal_delay = maxf(0.0, delay_sec)
	is_present = true
	visible = true
	if _col:
		_col.disabled = not solid_collision
	# Keep solid world walls/props active (Layer 1) while politely passing sibling dispersing NPCs
	# for the full dispersal walk; Layer 2 NPC-to-NPC collision restores automatically on arrival.
	_polite_pass_timer = maxf(_polite_pass_timer, delay_sec + 18.0)
	collision_mask = 1
	_route_queue = waypoints.duplicate()
	_route_final_facing = final_facing
	_route_final_activity = final_activity
	default_facing = final_facing
	default_activity = final_activity
	default_work_cycle = [final_activity, "idle"]
	_patrol_points.clear()
	mode = BehaviorMode.MOVING_TO_SCHEDULE
	_reset_nav_timers()
	if _dispersal_delay <= 0.01 and not _route_queue.is_empty():
		face_toward(_route_queue[0])
		_play_resolved_state("walk", facing, 1.0)
	else:
		_play_resolved_state("idle", facing, 1.0)


func walk_cutscene_exit_delayed(waypoints: Array[Vector2], exit_slot_id: String = "cutscene_exited", delay_sec: float = 0.0) -> void:
	## Staggered natural departure toward a building door or map exit, hiding cleanly on arrival.
	_cutscene_suspended = false
	_dispersal_active = true
	_dispersal_delay = maxf(0.0, delay_sec)
	is_present = true
	visible = true
	if _col:
		_col.disabled = true
	collision_mask = 0
	if _prompt_lbl:
		_prompt_lbl.modulate.a = 0.0
	_route_queue = waypoints.duplicate()
	current_slot_id = exit_slot_id
	mode = BehaviorMode.EXITING_SCENE
	_reset_nav_timers()
	if _dispersal_delay <= 0.01 and not _route_queue.is_empty():
		face_toward(_route_queue[0])
		_play_resolved_state("walk", facing, 1.0)
	else:
		_play_resolved_state("idle", facing, 1.0)


func is_dispersing() -> bool:
	return _dispersal_active


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_present or _cutscene_suspended:
		return
	var tm := _get_autoload("TimeManager")
	if tm and bool(tm.call("is_paused")) and not _dispersal_active:
		velocity = Vector2.ZERO
		last_actual_speed = 0.0
		return

	if _dispersal_delay > 0.0:
		_dispersal_delay -= delta
		velocity = Vector2.ZERO
		last_actual_speed = 0.0
		if _dispersal_delay <= 0.0 and not _route_queue.is_empty():
			face_toward(_route_queue[0])
			_play_resolved_state("walk", facing, 1.0)
		else:
			_play_resolved_state("idle", facing)
		return

	if _dispersal_active:
		# Maintain clean world-wall collision (Layer 1) without NPC-to-NPC pileups during crowd dispersal
		if mode != BehaviorMode.EXITING_SCENE:
			collision_mask = 1
	elif _polite_pass_timer > 0.0:
		_polite_pass_timer -= delta
		if _polite_pass_timer <= 0.0 and mode != BehaviorMode.EXITING_SCENE:
			collision_mask = 3
	elif collision_mask != 3 and mode != BehaviorMode.EXITING_SCENE:
		collision_mask = 3

	match mode:
		BehaviorMode.TALKING:
			velocity = Vector2.ZERO
			last_actual_speed = 0.0
			return
		BehaviorMode.MOVING_TO_SCHEDULE, BehaviorMode.EXITING_SCENE, BehaviorMode.GUIDED_TOUR:
			_step_route_movement(delta)
		BehaviorMode.PATROL_WAYPOINTS:
			_step_patrol_behavior(delta)
		BehaviorMode.ACTIVITY_LOOP:
			velocity = Vector2.ZERO
			last_actual_speed = 0.0
			_step_occupational_cycle(delta)


func _step_route_movement(delta: float) -> void:
	if _route_queue.is_empty():
		if mode == BehaviorMode.EXITING_SCENE:
			is_present = false
			visible = false
			if _col:
				_col.disabled = true
			collision_mask = 3
			velocity = Vector2.ZERO
			last_actual_speed = 0.0
			mode = BehaviorMode.ACTIVITY_LOOP
			departed_scene.emit(self)
			return
		_finish_schedule_arrival()
		return

	var target: Vector2 = _route_queue[0]
	var diff := target - global_position
	var dist := diff.length()
	var is_final_wp := (_route_queue.size() == 1)
	var snap_thresh := 10.0 if (mode == BehaviorMode.EXITING_SCENE and is_final_wp) else (8.0 if is_final_wp else 14.0)

	# Player-aware guided tour wait/resume & dual-presence waypoint validation (SQ 3.2)
	var player_node: Node2D = null
	if mode == BehaviorMode.GUIDED_TOUR and _coordinator and _coordinator.get("player") != null:
		var cand_p: Variant = _coordinator.get("player")
		if cand_p is Node2D and is_instance_valid(cand_p):
			player_node = cand_p as Node2D

	if dist <= snap_thresh:
		if mode == BehaviorMode.GUIDED_TOUR and _tour_require_player_at_wp and player_node != null:
			var p_dist_wp := player_node.global_position.distance_to(target)
			if p_dist_wp > _tour_wp_player_radius:
				velocity = Vector2.ZERO
				last_actual_speed = 0.0
				face_toward(player_node.global_position)
				_play_resolved_state("waypoint_guidance", facing)
				if not _tour_waiting_for_player:
					_tour_waiting_for_player = true
					guide_waiting_for_player.emit(self, true)
				return
			elif _tour_waiting_for_player:
				_tour_waiting_for_player = false
				guide_waiting_for_player.emit(self, false)

		if is_final_wp and mode != BehaviorMode.EXITING_SCENE:
			global_position = target
		_route_queue.remove_at(0)
		_last_dist_to_target = 999999.0
		_stuck_timer = 0.0
		_deadlock_timer = 0.0
		_detour_commit_timer = 0.0
		_detour_commit_dir = Vector2.ZERO
		_facing_lock_timer = 0.0
		if mode == BehaviorMode.EXITING_SCENE and _route_queue.is_empty():
			_cutscene_departed = true
			_dispersal_active = false
			is_present = false
			visible = false
			if _col:
				_col.disabled = true
			collision_mask = 3
			velocity = Vector2.ZERO
			last_actual_speed = 0.0
			mode = BehaviorMode.ACTIVITY_LOOP
			departed_scene.emit(self)
			return
		if mode == BehaviorMode.GUIDED_TOUR:
			var reached_idx := _tour_index
			_tour_index += 1
			waypoint_tour_step_reached.emit(self, reached_idx)
		return

	# Pause mid-route and wait patiently if player falls behind during guided tour
	if mode == BehaviorMode.GUIDED_TOUR and _tour_wait_for_player and player_node != null:
		var p_dist := global_position.distance_to(player_node.global_position)
		if _tour_waiting_for_player:
			if p_dist <= _tour_resume_dist:
				_tour_waiting_for_player = false
				guide_waiting_for_player.emit(self, false)
			else:
				velocity = Vector2.ZERO
				last_actual_speed = 0.0
				face_toward(player_node.global_position)
				_play_resolved_state("idle", facing)
				return
		elif p_dist > _tour_max_lead_dist:
			_tour_waiting_for_player = true
			velocity = Vector2.ZERO
			last_actual_speed = 0.0
			face_toward(player_node.global_position)
			_play_resolved_state("idle", facing)
			guide_waiting_for_player.emit(self, true)
			return

	_drive_steered_motion(target, move_speed, delta, false)


func _drive_steered_motion(target: Vector2, speed_val: float, delta: float, is_patrol: bool) -> void:
	if _facing_lock_timer > 0.0:
		_facing_lock_timer = maxf(0.0, _facing_lock_timer - delta)
	if _detour_commit_timer > 0.0:
		_detour_commit_timer = maxf(0.0, _detour_commit_timer - delta)

	if _wait_retry_timer > 0.0:
		_wait_retry_timer -= delta
		velocity = Vector2.ZERO
		last_actual_speed = 0.0
		_play_resolved_state("idle", facing)
		return

	var diff := target - global_position
	var dist := diff.length()
	if dist < _last_dist_to_target - 0.30:
		_stuck_timer = 0.0
	else:
		_stuck_timer += delta
	_last_dist_to_target = dist

	var raw_dir := diff / maxf(dist, 0.001)
	var steer_dir := _compute_steered_direction(raw_dir, delta)
	if steer_dir == Vector2.ZERO:
		# Yielding calmly to Player or higher-priority NPC
		velocity = Vector2.ZERO
		last_actual_speed = 0.0
		_stationary_anim_timer = 0.0
		_play_resolved_state("idle", facing)
		return

	velocity = steer_dir * speed_val
	var prev_pos := global_position
	move_and_slide()
	var moved := global_position.distance_to(prev_pos)
	last_actual_speed = moved / maxf(delta, 0.001)

	if last_actual_speed >= 10.0:
		_stationary_anim_timer = 0.0
		_face_velocity_smooth(global_position - prev_pos if moved > 0.15 else velocity)
		_play_resolved_state("walk", facing, clampf(last_actual_speed / maxf(speed_val, 1.0), 0.72, 1.15))
		_persist_runtime_state()
	else:
		# Immediate blocked slide recovery: break out of committed detour if it stalled
		_detour_commit_timer = 0.0
		_detour_commit_dir = Vector2.ZERO
		_stationary_anim_timer += delta
		if _stationary_anim_timer >= 0.14:
			_play_resolved_state("idle", facing)

	# Smart anti-stuck recovery (zero spin loops, zero visible teleport!)
	if _stuck_timer > 1.8:
		if (not is_patrol) and _route_queue.size() > 1 and dist < 44.0:
			# Intermediate waypoint is pinched by an actor/corner -> advance cleanly to next open waypoint
			_route_queue.remove_at(0)
			_reset_nav_timers()
			return
		_detour_sign *= -1.0
		_stuck_timer = 0.0
		_last_dist_to_target = 999999.0
		if is_patrol and _patrol_points.size() > 1:
			_patrol_idx = (_patrol_idx + 1) % _patrol_points.size()
			_patrol_pause = 2.0
			_play_resolved_state("idle", facing)
		else:
			# Commit a crisp tangential sidestep around the corner instead of spinning in place
			var tangent := Vector2(-raw_dir.y, raw_dir.x) * _detour_sign
			if not test_move(global_transform, tangent * 15.0):
				_detour_commit_dir = tangent
				_detour_commit_timer = 0.65
			elif not test_move(global_transform, -tangent * 15.0):
				_detour_sign *= -1.0
				_detour_commit_dir = -tangent
				_detour_commit_timer = 0.65
			else:
				_wait_retry_timer = 0.85


func _compute_steered_direction(raw_dir: Vector2, delta: float) -> Vector2:
	# 1. Respect Player right-of-way: curve gracefully around Player instead of spinning/deadlocking
	if _coordinator and _coordinator.get("player") != null:
		var pl := _coordinator.get("player") as Node2D
		if is_instance_valid(pl):
			var to_p := pl.global_position - global_position
			var dp := to_p.length()
			if dp < 28.0 and dp > 0.1:
				var dot_p := raw_dir.dot(to_p / dp)
				if dot_p > 0.30:
					# Pick the lateral side AWAY from the player's center so the NPC never oscillates
					var cross_p := raw_dir.x * to_p.y - raw_dir.y * to_p.x
					var away_sign := -1.0 if cross_p >= 0.0 else 1.0
					if not _dispersal_active:
						_yield_timer += delta
						if _yield_timer < 0.75:
							return Vector2.ZERO
					var side_p := Vector2(-raw_dir.y, raw_dir.x) * away_sign
					var blend_p := (raw_dir * 0.40 + side_p * 0.92).normalized()
					if not test_move(global_transform, blend_p * 13.0):
						_detour_commit_dir = blend_p
						_detour_commit_timer = 0.35
						return blend_p
					if not test_move(global_transform, side_p * 13.0):
						_detour_commit_dir = side_p
						_detour_commit_timer = 0.35
						return side_p
					return -side_p if not test_move(global_transform, -side_p * 13.0) else Vector2.ZERO
	_yield_timer = maxf(0.0, _yield_timer - delta * 2.0)

	# 2. Deterministic NPC-to-NPC avoidance (bypassed cleanly while crowd dispersal runs on staggered lanes)
	if not _dispersal_active and mode != BehaviorMode.EXITING_SCENE:
		var blocked_by_npc: PamanaNPC = null
		var min_npc_dist := 999.0
		if _coordinator and _coordinator.has_method("get_nearby_npcs"):
			var nearby: Array = _coordinator.call("get_nearby_npcs", self, 30.0) as Array
			for other_v: Variant in nearby:
				var other := other_v as PamanaNPC
				if other == null or not other.is_present:
					continue
				var to_o := other.global_position - global_position
				var dist_o := to_o.length()
				if dist_o < 26.0 and dist_o > 0.1 and raw_dir.dot(to_o / dist_o) > 0.25:
					if dist_o < min_npc_dist:
						min_npc_dist = dist_o
						blocked_by_npc = other

		if blocked_by_npc != null:
			var i_yield := npc_key < blocked_by_npc.npc_key
			_deadlock_timer += delta
			if _deadlock_timer > 1.1:
				if i_yield:
					_polite_pass_timer = 1.4
					collision_mask = 1
				var pass_side := Vector2(-raw_dir.y, raw_dir.x) * (1.0 if i_yield else -1.0)
				var pass_vec := (raw_dir * 0.55 + pass_side * 0.85).normalized()
				if not test_move(global_transform, pass_vec * 13.0):
					_detour_commit_dir = pass_vec
					_detour_commit_timer = 0.40
					return pass_vec
			if i_yield:
				return Vector2.ZERO
			var right_side := Vector2(-raw_dir.y, raw_dir.x)
			for cand_s: Vector2 in [(raw_dir * 0.45 + right_side * 0.88).normalized(), (raw_dir * 0.45 - right_side * 0.88).normalized()]:
				if not test_move(global_transform, cand_s * 13.0):
					_detour_commit_dir = cand_s
					_detour_commit_timer = 0.35
					return cand_s
			return Vector2.ZERO
		else:
			_deadlock_timer = maxf(0.0, _deadlock_timer - delta * 2.0)

	# 3. Committed Detour Hold: prevent frame-by-frame obstacle edge oscillation / spinning!
	if _detour_commit_timer > 0.0 and _detour_commit_dir.length_squared() > 0.5:
		# Exit detour early ONLY if direct path has wide open clearance (26px)
		if not test_move(global_transform, raw_dir * 26.0):
			_detour_commit_timer = 0.0
			_detour_commit_dir = Vector2.ZERO
			return raw_dir
		if not test_move(global_transform, _detour_commit_dir * 13.0):
			return _detour_commit_dir
		_detour_commit_timer = 0.0
		_detour_commit_dir = Vector2.ZERO

	# 4. Static Obstacle Avoidance via PhysicsBody2D.test_move with detour commitment
	if not test_move(global_transform, raw_dir * 14.0):
		return raw_dir

	var angles_deg: Array[float] = [
		32.0 * _detour_sign, -32.0 * _detour_sign,
		58.0 * _detour_sign, -58.0 * _detour_sign,
		84.0 * _detour_sign, -84.0 * _detour_sign,
		112.0 * _detour_sign, -112.0 * _detour_sign,
	]
	for deg: float in angles_deg:
		var cand := raw_dir.rotated(deg_to_rad(deg))
		if not test_move(global_transform, cand * 15.0):
			_detour_commit_dir = cand
			_detour_commit_timer = 0.45
			return cand
	return Vector2.ZERO


func _finish_schedule_arrival() -> void:
	_dispersal_active = false
	_dispersal_delay = 0.0
	_polite_pass_timer = 0.0
	_detour_commit_timer = 0.0
	_detour_commit_dir = Vector2.ZERO
	collision_mask = 3
	velocity = Vector2.ZERO
	last_actual_speed = 0.0
	facing = _route_final_facing
	mode = BehaviorMode.PATROL_WAYPOINTS if not _patrol_points.is_empty() else BehaviorMode.ACTIVITY_LOOP
	_reset_work_sequence()
	_play_resolved_state("idle", facing)
	_persist_runtime_state()
	schedule_arrived.emit(self, current_phase)


func _reset_work_sequence() -> void:
	_is_ambient_stationary = default_activity in ["idle", "idle_standing", "rest"]
	_work_stage = WorkStage.REST if _is_ambient_stationary else WorkStage.PREPARE
	_work_timer = 1.0 + float(absi(npc_key.hash()) % 4) * 0.35
	_work_cycles_left = 1 + (absi(npc_key.hash()) % 3)
	_work_step_idx = 0


func _step_patrol_behavior(delta: float) -> void:
	if _patrol_points.is_empty():
		mode = BehaviorMode.ACTIVITY_LOOP
		return
	if _patrol_pause > 0.0:
		velocity = Vector2.ZERO
		last_actual_speed = 0.0
		_patrol_pause -= delta
		_step_occupational_cycle(delta)
		return

	var target := _patrol_points[_patrol_idx]
	var diff := target - global_position
	if diff.length() <= 6.5:
		global_position = target
		_patrol_idx = (_patrol_idx + 1) % _patrol_points.size()
		_patrol_pause = 4.5 + float((absi(npc_key.hash()) + _patrol_idx) % 5) * 1.1
		_reset_work_sequence()
		facing = default_facing
		_play_resolved_state("idle", facing)
		_persist_runtime_state()
		return

	_drive_steered_motion(target, move_speed * 0.80, delta, true)


func _step_occupational_cycle(delta: float) -> void:
	if _is_ambient_stationary:
		_play_resolved_state(default_activity, facing)
		return
	_work_timer -= delta
	match _work_stage:
		WorkStage.PREPARE:
			_play_resolved_state("idle", facing)
			if _work_timer <= 0.0:
				_work_stage = WorkStage.WORK
				_work_cycles_left = 1 + (absi(npc_key.hash() + _work_step_idx) % 2)
				_work_timer = 2.6
				var act := default_work_cycle[_work_step_idx % default_work_cycle.size()] if not default_work_cycle.is_empty() else default_activity
				_play_resolved_state(act, facing)
		WorkStage.WORK:
			var act := default_work_cycle[_work_step_idx % default_work_cycle.size()] if not default_work_cycle.is_empty() else default_activity
			_play_resolved_state(act, facing)
			if _work_timer <= 0.0:
				_work_cycles_left -= 1
				if _work_cycles_left > 0 and default_work_cycle.size() > 1:
					_work_step_idx = (_work_step_idx + 1) % default_work_cycle.size()
					_work_timer = 2.2
				else:
					_work_stage = WorkStage.REST
					_work_timer = 4.2 + float(absi(npc_key.hash() + _work_step_idx) % 5) * 0.85
					_play_resolved_state("rest" if CharacterLibrary.resolve_animation(char_id, "rest", facing) != &"" else "idle", facing)
		WorkStage.REST:
			_play_resolved_state("rest" if default_activity == "gardening" else "idle", facing)
			if _work_timer <= 0.0:
				_work_step_idx = (_work_step_idx + 1) % maxi(1, default_work_cycle.size())
				_work_stage = WorkStage.PREPARE
				_work_timer = 1.2


func _on_sprite_anim_finished() -> void:
	if mode == BehaviorMode.TALKING:
		_play_resolved_state("conversation", facing)
	elif not _is_ambient_stationary and _work_stage == WorkStage.WORK:
		_work_cycles_left -= 1
		if _work_cycles_left > 0:
			_work_step_idx = (_work_step_idx + 1) % maxi(1, default_work_cycle.size())
			_work_timer = 2.4
			var next_act := default_work_cycle[_work_step_idx] if not default_work_cycle.is_empty() else default_activity
			_play_resolved_state(next_act, facing)
		else:
			_work_stage = WorkStage.REST
			_work_timer = 4.5 + float(absi(npc_key.hash()) % 5) * 0.9
			_play_resolved_state("idle", facing)


func _face_velocity(vel: Vector2) -> void:
	if vel.length_squared() < 0.04:
		return
	if absf(vel.x) > absf(vel.y) * 1.1:
		facing = "right" if vel.x > 0.0 else "left"
	else:
		facing = "down" if vel.y > 0.0 else "up"


func _face_velocity_smooth(vel: Vector2) -> void:
	## Applies directional facing with hysteresis so scraping a prop or steering around a peer
	## never causes rapid cardinal spinning / turning in place.
	if vel.length_squared() < 0.04:
		return
	var next_dir := facing
	if absf(vel.x) > absf(vel.y) * 1.18:
		next_dir = "right" if vel.x > 0.0 else "left"
	elif absf(vel.y) > absf(vel.x) * 1.18:
		next_dir = "down" if vel.y > 0.0 else "up"
	if next_dir != facing and _facing_lock_timer <= 0.0:
		facing = next_dir
		_facing_lock_timer = 0.24


func _play_resolved_state(state_name: String, dir_name: String, speed_scale_val: float = 1.0) -> void:
	if not _sprite or not _sprite.sprite_frames:
		return
	var anim_name := CharacterLibrary.resolve_animation(char_id, state_name, dir_name)
	if anim_name == &"":
		return
	_sprite.speed_scale = speed_scale_val
	_sprite.offset = CharacterLibrary.get_foot_offset(char_id, String(anim_name))
	var sc := CharacterLibrary.get_total_sprite_scale(char_id, String(anim_name))
	_sprite.scale = Vector2(sc, sc)
	if _sprite.animation != anim_name or not _sprite.is_playing():
		_sprite.play(anim_name)


func _persist_runtime_state() -> void:
	var gsm := _get_autoload("GameStateManager")
	if gsm and gsm.has_method("record_npc_state"):
		gsm.call("record_npc_state", npc_key, area_id, global_position, facing, default_activity, current_slot_id if not current_slot_id.is_empty() else current_phase)


func interact(player_pos: Vector2) -> Array[Dictionary]:
	begin_conversation(player_pos)
	interaction_requested.emit(self)
	return NpcRosterFactory.build_dialogue_lines(npc_key, char_id, current_phase)
