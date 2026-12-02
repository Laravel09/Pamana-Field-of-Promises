extends Node2D
## PAMANA MAP 03: Riverside & Forest Controller (1536x1024)
## Main Quest 3 ("Whispers Along the River") — CS_MQ03_01, SQ 3.2 Guide Tour (wait/resume + persistence),
## SQ 3.3 Survey Landmarks with Clue Inspection Window, CS_MQ03_02, and CS_MQ03_03 Finale.

const INTERACT_RADIUS := 78.0
const FINALE_MARKER_POS := Vector2(1180, 210)
const SURVEY_ART_ICON := "res://art/map03/12_survey_markers/survey_evidence_icon.png"

@onready var world_modulate: CanvasModulate = $WorldModulate
@onready var player: MapExplorerPlayer = $MapExplorerPlayer
@onready var visual_props: Map03VisualProps = $VisualProps
@onready var ui_layer: CanvasLayer = $UI
@onready var west_exit: Area2D = $WestExitArea
@onready var west_label: Label = $WestExitArea/WestLabel
@onready var ne_exit: Area2D = $NortheastExitArea
@onready var ne_label: Label = $NortheastExitArea/NELabel

var _hud: Map01AHud
var _dialogue: PamanaDialogueBox
var _npc_coord: NpcSceneCoordinator
var _mq3_director: MQ3CutsceneDirector
var _markers: ObjectiveMarkerLayer
var _marker_beacons: Array[AnimatedSprite2D] = []
var _finale_beacon: AnimatedSprite2D
var _overview_zoom: bool = false
var _portal_cooldown: float = 0.55
var _last_wait_toast_msec: int = -10000
var _guide_signals_bound: bool = false

const SURVEY_POINTS: Array[Dictionary] = [
	{
		"num": 1,
		"ev_id": "ev_survey_marker_1",
		"ev_title": "Riverside Survey Marker (Δ-01)",
		"ev_summary": "A concrete NewDawn geodesic monument driven into the southwestern riverside clearing overlooking the village creek.",
		"pos": Vector2(372, 836),
		"art": "res://art/map03/12_survey_markers/survey_evidence_icon.png",
		"source": "Riverside Clearing • World Clue (Survey Monument Δ-01)",
		"description": "A fresh concrete boundary monument bears a crimson Δ survey stamp beside a red-and-white sighting pole. Its compass bearing cuts straight northeast across the Wooden Bridge toward ancestral river farmland.",
	},
	{
		"num": 2,
		"ev_id": "ev_survey_marker_2",
		"ev_title": "Forest Trail Survey Marker (Δ-02)",
		"ev_summary": "Second concrete marker hidden past the northwestern bamboo grove along the upper river bend.",
		"pos": Vector2(575, 162),
		"art": "res://art/map03/12_survey_markers/survey_evidence_icon.png",
		"source": "Upper Forest Trail • World Clue (Survey Monument Δ-02)",
		"description": "Crushed ferns surround this second stone plinth tucked beside the bamboo grove along the upper river bend. Elevations were logged along the watershed well before residents heard of any boundary revision.",
	},
	{
		"num": 3,
		"ev_id": "ev_survey_marker_3",
		"ev_title": "Distant Survey Marker (Δ-03)",
		"ev_summary": "Third eastern survey stake marking the NewDawn Development Site perimeter approach toward MAP 04.",
		"pos": Vector2(1224, 434),
		"art": "res://art/map03/12_survey_markers/survey_evidence_icon.png",
		"source": "Eastern Forest Clearing • World Clue (Survey Monument Δ-03)",
		"description": "Deep in the eastern clearing stands the third survey stake facing the public trail toward NewDawn's site. Together the three Δ markers trace an unexplained corridor across the river watershed.",
	},
]


