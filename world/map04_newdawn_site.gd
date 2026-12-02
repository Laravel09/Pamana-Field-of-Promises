extends Node2D
## PAMANA MAP 04: NewDawn Development Site Controller (1920x1440)
## Main Quest 4 permitted public investigations (SQ 4.1 Public Development Noticeboard,
## SQ 4.3 Independent Vehicle Log in public service lot, optional Ramon limited note, CS_MQ04_03)
## while strictly keeping the Restricted Annex locked until authorized MQ6 entry.

const ART_PUBLIC_NOTICE := "res://art/map04/11_signage/doc_public_notice.png"
const ART_VEHICLE_LOG := "res://art/map04/11_signage/doc_supplier_vehicle.png"

@onready var world_modulate: CanvasModulate = $WorldModulate
@onready var player: MapExplorerPlayer = $MapExplorerPlayer
@onready var visual_props: Map04VisualProps = $VisualProps
@onready var ui_layer: CanvasLayer = $UI
@onready var west_exit: Area2D = $WestExitArea
@onready var west_label: Label = $WestExitArea/WestLabel
@onready var south_exit: Area2D = $SouthExitArea
@onready var south_label: Label = $SouthExitArea/SouthLabel
@onready var east_exit: Area2D = $EastExitArea
@onready var east_label: Label = $EastExitArea/EastLabel

var _hud: Map01AHud
var _dialogue: PamanaDialogueBox
var _npc_coord: NpcSceneCoordinator
var _mq4_director: MQ4CutsceneDirector
var _mq6_director: MQ6CutsceneDirector
var _mq6_choice_modal: MQ6FinalChoiceModal
var _final_readiness_modal: FinalRescueReadinessModal
var _ending_director: EndingCutsceneDirector
var _markers: ObjectiveMarkerLayer
var _notice_beacon: AnimatedSprite2D
var _vehicle_beacon: AnimatedSprite2D
var _mq6_beacon: AnimatedSprite2D
var _prompt_label: Label
var _overview_zoom: bool = false
var _portal_cooldown: float = 0.55
var _open_choice_after_dialogue: bool = false

const MQ6_OFFICIAL_POS := Vector2(364, 742)
const MQ6_OFFICES_POS := Vector2(926, 628)
const MQ6_ANNEX_POS := Vector2(1438, 412)
const MQ6_CONFRONT_POS := Vector2(986, 540)

const HOTSPOTS: Array[Dictionary] = [
	{"id": "noticeboard", "pos": Vector2(1208, 838), "r": 96.0,  "hint": "[E] Inspect Public Development Noticeboard"},
	{"id": "info_board",  "pos": Vector2(768, 798),  "r": 94.0,  "hint": "[E] Inspect Construction Information Board"},
	{"id": "annex",       "pos": Vector2(1438, 412), "r": 124.0, "hint": "[E] Check Restricted Annex Perimeter"},
	{"id": "office",      "pos": Vector2(575, 706),  "r": 84.0,  "hint": "[E] Speak with NewDawn Site Manager"},
	{"id": "guard",       "pos": Vector2(1078, 774), "r": 98.0,  "hint": "[E] Check Main Gate & Guard Booth"},
	{"id": "engineer",    "pos": Vector2(985, 560),  "r": 112.0, "hint": "[E] Talk to Ramon Villareal (Site Foreman)"},
	{"id": "storage",     "pos": Vector2(490, 444),  "r": 114.0, "hint": "[E] Inspect Materials Storage Shed"},
	{"id": "parking",     "pos": Vector2(1290, 714), "r": 130.0, "hint": "[E] Inspect Public Delivery Lot & Vehicle Log"},
	{"id": "signpost",    "pos": Vector2(842, 922),  "r": 80.0,  "hint": "[E] Read Directional Signpost"},
]


