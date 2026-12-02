@tool
extends Node2D
## PAMANA MAP 02: Barangay Hall Interior (576x384 px, Category 14 Full Layout)
## Connects cleanly back to MAP 02 Barangay Village (`map02_barangay`, spawn `"from_barangay_hall"`).

const TEX_HALL_FULL := preload("res://art/map02/14_barangay_interior/barangay_hall_interior_full.png")

@export_tool_button("Rebuild / Reset Layout from Code", "Reload") var _refresh_preview_action: Callable = _rebuild_from_editor

@onready var world_modulate: CanvasModulate = $WorldModulate
@onready var exit_area: Area2D = $ExitDoorArea
@onready var exit_hint: Label = $ExitDoorArea/ExitHint
@onready var player: MapExplorerPlayer = $MapExplorerPlayer
@onready var ui_layer: CanvasLayer = $UI

var _hud: Map01AHud
var _dialogue: PamanaDialogueBox
var _mq5_director: MQ5CutsceneDirector
var _mq6_director: MQ6CutsceneDirector
var _records_modal: MQ5RecordsReviewModal
var _readiness_modal: RescueReadinessModal
var _final_readiness_modal: FinalRescueReadinessModal
var _ending_director: EndingCutsceneDirector
var _objective_markers: ObjectiveMarkerLayer
var _desk_beacon: AnimatedSprite2D
var _council_beacon: AnimatedSprite2D
var _archives_beacon: AnimatedSprite2D
var _finale_beacon: AnimatedSprite2D
var _portal_cooldown: float = 0.50
var _hall_sunbeams: Array[Polygon2D] = []
var _hall_lamps: Array[Sprite2D] = []
var _last_lamp_alpha: float = -1.0
var _mq6_travel_pending: bool = false


