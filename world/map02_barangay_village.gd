extends Node2D
## PAMANA MAP 02: Barangay Village Controller (1800x1440)
## Seamless travel between MAP 01A (`map01a_farm`), Barangay Hall Interior (`map02_barangay_interior`),
## MAP 03 Riverside & Forest (`map03_riverside`), and MAP 04 NewDawn (`map04_newdawn`).
## Orchestrates MQ2 Village Welcome (`CS_MQ02_01`), Divided Voices (`CS_MQ02_02`),
## Beyond the Barangay (`CS_MQ02_03`), and Two-Stage Individual NPC Interactions.

const INTERACT_RADIUS := 82.0

@onready var world_modulate: CanvasModulate = $WorldModulate
@onready var player: MapExplorerPlayer = $MapExplorerPlayer
@onready var visual_props: Map02VisualProps = $VisualProps
@onready var ui_layer: CanvasLayer = $UI
@onready var door_area: Area2D = $DoorToBarangayHall
@onready var door_label: Label = $DoorToBarangayHall/DoorLabel
@onready var west_exit: Area2D = $WestExitArea
@onready var west_label: Label = $WestExitArea/WestLabel
@onready var east_exit: Area2D = $EastExitArea
@onready var east_label: Label = $EastExitArea/EastLabel
@onready var se_exit: Area2D = $SoutheastExitArea
@onready var se_label: Label = $SoutheastExitArea/SELabel

var _hud: Map01AHud
var _dialogue: PamanaDialogueBox
var _npc_coord: NpcSceneCoordinator
var _mq2_director: MQ2CutsceneDirector
var _mq4_director: MQ4CutsceneDirector
var _markers: ObjectiveMarkerLayer
var _hall_beacon: AnimatedSprite2D
var _notice_beacon: AnimatedSprite2D
var _plaza_beacon: AnimatedSprite2D
var _river_beacon: AnimatedSprite2D
var _overview_zoom: bool = false
var _portal_cooldown: float = 0.55
var _welcome_auto_timer: float = -1.0
var _welcome_banner_shown: bool = false
var _welcome_triggered: bool = false


func _ready() -> void:
	WorldRouter.current_area_id = "map02_barangay"
	_apply_spawn()

	if player and player.cam:
		player.cam.limit_left = -24
		player.cam.limit_top = -24
		player.cam.limit_right = 1824
		player.cam.limit_bottom = 1464

	_hud = Map01AHud.new()
	_hud.setup(_sleep_overnight)
	ui_layer.add_child(_hud)

	_dialogue = PamanaDialogueBox.new()
	ui_layer.add_child(_dialogue)

	# Build NPC coordinator & MQ2/MQ4 cutscene directors BEFORE first revealed frame
	_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map02_barangay", player, _hud, _dialogue)
	_markers = ObjectiveMarkerLayer.new()
	_markers.name = "VillageObjectiveMarkers"
	add_child(_markers)

	_mq2_director = MQ2CutsceneDirector.new()
	_mq2_director.name = "MQ2CutsceneDirector"
	add_child(_mq2_director)
	_mq2_director.bind_world(self, player, _hud, _npc_coord, _refresh_story_beacons)
	_mq2_director.cutscene_finished.connect(_on_mq2_cutscene_finished)

	_mq4_director = MQ4CutsceneDirector.new()
	_mq4_director.name = "MQ4CutsceneDirector"
	add_child(_mq4_director)
	_mq4_director.bind_world(self, player, _hud, _npc_coord, _refresh_story_beacons)
	_mq4_director.cutscene_finished.connect(_on_mq4_cutscene_finished)

	QuestManager.quest_updated.connect(_on_quest_updated)
	if _hud and _hud.has_signal("journal_comparison_completed"):
		_hud.journal_comparison_completed.connect(_on_journal_comparison_completed)

	_hall_beacon = PamanaVFXSpawner.create_world_beacon("excl", Vector2(903, 396))
	add_child(_hall_beacon)
	var has_poster := InventoryManager.evidence.has("ev_rally_poster")
	if visual_props:
		visual_props.set_noticeboard_inspected(has_poster)
	if not has_poster:
		_notice_beacon = PamanaVFXSpawner.create_world_beacon("inspect", Vector2(1056, 356))
		add_child(_notice_beacon)

	_plaza_beacon = PamanaVFXSpawner.create_world_beacon("excl", Vector2(902, 748))
	_plaza_beacon.visible = false
	add_child(_plaza_beacon)

	_river_beacon = PamanaVFXSpawner.create_world_beacon("excl", Vector2(1524, 1110))
	_river_beacon.visible = false
	add_child(_river_beacon)

	for lbl: Label in [door_label, west_label, east_label, se_label]:
		if lbl:
			lbl.modulate.a = 0.0
	if west_exit:
		west_exit.body_entered.connect(_on_west_exit_entered)
	if east_exit:
		east_exit.body_entered.connect(_on_east_exit_entered)
	if se_exit:
		se_exit.body_entered.connect(_on_se_exit_entered)

	if AudioManager:
		AudioManager.sync_area_audio("map02_barangay", false)
		AudioManager.attach_landmark_ambience(self, "workshop", Vector2(1240, 740), 300.0, -13.0)

	# Pre-position all 8 welcome gathering NPCs synchronously BEFORE LoadingTransition fades out
	if QuestManager.is_mq2_welcome_pending():
		_mq2_director.preposition_welcome_gathering()
		_welcome_auto_timer = 1.15
		_welcome_banner_shown = false
		_welcome_triggered = false
	else:
		_hud.show_toast("Barangay Village | [E] Talk & Trade | [J] Journal | [Z] Full-Map View")

	_refresh_story_beacons()


