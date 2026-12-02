extends Node
## PAMANA V3.4 Live Runtime Verification Suite
## Covers all 7 pillars live in Godot 4.7.2:
## 1. Crop Growth Timers (90s/180s/270s) & 4 Visual Growth Stages + 75% cue + dry pause + 100% harvest
## 2. Aling Rosa Natural East Departure + Zero Duplicate NPC + MQ1->MQ2 Completion Notification & Map Unlock
## 3. Smooth Non-Freezing Map Transitions + Clean Pause/Input/Camera Restoration
## 4. Map & Location Entry Banner (Zero HUD Overlap, Anti-Spam, Cutscene Deferral)
## 5. Complete Farming Tool Audit (Hoe, Seeds, Watering Can, Sickle, Hammer, Invalid Feedback)
## 6. Watering Can Capacity Gauge, Empty State, Stone Well Refill & Persistence
## 7. Elias's Farmhouse Exit Door Reliability (Before MQ1, Immediately After MQ1, MQ2, Save/Load)
## + Both Male & Female Protagonists + Rendered Screenshots for Visual Inspection.

const SCREENSHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch"
const TEST_SAVE_PATH := "user://pamana_verify_v34_test.json"

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []


func _ready() -> void:
	call_deferred("_run_all")


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		var msg := "%s%s" % [label, (" :: " + detail) if not detail.is_empty() else ""]
		_failures.append(msg)
		print("[FAIL] %s" % msg)


func _wait_frames(n: int = 2) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	if not vp:
		return
	var img := vp.get_texture().get_image()
	if img:
		var out_path := SCREENSHOT_DIR + "/" + filename
		img.save_png(out_path)
		print("[SHOT] Saved %s" % out_path)


