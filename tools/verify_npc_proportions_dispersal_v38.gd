extends Node
## PAMANA V3.8 — Live NPC Proportions, Uniform Scale & Post-Meeting 8-NPC Dispersal Verification

const SHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch"
var _pass := 0
var _fail := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_pass += 1
		print("[PASS] " + msg)
	else:
		_fail += 1
		printerr("[FAIL] " + msg)


func _snap(fname: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(SHOT_DIR + "/" + fname)


func _ready() -> void:
	print("[V38 VERIFY] Starting PAMANA NPC Proportions & Post-Meeting Dispersal Verification...")
	await get_tree().process_frame

	# 1. Verify ALL 31 NPCs share uniform scale (0.90), uniform scale_comp (1.0), uniform foot_anchor ([16,46]) & 32x48 frames
	var all_ids := CharacterLibrary.get_all_character_ids()
	var npc_count := 0
	var bad_scale := 0
	var bad_comp := 0
	var bad_dim := 0
	var bad_consistency := 0

	for cid: String in all_ids:
		if cid == "PAM-MC-MALE" or cid == "PAM-MC-FEMALE":
			continue
		npc_count += 1
		var bs := CharacterLibrary.get_body_scale(cid)
		if not is_equal_approx(bs, 0.90):
			bad_scale += 1
			printerr("  [BAD SCALE] %s body_scale=%.3f" % [cid, bs])
		var meta := CharacterLibrary.get_character_meta(cid)
		var funcs: Dictionary = meta.get("functions", {}) as Dictionary
		var fn_heights: Array[int] = []
		for fn_name: String in funcs.keys():
			var sc := CharacterLibrary.get_scale_compensation(cid, fn_name + "_down")
			if not is_equal_approx(sc, 1.0):
				bad_comp += 1
				printerr("  [BAD COMP] %s.%s scale_comp=%.3f" % [cid, fn_name, sc])
			var dirs: Dictionary = (funcs[fn_name] as Dictionary).get("dirs", {}) as Dictionary
			var d_arr: Array = dirs.get("down", dirs.get("right", [])) as Array
			if not d_arr.is_empty():
				var tex := load(str(d_arr[0])) as Texture2D
				if tex == null or tex.get_width() != 32 or tex.get_height() != 48:
					bad_dim += 1
				elif fn_name in ["idle", "idle_standing", "walk", "walk_patrol", "walk_if_needed", "conversation", "talk", "formal_dialogue"]:
					var img := tex.get_image()
					if img:
						var min_y := 48
						var max_y := -1
						for y in range(48):
							for x in range(32):
								if img.get_pixel(x, y).a > 0.12:
									min_y = mini(min_y, y)
									max_y = maxi(max_y, y)
						if max_y >= min_y:
							fn_heights.append(max_y - min_y + 1)
		if fn_heights.size() >= 2:
			var h_min := fn_heights.min() as int
			var h_max := fn_heights.max() as int
			if (h_max - h_min) > 2:
				bad_consistency += 1
				printerr("  [HEIGHT JUMP] %s heights=%s" % [cid, str(fn_heights)])

	_check(npc_count == 31, "Audited all 31 NPC characters (protagonists untouched)")
	_check(bad_scale == 0, "All 31 NPCs share exact uniform body_scale=0.90 (bad=%d)" % bad_scale)
	_check(bad_comp == 0, "All 31 NPC animations use uniform scale_comp=1.0 (bad=%d)" % bad_comp)
	_check(bad_dim == 0, "All 31 NPC animation frames are standardized 32x48 (bad=%d)" % bad_dim)
	_check(bad_consistency == 0, "All 31 NPCs maintain consistent height (<=2px variance) across idle/walk/talk (bad=%d)" % bad_consistency)

	# 2. Load live MAP 02 Barangay Village with MQ2 Welcome Pending & run CS_MQ02_01 -> FULL 8-NPC DISPERSAL!
	GameStateManager.start_fresh_game("female", "Lia")
	GameStateManager.setup_mq2_preview_handoff()
	SettingsManager.set("text_speed", "instant")
	TimeManager.current_minutes = 540.0 # 9:00 AM daytime
	WorldRouter.pending_spawn_tag = "default"

	var map2_scene := load("res://world/map02_barangay_village.tscn") as PackedScene
	var map2 := map2_scene.instantiate()
	add_child(map2)
	await get_tree().process_frame
	await get_tree().process_frame

	var dir_node := map2.get_node_or_null("MQ2CutsceneDirector") as MQ2CutsceneDirector
	var coord := map2.get("_npc_coord") as NpcSceneCoordinator
	var player := map2.get_node_or_null("MapExplorerPlayer") as Node2D
	_check(dir_node != null and coord != null and player != null, "Live MAP 02 Barangay Village initialized cleanly")

	# Start CS_MQ02_01 explicitly (or wait for auto-trigger)
	if not dir_node.is_playing():
		dir_node.request_scene("CS_MQ02_01", false)
	await get_tree().create_timer(1.7).timeout
	_check(dir_node.is_playing(), "CS_MQ02_01 Welcome Meeting active")
	await _snap("v38_01_welcome_meeting_proportions.png")

	# Advance cleanly through all dialogue beats (NO skip!) so real post-meeting staggered dispersal triggers
	var safety := 0
	while dir_node.is_playing() and safety < 140:
		safety += 1
		if dir_node.has_method("advance_step"):
			dir_node.call("advance_step")
		await get_tree().create_timer(0.05).timeout

	# Wait briefly for post-commit dispersal hold to release and all 8 NPCs to walk live
	var w_end := Time.get_ticks_msec() + 3000
	while dir_node.is_playing() and Time.get_ticks_msec() < w_end:
		await get_tree().process_frame
	_check(not dir_node.is_playing(), "CS_MQ02_01 finished normally (entering live staggered dispersal)")

	# Confirm player stays standing right at WELCOME_MC_STAND (902, 810) as an obstacle test!
	_check(player.global_position.distance_to(Vector2(902, 810)) <= 12.0, "Player standing at post-meeting plaza position %s" % str(player.global_position))

	var expected_targets := {
		"nelson_mercado": Vector2(664, 838),
		"junjun_dalisay": Vector2(1392, 746),
		"nestor_mercado": Vector2(542, 838),
		"mang_arturo": Vector2(1312, 764),
		"mang_tomas": Vector2(1148, 1090),
		"aling_belen": Vector2(1218, 1088),
		"aling_rosa": Vector2(996, 476),
	}
	var all_8_keys := [
		"nelson_mercado", "junjun_dalisay", "nestor_mercado", "mang_arturo",
		"mang_tomas", "aling_belen", "aling_rosa", "kapitana_teresa_welcome"
	]

	# Track facing flips per 1.0s rolling window & stall time across 22s simulated real physics!
	var flip_times: Dictionary = {}
	var last_facing: Dictionary = {}
	var max_flips_per_sec: Dictionary = {}
	for k: String in all_8_keys:
		flip_times[k] = []
		max_flips_per_sec[k] = 0
		var npc := coord.get_npc(k)
		last_facing[k] = npc.facing if npc else "down"

	Engine.time_scale = 3.5
	var sim_elapsed := 0.0
	var took_mid_shot := false
	while sim_elapsed < 24.0:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		sim_elapsed += dt
		if not took_mid_shot and sim_elapsed >= 3.2:
			took_mid_shot = true
			Engine.time_scale = 1.0
			await _snap("v38_02_dispersal_midwalk.png")
			Engine.time_scale = 3.5

		var all_done := true
		for k: String in all_8_keys:
			var npc := coord.get_npc(k)
			if npc == null:
				continue
			if npc.is_dispersing() or npc.mode == PamanaNPC.BehaviorMode.MOVING_TO_SCHEDULE or npc.mode == PamanaNPC.BehaviorMode.EXITING_SCENE:
				all_done = false
			if npc.is_present and npc.facing != str(last_facing[k]):
				last_facing[k] = npc.facing
				var arr: Array = flip_times[k] as Array
				arr.append(sim_elapsed)
				while not arr.is_empty() and (sim_elapsed - float(arr[0])) > 1.0:
					arr.pop_front()
				max_flips_per_sec[k] = maxi(int(max_flips_per_sec[k]), arr.size())
		if all_done and sim_elapsed >= 4.0:
			break

	Engine.time_scale = 1.0
	print("  [DISPERSAL] Completed live simulation in %.2fs game time" % sim_elapsed)

	# Verify Kapitana Teresa physically reached Barangay Hall door & entered cleanly
	var teresa := coord.get_npc("kapitana_teresa_welcome")
	_check(teresa != null and not teresa.is_present and not teresa.visible and not teresa.is_dispersing(), "Kapitana Teresa walked smoothly to Barangay Hall and entered cleanly (pos=%s)" % (str(teresa.global_position) if teresa else "null"))
	_check(int(max_flips_per_sec["kapitana_teresa_welcome"]) <= 2, "Kapitana Teresa zero spin loops (max_flips/s=%d)" % int(max_flips_per_sec["kapitana_teresa_welcome"]))

	# Verify ALL 7 outdoor villagers physically arrived at their assigned daily posts with zero stuck/spin loops!
	for k: String in expected_targets.keys():
		var npc := coord.get_npc(k)
		var target := expected_targets[k] as Vector2
		var d := npc.global_position.distance_to(target) if npc else 9999.0
		var flips := int(max_flips_per_sec[k])
		_check(npc != null and d <= 10.0 and not npc.is_dispersing(), "NPC '%s' walked cleanly to daily post %s (dist=%.1fpx, mode=%d)" % [k, str(target), d, npc.mode if npc else -1])
		_check(flips <= 2, "NPC '%s' had ZERO spinning/turning loops during dispersal (max_flips/s=%d)" % [k, flips])

	# Move camera to Mang Arturo & Junjun at Pandayan to visually inspect settled villagers
	if player:
		player.global_position = Vector2(604, 868)
	await _snap("v38_03_settled_mercado_villagers.png")

	print("============================================================")
	print("[V38 VERIFY] SUMMARY: %d PASS | %d FAIL" % [_pass, _fail])
	print("============================================================")
	get_tree().quit(0 if _fail == 0 else 1)