func _ready() -> void:
	WorldRouter.current_area_id = "map03_riverside"
	_apply_spawn()

	if player and player.cam:
		player.cam.limit_left = 12
		player.cam.limit_top = 12
		player.cam.limit_right = 1524
		player.cam.limit_bottom = 1012

	_hud = Map01AHud.new()
	_hud.setup(_sleep_overnight)
	ui_layer.add_child(_hud)

	_dialogue = PamanaDialogueBox.new()
	ui_layer.add_child(_dialogue)

	_markers = ObjectiveMarkerLayer.new()
	_markers.name = "RiversideObjectiveMarkers"
	add_child(_markers)

	_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map03_riverside", player, _hud, _dialogue)
	_mq3_director = MQ3CutsceneDirector.new()
	_mq3_director.name = "MQ3CutsceneDirector"
	add_child(_mq3_director)
	_mq3_director.bind_world(self, player, _hud, _npc_coord, _refresh_mq3_world_state)
	_mq3_director.cutscene_finished.connect(_on_mq3_cutscene_finished)

	for sp_info: Dictionary in SURVEY_POINTS:
		var pos := sp_info["pos"] as Vector2
		var beacon := PamanaVFXSpawner.create_world_beacon("inspect", pos + Vector2(0, -48))
		beacon.visible = false
		add_child(beacon)
		_marker_beacons.append(beacon)

	_finale_beacon = PamanaVFXSpawner.create_world_beacon("excl", FINALE_MARKER_POS + Vector2(0, -34))
	_finale_beacon.visible = false
	add_child(_finale_beacon)

	for lbl: Label in [west_label, ne_label]:
		if lbl:
			lbl.modulate.a = 0.0
	if west_exit:
		west_exit.body_entered.connect(_on_west_exit_entered)
	if ne_exit:
		ne_exit.body_entered.connect(_on_ne_exit_entered)

	QuestManager.quest_updated.connect(_on_quest_updated)
	if _hud and _hud.has_signal("journal_comparison_completed"):
		_hud.journal_comparison_completed.connect(_on_journal_comparison_completed)

	if AudioManager:
		AudioManager.sync_area_audio("map03_riverside", false)
		AudioManager.attach_landmark_ambience(self, "river", Vector2(760, 520), 420.0, -10.5)

	_bind_and_resume_guide_tour_if_needed()
	_refresh_mq3_world_state()
	_hud.show_toast("Riverside & Forest | [WASD] Explore | [E] Interact | [J] Journal | [Z] Full-Map View")


func _exit_tree() -> void:
	_persist_guide_safe_pos()
	if QuestManager.quest_updated.is_connected(_on_quest_updated):
		QuestManager.quest_updated.disconnect(_on_quest_updated)


func get_cutscene_director() -> MQ3CutsceneDirector:
	return _mq3_director


func _apply_spawn() -> void:
	if not player:
		return
	var tag := WorldRouter.pending_spawn_tag
	if tag == "from_newdawn":
		player.global_position = Vector2(1266, 108)
		player.facing = "down"
	else:
		player.global_position = Vector2(105, 594)
		player.facing = "right"
	WorldRouter.pending_spawn_tag = "default"


func _get_guide_npc() -> PamanaNPC:
	if _npc_coord == null:
		_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map03_riverside", player, _hud, _dialogue)
	return _npc_coord.get_npc("riverside_guide") if _npc_coord else null


func _bind_guide_signals(guide: PamanaNPC) -> void:
	if guide == null or _guide_signals_bound:
		return
	_guide_signals_bound = true
	if not guide.waypoint_tour_step_reached.is_connected(_on_guide_waypoint_reached):
		guide.waypoint_tour_step_reached.connect(_on_guide_waypoint_reached)
	if guide.has_signal("guide_waiting_for_player") and not guide.guide_waiting_for_player.is_connected(_on_guide_waiting_for_player):
		guide.guide_waiting_for_player.connect(_on_guide_waiting_for_player)


func _persist_guide_safe_pos() -> void:
	var guide := _get_guide_npc()
	if guide != null and is_instance_valid(guide) and guide.is_present:
		GameStateManager.mq3_state["guide_last_safe_pos"] = {
			"x": snappedf(guide.global_position.x, 0.1),
			"y": snappedf(guide.global_position.y, 0.1),
		}