func _ready() -> void:
	if not has_node("InteriorDepthProps"):
		_build_y_sorted_depth_occluders()
	elif not has_node("InteriorLightingAtmosphere"):
		_build_lighting_atmosphere()
	else:
		_bind_lighting_atmosphere()
	if Engine.is_editor_hint():
		return
	WorldRouter.current_area_id = "map02_barangay_interior"

	if player and player.cam:
		player.cam.limit_left = -60
		player.cam.limit_top = -40
		player.cam.limit_right = 636
		player.cam.limit_bottom = 424
		player.global_position = Vector2(288, 314)
		player.facing = "up"

	_hud = Map01AHud.new()
	_hud.setup(_sleep_disabled_notice)
	ui_layer.add_child(_hud)

	_dialogue = PamanaDialogueBox.new()
	ui_layer.add_child(_dialogue)

	_records_modal = MQ5RecordsReviewModal.new()
	_records_modal.sq51_completed.connect(_on_sq51_completed)
	_records_modal.sq52_verified.connect(_on_sq52_verified)
	_records_modal.sq53_submitted.connect(_on_sq53_submitted)
	ui_layer.add_child(_records_modal)

	_readiness_modal = RescueReadinessModal.new()
	_readiness_modal.return_to_village_requested.connect(_on_readiness_return_to_village)
	_readiness_modal.start_mq6_confirmed.connect(_on_readiness_start_mq6)
	ui_layer.add_child(_readiness_modal)

	_final_readiness_modal = FinalRescueReadinessModal.new()
	_final_readiness_modal.start_saving_elias_confirmed.connect(_on_start_saving_elias_confirmed)
	_final_readiness_modal.return_to_prepare_requested.connect(_on_final_readiness_return)
	add_child(_final_readiness_modal)

	_ending_director = EndingCutsceneDirector.new()
	_ending_director.name = "HallCanonicalEndingDirector"
	_ending_director.bind_hud(_hud)
	_ending_director.ending_cutscene_finished.connect(_on_hall_ending_finished)
	add_child(_ending_director)

	var coord := NpcSceneCoordinator.ensure_for_world(self, "map02_barangay_interior", player, _hud, _dialogue)

	_mq5_director = MQ5CutsceneDirector.new()
	add_child(_mq5_director)
	_mq5_director.bind_world(self, player, _hud, coord, _refresh_mq5_hall_state, _open_rescue_readiness)
	_mq5_director.cutscene_finished.connect(_on_mq5_cutscene_finished)

	_mq6_director = MQ6CutsceneDirector.new()
	add_child(_mq6_director)
	_mq6_director.bind_world(self, player, _hud, coord, _refresh_mq5_hall_state)
	_mq6_director.cutscene_finished.connect(_on_mq6_cutscene_finished)

	_objective_markers = ObjectiveMarkerLayer.new()
	_objective_markers.name = "HallObjectiveMarkers"
	add_child(_objective_markers)

	if not InventoryManager.evidence.has("ev_barangay_land_records"):
		_desk_beacon = PamanaVFXSpawner.create_world_beacon("inspect", Vector2(400, 96))
		add_child(_desk_beacon)

	if QuestManager.is_sq24_active() and not bool(GameStateManager.mq2_state.get("meeting_reference_inspected", false)):
		_council_beacon = PamanaVFXSpawner.create_world_beacon("inspect", Vector2(196, 186))
		add_child(_council_beacon)

	_archives_beacon = PamanaVFXSpawner.create_world_beacon("inspect", Vector2(210, 128))
	_archives_beacon.visible = false
	add_child(_archives_beacon)

	_finale_beacon = PamanaVFXSpawner.create_world_beacon("inspect", Vector2(292, 232))
	_finale_beacon.visible = false
	add_child(_finale_beacon)

	if QuestManager and not QuestManager.quest_updated.is_connected(_on_quest_updated_hall):
		QuestManager.quest_updated.connect(_on_quest_updated_hall)

	if exit_area:
		exit_area.body_entered.connect(_on_exit_entered)
	if exit_hint:
		exit_hint.modulate.a = 0.0

	_refresh_mq5_hall_state()

	if AudioManager:
		AudioManager.sync_area_audio("map02_barangay_interior", false)
	if QuestManager.is_cs_mq05_01_eligible():
		_hud.show_toast("Main Quest 5 — Speak with Kapitana Teresa inside Barangay Hall [E]")
	elif QuestManager.is_mq6_available_not_active():
		_hud.show_toast("Speak with Kapitana Teresa to review Rescue Readiness, or finish optional village preparations.")
	else:
		_hud.show_toast("Barangay Hall Interior | [E] Inspect Captain's Desk, Archives, Council Table or Exit")


func _exit_tree() -> void:
	if QuestManager and QuestManager.quest_updated.is_connected(_on_quest_updated_hall):
		QuestManager.quest_updated.disconnect(_on_quest_updated_hall)


func get_mq5_director() -> MQ5CutsceneDirector:
	return _mq5_director


func get_mq6_director() -> MQ6CutsceneDirector:
	return _mq6_director


func get_records_modal() -> MQ5RecordsReviewModal:
	return _records_modal


func get_readiness_modal() -> RescueReadinessModal:
	return _readiness_modal


func open_rescue_readiness() -> void:
	_open_rescue_readiness()


func _open_rescue_readiness() -> void:
	if _readiness_modal and is_instance_valid(_readiness_modal) and QuestManager.is_mq6_available_not_active():
		_readiness_modal.open_modal()


func open_final_rescue_readiness() -> bool:
	if _final_readiness_modal and is_instance_valid(_final_readiness_modal) and QuestManager.is_mq6_complete() and not GameStateManager.is_good_ending_finalized():
		_final_readiness_modal.open_modal()
		return true
	return false


func _on_final_readiness_return() -> void:
	_refresh_mq5_hall_state()
	if _hud:
		_hud.show_toast("Speak with Kapitana Teresa anytime to reopen Final Rescue Readiness.")