func _ready() -> void:
	WorldRouter.current_area_id = "map04_newdawn"
	_apply_spawn()

	if player and player.cam:
		player.cam.limit_left = 12
		player.cam.limit_top = 12
		player.cam.limit_right = 1908
		player.cam.limit_bottom = 1428

	_hud = Map01AHud.new()
	_hud.setup(_sleep_overnight)
	ui_layer.add_child(_hud)

	_dialogue = PamanaDialogueBox.new()
	_dialogue.dialogue_finished.connect(_on_site_dialogue_finished)
	ui_layer.add_child(_dialogue)

	_mq6_choice_modal = MQ6FinalChoiceModal.new()
	_mq6_choice_modal.choice_confirmed.connect(_on_mq6_choice_confirmed)
	_mq6_choice_modal.choice_cancelled.connect(_on_mq6_choice_cancelled)
	ui_layer.add_child(_mq6_choice_modal)

	_final_readiness_modal = FinalRescueReadinessModal.new()
	_final_readiness_modal.start_saving_elias_confirmed.connect(_on_start_saving_elias_confirmed)
	_final_readiness_modal.return_to_prepare_requested.connect(_on_final_readiness_return)
	add_child(_final_readiness_modal)

	_ending_director = EndingCutsceneDirector.new()
	_ending_director.name = "CanonicalEndingDirector"
	_ending_director.bind_hud(_hud)
	_ending_director.ending_cutscene_finished.connect(_on_canonical_ending_finished)
	add_child(_ending_director)

	_markers = ObjectiveMarkerLayer.new()
	_markers.name = "NewDawnObjectiveMarkers"
	add_child(_markers)

	_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map04_newdawn", player, _hud, _dialogue)
	_mq4_director = MQ4CutsceneDirector.new()
	_mq4_director.name = "MQ4CutsceneDirector"
	add_child(_mq4_director)
	_mq4_director.bind_world(self, player, _hud, _npc_coord, _refresh_mq4_site_state)
	_mq4_director.cutscene_finished.connect(_on_mq4_cutscene_finished)

	_mq6_director = MQ6CutsceneDirector.new()
	_mq6_director.name = "MQ6CutsceneDirector"
	add_child(_mq6_director)
	_mq6_director.bind_world(self, player, _hud, _npc_coord, _refresh_mq4_site_state)
	_mq6_director.cutscene_finished.connect(_on_mq6_cutscene_finished)

	_notice_beacon = PamanaVFXSpawner.create_world_beacon("inspect", Vector2(1208, 782))
	_notice_beacon.visible = false
	add_child(_notice_beacon)

	_vehicle_beacon = PamanaVFXSpawner.create_world_beacon("inspect", Vector2(1290, 658))
	_vehicle_beacon.visible = false
	add_child(_vehicle_beacon)

	_mq6_beacon = PamanaVFXSpawner.create_world_beacon("inspect", MQ6_OFFICIAL_POS + Vector2(0, -48))
	_mq6_beacon.visible = false
	add_child(_mq6_beacon)

	_prompt_label = Label.new()
	_prompt_label.name = "InteractPrompt"
	_prompt_label.z_index = 90
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 11)
	_prompt_label.add_theme_color_override("font_color", Color("#fff2b2"))
	_prompt_label.add_theme_color_override("font_outline_color", Color("#122016"))
	_prompt_label.add_theme_constant_override("outline_size", 3)
	_prompt_label.modulate.a = 0.0
	add_child(_prompt_label)
	PamanaUITheme.attach_prompt_decor_to_label(_prompt_label)

	for lbl: Label in [west_label, south_label, east_label]:
		if lbl:
			lbl.modulate.a = 0.0
	if west_exit:
		west_exit.body_entered.connect(_on_west_exit_entered)
	if south_exit:
		south_exit.body_entered.connect(_on_south_exit_entered)
	if east_exit:
		east_exit.body_entered.connect(_on_east_exit_entered)

	QuestManager.quest_updated.connect(_on_quest_updated)
	if _hud and _hud.has_signal("journal_comparison_completed"):
		_hud.journal_comparison_completed.connect(_on_journal_comparison_completed)

	if AudioManager:
		AudioManager.sync_area_audio("map04_newdawn", false)
		AudioManager.attach_landmark_ambience(self, "machinery", Vector2(1020, 620), 380.0, -12.5)
	_refresh_mq4_site_state()
	_hud.show_toast("NewDawn Development Site (Public Approach) | [E] Investigate | [J] Journal | [Z] Full-Map View")


func _exit_tree() -> void:
	if QuestManager.quest_updated.is_connected(_on_quest_updated):
		QuestManager.quest_updated.disconnect(_on_quest_updated)


func get_mq4_director() -> MQ4CutsceneDirector:
	return _mq4_director


func get_mq6_director() -> MQ6CutsceneDirector:
	return _mq6_director


func get_mq6_choice_modal() -> MQ6FinalChoiceModal:
	return _mq6_choice_modal


func get_final_readiness_modal() -> FinalRescueReadinessModal:
	return _final_readiness_modal


func get_ending_director() -> EndingCutsceneDirector:
	return _ending_director


func open_final_rescue_readiness() -> bool:
	if not _final_readiness_modal or not is_instance_valid(_final_readiness_modal):
		return false
	if GameStateManager.is_good_ending_finalized():
		return false
	_final_readiness_modal.open_modal()
	return true


func _apply_spawn() -> void:
	if not player:
		return
	var tag := WorldRouter.pending_spawn_tag
	if tag == "mq6_official_entry":
		player.global_position = Vector2(268, 766)
		player.facing = "right"
	elif tag == "from_riverside":
		player.global_position = Vector2(812, 1316)
		player.facing = "up"
	elif tag == "from_east":
		player.global_position = Vector2(1795, 712)
		player.facing = "left"
	else:
		player.global_position = Vector2(140, 772)
		player.facing = "right"
	WorldRouter.pending_spawn_tag = "default"


func _on_quest_updated(_id: String) -> void:
	_refresh_mq4_site_state()


func _on_journal_comparison_completed(comparison_id: String) -> void:
	if comparison_id == "sq43_corroboration_compare":
		_refresh_mq4_site_state()
		if _mq4_director and _mq4_director.can_play_scene("CS_MQ04_03"):
			_mq4_director.request_scene("CS_MQ04_03", false)