func _bind_and_resume_guide_tour_if_needed() -> void:
	var guide := _get_guide_npc()
	if guide == null:
		return
	_bind_guide_signals(guide)
	# Ensure guide is present and placed cleanly for current MQ3 phase
	if QuestManager.is_sq32_active():
		var saved_idx := clampi(int(GameStateManager.mq3_state.get("guide_waypoint_index", 0)), 0, QuestManager.MQ3_GUIDE_WAYPOINTS.size())
		if saved_idx < QuestManager.MQ3_GUIDE_WAYPOINTS.size():
			# Place guide at saved safe waiting anchor (or previous completed waypoint) without teleporting ahead!
			var safe_d: Variant = GameStateManager.mq3_state.get("guide_last_safe_pos", {})
			if safe_d is Dictionary and (safe_d as Dictionary).has("x") and (safe_d as Dictionary).has("y"):
				guide.global_position = Vector2(float((safe_d as Dictionary)["x"]), float((safe_d as Dictionary)["y"]))
			elif saved_idx > 0:
				guide.global_position = QuestManager.MQ3_GUIDE_WAYPOINTS[saved_idx - 1]
			else:
				guide.global_position = Vector2(262, 594)
			var rem_wps: Array[Vector2] = []
			for i in range(saved_idx, QuestManager.MQ3_GUIDE_WAYPOINTS.size()):
				rem_wps.append(QuestManager.MQ3_GUIDE_WAYPOINTS[i])
			guide.start_guided_tour(rem_wps, 72.0, saved_idx, true, true)
	elif QuestManager.is_sq33_active():
		guide.global_position = Vector2(906, 558)
		guide.facing = "left"
		guide.is_present = true
		guide.visible = true
	elif QuestManager.is_cs_mq03_03_eligible():
		guide.global_position = Vector2(1126, 232)
		guide.facing = "up"
		guide.is_present = true
		guide.visible = true


func _start_sq32_guide_tour() -> void:
	var guide := _get_guide_npc()
	if guide == null or not QuestManager.is_sq32_active():
		return
	_bind_guide_signals(guide)
	var saved_idx := clampi(int(GameStateManager.mq3_state.get("guide_waypoint_index", 0)), 0, QuestManager.MQ3_GUIDE_WAYPOINTS.size())
	if saved_idx >= QuestManager.MQ3_GUIDE_WAYPOINTS.size():
		return
	var rem_wps: Array[Vector2] = []
	for i in range(saved_idx, QuestManager.MQ3_GUIDE_WAYPOINTS.size()):
		rem_wps.append(QuestManager.MQ3_GUIDE_WAYPOINTS[i])
	guide.start_guided_tour(rem_wps, 72.0, saved_idx, true, true)
	_persist_guide_safe_pos()
	if _hud:
		_hud.show_toast("Follow %s across the river bridge (Waypoints %d/%d)." % [guide.display_name, saved_idx, QuestManager.MQ3_GUIDE_WAYPOINTS.size()])
	_refresh_mq3_world_state()


func _on_guide_waiting_for_player(npc: PamanaNPC, is_waiting: bool) -> void:
	if not is_waiting or npc == null:
		return
	_persist_guide_safe_pos()
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_wait_toast_msec >= 3800:
		_last_wait_toast_msec = now_ms
		PamanaVFXSpawner.spawn_floating_text(self, npc.global_position + Vector2(0, -44), "Take your time. I'll wait here.", Color("#ffe68a"))
		if _hud:
			_hud.show_toast("%s: \"Take your time. I'll wait here.\"" % npc.display_name)