func _apply_spawn() -> void:
	if not player:
		return
	var tag := WorldRouter.pending_spawn_tag
	if tag == "from_barangay_hall":
		player.global_position = Vector2(903, 470)
		player.facing = "down"
	elif tag == "from_riverside":
		player.global_position = Vector2(1600, 1175)
		player.facing = "up"
	elif tag == "from_newdawn":
		player.global_position = Vector2(1675, 598)
		player.facing = "left"
	elif QuestManager.is_mq2_welcome_pending():
		# Verified village arrival anchor facing the organized gathering at Barangay Plaza
		player.global_position = Vector2(902, 834)
		player.facing = "up"
	else:
		player.global_position = Vector2(115, 748)
		player.facing = "right"
	WorldRouter.pending_spawn_tag = "default"


func _exit_tree() -> void:
	if QuestManager.quest_updated.is_connected(_on_quest_updated):
		QuestManager.quest_updated.disconnect(_on_quest_updated)


func get_mq4_director() -> MQ4CutsceneDirector:
	return _mq4_director


func _on_quest_updated(_id: String) -> void:
	_refresh_story_beacons()


func _on_journal_comparison_completed(comparison_id: String) -> void:
	if comparison_id == "sq43_corroboration_compare":
		_refresh_story_beacons()
		if _mq4_director and _mq4_director.can_play_scene("CS_MQ04_03"):
			_mq4_director.request_scene("CS_MQ04_03", false)


func _on_mq4_cutscene_finished(scene_id: String, _skipped: bool) -> void:
	_refresh_story_beacons()
	if AudioManager:
		AudioManager.sync_area_audio("map02_barangay", false)
	if scene_id == "CS_MQ04_01":
		GameStateManager.save_game(false, player)
		if _hud and is_instance_valid(_hud):
			_hud.show_toast("Dario's account noted! Speak with Ramil Santos and inspect NewDawn's public noticeboard.")
	elif scene_id == "CS_MQ04_02":
		GameStateManager.save_game(false, player)
		if _hud and is_instance_valid(_hud):
			_hud.show_toast("Nico's account logged! Find the independent vehicle log at NewDawn's public lot (SQ 4.3).")
	elif scene_id == "CS_MQ04_03":
		GameStateManager.save_game(false, player)
		if _hud and is_instance_valid(_hud):
			_hud.show_toast("Sources connected! Meet %s at Barangay Plaza [E] to review the truth together." % GameStateManager.get_active_guide_name())
	elif scene_id == "CS_MQ04_04":
		GameStateManager.save_game(false, player)