func _on_mq4_cutscene_finished(scene_id: String, _skipped: bool) -> void:
	_refresh_mq4_site_state()
	if AudioManager:
		AudioManager.sync_area_audio("map04_newdawn", false)
	if scene_id == "CS_MQ04_03":
		GameStateManager.save_game(false, player)
		if _hud and is_instance_valid(_hud):
			_hud.show_toast("Sources connected! Return to Barangay Plaza to review everything with %s." % GameStateManager.get_active_guide_name())


func _on_mq6_cutscene_finished(scene_id: String, _skipped: bool, res: Dictionary = {}) -> void:
	_refresh_mq4_site_state()
	if AudioManager:
		AudioManager.sync_area_audio("map04_newdawn", false)
	if scene_id == "CS_MQ06_02":
		GameStateManager.save_game(false, player)
		var committed := bool(res.get("committed", false)) or QuestManager.is_mq6_complete()
		if committed:
			if _hud and is_instance_valid(_hud):
				_hud.show_toast("Main Quest 6 complete! Review Final Rescue Readiness to save Kuya Elias.")
			if not GameStateManager.is_good_ending_finalized():
				call_deferred("open_final_rescue_readiness")


func _on_final_readiness_return() -> void:
	_refresh_mq4_site_state()
	if _hud and is_instance_valid(_hud):
		_hud.show_toast("You can prepare freely and reopen Final Rescue Readiness anytime with the Responding Official or Kapitana Teresa.")


func _on_start_saving_elias_confirmed() -> void:
	var st := QuestManager.get_final_rescue_readiness_status()
	if not bool(st.get("can_start", false)):
		if _hud and is_instance_valid(_hud):
			_hud.show_toast("Essential preparation still needed — review Final Rescue Readiness.")
		return
	if _ending_director and is_instance_valid(_ending_director):
		_ending_director.request_ending("good")


func _on_canonical_ending_finished(_kind: String, _skipped: bool) -> void:
	GameStateManager.save_game(false, player)
	_refresh_mq4_site_state()


func _on_site_dialogue_finished() -> void:
	if _open_choice_after_dialogue:
		_open_choice_after_dialogue = false
		if QuestManager.is_sq63_active() and _mq6_choice_modal:
			_mq6_choice_modal.open_modal()


func _on_mq6_choice_confirmed(choice_id: String) -> void:
	if not QuestManager.record_mq6_final_choice(choice_id):
		if _hud:
			_hud.show_toast("Could not record decision — please try again.")
		return
	_refresh_mq4_site_state()
	if _mq6_director and _mq6_director.can_play_scene("CS_MQ06_02"):
		_mq6_director.request_scene("CS_MQ06_02", false)


func _on_mq6_choice_cancelled() -> void:
	_refresh_mq4_site_state()
	if _hud:
		_hud.show_toast("Response pending — speak with Rogelio Vargas again whenever you are ready to decide.")


func trigger_sq61_diagram_interaction() -> bool:
	if not QuestManager.is_sq61_active():
		return false
	var already := bool(GameStateManager.mq6_state.get("sq61_diagram_confirmed", false))
	GameStateManager.mq6_state["sq61_diagram_confirmed"] = true
	_refresh_mq4_site_state()
	if _dialogue and not _dialogue.is_dialogue_active():
		_dialogue.start_dialogue([
			{"speaker": "Responding Official", "char_id": "PAM-GUARD-BASE", "emotion": "serious", "text": "Here is the verified site diagram for Parcel NDD-04. Stay strictly inside our authorized corridor as we advance toward the main office yard."},
			{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "determined", "text": "Follow the officer's lead to the main office checkpoint—we handle every step lawfully and together."},
		])
	if not already and _hud:
		_hud.show_toast("Site diagram confirmed! Proceed along the authorized path to the Main Office Checkpoint [E].")
	return true


func trigger_sq61_offices_interaction() -> bool:
	if not QuestManager.is_sq61_active():
		return false
	if not bool(GameStateManager.mq6_state.get("sq61_diagram_confirmed", false)):
		if _hud:
			_hud.show_toast("Review the site diagram with the Responding Official at the western approach first.")
		return false
	GameStateManager.mq6_state["sq61_offices_reached"] = true
	var ok := QuestManager.commit_sq61_authorized_entry()
	_refresh_mq4_site_state()
	if ok:
		if _dialogue and not _dialogue.is_dialogue_active():
			_dialogue.start_dialogue([
				{"speaker": "Responding Official", "char_id": "PAM-GUARD-BASE", "emotion": "serious", "text": "Main office perimeter is under official inspection. Escort team is clearing the path toward the northeast Restricted Annex."},
				{"speaker": GameStateManager.get_active_guide_name(), "char_id": GameStateManager.get_active_guide_id(), "emotion": "concerned", "text": "Stay close—let's check the Restricted Annex exterior door under official supervision."},
			])
		if _hud:
			_hud.show_toast("SQ 6.1 Complete! Proceed to the Restricted Annex exterior [E] with the responding authorities.")
	return ok