func _on_start_saving_elias_confirmed() -> void:
	var st := QuestManager.get_final_rescue_readiness_status()
	if not bool(st.get("can_start", false)):
		return
	if _ending_director and is_instance_valid(_ending_director):
		_ending_director.request_ending("good")


func _on_hall_ending_finished(_kind: String, _skipped: bool) -> void:
	GameStateManager.save_game(false, player)
	_refresh_mq5_hall_state()


func _on_quest_updated_hall(_sq_id: String) -> void:
	_refresh_mq5_hall_state()


func _refresh_mq5_hall_state() -> void:
	var coord := NpcSceneCoordinator.ensure_for_world(self, "map02_barangay_interior", player, _hud, _dialogue)
	if coord:
		for key_name: String in ["kapitana_teresa", "hall_custodian_rosa", "hall_guide_companion"]:
			var npc := coord.get_npc(key_name)
			if npc and is_instance_valid(npc):
				npc.evaluate_timeline_at(TimeManager.current_minutes, true)
	if _archives_beacon and is_instance_valid(_archives_beacon):
		var show_arch := QuestManager.is_sq51_active() or (QuestManager.is_sq52_active() and not bool(GameStateManager.mq5_state.get("sq52_records_verified", false)))
		_archives_beacon.visible = show_arch
	if _finale_beacon and is_instance_valid(_finale_beacon):
		_finale_beacon.visible = QuestManager.is_cs_mq05_03_eligible()
	if _objective_markers and is_instance_valid(_objective_markers):
		_objective_markers.clear_all()
		if not ((_mq5_director and _mq5_director.is_playing()) or (_mq6_director and _mq6_director.is_playing())):
			if QuestManager.is_cs_mq05_01_eligible():
				var kap := coord.get_npc("kapitana_teresa") if coord else null
				var kpos := kap.global_position if (kap and kap.is_present) else Vector2(400, 206)
				_objective_markers.set_destination_ring(true, kpos, "Kapitana Teresa")
				_objective_markers.set_object_highlights([{"pos": kpos, "radius": 20.0}])
			elif QuestManager.is_sq51_active():
				_objective_markers.set_destination_ring(true, Vector2(210, 146), "Archives (SQ 5.1)")
				_objective_markers.set_object_highlights([{"pos": Vector2(210, 146), "radius": 24.0}])
			elif QuestManager.is_sq52_active() and not bool(GameStateManager.mq5_state.get("sq52_records_verified", false)):
				_objective_markers.set_destination_ring(true, Vector2(210, 146), "Public Records (SQ 5.2)")
				_objective_markers.set_object_highlights([{"pos": Vector2(210, 146), "radius": 24.0}])
			elif QuestManager.is_cs_mq05_02_eligible():
				var rosa := coord.get_npc("hall_custodian_rosa") if coord else null
				var rpos := rosa.global_position if (rosa and rosa.is_present) else Vector2(288, 154)
				_objective_markers.set_destination_ring(true, rpos, "Aling Rosa (Custodian)")
				_objective_markers.set_object_highlights([{"pos": rpos, "radius": 20.0}])
			elif QuestManager.is_sq53_active():
				var kap2 := coord.get_npc("kapitana_teresa") if coord else null
				var kpos2 := kap2.global_position if (kap2 and kap2.is_present) else Vector2(400, 206)
				_objective_markers.set_destination_ring(true, kpos2, "Submit Report — Kapitana")
				_objective_markers.set_object_highlights([{"pos": kpos2, "radius": 20.0}])
			elif QuestManager.is_cs_mq05_03_eligible():
				_objective_markers.set_destination_ring(true, Vector2(292, 232), "Hall Gathering (MQ5)")
				_objective_markers.set_object_highlights([{"pos": Vector2(292, 232), "radius": 24.0}])
			elif QuestManager.is_mq6_available_not_active():
				var kap3 := coord.get_npc("kapitana_teresa") if coord else null
				var kpos3 := kap3.global_position if (kap3 and kap3.is_present) else Vector2(400, 206)
				_objective_markers.set_destination_ring(true, kpos3, "Rescue Readiness")
				_objective_markers.set_object_highlights([{"pos": kpos3, "radius": 20.0}])
			elif QuestManager.is_mq6_complete() and not GameStateManager.is_good_ending_finalized():
				var kap4 := coord.get_npc("kapitana_teresa") if coord else null
				var kpos4 := kap4.global_position if (kap4 and kap4.is_present) else Vector2(400, 206)
				_objective_markers.set_destination_ring(true, kpos4, "Final Rescue Readiness")
				_objective_markers.set_object_highlights([{"pos": kpos4, "radius": 20.0}])
	if _hud and is_instance_valid(_hud):
		_hud.refresh()