func _on_guide_waypoint_reached(npc: PamanaNPC, step_index: int) -> void:
	if not QuestManager.is_sq32_active():
		return
	if QuestManager.validate_sq32_waypoint(step_index):
		_persist_guide_safe_pos()
		var done_cnt := clampi(int(GameStateManager.mq3_state.get("guide_waypoint_index", 0)), 0, QuestManager.MQ3_GUIDE_WAYPOINTS.size())
		if AudioManager:
			AudioManager.play_sfx("ui_confirm", -4.0)
		PamanaVFXSpawner.spawn_floating_text(self, npc.global_position + Vector2(0, -42), "Waypoint %d/%d!" % [done_cnt, QuestManager.MQ3_GUIDE_WAYPOINTS.size()], Color("#9ef08a"))
		if QuestManager.is_sq33_active():
			# Tour finished — guide settles cleanly at final riverside landmark
			npc.default_facing = "left"
			npc.facing = "left"
			npc.default_activity = "waypoint_guidance"
			npc.mode = PamanaNPC.BehaviorMode.ACTIVITY_LOOP
			PamanaVFXSpawner.spawn_quest_complete(self, npc.global_position)
			GameStateManager.save_game(false, player)
			if _hud:
				_hud.show_toast("SQ 3.2 Complete! Inspect the 3 riverside survey markers (Δ-01, Δ-02, Δ-03).")
		else:
			if _hud:
				_hud.show_toast("Reached waypoint %d/%d — keep following %s!" % [done_cnt, QuestManager.MQ3_GUIDE_WAYPOINTS.size(), npc.display_name])
		_refresh_mq3_world_state()


func _on_mq3_cutscene_finished(scene_id: String, _skipped: bool) -> void:
	if AudioManager:
		AudioManager.sync_area_audio("map03_riverside", false)
	if scene_id == "CS_MQ03_01":
		_start_sq32_guide_tour()
		GameStateManager.save_game(false, player)
	elif scene_id == "CS_MQ03_02":
		var guide := _get_guide_npc()
		if guide:
			guide.global_position = Vector2(1126, 232)
			guide.facing = "up"
		GameStateManager.save_game(false, player)
		if _hud:
			_hud.show_toast("Riverside Survey Anomaly logged! Meet %s at the northeast riverside trail marker." % GameStateManager.get_active_guide_name())
	elif scene_id == "CS_MQ03_03":
		GameStateManager.save_game(false, player)
	_refresh_mq3_world_state()


func _on_journal_comparison_completed(comparison_id: String) -> void:
	if comparison_id == "sq33_survey_compare":
		_refresh_mq3_world_state()
		if _mq3_director and _mq3_director.can_play_scene("CS_MQ03_02"):
			_mq3_director.request_scene("CS_MQ03_02", false)


func _on_quest_updated(_id: String) -> void:
	_refresh_mq3_world_state()