func trigger_sq62_annex_interaction() -> bool:
	if not QuestManager.is_sq62_active():
		return false
	GameStateManager.mq6_state["sq62_room_identified"] = true
	GameStateManager.mq6_state["sq62_elias_heard"] = true
	var ok := QuestManager.commit_sq62_locked_annex()
	_refresh_mq4_site_state()
	if ok:
		var mc_name := GameStateManager.mc_name
		var mc_id := GameStateManager.get_mc_char_id()
		if AudioManager:
			AudioManager.play_sfx("ui_page_turn")
		if _dialogue and not _dialogue.is_dialogue_active():
			_dialogue.start_dialogue([
				{"speaker": "Restricted Annex Exterior", "style": "narration", "text": "Behind the heavy steel door, the yard falls quiet for a brief, breath-held moment."},
				{"speaker": "Familiar Voice (Inside)", "char_id": "PAM-ELIAS", "emotion": "concerned", "text": "…Is that you?"},
				{"speaker": mc_name, "char_id": mc_id, "emotion": "surprised", "text": "Kuya?"},
				{"speaker": "Kuya Elias (Inside)", "char_id": "PAM-ELIAS", "emotion": "concerned", "text": "Is that really you?"},
				{"speaker": mc_name, "char_id": mc_id, "emotion": "determined", "text": "Yes, Kuya. It's me."},
				{"speaker": "Responding Official", "char_id": "PAM-GUARD-BASE", "emotion": "serious", "text": "Confirmed—someone is inside the locked annex. Hold back while we confront the site supervisor in the office courtyard."},
			])
		if _hud:
			_hud.show_toast("SQ 6.2 Complete! Confront Rogelio Vargas in the office courtyard [E].")
	return ok


func open_sq63_choice_modal() -> bool:
	if QuestManager.is_cs_mq06_02_eligible():
		if _mq6_director and _mq6_director.can_play_scene("CS_MQ06_02"):
			return _mq6_director.request_scene("CS_MQ06_02", false)
		return false
	if not QuestManager.is_sq63_active():
		return false
	if _mq6_choice_modal:
		_mq6_choice_modal.open_modal()
		return true
	return false