func _refresh_story_beacons() -> void:
	var mq4_finale_ready := QuestManager.is_cs_mq04_04_eligible()
	if _plaza_beacon and is_instance_valid(_plaza_beacon):
		var show_sq24 := QuestManager.is_sq24_active() and QuestManager.has_all_sq24_sources() and not GameStateManager.has_played_cutscene("CS_MQ02_02")
		_plaza_beacon.visible = show_sq24 or mq4_finale_ready
	if _river_beacon and is_instance_valid(_river_beacon):
		_river_beacon.visible = QuestManager.is_cs_mq02_03_eligible()
	if _hall_beacon and is_instance_valid(_hall_beacon):
		_hall_beacon.visible = QuestManager.is_cs_mq05_01_eligible() or (not InventoryManager.evidence.has("ev_barangay_land_records"))

	if _npc_coord:
		var dario := _npc_coord.get_npc("dario_reyes")
		if dario:
			dario.set_quest_badge("!" if QuestManager.is_cs_mq04_01_eligible() else "", Color("#FFE27A"))
		var ramil := _npc_coord.get_npc("ramil_santos")
		if ramil:
			var ramil_need := QuestManager.is_sq41_active() and bool(GameStateManager.mq4_state.get("sq41_corn_planted", false)) and not bool(GameStateManager.mq4_state.get("account_ramil", false))
			ramil.set_quest_badge("!" if ramil_need else "", Color("#FFE27A"))
		var nico := _npc_coord.get_npc("nico_reyes")
		if nico:
			nico.set_quest_badge("!" if QuestManager.is_cs_mq04_02_eligible() else "", Color("#FFE27A"))
		var guide := _npc_coord.get_npc("guide_companion")
		if guide:
			guide.set_quest_badge("!" if (QuestManager.is_cs_mq04_03_eligible() or mq4_finale_ready) else "", Color("#FFE27A"))

	if _markers:
		_markers.clear_all()
		var cin_now := (_mq2_director != null and _mq2_director.is_playing()) or (_mq4_director != null and _mq4_director.is_playing())
		if not cin_now:
			var locked_exits: Array[Dictionary] = []
			if not WorldRouter.is_area_unlocked("map03_riverside"):
				locked_exits.append({"pos": Vector2(1580, 1185), "label": "Riverside Locked"})
			if not WorldRouter.is_area_unlocked("map04_newdawn"):
				locked_exits.append({"pos": Vector2(1690, 598), "label": "NewDawn Locked"})
			if not locked_exits.is_empty():
				_markers.set_locked_exit_indicators(locked_exits)

			if QuestManager.is_sq20_active():
				var prog20 := QuestManager.get_exploration_progress("2.0")
				var rem20: Array = prog20.get("remaining", []) as Array
				if not rem20.is_empty():
					var ppos20 := player.global_position if player else Vector2(902, 810)
					var nearest_cp: Dictionary = rem20[0] as Dictionary
					var best_d := 999999.0
					var hls20: Array[Dictionary] = []
					for cp_v: Variant in rem20:
						if cp_v is Dictionary:
							var cpd := cp_v as Dictionary
							var cpos := cpd["pos"] as Vector2
							hls20.append({"pos": cpos, "radius": 30.0, "label": str(cpd.get("label", "Explore"))})
							var d20 := ppos20.distance_to(cpos)
							if d20 < best_d:
								best_d = d20
								nearest_cp = cpd
					var npos20 := nearest_cp["pos"] as Vector2
					var nlbl20 := str(nearest_cp.get("label", "Explore Barangay"))
					_markers.set_destination_ring(true, npos20, nlbl20)
					_markers.set_object_highlights(hls20)
					_markers.set_offscreen_target(true, npos20, nlbl20)
			elif QuestManager.is_cs_mq04_01_eligible() and _npc_coord:
				var d_npc := _npc_coord.get_npc("dario_reyes")
				if d_npc and d_npc.is_present:
					_markers.set_destination_ring(true, d_npc.global_position, "Dario Reyes")
					_markers.set_offscreen_target(true, d_npc.global_position, "Dario Reyes")
			elif QuestManager.is_sq41_active() and bool(GameStateManager.mq4_state.get("sq41_corn_planted", false)) and not bool(GameStateManager.mq4_state.get("account_ramil", false)) and _npc_coord:
				var r_npc := _npc_coord.get_npc("ramil_santos")
				if r_npc and r_npc.is_present:
					_markers.set_destination_ring(true, r_npc.global_position, "Ramil Santos")
					_markers.set_offscreen_target(true, r_npc.global_position, "Ramil Santos")
			elif QuestManager.is_cs_mq04_02_eligible() and _npc_coord:
				var n_npc := _npc_coord.get_npc("nico_reyes")
				if n_npc and n_npc.is_present:
					_markers.set_destination_ring(true, n_npc.global_position, "Nico Reyes")
					_markers.set_offscreen_target(true, n_npc.global_position, "Nico Reyes")
			elif mq4_finale_ready:
				_markers.set_destination_ring(true, MQ4CutsceneDirector.ANCHOR_FINAL_MEETING, "Meet at Plaza")
				_markers.set_object_highlights([{"pos": MQ4CutsceneDirector.ANCHOR_FINAL_MEETING, "radius": 22.0}])
				_markers.set_offscreen_target(true, MQ4CutsceneDirector.ANCHOR_FINAL_MEETING, "Barangay Plaza")
			elif QuestManager.is_cs_mq05_01_eligible():
				_markers.set_destination_ring(true, Vector2(903, 434), "Barangay Hall (MQ5)")
				_markers.set_offscreen_target(true, Vector2(903, 434), "Barangay Hall")

	if _hud and is_instance_valid(_hud):
		_hud.refresh()


