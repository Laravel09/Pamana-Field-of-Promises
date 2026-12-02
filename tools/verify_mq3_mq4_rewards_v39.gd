extends Node
## PAMANA V3.9 Comprehensive Live Runtime Verification Suite:
##   1. Shared Main Quest Reward Table (MQ1–MQ6), Cumulative EXP Curve (L1–L7),
##      Automatic Level-Up Coins, Multi-Level Jumps, Duplicate Prevention,
##      Full-Satchel Pending Delivery & Historical Save Migration
##   2. Complete Live MQ3 ("Whispers Along the River") for Male (Marco/Maya) & Female (Lia/Miko)
##   3. Complete Live MQ4 ("Shadows Behind NewDawn") & MQ5 Handoff for Male & Female
##   4. Polished Clue Inspection Window, Evidence Journal Manual Comparisons & 4-Stage HUD Celebration

const SCRATCH_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch"

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run_all")


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % msg)
	else:
		_failed += 1
		_failures.append(msg)
		printerr("[FAIL] %s" % msg)


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("%s/%s" % [SCRATCH_DIR, filename])


func _advance_cutscene_to_end(dir_node: Node, max_steps: int = 160) -> void:
	var guard := 0
	while dir_node and is_instance_valid(dir_node) and bool(dir_node.call("is_playing")) and guard < max_steps:
		guard += 1
		if dir_node.has_method("advance_step"):
			dir_node.call("advance_step")
		await get_tree().create_timer(0.035).timeout


func _run_all() -> void:
	print("=== PAMANA V3.9 LIVE VERIFICATION — MQ3, MQ4, CLUE UI & PROGRESSIVE REWARDS ===")
	SettingsManager.set("text_speed", "instant")

	await _test_reward_and_leveling_system()
	await _test_mq3_live_male_and_female()
	await _test_mq4_live_male_and_female()

	print("===============================================================================")
	print("[V39 VERIFY] SUMMARY: %d PASS | %d FAIL" % [_passed, _failed])
	print("===============================================================================")
	if _failed > 0:
		for f: String in _failures:
			printerr("  -> FAILED: %s" % f)
		get_tree().quit(1)
	else:
		get_tree().quit(0)


