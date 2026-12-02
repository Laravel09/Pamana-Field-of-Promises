extends Node
## PAMANA V3.2 Settings / Options Menu Comprehensive Live Verification Suite
## Verifies Audio, Display, Gameplay, and Controls tabs in BOTH Main Menu Settings
## and In-Game Pause -> Settings using real pointer clicks, drags, keyboard input,
## AudioServer bus assertions, DisplayServer window/fullscreen/maximize transitions,
## layout overflow checks, and screenshot capture.

const SHOT_DIR := "C:/Users/ADMIN/.gemini/antigravity/brain/bf1f61a1-39ee-4324-8509-5a03f0f40728/scratch/settings_v32/"

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	call_deferred("_run")


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] ", label)
	else:
		_failed += 1
		print("  [FAIL] ", label)


func _wait_frames(n: int = 3) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _capture(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(SHOT_DIR + filename)


func _click_control(ctrl: Control) -> void:
	var pos := ctrl.get_global_rect().get_center()
	var vp := get_viewport()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pos
	press.global_position = pos
	vp.push_input(press, true)
	await _wait_frames(1)
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT
	rel.pressed = false
	rel.position = pos
	rel.global_position = pos
	vp.push_input(rel, true)
	await _wait_frames(2)


func _drag_control(ctrl: Control, from_frac_x: float, to_frac_x: float) -> void:
	var r := ctrl.get_global_rect()
	var p0 := Vector2(r.position.x + r.size.x * from_frac_x, r.get_center().y)
	var p1 := Vector2(r.position.x + r.size.x * to_frac_x, r.get_center().y)
	var vp := get_viewport()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = p0
	press.global_position = p0
	vp.push_input(press, true)
	await _wait_frames(1)
	for step_i in range(1, 5):
		var pm := p0.lerp(p1, float(step_i) / 4.0)
		var mm := InputEventMouseMotion.new()
		mm.position = pm
		mm.global_position = pm
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		vp.push_input(mm, true)
		await _wait_frames(1)
	var rel := InputEventMouseButton.new()
	rel.button_index = MOUSE_BUTTON_LEFT
	rel.pressed = false
	rel.position = p1
	rel.global_position = p1
	vp.push_input(rel, true)
	await _wait_frames(2)


func _is_16_9(sz: Vector2i) -> bool:
	if sz.x <= 0 or sz.y <= 0:
		return false
	var ratio := float(sz.x) / float(sz.y)
	return absf(ratio - (16.0 / 9.0)) < 0.025


func _run() -> void:
	print("=== PAMANA SETTINGS V3.2 VERIFICATION ===")
	var orig := {
		"master_volume": SettingsManager.master_volume,
		"bgm_volume": SettingsManager.bgm_volume,
		"ambience_volume": SettingsManager.ambience_volume,
		"sfx_volume": SettingsManager.sfx_volume,
		"ui_volume": SettingsManager.ui_volume,
		"mute_all": SettingsManager.mute_all,
		"fullscreen": SettingsManager.fullscreen,
		"vsync": SettingsManager.vsync,
		"window_scale": SettingsManager.window_scale,
		"text_speed": SettingsManager.text_speed,
		"reduced_motion": SettingsManager.reduced_motion,
		"show_tutorials": SettingsManager.show_tutorials,
	}

	# --- 1. MAIN MENU SETTINGS ---
	print("\n[1] Main Menu Settings")
	var mm := (load("res://ui/main_menu.tscn") as PackedScene).instantiate()
	add_child(mm)
	await _wait_frames(4)
	var mm_btn := mm.get("_settings_btn") as Button
	var mm_ss := mm.get("_pause_settings") as SettingsScreen
	await _click_control(mm_btn)
	_check(mm_ss.visible, "Main Menu Settings opens via Settings button")
	await _verify_screen("mm", mm_ss)
	await _click_control(mm_ss.get("_done_btn") as Button)
	_check(not mm_ss.visible and (mm.get("_menu_ui_root") as Control).visible, "Main Menu Done button closes Settings and restores Menu UI")
	mm.queue_free()
	await _wait_frames(3)

	# --- 2. IN-GAME PAUSE -> SETTINGS ---
	print("\n[2] In-Game Pause -> Settings")
	var farm := (load("res://world/map01a_family_farm.tscn") as PackedScene).instantiate()
	add_child(farm)
	await _wait_frames(6)
	var hud: Node = farm.find_child("Map01AHud", true, false)
	if hud == null:
		for ch in farm.find_children("*", "CanvasLayer", true, false):
			if ch.get_script() and str(ch.get_script().resource_path).ends_with("map01a_hud.gd"):
				hud = ch
				break
	_check(hud != null, "In-Game HUD mounted cleanly")
	if hud:
		var pm := hud.get("_pause_modal") as PauseSettingsModal
		var pause_hud_btn: Button = null
		for n in hud.find_children("*", "Button", true, false):
			if "Pause" in (n as Button).tooltip_text:
				pause_hud_btn = n as Button
				break
		_check(pause_hud_btn != null, "HUD Pause button located")
		await _click_control(pause_hud_btn)
		_check(pm.visible and (pm.get("_pause_box") as Control).visible, "HUD Pause button opens Pause Hub")
		var pm_set_btn := pm.get("_settings_btn") as Button
		await _click_control(pm_set_btn)
		var ig_ss := pm.get("_v2_settings") as SettingsScreen
		_check(ig_ss.visible, "Pause Hub Settings button opens In-Game SettingsScreen")
		await _verify_screen("ingame", ig_ss)

		# Esc closes In-Game Settings back to Pause Hub (not closing whole Pause modal)
		var esc := InputEventKey.new()
		esc.keycode = KEY_ESCAPE
		esc.physical_keycode = KEY_ESCAPE
		esc.pressed = true
		get_viewport().push_input(esc, true)
		await _wait_frames(2)
		_check(not ig_ss.visible and pm.visible and (pm.get("_pause_box") as Control).visible, "In-Game Settings Esc returns to Pause Hub")

		# Re-open and test Done button
		await _click_control(pm_set_btn)
		_check(ig_ss.visible, "In-Game Settings re-opens cleanly from Pause Hub")
		await _click_control(ig_ss.get("_done_btn") as Button)
		_check(not ig_ss.visible and pm.visible and (pm.get("_pause_box") as Control).visible, "In-Game Settings Done returns to Pause Hub")
	farm.queue_free()
	await _wait_frames(3)

	# --- 3. PERSISTENCE CHECK ---
	print("\n[3] Settings Persistence Roundtrip")
	SettingsManager.set_setting("bgm_volume", 0.45, true)
	SettingsManager.set_setting("text_speed", "fast", true)
	SettingsManager.set_setting("window_scale", 2, true)
	SettingsManager.bgm_volume = 0.99
	SettingsManager.text_speed = "slow"
	SettingsManager.load_settings()
	_check(is_equal_approx(SettingsManager.bgm_volume, 0.45) and SettingsManager.text_speed == "fast", "Settings persist cleanly across save/load roundtrip")

	# Restore original settings
	for k in orig.keys():
		SettingsManager.set_setting(k, orig[k], false)
	SettingsManager.save_settings()
	await _wait_frames(3)

	print("\n=== SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _verify_screen(tag: String, ss: SettingsScreen) -> void:
	var tab_btns: Array = ss.get("_tab_btns") as Array
	var pages: Array = ss.get("_tab_pages") as Array
	var stage := ss.get("_stage") as Control
	var host := stage.find_child("SettingsPagesHost", true, false) as Control
	var top_div := ss.get("_top_div") as Control

	# Check layout overflow & diamond alignment on all 4 pages
	for i in range(4):
		await _click_control(tab_btns[i] as Control)
		await _wait_frames(2)
		var p := pages[i] as Control
		var min_sz := p.get_combined_minimum_size()
		var ov_x := min_sz.x - host.size.x
		var ov_y := min_sz.y - host.size.y
		_check(ov_x <= 0.5 and ov_y <= 0.5, "[%s] %s zero overflow (min=%s host=%s)" % [tag, p.name, str(min_sz), str(host.size)])
		# Verify top divider and inner divider center X alignment
		var top_cx := top_div.get_global_rect().get_center().x
		var aligned := true
		for ch in p.get_children():
			if ch is Control and ch.get_script() == top_div.get_script():
				var div_cx := (ch as Control).get_global_rect().get_center().x
				if absf(div_cx - top_cx) > 1.0:
					aligned = false
		_check(aligned, "[%s] %s divider diamonds dead-centered with top divider" % [tag, p.name])

	# --- TAB 0: AUDIO ---
	await _click_control(tab_btns[0] as Control)
	await _wait_frames(2)
	await _capture("%s_tab0_audio.png" % tag)
	await _drag_control(ss.get("_master_sl") as Control, 0.85, 0.30)
	await _drag_control(ss.get("_bgm_sl") as Control, 0.60, 0.25)
	await _drag_control(ss.get("_amb_sl") as Control, 0.65, 0.40)
	await _drag_control(ss.get("_sfx_sl") as Control, 0.80, 0.50)
	await _drag_control(ss.get("_ui_sl") as Control, 0.55, 0.35)
	_check(
		SettingsManager.master_volume < 0.5 and SettingsManager.bgm_volume < 0.4
		and SettingsManager.ambience_volume < 0.55 and SettingsManager.sfx_volume < 0.65
		and SettingsManager.ui_volume < 0.45,
		"[%s] Audio sliders update all 5 SettingsManager volumes via drag" % tag
	)
	_check(
		AudioServer.get_bus_volume_db(0) < -5.0
		and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("BGM")) < -8.0
		and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("UI")) < -6.0,
		"[%s] AudioServer buses reflect updated dB gains" % tag
	)
	# Mute All
	var mute_btn := ss.get("_mute_all_btn") as Button
	await _click_control(mute_btn)
	_check(SettingsManager.mute_all and AudioServer.is_bus_mute(0) and mute_btn.text == "Mute All: ON", "[%s] Mute All mutes Master bus & updates UI" % tag)
	if tag == "mm":
		await _capture("mm_tab0_audio_muted.png")
	# Drag BGM while muted -> should automatically unmute!
	await _drag_control(ss.get("_bgm_sl") as Control, 0.25, 0.70)
	_check(not SettingsManager.mute_all and not AudioServer.is_bus_mute(0) and mute_btn.text == "Mute All: OFF", "[%s] Dragging channel slider while muted automatically unmutes" % tag)
	# Restore Audio Defaults
	await _click_control(ss.get("_reset_audio_btn") as Button)
	_check(
		is_equal_approx(SettingsManager.master_volume, SettingsManager.DEFAULT_MASTER_VOLUME)
		and is_equal_approx(SettingsManager.bgm_volume, SettingsManager.DEFAULT_BGM_VOLUME)
		and not SettingsManager.mute_all,
		"[%s] Restore Audio Defaults resets all 5 channels" % tag
	)

	# --- TAB 1: DISPLAY ---
	await _click_control(tab_btns[1] as Control)
	await _wait_frames(2)
	await _capture("%s_tab1_display.png" % tag)
	var fs_tog := ss.get("_fullscreen_toggle") as Control
	var vs_tog := ss.get("_vsync_toggle") as Control
	var scale_btns: Dictionary = ss.get("_scale_btns") as Dictionary
	var usable := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())

	# Fullscreen ON
	await _click_control(fs_tog)
	await _wait_frames(5)
	_check(
		SettingsManager.fullscreen and bool(fs_tog.get("is_on"))
		and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		and (scale_btns[1] as Button).disabled,
		"[%s] Fullscreen toggle ON switches OS window & disables scale pills cleanly" % tag
	)
	if tag == "mm":
		await _capture("mm_tab1_display_fullscreen.png")
	# Fullscreen OFF -> deferred window scale applies cleanly with borderless cleared & zero taskbar clipping
	await _click_control(fs_tog)
	await _wait_frames(6)
	var fs_off_pos_dec := DisplayServer.window_get_position_with_decorations()
	var fs_off_sz_dec := DisplayServer.window_get_size_with_decorations()
	_check(
		not SettingsManager.fullscreen and not bool(fs_tog.get("is_on"))
		and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
		and not DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
		and _is_16_9(DisplayServer.window_get_size())
		and fs_off_pos_dec.y >= usable.position.y
		and fs_off_pos_dec.y + fs_off_sz_dec.y <= usable.end.y,
		"[%s] Fullscreen OFF restores decorated 16:9 window inside usable area (sz=%s pos_dec=%s end_y=%d<=%d)" % [tag, str(DisplayServer.window_get_size()), str(fs_off_pos_dec), fs_off_pos_dec.y + fs_off_sz_dec.y, usable.end.y]
	)

	# VSync toggle does not alter window size
	var sz_before_vs := DisplayServer.window_get_size()
	await _click_control(vs_tog)
	_check(not SettingsManager.vsync and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED and DisplayServer.window_get_size() == sz_before_vs, "[%s] VSync OFF applies without altering window size" % tag)
	await _click_control(vs_tog)
	_check(SettingsManager.vsync and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_ENABLED, "[%s] VSync ON applies cleanly" % tag)

	# Window Scale 1x, 1.5x, 2x (if fits), Auto produce DISTINCT 16:9 sizes strictly inside usable screen area
	var seen_sizes: Dictionary = {}
	for sc_id in [1, 2, 3, 0]:
		var btn := scale_btns[sc_id] as Button
		var avail := SettingsManager.is_window_scale_available(sc_id)
		if not avail:
			_check(btn.disabled, "[%s] Window Scale %d cleanly disabled when exceeding screen usable bounds" % [tag, sc_id])
			continue
		await _click_control(btn)
		await _wait_frames(4)
		var wsz := DisplayServer.window_get_size()
		var pdec := DisplayServer.window_get_position_with_decorations()
		var sdec := DisplayServer.window_get_size_with_decorations()
		seen_sizes[str(wsz)] = sc_id
		_check(
			SettingsManager.window_scale == sc_id and _is_16_9(wsz)
			and pdec.y >= usable.position.y and pdec.y + sdec.y <= usable.end.y,
			"[%s] Window Scale %d produces crisp 16:9 size %s strictly inside usable area (pos_dec=%s end_y=%d<=%d)" % [tag, sc_id, str(wsz), str(pdec), pdec.y + sdec.y, usable.end.y]
		)
	_check(seen_sizes.size() >= 3, "[%s] Enabled Window Scale buttons produce >=3 visibly distinct sizes (%s)" % [tag, str(seen_sizes.keys())])

	# F11 hotkey toggles Fullscreen ON and OFF while Settings screen is open & stays synced
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.physical_keycode = KEY_F11
	f11.pressed = true
	get_viewport().push_input(f11, true)
	await _wait_frames(5)
	var f11_on_ok := SettingsManager.fullscreen and bool(fs_tog.get("is_on")) and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	var f11_off := InputEventKey.new()
	f11_off.keycode = KEY_F11
	f11_off.physical_keycode = KEY_F11
	f11_off.pressed = true
	get_viewport().push_input(f11_off, true)
	await _wait_frames(6)
	var f11_off_ok := (not SettingsManager.fullscreen) and (not bool(fs_tog.get("is_on"))) and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
	_check(f11_on_ok and f11_off_ok, "[%s] F11 shortcut toggles Fullscreen ON/OFF and syncs Settings UI live" % tag)

	# Maximized -> click 1x unmaximizes and resizes to 640x360!
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
	await _wait_frames(4)
	await _click_control(scale_btns[1] as Button)
	await _wait_frames(6)
	_check(
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED
		and DisplayServer.window_get_size() == Vector2i(640, 360),
		"[%s] Window Scale 1x exits MAXIMIZED mode and resizes to 640x360 (got mode=%d size=%s)" % [tag, DisplayServer.window_get_mode(), str(DisplayServer.window_get_size())]
	)
	await _click_control(scale_btns[0] as Button)
	await _wait_frames(4)

	# --- TAB 2: GAMEPLAY ---
	await _click_control(tab_btns[2] as Control)
	await _wait_frames(2)
	await _capture("%s_tab2_gameplay.png" % tag)
	var spd_btns: Dictionary = ss.get("_text_speed_btns") as Dictionary
	await _click_control(spd_btns["fast"] as Button)
	_check(SettingsManager.text_speed == "fast" and is_equal_approx(SettingsManager.get_text_cps(), 62.0), "[%s] Dialogue Speed Fast applies (62 cps)" % tag)
	await _click_control(spd_btns["instant"] as Button)
	_check(SettingsManager.text_speed == "instant" and SettingsManager.get_text_cps() > 1000.0, "[%s] Dialogue Speed Instant applies" % tag)
	await _click_control(spd_btns["normal"] as Button)

	var rm_tog := ss.get("_reduced_motion_toggle") as Control
	await _click_control(rm_tog)
	_check(SettingsManager.reduced_motion and PamanaUITheme._is_reduced_motion(), "[%s] Reduced Motion ON updates theme live" % tag)
	await _click_control(rm_tog)

	SettingsManager.mark_tutorial_seen("verify_hint")
	var rst_tut := ss.get("_reset_tutorials_btn") as Button
	await _click_control(rst_tut)
	var tut_tog := ss.get("_tutorials_toggle") as Control
	await _click_control(tut_tog)
	_check(SettingsManager.seen_tutorials.is_empty() and rst_tut.text == "Hints Reset" and not SettingsManager.show_tutorials, "[%s] Reset Hints persists feedback and Tutorials toggle works" % tag)
	await _click_control(tut_tog)

	# --- TAB 3: CONTROLS ---
	await _click_control(tab_btns[3] as Control)
	await _wait_frames(2)
	await _capture("%s_tab3_controls.png" % tag)
	var ctrl_texts: Array[String] = []
	for lbl in (pages[3] as Control).find_children("*", "Label", true, false):
		ctrl_texts.append((lbl as Label).text)
	_check(ctrl_texts.has("Tab") and ctrl_texts.has("Toggle Quest Panel") and not ctrl_texts.has("Character Setup"), "[%s] Controls tab lists live Tab quest toggle & removes obsolete C binding" % tag)