func _on_mq2_cutscene_finished(scene_id: String, _skipped: bool) -> void:
	_refresh_story_beacons()
	if AudioManager:
		AudioManager.sync_area_audio("map02_barangay", false)
	if scene_id == "CS_MQ02_01":
		GameStateManager.save_game(false, player)
		if _hud and is_instance_valid(_hud):
			if QuestManager.is_sq20_active():
				_hud.show_toast("Main Quest 2 Activated! Explore the Community Square and Marketplace (SQ 2.0).")
			else:
				_hud.show_toast("Main Quest 2 Activated! Return to the Family Farm to harvest 3 mature Pechay (SQ 2.1).")
	elif scene_id == "CS_MQ02_02":
		GameStateManager.save_game(false, player)
		if _hud and is_instance_valid(_hud):
			_hud.show_toast("Riverside Survey Lead logged! Head to the southeast riverside trail.")
	elif scene_id == "CS_MQ02_03":
		GameStateManager.save_game(false, player)
		if _hud and is_instance_valid(_hud):
			_hud.show_toast("Main Quest 2 Complete! Riverside & Forest is now unlocked.")


func _is_loading_active() -> bool:
	var lt := get_node_or_null("/root/LoadingTransition")
	return lt != null and lt.has_method("is_active") and bool(lt.call("is_active"))


func _process(delta: float) -> void:
	if _portal_cooldown > 0.0:
		_portal_cooldown -= delta
	if world_modulate:
		world_modulate.color = TimeManager.get_ambient_tint()

	var scm := get_node_or_null("/root/SleepCycleManager")
	var sleep_locked := scm != null and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked"))
	var cin_active := (_mq2_director != null and _mq2_director.is_playing()) or (_mq4_director != null and _mq4_director.is_playing()) or CinematicCoordinator.is_active()
	_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map02_barangay", player, _hud, _dialogue)

	# Smooth first-entry Village Welcome flow (Section 4):
	# Once LoadingTransition finishes, display brief non-blocking Location Banner,
	# then automatically start CS_MQ02_01 without any freeze or premature NPC pop-in.
	if not _welcome_triggered and _welcome_auto_timer >= 0.0 and QuestManager.is_mq2_welcome_pending() and not _is_loading_active() and not cin_active:
		if not _welcome_banner_shown:
			_welcome_banner_shown = true
			if WorldRouter.has_method("consume_pending_location_banner"):
				WorldRouter.consume_pending_location_banner()
			if _hud and _hud.has_method("show_location_entry_banner"):
				_hud.show_location_entry_banner("Barangay Village", "Where community takes root.")
		_welcome_auto_timer -= delta
		if _welcome_auto_timer <= 0.0:
			_welcome_triggered = true
			_welcome_auto_timer = -1.0
			if _mq2_director and _mq2_director.can_play_scene("CS_MQ02_01"):
				_mq2_director.request_scene("CS_MQ02_01", false)
				return

	# Auto-trigger CS_MQ02_03 when player approaches the SE riverside marker after SQ 2.4
	if not cin_active and not sleep_locked and player and _mq2_director and QuestManager.is_cs_mq02_03_eligible():
		if player.global_position.distance_to(Vector2(1524, 1136)) <= 72.0:
			_mq2_director.request_scene("CS_MQ02_03", false)
			return

	var blocked := cin_active or sleep_locked or (_dialogue != null and _dialogue.is_dialogue_active()) or (_hud != null and _hud.is_modal_open()) or TimeManager.is_paused()
	if _markers:
		_markers.visible = not (cin_active or sleep_locked or (_hud != null and _hud.is_modal_open()))
	if player:
		player.set_physics_process(not blocked)
		if blocked:
			player.velocity = Vector2.ZERO
		elif not _is_loading_active() and QuestManager.is_sq20_active():
			_check_sq20_exploration_checkpoints()
		if _npc_coord:
			_npc_coord.step_frame(delta, blocked)
		_update_proximity_prompts(delta)