func _test_reward_and_leveling_system() -> void:
	print("\n--- SECTION A: SHARED REWARDS, CUMULATIVE EXP, LEVEL-UPS & MIGRATION ---")
	# 1. Verify exact MQ1-MQ6 reward table totals 1,350 EXP with zero placeholders
	var total_mq_exp := 0
	var all_real_items := true
	for ch in range(1, 7):
		var cfg := QuestManager.get_chapter_reward_config(ch)
		total_mq_exp += int(cfg.get("exp", 0))
		for it: Variant in cfg.get("items", []) as Array:
			var iid := str((it as Dictionary).get("id", ""))
			if iid.is_empty() or not InventoryManager.ITEM_DISPLAY_NAMES.has(iid):
				all_real_items = false
	_check(total_mq_exp == 1350, "MQ1–MQ6 chapter reward table totals exactly 1,350 EXP (got %d)" % total_mq_exp)
	_check(all_real_items, "All MQ1–MQ6 chapter reward items use real approved InventoryManager item IDs")

	# 2. Verify cumulative thresholds L1..L7 and exact coin rewards (total 425)
	var expected_exp := {1: 0, 2: 100, 3: 250, 4: 450, 5: 700, 6: 1000, 7: 1350}
	var expected_coins := {2: 25, 3: 40, 4: 60, 5: 80, 6: 100, 7: 120}
	var thr_ok := true
	var coin_sum := 0
	for lv in range(1, 8):
		if InventoryManager.get_cumulative_exp_for_level(lv) != int(expected_exp[lv]):
			thr_ok = false
		if lv >= 2:
			var c := InventoryManager.get_level_coin_reward(lv)
			coin_sum += c
			if c != int(expected_coins[lv]):
				thr_ok = false
	_check(thr_ok and coin_sum == 425, "Cumulative thresholds L1–L7 & coin rewards (total 425) match exact specification")

	# 3. Single large EXP grant triggers multi-level jump (L1 -> L4), grants 25+40+60=125 coins, preserves 50 overflow EXP
	GameStateManager.start_fresh_game("male", "Marco")
	var start_pesos := InventoryManager.pesos
	var exp_res := InventoryManager.add_exp(500, "multi_jump_test", false)
	_check(InventoryManager.farming_level == 4 and InventoryManager.total_xp == 500 and InventoryManager.farming_xp == 50,
		"Multi-level jump (+500 EXP): L1->L4, total=500, overflow=50 (lv=%d, xp=%d)" % [InventoryManager.farming_level, InventoryManager.farming_xp])
	_check(InventoryManager.pesos == start_pesos + 125 and int(exp_res["total_coins_granted"]) == 125,
		"Multi-level jump automatically granted 25+40+60=125 coins once")
	_check((exp_res["level_ups"] as Array).size() == 3, "Multi-level jump recorded all 3 sequential level-up transitions")

	# 4. Non-quest farming EXP preserved & reaches L7 cleanly across all 6 chapters
	GameStateManager.start_fresh_game("female", "Lia")
	InventoryManager.add_farming_xp(25) # Non-quest farming EXP
	var pesos_before_all := InventoryManager.pesos
	for ch in range(1, 7):
		var g1 := QuestManager.grant_chapter_completion_rewards(ch)
		var g2 := QuestManager.grant_chapter_completion_rewards(ch) # Duplicate attempt MUST be rejected
		if ch == 1:
			_check(bool(g1["granted"]) and not bool(g2["granted"]) and bool(g2["already_claimed"]),
				"Chapter reward grants once-only & rejects duplicate claim cleanly")
	_check(InventoryManager.total_xp == 1375 and InventoryManager.farming_level == 7 and InventoryManager.farming_xp == 25,
		"All 6 MQ rewards (1350) + 25 farming EXP -> Level 7 with 25 overflow preserved (lv=%d, total=%d)" % [InventoryManager.farming_level, InventoryManager.total_xp])
	_check(InventoryManager.pesos == pesos_before_all + 425, "All L2–L7 coin bonuses granted exactly once (+425 pesos)")
	_check(not InventoryManager.good_ending_unlocked and not bool(WorldRouter.can_access_free_farming().get("allowed", false)),
		"MQ6 reward grant does NOT prematurely unlock endings or Free Farming")

	# 5. Full-satchel pending delivery queue + persistence across save/load + later automatic redemption
	GameStateManager.start_fresh_game("male", "Marco")
	var corn_before := InventoryManager.get_item_count("seed_corn")
	InventoryManager.debug_force_satchel_full = true
	var p_res := QuestManager.grant_chapter_completion_rewards(3)
	_check(bool(p_res["granted"]) and bool(p_res["has_pending_items"]) and InventoryManager.pending_rewards.size() == 1,
		"Full satchel queues MQ3 corn seeds in pending_rewards without losing them")
	_check(InventoryManager.get_item_count("seed_corn") == corn_before, "Pending item not falsely added while satchel full")
	var pend_save := "user://test_v39_pending.json"
	GameStateManager.save_game(false, null, pend_save)
	GameStateManager.start_fresh_game("female", "Lia")
	GameStateManager.load_game(false, pend_save, false)
	_check(InventoryManager.pending_rewards.size() == 1 and InventoryManager.has_claimed_chapter_reward(3),
		"Pending rewards and claimed chapter flags persist cleanly across save/load")
	InventoryManager.debug_force_satchel_full = false
	var delivered := InventoryManager.try_deliver_pending_rewards()
	_check(delivered.size() == 1 and InventoryManager.pending_rewards.is_empty() and InventoryManager.get_item_count("seed_corn") == corn_before + 4,
		"Pending MQ3 corn seeds (+4) automatically deliver cleanly when satchel space opens")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(pend_save))

	# 6. Safe Historical Save Migration (legacy save without total_xp / claimed_* never double-grants or resets level)
	var legacy_save := {
		"schema_version": 3,
		"mc_gender": "male",
		"mc_name": "Marco",
		"has_chosen_protagonist": true,
		"prologue_completed": true,
		"area_id": "map02_barangay",
		"time": {"day": 4, "minutes": 540.0},
		"inventory": {
			"pesos": 310,
			"farming_level": 3,
			"farming_xp": 20,
			"selected_slot": 0,
			"items": {"seed_pechay": 5, "seed_tomato": 5},
			"evidence": {},
			"good_ending_unlocked": false,
		},
		"quests": {
			"current_subquest_id": "3.1",
			"completed_subquests": {"1.1": true, "1.2": true, "1.3": true, "1.4": true, "2.1": true, "2.2": true, "2.3": true, "2.4": true},
			"completed_chapters": {"1": true, "2": true},
		},
		"discovered_areas": ["map01a_farm", "map02_barangay", "map03_riverside"],
	}
	GameStateManager.apply_serialized_state(legacy_save, false)
	_check(InventoryManager.farming_level == 3 and InventoryManager.total_xp == 270 and InventoryManager.farming_xp == 20,
		"Legacy save migration preserves Level 3 + 20 relative XP (total_xp=270)")
	_check(InventoryManager.pesos == 310 and InventoryManager.has_claimed_chapter_reward(1) and InventoryManager.has_claimed_chapter_reward(2),
		"Legacy save migration marks MQ1 & MQ2 claimed without retroactively double-granting coins or items")


