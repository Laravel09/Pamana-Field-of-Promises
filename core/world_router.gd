extends Node
## PAMANA Authoritative Scene Router, Map Accessibility Gate & Plot Preserver (V2.0)
## Enforces Appendix D Story Accessibility Matrix at the destination layer so neither
## physical portals, fast travel, nor direct calls can bypass chapter progression.

signal area_changed(area_id: String, area_title: String)
signal travel_blocked(area_id: String, reason: String)

const AREAS: Dictionary = {
	"map01a_farm": {
		"title": "MAP 01A — Family Farm",
		"banner_title": "Elias's Family Farm",
		"banner_subtitle": "Ancestral Homestead",
		"scene": "res://world/map01a_family_farm.tscn",
		"min_completed_chapter": 0,
	},
	"map01a_interior": {
		"title": "MAP 01A — Elias's Farmhouse Interior",
		"banner_title": "Elias's Farmhouse",
		"banner_subtitle": "Home Interior",
		"scene": "res://world/map01a_farmhouse_interior.tscn",
		"min_completed_chapter": 0,
	},
	"map01b_free_farm": {
		"title": "MAP 01B — Expanded Farming Area (Free Farming)",
		"banner_title": "Expanded Farming Area",
		"banner_subtitle": "Post-Story Homestead",
		"scene": "res://world/map01b_free_farming.tscn",
		"min_completed_chapter": 6,
		"requires_good_ending": true,
	},
	"map02_barangay": {
		"title": "MAP 02 — Barangay Village",
		"banner_title": "Barangay Village",
		"banner_subtitle": "Where community takes root.",
		"scene": "res://world/map02_barangay_village.tscn",
		"min_completed_chapter": 1, # Unlocks ONLY after MQ1 (CS_MQ01_03) finishes
	},
	"map02_barangay_interior": {
		"title": "MAP 02 — Barangay Hall Interior",
		"banner_title": "Barangay Hall",
		"banner_subtitle": "Civic Office & Records",
		"scene": "res://world/map02_barangay_hall_interior.tscn",
		"min_completed_chapter": 1,
	},
	"map03_riverside": {
		"title": "MAP 03 — Riverside & Forest",
		"banner_title": "Riverside & Forest",
		"banner_subtitle": "Boundary Trail & Riverbank",
		"scene": "res://world/map03_riverside_forest.tscn",
		"min_completed_chapter": 2, # Unlocks ONLY after MQ2 (CS_MQ02_03) finishes
	},
	"map04_newdawn": {
		"title": "MAP 04 — NewDawn Development Site",
		"banner_title": "NewDawn",
		"banner_subtitle": "Development Site",
		"scene": "res://world/map04_newdawn_site.tscn",
		"min_completed_chapter": 3, # Public perimeter unlocks ONLY after MQ3 (CS_MQ03_03) finishes
	},
}

var current_area_id: String = "map01a_farm"
var pending_spawn_tag: String = "default"
var pending_farm_plots: Array = []
var discovered_areas: Array[String] = ["map01a_farm"]
var _is_transitioning: bool = false
var pending_location_banner: Dictionary = {}
var _last_banner_area_id: String = ""
var _story_catalog_cache: Dictionary = {}
var _full_catalog_cache: Dictionary = {}


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	if delta <= 0.0 or _is_transitioning:
		return
	if _is_offmap_growth_paused():
		return
	tick_offmap_crops(delta)