func _check_sq20_exploration_checkpoints() -> void:
	if not player or not QuestManager.is_sq20_active():
		return
	var ppos := player.global_position
	for cp_v: Variant in QuestManager.get_exploration_checkpoints("2.0"):
		if not (cp_v is Dictionary):
			continue
		var cp := cp_v as Dictionary
		var cp_id := str(cp.get("id", ""))
		if QuestManager.is_exploration_checkpoint_done(cp_id):
			continue
		var cpos := cp["pos"] as Vector2
		var rad := float(cp.get("radius", 68.0))
		if ppos.distance_to(cpos) <= rad:
			var res := QuestManager.record_exploration_checkpoint(cp_id, "map02_barangay")
			if bool(res.get("accepted", false)):
				PamanaUITheme.play_sfx("confirm")
				PamanaVFXSpawner.spawn_floating_text(self, cpos + Vector2(0, -34), "Area Explored!", Color("#9ef08a"))
				GameStateManager.save_game(false, player)
				_refresh_story_beacons()
				if _hud and is_instance_valid(_hud):
					if bool(res.get("completed", false)):
						_hud.show_toast("SQ 2.0 Complete! Return to the Family Farm to harvest 3 mature Pechay (SQ 2.1).")
					else:
						_hud.show_toast("Explored %s (%d/%d) — visit the next Barangay area!" % [str(res.get("label", "Area")), int(res.get("done", 1)), int(res.get("total", 2))])
			break


func _update_proximity_prompts(delta: float) -> void:
	var ppos := player.global_position
	if door_label and door_area:
		var target_door := 1.0 if ppos.distance_to(door_area.global_position) <= 108.0 else 0.0
		door_label.modulate.a = move_toward(door_label.modulate.a, target_door, delta * 9.0)
	for pair: Array in [[west_label, west_exit], [east_label, east_exit], [se_label, se_exit]]:
		var lbl := pair[0] as Label
		var area := pair[1] as Area2D
		if lbl and area:
			var target_a := 1.0 if ppos.distance_to(area.global_position) <= 85.0 else 0.0
			lbl.modulate.a = move_toward(lbl.modulate.a, target_a, delta * 9.0)


func _unhandled_input(event: InputEvent) -> void:
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked")):
		return
	if (_mq2_director and _mq2_director.is_playing()) or (_mq4_director and _mq4_director.is_playing()) or CinematicCoordinator.is_active() or (_dialogue and _dialogue.is_dialogue_active()) or (_hud and _hud.is_modal_open()):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var coord := NpcSceneCoordinator.ensure_for_world(self, "map02_barangay", player, _hud, _dialogue)
		if coord and coord.handle_shortcut_key(event):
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
					player.cam.zoom = Vector2(0.28, 0.28) if _overview_zoom else Vector2.ONE
				_hud.show_toast("Overview Zoom: FULL MAP 02" if _overview_zoom else "Camera Zoom: Village Close-Up")
			KEY_E, KEY_SPACE:
				_handle_interact()