func _refresh_mq4_site_state() -> void:
	if _npc_coord:
		for key_name: String in ["mq6_official", "mq6_kapitana", "mq6_guide", "rogelio_vargas"]:
			var npc := _npc_coord.get_npc(key_name)
			if npc and is_instance_valid(npc):
				npc.evaluate_timeline_at(TimeManager.current_minutes, true)
		if QuestManager.is_sq63_active() or QuestManager.is_cs_mq06_02_eligible():
			var rog := _npc_coord.get_npc("rogelio_vargas")
			if rog and is_instance_valid(rog) and not (_mq6_director and _mq6_director.is_playing()):
				rog.global_position = MQ6_CONFRONT_POS

	var mq6_active := QuestManager.is_mq6_active()
	var need_notice := (not mq6_active) and QuestManager.is_sq41_active() and not bool(GameStateManager.mq4_state.get("public_notice_inspected", false))
	var need_vehicle := (not mq6_active) and QuestManager.is_sq43_active() and not bool(GameStateManager.mq4_state.get("vehicle_log_inspected", false))
	if _notice_beacon:
		_notice_beacon.visible = need_notice
	if _vehicle_beacon:
		_vehicle_beacon.visible = need_vehicle
	if _mq6_beacon:
		_mq6_beacon.visible = false

	if _markers:
		_markers.clear_all()
		var any_cin := (_mq4_director and _mq4_director.is_playing()) or (_mq6_director and _mq6_director.is_playing())
		if not any_cin:
			if mq6_active:
				if QuestManager.is_sq61_active():
					if not bool(GameStateManager.mq6_state.get("sq61_diagram_confirmed", false)):
						_markers.set_destination_ring(true, MQ6_OFFICIAL_POS, "Responding Official")
						_markers.set_object_highlights([{"pos": MQ6_OFFICIAL_POS, "radius": 24.0}])
						_markers.set_offscreen_target(true, MQ6_OFFICIAL_POS, "Responding Official")
						if _mq6_beacon:
							_mq6_beacon.position = MQ6_OFFICIAL_POS + Vector2(0, -48)
							_mq6_beacon.visible = true
					else:
						_markers.set_destination_ring(true, MQ6_OFFICES_POS, "Main Office Checkpoint")
						_markers.set_object_highlights([{"pos": MQ6_OFFICES_POS, "radius": 26.0}])
						_markers.set_offscreen_target(true, MQ6_OFFICES_POS, "Office Checkpoint")
						if _mq6_beacon:
							_mq6_beacon.position = MQ6_OFFICES_POS + Vector2(0, -48)
							_mq6_beacon.visible = true
				elif QuestManager.is_sq62_active():
					_markers.set_destination_ring(true, MQ6_ANNEX_POS, "Restricted Annex")
					_markers.set_object_highlights([{"pos": MQ6_ANNEX_POS, "radius": 26.0}])
					_markers.set_offscreen_target(true, MQ6_ANNEX_POS, "Restricted Annex")
					if _mq6_beacon:
						_mq6_beacon.position = MQ6_ANNEX_POS + Vector2(0, -48)
						_mq6_beacon.visible = true
				elif QuestManager.is_sq63_active() or QuestManager.is_cs_mq06_02_eligible():
					_markers.set_destination_ring(true, MQ6_CONFRONT_POS, "Rogelio Vargas")
					_markers.set_object_highlights([{"pos": MQ6_CONFRONT_POS, "radius": 26.0}])
					_markers.set_offscreen_target(true, MQ6_CONFRONT_POS, "Rogelio Vargas")
					if _mq6_beacon:
						_mq6_beacon.position = MQ6_CONFRONT_POS + Vector2(0, -48)
						_mq6_beacon.visible = true
			else:
				if not bool(WorldRouter.can_access_restricted_annex().get("allowed", false)):
					_markers.set_locked_exit_indicators([{"pos": Vector2(1438, 412), "label": "Restricted Annex"}])
				if QuestManager.is_sq40_active():
					var prog40 := QuestManager.get_exploration_progress("4.0")
					var rem40: Array = prog40.get("remaining", []) as Array
					if not rem40.is_empty():
						var cpd := rem40[0] as Dictionary
						var cpos := cpd["pos"] as Vector2
						var clbl := str(cpd.get("label", "Public Approach"))
						_markers.set_destination_ring(true, cpos, clbl)
						_markers.set_object_highlights([{"pos": cpos, "radius": 34.0, "label": clbl}])
						_markers.set_offscreen_target(true, cpos, clbl)
				elif QuestManager.is_mq6_complete() and not GameStateManager.is_good_ending_finalized():
					_markers.set_destination_ring(true, MQ6_OFFICIAL_POS, "Final Rescue Readiness")
					_markers.set_object_highlights([{"pos": MQ6_OFFICIAL_POS, "radius": 26.0, "label": "Start Saving Elias"}])
					_markers.set_offscreen_target(true, MQ6_OFFICIAL_POS, "Final Rescue Readiness")
					if _mq6_beacon:
						_mq6_beacon.position = MQ6_OFFICIAL_POS + Vector2(0, -48)
						_mq6_beacon.visible = true
				elif need_notice:
					_markers.set_destination_ring(true, Vector2(1208, 838), "Public Notice")
					_markers.set_object_highlights([{"pos": Vector2(1208, 838), "radius": 22.0}])
					_markers.set_offscreen_target(true, Vector2(1208, 838), "Public Noticeboard")
				elif need_vehicle:
					_markers.set_destination_ring(true, Vector2(1290, 714), "Vehicle Log")
					_markers.set_object_highlights([{"pos": Vector2(1290, 714), "radius": 24.0}])
					_markers.set_offscreen_target(true, Vector2(1290, 714), "Service Lot Log")

	if _hud and is_instance_valid(_hud):
		_hud.refresh()


func _process(delta: float) -> void:
	if _portal_cooldown > 0.0:
		_portal_cooldown -= delta
	if world_modulate:
		world_modulate.color = TimeManager.get_ambient_tint()
	var scm := get_node_or_null("/root/SleepCycleManager")
	var sleep_locked := scm != null and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked"))
	var cin_active := (_mq4_director != null and _mq4_director.is_playing()) or (_mq6_director != null and _mq6_director.is_playing()) or (_ending_director != null and _ending_director.is_playing()) or CinematicCoordinator.is_active()
	var choice_open := (_mq6_choice_modal != null and _mq6_choice_modal.visible) or (_final_readiness_modal != null and _final_readiness_modal.is_open())
	_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map04_newdawn", player, _hud, _dialogue)
	var blocked := cin_active or choice_open or sleep_locked or (_dialogue != null and _dialogue.is_dialogue_active()) or (_hud != null and _hud.is_modal_open()) or TimeManager.is_paused()
	if _markers:
		_markers.visible = not (cin_active or choice_open or sleep_locked or (_hud != null and _hud.is_modal_open()))
	if player:
		player.set_physics_process(not blocked)
		if blocked:
			player.velocity = Vector2.ZERO
		elif not _is_loading_active() and QuestManager.is_sq40_active():
			_check_sq40_exploration_checkpoints()
		if _npc_coord:
			_npc_coord.step_frame(delta, blocked)
		_update_proximity_prompts(delta)


func _is_loading_active() -> bool:
	var lt := get_node_or_null("/root/LoadingTransition")
	return lt != null and lt.has_method("is_active") and bool(lt.call("is_active"))