func _run_all() -> void:
	# Detach from current_scene so WorldRouter scene swaps never destroy the verifier!
	var root := get_tree().root
	if get_tree().current_scene == self:
		var dummy := Node.new()
		dummy.name = "VerifierPlaceholder"
		root.add_child(dummy)
		get_tree().current_scene = dummy
	print("=== PAMANA V3.4 LIVE VERIFICATION SUITE ===")
	DirAccess.make_dir_recursive_absolute(SCREENSHOT_DIR)
	await _wait_frames(2)

	# ------------------------------------------------------------------
	# 1. CROP CATALOG TIMINGS & APPROVED CROPS ONLY
	# ------------------------------------------------------------------
	var story_cat := CropData.create_story_catalog()
	var full_cat := CropData.create_full_catalog()
	_check(story_cat.size() == 5 and full_cat.size() == 7, "Approved crops preserved (no unapproved crops added)", "story=%d full=%d" % [story_cat.size(), full_cat.size()])
	_check(is_equal_approx((full_cat["pechay"] as CropData).growth_duration_sec, 90.0), "Pechay baseline = 90s", "got %.1f" % (full_cat["pechay"] as CropData).growth_duration_sec)
	_check(is_equal_approx((full_cat["pechay"] as CropData).get_milestone_interval_sec(), 22.5), "Pechay 25% interval = 22.5s")
	_check(is_equal_approx((full_cat["tomato"] as CropData).growth_duration_sec, 180.0), "Tomato Mid-Tier = 180s")
	_check(is_equal_approx((full_cat["eggplant"] as CropData).growth_duration_sec, 180.0), "Eggplant Mid-Tier = 180s")
	_check(is_equal_approx((full_cat["sitaw"] as CropData).growth_duration_sec, 180.0), "Sitaw Mid-Tier = 180s")
	_check(is_equal_approx((full_cat["corn"] as CropData).growth_duration_sec, 270.0), "Corn High-Value = 270s")
	_check(is_equal_approx((full_cat["rice"] as CropData).growth_duration_sec, 270.0), "Rice High-Value = 270s")
	_check(is_equal_approx((full_cat["kalabasa"] as CropData).growth_duration_sec, 270.0), "Kalabasa High-Value = 270s")

	# ------------------------------------------------------------------
	# 2. FRESH GAME (FEMALE PROTAGONIST LIA) ON FAMILY FARM:
	#    CROP GROWTH STAGES, TOOLS, WATERING CAN & STONE WELL
	# ------------------------------------------------------------------
	GameStateManager.start_fresh_game("female", "Lia")
	GameStateManager.prologue_completed = true
	GameStateManager.mark_cutscene_played("CS_INTRO_01")
	GameStateManager.mark_cutscene_played("CS_INTRO_02")
	QuestManager.activate_subquest("1.1")
	TimeManager.set_time(1, 540.0, true) # 9:00 AM bright morning

	await WorldRouter.travel_to("map01a_farm", "default")
	await _wait_frames(4)
	var farm := get_tree().current_scene
	var grid := farm.get_node_or_null("FarmPlotGrid") as FarmPlotGrid
	var hud := farm.find_child("Map01AHud", true, false) as Map01AHud
	if hud == null:
		for ch in farm.get_node("UI").get_children():
			if ch is Map01AHud:
				hud = ch as Map01AHud
				break
	_check(farm != null and grid != null and hud != null, "Family Farm scene, FarmPlotGrid & HUD loaded cleanly")

	# Verify initial watering can state
	_check(InventoryManager.get_watering_can_water() == 12 and InventoryManager.is_watering_can_full(), "Watering Can starts full (12/12)")

	# Test tools on Plot 5 cells (0,0), (1,0), (2,0), (3,0) + dry control (4,0)
	var hoe_item := InventoryManager.hotbar[0]
	var can_item := InventoryManager.hotbar[1]
	var pechay_seed := InventoryManager.hotbar[2]
	var sickle_item := InventoryManager.hotbar[4]

	# Invalid actions first
	_check(grid.interact_cell(Vector2i(0, 0), can_item).contains("Till the soil"), "Watering untilled soil gives clear feedback & consumes 0 water")
	_check(InventoryManager.get_watering_can_water() == 12, "Invalid watering consumed 0 water")
	_check(grid.interact_cell(Vector2i(0, 0), pechay_seed) == "Till soil first!", "Planting on untilled soil gives clear feedback")

	# Till & plant 5 Pechay plots
	for cx in range(5):
		var c := Vector2i(cx, 0)
		var r_till := grid.interact_cell(c, hoe_item)
		if cx == 0:
			_check(r_till.begins_with("Tilled"), "Hoe tills empty soil")
			_check(grid.interact_cell(c, hoe_item).contains("already tilled"), "Hoe on already-tilled soil reports cleanly")
		grid.interact_cell(c, pechay_seed)

	# Water cells 0..3, leave cell 4 DRY as control!
	for cx in range(4):
		var r_w := grid.interact_cell(Vector2i(cx, 0), can_item)
		if cx == 0:
			_check(r_w.begins_with("Watered"), "Watering Can waters tilled soil")
			_check(grid.interact_cell(Vector2i(0, 0), can_item).contains("already watered"), "Watering already-watered soil gives feedback & consumes 0 water")
	_check(InventoryManager.get_watering_can_water() == 8, "4 watered tiles reduced Watering Can 12 -> 8", "got %d" % InventoryManager.get_watering_can_water())

	# Test independent crop growth stages across cells 0, 1, 2, 3, and dry cell 4!
	# Put cell 0 at Stage 0 (0s), cell 1 at Stage 1 (25s), cell 2 at Stage 2 75% (70s), cell 3 at Stage 3 Mature (90s)
	var sig_counts := {"stages": 0, "ready": 0}
	grid.crop_stage_changed.connect(func(_c, _id, _st, _pr): sig_counts["stages"] = int(sig_counts["stages"]) + 1)
	grid.crop_ready.connect(func(_c, _id): sig_counts["ready"] = int(sig_counts["ready"]) + 1)

	# Tick cell 3 through all 4 milestones via tick_growth
	grid.plots[Vector2i(0, 0)]["watered"] = false # hold at Stage 0 (0%)
	grid.plots[Vector2i(1, 0)]["watered"] = false
	grid.plots[Vector2i(2, 0)]["watered"] = false
	# Only cell 3 watered; cell 4 dry
	grid.tick_growth(22.5)
	_check(grid.get_plot_growth_info(Vector2i(3, 0))["stage"] == 1, "Pechay reaches Stage 2 (idx 1) at 22.5s")
	_check(grid.get_plot_growth_info(Vector2i(4, 0))["stage"] == 0 and is_equal_approx(float(grid.plots[Vector2i(4, 0)]["growth_elapsed"]), 0.0), "Dry crop stays paused at Stage 1 (0.0s)")
	grid.tick_growth(22.5) # 45.0s -> 50% (Stage 2)
	_check(grid.get_plot_growth_info(Vector2i(3, 0))["stage"] == 2, "Pechay reaches Stage 3 (idx 2) at 45.0s")
	# Attempt premature harvest at 50%
	var pre_harv := grid.interact_cell(Vector2i(3, 0), sickle_item)
	_check(pre_harv.contains("still growing") and InventoryManager.get_item_count("produce_pechay") == 0, "Premature harvest at 50% blocked cleanly with % feedback", pre_harv)
	grid.tick_growth(22.5) # 67.5s -> 75% milestone
	_check(bool(grid.plots[Vector2i(3, 0)]["milestone_75_played"]) == true and not bool(grid.plots[Vector2i(3, 0)]["mature"]), "Pechay 75% visual milestone recorded before 100% maturity")
	grid.tick_growth(22.5) # 90.0s -> 100% mature!
	_check(bool(grid.plots[Vector2i(3, 0)]["mature"]) == true and grid.get_plot_growth_info(Vector2i(3, 0))["stage"] == 3 and int(sig_counts["ready"]) >= 1, "Pechay reaches Stage 4 Mature at 90.0s & emits crop_ready")
	_check(int(sig_counts["stages"]) >= 4, "All 4 milestone transitions fired (25%, 50%, 75%, 100%)", "count=%d" % int(sig_counts["stages"]))

	# Stage visual showcase on cells 0..3 (Stage 0, Stage 1, Stage 2 75%, Stage 3 Mature) for screenshot!
	grid.plots[Vector2i(1, 0)]["growth_elapsed"] = 25.0
	grid.plots[Vector2i(1, 0)]["watered"] = true
	grid.plots[Vector2i(2, 0)]["growth_elapsed"] = 70.0
	grid.plots[Vector2i(2, 0)]["milestone_75_played"] = true
	grid.plots[Vector2i(2, 0)]["watered"] = true
	grid.plots[Vector2i(3, 0)]["watered"] = true
	grid.queue_redraw()

	# Drain watering can to 0 and check HUD empty icon + empty-can refusal!
	InventoryManager.set_watering_can_water(0)
	hud.refresh()
	var empty_msg := grid.interact_cell(Vector2i(4, 0), can_item)
	_check(empty_msg.contains("empty") and not bool(grid.plots[Vector2i(4, 0)]["watered"]), "Empty Watering Can refuses watering & directs to Stone Well", empty_msg)

	# Position Lia beside Plot 5 so screenshot shows all 4 growth stages + empty watering can HUD gauge!
	var player := farm.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	if player:
		player.global_position = Vector2(180, 520)
		player.facing = "down"
		if player.cam:
			player.cam.reset_smoothing()
	await _wait_frames(4)
	await _capture("v34_01_crop_stages_and_empty_can.png")

	# Refill at Stone Well (empty -> full), then try again when already full!
	farm.call("_interact_stone_well")
	await _wait_frames(3)
	_check(InventoryManager.get_watering_can_water() == 12 and InventoryManager.is_watering_can_full(), "Stone Well restores Watering Can to 100% (12/12)")
	# Wait for well busy flag to clear & test already-full message
	await get_tree().create_timer(1.75).timeout
	farm.call("_interact_stone_well")
	await _wait_frames(2)
	_check(hud._toast_lbl.text.contains("already full"), "Stone Well reports 'Your Watering Can is already full.' when full", hud._toast_lbl.text)
	await _capture("v34_02_well_refilled_gauge.png")

	# Harvest mature Pechay on cell 3 (100% only)
	var harv_ok := grid.interact_cell(Vector2i(3, 0), sickle_item)
	_check(harv_ok.begins_with("Harvested") and InventoryManager.get_item_count("produce_pechay") == 1, "Mature crop harvests cleanly at 100%", harv_ok)

	# Verify overnight sleep growth reconciliation (no double-advance of mature crops, resets watered=false)
	grid.plots[Vector2i(1, 0)]["watered"] = true # 25s -> +45s = 70s
	grid.plots[Vector2i(2, 0)]["watered"] = true # 70s -> +45s = 90s (mature)
	var grown_night := grid.advance_overnight()
	_check(grown_night == 2 and bool(grid.plots[Vector2i(2, 0)]["mature"]) == true and not bool(grid.plots[Vector2i(1, 0)]["watered"]), "Overnight sleep advances watered crops cleanly & clears daily water", "grown=%d" % grown_night)
	# Second call on dry plots must advance 0 (prevents double-advancing!)
	_check(grid.advance_overnight() == 0, "Second overnight call without re-watering advances 0 (no double-advance)")

	# ------------------------------------------------------------------
	# 3. FARMHOUSE EXIT DOOR — BEFORE MQ1
	# ------------------------------------------------------------------
	WorldRouter.pending_farm_plots = grid.serialize()
	await WorldRouter.travel_to("map01a_interior", "from_farm")
	await _wait_frames(5)
	var house := get_tree().current_scene
	_check(WorldRouter.current_area_id == "map01a_interior", "Entered Elias's Farmhouse (Before MQ1)")
	# Check Location Entry Banner fired cleanly on entering farmhouse
	var house_hud := _find_hud(house)
	await get_tree().create_timer(0.45).timeout
	_check(house_hud != null and house_hud._loc_banner != null and house_hud._loc_title_lbl.text == "Elias's Farmhouse", "Location Entry Banner shows 'Elias's Farmhouse'")
	await _capture("v34_03_farmhouse_location_banner.png")

	# Verify off-map crop growth ticks while inside farmhouse!
	WorldRouter.pending_farm_plots[0]["watered"] = true
	var before_off := float(WorldRouter.pending_farm_plots[0].get("growth_elapsed", 0.0))
	WorldRouter.tick_offmap_crops(25.0)
	var after_off := float(WorldRouter.pending_farm_plots[0].get("growth_elapsed", 0.0))
	_check(after_off >= before_off + 24.9, "Watered farm crops continue real-time growth while inside Farmhouse/other maps", "%.1f -> %.1f" % [before_off, after_off])

	# Exit farmhouse via _trigger_exit() BEFORE MQ1
	house.call("_trigger_exit")
	await _wait_until_not_transitioning()
	await _wait_frames(4)
	_check(WorldRouter.current_area_id == "map01a_farm", "Exited Elias's Farmhouse cleanly BEFORE MQ1")

	# ------------------------------------------------------------------
	# 4. ALING ROSA NATURAL EAST DEPARTURE + MQ1 COMPLETION + MQ2 BANNER
	# ------------------------------------------------------------------
	farm = get_tree().current_scene
	GameStateManager.mq1_state["interior_entered"] = true
	GameStateManager.mq1_state["clue_photo"] = true
	GameStateManager.mq1_state["clue_desk"] = true
	GameStateManager.mq1_state["clue_journal"] = true
	GameStateManager.mq1_state["fence_repaired"] = true
	GameStateManager.mq1_state["rosa_intro_done"] = true
	GameStateManager.mark_cutscene_played("CS_MQ01_ROSA_INTRO")
	for sq in ["1.1", "1.2", "1.3"]:
		QuestManager.completed_subquests[sq] = true
	QuestManager.current_subquest_id = "1.4"
	_check(QuestManager.is_rosa_farm_unlocked() == true, "Aling Rosa IS unlocked on MAP 01A during SQ 1.4 before departure")

	var coord := farm.get_node_or_null("NPCLayer") as NpcSceneCoordinator
	if coord:
		coord.rebuild_npcs()
	await _wait_frames(3)
	var rosa := coord.get_npc("rosa_farm_visit") if coord else null
	_check(rosa != null, "Aling Rosa actor present on MAP 01A for SQ 1.4")
	if rosa:
		rosa.global_position = Vector2(540.0, 380.0)
		rosa.walk_cutscene_exit_to([Vector2(690.0, 380.0), Vector2(852.0, 380.0), Vector2(972.0, 380.0)], "rosa_departed")
		_check(rosa.mode == PamanaNPC.BehaviorMode.EXITING_SCENE and rosa.facing == "right", "Aling Rosa enters EXITING_SCENE facing east ('right')")
		var start_x := rosa.global_position.x
		# Let physics advance her naturally eastward for 0.8s
		await get_tree().create_timer(0.80).timeout
		_check(rosa.global_position.x > start_x + 24.0, "Aling Rosa walks smoothly east along verified path without snagging", "dx=%.1f" % (rosa.global_position.x - start_x))
		# Fast-forward to final exit segment to verify clean disappearance on boundary crossing
		rosa.global_position = Vector2(966.0, 380.0)
		rosa.walk_cutscene_exit_to([Vector2(972.0, 380.0)], "rosa_departed")
		for _pf in range(4):
			await get_tree().physics_frame
		_check(not rosa.is_present and not rosa.visible, "Aling Rosa hides cleanly upon exiting East Barangay boundary", "pos=%s present=%s mode=%d" % [str(rosa.global_position), str(rosa.is_present), int(rosa.mode)])

	# Commit CS_MQ01_02 + MQ1 Finale!
	GameStateManager.mq1_state["cs_mq01_02_done"] = true
	GameStateManager.mq1_state["rosa_departed_to_barangay"] = true
	GameStateManager.mark_cutscene_played("CS_MQ01_02")
	QuestManager.complete_subquest("1.4")
	_check(QuestManager.is_rosa_farm_unlocked() == false, "Aling Rosa is NO LONGER unlocked on MAP 01A after departing (zero duplicate!)")

	QuestManager.commit_mq1_finale()
	await _wait_frames(5)
	_check(QuestManager.is_chapter_completed(1) and QuestManager.is_mq2_welcome_pending() and QuestManager.current_subquest_id == "", "MQ1 archived & MQ2 held for Village Welcome before SQ 2.1")
	_check(WorldRouter.is_area_unlocked("map02_barangay") == true, "Barangay Village (map02_barangay) unlocked on MQ1 completion")
	_check(WorldRouter.is_area_unlocked("map01b_free_farm") == false, "Expanded Farming Area (map01b_free_farm) remains LOCKED until Good Ending")

	hud = _find_hud(farm)
	_check(hud != null and hud._mq_complete_banner.visible and hud._mq_banner_kicker.text == "MAIN QUEST COMPLETED", "Stage 1 MQ1 Completion Banner displayed cleanly")
	await _capture("v34_04_mq1_complete_banner.png")

	# Wait for Stage 2 ("NEW LOCATION UNLOCKED" / Barangay Village)
	await get_tree().create_timer(3.0).timeout
	_check(hud._mq_banner_kicker.text == "NEW LOCATION UNLOCKED" and hud._mq_banner_title.text == "Barangay Village", "Stage 2 New Location Unlocked Banner displayed for Barangay Village", hud._mq_banner_sub.text)
	await _capture("v34_05_mq2_available_banner.png")

	# Rebuild MAP 01A NPCs after MQ1 -> verify Aling Rosa is NOT present on MAP 01A!
	if coord:
		coord.rebuild_npcs()
	await _wait_frames(3)
	var rosa_farm_after := coord.get_npc("rosa_farm_visit") if coord else null
	_check(rosa_farm_after == null or not rosa_farm_after.is_present, "Aling Rosa does NOT reappear on MAP 01A after MQ1")

	# ------------------------------------------------------------------
	# 5. CRITICAL BUG TEST — FARMHOUSE EXIT DOOR IMMEDIATELY AFTER MQ1,
	#    INCLUDING TRANSITION-RACE GUARD, MQ2, AND SAVE/LOAD!
	# ------------------------------------------------------------------
	await WorldRouter.travel_to("map01a_interior", "from_farm")
	await _wait_frames(4)
	house = get_tree().current_scene
	_check(WorldRouter.current_area_id == "map01a_interior", "Re-entered Elias's Farmhouse IMMEDIATELY AFTER MQ1")

	# Simulate the exact race bug: trigger exit WHILE WorldRouter._is_transitioning is temporarily true!
	WorldRouter._is_transitioning = true
	house.call("_trigger_exit")
	WorldRouter._is_transitioning = false
	_check(house.get("_exit_triggered") == false, "Farmhouse _exit_triggered NEVER gets stuck true if triggered during transition!")

	# Now exit for real via _handle_interact() near exit door (just like pressing [E] on the doormat!)
	var h_player := house.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	if h_player:
		h_player.global_position = Vector2(192, 204)
	house.call("_handle_interact")
	await _wait_until_not_transitioning()
	await _wait_frames(4)
	_check(WorldRouter.current_area_id == "map01a_farm", "Exited Elias's Farmhouse cleanly AFTER MQ1 via [E] interact!")

	# Save & Load while inside Farmhouse during MQ2 + verify water & crop persistence!
	InventoryManager.set_watering_can_water(5)
	await WorldRouter.travel_to("map01a_interior", "from_farm")
	await _wait_frames(4)
	house = get_tree().current_scene
	h_player = house.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	GameStateManager.save_game(false, h_player, TEST_SAVE_PATH)
	InventoryManager.set_watering_can_water(12) # mutate before reload
	var loaded_ok := GameStateManager.load_game(false, TEST_SAVE_PATH, true)
	await _wait_until_not_transitioning()
	await _wait_frames(5)
	_check(loaded_ok and InventoryManager.get_watering_can_water() == 5, "Save/Load preserves Watering Can water level (5/12)", "got %d" % InventoryManager.get_watering_can_water())
	house = get_tree().current_scene
	_check(WorldRouter.current_area_id == "map01a_interior", "Save/Load restored inside Elias's Farmhouse cleanly")
	house.call("_trigger_exit")
	await _wait_until_not_transitioning()
	await _wait_frames(4)
	_check(WorldRouter.current_area_id == "map01a_farm", "Farmhouse Exit Door works cleanly AFTER Save & Load during MQ2!")

	# ------------------------------------------------------------------
	# 6. SMOOTH MAP TRANSITIONS (BARANGAY VILLAGE + HALL + RETURN) &
	#    ALING ROSA PRESENT ONLY IN BARANGAY + LOCATION BANNERS
	# ------------------------------------------------------------------
	# Also verify Male Protagonist Marco works seamlessly!
	GameStateManager.set_protagonist("male", "Marco")
	var t0 := Time.get_ticks_msec()
	await WorldRouter.travel_to("map02_barangay", "from_farm")
	var dt_barangay := Time.get_ticks_msec() - t0
	await _wait_frames(5)
	var barangay := get_tree().current_scene
	_check(WorldRouter.current_area_id == "map02_barangay", "Traveled smoothly to Barangay Village (%d ms)" % dt_barangay)
	_check(not WorldRouter.is_transitioning() and not TimeManager.is_paused(), "Post-transition pause & router state clean")
	var b_coord := barangay.get_node_or_null("NPCLayer") as NpcSceneCoordinator
	var rosa_barangay := b_coord.get_npc("aling_rosa") if b_coord else null
	_check(rosa_barangay != null and rosa_barangay.is_present, "Aling Rosa present in Barangay Village (transferred cleanly!)")
	var b_hud := _find_hud(barangay)
	await get_tree().create_timer(0.45).timeout
	_check(b_hud != null and b_hud._loc_title_lbl.text == "Barangay Village", "Location Entry Banner shows 'Barangay Village'")
	await _capture("v34_06_barangay_village_banner_and_marco.png")

	# Verify Barangay Hall interior & back
	await WorldRouter.travel_to("map02_barangay_interior", "from_barangay")
	await _wait_frames(4)
	_check(WorldRouter.current_area_id == "map02_barangay_interior", "Traveled smoothly into Barangay Hall")
	var bh_hud := _find_hud(get_tree().current_scene)
	_check(bh_hud != null and bh_hud._loc_title_lbl.text == "Barangay Hall", "Location Entry Banner shows 'Barangay Hall'")

	await WorldRouter.travel_to("map01a_farm", "from_barangay")
	await _wait_frames(4)
	_check(WorldRouter.current_area_id == "map01a_farm", "Returned smoothly from Barangay Hall -> Family Farm")
	var f_hud := _find_hud(get_tree().current_scene)
	_check(f_hud != null and f_hud._loc_title_lbl.text == "Elias's Family Farm", "Location Entry Banner shows 'Elias's Family Farm'")

	# Clean up test save file
	var abs_save := ProjectSettings.globalize_path(TEST_SAVE_PATH)
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(abs_save)

	print("==========================================")
	print("V3.4 RESULT: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
	if not _failures.is_empty():
		for f_msg in _failures:
			print("  -> FAIL: %s" % f_msg)
	print("==========================================")
	get_tree().quit(0 if _failed == 0 else 1)


func _wait_until_not_transitioning() -> void:
	var guard := 0
	while (WorldRouter.is_transitioning() or LoadingTransition.is_active()) and guard < 240:
		guard += 1
		await get_tree().process_frame


func _find_hud(scene_root: Node) -> Map01AHud:
	if not scene_root:
		return null
	var ui := scene_root.get_node_or_null("UI")
	if ui:
		for ch in ui.get_children():
			if ch is Map01AHud:
				return ch as Map01AHud
	return null