func _handle_interact() -> void:
	if not player:
		return
	var ppos := player.global_position

	# 1. Enter Barangay Hall Interior
	if ppos.distance_to(Vector2(903, 434)) <= INTERACT_RADIUS:
		WorldRouter.travel_to("map02_barangay_interior", "from_village")
		return

	# 2. Barangay Noticeboard (Torn Rally Poster Evidence + SQ 2.4 Meeting Reference)
	if ppos.distance_to(Vector2(1056, 412)) <= INTERACT_RADIUS:
		_inspect_noticeboard()
		return

	var coord := NpcSceneCoordinator.ensure_for_world(self, "map02_barangay", player, _hud, _dialogue)

	# 3. Mercado Market: Nestor (Priority 2: First personal follow-up -> Priority 4: Mercado Shop)
	if ppos.distance_to(Vector2(542, 814)) <= INTERACT_RADIUS:
		QuestManager.record_sq22_met_merchant("nestor")
		if QuestManager.is_cs_mq02_01_done() and not GameStateManager.has_done_npc_personal_followup("nestor_mercado"):
			var nestor_npc := coord.get_npc("nestor_mercado") if coord else null
			if nestor_npc and nestor_npc.is_present:
				coord.interact_with_npc(nestor_npc)
				return
		if coord:
			coord.notify_external_npc_talk("nestor_mercado")
		if _hud and _hud.has_method("open_mercado"):
			_hud.open_mercado("buy")
		else:
			_interact_nestor()
		return

	# 4. Mercado Market: Nelson (Priority 2: First personal follow-up -> Priority 4: Mercado Shop)
	if ppos.distance_to(Vector2(664, 814)) <= INTERACT_RADIUS:
		QuestManager.record_sq22_met_merchant("nelson")
		if QuestManager.is_cs_mq02_01_done() and not GameStateManager.has_done_npc_personal_followup("nelson_mercado"):
			var nelson_npc := coord.get_npc("nelson_mercado") if coord else null
			if nelson_npc and nelson_npc.is_present:
				coord.interact_with_npc(nelson_npc)
				return
		if coord:
			coord.notify_external_npc_talk("nelson_mercado")
		if _hud and _hud.has_method("open_mercado"):
			_hud.open_mercado("sell")
		else:
			_interact_nelson()
		return

	# 4.5 Canonical Villagers & Craftsmen (Priority 1/2/3/5 — including MQ4 Dario, Nico & Guide cutscenes!)
	if coord:
		var nearest_v := coord.find_nearest_interactable(58.0, ["nestor_mercado", "nelson_mercado", "mang_arturo"])
		if nearest_v != null:
			if nearest_v.npc_key == "dario_reyes" and QuestManager.is_cs_mq04_01_eligible() and _mq4_director and _mq4_director.can_play_scene("CS_MQ04_01"):
				_mq4_director.request_scene("CS_MQ04_01", false)
				return
			if nearest_v.npc_key == "nico_reyes" and QuestManager.is_cs_mq04_02_eligible() and _mq4_director and _mq4_director.can_play_scene("CS_MQ04_02"):
				_mq4_director.request_scene("CS_MQ04_02", false)
				return
			if nearest_v.npc_key == "guide_companion":
				if QuestManager.is_cs_mq04_03_eligible() and _mq4_director and _mq4_director.can_play_scene("CS_MQ04_03"):
					_mq4_director.request_scene("CS_MQ04_03", false)
					return
				if QuestManager.is_cs_mq04_04_eligible() and _mq4_director and _mq4_director.can_play_scene("CS_MQ04_04"):
					_mq4_director.request_scene("CS_MQ04_04", false)
					return
			coord.interact_with_npc(nearest_v)
			_refresh_story_beacons()
			if QuestManager.is_sq24_active() and QuestManager.has_all_sq24_sources() and not GameStateManager.has_played_cutscene("CS_MQ02_02") and _hud:
				_hud.show_toast("All 4 barangay accounts gathered! Head to Barangay Plaza [E] to compare notes.")
			return

	# 5. Pandayan Blacksmith Counter (Priority 1/2 for Mang Arturo first -> Priority 4: Pandayan Workshop)
	if ppos.distance_to(Vector2(1352, 684)) <= 116.0:
		QuestManager.record_sq23_met_craftsman("arturo")
		if QuestManager.is_cs_mq02_01_done() and not GameStateManager.has_done_npc_personal_followup("mang_arturo"):
			var arturo_npc := coord.get_npc("mang_arturo") if coord else null
			if arturo_npc and arturo_npc.is_present:
				coord.interact_with_npc(arturo_npc)
				return
		if coord:
			coord.notify_external_npc_talk("mang_arturo")
		if _hud and _hud.has_method("open_pandayan"):
			_hud.open_pandayan()
		else:
			_dialogue.start_dialogue([
				{"speaker": "Pandayan — Mang Arturo & Junjun", "text": "Sparks dance above the stone forge! Mang Arturo keeps seasoned timber and roofing patches ready for Elias's family toolshed (MQ2.3)."},
			])
		return

	# 5.5 SQ 2.4 Plaza Comparison -> CS_MQ02_02 ("Divided Voices") & MQ4 Finale -> CS_MQ04_04 ("The Truth Behind the Silence")
	if QuestManager.is_cs_mq04_04_eligible() and ppos.distance_to(MQ4CutsceneDirector.ANCHOR_FINAL_MEETING) <= 132.0:
		if _mq4_director and _mq4_director.can_play_scene("CS_MQ04_04"):
			_mq4_director.request_scene("CS_MQ04_04", false)
			return
	if QuestManager.is_sq24_active() and ppos.distance_to(Vector2(902, 748)) <= 125.0:
		if QuestManager.has_all_sq24_sources():
			QuestManager.commit_sq24_comparison()
			if _mq2_director and _mq2_director.can_play_scene("CS_MQ02_02"):
				_mq2_director.request_scene("CS_MQ02_02", false)
				return

	# 6. Five Village Residences & Central Gathering Plaza
	var landmarks: Array[Dictionary] = [
		{"pos": Vector2(285, 646), "r": 110.0, "who": "Aling Rosa's House (Landmark 1)", "text": "Aling Rosa, the retired barangay secretary, tends her flower pots and remembers every original deed filed in the hall."},
		{"pos": Vector2(468, 392), "r": 105.0, "who": "Lola Selya's House (Landmark 2)", "text": "Warm herbs dry beside Lola Selya's kitchen steps overlooking her neatly fenced family garden."},
		{"pos": Vector2(1305, 395), "r": 110.0, "who": "Reyes Family House (Landmark 3)", "text": "Dario and Nico Reyes keep quiet watch over the northeastern ridge near the NewDawn boundary path."},
		{"pos": Vector2(452, 1048), "r": 110.0, "who": "Santos Family House (Landmark 4)", "text": "Ramil and Cora's two fenced vegetable plots supply crisp pechay and kamatis for Nelson's market stall."},
		{"pos": Vector2(1198, 1048), "r": 110.0, "who": "Mang Tomas & Aling Belen's House (Landmark 5)", "text": "Long-time farmers who built the bamboo irrigation channels feeding the barangay's four southern palayan rice paddies."},
		{"pos": Vector2(900, 672), "r": 145.0, "who": "Gathering Space — Barangay Plaza (Landmark 9)", "text": "Neighbors gather beneath the broad narra shade tree at the center of Barangay Masigla to discuss land preservation."},
	]
	for lm: Dictionary in landmarks:
		if ppos.distance_to(lm["pos"] as Vector2) <= float(lm["r"]):
			_dialogue.start_dialogue([{"speaker": str(lm["who"]), "text": str(lm["text"])}])
			return