func _check_sq40_exploration_checkpoints() -> void:
	if not player or not QuestManager.is_sq40_active():
		return
	var ppos := player.global_position
	for cp_v: Variant in QuestManager.get_exploration_checkpoints("4.0"):
		if not (cp_v is Dictionary):
			continue
		var cp := cp_v as Dictionary
		var cp_id := str(cp.get("id", ""))
		if QuestManager.is_exploration_checkpoint_done(cp_id):
			continue
		var cpos := cp["pos"] as Vector2
		var rad := float(cp.get("radius", 76.0))
		if ppos.distance_to(cpos) <= rad:
			var res := QuestManager.record_exploration_checkpoint(cp_id, "map04_newdawn")
			if bool(res.get("accepted", false)):
				PamanaUITheme.play_sfx("confirm")
				PamanaVFXSpawner.spawn_floating_text(self, cpos + Vector2(0, -34), "Area Explored!", Color("#9ef08a"))
				GameStateManager.save_game(false, player)
				_refresh_mq4_site_state()
				if _hud and is_instance_valid(_hud):
					_hud.show_toast("SQ 4.0 Complete! Plant 2 corn on the Family Farm, then speak with Dario & affected growers (SQ 4.1).")
			break


func _find_nearest_hotspot() -> Dictionary:
	if not player:
		return {}
	var ppos := player.global_position
	var best: Dictionary = {}
	var best_d := 99999.0
	for hs: Dictionary in HOTSPOTS:
		var d := ppos.distance_to(hs["pos"] as Vector2)
		if d <= float(hs["r"]) and d < best_d:
			best = hs
			best_d = d
	return best


func _update_proximity_prompts(delta: float) -> void:
	var ppos := player.global_position
	for pair: Array in [[west_label, west_exit], [south_label, south_exit], [east_label, east_exit]]:
		var lbl := pair[0] as Label
		var area := pair[1] as Area2D
		if lbl and area:
			var target_a := 1.0 if ppos.distance_to(area.global_position) <= 96.0 else 0.0
			lbl.modulate.a = move_toward(lbl.modulate.a, target_a, delta * 9.0)

	if _prompt_label:
		var cin_or_ui_busy := (_mq4_director != null and _mq4_director.is_playing()) or (_mq6_director != null and _mq6_director.is_playing()) or (_ending_director != null and _ending_director.is_playing()) or (_mq6_choice_modal != null and _mq6_choice_modal.visible) or (_final_readiness_modal != null and _final_readiness_modal.is_open()) or CinematicCoordinator.is_active() or (_dialogue != null and _dialogue.is_dialogue_active()) or (_hud != null and _hud.is_modal_open())
		if cin_or_ui_busy:
			_prompt_label.modulate.a = 0.0
			return
		var hs := _find_nearest_hotspot()
		if not hs.is_empty():
			_prompt_label.text = str(hs["hint"])
			_prompt_label.position = ppos + Vector2(-130.0, -48.0)
			_prompt_label.size = Vector2(260.0, 20.0)
			_prompt_label.modulate.a = move_toward(_prompt_label.modulate.a, 1.0, delta * 10.0)
		else:
			_prompt_label.modulate.a = move_toward(_prompt_label.modulate.a, 0.0, delta * 10.0)


func _unhandled_input(event: InputEvent) -> void:
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked")):
		return
	if (_mq4_director and _mq4_director.is_playing()) or (_mq6_director and _mq6_director.is_playing()) or (_ending_director and _ending_director.is_playing()) or (_mq6_choice_modal and _mq6_choice_modal.visible) or (_final_readiness_modal and _final_readiness_modal.is_open()) or CinematicCoordinator.is_active() or (_dialogue and _dialogue.is_dialogue_active()) or (_hud and _hud.is_modal_open()):
		return
	_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map04_newdawn", player, _hud, _dialogue)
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
					player.cam.zoom = Vector2(0.32, 0.245) if _overview_zoom else Vector2.ONE
				_hud.show_toast("Overview Zoom: FULL MAP 04" if _overview_zoom else "Camera Zoom: Site Close-Up")
			KEY_E, KEY_SPACE:
				_handle_interact()