func _on_sq51_completed() -> void:
	_refresh_mq5_hall_state()
	if _hud:
		_hud.show_toast("SQ 5.1 Complete! Land correspondence link recorded. Check the Archives for Delivery Records (SQ 5.2).")


func _on_sq52_verified() -> void:
	_refresh_mq5_hall_state()
	if _hud:
		_hud.show_toast("Records verified! Speak with Aling Rosa beside the archives to discuss the probable location.")


func _on_sq53_submitted() -> void:
	_refresh_mq5_hall_state()
	if _dialogue:
		_dialogue.start_dialogue([
			{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "determined", "text": "Your evidence dossier is clear, verified, and properly logged. I am notifying the municipal authorities right away."},
			{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "serious", "text": "Step into the center of the hall with Aling Rosa and your companion so we can confirm our lawful plan together."},
		])
	if _hud:
		_hud.show_toast("SQ 5.3 Complete! Gather at the Barangay Hall center marker [E] for the official briefing.")


func _on_mq5_cutscene_finished(scene_id: String, _skipped: bool) -> void:
	_refresh_mq5_hall_state()
	match scene_id:
		"CS_MQ05_01":
			if _hud:
				_hud.show_toast("SQ 5.1 Active — Review the certified land correspondence at the Barangay Archives [E].")
		"CS_MQ05_02":
			if _hud:
				_hud.show_toast("SQ 5.2 Complete! Submit the verified evidence package to Kapitana Teresa [E].")


func _on_readiness_return_to_village() -> void:
	_refresh_mq5_hall_state()
	if _hud:
		_hud.show_toast("MQ 6 remains available. Return to Kapitana Teresa anytime to reopen Rescue Readiness.")


func _on_readiness_start_mq6() -> void:
	if _mq6_travel_pending or QuestManager.is_mq6_active():
		return
	var started_ok := QuestManager.start_mq6_mission(player)
	if not started_ok:
		if _readiness_modal and is_instance_valid(_readiness_modal) and _readiness_modal.has_method("show_checkpoint_error"):
			_readiness_modal.call("show_checkpoint_error", "Could not save the protected MQ6 checkpoint. MQ6 was NOT started — please try again.")
		if _hud:
			_hud.show_toast("Protected checkpoint save failed — MQ6 remains available and inactive.")
		return
	_mq6_travel_pending = true
	if _readiness_modal and is_instance_valid(_readiness_modal):
		_readiness_modal.close_modal()
	_refresh_mq5_hall_state()
	if _mq6_director and _mq6_director.can_play_scene("CS_MQ06_01"):
		_mq6_director.request_scene("CS_MQ06_01", false)
	else:
		QuestManager.commit_cs_mq06_01()
		WorldRouter.travel_to("map04_newdawn", "mq6_official_entry")


func _on_mq6_cutscene_finished(scene_id: String, _skipped: bool, _res: Dictionary = {}) -> void:
	if scene_id == "CS_MQ06_01":
		_mq6_travel_pending = false
		WorldRouter.travel_to("map04_newdawn", "mq6_official_entry")