func _is_offmap_growth_paused() -> bool:
	if TimeManager and TimeManager.is_paused():
		return true
	var lt := get_node_or_null("/root/LoadingTransition")
	if lt and lt.has_method("is_active") and bool(lt.call("is_active")):
		return true
	var cc := get_node_or_null("/root/CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return true
	var scm := get_node_or_null("/root/SleepCycleManager")
	if scm and scm.has_method("is_sleeping") and bool(scm.call("is_sleeping")):
		return true
	return false


func tick_offmap_crops(delta: float) -> int:
	## Keeps watered crops growing smoothly in real time while the player is inside the farmhouse
	## or exploring other maps, pausing whenever the clock/cutscenes/loading/sleep are paused.
	if delta <= 0.0:
		return 0
	var matured := 0
	if current_area_id != "map01a_farm" and not pending_farm_plots.is_empty():
		if _story_catalog_cache.is_empty():
			_story_catalog_cache = CropData.create_story_catalog()
		matured += _tick_serialized_plot_array(pending_farm_plots, _story_catalog_cache, delta)

	var gsm := get_node_or_null("/root/GameStateManager")
	if current_area_id != "map01b_free_farm" and gsm and gsm.has_method("is_good_ending_finalized") and bool(gsm.call("is_good_ending_finalized")):
		var m1b: Dictionary = gsm.call("ensure_map01b_state") as Dictionary
		var m1b_plots: Array = m1b.get("plots", []) as Array
		if not m1b_plots.is_empty():
			if _full_catalog_cache.is_empty():
				_full_catalog_cache = CropData.create_full_catalog()
			matured += _tick_serialized_plot_array(m1b_plots, _full_catalog_cache, delta)
	return matured


func _tick_serialized_plot_array(arr: Array, catalog: Dictionary, delta: float) -> int:
	var matured := 0
	for i in range(arr.size()):
		if not (arr[i] is Dictionary):
			continue
		var p: Dictionary = arr[i]
		var crop_id := str(p.get("crop_id", ""))
		if crop_id.is_empty() or bool(p.get("mature", false)) or not bool(p.get("watered", false)):
			continue
		var cdata: CropData = catalog.get(crop_id, null)
		if cdata == null:
			continue
		var dur := maxf(1.0, cdata.growth_duration_sec)
		var prev_elapsed := float(p.get("growth_elapsed", 0.0))
		var new_elapsed := minf(dur, prev_elapsed + delta)
		p["growth_elapsed"] = new_elapsed
		var progress := clampf(new_elapsed / dur, 0.0, 1.0)
		if progress >= 0.75:
			p["milestone_75_played"] = true
		if progress >= 1.0 - 0.0001:
			p["mature"] = true
			p["watered_nights"] = maxi(int(p.get("watered_nights", 0)), cdata.watered_nights_to_mature)
			matured += 1
		arr[i] = p
	return matured


func get_area_banner_info(area_id: String) -> Dictionary:
	var area_def: Dictionary = AREAS.get(area_id, {}) as Dictionary
	return {
		"area_id": area_id,
		"title": str(area_def.get("banner_title", get_clean_area_label(area_id))),
		"subtitle": str(area_def.get("banner_subtitle", "")),
	}


func queue_location_banner_for(area_id: String, force: bool = false) -> void:
	if not AREAS.has(area_id):
		return
	if not force and area_id == _last_banner_area_id:
		return
	_last_banner_area_id = area_id
	pending_location_banner = get_area_banner_info(area_id)


func consume_pending_location_banner() -> Dictionary:
	if pending_location_banner.is_empty():
		return {}
	var out := pending_location_banner.duplicate(true)
	pending_location_banner.clear()
	return out


func reset_for_new_game() -> void:
	current_area_id = "map01a_farm"
	pending_spawn_tag = "default"
	pending_farm_plots.clear()
	discovered_areas = ["map01a_farm"]
	_is_transitioning = false
	pending_location_banner.clear()
	_last_banner_area_id = ""


func is_area_discovered(area_id: String) -> bool:
	return discovered_areas.has(area_id) and is_area_unlocked(area_id)


func discover_area(area_id: String) -> void:
	if AREAS.has(area_id) and is_area_unlocked(area_id) and not discovered_areas.has(area_id):
		discovered_areas.append(area_id)


func get_locked_reason_for_chapter(active_chapter: int) -> String:
	match active_chapter:
		1:
			return "I should finish what I need to do here first."
		2:
			return "I still need to finish helping around the barangay."
		3:
			return "Let's finish the survey before heading farther."
		_:
			return "I should keep to the areas I'm allowed to visit."


func can_access_area(area_id: String) -> Dictionary:
	if not AREAS.has(area_id):
		return {"allowed": false, "reason": "That path is not available."}
	var area_def: Dictionary = AREAS[area_id] as Dictionary
	if bool(area_def.get("requires_good_ending", false)):
		return can_access_free_farming()
	var req_ch := int(area_def.get("min_completed_chapter", 0))
	if req_ch <= 0:
		return {"allowed": true, "reason": ""}
	if QuestManager and QuestManager.has_method("is_chapter_completed"):
		if bool(QuestManager.call("is_chapter_completed", req_ch)):
			return {"allowed": true, "reason": ""}
		var cur_ch := int(QuestManager.call("get_active_chapter"))
		return {"allowed": false, "reason": get_locked_reason_for_chapter(cur_ch)}
	return {"allowed": false, "reason": "I should finish what I need to do here first."}


func is_area_unlocked(area_id: String) -> bool:
	var res := can_access_area(area_id)
	return bool(res.get("allowed", false))


func can_access_restricted_annex() -> Dictionary:
	if QuestManager and (
		(QuestManager.has_method("is_mq6_active") and bool(QuestManager.call("is_mq6_active")))
		or (QuestManager.has_method("is_mq6_complete") and bool(QuestManager.call("is_mq6_complete")))
		or bool(QuestManager.get("mq6_started"))
	):
		return {"allowed": true, "reason": ""}
	return {"allowed": false, "reason": "I should keep to the areas I'm allowed to visit."}


func can_access_free_farming() -> Dictionary:
	var gsm := get_node_or_null("/root/GameStateManager")
	var finalized := bool(gsm.call("is_good_ending_finalized")) if (gsm and gsm.has_method("is_good_ending_finalized")) else bool(InventoryManager and InventoryManager.good_ending_unlocked)
	if InventoryManager and InventoryManager.good_ending_unlocked and finalized:
		return {"allowed": true, "reason": ""}
	return {"allowed": false, "reason": "Kuya Elias's padlock still seals the South Gate."}


func is_transitioning() -> bool:
	return _is_transitioning


func travel_to(area_id: String, spawn_tag: String = "default", ignore_gate_for_verified_restore: bool = false) -> bool:
	if _is_transitioning or not AREAS.has(area_id):
		return false

	var area_def: Dictionary = AREAS[area_id] as Dictionary
	var hard_good_ending := bool(area_def.get("requires_good_ending", false))
	if (not ignore_gate_for_verified_restore) or hard_good_ending:
		var gate := can_access_area(area_id)
		if not bool(gate.get("allowed", false)):
			var reason := str(gate.get("reason", "I should finish what I need to do here first."))
			travel_blocked.emit(area_id, reason)
			return false

	discover_area(area_id)
	var scene_path: String = str(AREAS[area_id]["scene"])
	if not ResourceLoader.exists(scene_path):
		push_warning("[WorldRouter] Missing scene: %s" % scene_path)
		return false

	var prev_area_id := current_area_id
	_is_transitioning = true
	TimeManager.add_pause_reason("scene_transition")
	pending_spawn_tag = spawn_tag
	var area_title := str(AREAS[area_id]["title"])
	var banner_info := get_area_banner_info(area_id)
	var clean_dest_title := str(banner_info.get("title", area_title))
	var lt := get_tree().root.get_node_or_null("LoadingTransition")
	var use_full_bg := not (area_id.ends_with("interior") or current_area_id.ends_with("interior"))

	# Queue non-blocking threaded scene load + incremental NPC prewarm for the destination area
	# so heavy maps (Barangay Village, Riverside, NewDawn) never freeze the main thread.
	var req_err := ResourceLoader.load_threaded_request(scene_path)
	var dest_char_ids: Array[String] = _collect_area_char_ids(area_id)
	if not dest_char_ids.is_empty():
		CharacterLibrary.begin_incremental_prewarm(dest_char_ids)

	if lt and lt.has_method("begin_transition"):
		lt.call("begin_transition", clean_dest_title, use_full_bg)
		await get_tree().process_frame

		var packed: PackedScene = null
		var prewarm_more := not dest_char_ids.is_empty()
		var poll_guard := 0
		while poll_guard < 360:
			poll_guard += 1
			# Step up to 6 animation functions per frame to keep the loading screen fast & responsive
			if prewarm_more:
				for _k in range(6):
					prewarm_more = CharacterLibrary.step_incremental_prewarm()
					if not prewarm_more:
						break
			var load_progress: Array = []
			var st := ResourceLoader.load_threaded_get_status(scene_path, load_progress) if req_err == OK else ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			var scene_pct := float(load_progress[0]) if not load_progress.is_empty() else (1.0 if st == ResourceLoader.THREAD_LOAD_LOADED else 0.35)
			var ui_pct := 0.18 + scene_pct * 0.45 + (0.22 if not prewarm_more else 0.10)
			if lt.has_method("set_progress"):
				lt.call("set_progress", minf(0.86, ui_pct))
			if st == ResourceLoader.THREAD_LOAD_LOADED and not prewarm_more:
				packed = ResourceLoader.load_threaded_get(scene_path) as PackedScene
				break
			if (st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE) and not prewarm_more:
				break
			await get_tree().process_frame

		current_area_id = area_id
		if packed != null:
			get_tree().change_scene_to_packed(packed)
		else:
			get_tree().change_scene_to_file(scene_path)
		await get_tree().process_frame
		if lt.has_method("set_progress"):
			lt.call("set_progress", 0.94)
		await get_tree().process_frame
		_reset_post_transition_camera_and_player()
		await lt.call("end_transition")
	else:
		var layer := CanvasLayer.new()
		layer.layer = 100
		var fill := ColorRect.new()
		fill.set_anchors_preset(Control.PRESET_FULL_RECT)
		fill.color = Color("#13241c")
		fill.modulate.a = 0.0
		layer.add_child(fill)
		get_tree().root.add_child(layer)

		var tw := create_tween()
		tw.tween_property(fill, "modulate:a", 1.0, 0.18)
		await tw.finished

		current_area_id = area_id
		get_tree().change_scene_to_file(scene_path)
		await get_tree().process_frame
		_reset_post_transition_camera_and_player()

		var tw_in := create_tween()
		tw_in.tween_property(fill, "modulate:a", 0.0, 0.20)
		await tw_in.finished
		layer.queue_free()

	TimeManager.remove_pause_reason("scene_transition")
	_is_transitioning = false
	if area_id != prev_area_id:
		queue_location_banner_for(area_id)
	area_changed.emit(area_id, area_title)
	return true


func _collect_area_char_ids(area_id: String) -> Array[String]:
	var ids: Array[String] = []
	var gsm := get_node_or_null("/root/GameStateManager")
	if gsm and gsm.has_method("get_mc_char_id"):
		var mc_id := str(gsm.call("get_mc_char_id"))
		if not mc_id.is_empty():
			ids.append(mc_id)
	var specs := NpcRosterFactory.get_specs_for_area(area_id)
	for s: Dictionary in specs:
		var cid := str(s.get("char_id", ""))
		if not cid.is_empty() and not (cid in ids):
			ids.append(cid)
	if area_id == "map02_barangay" and QuestManager and QuestManager.has_method("is_mq2_welcome_pending") and bool(QuestManager.call("is_mq2_welcome_pending")):
		if not ("PAM-KAPITANA-TERESA" in ids):
			ids.append("PAM-KAPITANA-TERESA")
	return ids


func _reset_post_transition_camera_and_player() -> void:
	var cs := get_tree().current_scene
	if not cs or not is_instance_valid(cs):
		return
	var p := cs.find_child("MapExplorerPlayer", true, false) as MapExplorerPlayer
	if p and is_instance_valid(p):
		p.velocity = Vector2.ZERO
		if p.cam and is_instance_valid(p.cam):
			p.cam.reset_smoothing()
		var scm := get_node_or_null("/root/SleepCycleManager")
		var sleeping := scm != null and scm.has_method("is_sleeping") and bool(scm.call("is_sleeping"))
		var cc := get_node_or_null("/root/CinematicCoordinator")
		var in_cin := cc != null and cc.has_method("is_active") and bool(cc.call("is_active"))
		if not sleeping and not in_cin:
			p.set_input_locked(false)


func get_clean_area_label(area_id: String) -> String:
	var raw := str((AREAS.get(area_id, {}) as Dictionary).get("title", "Family Farm"))
	var sep := raw.find("—")
	if sep >= 0:
		return raw.substr(sep + 1).strip_edges()
	return raw.strip_edges()


func travel_to_featured(
	area_id: String,
	spawn_tag: String = "default",
	display_title: String = "",
	time_tint: Color = Color.WHITE,
	logo_elapsed: float = 0.0,
	ignore_gate_for_verified_restore: bool = false
) -> bool:
	if _is_transitioning or not AREAS.has(area_id):
		return false

	var lt := get_tree().root.get_node_or_null("LoadingTransition")
	if lt and lt.has_method("is_active") and bool(lt.call("is_active")):
		return false

	var area_def: Dictionary = AREAS[area_id] as Dictionary
	var hard_good_ending := bool(area_def.get("requires_good_ending", false))
	if (not ignore_gate_for_verified_restore) or hard_good_ending:
		var gate := can_access_area(area_id)
		if not bool(gate.get("allowed", false)):
			var reason := str(gate.get("reason", "I should finish what I need to do here first."))
			travel_blocked.emit(area_id, reason)
			return false

	discover_area(area_id)
	var scene_path: String = str(AREAS[area_id]["scene"])
	if not ResourceLoader.exists(scene_path):
		push_warning("[WorldRouter] Missing scene: %s" % scene_path)
		return false

	_is_transitioning = true
	TimeManager.add_pause_reason("scene_transition")
	pending_spawn_tag = spawn_tag
	var area_title := str(AREAS[area_id]["title"])
	var banner_title := display_title if not display_title.is_empty() else ("Traveling to %s" % get_clean_area_label(area_id))

	if lt and lt.has_method("run_featured_transition"):
		await lt.call(
			"run_featured_transition",
			banner_title,
			scene_path,
			func(): current_area_id = area_id,
			Callable(),
			6.0,
			time_tint,
			logo_elapsed
		)
	else:
		current_area_id = area_id
		get_tree().change_scene_to_file(scene_path)
		await get_tree().process_frame

	TimeManager.remove_pause_reason("scene_transition")
	_is_transitioning = false
	_reset_post_transition_camera_and_player()
	queue_location_banner_for(area_id, true)
	area_changed.emit(area_id, area_title)
	return true


func advance_pending_plots_overnight(catalog: Dictionary) -> int:
	## Runs overnight crop growth on exterior plots when sleeping inside the farmhouse,
	## strictly incrementing growth BEFORE clearing daily watered state.
	var grown := 0
	var cur_day := TimeManager.current_day if TimeManager else 1
	for i in range(pending_farm_plots.size()):
		var p: Dictionary = pending_farm_plots[i]
		var crop_id := str(p.get("crop_id", ""))
		if bool(p.get("watered", false)) and not crop_id.is_empty() and not bool(p.get("mature", false)):
			var cdata: CropData = catalog.get(crop_id, null)
			if cdata:
				p["watered_nights"] = int(p.get("watered_nights", 0)) + 1
				var dur := maxf(1.0, cdata.growth_duration_sec)
				var night_boost := dur / float(maxi(1, cdata.watered_nights_to_mature))
				p["growth_elapsed"] = minf(dur, float(p.get("growth_elapsed", 0.0)) + night_boost)
				p["last_sleep_day_grown"] = cur_day
				var progress := clampf(float(p["growth_elapsed"]) / dur, 0.0, 1.0)
				if progress >= 0.75:
					p["milestone_75_played"] = true
				grown += 1
				if int(p["watered_nights"]) >= cdata.watered_nights_to_mature or progress >= 1.0 - 0.0001:
					p["mature"] = true
					p["growth_elapsed"] = dur
		p["watered"] = false
		p["watered_today_xp"] = false
		pending_farm_plots[i] = p
	return grown