func _test_mq3_live_male_and_female() -> void:
	print("\n--- SECTION B: LIVE MQ3 WALKTHROUGH (MALE MARCO+MAYA & FEMALE LIA+MIKO) ---")
	# Male playthrough (full live Map 01A + Map 03 + Clue Inspection + 4-stage HUD celebration)
	GameStateManager.setup_mq3_preview_handoff("male", "Marco")
	WorldRouter.pending_spawn_tag = "default"
	var map1_scene := load("res://world/map01a_family_farm.tscn") as PackedScene
	var map1 := map1_scene.instantiate()
	add_child(map1)
	await get_tree().process_frame
	await get_tree().process_frame

	var farm_grid := map1.get_node_or_null("FarmPlotGrid") as FarmPlotGrid
	_check(farm_grid != null and QuestManager.is_sq31_active(), "MAP 01A loaded with SQ 3.1 active")

	# Wrong bed (Plot 5 starter bed) and wrong crop (Pechay) MUST NOT credit SQ 3.1
	var bad_cell := Vector2i(1, 0)
	farm_grid.interact_cell(bad_cell, {"id": "tool_hoe", "kind": "tool"})
	var r_bad_soil := QuestManager.record_sq31_soil_expanded(bad_cell)
	_check(not bool(r_bad_soil["accepted"]), "SQ 3.1 rejects starter Plot 5 tile for soil expansion")

	var good_cells: Array[Vector2i] = [Vector2i(6, 0), Vector2i(7, 0), Vector2i(8, 0)]
	var r_wrong_crop := QuestManager.record_sq31_tomato_planted(good_cells[0], "pechay")
	_check(not bool(r_wrong_crop["accepted"]), "SQ 3.1 rejects wrong crop (pechay) for tomato requirement")

	# Manually expand 3 Plot 6 cells, plant 3 distinct tomatoes, water all 3 (reject duplicate watering)
	for gc: Vector2i in good_cells:
		InventoryManager.select_slot(0) # Hoe
		map1.call("_use_selected_tool_at", farm_grid.get_cell_center(gc))
	var c31_after_till := QuestManager.get_sq31_progress_counts()
	_check(int(c31_after_till["soil"]) == 3 and int(c31_after_till["planted"]) == 0,
		"SQ 3.1 tracks soil expansion independently (3/3 tilled, 0/3 planted)")

	InventoryManager.equip_seed_on_slot(3, "tomato", "Kamatis Seed")
	for gc: Vector2i in good_cells:
		InventoryManager.select_slot(3)
		map1.call("_use_selected_tool_at", farm_grid.get_cell_center(gc))
	var c31_after_plant := QuestManager.get_sq31_progress_counts()
	_check(int(c31_after_plant["planted"]) == 3 and int(c31_after_plant["watered"]) == 0 and not QuestManager.is_subquest_completed("3.1"),
		"SQ 3.1 tracks tomato planting independently (3/3 planted, 0/3 watered, not complete yet)")

	# Duplicate watering on cell 0 must NOT advance watered count beyond 1
	InventoryManager.select_slot(1) # Watering Can
	map1.call("_use_selected_tool_at", farm_grid.get_cell_center(good_cells[0]))
	var dup_w := QuestManager.record_sq31_tomato_watered(good_cells[0], "tomato")
	_check(not bool(dup_w["accepted"]) and int(dup_w["count"]) == 1, "SQ 3.1 rejects duplicate watering on same tomato cell")
	map1.call("_use_selected_tool_at", farm_grid.get_cell_center(good_cells[1]))
	map1.call("_use_selected_tool_at", farm_grid.get_cell_center(good_cells[2]))
	_check(QuestManager.is_subquest_completed("3.1") and QuestManager.is_cs_mq03_01_eligible(),
		"SQ 3.1 completes cleanly after 3 distinct watered tomatoes (no mature harvest or sleep required)")
	map1.queue_free()
	await get_tree().process_frame

	# Load live MAP 03 Riverside & Forest (Male MC -> Maya guide!)
	TimeManager.current_minutes = 600.0 # Daytime
	var map3_scene := load("res://world/map03_riverside_forest.tscn") as PackedScene
	var map3 := map3_scene.instantiate()
	add_child(map3)
	await get_tree().process_frame
	await get_tree().process_frame

	var dir3 := map3.call("get_cutscene_director") as MQ3CutsceneDirector
	var coord3 := map3.get("_npc_coord") as NpcSceneCoordinator
	var p3 := map3.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	var hud3 := map3.get("_hud") as Map01AHud
	var guide3 := coord3.get_npc("riverside_guide") if coord3 else null
	_check(dir3 != null and guide3 != null and guide3.char_id == "PAM-MAYA", "MAP 03 Male MC spawns approved guide Maya (PAM-MAYA)")
	_check(not WorldRouter.is_area_unlocked("map04_newdawn"), "NewDawn remains locked during MQ3")

	# Trigger CS_MQ03_01 by explicit guide interaction
	p3.global_position = guide3.global_position + Vector2(-36, 0)
	map3.call("_handle_interact")
	await get_tree().process_frame
	_check(dir3.is_playing() and dir3.get_current_scene_id() == "CS_MQ03_01", "Interacting with Maya launches CS_MQ03_01")
	await _advance_cutscene_to_end(dir3)
	_check(not dir3.is_playing() and QuestManager.is_sq32_active() and int(GameStateManager.mq3_state["guide_waypoint_index"]) == 0,
		"CS_MQ03_01 completes cleanly -> activates SQ 3.2 at waypoint 0/3 without crediting a waypoint")

	# Test SQ 3.2 guide waits when player lags behind, then validates waypoint when BOTH arrive
	p3.global_position = Vector2(120, 594) # Keep player far behind
	Engine.time_scale = 3.0
	var wait_seen := false
	for _f in range(180):
		await get_tree().physics_frame
		if guide3.is_waiting_for_player():
			wait_seen = true
			break
	Engine.time_scale = 1.0
	_check(wait_seen, "SQ 3.2 guide pauses & waits ('Take your time. I'll wait here.') when player falls behind")
	_check(int(GameStateManager.mq3_state["guide_waypoint_index"]) == 0, "SQ 3.2 waypoint NOT credited while player is far away")

	# Move player alongside guide to validate Waypoint 1/3, then test save/load persistence mid-tour!
	guide3.global_position = QuestManager.MQ3_GUIDE_WAYPOINTS[0]
	p3.global_position = QuestManager.MQ3_GUIDE_WAYPOINTS[0] + Vector2(-28, 0)
	for _f in range(8):
		await get_tree().physics_frame
	_check(int(GameStateManager.mq3_state["guide_waypoint_index"]) == 1, "SQ 3.2 validates Waypoint 1/3 when both guide and player arrive")

	var tour_save := "user://test_v39_sq32_tour.json"
	GameStateManager.save_game(false, p3, tour_save)
	map3.queue_free()
	await get_tree().process_frame
	GameStateManager.load_game(false, tour_save, false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tour_save))
	_check(QuestManager.is_sq32_active() and int(GameStateManager.mq3_state["guide_waypoint_index"]) == 1,
		"SQ 3.2 mid-tour save/load preserves exact waypoint index (1/3)")

	# Re-enter MAP 03 and finish waypoints 2 & 3
	map3 = map3_scene.instantiate()
	add_child(map3)
	await get_tree().process_frame
	await get_tree().process_frame
	dir3 = map3.call("get_cutscene_director") as MQ3CutsceneDirector
	coord3 = map3.get("_npc_coord") as NpcSceneCoordinator
	p3 = map3.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	hud3 = map3.get("_hud") as Map01AHud
	guide3 = coord3.get_npc("riverside_guide") if coord3 else null
	_check(guide3 != null and guide3.mode == PamanaNPC.BehaviorMode.GUIDED_TOUR, "Resumed MAP 03 restores guide tour cleanly from saved waypoint")

	for wp_i in [1, 2]:
		guide3.global_position = QuestManager.MQ3_GUIDE_WAYPOINTS[wp_i]
		p3.global_position = QuestManager.MQ3_GUIDE_WAYPOINTS[wp_i] + Vector2(-24, 0)
		for _f in range(8):
			await get_tree().physics_frame
	_check(QuestManager.is_sq33_active() and QuestManager.is_subquest_completed("3.2"),
		"SQ 3.2 completes after all 3 dual-validated waypoints -> activates SQ 3.3")

	# SQ 3.3: Inspect marker 1 -> verify Clue Inspection Window + screenshot + repeat already_examined + early compare rejection
	var sp1: Vector2 = (map3.SURVEY_POINTS[0] as Dictionary)["pos"] as Vector2
	p3.global_position = sp1 + Vector2(0, 32)
	map3.call("_handle_interact")
	await get_tree().process_frame
	var clue_m := hud3.get_clue_modal()
	_check(clue_m != null and clue_m.visible and QuestManager.get_sq33_survey_count() == 1,
		"SQ 3.3 marker 1 opens polished Clue Inspection Window & records 1/3")
	await _snap("v39_01_clue_inspection_survey.png")
	clue_m.close_modal()
	await get_tree().process_frame

	# Repeat inspection on marker 1 -> already_examined == true & count stays 1/3
	map3.call("_handle_interact")
	await get_tree().process_frame
	_check(bool(clue_m.get_last_payload().get("already_examined", false)) and QuestManager.get_sq33_survey_count() == 1,
		"Repeat inspection shows Already Examined state & never double-counts")
	clue_m.close_modal()
	await get_tree().process_frame

	# Early Journal comparison BEFORE 3/3 markers MUST fail
	var j_modal := hud3.get_journal_modal()
	j_modal.open_modal(1)
	var early_cmp := j_modal.trigger_active_case_comparison()
	_check(not bool(early_cmp["ok"]), "SQ 3.3 manual Journal comparison rejects incomplete clue set (1/3)")
	j_modal.close_modal()
	await get_tree().process_frame

	# Inspect markers 2 & 3
	for m_i in [1, 2]:
		var sp_p: Vector2 = (map3.SURVEY_POINTS[m_i] as Dictionary)["pos"] as Vector2
		p3.global_position = sp_p + Vector2(0, 32)
		map3.call("_handle_interact")
		await get_tree().process_frame
		if clue_m.visible:
			clue_m.close_modal()
			await get_tree().process_frame
	_check(QuestManager.get_sq33_survey_count() == 3, "SQ 3.3 records all 3 distinct survey landmarks (3/3)")

	# Manual Journal comparison now succeeds and launches CS_MQ03_02!
	j_modal.open_modal(1)
	var ok_cmp := j_modal.trigger_active_case_comparison()
	await get_tree().process_frame
	_check(bool(ok_cmp["ok"]) and dir3.is_playing() and dir3.get_current_scene_id() == "CS_MQ03_02",
		"SQ 3.3 manual Journal comparison launches CS_MQ03_02 ('Connecting the Marks')")
	await _advance_cutscene_to_end(dir3)
	_check(InventoryManager.evidence.has("ev_riverside_survey_anomaly") and QuestManager.is_subquest_completed("3.3") and QuestManager.is_cs_mq03_03_eligible(),
		"CS_MQ03_02 records survey anomaly once, completes SQ 3.3 & enables CS_MQ03_03 finale")
	_check(not InventoryManager.evidence.has("ev_abduction_corroborated"), "MQ3 makes ZERO premature abduction claims")

	# Trigger CS_MQ03_03 finale -> verify MQ3 reward (200 EXP + 4 corn) once, Level 3 -> Level 4 (+60 coins), NewDawn unlock, 4-Stage HUD Celebration!
	var corn_pre3 := InventoryManager.get_item_count("seed_corn")
	var xp_pre3 := InventoryManager.total_xp
	var pesos_pre3 := InventoryManager.pesos
	p3.global_position = Vector2(1180, 224)
	map3.call("_handle_interact")
	await get_tree().process_frame
	_check(dir3.is_playing() and dir3.get_current_scene_id() == "CS_MQ03_03", "Riverside completion marker launches CS_MQ03_03 ('Beyond the River')")
	await _advance_cutscene_to_end(dir3)
	_check(QuestManager.is_mq3_complete() and WorldRouter.is_area_unlocked("map04_newdawn") and QuestManager.is_sq40_active(),
		"CS_MQ03_03 completes MQ3, unlocks public NewDawn approach & activates SQ 4.0")
	var r40 := QuestManager.record_exploration_checkpoint("sq40_public_approach", "map04_newdawn")
	_check(bool(r40.get("completed", false)) and QuestManager.is_sq41_active(),
		"SQ 4.0 public NewDawn exploration completes and activates SQ 4.1")
	_check(InventoryManager.total_xp == xp_pre3 + 200 and InventoryManager.get_item_count("seed_corn") == corn_pre3 + 4,
		"MQ3 granted +200 EXP and +4 Corn Seeds once")
	_check(InventoryManager.farming_level == 4 and InventoryManager.pesos == pesos_pre3 + 60,
		"MQ3 EXP crossed Level 4 (450 EXP) and automatically granted +60 coins")

	# Capture & verify 4-Stage Sequential Celebration Banner order!
	Engine.time_scale = 5.0
	var captured_reward_shot := false
	for _i in range(1200):
		await get_tree().process_frame
		var hist := hud3.get_celebration_history()
		if not captured_reward_shot and hist.size() == 2:
			Engine.time_scale = 1.0
			await get_tree().create_timer(0.45).timeout
			await _snap("v39_02_hud_reward_celebration.png")
			captured_reward_shot = true
			Engine.time_scale = 5.0
		if not hud3.is_celebration_active() and hist.size() >= 4:
			break
	Engine.time_scale = 1.0
	var seq := hud3.get_celebration_history()
	_check(seq == ["main_quest_completed", "quest_rewards", "level_up", "next_guidance"],
		"4-Stage Sequential Celebration played in exact order: %s" % str(seq))
	map3.queue_free()
	await get_tree().process_frame

	# Female MC (Lia + Miko) Skip-Parity Verification for MQ3
	GameStateManager.setup_mq3_preview_handoff("female", "Lia")
	QuestManager.commit_sq31_tomatoes_planted()
	map3 = map3_scene.instantiate()
	add_child(map3)
	await get_tree().process_frame
	await get_tree().process_frame
	dir3 = map3.call("get_cutscene_director") as MQ3CutsceneDirector
	coord3 = map3.get("_npc_coord") as NpcSceneCoordinator
	guide3 = coord3.get_npc("riverside_guide") if coord3 else null
	_check(guide3 != null and guide3.char_id == "PAM-MIKO", "MAP 03 Female MC spawns approved guide Miko (PAM-MIKO)")
	dir3.request_scene("CS_MQ03_01", false)
	await get_tree().process_frame
	dir3.trigger_skip()
	await get_tree().process_frame
	_check(QuestManager.is_sq32_active() and not dir3.is_playing(), "Female MC CS_MQ03_01 skip parity activates SQ 3.2 cleanly")
	for wi in range(3):
		QuestManager.validate_sq32_waypoint(wi)
	for pt: Dictionary in map3.SURVEY_POINTS:
		QuestManager.record_sq33_survey_marker(str(pt["ev_id"]), str(pt["ev_title"]), str(pt["ev_summary"]))
	QuestManager.commit_sq33_comparison()
	dir3.request_scene("CS_MQ03_02", false)
	await get_tree().process_frame
	dir3.trigger_skip()
	await get_tree().process_frame
	dir3.request_scene("CS_MQ03_03", false)
	await get_tree().process_frame
	dir3.trigger_skip()
	await get_tree().process_frame
	_check(QuestManager.is_mq3_complete() and InventoryManager.has_claimed_chapter_reward(3) and InventoryManager.farming_level == 4,
		"Female MC CS_MQ03_03 skip parity grants MQ3 reward once & reaches Level 4")
	map3.queue_free()
	await get_tree().process_frame


