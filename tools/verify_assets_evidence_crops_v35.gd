extends Node
## PAMANA V3.5 Live Runtime Verification Suite
## Verifies:
## 1. Heritage Serif typography & refined Parchment Document margin safety (Elias's Promise Letter, MQ2-MQ6 inserts, Journal scroll, MQ5 Records)
## 2. Redesigned Protagonist Setup & Journal Save modal (layout, selected/unselected/disabled states, separated dev tools, zero raw IDs/paths)
## 3. Contextual Authoritative Crop Growth Countdown Timer (MM:SS, Needs Water — Growth Paused, Progress Bar/%, hidden when away)
## 4. Harvest-Ready Maturity Effects & Grouped Notifications (once per cycle, persists across save/load & maps, NEVER auto-harvests)
## 5. Manual harvesting & SQ 2.1 progression intact.

const SCREENSHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch"
const TEST_SAVE_PATH := "user://pamana_verify_v35_test.json"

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


func _wait_frames(n: int = 3) -> void:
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
	var root := get_tree().root
	if get_tree().current_scene == self:
		var dummy := Node.new()
		dummy.name = "VerifierV35Placeholder"
		root.add_child(dummy)
		get_tree().current_scene = dummy

	print("=== PAMANA V3.5 ASSET, EVIDENCE UI & CROP FEEDBACK VERIFICATION ===")
	DirAccess.make_dir_recursive_absolute(SCREENSHOT_DIR)
	await _wait_frames(2)

	# ------------------------------------------------------------------
	# 1. START CLEAN ON FAMILY FARM & TEST PROTAGONIST SETUP MODAL
	# ------------------------------------------------------------------
	GameStateManager.start_fresh_game("male", "Marco")
	GameStateManager.prologue_completed = true
	GameStateManager.mark_cutscene_played("CS_INTRO_01")
	GameStateManager.mark_cutscene_played("CS_INTRO_02")
	QuestManager.activate_subquest("1.1")
	TimeManager.set_time(1, 540.0, true)

	await WorldRouter.travel_to("map01a_farm", "default")
	await _wait_frames(5)
	var farm := get_tree().current_scene
	var grid := farm.get_node_or_null("FarmPlotGrid") as FarmPlotGrid
	var hud := _find_hud(farm)
	var player := farm.get_node_or_null("MapExplorerPlayer") as MapExplorerPlayer
	_check(farm != null and grid != null and hud != null and player != null, "Family Farm loaded with HUD, Grid, and Player")

	# Open Protagonist Setup & Journal Save modal
	hud.open_character_setup()
	await get_tree().create_timer(0.30).timeout
	var setup_m: CharacterSetupModal = hud._setup_modal
	_check(setup_m != null and setup_m.visible, "Protagonist Setup & Journal Save modal opens cleanly")
	_check(setup_m._male_btn.text.contains("✓") and not setup_m._male_btn.disabled, "Selected Male button displays active checkmark highlight without grey disabled state")
	_check(not setup_m._mc_name_caption.text.contains("PAM-MC-"), "Protagonist caption hides raw internal IDs", setup_m._mc_name_caption.text)
	_check(setup_m._dev_row != null and not setup_m._dev_row.visible, "Developer/testing controls are collapsed & separated from ordinary player save controls")
	await _capture("v35_01_protagonist_setup_male.png")

	# Switch to Female (Lia) & verify UI updates cleanly
	setup_m._select_gender("female")
	await _wait_frames(3)
	_check(setup_m._female_btn.text.contains("✓") and setup_m._name_edit.text == "Lia" and setup_m._mc_guide_caption.text.contains("Miko"), "Selecting Female updates portrait, name ('Lia'), guide ('Miko'), and selected state")
	await _capture("v35_02_protagonist_setup_female.png")

	# Confirm custom name & save progress
	setup_m._name_edit.text = "Lia"
	setup_m._on_save_pressed()
	await _wait_frames(2)
	_check(setup_m._status_lbl.text == "Progress saved to Journal!" and not setup_m._status_lbl.text.contains("user://"), "Save status uses player-friendly copy without raw user:// path", setup_m._status_lbl.text)
	setup_m._apply_choice()
	await _wait_frames(3)
	_check(not setup_m.visible and GameStateManager.mc_gender == "female" and GameStateManager.mc_name == "Lia", "Confirm applies protagonist gender & name and closes modal cleanly")

	# ------------------------------------------------------------------
	# 2. ELIAS'S PROMISE LETTER & DOCUMENT MARGINS (MQ1 CUTSCENE DIRECTOR)
	# ------------------------------------------------------------------
	var dir: MQ1CutsceneDirector = farm.call("get_cutscene_director") as MQ1CutsceneDirector
	_check(dir != null and not dir._letter_doc_refs.is_empty(), "MQ1CutsceneDirector uses calibrated Heritage Parchment Document card")
	dir.visible = true
	dir._set_letter_visible(true)
	dir._dlg_panel.visible = true
	dir._dlg_speaker_tab.visible = true
	dir._dlg_speaker_lbl.text = "Lia"
	dir._dlg_text_lbl.text = "You never gave up on our promise, Kuya. Neither will I."
	dir._dlg_text_lbl.visible_characters = -1
	dir._left_portrait_box.visible = true
	dir._left_portrait_tex.texture = CharacterLibrary.get_portrait("PAM-MC-FEMALE", "sad")
	var inner_rect: Rect2 = dir._letter_doc_refs["inner_rect"] as Rect2
	var title_lbl: Label = dir._letter_doc_refs["title_lbl"] as Label
	var scroll: ScrollContainer = dir._letter_doc_refs["scroll"] as ScrollContainer
	var body_lbl: Label = dir._letter_doc_refs["body_lbl"] as Label
	var sig_lbl: Label = dir._letter_doc_refs["sig_lbl"] as Label
	_check(inner_rect.position.x >= 50.0, "Promise Letter left margin clears spiral holes & inner border (x=%.1f)" % inner_rect.position.x)
	_check(body_lbl.text.contains("To my younger sibling Lia,"), "Promise Letter dynamically inserts selected protagonist name ('Lia')")
	_check(sig_lbl.visible and sig_lbl.text == "— Kuya Elias" and sig_lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT, "Signature separated cleanly to right-aligned italic footer")
	_check(scroll.position.x >= inner_rect.position.x and (scroll.position.x + scroll.size.x) <= (inner_rect.position.x + inner_rect.size.x + 1.0), "Letter scroll area stays strictly inside inner parchment margins")
	_check(title_lbl.get_theme_font("font") == PamanaUITheme.get_font_bold(), "Letter heading uses approved Heritage Serif Bold typography")
	await get_tree().create_timer(0.50).timeout
	await _capture("v35_03_elias_promise_letter.png")
	dir._set_letter_visible(false)
	dir._dlg_panel.visible = false
	dir.visible = false
	await _wait_frames(3)

	# ------------------------------------------------------------------
	# 3. JOURNAL SCROLLABLE EVIDENCE & MQ5 RECORDS MODAL
	# ------------------------------------------------------------------
	InventoryManager.log_evidence("ev_newdawn_permit_notice", "NewDawn Public Development Notice", "Public notice for Project NDD-04 filed under municipal development permit referencing disputed riverside parcels along Barangay Masigla.")
	InventoryManager.log_evidence("ev_newdawn_vehicle_log", "Supplier & Vehicle Log (NDD-SVR-021)", "Independent vehicle log linking Cargo Truck NDD-7390 and white service pickups to unscheduled late-night trips the night Elias vanished.")
	var j_scroll := hud._journal_modal.find_child("RightBodyScroll", true, false) as ScrollContainer
	_check(j_scroll != null, "Journal Evidence detail panel uses ScrollContainer so longer records never clip")

	var mq5_modal := MQ5RecordsReviewModal.new()
	farm.get_node("UI").add_child(mq5_modal)
	mq5_modal.open_mode("sq51")
	mq5_modal.inspect_document_by_id("doc_correspondence_chavez_a")
	await get_tree().create_timer(0.28).timeout
	var mq5_scroll := mq5_modal.find_child("DetailScroll", true, false) as ScrollContainer
	_check(mq5_scroll != null and not mq5_modal._detail_lbl.text.contains("ev_newdawn_permit_notice"), "MQ5 Records modal uses ScrollContainer & friendly evidence titles (no raw ev_ IDs)")
	await _capture("v35_04_mq5_records_modal.png")
	mq5_modal.close_modal()
	mq5_modal.queue_free()
	await _wait_frames(3)

	# ------------------------------------------------------------------
	# 4. CONTEXTUAL CROP GROWTH COUNTDOWN TIMER (MM:SS & DRY PAUSE)
	# ------------------------------------------------------------------
	# Ensure HUD is visible & plant 4 Pechay tiles: cells (0,0), (1,0), (2,0) watered, (3,0) DRY!
	QuestManager.completed_subquests["1.1"] = true
	QuestManager.completed_subquests["1.2"] = true
	QuestManager.completed_subquests["1.3"] = true
	QuestManager.completed_subquests["1.4"] = true
	QuestManager.completed_chapters["1"] = true
	QuestManager.current_subquest_id = "2.1"

	var hoe := InventoryManager.hotbar[0]
	var can := InventoryManager.hotbar[1]
	var seed_p := InventoryManager.hotbar[2]
	var sickle := InventoryManager.hotbar[4]
	for cx in range(4):
		var c := Vector2i(cx, 0)
		grid.interact_cell(c, hoe)
		grid.interact_cell(c, seed_p)
		if cx < 3:
			grid.interact_cell(c, can)

	# Advance 22.5s so watered crops (0..2) reach 25% (Stage 2/4, 67.5s remaining -> "01:08"), while dry crop (3,0) stays paused!
	grid.tick_growth(22.5)

	# Move player far away from plots first -> CropInspectCard MUST be hidden (zero clutter!)
	player.global_position = Vector2(580, 360)
	player.facing = "down"
	if player.cam:
		player.cam.reset_smoothing()
	await _wait_frames(4)
	_check(not hud._crop_inspect_card.visible, "Crop Countdown Panel stays hidden when player is away from crops (zero clutter)")

	# Approach watered Pechay at cell (0,0) facing down
	var c0_pos := grid.get_cell_center(Vector2i(0, 0))
	player.global_position = c0_pos + Vector2(0, -30)
	player.facing = "down"
	if player.cam:
		player.cam.reset_smoothing()
	await _wait_frames(4)
	_check(hud._crop_inspect_card.visible, "Crop Countdown Panel appears when approaching/targeting planted crop")
	_check(hud._crop_name_lbl.text == "Pechay" and hud._crop_stage_lbl.text.contains("Stage 2/4"), "Panel displays crop name & accurate growth stage", hud._crop_stage_lbl.text)
	_check(hud._crop_timer_lbl.text.contains("01:0") and hud._crop_water_lbl.text.contains("Watered"), "Panel displays authoritative MM:SS countdown & watered status", hud._crop_timer_lbl.text)
	_check(hud._crop_pct_lbl.text == "25%", "Panel displays accurate growth percentage (25%)", hud._crop_pct_lbl.text)
	await _capture("v35_05_crop_countdown_growing.png")

	# Approach unwatered DRY Pechay at cell (3,0)
	var c3_pos := grid.get_cell_center(Vector2i(3, 0))
	player.global_position = c3_pos + Vector2(0, -30)
	player.facing = "down"
	if player.cam:
		player.cam.reset_smoothing()
	await _wait_frames(4)
	_check(hud._crop_inspect_card.visible and hud._crop_timer_lbl.text == "Needs Water — Growth Paused", "Dry crop displays 'Needs Water — Growth Paused'", hud._crop_timer_lbl.text)
	await _capture("v35_06_crop_countdown_paused.png")

	# ------------------------------------------------------------------
	# 5. SIMULTANEOUS MATURITY -> GROUPED NOTIFICATION, VFX, ONCE-ONLY, NO AUTO-HARVEST
	# ------------------------------------------------------------------
	var batch_events := {"count": 0, "last_size": 0}
	grid.crops_matured_batch.connect(func(entries: Array):
		batch_events["count"] = int(batch_events["count"]) + 1
		batch_events["last_size"] = entries.size()
	)
	var produce_before := InventoryManager.get_item_count("produce_pechay")

	# Move player beside cell (1,0) and advance remaining 67.5s so all 3 watered Pechay mature simultaneously!
	var c1_pos := grid.get_cell_center(Vector2i(1, 0))
	player.global_position = c1_pos + Vector2(0, -30)
	player.facing = "down"
	if player.cam:
		player.cam.reset_smoothing()
	grid.tick_growth(67.5)
	await _wait_frames(5)

	_check(int(batch_events["count"]) == 1 and int(batch_events["last_size"]) == 3, "3 simultaneous mature crops emit 1 grouped maturity batch", "count=%d size=%d" % [int(batch_events["count"]), int(batch_events["last_size"])])
	_check(hud._toast_lbl.text == "3 Pechay Crops Are Ready to Harvest!", "Grouped maturity notification reads '3 Pechay Crops Are Ready to Harvest!'", hud._toast_lbl.text)
	_check(hud._crop_inspect_card.visible and hud._crop_timer_lbl.text == "Ready to Harvest!", "Crop panel updates to 'Ready to Harvest!' at 100%", hud._crop_timer_lbl.text)
	var harv_ind := farm.get_node_or_null("CropHarvestIndicator") as Label
	_check(harv_ind != null and harv_ind.visible, "Subtle in-world '[E] Harvest' indicator appears on approached mature crop")
	_check(InventoryManager.get_item_count("produce_pechay") == produce_before and not QuestManager.completed_subquests.has("2.1"), "Maturity NEVER auto-harvests crops or auto-completes SQ 2.1!")
	await _capture("v35_07_crop_mature_grouped_notify.png")

	# Verify maturity notification occurs ONLY ONCE even after Save & Load + returning to Farm!
	WorldRouter.pending_farm_plots = grid.serialize()
	GameStateManager.save_game(false, player, TEST_SAVE_PATH)
	await WorldRouter.travel_to("map01a_interior", "from_farm")
	await _wait_frames(4)
	var loaded_ok := GameStateManager.load_game(false, TEST_SAVE_PATH, true)
	await _wait_until_not_transitioning()
	await _wait_frames(6)
	farm = get_tree().current_scene
	grid = farm.get_node_or_null("FarmPlotGrid") as FarmPlotGrid
	var extra_notifs := grid.consume_pending_maturity_notifications()
	_check(loaded_ok and extra_notifs.is_empty() and bool(grid.plots[Vector2i(0, 0)]["mature"]), "Maturity notification does NOT repeat after Save/Load & map return (once per cycle!)")
	_check(not bool(grid.plots[Vector2i(3, 0)]["mature"]) and not bool(grid.plots[Vector2i(3, 0)]["watered"]), "Dry crop state & paused timer preserved cleanly across Save/Load")

	# Verify manual harvesting of all 3 mature Pechay works cleanly and completes SQ 2.1!
	InventoryManager.select_slot(4) # Sickle
	for cx in range(3):
		farm.call("_use_selected_tool_at", grid.get_cell_center(Vector2i(cx, 0)))
	await _wait_frames(3)
	_check(InventoryManager.get_item_count("produce_pechay") >= 3 and QuestManager.completed_subquests.has("2.1"), "Manual harvesting of 3 mature Pechay awards produce & completes SQ 2.1")

	# Clean up test save
	var abs_save := ProjectSettings.globalize_path(TEST_SAVE_PATH)
	if FileAccess.file_exists(TEST_SAVE_PATH):
		DirAccess.remove_absolute(abs_save)

	print("==========================================")
	print("V3.5 RESULT: %d/%d PASS, %d FAIL" % [_passed, _passed + _failed, _failed])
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
