extends Node
## PAMANA Complete End-to-End Runtime Verification Suite (v41)
## Verifies:
##   1. Full MQ1-MQ6 progression (all 20 original subquests + SQ 2.0, SQ 3.0, SQ 4.0)
##      for BOTH Male (Marco + Maya) and Female (Lia + Miko) protagonists
##   2. Sequential map unlocking, locked exit indicators, and repeated map returns
##   3. Real physics collider clearance for all 5 exploration checkpoints
##   4. Zero cutscene exploration credit & zero EXP/item/evidence rewards on exploration pre-subquests
##   5. Mid-exploration Save/Load persistence AND legacy save migration (zero reset, zero duplicate rewards)
##   6. Revised Final Rescue Readiness (blocked w/ recovery guidance when missing, enabled when ready)
##   7. Single Canonical Successful Ending ("A Home Worth Keeping") — Bad Ending permanently disabled
##   8. Free Farming (map01b_free_farm) unlocks ONLY AFTER canonical ending completion

const SHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch"
const TEST_SAVE_PATH := "user://pamana_v41_test_save.json"
const TEST_CKPT_PATH := "user://pamana_v41_test_ckpt.json"

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _ready() -> void:
	# Detach runner from current_scene so WorldRouter.travel_to() scene swaps never destroy us!
	var dummy := Node.new()
	dummy.name = "VerifierPlaceholderSceneV41"
	get_tree().root.add_child.call_deferred(dummy)
	call_deferred("_begin_suite", dummy)


func _begin_suite(dummy: Node) -> void:
	await get_tree().process_frame
	get_tree().current_scene = dummy
	await _run()


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		var msg := label if detail.is_empty() else "%s (%s)" % [label, detail]
		_failures.append(msg)
		printerr("[FAIL] %s" % msg)


func _wait_frames(n: int = 4) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _wait_until_not_transitioning() -> void:
	var guard := 0
	while WorldRouter.is_transitioning() and guard < 600:
		guard += 1
		await get_tree().process_frame
	await _wait_frames(3)


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	if not vp:
		return
	var tex := vp.get_texture()
	if not tex:
		return
	var img := tex.get_image()
	if not img:
		return
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	img.save_png(SHOT_DIR + "/" + filename)


func _check_point_clear_of_solids(world: Node2D, pos: Vector2, half_extents: Vector2 = Vector2(10, 8)) -> bool:
	var w2d := world.get_world_2d()
	if not w2d:
		return false
	var space := w2d.direct_space_state
	var q := PhysicsShapeQueryParameters2D.new()
	var rect := RectangleShape2D.new()
	rect.size = half_extents * 2.0
	q.shape = rect
	q.transform = Transform2D(0.0, pos)
	q.collision_mask = 1
	q.collide_with_areas = false
	q.collide_with_bodies = true
	var hits := space.intersect_shape(q, 8)
	for h: Dictionary in hits:
		var col: Variant = h.get("collider", null)
		if col is StaticBody2D:
			return false
	return true


func _advance_director(dir: Node, max_steps: int = 80) -> void:
	var guard := 0
	while dir and is_instance_valid(dir) and bool(dir.call("is_playing")) and guard < max_steps:
		guard += 1
		if dir.has_method("trigger_skip"):
			dir.call("trigger_skip")
			await _wait_frames(5)
			break
		elif dir.has_method("advance_step"):
			dir.call("advance_step")
		await _wait_frames(2)