func _inspect_noticeboard() -> void:
	InventoryManager.log_evidence(
		"ev_rally_poster",
		"Torn Rally Poster",
		"Someone ripped down a \"RALLYA PARA SA LUPA!\" community notice outside Barangay Hall before Elias vanished."
	)
	if QuestManager.is_sq24_active():
		QuestManager.record_sq24_account("meeting_ref")
	if visual_props:
		visual_props.set_noticeboard_inspected(true)
	if _notice_beacon:
		_notice_beacon.visible = false
	_refresh_story_beacons()
	PamanaVFXSpawner.spawn_floating_text(self, Vector2(1056, 360), "Evidence Logged!", Color("#ffe27a"))
	_dialogue.start_dialogue([
		{"speaker": "Barangay Noticeboard", "text": "Pinned beneath official land circulars hangs half of a torn red banner reading \"RALLYA PARA SA LUPA!\" alongside a barangay meeting reference about the riverside survey."},
		{"speaker": "Clue", "text": "Someone tore this announcement down in a hurry — check inside Barangay Hall for the council table and public records ledger."},
	])


func _interact_nestor() -> void:
	if InventoryManager.pesos >= 20:
		InventoryManager.add_pesos(-20)
		InventoryManager.add_item("seed_pechay", 2)
		QuestManager.record_sq22_trade("buy")
		PamanaVFXSpawner.spawn_floating_text(self, Vector2(542, 738), "+2 Pechay Seeds (-₱20)", Color("#9ef08a"))
		_hud.show_toast("Bought 2 Pechay Seeds from Nestor for ₱20!")
	else:
		_dialogue.start_dialogue([
			{"speaker": "Nestor's Seeds & Supplies", "text": "\"Need fresh Pechay seeds for the farm? Bring ₱20 a pair and I'll pack them right up!\""},
		])


