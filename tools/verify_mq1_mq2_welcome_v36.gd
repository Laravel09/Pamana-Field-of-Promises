extends Node
## PAMANA V3.6 Comprehensive Live Runtime Verification:
## Finalized MQ1 Ending, Aling Rosa Departure, MQ1 Completion & Village Unlock,
## Smooth Village Entry & Location Banner, Organized Semicircular Village Welcome (CS_MQ02_01),
## Staggered Natural Dispersal, Two-Stage NPC Follow-Up & Everyday Dialogue,
## Official MQ2 Activation (SQ 2.1 -> 2.2 -> 2.3 -> 2.4 -> CS_MQ02_02 -> CS_MQ02_03),
## Male & Female Protagonist Parity, Skip Parity, Save/Load Persistence & Farmhouse Exit.

const SCREENSHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch"
const TEST_SAVE_PATH := "user://verify_mq1_mq2_v36_save.json"

var _pass_count: int = 0
var _fail_count: int = 0
var _failures: Array[String] = []


func _ready() -> void:
	# Detach runner to root so WorldRouter.travel_to() scene swaps never destroy this verifier!
	var dummy := Node.new()
	dummy.name = "VerifierPlaceholderScene"
	get_tree().root.add_child.call_deferred(dummy)
	call_deferred("_begin_suite", dummy)


func _begin_suite(dummy: Node) -> void:
	await get_tree().process_frame
	get_tree().current_scene = dummy
	await _run_all()
	print("============================================================")
	print("[V36 VERIFY] SUMMARY: %d PASS | %d FAIL" % [_pass_count, _fail_count])
	if not _failures.is_empty():
		print("[V36 VERIFY] FAILURES:")
		for f: String in _failures:
			print("  - %s" % f)
	print("============================================================")
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE_PATH))
	get_tree().quit(0 if _fail_count == 0 else 1)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_pass_count += 1
		print("[PASS] %s%s" % [label, (" (%s)" % detail) if not detail.is_empty() else ""])
	else:
		_fail_count += 1
		var msg := "%s%s" % [label, (" (%s)" % detail) if not detail.is_empty() else ""]
		_failures.append(msg)
		print("[FAIL] %s" % msg)


