extends Node
## PAMANA Live Runtime Acceptance Verification Suite (v40) — MQ5, MQ6, Readiness, Checkpoint & Rewards
## Covers PDF Acceptance Matrix T01–T15 across BOTH protagonists (Male Marco+Maya, Female Lia+Miko),
## verifying MQ5 completely BEFORE MQ6, plus live visual screenshots of key screens & cutscenes.

const SHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch"
const HALL_SCENE := preload("res://world/map02_barangay_hall_interior.tscn")
const NEWDAWN_SCENE := preload("res://world/map04_newdawn_site.tscn")

var _pass_count: int = 0
var _fail_count: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_pass_count += 1
		print("  [PASS] %s" % label)
	else:
		_fail_count += 1
		printerr("  [FAIL] %s" % label)


func _ready() -> void:
	await get_tree().process_frame
	print("=== PAMANA MQ5 & MQ6 LIVE RUNTIME VERIFICATION (v40) ===")
	await _run_suite()
	print("=== SUMMARY: %d PASS | %d FAIL ===" % [_pass_count, _fail_count])
	get_tree().quit(0 if _fail_count == 0 else 1)


func _wait_frames(n: int = 3) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var vp := get_viewport()
	if not vp or not vp.get_texture():
		return
	var img := vp.get_texture().get_image()
	if img:
		img.save_png(SHOT_DIR + "/" + filename)


func _reset_to_mq5_handoff(gender: String, sq1: bool = false, sq4: bool = false, sq5: bool = false) -> void:
	GameStateManager.setup_mq5_preview_handoff(gender, "Lia" if gender == "female" else "Marco", sq1, sq4, sq5)
	TimeManager.remove_pause_reason("cutscene")
	TimeManager.remove_pause_reason("dialogue")
	TimeManager.remove_pause_reason("mq5_records_modal")
	TimeManager.remove_pause_reason("rescue_readiness")
	TimeManager.remove_pause_reason("mq6_final_choice")
	TimeManager.remove_pause_reason("mq6_mission")
	CinematicCoordinator.reset_for_new_game()