func _rebuild_from_editor() -> void:
	_build_y_sorted_depth_occluders()
	if Engine.is_editor_hint() and get_tree() and get_tree().edited_scene_root:
		var root_owner := get_tree().edited_scene_root
		for folder_name: String in ["InteriorDepthProps", "InteriorLightingAtmosphere"]:
			var folder := get_node_or_null(folder_name)
			if folder:
				folder.owner = root_owner
				for ch: Node in folder.get_children():
					ch.owner = root_owner


func _build_y_sorted_depth_occluders() -> void:
	## Creates pixel-aligned 2.5D Y-sorted foreground slabs from InteriorBase so the
	## player cleanly passes behind table tops, reception counters, and bench rails.
	for ch: Node in get_children():
		if ch.name == "InteriorDepthProps":
			remove_child(ch)
			ch.queue_free()
	var depth_root := Node2D.new()
	depth_root.name = "InteriorDepthProps"
	depth_root.y_sort_enabled = true
	add_child(depth_root)

	var slabs: Array[Dictionary] = [
		{"name": "CaptainDeskSlab",      "rect": Rect2(352, 132, 96, 38),  "baseline_y": 170.0},
		{"name": "MeetingTableSlab",     "rect": Rect2(115, 190, 118, 22), "baseline_y": 212.0},
		{"name": "ReceptionCounterSlab", "rect": Rect2(84, 272, 134, 34),  "baseline_y": 306.0},
		{"name": "Bench1SeatSlab",       "rect": Rect2(354, 232, 98, 28),  "baseline_y": 260.0},
		{"name": "Bench2SeatSlab",       "rect": Rect2(354, 284, 96, 24),  "baseline_y": 308.0},
	]
	for spec: Dictionary in slabs:
		var r: Rect2 = spec["rect"] as Rect2
		var baseline_y := float(spec["baseline_y"])
		var sp := Sprite2D.new()
		sp.name = str(spec["name"])
		sp.texture = TEX_HALL_FULL
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.region_enabled = true
		sp.region_rect = r
		sp.position = Vector2(r.position.x + r.size.x * 0.5, baseline_y)
		sp.offset = Vector2(0.0, -(baseline_y - (r.position.y + r.size.y * 0.5)))
		depth_root.add_child(sp)
	_build_lighting_atmosphere()


func _make_hall_lamp_tex() -> ImageTexture:
	var sz := 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * 0.65
			img.set_pixel(x, y, Color(1.0, 0.87, 0.54, a))
	return ImageTexture.create_from_image(img)


func _build_lighting_atmosphere() -> void:
	for ch: Node in get_children():
		if ch.name == "InteriorLightingAtmosphere":
			remove_child(ch)
			ch.queue_free()
	_hall_sunbeams.clear()
	_hall_lamps.clear()
	_last_lamp_alpha = -1.0

	var root_atmo := Node2D.new()
	root_atmo.name = "InteriorLightingAtmosphere"
	add_child(root_atmo)

	var sun_mat := CanvasItemMaterial.new()
	sun_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var win_x_starts: Array[float] = [152.0, 218.0, 266.0]
	for i in range(win_x_starts.size()):
		var wx := win_x_starts[i]
		var poly := Polygon2D.new()
		poly.name = "HallSunbeam_%d" % i
		poly.z_index = 15
		poly.material = sun_mat
		poly.polygon = PackedVector2Array([
			Vector2(wx, 56.0), Vector2(wx + 24.0, 56.0),
			Vector2(wx + 52.0, 146.0), Vector2(wx + 12.0, 146.0),
		])
		poly.color = Color(1.0, 0.94, 0.72, 0.11)
		root_atmo.add_child(poly)
		_hall_sunbeams.append(poly)

	var lamp_mat := CanvasItemMaterial.new()
	lamp_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lamp_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var lamp_tex := _make_hall_lamp_tex()
	var lamp_pts: Array[Vector2] = [Vector2(400, 138), Vector2(176, 178), Vector2(150, 266)]
	for j in range(lamp_pts.size()):
		var sp := Sprite2D.new()
		sp.name = "HallLampPool_%d" % j
		sp.z_index = 16
		sp.material = lamp_mat
		sp.texture = lamp_tex
		sp.position = lamp_pts[j]
		sp.scale = Vector2(2.0, 2.0)
		sp.modulate = Color(1.0, 0.85, 0.50, 0.0)
		sp.visible = false
		root_atmo.add_child(sp)
		_hall_lamps.append(sp)
	_update_hall_atmosphere()