func _interact_nelson() -> void:
	var sold := 0
	var sold_pechay := false
	for prod_id: String in ["produce_pechay", "produce_tomato", "produce_eggplant", "produce_corn", "produce_rice"]:
		var qty := InventoryManager.get_item_count(prod_id)
		if qty > 0:
			InventoryManager.consume_item(prod_id, qty)
			sold += qty * 18
			if prod_id == "produce_pechay":
				sold_pechay = true
	if sold > 0:
		InventoryManager.add_pesos(sold)
		if sold_pechay:
			QuestManager.record_sq22_trade("sell_pechay")
		PamanaVFXSpawner.spawn_floating_text(self, Vector2(664, 738), "+₱%d Harvest Sold!" % sold, Color("#ffe27a"))
		_hud.show_toast("Sold farm produce to Nelson for ₱%d!" % sold)
	else:
		_dialogue.start_dialogue([
			{"speaker": "Nelson's Produce Stall", "text": "\"Bring any harvested Pechay, Kamatis, or Palay here anytime — Barangay Mercado always pays fair prices!\""},
		])


func _sleep_overnight() -> void:
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("begin_sleep_sequence"):
		scm.call("begin_sleep_sequence", false)
		return
	var grown := WorldRouter.advance_pending_plots_overnight(CropData.create_story_catalog())
	TimeManager.advance_to_morning()
	_hud.refresh()
	_hud.show_toast("Good morning, Day %d! %d watered crop(s) grew overnight back at the farm." % [TimeManager.current_day, grown])


func _on_west_exit_entered(body: Node) -> void:
	if _portal_cooldown > 0.0 or body != player:
		return
	_portal_cooldown = 1.2
	WorldRouter.travel_to("map01a_farm", "from_barangay")


func _on_east_exit_entered(body: Node) -> void:
	if _portal_cooldown > 0.0 or body != player:
		return
	_portal_cooldown = 1.2
	var gate := WorldRouter.can_access_area("map04_newdawn")
	if not bool(gate.get("allowed", false)):
		player.global_position.x -= 18.0
		WorldRouter.travel_blocked.emit("map04_newdawn", str(gate.get("reason", "I still need to finish helping around the barangay.")))
		return
	WorldRouter.travel_to("map04_newdawn", "from_barangay")


func _on_se_exit_entered(body: Node) -> void:
	if _portal_cooldown > 0.0 or body != player:
		return
	_portal_cooldown = 1.2
	if _mq2_director and QuestManager.is_cs_mq02_03_eligible():
		_mq2_director.request_scene("CS_MQ02_03", false)
		return
	var gate := WorldRouter.can_access_area("map03_riverside")
	if not bool(gate.get("allowed", false)):
		player.global_position -= Vector2(14.0, 14.0)
		WorldRouter.travel_blocked.emit("map03_riverside", str(gate.get("reason", "I still need to finish helping around the barangay.")))
		return
	WorldRouter.travel_to("map03_riverside", "from_village")