func _refresh_mq3_world_state() -> void:
	var sq33_active := QuestManager.is_sq33_active()
	var inspected_arr: Array = (GameStateManager.mq3_state.get("inspected_survey_ids", []) as Array) if (GameStateManager.mq3_state.get("inspected_survey_ids", null) is Array) else []

	for i in range(SURVEY_POINTS.size()):
		var pt := SURVEY_POINTS[i]
		var num := int(pt["num"])
		var ev_id := str(pt["ev_id"])
		var is_done := inspected_arr.has(ev_id) or (not sq33_active and InventoryManager.evidence.has(ev_id))
		if visual_props:
			visual_props.set_marker_inspected(num, is_done)
		if i < _marker_beacons.size() and _marker_beacons[i]:
			_marker_beacons[i].visible = sq33_active and not inspected_arr.has(ev_id)

	var finale_ready := QuestManager.is_cs_mq03_03_eligible()
	if _finale_beacon:
		_finale_beacon.visible = finale_ready

	var guide := _get_guide_npc()
	if guide:
		if QuestManager.is_cs_mq03_01_eligible() or QuestManager.is_cs_mq03_02_eligible() or finale_ready:
			guide.set_quest_badge("!", Color("#FFE27A"))
		elif QuestManager.is_sq32_active():
			guide.set_quest_badge("▼", Color("#9ef08a"))
		else:
			guide.set_quest_badge("")

	if _markers:
		_markers.clear_all()
		if not (_mq3_director and _mq3_director.is_playing()):
			if not WorldRouter.is_area_unlocked("map04_newdawn"):
				_markers.set_locked_exit_indicators([{"pos": Vector2(1266, 78), "label": "NewDawn Locked"}])
			if QuestManager.is_sq30_active():
				var prog30 := QuestManager.get_exploration_progress("3.0")
				var rem30: Array = prog30.get("remaining", []) as Array
				if not rem30.is_empty():
					var ppos30 := player.global_position if player else Vector2(105, 594)
					var nearest_cp: Dictionary = rem30[0] as Dictionary
					var best_d := 999999.0
					var hls30: Array[Dictionary] = []
					for cp_v: Variant in rem30:
						if cp_v is Dictionary:
							var cpd := cp_v as Dictionary
							var cpos := cpd["pos"] as Vector2
							hls30.append({"pos": cpos, "radius": 30.0, "label": str(cpd.get("label", "Explore"))})
							var d30 := ppos30.distance_to(cpos)
							if d30 < best_d:
								best_d = d30
								nearest_cp = cpd
					var npos30 := nearest_cp["pos"] as Vector2
					var nlbl30 := str(nearest_cp.get("label", "Explore Riverside"))
					_markers.set_destination_ring(true, npos30, nlbl30)
					_markers.set_object_highlights(hls30)
					_markers.set_offscreen_target(true, npos30, nlbl30)
			elif QuestManager.is_cs_mq03_01_eligible() and guide and guide.is_present:
				_markers.set_destination_ring(true, guide.global_position, "Meet %s" % guide.display_name)
				_markers.set_offscreen_target(true, guide.global_position, guide.display_name)
			elif QuestManager.is_sq32_active():
				var wp_i := clampi(int(GameStateManager.mq3_state.get("guide_waypoint_index", 0)), 0, QuestManager.MQ3_GUIDE_WAYPOINTS.size() - 1)
				var wp_pos := QuestManager.MQ3_GUIDE_WAYPOINTS[wp_i]
				_markers.set_destination_ring(true, wp_pos, "Waypoint %d/3" % (wp_i + 1))
				_markers.set_offscreen_target(true, wp_pos, "Follow %s" % GameStateManager.get_active_guide_name())
			elif sq33_active:
				if QuestManager.is_cs_mq03_02_eligible() and guide and guide.is_present:
					_markers.set_destination_ring(true, guide.global_position, "Discuss Findings")
					_markers.set_offscreen_target(true, guide.global_position, guide.display_name)
				else:
					var hls: Array[Dictionary] = []
					var first_pos := Vector2.ZERO
					for pt: Dictionary in SURVEY_POINTS:
						if not inspected_arr.has(str(pt["ev_id"])):
							var p := pt["pos"] as Vector2
							if first_pos == Vector2.ZERO:
								first_pos = p
							hls.append({"pos": p, "radius": 20.0})
					if not hls.is_empty():
						_markers.set_object_highlights(hls)
						_markers.set_offscreen_target(true, first_pos, "Survey Marker")
			elif finale_ready:
				_markers.set_destination_ring(true, FINALE_MARKER_POS, "Beyond the River")
				_markers.set_object_highlights([{"pos": FINALE_MARKER_POS, "radius": 22.0}])
				_markers.set_offscreen_target(true, FINALE_MARKER_POS, "River Trail")

	if _hud and is_instance_valid(_hud):
		_hud.refresh()