func _bind_lighting_atmosphere() -> void:
	_hall_sunbeams.clear()
	_hall_lamps.clear()
	_last_lamp_alpha = -1.0
	var root_atmo := get_node_or_null("InteriorLightingAtmosphere")
	if root_atmo == null:
		return
	for ch: Node in root_atmo.get_children():
		if ch is Polygon2D:
			_hall_sunbeams.append(ch as Polygon2D)
		elif ch is Sprite2D:
			_hall_lamps.append(ch as Sprite2D)
	_update_hall_atmosphere()


func _update_hall_atmosphere() -> void:
	var lamp_int := TimeManager.get_lamp_intensity() if TimeManager else 0.0
	var target_lamp_a := 0.14 + lamp_int * 0.42
	if absf(target_lamp_a - _last_lamp_alpha) < 0.015:
		return
	_last_lamp_alpha = target_lamp_a
	var beam_a := clampf(1.0 - lamp_int * 1.1, 0.0, 1.0) * 0.11
	for b: Polygon2D in _hall_sunbeams:
		if is_instance_valid(b):
			b.color.a = beam_a
			b.visible = beam_a > 0.008
	for l: Sprite2D in _hall_lamps:
		if is_instance_valid(l):
			l.modulate.a = target_lamp_a
			l.visible = target_lamp_a > 0.02


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if _portal_cooldown > 0.0:
		_portal_cooldown -= delta
	if world_modulate:
		world_modulate.color = TimeManager.get_ambient_tint()
	_update_hall_atmosphere()
	var scm := get_node_or_null("/root/SleepCycleManager")
	var sleep_locked := scm != null and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked"))
	var coord := NpcSceneCoordinator.ensure_for_world(self, "map02_barangay_interior", player, _hud, _dialogue)
	var modal_busy := (_records_modal != null and _records_modal.visible) or (_readiness_modal != null and _readiness_modal.visible) or (_final_readiness_modal != null and _final_readiness_modal.is_open())
	var cin_busy := (_mq5_director != null and _mq5_director.is_playing()) or (_mq6_director != null and _mq6_director.is_playing()) or (_ending_director != null and _ending_director.is_playing()) or CinematicCoordinator.is_active()
	var blocked := sleep_locked or cin_busy or modal_busy or (_dialogue != null and _dialogue.is_dialogue_active()) or (_hud != null and _hud.is_modal_open()) or TimeManager.is_paused()
	if player:
		player.set_physics_process(not blocked)
		if blocked:
			player.velocity = Vector2.ZERO
		if coord:
			coord.step_frame(delta, blocked)
		if exit_hint and exit_area:
			var target_a := 1.0 if player.global_position.distance_to(exit_area.global_position) <= 32.0 else 0.0
			exit_hint.modulate.a = move_toward(exit_hint.modulate.a, target_a, delta * 9.0)


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked")):
		return
	if (_mq5_director and _mq5_director.is_playing()) or (_mq6_director and _mq6_director.is_playing()) or (_ending_director and _ending_director.is_playing()) or CinematicCoordinator.is_active():
		return
	if (_records_modal and _records_modal.visible) or (_readiness_modal and _readiness_modal.visible) or (_final_readiness_modal and _final_readiness_modal.is_open()):
		return
	if (_dialogue and _dialogue.is_dialogue_active()) or (_hud and _hud.is_modal_open()):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var coord := NpcSceneCoordinator.ensure_for_world(self, "map02_barangay_interior", player, _hud, _dialogue)
		if coord and coord.handle_shortcut_key(event):
			return
		if event.keycode in [KEY_E, KEY_SPACE]:
			_handle_interact()