func _test_mq4_live_male_and_female() -> void:
	print("\n--- SECTION C: LIVE MQ4 WALKTHROUGH & MQ5 HANDOFF (MALE & FEMALE) ---")
	GameStateManager.setup_mq4_preview_handoff("male", "Marco")
	# 1. SQ 4.1: Plant 2 corn on Farm (wrong crop rejected; no mature harvest or watering gate)
	var bad_c := QuestManager.record_sq41_corn_planted_cell(Vector2i(12, 0), "tomato")
	_check(not bool(bad_c["accepted"]), "SQ 4.1 rejects wrong crop (tomato) for corn requirement")
	QuestManager.record_sq41_corn_planted_cell(Vector2i(12, 0), "corn")
	_check(not QuestManager.is_cs_mq04_01_eligible(), "SQ 4.1 holds Dario cutscene after only 1/2 corn planted")
	QuestManager.record_sq41_corn_planted_cell(Vector2i(13, 0), "corn")
	_check(QuestManager.is_cs_mq04_01_eligible() and not QuestManager.is_subquest_completed("4.1"),
		"SQ 4.1 enables Dario cutscene immediately after 2/2 corn planted (no harvest/watering gate)")

	# 2. Load MAP 02 Barangay Village at NIGHT (8:30 PM, past normal indoor retirement!) to verify schedule overrides keep Dario, Ramil & Nico accessible without duplicates!
	TimeManager.current_minutes = 1230.0 # 8:30 PM night (after normal indoor retirement, before 11 PM mandatory sleep)
	var map2_scene := load("res://world/map02_barangay_village.tscn") as PackedScene
	var map2 := map2_scene.instantiate()
	add_child(map2)
	await get_tree().process_frame
	await get_tree().process_frame

	var dir4 := map2.call("get_mq4_director") as MQ4CutsceneDirector
	var coord2 := map2.get("_npc_coord") as NpcSceneCoordinator
	var p2 := map2.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	var dario := coord2.get_npc("dario_reyes") if coord2 else null
	var ramil := coord2.get_npc("ramil_santos") if coord2 else null
	_check(dir4 != null and dario != null and dario.is_present and ramil != null and ramil.is_present,
		"SQ 4.1 schedule override keeps Dario & Ramil safely accessible on MAP 02")

	# Interact with Dario -> launches CS_MQ04_01
	p2.global_position = dario.global_position + Vector2(-28, 0)
	map2.call("_handle_interact")
	await get_tree().process_frame
	_check(dir4.is_playing() and dir4.get_current_scene_id() == "CS_MQ04_01", "Interacting with Dario launches CS_MQ04_01")
	await _advance_cutscene_to_end(dir4)
	_check(bool(GameStateManager.mq4_state["account_dario"]) and not QuestManager.is_subquest_completed("4.1"),
		"CS_MQ04_01 records Dario's account once without prematurely completing SQ 4.1")

	# Interact with Ramil Santos -> records affected grower account
	p2.global_position = ramil.global_position + Vector2(-28, 0)
	map2.call("_handle_interact")
	await get_tree().process_frame
	var dlg2 := map2.get("_dialogue") as PamanaDialogueBox
	if dlg2 and dlg2.is_dialogue_active():
		dlg2.visible = false
		dlg2.set("_active", false)
	_check(bool(GameStateManager.mq4_state["account_ramil"]) and not QuestManager.is_subquest_completed("4.1"),
		"Speaking with Ramil Santos records grower account (still awaiting public notice)")
	map2.queue_free()
	await get_tree().process_frame

	# 3. Load MAP 04 NewDawn -> Public Noticeboard completes SQ 4.1; Restricted Annex remains locked!
	var map4_scene := load("res://world/map04_newdawn_site.tscn") as PackedScene
	var map4 := map4_scene.instantiate()
	add_child(map4)
	await get_tree().process_frame
	await get_tree().process_frame
	var p4 := map4.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	var hud4 := map4.get("_hud") as Map01AHud
	_check(not bool(WorldRouter.can_access_restricted_annex().get("allowed", false)),
		"NewDawn Restricted Annex remains strictly locked during MQ4")

	p4.global_position = Vector2(1208, 845)
	map4.call("_handle_interact")
	await get_tree().process_frame
	var cm4 := hud4.get_clue_modal()
	_check(cm4 != null and cm4.visible and QuestManager.is_subquest_completed("4.1") and QuestManager.is_sq42_active(),
		"Inspecting NewDawn Public Noticeboard opens Clue Inspection Window, completes SQ 4.1 & activates SQ 4.2")
	cm4.close_modal()
	map4.queue_free()
	await get_tree().process_frame

	# 4. Return to MAP 02 at night -> Nico accessible via safe override (zero duplicate Nico!) -> CS_MQ04_02
	map2 = map2_scene.instantiate()
	add_child(map2)
	await get_tree().process_frame
	await get_tree().process_frame
	dir4 = map2.call("get_mq4_director") as MQ4CutsceneDirector
	coord2 = map2.get("_npc_coord") as NpcSceneCoordinator
	p2 = map2.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	var nico_count := 0
	var nico: PamanaNPC = null
	for n: PamanaNPC in coord2.npcs:
		if n.npc_key == "nico_reyes":
			nico_count += 1
			nico = n
	_check(nico_count == 1 and nico != null and nico.is_present, "SQ 4.2 schedule override keeps exactly 1 Nico accessible at Reyes House (no duplicates)")
	p2.global_position = nico.global_position + Vector2(-28, 0)
	map2.call("_handle_interact")
	await get_tree().process_frame
	_check(dir4.is_playing() and dir4.get_current_scene_id() == "CS_MQ04_02", "Ordinary interact with Nico launches CS_MQ04_02")
	await _advance_cutscene_to_end(dir4)
	_check(InventoryManager.evidence.has("ev_nico_abduction_testimony") and QuestManager.is_sq43_active() and not InventoryManager.evidence.has("ev_abduction_corroborated"),
		"CS_MQ04_02 logs partial testimony once (NOT proof alone) & activates SQ 4.3")
	map2.queue_free()
	await get_tree().process_frame

	# 5. SQ 4.3 on MAP 04: Ramon optional note alone CANNOT satisfy comparison; Public Vehicle Log + Journal Compare launches CS_MQ04_03!
	map4 = map4_scene.instantiate()
	add_child(map4)
	await get_tree().process_frame
	await get_tree().process_frame
	p4 = map4.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	hud4 = map4.get("_hud") as Map01AHud
	var dir4_m4 := map4.call("get_mq4_director") as MQ4CutsceneDirector

	QuestManager.record_sq43_witness_ramon()
	var jm4 := hud4.get_journal_modal()
	jm4.open_modal(1)
	var fail_ramon_only := jm4.trigger_active_case_comparison()
	_check(not bool(fail_ramon_only["ok"]), "SQ 4.3 rejects comparison when only Ramon's optional note is recorded (vehicle log missing)")
	jm4.close_modal()
	await get_tree().process_frame

	# Inspect public service lot -> records ev_newdawn_vehicle_log & opens Clue Inspection Window
	p4.global_position = Vector2(1290, 720)
	map4.call("_handle_interact")
	await get_tree().process_frame
	cm4 = hud4.get_clue_modal()
	_check(cm4 != null and cm4.visible and InventoryManager.evidence.has("ev_newdawn_vehicle_log"),
		"NewDawn public service lot records Independent Vehicle Log & displays Clue Inspection Window")
	await _snap("v39_03_clue_inspection_vehicle_log.png")
	cm4.close_modal()
	await get_tree().process_frame

	# Manual 3-source comparison in Evidence Journal -> launches CS_MQ04_03!
	jm4.open_modal(1)
	var ok_sq43 := jm4.trigger_active_case_comparison()
	await get_tree().process_frame
	_check(bool(ok_sq43["ok"]) and dir4_m4.is_playing() and dir4_m4.get_current_scene_id() == "CS_MQ04_03",
		"SQ 4.3 manual 3-source Journal comparison launches CS_MQ04_03 ('The Missing Connection')")
	await _advance_cutscene_to_end(dir4_m4)
	_check(QuestManager.is_subquest_completed("4.3") and not QuestManager.is_mq4_complete() and QuestManager.is_cs_mq04_04_eligible(),
		"CS_MQ04_03 completes SQ 4.3 & enables CS_MQ04_04 finale WITHOUT prematurely completing MQ4 (regression bug fixed!)")
	map4.queue_free()
	await get_tree().process_frame

	# 6. CS_MQ04_04 Finale on live MAP 02 Barangay Plaza -> Memory Panels A-D + Promise Letter + MQ4 Reward + Level 5 (+80 coins) + MQ5 Available!
	var rice_pre4 := InventoryManager.get_item_count("seed_rice")
	var xp_pre4 := InventoryManager.total_xp
	var pesos_pre4 := InventoryManager.pesos
	map2 = map2_scene.instantiate()
	add_child(map2)
	await get_tree().process_frame
	await get_tree().process_frame
	dir4 = map2.call("get_mq4_director") as MQ4CutsceneDirector
	p2 = map2.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer

	p2.global_position = MQ4CutsceneDirector.ANCHOR_FINAL_MEETING
	map2.call("_handle_interact")
	await get_tree().process_frame
	_check(dir4.is_playing() and dir4.get_current_scene_id() == "CS_MQ04_04", "Barangay Plaza finale marker launches CS_MQ04_04 ('The Truth Behind the Silence')")

	# Advance to Memory Panel B (beat index 2) and capture visual screenshot!
	for _s in range(4):
		if dir4.get_current_beat_index() >= 2:
			break
		dir4.advance_step()
		await get_tree().create_timer(0.18).timeout
	await _snap("v39_04_mq4_finale_memory_panel.png")
	await _advance_cutscene_to_end(dir4)

	_check(QuestManager.is_mq4_complete() and InventoryManager.evidence.has("ev_abduction_corroborated"),
		"CS_MQ04_04 completes MQ4 & records ev_abduction_corroborated once")
	_check(not InventoryManager.evidence.has("ev_probable_annex_location"),
		"MQ4 finale keeps Elias's holding location unknown (no premature MQ5 reveal)")
	_check(InventoryManager.total_xp == xp_pre4 + 250 and InventoryManager.get_item_count("seed_rice") == rice_pre4 + 3,
		"MQ4 granted +250 EXP and +3 Rice Seeds once")
	_check(InventoryManager.farming_level == 5 and InventoryManager.pesos == pesos_pre4 + 80,
		"MQ4 EXP crossed Level 5 (700 EXP) and automatically granted +80 coins")
	_check(QuestManager.is_cs_mq05_01_eligible() and QuestManager.current_subquest_id == "",
		"MQ4->MQ5 handoff: MQ5 available (CS_MQ05_01 eligible) & SQ 5.1 waits for CS_MQ05_01")
	map2.queue_free()
	await get_tree().process_frame

	# 7. Female MC (Lia + Miko) Skip-Parity Verification for CS_MQ04_04
	GameStateManager.setup_mq4_preview_handoff("female", "Lia")
	QuestManager.record_sq41_corn_planted()
	QuestManager.commit_cs_mq04_01()
	QuestManager.record_sq41_grower_ramil()
	QuestManager.record_sq41_public_notice()
	QuestManager.commit_cs_mq04_02()
	QuestManager.record_sq43_vehicle_log()
	QuestManager.commit_sq43_comparison()
	QuestManager.commit_cs_mq04_03()
	map2 = map2_scene.instantiate()
	add_child(map2)
	await get_tree().process_frame
	await get_tree().process_frame
	dir4 = map2.call("get_mq4_director") as MQ4CutsceneDirector
	dir4.request_scene("CS_MQ04_04", false)
	await get_tree().process_frame
	dir4.trigger_skip()
	await get_tree().process_frame
	_check(QuestManager.is_mq4_complete() and InventoryManager.has_claimed_chapter_reward(4) and InventoryManager.farming_level == 5 and QuestManager.is_cs_mq05_01_eligible(),
		"Female MC CS_MQ04_04 skip parity grants MQ4 reward once, reaches Level 5 & enables MQ5 cleanly")
	map2.queue_free()
	await get_tree().process_frame