func _process(delta: float) -> void:
	if _portal_cooldown > 0.0:
		_portal_cooldown -= delta
	if world_modulate:
		world_modulate.color = TimeManager.get_ambient_tint()
	var scm := get_node_or_null("/root/SleepCycleManager")
	var sleep_locked := scm != null and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked"))
	var cin_active := (_mq3_director != null and _mq3_director.is_playing()) or CinematicCoordinator.is_active()
	_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map03_riverside", player, _hud, _dialogue)
	var blocked := cin_active or sleep_locked or (_dialogue != null and _dialogue.is_dialogue_active()) or (_hud != null and _hud.is_modal_open()) or TimeManager.is_paused()
	if _markers:
		_markers.visible = not (cin_active or sleep_locked or (_hud != null and _hud.is_modal_open()))
	if player:
		player.set_physics_process(not blocked)
		if blocked:
			player.velocity = Vector2.ZERO
		elif not _is_loading_active() and QuestManager.is_sq30_active():
			_check_sq30_exploration_checkpoints()
		if _npc_coord:
			_npc_coord.step_frame(delta, blocked)
		_update_proximity_prompts(delta)


func _is_loading_active() -> bool:
	var lt := get_node_or_null("/root/LoadingTransition")
	return lt != null and lt.has_method("is_active") and bool(lt.call("is_active"))


func _check_sq30_exploration_checkpoints() -> void:
	if not player or not QuestManager.is_sq30_active():
		return
	var ppos := player.global_position
	for cp_v: Variant in QuestManager.get_exploration_checkpoints("3.0"):
		if not (cp_v is Dictionary):
			continue
		var cp := cp_v as Dictionary
		var cp_id := str(cp.get("id", ""))
		if QuestManager.is_exploration_checkpoint_done(cp_id):
			continue
		var cpos := cp["pos"] as Vector2
		var rad := float(cp.get("radius", 68.0))
		if ppos.distance_to(cpos) <= rad:
			var res := QuestManager.record_exploration_checkpoint(cp_id, "map03_riverside")
			if bool(res.get("accepted", false)):
				PamanaUITheme.play_sfx("confirm")
				PamanaVFXSpawner.spawn_floating_text(self, cpos + Vector2(0, -34), "Area Explored!", Color("#9ef08a"))
				GameStateManager.save_game(false, player)
				_refresh_mq3_world_state()
				if _hud and is_instance_valid(_hud):
					if bool(res.get("completed", false)):
						_hud.show_toast("SQ 3.0 Complete! Return to the Family Farm to expand soil and plant 3 tomatoes (SQ 3.1).")
					else:
						_hud.show_toast("Explored %s (%d/%d) — visit the next Riverside clearing!" % [str(res.get("label", "Area")), int(res.get("done", 1)), int(res.get("total", 2))])
			break


func _update_proximity_prompts(delta: float) -> void:
	var ppos := player.global_position
	for pair: Array in [[west_label, west_exit], [ne_label, ne_exit]]:
		var lbl := pair[0] as Label
		var area := pair[1] as Area2D
		if lbl and area:
			var target_a := 1.0 if ppos.distance_to(area.global_position) <= 95.0 else 0.0
			lbl.modulate.a = move_toward(lbl.modulate.a, target_a, delta * 9.0)


func _unhandled_input(event: InputEvent) -> void:
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked")):
		return
	if (_mq3_director and _mq3_director.is_playing()) or CinematicCoordinator.is_active() or (_dialogue and _dialogue.is_dialogue_active()) or (_hud and _hud.is_modal_open()):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if _npc_coord and _npc_coord.handle_shortcut_key(event):
			return
		match event.keycode:
			KEY_1: InventoryManager.select_slot(0)
			KEY_2: InventoryManager.select_slot(1)
			KEY_3: InventoryManager.select_slot(2)
			KEY_4: InventoryManager.select_slot(3)
			KEY_5: InventoryManager.select_slot(4)
			KEY_6: InventoryManager.select_slot(5)
			KEY_N:
				if scm and scm.has_method("request_voluntary_sleep"):
					scm.call("request_voluntary_sleep", _hud, false)
				else:
					_hud.open_sleep_modal()
			KEY_Z:
				_overview_zoom = not _overview_zoom
				if player and player.cam:
					player.cam.zoom = Vector2(0.42, 0.42) if _overview_zoom else Vector2.ONE
				_hud.show_toast("Overview Zoom: FULL MAP 03" if _overview_zoom else "Camera Zoom: Forest Close-Up")
			KEY_E, KEY_SPACE:
				_handle_interact()