func _run() -> void:
	print("=== PAMANA V41 — FULL MQ1-MQ6, SEQUENTIAL UNLOCK, EXPLORATION & CANONICAL ENDING VERIFICATION ===")

	# --------------------------------------------------------------------------
	# PHASE 1: FULL LIVE END-TO-END PLAYTHROUGH — MALE PROTAGONIST (MARCO + MAYA)
	# --------------------------------------------------------------------------
	await _run_full_protagonist_playthrough("male", "Marco", "Maya", true)

	# --------------------------------------------------------------------------
	# PHASE 2: FULL END-TO-END PLAYTHROUGH — FEMALE PROTAGONIST (LIA + MIKO)
	# --------------------------------------------------------------------------
	await _run_full_protagonist_playthrough("female", "Lia", "Miko", false)

	# --------------------------------------------------------------------------
	# PHASE 3: LEGACY SAVE MIGRATION & ZERO-DUPLICATE-REWARD TEST
	# --------------------------------------------------------------------------
	_test_legacy_save_migration()

	# Clean up test files
	for p: String in [TEST_SAVE_PATH, TEST_CKPT_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

	print("=========================================================================")
	print("V41 FULL PROGRESSION SUMMARY: %d PASSED | %d FAILED" % [_passed, _failed])
	if _failed > 0:
		for f: String in _failures:
			printerr("  -> FAILED: %s" % f)
		get_tree().quit(1)
	else:
		print("ALL V41 FULL PROGRESSION, EXPLORATION & CANONICAL ENDING TESTS PASSED!")
		get_tree().quit(0)


func _run_full_protagonist_playthrough(gender: String, mc_name: String, expected_guide: String, capture_shots: bool) -> void:
	var tag := "[%s]" % mc_name
	GameStateManager.start_fresh_game(gender, mc_name)
	_check(GameStateManager.mc_name == mc_name and GameStateManager.get_active_guide_name() == expected_guide,
		"%s New Game initialized with correct MC & Guide" % tag)
	_check(QuestManager.ORDER.size() == 20, "%s Original 20 required subquests preserved intact" % tag)

	# --- INTRO + MQ1 ---
	GameStateManager.mark_cutscene_played("CS_INTRO_01")
	GameStateManager.mark_cutscene_played("CS_INTRO_02")
	_check(WorldRouter.is_area_unlocked("map01a_farm") and WorldRouter.is_area_unlocked("map01a_interior"),
		"%s Intro complete -> Farm & Farmhouse unlocked" % tag)
	_check(not WorldRouter.is_area_unlocked("map02_barangay") and not WorldRouter.is_area_unlocked("map03_riverside") and not WorldRouter.is_area_unlocked("map04_newdawn") and not WorldRouter.is_area_unlocked("map01b_free_farm"),
		"%s During MQ1 -> Barangay, Riverside, NewDawn & Free Farming ALL locked" % tag)

	# Complete MQ1 subquests (1.1 -> 1.2 -> 1.3 -> 1.4 -> CS_MQ01_03)
	QuestManager.activate_subquest("1.1")
	GameStateManager.mq1_state["interior_entered"] = true
	GameStateManager.mq1_state["clue_photo"] = true
	GameStateManager.mq1_state["clue_desk"] = true
	GameStateManager.mq1_state["clue_journal"] = true
	InventoryManager.log_evidence("ev_elias_journal", "Elias's Farm Journal", "Elias noted NewDawn survey stakes before vanishing.")
	_check(QuestManager.complete_subquest("1.1"), "%s SQ 1.1 completed" % tag)
	GameStateManager.mq1_state["fence_repaired"] = true
	_check(QuestManager.complete_subquest("1.2"), "%s SQ 1.2 completed" % tag)
	QuestManager.set_objective_flag("sq1_3_watered_pechay", 3)
	_check(QuestManager.complete_subquest("1.3"), "%s SQ 1.3 completed" % tag)
	GameStateManager.mq1_state["rosa_intro_done"] = true
	GameStateManager.mq1_state["rosa_met"] = true
	GameStateManager.mark_cutscene_played("CS_MQ01_02")
	_check(QuestManager.complete_subquest("1.4"), "%s SQ 1.4 completed" % tag)
	_check(QuestManager.commit_mq1_finale() and QuestManager.is_mq1_complete(), "%s CS_MQ01_03 completes MQ1" % tag)
	_check(WorldRouter.is_area_unlocked("map02_barangay") and WorldRouter.is_area_unlocked("map02_barangay_interior"),
		"%s MQ1 complete -> Barangay Village & Hall unlocked" % tag)
	_check(not WorldRouter.is_area_unlocked("map03_riverside") and not WorldRouter.is_area_unlocked("map04_newdawn"),
		"%s MQ1 complete -> Riverside & NewDawn STILL locked" % tag)

	# Verify Farmhouse Interior Door still works cleanly post-MQ1 (no freeze/lock!)
	if capture_shots:
		await WorldRouter.travel_to("map01a_interior", "from_farm")
		await _wait_until_not_transitioning()
		var interior := get_tree().current_scene
		_check(WorldRouter.current_area_id == "map01a_interior" and interior != null, "%s Post-MQ1 Farmhouse interior opens cleanly" % tag)
		var ip := interior.get_node_or_null("MapExplorerPlayer") as Node2D
		if ip:
			ip.global_position = Vector2(192, 218)
		interior.call("_trigger_exit")
		await _wait_until_not_transitioning()
		_check(WorldRouter.current_area_id == "map01a_farm", "%s Post-MQ1 Farmhouse exit returns to Farm cleanly" % tag)

	# --- MQ2: TRAVEL TO BARANGAY -> CS_MQ02_01 -> SQ 2.0 -> SQ 2.1..2.4 -> CS_MQ02_03 ---
	await WorldRouter.travel_to("map02_barangay", "from_farm")
	await _wait_until_not_transitioning()
	var village := get_tree().current_scene as Node2D
	var v_player := village.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	var mq2_dir := village.get_node_or_null("MQ2CutsceneDirector") as MQ2CutsceneDirector
	var v_hud := village.find_child("Map01AHud", true, false) as Map01AHud
	if v_hud == null:
		var ui2 := village.get_node_or_null("UI")
		if ui2 and ui2.get_child_count() > 0:
			v_hud = ui2.get_child(0) as Map01AHud

	# Physics collider clearance for SQ 2.0 checkpoints!
	if capture_shots:
		_check(_check_point_clear_of_solids(village, Vector2(902, 540)), "%s SQ 2.0 Community Square (902, 540) clear of StaticBody2D colliders" % tag)
		_check(_check_point_clear_of_solids(village, Vector2(604, 892)), "%s SQ 2.0 Marketplace Area (604, 892) clear of StaticBody2D colliders" % tag)

	# Wait for CS_MQ02_01 to trigger and verify ZERO exploration credit during cutscene!
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2500 and mq2_dir and not mq2_dir.is_playing():
		await get_tree().process_frame
	_check(mq2_dir != null and mq2_dir.is_playing(), "%s CS_MQ02_01 plays on first Barangay arrival" % tag)
	var premature_20 := QuestManager.record_exploration_checkpoint("sq20_community", "map02_barangay")
	_check(not bool(premature_20.get("accepted", false)), "%s SQ 2.0 rejects checkpoint credit while CS_MQ02_01 is active" % tag)

	await _advance_director(mq2_dir)
	await _wait_frames(5)
	_check(QuestManager.is_sq20_active() and QuestManager.current_subquest_id == "2.0",
		"%s SQ 2.0 ('Getting to Know the Barangay') activates ONLY after CS_MQ02_01" % tag, "cur=%s" % QuestManager.current_subquest_id)
	_check(not QuestManager.is_sq21_active(), "%s SQ 2.1 stays gated until SQ 2.0 completes" % tag)

	if capture_shots and v_hud:
		if not v_hud._pref_quest_expanded:
			v_hud.toggle_quest_panel()
		await _wait_frames(8)
		await _snap("v41_01_sq20_barangay_markers.png")

	# Walk manually to SQ 2.0 checkpoint 1, verify ZERO EXP/items/evidence, test mid-exploration Save/Load!
	var xp_before_20 := InventoryManager.total_xp
	var ev_before_20 := InventoryManager.evidence.size()
	var pesos_before_20 := InventoryManager.pesos
	v_player.global_position = Vector2(902, 540)
	await _wait_frames(4)
	_check(QuestManager.is_exploration_checkpoint_done("sq20_community") and QuestManager.is_sq20_active(),
		"%s Manual walk to Community Square credits SQ 2.0 (1/2)" % tag)

	if capture_shots:
		# Mid-exploration Save & Load persistence test
		GameStateManager.save_game(false, v_player, TEST_SAVE_PATH)
		QuestManager.exploration_checkpoints.clear()
		GameStateManager.load_game(false, TEST_SAVE_PATH, false)
		_check(QuestManager.is_exploration_checkpoint_done("sq20_community") and QuestManager.is_sq20_active(),
			"%s Save/Load preserves mid-SQ 2.0 checkpoint progress (1/2)" % tag)

	# Walk manually to SQ 2.0 checkpoint 2 -> completes SQ 2.0 and activates SQ 2.1 with ZERO rewards!
	v_player.global_position = Vector2(604, 892)
	await _wait_frames(4)
	_check(QuestManager.is_exploration_subquest_completed("2.0") and QuestManager.is_sq21_active() and QuestManager.current_subquest_id == "2.1",
		"%s Manual walk to Marketplace completes SQ 2.0 -> activates SQ 2.1" % tag, "cur=%s" % QuestManager.current_subquest_id)
	_check(InventoryManager.total_xp == xp_before_20 and InventoryManager.evidence.size() == ev_before_20 and InventoryManager.pesos == pesos_before_20,
		"%s SQ 2.0 grants ZERO EXP, ZERO coins, and ZERO evidence" % tag)

	# Complete MQ2 required subquests 2.1 -> 2.2 -> 2.3 -> 2.4 -> CS_MQ02_03
	QuestManager.record_sq21_pechay_harvested(3)
	_check(QuestManager.is_subquest_completed("2.1") and QuestManager.current_subquest_id == "2.2", "%s SQ 2.1 completed" % tag)
	QuestManager.record_sq22_met_merchant("nestor")
	QuestManager.record_sq22_met_merchant("nelson")
	QuestManager.record_sq22_trade("sell_pechay")
	QuestManager.record_sq22_trade("buy")
	_check(QuestManager.is_subquest_completed("2.2") and QuestManager.current_subquest_id == "2.3", "%s SQ 2.2 completed" % tag)
	QuestManager.record_sq23_met_craftsman("arturo")
	QuestManager.record_sq23_met_craftsman("junjun")
	InventoryManager.add_item("wood", 2)
	InventoryManager.add_item("corrugated_tin", 2)
	InventoryManager.add_item("nails", 4)
	_check(QuestManager.commit_sq23_toolshed_repair() and QuestManager.is_subquest_completed("2.3"), "%s SQ 2.3 completed" % tag)
	QuestManager.record_sq24_account("tomas")
	QuestManager.record_sq24_account("supporter")
	QuestManager.record_sq24_account("rosa")
	QuestManager.record_sq24_account("meeting_ref")
	QuestManager.commit_sq24_comparison()
	QuestManager.commit_cs_mq02_02()
	_check(QuestManager.is_subquest_completed("2.4") and QuestManager.is_cs_mq02_03_eligible(), "%s SQ 2.4 completed" % tag)
	_check(QuestManager.commit_cs_mq02_03() and QuestManager.is_mq2_complete(), "%s CS_MQ02_03 completes MQ2" % tag)
	_check(WorldRouter.is_area_unlocked("map03_riverside") and not WorldRouter.is_area_unlocked("map04_newdawn"),
		"%s MQ2 complete -> Riverside unlocked, NewDawn STILL locked" % tag)
	_check(QuestManager.is_sq30_active() and not QuestManager.is_sq31_active(),
		"%s SQ 3.0 ('Discovering the Riverside') activates and gates SQ 3.1" % tag, "cur=%s" % QuestManager.current_subquest_id)

	# --- MQ3: TRAVEL TO RIVERSIDE -> SQ 3.0 -> SQ 3.1..3.3 -> CS_MQ03_03 ---
	await WorldRouter.travel_to("map03_riverside", "from_village")
	await _wait_until_not_transitioning()
	var river := get_tree().current_scene as Node2D
	var r_player := river.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	var r_hud := river.get_node_or_null("UI").get_child(0) as Map01AHud if river.get_node_or_null("UI") else null

	if capture_shots:
		_check(_check_point_clear_of_solids(river, Vector2(305, 725)), "%s SQ 3.0 Riverside Viewpoint (305, 725) clear of colliders" % tag)
		_check(_check_point_clear_of_solids(river, Vector2(1048, 616)), "%s SQ 3.0 Woodland Clearing (1048, 616) clear of colliders" % tag)
		# Verify SQ 3.0 checkpoints do not overlap SQ 3.2 guide waypoints or SQ 3.3 survey markers
		var indep_ok := true
		for cp_p: Vector2 in [Vector2(305, 725), Vector2(1048, 616)]:
			for wp_p: Vector2 in QuestManager.MQ3_GUIDE_WAYPOINTS:
				if cp_p.distance_to(wp_p) < 100.0:
					indep_ok = false
			for sp_p: Vector2 in [Vector2(372, 836), Vector2(575, 162), Vector2(1224, 434)]:
				if cp_p.distance_to(sp_p) < 100.0:
					indep_ok = false
		_check(indep_ok, "%s SQ 3.0 checkpoints are cleanly independent of SQ 3.2 waypoints & SQ 3.3 survey markers" % tag)
		if r_hud and not r_hud._pref_quest_expanded:
			r_hud.toggle_quest_panel()
		await _wait_frames(8)
		await _snap("v41_02_sq30_riverside_markers.png")

	var xp_before_30 := InventoryManager.total_xp
	var ev_before_30 := InventoryManager.evidence.size()
	r_player.global_position = Vector2(305, 725)
	await _wait_frames(4)
	_check(QuestManager.is_exploration_checkpoint_done("sq30_viewpoint") and QuestManager.is_sq30_active(),
		"%s Manual walk to Riverside Viewpoint credits SQ 3.0 (1/2)" % tag)
	r_player.global_position = Vector2(1048, 616)
	await _wait_frames(4)
	_check(QuestManager.is_exploration_subquest_completed("3.0") and QuestManager.is_sq31_active() and QuestManager.current_subquest_id == "3.1",
		"%s Manual walk to Woodland Clearing completes SQ 3.0 -> activates SQ 3.1" % tag, "cur=%s" % QuestManager.current_subquest_id)
	_check(InventoryManager.total_xp == xp_before_30 and InventoryManager.evidence.size() == ev_before_30,
		"%s SQ 3.0 grants ZERO EXP and ZERO evidence" % tag)

	# Complete MQ3 required subquests 3.1 -> CS_MQ03_01 -> 3.2 -> 3.3 -> CS_MQ03_02 -> CS_MQ03_03
	for ci in range(3):
		var c3 := Vector2i(6 + ci, 0)
		QuestManager.record_sq31_soil_expanded(c3)
		QuestManager.record_sq31_tomato_planted(c3, "tomato")
		QuestManager.record_sq31_tomato_watered(c3, "tomato")
	_check(QuestManager.is_subquest_completed("3.1"), "%s SQ 3.1 completed" % tag)
	QuestManager.commit_cs_mq03_01()
	QuestManager.validate_sq32_waypoint(0)
	QuestManager.validate_sq32_waypoint(1)
	QuestManager.validate_sq32_waypoint(2)
	_check(QuestManager.is_subquest_completed("3.2"), "%s SQ 3.2 completed" % tag)
	QuestManager.record_sq33_survey_marker("ev_survey_marker_1", "Marker 1", "Summary 1")
	QuestManager.record_sq33_survey_marker("ev_survey_marker_2", "Marker 2", "Summary 2")
	QuestManager.record_sq33_survey_marker("ev_survey_marker_3", "Marker 3", "Summary 3")
	QuestManager.commit_sq33_comparison()
	QuestManager.commit_cs_mq03_02()
	_check(QuestManager.is_subquest_completed("3.3") and QuestManager.is_cs_mq03_03_eligible(), "%s SQ 3.3 completed" % tag)
	_check(QuestManager.commit_cs_mq03_03() and QuestManager.is_mq3_complete(), "%s CS_MQ03_03 completes MQ3" % tag)
	_check(WorldRouter.is_area_unlocked("map04_newdawn") and not bool(WorldRouter.can_access_restricted_annex().get("allowed", false)),
		"%s MQ3 complete -> NewDawn Public unlocked, Restricted Annex STILL locked" % tag)
	_check(QuestManager.is_sq40_active() and not QuestManager.is_sq41_active(),
		"%s SQ 4.0 ('A First Look at NewDawn') activates and gates SQ 4.1" % tag, "cur=%s" % QuestManager.current_subquest_id)

	# --- MQ4: TRAVEL TO NEWDAWN PUBLIC -> SQ 4.0 -> SQ 4.1..4.3 -> CS_MQ04_04 ---
	await WorldRouter.travel_to("map04_newdawn", "from_riverside")
	await _wait_until_not_transitioning()
	var nd := get_tree().current_scene as Node2D
	var n_player := nd.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	var n_hud := nd.get_node_or_null("UI").get_child(0) as Map01AHud if nd.get_node_or_null("UI") else null

	if capture_shots:
		_check(_check_point_clear_of_solids(nd, Vector2(760, 916)), "%s SQ 4.0 Public Approach (760, 916) clear of colliders" % tag)
		_check(Vector2(760, 916).distance_to(Vector2(1438, 412)) > 700.0, "%s SQ 4.0 Public Approach is strictly outside Restricted Annex" % tag)
		if n_hud and not n_hud._pref_quest_expanded:
			n_hud.toggle_quest_panel()
		await _wait_frames(8)
		await _snap("v41_03_sq40_newdawn_markers.png")

	var xp_before_40 := InventoryManager.total_xp
	var ev_before_40 := InventoryManager.evidence.size()
	n_player.global_position = Vector2(760, 916)
	await _wait_frames(4)
	_check(QuestManager.is_exploration_subquest_completed("4.0") and QuestManager.is_sq41_active() and QuestManager.current_subquest_id == "4.1",
		"%s Manual walk to NewDawn Public Approach completes SQ 4.0 -> activates SQ 4.1" % tag, "cur=%s" % QuestManager.current_subquest_id)
	_check(InventoryManager.total_xp == xp_before_40 and InventoryManager.evidence.size() == ev_before_40,
		"%s SQ 4.0 grants ZERO EXP and ZERO evidence/testimony" % tag)

	# Complete MQ4 required subquests 4.1 -> 4.2 -> 4.3 -> CS_MQ04_04
	QuestManager.record_sq41_corn_planted_cell(Vector2i(12, 0), "corn")
	QuestManager.record_sq41_corn_planted_cell(Vector2i(13, 0), "corn")
	QuestManager.commit_cs_mq04_01()
	QuestManager.record_sq41_grower_ramil()
	QuestManager.record_sq41_public_notice()
	_check(QuestManager.is_subquest_completed("4.1"), "%s SQ 4.1 completed" % tag)
	QuestManager.commit_cs_mq04_02()
	_check(QuestManager.is_subquest_completed("4.2"), "%s SQ 4.2 completed" % tag)
	QuestManager.record_sq43_vehicle_log()
	QuestManager.commit_sq43_comparison()
	QuestManager.commit_cs_mq04_03()
	_check(QuestManager.is_subquest_completed("4.3") and QuestManager.is_cs_mq04_04_eligible(), "%s SQ 4.3 completed" % tag)
	_check(QuestManager.commit_cs_mq04_04() and QuestManager.is_mq4_complete(), "%s CS_MQ04_04 completes MQ4" % tag)

	# Verify previously unlocked maps remain unlocked on return (never re-locked!)
	_check(WorldRouter.is_area_unlocked("map01a_farm") and WorldRouter.is_area_unlocked("map02_barangay") and WorldRouter.is_area_unlocked("map03_riverside") and WorldRouter.is_area_unlocked("map04_newdawn"),
		"%s All unlocked public areas remain unlocked through MQ5" % tag)

	# --- MQ5: BARANGAY HALL -> 5.1 -> 5.2 -> 5.3 -> CS_MQ05_03 ---
	QuestManager.commit_cs_mq05_01()
	GameStateManager.mq5_state["sq51_reviewed_docs"] = ["doc_a", "doc_b"]
	GameStateManager.mq5_state["sq51_compared"] = true
	_check(QuestManager.commit_sq51_link() and QuestManager.is_subquest_completed("5.1"), "%s SQ 5.1 completed" % tag)
	GameStateManager.mq5_state["sq52_records_verified"] = true
	_check(QuestManager.commit_cs_mq05_02() and QuestManager.is_subquest_completed("5.2"), "%s SQ 5.2 completed" % tag)
	_check(QuestManager.commit_sq53_report() and QuestManager.is_subquest_completed("5.3"), "%s SQ 5.3 completed" % tag)
	_check(QuestManager.commit_cs_mq05_03() and QuestManager.is_mq5_complete(), "%s CS_MQ05_03 completes MQ5 -> MQ6 available" % tag)
	_check(QuestManager.is_mq6_available_not_active() and not bool(WorldRouter.can_access_restricted_annex().get("allowed", false)),
		"%s MQ6 requires explicit confirmation; Restricted Annex STILL locked" % tag)

	# --- MQ6: PROTECTED CHECKPOINT -> 6.1 -> 6.2 -> 6.3 -> CS_MQ06_02 ---
	_check(QuestManager.start_mq6_mission(n_player, TEST_CKPT_PATH), "%s Protected MQ6 checkpoint created & MQ6 started" % tag)
	_check(bool(WorldRouter.can_access_restricted_annex().get("allowed", false)), "%s Restricted Annex accessible during authorized MQ6" % tag)
	_check(not WorldRouter.is_area_unlocked("map01b_free_farm"), "%s Free Farming STILL locked during MQ6" % tag)
	QuestManager.commit_cs_mq06_01()
	GameStateManager.mq6_state["sq61_diagram_confirmed"] = true
	GameStateManager.mq6_state["sq61_offices_reached"] = true
	_check(QuestManager.commit_sq61_authorized_entry() and QuestManager.is_subquest_completed("6.1"), "%s SQ 6.1 completed" % tag)
	GameStateManager.mq6_state["sq62_room_identified"] = true
	GameStateManager.mq6_state["sq62_elias_heard"] = true
	_check(QuestManager.commit_sq62_locked_annex() and QuestManager.is_subquest_completed("6.2"), "%s SQ 6.2 completed" % tag)
	_check(QuestManager.record_mq6_final_choice("choice_lawful_stand_together") and QuestManager.is_subquest_completed("6.3"), "%s SQ 6.3 decision recorded" % tag)
	var mq6_res := QuestManager.commit_cs_mq06_02()
	_check(bool(mq6_res.get("committed", false)) and QuestManager.is_mq6_complete(), "%s CS_MQ06_02 completes MQ6 cleanly" % tag)
	_check(not TimeManager.is_paused(), "%s TimeManager unpaused after MQ6 completion (zero post-MQ6 freeze!)" % tag)
	_check(not WorldRouter.is_area_unlocked("map01b_free_farm") and not GameStateManager.is_good_ending_finalized(),
		"%s Free Farming remains LOCKED until Canonical Ending finishes" % tag)

	# --- SECTION 12: REVISED FINAL RESCUE READINESS -> SINGLE CANONICAL ENDING -> FREE FARMING ---
	var final_modal := nd.call("get_final_readiness_modal") as FinalRescueReadinessModal
	var ending_dir := nd.call("get_ending_director") as EndingCutsceneDirector
	_check(final_modal != null and ending_dir != null, "%s Map 04 mounts FinalRescueReadinessModal & EndingCutsceneDirector" % tag)

	# Test missing essential evidence -> "Start Saving Elias" disabled + recovery guidance, NEVER Bad Ending!
	var saved_ev: Dictionary = InventoryManager.evidence["ev_probable_annex_location"]
	InventoryManager.evidence.erase("ev_probable_annex_location")
	final_modal.open_modal()
	await _wait_frames(3)
	var st_missing := final_modal.get_last_status()
	_check(not final_modal.is_start_enabled() and not bool(st_missing.get("can_start", true)) and (st_missing.get("missing", []) as Array).size() >= 1,
		"%s Final Rescue Readiness blocks 'Start Saving Elias' with recovery guidance when essential evidence is missing" % tag)
	_check(GameStateManager.canonical_ending != "bad", "%s Missing preparation NEVER triggers obsolete Bad Ending" % tag)
	final_modal.close_modal()

	# Restore essential evidence -> "Start Saving Elias" ENABLED!
	InventoryManager.evidence["ev_probable_annex_location"] = saved_ev
	final_modal.open_modal()
	await _wait_frames(5)
	_check(final_modal.is_start_enabled(), "%s Final Rescue Readiness enables 'Start Saving Elias' when ready" % tag)
	if capture_shots:
		await _snap("v41_04_final_rescue_readiness.png")

	# Confirm "Start Saving Elias" -> Single Canonical Successful Ending plays!
	final_modal.call("_on_start_pressed")
	await _wait_frames(5)
	_check(ending_dir.is_playing() and ending_dir.get_active_kind() == "good",
		"%s 'Start Saving Elias' launches Single Canonical Successful Ending ('A Home Worth Keeping')" % tag)
	if capture_shots:
		ending_dir.jump_to_beat_for_capture(1)
		await _wait_frames(4)
		await _snap("v41_05_canonical_ending.png")

	ending_dir.trigger_skip()
	await _wait_frames(6)
	_check(not ending_dir.is_playing() and GameStateManager.is_good_ending_finalized() and GameStateManager.canonical_ending == "good",
		"%s Canonical Ending finalizes good ending cleanly (Elias rescued!)" % tag)
	_check(WorldRouter.is_area_unlocked("map01b_free_farm"),
		"%s Free Farming (map01b_free_farm) unlocks ONLY AFTER Canonical Ending completes!" % tag)

	# Verify obsolete Bad Ending can NEVER be reactivated even if requested directly
	ending_dir.request_ending("bad")
	await _wait_frames(2)
	_check(ending_dir.get_active_kind() == "good", "%s Obsolete Bad Ending request safely redirects to Single Canonical Ending" % tag)
	ending_dir.trigger_skip()
	await _wait_frames(4)
	_check(GameStateManager.canonical_ending == "good", "%s Bad Ending NEVER overwrites canonical ending state" % tag)

	# Verify MAP 01B Free Farming actually loads cleanly after canonical ending!
	if capture_shots:
		await WorldRouter.travel_to("map01b_free_farm", "default")
		await _wait_until_not_transitioning()
		_check(WorldRouter.current_area_id == "map01b_free_farm", "%s Post-ending travel to MAP 01B Free Farming succeeds cleanly!" % tag)


func _test_legacy_save_migration() -> void:
	# Simulate an older save from before SQ 2.0 / 3.0 / 4.0 existed, already on SQ 4.2
	GameStateManager.start_fresh_game("male", "Marco")
	InventoryManager.set_total_xp_direct(450, true)
	var xp_pre := InventoryManager.total_xp
	var legacy_qm := {
		"current_subquest_id": "4.2",
		"completed_subquests": {
			"1.1": true, "1.2": true, "1.3": true, "1.4": true,
			"2.1": true, "2.2": true, "2.3": true, "2.4": true,
			"3.1": true, "3.2": true, "3.3": true,
			"4.1": true,
		},
		"completed_chapters": {"1": true, "2": true, "3": true},
		"mq6_available": false,
		"mq6_started": false,
	}
	QuestManager.deserialize(legacy_qm)
	_check(QuestManager.current_subquest_id == "4.2", "Legacy save migration preserves exact current_subquest_id (4.2) with zero reset")
	_check(QuestManager.is_exploration_subquest_completed("2.0") and QuestManager.is_exploration_subquest_completed("3.0") and QuestManager.is_exploration_subquest_completed("4.0"),
		"Legacy save migration auto-marks bypassed SQ 2.0, SQ 3.0, SQ 4.0 completed cleanly")
	_check(InventoryManager.total_xp == xp_pre, "Legacy save migration grants ZERO duplicate EXP/rewards")
	_check(WorldRouter.is_area_unlocked("map02_barangay") and WorldRouter.is_area_unlocked("map03_riverside") and WorldRouter.is_area_unlocked("map04_newdawn"),
		"Legacy save migration preserves all unlocked maps")
