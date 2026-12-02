extends Node
## PAMANA Verification Suite v42 — Mobile Touch Controls & Settings Integration

var _pass := 0
var _fail := 0
var _received_keys: Array[Key] = []


func _check(cond: bool, label: String) -> void:
	if cond:
		_pass += 1
		print("  [PASS] %s" % label)
	else:
		_fail += 1
		print("  [FAIL] %s" % label)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		_received_keys.append((event as InputEventKey).keycode)


func _ready() -> void:
	print("=== PAMANA Mobile Touch Controls Verification v42 ===")
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	var sm := get_node_or_null("/root/SettingsManager")
	_check(sm != null, "SettingsManager autoload exists")
	if sm == null:
		_finish()
		return

	# 0. Global fallback font coverage (prevents ANY hex tofu boxes on HTML5 Web)
	var tf := ThemeDB.fallback_font
	_check(tf != null and tf.has_char(0x20B1), "ThemeDB.fallback_font resolves Peso glyph (₱)")
	_check(tf != null and tf.has_char(0x25B2) and tf.has_char(0x25BC) and tf.has_char(0x25BA), "ThemeDB.fallback_font resolves arrow glyphs (▲▼►)")
	_check(tf != null and tf.has_char(0x221A) and tf.has_char(0x00D7) and tf.has_char(0x2666) and tf.has_char(0x25CB), "ThemeDB.fallback_font resolves status glyphs (√×♦○)")

	# 0b. In-game Pause Menu Quit routes to Main Menu (never freezes on Web)
	var pm := PauseSettingsModal.new()
	add_child(pm)
	await get_tree().process_frame
	var went_to_title := [false]
	pm.return_to_title_requested.connect(func(): went_to_title[0] = true)
	pm.open_pause()
	pm._confirm_quit_game()
	_check(went_to_title[0], "In-game Pause Menu Quit emits return_to_title_requested (goes to Main Menu)")
	pm.queue_free()
	await get_tree().process_frame

	var orig_tc := str(sm.get("touch_controls"))
	sm.set_setting("touch_controls", "auto", false)
	_check(str(sm.get("touch_controls")) == "auto", "touch_controls defaults/sets to 'auto'")
	_check(not bool(sm.call("is_touch_controls_enabled")), "Desktop/headless 'auto' keeps touch controls hidden")

	sm.set_setting("touch_controls", "on", false)
	_check(bool(sm.call("is_touch_controls_enabled")), "touch_controls='on' enables touch overlay")
	sm.set_setting("touch_controls", "off", false)
	_check(not bool(sm.call("is_touch_controls_enabled")), "touch_controls='off' disables touch overlay")

	# 1. SettingsScreen Controls tab pills
	var ss := SettingsScreen.new()
	add_child(ss)
	await get_tree().process_frame
	ss.open_settings_only()
	ss.select_tab(3)
	await get_tree().process_frame
	var btn_auto := ss.find_child("TouchCtrl_Auto", true, false) as Button
	var btn_on := ss.find_child("TouchCtrl_On", true, false) as Button
	var btn_off := ss.find_child("TouchCtrl_Off", true, false) as Button
	_check(btn_auto != null and btn_on != null and btn_off != null, "Settings Controls tab has Auto/On/Off pills")
	if btn_on:
		btn_on.pressed.emit()
		_check(str(sm.get("touch_controls")) == "on", "Clicking TouchCtrl_On sets SettingsManager.touch_controls='on'")
	if btn_auto:
		btn_auto.pressed.emit()
		_check(str(sm.get("touch_controls")) == "auto", "Clicking TouchCtrl_Auto sets SettingsManager.touch_controls='auto'")
	ss.close_modal()
	ss.queue_free()
	await get_tree().process_frame

	# 2. Map01AHud mounts MobileTouchControls
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud := Map01AHud.new()
	layer.add_child(hud)
	await get_tree().process_frame
	await get_tree().process_frame

	var tc := hud.get_touch_controls()
	_check(tc != null, "Map01AHud mounts MobileTouchControls child")
	if tc != null:
		sm.set_setting("touch_controls", "auto", false)
		await get_tree().process_frame
		_check(not tc.visible, "MobileTouchControls hidden when touch_controls='auto' on desktop")

		sm.set_setting("touch_controls", "on", false)
		await get_tree().process_frame
		_check(tc.visible, "MobileTouchControls visible when touch_controls='on' in free gameplay")

		# 3. Touch drag on virtual thumbstick drives move_right
		var st_down := InputEventScreenTouch.new()
		st_down.index = 0
		st_down.pressed = true
		st_down.position = MobileTouchControls.STICK_CENTER
		tc._input(st_down)

		var sd := InputEventScreenDrag.new()
		sd.index = 0
		sd.position = MobileTouchControls.STICK_CENTER + Vector2(28.0, 0.0)
		tc._input(sd)
		var mv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		_check(mv.x > 0.7, "Virtual thumbstick drag right drives Input.get_vector().x > 0.7 (got %.2f)" % mv.x)

		# 4. Multi-touch: Finger 1 taps ACT while Finger 0 holds stick
		_received_keys.clear()
		var act_down := InputEventScreenTouch.new()
		act_down.index = 1
		act_down.pressed = true
		act_down.position = MobileTouchControls.ACT_CENTER
		tc._input(act_down)
		await get_tree().process_frame
		_check(_received_keys.has(KEY_E), "Multi-touch ACT button dispatches KEY_E")
		_check(Input.get_vector("move_left", "move_right", "move_up", "move_down").x > 0.7, "ACT tap preserves held thumbstick movement")

		# 5. USE, MAP, REST buttons dispatch KEY_SPACE, KEY_Z, KEY_N
		_received_keys.clear()
		for pair: Array in [
			[MobileTouchControls.USE_CENTER, KEY_SPACE, "USE -> KEY_SPACE"],
			[MobileTouchControls.MAP_RECT.get_center(), KEY_Z, "MAP -> KEY_Z"],
			[MobileTouchControls.REST_RECT.get_center(), KEY_N, "REST -> KEY_N"],
		]:
			var bt := InputEventScreenTouch.new()
			bt.index = 2
			bt.pressed = true
			bt.position = pair[0] as Vector2
			tc._input(bt)
			var btu := InputEventScreenTouch.new()
			btu.index = 2
			btu.pressed = false
			btu.position = pair[0] as Vector2
			tc._input(btu)
			await get_tree().process_frame
			_check(_received_keys.has(pair[1] as Key), "Button dispatches %s" % str(pair[2]))

		# 6. Opening Pause modal auto-hides controls AND releases movement safety!
		hud.open_pause()
		await get_tree().process_frame
		_check(not tc.visible, "Opening Pause modal auto-hides MobileTouchControls")
		var mv_after_pause := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		_check(mv_after_pause.length() < 0.01, "Auto-hide safely releases held thumbstick movement")

		hud.close_top_modal()
		await get_tree().process_frame
		_check(tc.visible, "Closing Pause modal restores MobileTouchControls")

		# Release stick explicitly
		var st_up := InputEventScreenTouch.new()
		st_up.index = 0
		st_up.pressed = false
		st_up.position = MobileTouchControls.STICK_CENTER
		tc._input(st_up)

	sm.set_setting("touch_controls", orig_tc, false)
	layer.queue_free()
	await get_tree().process_frame
	_finish()


func _finish() -> void:
	print("=== SUMMARY: %d PASS | %d FAIL ===" % [_pass, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