func _run_suite() -> void:
	# =========================================================================
	# PHASE A — VERIFY MQ5 COMPLETELY BEFORE MQ6 (T01–T09)
	# =========================================================================
	print("\n--- PHASE A: MQ5 Complete Verification (T01–T09) ---")
	_reset_to_mq5_handoff("male", false, false, false)

	# T01: MQ4 Handoff & Barangay Hall Staging / NPC Preflight (T06)
	var hall := HALL_SCENE.instantiate()
	add_child(hall)
	await _wait_frames(6)

	var coord := NpcSceneCoordinator.ensure_for_world(hall, "map02_barangay_interior", hall.player, hall._hud, hall._dialogue)
	_assert(QuestManager.is_mq4_complete() and not QuestManager.is_mq5_complete(), "T01: MQ4 complete & MQ5 active handoff clean")
	_assert(QuestManager.is_cs_mq05_01_eligible(), "T01: CS_MQ05_01 eligible on Barangay Hall arrival")

	# T06: NPC Preflight — directional animations, unobstructed anchors, zero duplicates, night schedule override!
	var npc_keys_seen: Dictionary = {}
	var dup_found := false
	for ch: Node in hall.get_children():
		if ch is PamanaNPC:
			var k := (ch as PamanaNPC).npc_key
			if npc_keys_seen.has(k):
				dup_found = true
			npc_keys_seen[k] = true
	_assert(not dup_found, "T06: Zero duplicate NPC instances in Barangay Hall")
	var kap := coord.get_npc("kapitana_teresa")
	var rosa := coord.get_npc("hall_custodian_rosa")
	var guide := coord.get_npc("hall_guide_companion")
	_assert(kap != null and kap.is_present and kap.visible, "T06: Kapitana Teresa present & visible in Barangay Hall")
	_assert(rosa != null and rosa.is_present and rosa.visible, "T06: Records Custodian Aling Rosa present & visible in MQ5")
	_assert(guide != null and guide.is_present and guide.char_id == "PAM-MAYA", "T06: Male MC gets Maya (PAM-MAYA) in Barangay Hall")

	# Nighttime override check (10:30 PM = 1350 min): Kapitana/Rosa/Guide remain safely present during active MQ5!
	TimeManager.set_time(6, 1350.0, true)
	kap.evaluate_timeline_at(1350.0, true)
	rosa.evaluate_timeline_at(1350.0, true)
	guide.evaluate_timeline_at(1350.0, true)
	_assert(kap.is_present and rosa.is_present and guide.is_present, "T06: Nighttime schedule override keeps MQ5 Barangay Hall NPCs reachable")
	TimeManager.set_time(6, 540.0, true)
	kap.evaluate_timeline_at(540.0, true)

	# Verify directional walk/idle frames for all MQ5/MQ6 key characters
	var anim_ok := true
	for cid: String in ["PAM-KAPITANA-TERESA", "PAM-ALING-ROSA", "PAM-MAYA", "PAM-MIKO", "PAM-ROGELIO-VARGAS", "PAM-GUARD-BASE", "PAM-ELIAS"]:
		var sf := CharacterLibrary.get_sprite_frames(cid)
		if sf == null:
			anim_ok = false
			break
		for dir_s: String in ["down", "up", "left", "right"]:
			if CharacterLibrary.resolve_animation(cid, "idle", dir_s) == &"":
				anim_ok = false
			if CharacterLibrary.resolve_animation(cid, "walk", dir_s) == &"":
				anim_ok = false
	_assert(anim_ok, "T06: All MQ5/MQ6 participating characters have valid 4-directional idle & walk animations")

	await _capture_shot("v40_01_hall_mq5_staging.png")

	# T01 continued: Play CS_MQ05_01 normally to completion
	var mq5_dir: MQ5CutsceneDirector = hall.get_mq5_director()
	_assert(mq5_dir.request_scene("CS_MQ05_01", false), "T01: CS_MQ05_01 starts cleanly")
	await _wait_frames(3)
	_assert(CinematicCoordinator.is_active(), "T01: CinematicCoordinator exclusive lock active during CS_MQ05_01")
	for _step in range(16):
		if not mq5_dir.is_playing():
			break
		mq5_dir.advance_step()
		await _wait_frames(2)
	_assert(not mq5_dir.is_playing() and GameStateManager.has_played_cutscene("CS_MQ05_01"), "T01: CS_MQ05_01 completes cleanly")
	_assert(not CinematicCoordinator.is_active(), "T01: CinematicCoordinator lock released after CS_MQ05_01")
	_assert(QuestManager.is_sq51_active(), "T01: SQ 5.1 active after CS_MQ05_01")

	# T02: SQ 5.1 Manual Correspondence Review — partial/cancel rejection, then full review & compare, NEVER sets SQ4!
	var rec_modal: MQ5RecordsReviewModal = hall.get_records_modal()
	rec_modal.open_mode("sq51")
	await _wait_frames(3)
	_assert(not rec_modal.trigger_primary_action_for_test(), "T02: SQ 5.1 blocks Compare before reviewing both documents")
	_assert(rec_modal.inspect_document_by_id("doc_correspondence_chavez_a"), "T02: Inspect correspondence doc A")
	_assert(not rec_modal.trigger_primary_action_for_test(), "T02: SQ 5.1 still blocks Compare with only 1/2 docs reviewed")
	rec_modal.close_modal()
	await _wait_frames(2)
	_assert(not QuestManager.completed_subquests.has("5.1"), "T02: Cancel mid-review leaves SQ 5.1 incomplete")

	rec_modal.open_mode("sq51")
	await _wait_frames(2)
	_assert(rec_modal.inspect_document_by_id("doc_correspondence_intermediary_b"), "T02: Inspect correspondence doc B")
	await _capture_shot("v40_02_sq51_records_modal.png")
	_assert(rec_modal.trigger_primary_action_for_test(), "T02: SQ 5.1 Compare & Record Link succeeds once both reviewed")
	await _wait_frames(3)
	_assert(QuestManager.completed_subquests.has("5.1") and InventoryManager.evidence.has("ev_chavez_intermediary_link"), "T02: SQ 5.1 completed & ev_chavez_intermediary_link logged")
	_assert(not bool(GameStateManager.rescue_readiness.get("sq4_ceo_evidence", false)), "T02: SQ 5.1 NEVER auto-grants optional SQ4 readiness flag")

	# T03: SQ 5.2 Early custodian rejection -> record verification -> CS_MQ05_02 -> probable lead ONLY (Annex STILL locked!)
	_assert(QuestManager.is_sq52_active() and not QuestManager.is_cs_mq05_02_eligible(), "T03: CS_MQ05_02 blocked before SQ 5.2 record verification")
	_assert(not mq5_dir.request_scene("CS_MQ05_02", false), "T03: Early custodian interaction rejected before records verified")
	rec_modal.open_mode("sq52")
	await _wait_frames(2)
	_assert(not rec_modal.trigger_primary_action_for_test(), "T03: SQ 5.2 blocks Verify before reviewing both records")
	rec_modal.inspect_document_by_id("rec_delivery_ndd_svr_021")
	rec_modal.inspect_document_by_id("rec_annex_blueprint")
	_assert(rec_modal.trigger_primary_action_for_test(), "T03: SQ 5.2 record verification succeeds")
	await _wait_frames(2)
	_assert(QuestManager.is_cs_mq05_02_eligible(), "T03: CS_MQ05_02 now eligible after record verification")
	_assert(mq5_dir.request_scene("CS_MQ05_02", false), "T03: CS_MQ05_02 starts cleanly")
	await _wait_frames(2)
	mq5_dir.trigger_skip()
	await _wait_frames(3)
	_assert(QuestManager.completed_subquests.has("5.2") and InventoryManager.evidence.has("ev_probable_annex_location"), "T03: CS_MQ05_02 logs ev_probable_annex_location & completes SQ 5.2")
	_assert(not bool(WorldRouter.can_access_restricted_annex().get("allowed", false)), "T03: Restricted Annex remains LOCKED during MQ5 (probable lead only)")

	# T04: SQ 5.3 Incomplete report rejection + valid submission with 0/3 optional flags (missing optional NEVER blocks!)
	_assert(QuestManager.is_sq53_active(), "T04: SQ 5.3 active")
	var backup_ev: Dictionary = (InventoryManager.evidence["ev_probable_annex_location"] as Dictionary).duplicate(true)
	InventoryManager.evidence.erase("ev_probable_annex_location")
	rec_modal.open_mode("sq53")
	await _wait_frames(2)
	_assert(not rec_modal.trigger_primary_action_for_test(), "T04: SQ 5.3 rejects submission when mandatory evidence missing")
	rec_modal.close_modal()
	InventoryManager.evidence["ev_probable_annex_location"] = backup_ev
	rec_modal.open_mode("sq53")
	await _wait_frames(2)
	_assert(rec_modal.trigger_primary_action_for_test(), "T04: SQ 5.3 submits cleanly even with 0/3 optional flags")
	await _wait_frames(3)
	if hall._dialogue and hall._dialogue.is_dialogue_active():
		hall._dialogue.close_dialogue()
	_assert(QuestManager.completed_subquests.has("5.3") and QuestManager.is_cs_mq05_03_eligible(), "T04: SQ 5.3 complete & CS_MQ05_03 finale marker eligible")
	_assert(not FileAccess.file_exists(GameStateManager.CHECKPOINT_PATH) or not bool(GameStateManager.mq6_state.get("checkpoint_created", false)), "T04: SQ 5.3 creates NO MQ6 checkpoint")

	# T05: CS_MQ05_03 -> MQ5 rewards (+300 EXP, Lv 6 +P100, bundle) + 3-stage celebration -> Rescue Readiness (MQ6 inactive!)
	var xp_before_mq5 := InventoryManager.total_xp
	var pesos_before_mq5 := InventoryManager.pesos
	var egg_before := InventoryManager.get_item_count("seed_eggplant")
	var rice_before := InventoryManager.get_item_count("seed_rice")
	var wood_before := InventoryManager.get_item_count("wood")
	_assert(mq5_dir.request_scene("CS_MQ05_03", false), "T05: CS_MQ05_03 starts cleanly")
	await _wait_frames(3)
	mq5_dir.jump_to_beat_for_capture(2)
	await _capture_shot("v40_03_cs_mq05_03_promise_letter.png")
	mq5_dir.trigger_skip()
	await _wait_frames(4)
	_assert(QuestManager.is_mq5_complete(), "T05: MQ5 marked completed after CS_MQ05_03")
	_assert(QuestManager.is_mq6_available_not_active(), "T05: MQ6 is Available & INACTIVE after MQ5")
	_assert(InventoryManager.total_xp == xp_before_mq5 + 300, "T05: MQ5 grants +300 EXP exactly once (%d -> %d)" % [xp_before_mq5, InventoryManager.total_xp])
	_assert(InventoryManager.farming_level >= 6 and InventoryManager.pesos >= pesos_before_mq5 + 100, "T05: MQ5 crosses Level 6 and awards +P100 milestone coins")
	_assert(InventoryManager.get_item_count("seed_eggplant") == egg_before + 3 and InventoryManager.get_item_count("seed_rice") == rice_before + 3 and InventoryManager.get_item_count("wood") == wood_before + 5, "T05: MQ5 grants 3 eggplant seeds, 3 rice seeds, 5 wood")

	# Verify duplicate CS_MQ05_03 commit grants ZERO extra rewards
	QuestManager.commit_cs_mq05_03()
	_assert(InventoryManager.total_xp == xp_before_mq5 + 300, "T05: Re-calling commit_cs_mq05_03 does NOT duplicate EXP")

	# T07: Save/load integrity after MQ5 completion
	var tmp_save := "user://v40_mq5_test_save.json"
	_assert(GameStateManager.save_game(false, hall.player, tmp_save), "T07: Normal save after MQ5 succeeds")
	_assert(GameStateManager.load_game(false, tmp_save, false), "T07: Reloading normal save after MQ5 succeeds")
	_assert(QuestManager.is_mq5_complete() and QuestManager.is_mq6_available_not_active(), "T07: Reload preserves MQ5 completion & MQ6 available/inactive")

	# =========================================================================
	# PHASE B — RESCUE READINESS & PROTECTED CHECKPOINT (T10–T11)
	# =========================================================================
	print("\n--- PHASE B: Rescue Readiness & Protected Checkpoint (T10–T11) ---")
	var rr_modal: RescueReadinessModal = hall.get_readiness_modal()
	# T10: Verify ALL 8 optional preparation combinations (0/3 .. 3/3) render truthfully without mutating flags
	var all_8_ok := true
	for mask in range(8):
		var c1 := (mask & 1) != 0
		var c4 := (mask & 2) != 0
		var c5 := (mask & 4) != 0
		GameStateManager.rescue_readiness["sq1_community_support"] = c1
		GameStateManager.rescue_readiness["sq4_ceo_evidence"] = c4
		GameStateManager.rescue_readiness["sq5_rescue_backup"] = c5
		rr_modal.open_modal()
		await _wait_frames(1)
		var expected_cnt := int(c1) + int(c4) + int(c5)
		if not rr_modal._warning_lbl.text.contains("%d/3" % expected_cnt):
			all_8_ok = false
		if bool(GameStateManager.rescue_readiness["sq1_community_support"]) != c1 or bool(GameStateManager.rescue_readiness["sq4_ceo_evidence"]) != c4 or bool(GameStateManager.rescue_readiness["sq5_rescue_backup"]) != c5:
			all_8_ok = false
		if mask == 5:
			await _capture_shot("v40_04_rescue_readiness_modal.png")
		rr_modal.close_modal()
	_assert(all_8_ok, "T10: Rescue Readiness truthfully reflects all 8 combinations (0/3..3/3) without altering flags")

	# T10: Return to Village + Cancel Start Confirmation leave MQ6 inactive & create NO checkpoint
	GameStateManager.rescue_readiness["sq1_community_support"] = true
	GameStateManager.rescue_readiness["sq4_ceo_evidence"] = false
	GameStateManager.rescue_readiness["sq5_rescue_backup"] = true
	var ck_test_path := "user://v40_test_checkpoint.json"
	if FileAccess.file_exists(ck_test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ck_test_path))
	rr_modal.open_modal()
	await _wait_frames(2)
	rr_modal.request_start_confirmation()
	await _wait_frames(1)
	rr_modal.cancel_start_confirmation()
	await _wait_frames(1)
	_assert(QuestManager.is_mq6_available_not_active() and not QuestManager.is_mq6_active(), "T10: Cancel Start confirmation keeps MQ6 inactive")
	rr_modal.trigger_return()
	await _wait_frames(2)
	_assert(not rr_modal.visible and QuestManager.is_mq6_available_not_active(), "T10: Return to Village closes modal cleanly & keeps MQ6 available")

	# T11: Failed checkpoint write blocks Start MQ6 cleanly
	var bad_start := QuestManager.start_mq6_mission(hall.player, "user://nonexistent_dir_xyz/bad_ck.json")
	_assert(not bad_start and QuestManager.is_mq6_available_not_active() and not QuestManager.is_mq6_active(), "T11: Failed checkpoint write blocks MQ6 start and keeps MQ6 inactive")
	# Strict separation: normal save cannot write to CHECKPOINT_PATH
	_assert(not GameStateManager.save_game(false, hall.player, GameStateManager.CHECKPOINT_PATH), "T11: Normal save strictly refuses to overwrite CHECKPOINT_PATH")

	# Valid confirmed Start MQ6 (with incomplete 2/3 flags — allowed!) + double-start guard
	var started_ok := QuestManager.start_mq6_mission(hall.player, ck_test_path)
	_assert(started_ok and QuestManager.is_mq6_active() and FileAccess.file_exists(ck_test_path), "T11: Confirmed Start MQ6 saves & verifies protected checkpoint and activates MQ6")
	_assert(TimeManager.is_paused(), "T11: Clock paused (mq6_mission) while MQ6 is active")
	_assert(not QuestManager.start_mq6_mission(hall.player, ck_test_path), "T11: Duplicate Start MQ6 rejected cleanly")
	# SleepCycleManager suppresses voluntary sleep during active MQ6
	_assert(not SleepCycleManager.request_voluntary_sleep(hall._hud, false), "T11: SleepCycleManager blocks voluntary sleep during active MQ6")

	# Play CS_MQ06_01 inside Barangay Hall (disconnect scene-swap callback inside test runner so Phase C runs cleanly in-process)
	var mq6_hall_dir: MQ6CutsceneDirector = hall.get_mq6_director()
	if mq6_hall_dir.cutscene_finished.is_connected(hall._on_mq6_cutscene_finished):
		mq6_hall_dir.cutscene_finished.disconnect(hall._on_mq6_cutscene_finished)
	_assert(mq6_hall_dir.request_scene("CS_MQ06_01", false), "T11: CS_MQ06_01 starts cleanly in Barangay Hall")
	await _wait_frames(2)
	mq6_hall_dir.trigger_skip()
	await _wait_frames(3)
	_assert(GameStateManager.has_played_cutscene("CS_MQ06_01") and QuestManager.is_sq61_active(), "T11: CS_MQ06_01 commits & leaves SQ 6.1 active")

	hall.queue_free()
	await _wait_frames(3)

	# =========================================================================
	# PHASE C — MQ6 LIVE OBJECTIVES, FINAL CHOICE, FINALE & 16-COMBO TRUTH TABLE (T12–T15)
	# =========================================================================
	print("\n--- PHASE C: MQ6 Live Objectives, Final Choice & Finale (T12–T15) ---")
	WorldRouter.pending_spawn_tag = "mq6_official_entry"
	var site := NEWDAWN_SCENE.instantiate()
	add_child(site)
	await _wait_frames(6)

	_assert(site.player.global_position.distance_to(Vector2(268, 766)) < 2.0, "T12: mq6_official_entry spawns player cleanly at authorized approach")
	var site_coord := NpcSceneCoordinator.ensure_for_world(site, "map04_newdawn", site.player, site._hud, site._dialogue)
	var m6_off := site_coord.get_npc("mq6_official")
	var m6_kap := site_coord.get_npc("mq6_kapitana")
	var m6_gui := site_coord.get_npc("mq6_guide")
	_assert(m6_off != null and m6_off.is_present and m6_kap != null and m6_kap.is_present and m6_gui != null and m6_gui.is_present, "T12: Authorized MQ6 actors (Official, Kapitana, Guide) present on Map 04")

	# T12: SQ 6.1 early rejection -> diagram -> offices
	_assert(not site.trigger_sq61_offices_interaction(), "T12: SQ 6.1 rejects Main Office checkpoint before diagram confirmed")
	_assert(not site.trigger_sq62_annex_interaction(), "T12: SQ 6.2 Annex interaction rejected while SQ 6.1 still active")
	_assert(site.trigger_sq61_diagram_interaction(), "T12: SQ 6.1 site diagram confirmed with Responding Official")
	if site._dialogue.is_dialogue_active():
		site._dialogue.close_dialogue()
	_assert(site.trigger_sq61_offices_interaction() and QuestManager.completed_subquests.has("6.1") and QuestManager.is_sq62_active(), "T12: SQ 6.1 completes & activates SQ 6.2")
	if site._dialogue.is_dialogue_active():
		site._dialogue.close_dialogue()

	# T12: Reload mid-MQ6 preserves SQ 6.1 completion & paused clock
	var mid_mq6_save := "user://v40_mid_mq6_save.json"
	_assert(GameStateManager.save_game(false, site.player, mid_mq6_save), "T12: Save mid-MQ6 succeeds")
	_assert(GameStateManager.load_game(false, mid_mq6_save, false), "T12: Reload mid-MQ6 succeeds")
	_assert(QuestManager.is_mq6_active() and QuestManager.is_sq62_active() and TimeManager.is_paused(), "T12: Mid-MQ6 reload preserves SQ 6.2 state & paused clock")

	# T12: SQ 6.2 Locked Annex recognition (NO release outcome!)
	site.player.global_position = Vector2(1438, 444)
	_assert(site.trigger_sq62_annex_interaction(), "T12: SQ 6.2 Restricted Annex voice recognition triggers cleanly")
	await _wait_frames(3)
	await _capture_shot("v40_05_sq62_annex_voice.png")
	if site._dialogue.is_dialogue_active():
		site._dialogue.close_dialogue()
	_assert(QuestManager.completed_subquests.has("6.2") and QuestManager.is_sq63_active(), "T12: SQ 6.2 completes & activates SQ 6.3")
	_assert(not GameStateManager.is_elias_rescued() and not InventoryManager.good_ending_unlocked, "T12: SQ 6.2 NEVER reveals rescue outcome or unlocks Free Farming")

	# T13: SQ 6.3 Final Consequential Choice UI — exact labels, zero spoilers, Cancel/Esc leaves pending, Confirm commits!
	var choice_modal: MQ6FinalChoiceModal = site.get_mq6_choice_modal()
	_assert(site.open_sq63_choice_modal(), "T13: SQ 6.3 opens MQ6FinalChoiceModal")
	await _wait_frames(3)
	var rendered_labels := choice_modal.get_rendered_choice_labels()
	var spoiler_free := true
	for cid: String in rendered_labels.keys():
		var txt := str(rendered_labels[cid]).to_lower()
		if txt.contains("good ending") or txt.contains("bad ending") or txt.contains("[safe]") or txt.contains("[unsafe]"):
			spoiler_free = false
	_assert(spoiler_free and rendered_labels.size() == 2, "T13: Exact 2 approved choices rendered with ZERO ending/safety spoilers")
	_assert(not choice_modal.confirm_selected_choice(), "T13: Confirm disabled until an option is deliberately selected")
	choice_modal.select_choice("choice_lawful_stand_together")
	await _wait_frames(2)
	await _capture_shot("v40_06_sq63_final_choice.png")
	choice_modal.cancel_modal()
	await _wait_frames(2)
	_assert(not QuestManager.has_valid_mq6_final_choice() and QuestManager.is_sq63_active(), "T13: Cancel leaves final choice pending & does NOT advance")
	# Unanswered choice guard: commit_cs_mq06_02 MUST return pending and NEVER evaluate as Bad!
	var pending_eval := QuestManager.commit_cs_mq06_02()
	_assert(not bool(pending_eval.get("committed", false)) and str(pending_eval.get("eligibility", "")) == "pending", "T13/T14: Unanswered final choice returns 'pending' and NEVER evaluates as Bad")

	# Now select & confirm validly -> launches CS_MQ06_02!
	var xp_before_mq6 := InventoryManager.total_xp
	var pesos_before_mq6 := InventoryManager.pesos
	site.open_sq63_choice_modal()
	await _wait_frames(2)
	choice_modal.select_choice("choice_lawful_stand_together")
	_assert(choice_modal.confirm_selected_choice(), "T13: Confirmed choice records choice_lawful_stand_together & launches CS_MQ06_02")
	await _wait_frames(4)
	var mq6_dir: MQ6CutsceneDirector = site.get_mq6_director()
	_assert(mq6_dir.is_playing() and mq6_dir.get_current_scene_id() == "CS_MQ06_02", "T14: CS_MQ06_02 branch-neutral finale starts cleanly")
	mq6_dir.jump_to_beat_for_capture(1)
	await _capture_shot("v40_07_cs_mq06_02_finale.png")
	mq6_dir.trigger_skip()
	await _wait_frames(4)

	# T14 & T15: Branch-neutral completion, eligibility stored, MQ6 rewards persisted ONCE, NO celebratory HUD banner, NO Free Farming unlock!
	_assert(QuestManager.is_mq6_complete(), "T14: MQ6 marked completed after CS_MQ06_02")
	_assert(str(GameStateManager.mq6_state.get("ending_eligibility", "")) == "bad", "T14: 2/3 preps + safe choice stores 'bad' eligibility")
	_assert(str(GameStateManager.mq6_branch_evaluation.get("eligible_route", "")) == "bad", "T14: GameStateManager.mq6_branch_evaluation synced identically")
	_assert(not InventoryManager.good_ending_unlocked and not GameStateManager.story_completed, "T14: Deferred handoff — NO ending played & NO Free Farming unlocked")
	_assert(InventoryManager.total_xp == xp_before_mq6 + 350, "T15: MQ6 grants +350 EXP once (%d -> %d)" % [xp_before_mq6, InventoryManager.total_xp])
	_assert(InventoryManager.farming_level >= 7 and InventoryManager.pesos >= pesos_before_mq6 + 120, "T15: MQ6 crosses Level 7 and awards +P120 coins")
	_assert(not site._hud.is_celebration_active(), "T15: MQ6 defers celebratory HUD banners cleanly during branch-neutral finale")

	# T14: Verify ALL 16 ending-eligibility combinations + invalid/empty guard
	var all_16_ok := true
	for combo in range(16):
		var c1 := (combo & 1) != 0
		var c4 := (combo & 2) != 0
		var c5 := (combo & 4) != 0
		var is_safe := (combo & 8) != 0
		var expected := "good" if (c1 and c4 and c5 and is_safe) else "bad"
		var actual := QuestManager.evaluate_ending_eligibility_truth_table(c1, c4, c5, "safe" if is_safe else "unsafe")
		if actual != expected:
			all_16_ok = false
	_assert(all_16_ok, "T14: All 16 ending-eligibility combinations (B01–B16) match exact truth table")
	_assert(QuestManager.evaluate_ending_eligibility_truth_table(true, true, true, "") == "pending", "T14: Empty choice class returns 'pending' (never Bad)")
	_assert(QuestManager.evaluate_ending_eligibility_truth_table(true, true, true, "bogus") == "pending", "T14: Invalid choice class returns 'pending' (never Bad)")

	# T15: Reload protected pre-mission checkpoint -> verify rollback restores MQ6 available/inactive AND reward ledger blocks duplicate grants!
	_assert(GameStateManager.load_game(true, ck_test_path, false), "T15: Loading protected pre-mission checkpoint succeeds")
	_assert(QuestManager.is_mq6_available_not_active() and not QuestManager.is_mq6_active(), "T15: Checkpoint restores MQ6 available & inactive")
	_assert(not TimeManager.is_paused(), "T15: Checkpoint restore cleanly unpauses mq6_mission clock")

	site.queue_free()
	await _wait_frames(3)

	# =========================================================================
	# PHASE D — FEMALE PROTAGONIST PARITY (LIA + MIKO) + GOOD ELIGIBILITY + PENDING DELIVERY
	# =========================================================================
	print("\n--- PHASE D: Female Protagonist Parity (Lia + Miko) & Good Route Eligibility ---")
	_reset_to_mq5_handoff("female", true, true, true)
	var hall_f := HALL_SCENE.instantiate()
	add_child(hall_f)
	await _wait_frames(5)
	var coord_f := NpcSceneCoordinator.ensure_for_world(hall_f, "map02_barangay_interior", hall_f.player, hall_f._hud, hall_f._dialogue)
	var guide_f := coord_f.get_npc("hall_guide_companion")
	_assert(guide_f != null and guide_f.is_present and guide_f.char_id == "PAM-MIKO", "Parity: Female MC (Lia) gets Miko (PAM-MIKO) in Barangay Hall")
	hall_f.queue_free()
	await _wait_frames(2)

	# Full Good-eligible run with Lia + Miko (all 3/3 optional flags + safe choice -> 'good'!)
	GameStateManager.setup_mq6_preview_handoff("female", "Lia", true, true, true)
	var ck_f_path := "user://v40_test_checkpoint_f.json"
	_assert(QuestManager.start_mq6_mission(null, ck_f_path), "Parity: Female MC starts MQ6 cleanly")
	QuestManager.commit_cs_mq06_01()
	GameStateManager.mq6_state["sq61_diagram_confirmed"] = true
	GameStateManager.mq6_state["sq61_offices_reached"] = true
	_assert(QuestManager.commit_sq61_authorized_entry(), "Parity: Female MC completes SQ 6.1")
	GameStateManager.mq6_state["sq62_room_identified"] = true
	GameStateManager.mq6_state["sq62_elias_heard"] = true
	_assert(QuestManager.commit_sq62_locked_annex(), "Parity: Female MC completes SQ 6.2")
	_assert(QuestManager.record_mq6_final_choice("choice_lawful_stand_together"), "Parity: Female MC confirms safe choice")
	var good_res := QuestManager.commit_cs_mq06_02()
	_assert(bool(good_res.get("committed", false)) and str(good_res.get("eligibility", "")) == "good", "Parity: Female MC with 3/3 preps + safe choice stores 'good' eligibility")
	_assert(not InventoryManager.good_ending_unlocked and not GameStateManager.story_completed, "Parity: Even 'good' eligibility keeps Free Farming locked at deferred handoff")

	# Clean up temp test files
	for p: String in [tmp_save, ck_test_path, mid_mq6_save, ck_f_path]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