func _handle_interact() -> void:
	if not player:
		return
	var ppos := player.global_position

	# 0. MQ3 Finale Marker -> CS_MQ03_03 ("Beyond the River")
	if QuestManager.is_cs_mq03_03_eligible() and ppos.distance_to(FINALE_MARKER_POS) <= 96.0:
		if _mq3_director and _mq3_director.can_play_scene("CS_MQ03_03"):
			_mq3_director.request_scene("CS_MQ03_03", false)
			return

	# 1. Inspect the 3 MQ3 Survey Landmarks
	for i in range(SURVEY_POINTS.size()):
		var pt: Dictionary = SURVEY_POINTS[i]
		var target := pt["pos"] as Vector2
		if ppos.distance_to(target) <= INTERACT_RADIUS:
			_inspect_survey_marker(i, pt)
			return

	# 2. Active Exclusive Guide (Maya for Male MC / Miko for Female MC)
	var guide := _get_guide_npc()
	if guide != null and guide.is_present and ppos.distance_to(guide.global_position) <= 72.0:
		if QuestManager.is_cs_mq03_01_eligible() and _mq3_director and _mq3_director.can_play_scene("CS_MQ03_01"):
			_mq3_director.request_scene("CS_MQ03_01", false)
			return
		if QuestManager.is_cs_mq03_02_eligible() and _mq3_director and _mq3_director.can_play_scene("CS_MQ03_02"):
			_mq3_director.request_scene("CS_MQ03_02", false)
			return
		if QuestManager.is_cs_mq03_03_eligible() and _mq3_director and _mq3_director.can_play_scene("CS_MQ03_03"):
			_mq3_director.request_scene("CS_MQ03_03", false)
			return
		if QuestManager.is_sq31_active():
			var c31 := QuestManager.get_sq31_progress_counts()
			_dialogue.start_dialogue([
				{"speaker": guide.display_name, "char_id": guide.char_id, "emotion": "happy", "text": "Finish expanding your farm soil and planting & watering 3 tomato plots first (Tomatoes %d/3, Watered %d/3). Then come meet me here!" % [mini(3, int(c31["planted"])), mini(3, int(c31["watered"]))]},
			])
			return
		if QuestManager.is_sq32_active():
			_dialogue.start_dialogue([
				{"speaker": guide.display_name, "char_id": guide.char_id, "emotion": "happy", "text": "Take your time—stay close and follow me along the riverbank waypoints so I can show you where the survey stakes start."},
			])
			return
		if QuestManager.is_sq33_active():
			var cnt := QuestManager.get_sq33_survey_count()
			if cnt < 3:
				_dialogue.start_dialogue([
					{"speaker": guide.display_name, "char_id": guide.char_id, "emotion": "concerned", "text": "We've logged %d of 3 survey markers along the river. Check the remaining Δ stakes carefully." % cnt},
				])
			else:
				_dialogue.start_dialogue([
					{"speaker": guide.display_name, "char_id": guide.char_id, "emotion": "serious", "text": "All 3 survey markers are in your notes! Open your Evidence Journal [J] and compare them with the barangay meeting reference."},
				])
			return
		if _npc_coord:
			_npc_coord.interact_with_npc(guide)
			return

	# 3. Environmental Landmarks (Wooden Bridge & Riverside Clearing)
	if ppos.distance_to(Vector2(640, 608)) <= 92.0:
		_dialogue.start_dialogue([
			{"speaker": "Wooden Bridge (Landmark 2)", "text": "Sturdy timber planks cross the cool turquoise rapids connecting Barangay Masigla to the eastern forest trails."},
		])
		return
	if ppos.distance_to(Vector2(305, 725)) <= 105.0:
		_dialogue.start_dialogue([
			{"speaker": "Riverside Clearing (Landmark 3)", "text": "Sunlight filters into this quiet grassy clearing beside the water — villagers once paused here on market mornings."},
		])
		return