func _wait_frames(n: int = 3) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(fname: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png("%s/%s" % [SCREENSHOT_DIR, fname])


func _wait_until_not_transitioning() -> void:
	var guard := 0
	while guard < 360:
		guard += 1
		var lt := get_tree().root.get_node_or_null("LoadingTransition")
		var lt_active := lt != null and lt.has_method("is_active") and bool(lt.call("is_active"))
		if not WorldRouter.is_transitioning() and not lt_active:
			break
		await get_tree().process_frame


func _find_hud(scene_root: Node) -> Map01AHud:
	if not is_instance_valid(scene_root):
		return null
	for ch: Node in scene_root.find_children("*", "Map01AHud", true, false):
		if ch is Map01AHud:
			return ch as Map01AHud
	return null


func _run_all() -> void:
	print("[V36 VERIFY] Starting PAMANA MQ1 -> MQ2 Village Welcome & Subquest End-to-End Verification...")
	SettingsManager.set("text_speed", "instant")

	# ==========================================================================
	# 1. FEMALE PROTAGONIST (LIA): MQ1 CLOSING CONVERSATION (CS_MQ01_02) + DEPARTURE
	# ==========================================================================
	GameStateManager.start_fresh_game("female", "Lia")
	GameStateManager.prologue_completed = true
	GameStateManager.mark_cutscene_played("CS_INTRO_01")
	GameStateManager.mark_cutscene_played("CS_INTRO_02")
	GameStateManager.mark_cutscene_played("CS_MQ01_ROSA_INTRO")
	GameStateManager.mq1_state["interior_entered"] = true
	GameStateManager.mq1_state["clue_photo"] = true
	GameStateManager.mq1_state["clue_desk"] = true
	GameStateManager.mq1_state["clue_journal"] = true
	GameStateManager.mq1_state["fence_repaired"] = true
	GameStateManager.mq1_state["rosa_intro_done"] = true
	QuestManager.completed_subquests["1.1"] = true
	QuestManager.completed_subquests["1.2"] = true
	QuestManager.completed_subquests["1.3"] = true
	QuestManager.current_subquest_id = "1.4"
	TimeManager.set_time(1, 540.0, false)

	await WorldRouter.travel_to("map01a_farm", "default")
	await _wait_until_not_transitioning()
	await _wait_frames(5)
	var farm := get_tree().current_scene
	_check(farm != null and WorldRouter.current_area_id == "map01a_farm", "Loaded MAP 01A Family Farm as Female MC (Lia)")

	var farm_coord := farm.get_node_or_null("NPCLayer") as NpcSceneCoordinator
	if farm_coord:
		farm_coord.rebuild_npcs()
	await _wait_frames(3)
	var rosa_farm := farm_coord.get_npc("rosa_farm_visit") if farm_coord else null
	_check(rosa_farm != null and rosa_farm.is_present, "Aling Rosa present on MAP 01A for SQ 1.4 closing conversation")

	var mq1_dir := farm.get_node_or_null("MQ1CutsceneDirector") as MQ1CutsceneDirector
	_check(mq1_dir != null and mq1_dir.can_play_scene("CS_MQ01_02"), "CS_MQ01_02 eligible for SQ 1.4")
	if mq1_dir:
		var started_02 := mq1_dir.request_scene("CS_MQ01_02", rosa_farm)
		_check(started_02 and mq1_dir.is_playing(), "CS_MQ01_02 started cleanly")
		await _wait_frames(4)
		var beats_02: Array = mq1_dir.get("_beats") as Array
		_check(beats_02.size() == 9, "CS_MQ01_02 has exact 9 finalized dialogue beats", "got %d" % beats_02.size())
		if beats_02.size() >= 9:
			_check(str((beats_02[0] as Dictionary).get("text", "")).contains("Elias would be proud to see it looking this way again."), "CS_MQ01_02 line 1 matches finalized script")
			_check(str((beats_02[7] as Dictionary).get("text", "")) == "Maraming salamat po, Aling Rosa.", "CS_MQ01_02 line 8 matches finalized script")
			_check(str((beats_02[8] as Dictionary).get("text", "")) == "Take care of yourself, anak. I'll see you in the village.", "CS_MQ01_02 line 9 matches finalized script")
		await _capture("v36_01_cs_mq01_02_rosa.png")

		# Advance cleanly through all 9 beats to trigger natural departure
		for _b in range(24):
			if not mq1_dir.is_playing():
				break
			mq1_dir.advance_step()
			await _wait_frames(2)
		# Wait for letterbox close & departure handoff
		await get_tree().create_timer(0.65).timeout
		_check(not mq1_dir.is_playing(), "CS_MQ01_02 completed cleanly")
		_check(QuestManager.is_subquest_completed("1.4"), "SQ 1.4 completed after CS_MQ01_02")
		_check(not WorldRouter.is_area_unlocked("map02_barangay"), "Barangay Village remains LOCKED until CS_MQ01_03 finishes!")
		if rosa_farm and is_instance_valid(rosa_farm):
			_check(rosa_farm.mode == PamanaNPC.BehaviorMode.EXITING_SCENE and rosa_farm.facing == "right", "Aling Rosa naturally walks east out of MAP 01A", "mode=%d facing=%s" % [int(rosa_farm.mode), rosa_farm.facing])
			var rx0 := rosa_farm.global_position.x
			await get_tree().create_timer(0.55).timeout
			_check(rosa_farm.global_position.x > rx0 + 16.0, "Aling Rosa advances smoothly along verified east lane", "dx=%.1f" % (rosa_farm.global_position.x - rx0))
		_check(not QuestManager.is_rosa_farm_unlocked(), "Aling Rosa persistent state transferred out of MAP 01A (zero duplicate)")

	# ==========================================================================
	# 2. MQ1 FINALE (CS_MQ01_03) -> MQ1 COMPLETION & VILLAGE UNLOCK -> PRE-WELCOME STATE
	# ==========================================================================
	var hud := _find_hud(farm)
	QuestManager.commit_mq1_finale()
	await _wait_frames(5)
	_check(QuestManager.is_chapter_completed(1), "MQ1 archived as completed chapter")
	_check(QuestManager.current_subquest_id == "", "SQ 2.1 NOT officially activated before Village Welcome!", "got '%s'" % QuestManager.current_subquest_id)
	_check(QuestManager.is_mq2_welcome_pending(), "MQ2 welcome pending state active")
	_check(not QuestManager.is_sq21_active(), "is_sq21_active() is FALSE before CS_MQ02_01")
	var pre_q := QuestManager.get_active_quest()
	_check(str(pre_q.get("objective", "")) == "Visit Barangay Village and meet Aling Rosa.", "Temporary objective displays exact required text", str(pre_q.get("objective", "")))
	_check(WorldRouter.is_area_unlocked("map02_barangay"), "Barangay Village unlocked after MQ1 finale")
	_check(not WorldRouter.is_area_unlocked("map03_riverside"), "Riverside & Forest remains LOCKED")
	_check(not WorldRouter.is_area_unlocked("map04_newdawn"), "NewDawn remains LOCKED")
	_check(not WorldRouter.is_area_unlocked("map01b_free_farm"), "Free Farming remains LOCKED")

	if hud:
		_check(hud._mq_complete_banner.visible and hud._mq_banner_kicker.text == "MAIN QUEST COMPLETED", "Stage 1 banner: MAIN QUEST COMPLETED")
		_check(hud._mq_banner_title.text == "Main Quest 1 — The Silent Farm", "Stage 1 title matches", hud._mq_banner_title.text)
		_check(hud._mq_banner_sub.text.contains("4/4 Subquests Completed"), "Stage 1 sub matches", hud._mq_banner_sub.text)
		await _capture("v36_02_mq1_stage1_banner.png")
		Engine.time_scale = 5.0
		var stage4_seen := false
		for _w in range(900):
			await get_tree().process_frame
			if hud._mq_banner_kicker.text == "NEXT QUEST & LOCATION":
				stage4_seen = true
				break
		Engine.time_scale = 1.0
		_check(stage4_seen and hud._mq_banner_kicker.text == "NEXT QUEST & LOCATION", "Stage 4 kicker: NEXT QUEST & LOCATION", hud._mq_banner_kicker.text)
		_check(hud._mq_banner_title.text == "Barangay Village", "Stage 4 title: Barangay Village", hud._mq_banner_title.text)
		_check(hud._mq_banner_sub.text.contains("Visit Aling Rosa") and hud._mq_banner_sub.text.contains("Main Quest 2 — Roots of the Barangay"), "Stage 4 subtitle matches", hud._mq_banner_sub.text)
		await _capture("v36_03_mq1_stage2_banner.png")

	# Verify Farmhouse enter & exit works cleanly right after MQ1!
	await WorldRouter.travel_to("map01a_interior", "from_farm")
	await _wait_until_not_transitioning()
	await _wait_frames(3)
	_check(WorldRouter.current_area_id == "map01a_interior", "Entered Elias's Farmhouse cleanly after MQ1")
	var house := get_tree().current_scene
	house.call("_trigger_exit")
	await _wait_until_not_transitioning()
	await _wait_frames(3)
	_check(WorldRouter.current_area_id == "map01a_farm", "Exited Elias's Farmhouse cleanly after MQ1")

	# ==========================================================================
	# 3. SMOOTH VILLAGE ENTRY, LOCATION BANNER, SEMICIRCULAR FORMATION & CS_MQ02_01
	# ==========================================================================
	var t_travel := Time.get_ticks_msec()
	await WorldRouter.travel_to("map02_barangay", "from_farm")
	await _wait_until_not_transitioning()
	var travel_ms := Time.get_ticks_msec() - t_travel
	await _wait_frames(3)
	var village := get_tree().current_scene
	_check(village != null and WorldRouter.current_area_id == "map02_barangay", "Smoothly entered Barangay Village", "elapsed=%dms" % travel_ms)

	var v_hud := _find_hud(village)
	var v_coord := village.get_node_or_null("NPCLayer") as NpcSceneCoordinator
	var mq2_dir := village.get_node_or_null("MQ2CutsceneDirector") as MQ2CutsceneDirector
	_check(v_coord != null and mq2_dir != null, "Barangay Village has NpcSceneCoordinator & MQ2CutsceneDirector")

	# Verify brief Location Entry Banner BEFORE cutscene starts
	if v_hud:
		_check(v_hud._loc_banner.visible and v_hud._loc_title_lbl.text == "Barangay Village" and v_hud._loc_sub_lbl.text == "Where community takes root.", "Location Banner shows Barangay Village / Where community takes root.", "%s | %s" % [v_hud._loc_title_lbl.text, v_hud._loc_sub_lbl.text])
	await _capture("v36_04_village_arrival_banner.png")

	# Verify ALL 8 NPCs pre-positioned in clean semicircular formation with ZERO overlaps & ZERO collider intersections!
	var expected_keys: Array[String] = [
		"aling_rosa", "kapitana_teresa_welcome", "mang_tomas", "aling_belen",
		"nestor_mercado", "nelson_mercado", "mang_arturo", "junjun_dalisay",
	]
	var npc_positions: Array[Vector2] = []
	var all_present_and_front := true
	var min_pair_dist := 9999.0
	var space_state := (village as Node2D).get_world_2d().direct_space_state
	var any_collider_overlap := false
	var overlap_detail := ""

	for nk: String in expected_keys:
		var n := v_coord.get_npc(nk) if v_coord else null
		if n == null or not n.visible or not n.is_present:
			all_present_and_front = false
			continue
		if n.global_position.y <= 704.0:
			all_present_and_front = false
		npc_positions.append(n.global_position)
		var q := PhysicsPointQueryParameters2D.new()
		q.position = n.global_position
		q.collision_mask = 1
		q.collide_with_bodies = true
		q.collide_with_areas = false
		var hits := space_state.intersect_point(q, 4)
		for h: Dictionary in hits:
			var col_obj: Variant = h.get("collider", null)
			if col_obj is StaticBody2D:
				any_collider_overlap = true
				overlap_detail += "%s@%s hit %s; " % [nk, str(n.global_position), (col_obj as Node).name]

	for i in range(npc_positions.size()):
		for j in range(i + 1, npc_positions.size()):
			min_pair_dist = minf(min_pair_dist, npc_positions[i].distance_to(npc_positions[j]))

	_check(npc_positions.size() == 8 and all_present_and_front, "All 8 welcome NPCs pre-positioned in front of plaza planter/tree (y > 704)", "found=%d" % npc_positions.size())
	_check(min_pair_dist >= 36.0, "Organized semicircular spacing prevents sprite overlaps", "min_dist=%.1fpx" % min_pair_dist)
	_check(not any_collider_overlap, "All 8 welcome NPC positions stand on clear walkable terrain (0 static collider hits)", overlap_detail)

	# Wait for CS_MQ02_01 to auto-trigger after brief banner (~1.15s)
	var wait_trig := 0
	while wait_trig < 160 and mq2_dir and not mq2_dir.is_playing():
		wait_trig += 1
		await get_tree().process_frame
	_check(mq2_dir != null and mq2_dir.is_playing() and mq2_dir.get_current_scene_id() == "CS_MQ02_01", "CS_MQ02_01 auto-triggered cleanly on first village visit")

	var beats_w: Array = mq2_dir.get("_beats") as Array
	_check(beats_w.size() == 22, "CS_MQ02_01 has 1 establishing shot + 21 finalized dialogue beats", "got %d" % beats_w.size())
	if beats_w.size() >= 22:
		_check(str((beats_w[1] as Dictionary).get("text", "")).contains("Ah, you've finally arrived! Welcome to our barangay."), "Welcome Opening line matches finalized script")
		_check(str((beats_w[4] as Dictionary).get("text", "")).contains("I'm Kapitana Teresa, the Barangay Captain."), "Kapitana Teresa intro matches finalized script")
		_check(str((beats_w[16] as Dictionary).get("speaker", "")) == "Aling Belen" and str((beats_w[16] as Dictionary).get("text", "")).contains("Not everyone sees the changes"), "Existing approved development supporter (Aling Belen) speaks finalized line")
		_check(str((beats_w[21] as Dictionary).get("text", "")) == "That's a good start. We'll be around whenever you need us.", "Welcome closing line matches finalized script")

	# Capture Wide Establishing Shot (Beat 0 settled) + Dialogue Mid-Shot (Beat 4 Kapitana Teresa)
	mq2_dir.jump_to_beat_for_capture(0)
	await _wait_frames(4)
	await _capture("v36_05_welcome_wide_formation.png")

	mq2_dir.jump_to_beat_for_capture(4)
	await _wait_frames(4)
	await _capture("v36_06_welcome_dialogue_teresa.png")

	# Advance smoothly to completion (normal completion -> triggers staggered dispersal!)
	mq2_dir.jump_to_beat_for_capture(21)
	await _wait_frames(2)
	mq2_dir.advance_step()
	# Wait during dispersal hold (1.25s) + brief walk to observe staggered natural dispersal
	await get_tree().create_timer(1.65).timeout
	_check(not mq2_dir.is_playing(), "CS_MQ02_01 finished cleanly")
	await _capture("v36_07_welcome_staggered_dispersal.png")

	# Verify villagers actually moved away from plaza gathering positions (natural walking!)
	var moving_or_moved := 0
	for nk2: String in expected_keys:
		var n2 := v_coord.get_npc(nk2)
		if n2 and is_instance_valid(n2):
			if n2.is_dispersing() or n2.mode == PamanaNPC.BehaviorMode.MOVING_TO_SCHEDULE or n2.mode == PamanaNPC.BehaviorMode.EXITING_SCENE:
				moving_or_moved += 1
	_check(moving_or_moved >= 6, "Villagers disperse naturally toward their daily locations without teleporting", "dispersing=%d/8" % moving_or_moved)

	# Verify OFFICIAL MQ2 ACTIVATION ONLY AFTER CS_MQ02_01 -> SQ 2.0 ("Getting to Know the Barangay")!
	_check(QuestManager.is_cs_mq02_01_done(), "CS_MQ02_01 marked completed")
	_check(not QuestManager.is_mq2_welcome_pending(), "Pre-welcome pending state cleared")
	_check(QuestManager.current_subquest_id == "2.0" and QuestManager.is_sq20_active(), "MQ2 officially activated & SQ 2.0 active AFTER welcome!", "current=%s" % QuestManager.current_subquest_id)
	await _wait_frames(6)
	if v_hud:
		_check(v_hud._mq_complete_banner.visible and v_hud._mq_banner_title.text.contains("ROOTS OF THE BARANGAY"), "MQ2 Official Activation Banner displayed", v_hud._mq_banner_title.text)
		await _capture("v36_08_mq2_activated_banner.png")

	# ==========================================================================
	# 4. TWO-STAGE INDIVIDUAL NPC CONVERSATIONS (STAGE 1 -> STAGE 2) + SAVE/LOAD
	# ==========================================================================
	var ev_count_before := InventoryManager.evidence.size()
	var npc_checks := [
		["aling_rosa", "PAM-ALING-ROSA", "How are things going at the farm, anak?"],
		["kapitana_teresa", "PAM-KAPITANA-TERESA", "Let me know if there's anything the barangay can help you with."],
		["mang_tomas", "PAM-MANG-TOMAS", "Good soil and patience make a good harvest."],
		["nestor_mercado", "PAM-NESTOR-MERCADO", "What would you like to sell today?"],
		["nelson_mercado", "PAM-NELSON-MERCADO", "Take a look at what we have in stock."],
		["mang_arturo", "PAM-MANG-ARTURO", "Keeping your tools in good condition?"],
		["junjun_dalisay", "PAM-JUNJUN-DALISAY", "I'm learning something new at the workshop every day!"],
		["aling_belen", "PAM-ALING-BELEN", "listening to both sides"],
	]
	for spec: Array in npc_checks:
		var nk3 := str(spec[0])
		var cid3 := str(spec[1])
		var stage2_substr := str(spec[2])
		var lines_s1 := NpcRosterFactory.build_dialogue_lines(nk3, cid3, "day")
		_check(lines_s1.size() >= 2 and lines_s1.size() <= 4, "Stage 1 personal follow-up for %s is 2–4 lines" % nk3, "lines=%d" % lines_s1.size())
		_check(GameStateManager.has_done_npc_personal_followup(nk3), "Stage 1 follow-up flag persisted for %s" % nk3)
		var lines_s2 := NpcRosterFactory.build_dialogue_lines(nk3, cid3, "day")
		var s2_txt := str((lines_s2[0] as Dictionary).get("text", "")) if not lines_s2.is_empty() else ""
		_check(s2_txt.contains(stage2_substr), "Stage 2 everyday dialogue for %s matches approved line" % nk3, s2_txt.left(48))

	_check(InventoryManager.evidence.size() == ev_count_before, "Casual personal follow-ups NEVER auto-credit formal investigation evidence!")

	# Save & Load persistence test for welcome + personal_followup_done flags
	var v_player := village.get_node_or_null("MapExplorerPlayer") as Node2D
	GameStateManager.save_game(false, v_player, TEST_SAVE_PATH)
	(GameStateManager.mq2_state["personal_followup_done"] as Dictionary).clear()
	GameStateManager.load_game(false, TEST_SAVE_PATH, false)
	_check(GameStateManager.has_done_npc_personal_followup("aling_rosa") and GameStateManager.has_done_npc_personal_followup("kapitana_teresa"), "Save/Load preserves personal_followup_done flags")
	_check(QuestManager.is_cs_mq02_01_done() and not QuestManager.is_mq2_welcome_pending(), "Save/Load prevents Village Welcome replay")

	# ==========================================================================
	# 5. COMPLETE MANUAL MQ2 SUBQUEST WALKTHROUGH (2.0 -> 2.1 -> 2.2 -> 2.3 -> 2.4 -> MQ3)
	# ==========================================================================
	# SQ 2.0 — Getting to Know the Barangay (2 manual exploration checkpoints -> activates SQ 2.1)
	var r20a := QuestManager.record_exploration_checkpoint("sq20_community", "map02_barangay")
	var r20b := QuestManager.record_exploration_checkpoint("sq20_marketplace", "map02_barangay")
	_check(bool(r20a.get("accepted", false)) and bool(r20b.get("completed", false)) and QuestManager.is_sq21_active(), "SQ 2.0 exploration completes and activates SQ 2.1!", "cur=%s" % QuestManager.current_subquest_id)

	# SQ 2.1 — Harvest 3 mature Pechay on MAP 01A (reconciled with 90s crop timer)
	await WorldRouter.travel_to("map01a_farm", "from_barangay")
	await _wait_until_not_transitioning()
	await _wait_frames(4)
	farm = get_tree().current_scene
	var grid := farm.get_node_or_null("FarmPlotGrid") as FarmPlotGrid
	if grid:
		for c_idx in range(3):
			var cell := Vector2i(2 + c_idx, 0)
			var wpos := grid.get_cell_center(cell)
			InventoryManager.select_slot(0) # Hoe
			farm.call("_use_selected_tool_at", wpos)
			InventoryManager.select_slot(2) # Pechay seed
			farm.call("_use_selected_tool_at", wpos)
			InventoryManager.select_slot(1) # Watering Can
			farm.call("_use_selected_tool_at", wpos)
		# Advance 90s real-time growth -> 100% maturity
		grid.tick_growth(90.0)
		InventoryManager.select_slot(4) # Sickle
		for c_idx2 in range(3):
			var cell2 := Vector2i(2 + c_idx2, 0)
			farm.call("_use_selected_tool_at", grid.get_cell_center(cell2))
	_check(QuestManager.is_subquest_completed("2.1") and QuestManager.current_subquest_id == "2.2", "SQ 2.1 manual 3-pechay harvest completes and directly activates SQ 2.2!", "cur=%s" % QuestManager.current_subquest_id)

	# SQ 2.2 — A Fair Day's Trade (sell pechay & buy seed via Mercado)
	InventoryManager.add_pesos(100)
	QuestManager.record_sq22_met_merchant("nestor")
	QuestManager.record_sq22_met_merchant("nelson")
	QuestManager.record_sq22_trade("sell_pechay")
	QuestManager.record_sq22_trade("buy")
	_check(QuestManager.is_subquest_completed("2.2") and QuestManager.current_subquest_id == "2.3", "SQ 2.2 manual trade completes and directly activates SQ 2.3!", "cur=%s" % QuestManager.current_subquest_id)

	# SQ 2.3 — Fix What Remains (meet Arturo & Junjun + gather 2 wood, 2 tin, 4 nails + manual farm toolshed repair!)
	QuestManager.record_sq23_met_craftsman("arturo")
	QuestManager.record_sq23_met_craftsman("junjun")
	InventoryManager.add_item("wood", 2)
	InventoryManager.add_item("corrugated_tin", 2)
	InventoryManager.add_item("nails", 4)
	var f_player := farm.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	if f_player:
		f_player.global_position = Vector2(195, 324)
	farm.call("_handle_interact")
	await _wait_frames(3)
	_check(QuestManager.is_subquest_completed("2.3") and QuestManager.is_toolshed_repaired() and QuestManager.current_subquest_id == "2.4", "SQ 2.3 manual farm toolshed repair completes and activates SQ 2.4!", "cur=%s" % QuestManager.current_subquest_id)

	# SQ 2.4 — Formal interviews (Mang Tomas, Aling Belen, Aling Rosa) + Meeting Reference + Comparison -> CS_MQ02_02 -> CS_MQ02_03
	NpcRosterFactory.build_dialogue_lines("mang_tomas", "PAM-MANG-TOMAS", "day")
	NpcRosterFactory.build_dialogue_lines("aling_belen", "PAM-ALING-BELEN", "day")
	NpcRosterFactory.build_dialogue_lines("aling_rosa", "PAM-ALING-ROSA", "day")
	QuestManager.record_sq24_account("meeting_ref")
	_check(QuestManager.has_all_sq24_sources(), "All 4 SQ 2.4 sources collected cleanly")
	_check(QuestManager.commit_sq24_comparison() and QuestManager.is_cs_mq02_02_eligible(), "SQ 2.4 comparison unlocks CS_MQ02_02 (Divided Voices)")
	_check(QuestManager.commit_cs_mq02_02() and QuestManager.is_subquest_completed("2.4"), "CS_MQ02_02 logs riverside lead and completes SQ 2.4")
	_check(QuestManager.is_cs_mq02_03_eligible(), "CS_MQ02_03 (Beyond the Barangay) eligible after SQ 2.1–2.4 + CS_MQ02_01/02")
	_check(not WorldRouter.is_area_unlocked("map03_riverside"), "Riverside & Forest STILL locked until CS_MQ02_03 commits")
	_check(QuestManager.commit_cs_mq02_03() and QuestManager.is_chapter_completed(2), "CS_MQ02_03 completes MQ2")
	_check(WorldRouter.is_area_unlocked("map03_riverside") and QuestManager.current_subquest_id == "3.0" and QuestManager.is_sq30_active(), "Riverside & Forest unlocks and SQ 3.0 activates ONLY after full MQ2 completion!")

	# ==========================================================================
	# 6. MALE PROTAGONIST (MARCO) + SKIP PARITY VERIFICATION
	# ==========================================================================
	GameStateManager.setup_mq2_preview_handoff("male", "Marco")
	await WorldRouter.travel_to("map02_barangay", "from_farm")
	await _wait_until_not_transitioning()
	await _wait_frames(3)
	village = get_tree().current_scene
	v_coord = village.get_node_or_null("NPCLayer") as NpcSceneCoordinator
	mq2_dir = village.get_node_or_null("MQ2CutsceneDirector") as MQ2CutsceneDirector
	var t_m_start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_m_start < 3000 and mq2_dir and not mq2_dir.is_playing():
		await get_tree().process_frame
	_check(mq2_dir != null and mq2_dir.is_playing(), "CS_MQ02_01 auto-triggered cleanly for Male Protagonist (Marco)")
	if mq2_dir and mq2_dir.is_playing():
		mq2_dir.trigger_skip()
		await _wait_frames(5)
	_check(not mq2_dir.is_playing() and QuestManager.is_cs_mq02_01_done() and QuestManager.current_subquest_id == "2.0" and QuestManager.is_sq20_active(), "Skip parity matches normal completion (CS_MQ02_01 done & SQ 2.0 active)")
	var teresa_out := v_coord.get_npc("kapitana_teresa_welcome") if v_coord else null
	_check(teresa_out == null or not teresa_out.is_present, "Skip parity hides Kapitana Teresa outdoors cleanly (no duplicate outside Hall)")
	var rosa_out := v_coord.get_npc("aling_rosa") if v_coord else null
	_check(rosa_out != null and rosa_out.is_present and rosa_out.global_position.distance_to(Vector2(880, 724)) > 20.0, "Skip parity restores outdoor villagers to verified daily anchors", str(rosa_out.global_position) if rosa_out else "null")