func _handle_interact() -> void:
	var ppos := player.global_position if player else Vector2.ZERO
	_npc_coord = NpcSceneCoordinator.ensure_for_world(self, "map04_newdawn", player, _hud, _dialogue)

	# Priority -1: Post-MQ6 Final Rescue Readiness Reopen (until Canonical Ending completes)
	if QuestManager.is_mq6_complete() and not GameStateManager.is_good_ending_finalized():
		if ppos.distance_to(MQ6_OFFICIAL_POS) <= 98.0 or ppos.distance_to(Vector2(332, 796)) <= 92.0:
			open_final_rescue_readiness()
			return

	# Priority 0: Active Main Quest 6 Authorized Operation Interactions (SQ 6.1 -> SQ 6.2 -> SQ 6.3 -> CS_MQ06_02)
	if QuestManager.is_mq6_active():
		if QuestManager.is_sq61_active():
			if ppos.distance_to(MQ6_OFFICIAL_POS) <= 92.0 or ppos.distance_to(Vector2(332, 796)) <= 84.0:
				trigger_sq61_diagram_interaction()
				return
			if ppos.distance_to(MQ6_OFFICES_POS) <= 104.0:
				trigger_sq61_offices_interaction()
				return
			if ppos.distance_to(MQ6_ANNEX_POS) <= 124.0:
				if _hud:
					_hud.show_toast("Follow the responding authorities' instructions to the main office checkpoint first.")
				return
		elif QuestManager.is_sq62_active():
			if ppos.distance_to(MQ6_ANNEX_POS) <= 124.0:
				trigger_sq62_annex_interaction()
				return
		elif QuestManager.is_cs_mq06_02_eligible():
			if ppos.distance_to(MQ6_CONFRONT_POS) <= 124.0 or ppos.distance_to(MQ6_ANNEX_POS) <= 124.0:
				if _mq6_director and _mq6_director.can_play_scene("CS_MQ06_02"):
					_mq6_director.request_scene("CS_MQ06_02", false)
					return
		elif QuestManager.is_sq63_active():
			var rog := _npc_coord.get_npc("rogelio_vargas") if _npc_coord else null
			var rog_pos := rog.global_position if (rog and is_instance_valid(rog)) else MQ6_CONFRONT_POS
			if ppos.distance_to(MQ6_CONFRONT_POS) <= 116.0 or ppos.distance_to(rog_pos) <= 96.0:
				_open_choice_after_dialogue = true
				_dialogue.start_dialogue([
					{"speaker": "Rogelio Vargas", "char_id": "PAM-ROGELIO-VARGAS", "emotion": "guarded", "text": "You had no right bringing barangay officers into a private corporate annex. Step back from that wing—this entire matter is already above your head."},
					{"speaker": "Kapitana Teresa", "char_id": "PAM-KAPITANA-TERESA", "emotion": "determined", "text": "We heard Elias behind that door, Vargas. Let the authorities inspect the annex lawfully right now."},
				])
				return

	var hs := _find_nearest_hotspot()
	if hs.is_empty() or str(hs.get("id", "")) in ["office", "guard", "engineer"]:
		if _npc_coord and _npc_coord.try_interact_nearest(58.0):
			_refresh_mq4_site_state()
			return
	if hs.is_empty():
		return
	match str(hs["id"]):
		"noticeboard":
			var already_n := bool(GameStateManager.mq4_state.get("public_notice_inspected", false)) or InventoryManager.evidence.has("ev_newdawn_permit_notice")
			if QuestManager.is_sq41_active():
				QuestManager.record_sq41_public_notice()
			else:
				InventoryManager.log_evidence(
					"ev_newdawn_permit_notice",
					"NewDawn Public Development Notice",
					"Notice lists construction Mar–Dec 2025 under MPDO — yet on-site building is still at raw concrete frame stage."
				)
			if not already_n:
				PamanaVFXSpawner.spawn_floating_text(self, Vector2(1208, 796), "Public Notice Logged!", Color("#ffe27a"))
			_refresh_mq4_site_state()
			var prog_n := "Public Site Notice Examined • Logged in Evidence Journal"
			if QuestManager.is_subquest_completed("4.1"):
				prog_n = "SQ 4.1 Complete! Speak with Nico Reyes in Barangay Village (SQ 4.2)."
			elif QuestManager.is_sq41_active():
				prog_n = QuestManager.get_active_subquest_progress("4.1")
			if _hud and _hud.has_method("open_clue_inspection"):
				_hud.open_clue_inspection({
					"title": "NewDawn Public Development Notice",
					"source": "NewDawn Public Entrance • World Clue",
					"description": "Official permit posted for NewDawn Multi-Purpose Community Facility (Project NDD-04), stamped March–December 2025 under MPDO. Yet inside the open yard, the building remains an unfinished concrete skeleton.",
					"kind": "world_clue",
					"art_path": ART_PUBLIC_NOTICE,
					"already_examined": already_n,
					"progress_text": prog_n,
					"show_journal_button": true,
				})
			else:
				_dialogue.start_dialogue([
					{"speaker": "Public Development Noticeboard", "text": "Official permit posted: NewDawn Multi-Purpose Community Facility (v0.3), March–December 2025."},
				])
		"info_board":
			InventoryManager.log_evidence(
				"ev_newdawn_project_board",
				"NewDawn Site Information Record",
				"Project NDD-04 covers 3.80 hectares; planned completion conflicts with current v0.3 skeleton frame."
			)
			PamanaVFXSpawner.spawn_floating_text(self, Vector2(768, 756), "Evidence Logged!", Color("#ffe27a"))
			_dialogue.start_dialogue([
				{"speaker": "Construction Information Board", "text": "Site ID: NDD-04 | Total Area: 3.80 hectares | Phase: Site Development | Target: Q4 2026."},
				{"speaker": "Observation", "text": "3.80 hectares reaches far past the perimeter wall — right into the riverside trail and barangay rice terraces."},
			])
		"annex":
			var annex_gate := WorldRouter.can_access_restricted_annex()
			if not bool(annex_gate.get("allowed", false)):
				PamanaUITheme.play_sfx("error")
				_hud.show_toast(str(annex_gate.get("reason", "I should keep to the areas I'm allowed to visit.")))
				_dialogue.start_dialogue([
					{"speaker": "Restricted Annex", "text": "Authorized personnel only. I should keep to the areas I'm allowed to visit until proper authorities coordinate an official response."},
				])
				return
			InventoryManager.log_evidence(
				"ev_restricted_annex_log",
				"Restricted Annex Supplier Ledger",
				"Supplier and vehicle records (NDD-SVR-021) tie Highland Aggregates and Riverside Supply deliveries to restricted annex storage."
			)
			PamanaVFXSpawner.spawn_floating_text(self, Vector2(1438, 366), "Evidence Logged!", Color("#ffe27a"))
			_dialogue.start_dialogue([
				{"speaker": "Restricted Annex (Authorized Personnel Only)", "text": "Through the slat window sits Document File NDD-SVR-021: Highland Aggregates Co. (Dump Truck NDD-4821) and Riverside Construction Supply (Cargo Truck NDD-7390)."},
			])
		"parking":
			if QuestManager.is_sq43_active() or QuestManager.is_subquest_completed("4.3"):
				var already_v := bool(GameStateManager.mq4_state.get("vehicle_log_inspected", false))
				if QuestManager.is_sq43_active():
					QuestManager.record_sq43_vehicle_log()
				if not already_v:
					PamanaVFXSpawner.spawn_floating_text(self, Vector2(1290, 670), "Vehicle Log Recorded!", Color("#ffe27a"))
				_refresh_mq4_site_state()
				var prog_v := "Independent Vehicle Log Recorded • Sources Ready: %s" % ("3/3 — Compare in Journal [J]!" if QuestManager.has_all_sq43_sources() else QuestManager.get_active_subquest_progress("4.3"))
				if _hud and _hud.has_method("open_clue_inspection"):
					_hud.open_clue_inspection({
						"title": "Independent Vehicle & Dispatch Log (NDD-SVR-021)",
						"source": "NewDawn Public Service Parking Lot • World Clue",
						"description": "An open dispatch clipboard beside the public loading bay records Cargo Truck NDD-7390 and white NewDawn service pickups signed out late on the exact evening Kuya Elias disappeared—corroborating Nico's sighting independently.",
						"kind": "world_clue",
						"art_path": ART_VEHICLE_LOG,
						"already_examined": already_v,
						"progress_text": prog_v,
						"show_journal_button": QuestManager.has_all_sq43_sources(),
					})
					return
			_dialogue.start_dialogue([
				{"speaker": "Graded Service Parking Lot", "text": "Cargo Truck NDD-7390 and two white NewDawn service pickups sit beside the public utility bay on freshly rolled grey crushed gravel."},
			])
		"office":
			_dialogue.start_dialogue([
				{"speaker": "NewDawn Site Manager", "text": "Visitors must stay along the graded public paths and away from the Restricted Annex. Every permit we filed with the municipality is posted on the noticeboard outside."},
			])
		"guard":
			_dialogue.start_dialogue([
				{"speaker": "Main Gate Security Booth", "text": "Keep to the public perimeter path and clear of heavy equipment inside the yard."},
			])
		"engineer":
			_dialogue.start_dialogue([
				{"speaker": "Ramon Villareal (Site Foreman)", "text": "We're still pouring the second-floor columns and tying rebar on the main concrete frame. Don't ask me why the public permit board claims we're ahead of schedule."},
			])
		"storage":
			_dialogue.start_dialogue([
				{"speaker": "Materials Storage Shed", "text": "Stacked lumber, I-beams, hollow blocks, cement pallets, and drainage pipes fill the northwestern covered shed — stamped 'Riverside Construction Supply'."},
			])
		"signpost":
			_dialogue.start_dialogue([
				{"speaker": "Junction Signpost", "text": "West: Barangay Village (MAP 02) | South: Riverside & Forest Trail (MAP 03) | North: NewDawn Development Compound."},
			])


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
	if QuestManager.is_mq6_active():
		player.global_position.x += 22.0
		_hud.show_toast("Stay with the responding authorities until the MQ6 operation concludes.")
		return
	WorldRouter.travel_to("map02_barangay", "from_newdawn")


func _on_south_exit_entered(body: Node) -> void:
	if _portal_cooldown > 0.0 or body != player:
		return
	_portal_cooldown = 1.2
	if QuestManager.is_mq6_active():
		player.global_position.y -= 22.0
		_hud.show_toast("Stay with the responding authorities until the MQ6 operation concludes.")
		return
	WorldRouter.travel_to("map03_riverside", "from_newdawn")


func _on_east_exit_entered(body: Node) -> void:
	if _portal_cooldown > 0.0 or body != player:
		return
	_portal_cooldown = 1.2
	_hud.show_toast("Eastern construction service road continues beyond NewDawn's active survey boundary.")