func _inspect_survey_marker(idx: int, pt: Dictionary) -> void:
	var num := int(pt["num"])
	var ev_id := str(pt["ev_id"])
	var pos := pt["pos"] as Vector2

	if not QuestManager.is_sq33_active() and not QuestManager.is_subquest_completed("3.3"):
		_dialogue.start_dialogue([
			{"speaker": "Riverside Survey Stake", "text": "A fresh concrete survey stake marked with a crimson Δ sits beside the trail. Speak with your guide first before logging the survey route."},
		])
		return

	var inspected_arr: Array = (GameStateManager.mq3_state.get("inspected_survey_ids", []) as Array) if (GameStateManager.mq3_state.get("inspected_survey_ids", null) is Array) else []
	var already_examined := inspected_arr.has(ev_id)
	var count_now := QuestManager.get_sq33_survey_count()
	if QuestManager.is_sq33_active():
		var res_cnt := QuestManager.record_sq33_survey_marker(ev_id, str(pt["ev_title"]), str(pt["ev_summary"]))
		if res_cnt >= 0:
			count_now = res_cnt
	if visual_props:
		visual_props.set_marker_inspected(num, true)
	if idx >= 0 and idx < _marker_beacons.size() and _marker_beacons[idx]:
		_marker_beacons[idx].visible = false
	if not already_examined:
		PamanaVFXSpawner.spawn_floating_text(self, pos + Vector2(0, -44), "Survey Marker %d/3 Logged!" % count_now, Color("#ffe27a"))
	_refresh_mq3_world_state()

	var prog_txt := "Survey Landmarks Examined: %d/3" % mini(3, count_now)
	if count_now >= 3:
		prog_txt = "All 3/3 Survey Landmarks Examined! Open Evidence Journal [J] to compare with Barangay Meeting Reference."
	if _hud and _hud.has_method("open_clue_inspection"):
		_hud.open_clue_inspection({
			"title": str(pt["ev_title"]),
			"source": str(pt["source"]),
			"description": str(pt["description"]),
			"kind": "world_clue",
			"art_path": str(pt.get("art", SURVEY_ART_ICON)),
			"already_examined": already_examined,
			"progress_text": prog_txt,
			"show_journal_button": count_now >= 3,
		})
	else:
		_dialogue.start_dialogue([{"speaker": str(pt["ev_title"]), "text": str(pt["description"])}])


func _sleep_overnight() -> void:
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("begin_sleep_sequence"):
		scm.call("begin_sleep_sequence", false)
		return
	var grown := WorldRouter.advance_pending_plots_overnight(CropData.create_story_catalog())
	TimeManager.advance_to_morning()
	_hud.refresh()
	_hud.show_toast("Good morning, Day %d! %d watered crop(s) grew back at the farm." % [TimeManager.current_day, grown])


func _on_west_exit_entered(body: Node) -> void:
	if _portal_cooldown > 0.0 or body != player:
		return
	_portal_cooldown = 1.2
	_persist_guide_safe_pos()
	WorldRouter.travel_to("map02_barangay", "from_riverside")


func _on_ne_exit_entered(body: Node) -> void:
	if _portal_cooldown > 0.0 or body != player:
		return
	_portal_cooldown = 1.2
	if _mq3_director and QuestManager.is_cs_mq03_03_eligible():
		_mq3_director.request_scene("CS_MQ03_03", false)
		return
	var gate := WorldRouter.can_access_area("map04_newdawn")
	if not bool(gate.get("allowed", false)):
		player.global_position.y += 18.0
		WorldRouter.travel_blocked.emit("map04_newdawn", str(gate.get("reason", "Let's finish the survey before heading farther.")))
		return
	_persist_guide_safe_pos()
	WorldRouter.travel_to("map04_newdawn", "from_riverside")