func _handle_interact() -> void:
	if not player:
		return
	var ppos := player.global_position
	# 1. Exit Door -> Back to MAP 02 Village
	if ppos.distance_to(Vector2(288, 352)) <= 50.0:
		if not _mq6_travel_pending:
			WorldRouter.travel_to("map02_barangay", "from_barangay_hall")
		return

	# 1.5 MQ5 Center Finale Gathering (CS_MQ05_03)
	if QuestManager.is_cs_mq05_03_eligible() and ppos.distance_to(Vector2(292, 232)) <= 78.0:
		if _mq5_director and _mq5_director.can_play_scene("CS_MQ05_03"):
			_mq5_director.request_scene("CS_MQ05_03", false)
			return

	# 2. Priority MQ5 / MQ6-Ready NPC Interactions (strictly ahead of static furniture!)
	var coord := NpcSceneCoordinator.ensure_for_world(self, "map02_barangay_interior", player, _hud, _dialogue)
	if coord:
		var nearest_npc := coord.find_nearest_interactable(64.0)
		if nearest_npc != null:
			match nearest_npc.npc_key:
				"kapitana_teresa":
					if QuestManager.is_cs_mq05_01_eligible() and _mq5_director and _mq5_director.can_play_scene("CS_MQ05_01"):
						_mq5_director.request_scene("CS_MQ05_01", false)
						return
					if QuestManager.is_sq53_active() and _records_modal:
						_records_modal.open_mode("sq53")
						return
					if QuestManager.is_cs_mq05_03_eligible() and _mq5_director and _mq5_director.can_play_scene("CS_MQ05_03"):
						_mq5_director.request_scene("CS_MQ05_03", false)
						return
					if QuestManager.is_mq6_complete() and not GameStateManager.is_good_ending_finalized():
						open_final_rescue_readiness()
						return
					if QuestManager.is_mq6_available_not_active():
						if QuestManager.get_optional_state("SQ5") in ["available", "active"]:
							var cb_sq5_hall := func():
								QuestManager.activate_optional_quest("SQ5")
								QuestManager.complete_optional_quest("SQ5")
								GameStateManager.mq5_state["sq5_protection_confirmed"] = true
								_refresh_mq5_hall_state()
							_dialogue.start_dialogue([
								{
									"speaker": "Kapitana Teresa",
									"char_id": "PAM-KAPITANA-TERESA",
									"emotion": "serious",
									"text": "The responding authorities are standing by whenever you're ready. Would you like to review Rescue Readiness, or finalize extra witness protection arrangements first?",
									"choices": [
										{
											"id": "open_readiness",
											"label": "Open Rescue Readiness Panel",
											"callback": func(): _open_rescue_readiness(),
										},
										{
											"id": "sq5_confirm_hall",
											"label": "Confirm witness protection & official backup (Optional: SQ5)",
											"callback": cb_sq5_hall,
											"follow_up": [
												{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "relieved", "text": "Confirmed. Additional barangay officers and witness safeguards are logged with the municipal response desk."},
											],
										},
										{
											"id": "kap_later",
											"label": "Not right now",
										},
									],
								},
							])
						else:
							_open_rescue_readiness()
						return
				"hall_custodian_rosa":
					if QuestManager.is_cs_mq05_02_eligible() and _mq5_director and _mq5_director.can_play_scene("CS_MQ05_02"):
						_mq5_director.request_scene("CS_MQ05_02", false)
						return
					if QuestManager.is_sq52_active():
						_dialogue.start_dialogue([
							{"speaker": "Aling Rosa", "char_id": "PAM-ALING-ROSA", "emotion": "concerned", "text": "We need to verify both authorized public records at the Barangay Archives first before we draw any conclusion. Inspect the delivery and annex filings right beside me."},
						])
						return
			coord.interact_with_npc(nearest_npc)
			return

	# 3. Public Records Archives (SQ 5.1 & SQ 5.2 interactive document verification!)
	if ppos.distance_to(Vector2(210, 146)) <= 96.0:
		if QuestManager.is_sq51_active() and _records_modal:
			_records_modal.open_mode("sq51")
			return
		if QuestManager.is_sq52_active() and not bool(GameStateManager.mq5_state.get("sq52_records_verified", false)) and _records_modal:
			_records_modal.open_mode("sq52")
			return
		if QuestManager.is_cs_mq05_02_eligible():
			_dialogue.start_dialogue([
				{"speaker": "Barangay Public Archives", "text": "Both authorized records are verified. Speak with Aling Rosa beside the archive counter to review the probable location."},
			])
			return
		_dialogue.start_dialogue([
			{"speaker": "Barangay Public Archives", "text": "Bound land ledgers from 1968 onward sit beside stamped deed folders — Elias checked out the river-boundary plat map three nights ago."},
		])
		return

	# 4. Barangay Captain's Desk (Land Survey Records)
	if ppos.distance_to(Vector2(400, 186)) <= 68.0:
		_inspect_captain_desk()
		return

	# 5. Meeting Table (SQ 2.4 Barangay Meeting Reference)
	if ppos.distance_to(Vector2(196, 224)) <= 76.0:
		if QuestManager.is_sq24_active():
			var added_ref := QuestManager.record_sq24_account("meeting_ref")
			if _council_beacon and is_instance_valid(_council_beacon):
				_council_beacon.visible = false
			if added_ref:
				PamanaVFXSpawner.spawn_floating_text(self, Vector2(196, 200), "Meeting Reference Noted!", Color("#ffe27a"))
				if QuestManager.has_all_sq24_sources() and _hud:
					_hud.show_toast("All 4 barangay accounts gathered! Head outside to Barangay Plaza [E] to compare notes.")
		_dialogue.start_dialogue([
			{"speaker": "Barangay Council Table", "text": "Council meeting minutes show residents split over NewDawn's proposed perimeter survey near the riverside rice paddies."},
		])
		return
	# 6. Reception Counter
	if ppos.distance_to(Vector2(186, 286)) <= 68.0:
		_dialogue.start_dialogue([
			{"speaker": "Barangay Reception", "text": "Village Directory: Aling Rosa's house stands just inside the western gate, Mercado Market is south of the plaza, and Pandayan is east."},
		])


func _inspect_captain_desk() -> void:
	InventoryManager.log_evidence(
		"ev_barangay_land_records",
		"Barangay Boundary Blueprint",
		"Captain's desk holds a stamped barangay plat showing NewDawn's stake markers shifted west into ancestral farmland."
	)
	if _desk_beacon:
		_desk_beacon.visible = false
	PamanaVFXSpawner.spawn_floating_text(self, Vector2(400, 118), "Evidence Logged!", Color("#ffe27a"))
	_dialogue.start_dialogue([
		{"speaker": "Barangay Captain's Desk", "text": "Under the seal sits a blue-inked boundary blueprint beside Elias's handwritten margin note."},
		{"speaker": "Land Survey Note", "text": "\"The riverside bamboo marker was moved forty meters west on NewDawn's revised filing — the original barangay deed proves it.\""},
	])


func _sleep_disabled_notice() -> void:
	_hud.show_toast("Return to Elias's Farmhouse on MAP 01A to sleep until morning.")


func _on_exit_entered(body: Node) -> void:
	if _portal_cooldown > 0.0 or body != player:
		return
	WorldRouter.travel_to("map02_barangay", "from_barangay_hall")
