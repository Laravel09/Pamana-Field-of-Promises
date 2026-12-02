extends Node
## PAMANA Global Settings & Accessibility Manager (Autoload: SettingsManager)
## Persists 6-channel audio hierarchy (Master, BGM, Ambience & Foley, Gameplay & Action SFX,
## Narration & Voice, UI & Notifications + per-category mute toggles + Mute All),
## display preferences (Fullscreen, VSync, Window Scale), text speed, reduced motion,
## and contextual tutorial state. Never double-attenuates; Godot AudioServer buses handle mix.

signal settings_changed(key: String, value: Variant)
signal reduced_motion_changed(enabled: bool)
signal display_applied

const SETTINGS_PATH := "user://pamana_settings.json"

const DEFAULT_MASTER_VOLUME := 0.85
const DEFAULT_BGM_VOLUME := 0.65
const DEFAULT_AMBIENCE_VOLUME := 0.65
const DEFAULT_SFX_VOLUME := 0.80
const DEFAULT_VOICE_VOLUME := 0.90
const DEFAULT_UI_VOLUME := 0.60
const DEFAULT_WINDOW_SCALE := 0 # 0=Auto (best 16:9 fit), 1=1x (640x360), 2=1.5x (960x540), 3=2x (1280x720)

var master_volume: float = DEFAULT_MASTER_VOLUME
var bgm_volume: float = DEFAULT_BGM_VOLUME
var ambience_volume: float = DEFAULT_AMBIENCE_VOLUME
var sfx_volume: float = DEFAULT_SFX_VOLUME
var voice_volume: float = DEFAULT_VOICE_VOLUME
var ui_volume: float = DEFAULT_UI_VOLUME
var mute_all: bool = false
var mute_bgm: bool = false
var mute_ambience: bool = false
var mute_sfx: bool = false
var mute_voice: bool = false
var mute_ui: bool = false

var fullscreen: bool = false
var vsync: bool = true
var window_scale: int = DEFAULT_WINDOW_SCALE # 0=Auto, 1=640x360 (1x), 2=960x540 (1.5x), 3=1280x720 (2x)
var text_speed: String = "normal" # slow, normal, fast, instant
var reduced_motion: bool = false
var show_tutorials: bool = true
var touch_controls: String = "auto" # auto, on, off
var seen_tutorials: Array[String] = []
var _touch_device_cached: int = -1 # -1=unknown, 0=no, 1=yes
var _pending_display_sync: bool = false
var _display_apply_token: int = 0
var _cached_dec_size: Vector2i = Vector2i(16, 40)
var _cached_dec_top_left: Vector2i = Vector2i(8, 32)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_global_fallback_font()
	_ensure_audio_buses()
	load_settings()
	_apply_audio()
	_apply_vsync()
	call_deferred("_apply_display_initial")


func _ensure_global_fallback_font() -> void:
	# Ensure Godot's built-in ThemeDB.fallback_font also resolves ₱, ▲, ▼, ►, ♦, ○, √, —, •
	# on HTML5 Web builds (where OS system fallback fonts do not exist), preventing any hex tofu boxes.
	var tf := ThemeDB.fallback_font
	if not (tf is FontFile):
		return
	var fb := PamanaUITheme.load_font_resource("res://art/fonts/heritage_serif_peso_fallback.ttf")
	if fb == null:
		return
	var arr: Array[Font] = []
	arr.assign((tf as FontFile).fallbacks)
	if not arr.has(fb):
		arr.append(fb)
		(tf as FontFile).fallbacks = arr


func _apply_display_initial() -> void:
	if is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	if OS.has_feature("web"):
		# Browser security blocks programmatic fullscreen without a user gesture on page load;
		# always sync actual browser fullscreen state and apply saved canvas scale cleanly.
		fullscreen = is_window_actually_fullscreen()
		_apply_web_window_scale()
		display_applied.emit()
		return
	_refresh_decoration_metrics()
	_apply_display()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	var is_toggle := (ke.keycode == KEY_F11) or (ke.alt_pressed and (ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER))
	if not is_toggle:
		return
	if DisplayServer.get_name() == "headless" or is_embedded_window():
		return
	get_viewport().set_input_as_handled()
	set_setting("fullscreen", not fullscreen, true)


func _ensure_audio_buses() -> void:
	for bus_name: String in ["BGM", "Ambience", "SFX", "Voice", "UI"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var idx := AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var txt := FileAccess.get_file_as_string(SETTINGS_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return
	var d := parsed as Dictionary
	master_volume = clampf(float(d.get("master_volume", DEFAULT_MASTER_VOLUME)), 0.0, 1.0)
	bgm_volume = clampf(float(d.get("bgm_volume", DEFAULT_BGM_VOLUME)), 0.0, 1.0)
	ambience_volume = clampf(float(d.get("ambience_volume", DEFAULT_AMBIENCE_VOLUME)), 0.0, 1.0)
	sfx_volume = clampf(float(d.get("sfx_volume", DEFAULT_SFX_VOLUME)), 0.0, 1.0)
	voice_volume = clampf(float(d.get("voice_volume", DEFAULT_VOICE_VOLUME)), 0.0, 1.0)
	ui_volume = clampf(float(d.get("ui_volume", DEFAULT_UI_VOLUME)), 0.0, 1.0)
	mute_all = bool(d.get("mute_all", false))
	mute_bgm = bool(d.get("mute_bgm", false))
	mute_ambience = bool(d.get("mute_ambience", false))
	mute_sfx = bool(d.get("mute_sfx", false))
	mute_voice = bool(d.get("mute_voice", false))
	mute_ui = bool(d.get("mute_ui", false))
	fullscreen = bool(d.get("fullscreen", false))
	vsync = bool(d.get("vsync", true))
	window_scale = clampi(int(d.get("window_scale", DEFAULT_WINDOW_SCALE)), 0, 3)
	var spd := str(d.get("text_speed", "normal"))
	if spd in ["slow", "normal", "fast", "instant"]:
		text_speed = spd
	reduced_motion = bool(d.get("reduced_motion", false))
	show_tutorials = bool(d.get("show_tutorials", true))
	var tc := str(d.get("touch_controls", "auto")).to_lower()
	if tc in ["auto", "on", "off"]:
		touch_controls = tc
	seen_tutorials.clear()
	for t: Variant in d.get("seen_tutorials", []) as Array:
		var s := str(t)
		if not s.is_empty() and not seen_tutorials.has(s):
			seen_tutorials.append(s)


func save_settings() -> bool:
	var payload := {
		"master_volume": master_volume,
		"bgm_volume": bgm_volume,
		"ambience_volume": ambience_volume,
		"sfx_volume": sfx_volume,
		"voice_volume": voice_volume,
		"ui_volume": ui_volume,
		"mute_all": mute_all,
		"mute_bgm": mute_bgm,
		"mute_ambience": mute_ambience,
		"mute_sfx": mute_sfx,
		"mute_voice": mute_voice,
		"mute_ui": mute_ui,
		"fullscreen": fullscreen,
		"vsync": vsync,
		"window_scale": window_scale,
		"text_speed": text_speed,
		"reduced_motion": reduced_motion,
		"show_tutorials": show_tutorials,
		"touch_controls": touch_controls,
		"seen_tutorials": seen_tutorials,
	}
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	return true


func apply_all() -> void:
	_ensure_audio_buses()
	_apply_audio()
	_apply_display()


func reset_audio_defaults(persist: bool = true) -> void:
	master_volume = DEFAULT_MASTER_VOLUME
	bgm_volume = DEFAULT_BGM_VOLUME
	ambience_volume = DEFAULT_AMBIENCE_VOLUME
	sfx_volume = DEFAULT_SFX_VOLUME
	voice_volume = DEFAULT_VOICE_VOLUME
	ui_volume = DEFAULT_UI_VOLUME
	mute_all = false
	mute_bgm = false
	mute_ambience = false
	mute_sfx = false
	mute_voice = false
	mute_ui = false
	_apply_audio()
	if persist:
		save_settings()
	settings_changed.emit("audio_reset", true)


func reset_to_defaults(persist: bool = true) -> void:
	var prev_rm := reduced_motion
	master_volume = DEFAULT_MASTER_VOLUME
	bgm_volume = DEFAULT_BGM_VOLUME
	ambience_volume = DEFAULT_AMBIENCE_VOLUME
	sfx_volume = DEFAULT_SFX_VOLUME
	voice_volume = DEFAULT_VOICE_VOLUME
	ui_volume = DEFAULT_UI_VOLUME
	mute_all = false
	mute_bgm = false
	mute_ambience = false
	mute_sfx = false
	mute_voice = false
	mute_ui = false
	fullscreen = false
	vsync = true
	window_scale = DEFAULT_WINDOW_SCALE
	text_speed = "normal"
	reduced_motion = false
	show_tutorials = true
	touch_controls = "auto"
	apply_all()
	if prev_rm != reduced_motion:
		reduced_motion_changed.emit(reduced_motion)
	if persist:
		save_settings()
	settings_changed.emit("all_reset", true)


func is_embedded_window() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	return Engine.has_method("is_embedded_in_editor") and Engine.is_embedded_in_editor()


func is_window_actually_fullscreen() -> bool:
	if DisplayServer.get_name() == "headless" or is_embedded_window():
		return fullscreen
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("!!(document.fullscreenElement || document.webkitFullscreenElement)"))
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func sync_fullscreen_from_window() -> bool:
	if DisplayServer.get_name() == "headless" or is_embedded_window():
		return fullscreen
	fullscreen = is_window_actually_fullscreen()
	return fullscreen


func set_setting(key: String, value: Variant, persist: bool = true) -> void:
	match key:
		"master_volume":
			master_volume = clampf(float(value), 0.0, 1.0)
			if master_volume > 0.001 and mute_all:
				mute_all = false
			_apply_audio()
		"bgm_volume":
			bgm_volume = clampf(float(value), 0.0, 1.0)
			if bgm_volume > 0.001:
				if mute_all:
					mute_all = false
				if mute_bgm:
					mute_bgm = false
			_apply_audio()
		"ambience_volume":
			ambience_volume = clampf(float(value), 0.0, 1.0)
			if ambience_volume > 0.001:
				if mute_all:
					mute_all = false
				if mute_ambience:
					mute_ambience = false
			_apply_audio()
		"sfx_volume":
			sfx_volume = clampf(float(value), 0.0, 1.0)
			if sfx_volume > 0.001:
				if mute_all:
					mute_all = false
				if mute_sfx:
					mute_sfx = false
			_apply_audio()
		"voice_volume":
			voice_volume = clampf(float(value), 0.0, 1.0)
			if voice_volume > 0.001:
				if mute_all:
					mute_all = false
				if mute_voice:
					mute_voice = false
			_apply_audio()
		"ui_volume":
			ui_volume = clampf(float(value), 0.0, 1.0)
			if ui_volume > 0.001:
				if mute_all:
					mute_all = false
				if mute_ui:
					mute_ui = false
			_apply_audio()
		"mute_all":
			mute_all = bool(value)
			_apply_audio()
		"mute_bgm":
			mute_bgm = bool(value)
			_apply_audio()
		"mute_ambience":
			mute_ambience = bool(value)
			_apply_audio()
		"mute_sfx":
			mute_sfx = bool(value)
			_apply_audio()
		"mute_voice":
			mute_voice = bool(value)
			_apply_audio()
		"mute_ui":
			mute_ui = bool(value)
			_apply_audio()
		"fullscreen":
			fullscreen = bool(value)
			_apply_display()
		"vsync":
			vsync = bool(value)
			_apply_vsync()
		"window_scale":
			window_scale = clampi(int(value), 0, 3)
			if not fullscreen:
				_apply_window_scale()
		"text_speed":
			var s := str(value)
			if s in ["slow", "normal", "fast", "instant"]:
				text_speed = s
		"reduced_motion":
			var prev := reduced_motion
			reduced_motion = bool(value)
			if prev != reduced_motion:
				reduced_motion_changed.emit(reduced_motion)
		"show_tutorials":
			show_tutorials = bool(value)
		"touch_controls":
			var tc_mode := str(value).to_lower()
			if tc_mode in ["auto", "on", "off"]:
				touch_controls = tc_mode
	if persist:
		save_settings()
	settings_changed.emit(key, value)


func is_touch_device_detected() -> bool:
	if _touch_device_cached != -1:
		return _touch_device_cached == 1
	var detected := false
	if DisplayServer.get_name() != "headless":
		if DisplayServer.is_touchscreen_available():
			detected = true
		elif OS.has_feature("web"):
			var res: Variant = JavaScriptBridge.eval(
				"((window.matchMedia && window.matchMedia('(pointer: coarse)').matches) || (navigator.maxTouchPoints > 0) || ('ontouchstart' in window))"
			)
			detected = bool(res)
	_touch_device_cached = 1 if detected else 0
	return detected


func is_touch_controls_enabled() -> bool:
	match touch_controls:
		"on":
			return true
		"off":
			return false
		_:
			return is_touch_device_detected()


func mark_tutorial_seen(tutorial_id: String) -> void:
	if tutorial_id.is_empty() or seen_tutorials.has(tutorial_id):
		return
	seen_tutorials.append(tutorial_id)
	save_settings()


func has_seen_tutorial(tutorial_id: String) -> bool:
	return seen_tutorials.has(tutorial_id)


func reset_tutorials() -> void:
	seen_tutorials.clear()
	save_settings()
	settings_changed.emit("tutorials_reset", true)


func get_text_cps() -> float:
	# Aligned with Animation_Registry.json (30-45 cps default range)
	match text_speed:
		"slow": return 24.0
		"normal": return 38.0
		"fast": return 62.0
		"instant": return 9999.0
		_: return 38.0


func _apply_bus_gain(bus_idx: int, linear_val: float, force_mute: bool = false) -> void:
	if bus_idx < 0:
		return
	var muted := force_mute or linear_val <= 0.001
	AudioServer.set_bus_mute(bus_idx, muted)
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(0.0001, linear_val)) if not muted else -80.0)


func _apply_audio() -> void:
	_ensure_audio_buses()
	if AudioServer.get_bus_count() > 0:
		_apply_bus_gain(0, master_volume, mute_all)
	_apply_bus_gain(AudioServer.get_bus_index("BGM"), bgm_volume, mute_all or mute_bgm)
	_apply_bus_gain(AudioServer.get_bus_index("Ambience"), ambience_volume, mute_all or mute_ambience)
	_apply_bus_gain(AudioServer.get_bus_index("SFX"), sfx_volume, mute_all or mute_sfx)
	_apply_bus_gain(AudioServer.get_bus_index("Voice"), voice_volume, mute_all or mute_voice)
	_apply_bus_gain(AudioServer.get_bus_index("UI"), ui_volume, mute_all or mute_ui)


func _apply_vsync() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var vm := DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vm)


func _refresh_decoration_metrics() -> void:
	if DisplayServer.get_name() == "headless" or is_embedded_window():
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		return
	if DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS):
		return
	var sz := DisplayServer.window_get_size()
	var sz_dec := DisplayServer.window_get_size_with_decorations()
	var pos := DisplayServer.window_get_position()
	var pos_dec := DisplayServer.window_get_position_with_decorations()
	var dw := sz_dec.x - sz.x
	var dh := sz_dec.y - sz.y
	if dw >= 0 and dw <= 64 and dh >= 16 and dh <= 96:
		_cached_dec_size = Vector2i(dw, dh)
	var dl := pos.x - pos_dec.x
	var dt := pos.y - pos_dec.y
	if dl >= 0 and dl <= 32 and dt >= 16 and dt <= 80:
		_cached_dec_top_left = Vector2i(dl, dt)


func _apply_web_window_scale() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window.__pamanaSetWebScale && window.__pamanaSetWebScale(%d)" % clampi(window_scale, 0, 3))


func _apply_display() -> void:
	# Guard against headless / null-display drivers cleanly
	if DisplayServer.get_name() == "headless":
		return
	_apply_vsync()
	if OS.has_feature("web"):
		_pending_display_sync = false
		var want_fs := "true" if fullscreen else "false"
		JavaScriptBridge.eval("window.__pamanaSetWebFullscreen && window.__pamanaSetWebFullscreen(%s)" % want_fs)
		if not fullscreen:
			_apply_web_window_scale()
		display_applied.emit()
		return
	# Godot 4.4+ Embedded Editor Game Window blocks mode/size/position changes;
	# persist preference cleanly without spamming DisplayServer errors.
	if is_embedded_window():
		_pending_display_sync = false
		display_applied.emit()
		return
	_refresh_decoration_metrics()
	_display_apply_token += 1
	var token := _display_apply_token
	var cur_mode := DisplayServer.window_get_mode()
	var target_mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var borderless_on := DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
	var mode_changed := (cur_mode != target_mode) or (not fullscreen and borderless_on)
	if fullscreen:
		if mode_changed:
			_pending_display_sync = true
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			call_deferred("_finish_fullscreen_transition", token)
		else:
			_pending_display_sync = false
			display_applied.emit()
	else:
		if mode_changed:
			_pending_display_sync = true
			if borderless_on:
				DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			if cur_mode != DisplayServer.WINDOW_MODE_WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			call_deferred("_apply_window_scale_deferred", token)
		else:
			_apply_window_scale()


func _finish_fullscreen_transition(token: int) -> void:
	if is_inside_tree():
		await get_tree().process_frame
		await get_tree().process_frame
	if token != _display_apply_token:
		return
	_pending_display_sync = false
	display_applied.emit()


func is_display_transition_pending() -> bool:
	return _pending_display_sync


func get_max_windowed_client_size() -> Vector2i:
	if DisplayServer.get_name() == "headless":
		return Vector2i(1920, 1080)
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)
	if usable.size.x <= 0 or usable.size.y <= 0:
		return Vector2i(1280, 720)
	_refresh_decoration_metrics()
	var max_w := maxi(640, usable.size.x - _cached_dec_size.x - 4)
	var max_h := maxi(360, usable.size.y - _cached_dec_size.y - 4)
	return Vector2i(max_w, max_h)


func get_nominal_window_size(scale_id: int) -> Vector2i:
	match clampi(scale_id, 0, 3):
		1: return Vector2i(640, 360)   # 1x native canvas
		2: return Vector2i(960, 540)   # 1.5x crisp 16:9 medium window
		3: return Vector2i(1280, 720)  # 2x crisp 16:9 pixel scale
		_: return get_resolved_window_size(0)


func is_window_scale_available(scale_id: int) -> bool:
	var sc := clampi(scale_id, 0, 3)
	if sc <= 1:
		return true
	if OS.has_feature("web"):
		var avail: Variant = JavaScriptBridge.eval("window.__pamanaIsWebScaleAvailable ? window.__pamanaIsWebScaleAvailable(%d) : true" % sc)
		return bool(avail)
	var max_client := get_max_windowed_client_size()
	var desired := get_nominal_window_size(sc)
	return desired.x <= max_client.x and desired.y <= max_client.y


func get_resolved_window_size(scale_id: int = -1) -> Vector2i:
	var sc := window_scale if scale_id < 0 else clampi(scale_id, 0, 3)
	if OS.has_feature("web"):
		var raw := str(JavaScriptBridge.eval("window.__pamanaGetWebScaleSize ? window.__pamanaGetWebScaleSize(%d) : '1280x720'" % sc))
		var parts := raw.split("x")
		if parts.size() == 2:
			return Vector2i(maxi(320, int(parts[0])), maxi(180, int(parts[1])))
		match sc:
			1: return Vector2i(640, 360)
			2: return Vector2i(960, 540)
			3: return Vector2i(1280, 720)
			_: return Vector2i(1280, 720)
	if DisplayServer.get_name() == "headless":
		match sc:
			1: return Vector2i(640, 360)
			2: return Vector2i(960, 540)
			3: return Vector2i(1280, 720)
			_: return Vector2i(1280, 720)
	var max_client := get_max_windowed_client_size()
	# Largest exact 16:9 pixel dimensions fitting comfortably inside usable client bounds
	var fit_k := mini(int(floor(float(max_client.x) / 16.0)), int(floor(float(max_client.y) / 9.0)))
	fit_k = maxi(40, fit_k) # 40 * (16, 9) == 640x360 minimum
	var max_fit_16_9 := Vector2i(fit_k * 16, fit_k * 9)

	if sc <= 0:
		# Auto: choose largest comfortable 16:9 preset for the active screen
		if max_client.x >= 1920 and max_client.y >= 1080:
			return Vector2i(1920, 1080)
		if max_client.x >= 1600 and max_client.y >= 900:
			return Vector2i(1600, 900)
		if max_client.x >= 1280 and max_client.y >= 720:
			return Vector2i(1280, 720)
		return max_fit_16_9

	var desired := get_nominal_window_size(sc)
	if desired.x <= max_client.x and desired.y <= max_client.y:
		return desired
	return max_fit_16_9


func _apply_window_scale_deferred(token: int) -> void:
	if DisplayServer.get_name() == "headless" or is_embedded_window():
		_pending_display_sync = false
		return
	if is_inside_tree():
		await get_tree().process_frame
		await get_tree().process_frame
	if token != _display_apply_token or fullscreen or not is_inside_tree():
		if token == _display_apply_token:
			_pending_display_sync = false
		return
	_refresh_decoration_metrics()
	_apply_window_size_and_center()
	_pending_display_sync = false
	display_applied.emit()


func _apply_window_scale() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if OS.has_feature("web"):
		if not fullscreen:
			_apply_web_window_scale()
		display_applied.emit()
		return
	if is_embedded_window():
		_pending_display_sync = false
		display_applied.emit()
		return
	if fullscreen:
		return
	var cur_mode := DisplayServer.window_get_mode()
	var borderless_on := DisplayServer.window_get_flag(DisplayServer.WINDOW_FLAG_BORDERLESS)
	# Windows silently ignores window_set_size() while Maximized or Fullscreen.
	if cur_mode != DisplayServer.WINDOW_MODE_WINDOWED or borderless_on:
		_display_apply_token += 1
		var token := _display_apply_token
		_pending_display_sync = true
		if borderless_on:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		if cur_mode != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		call_deferred("_apply_window_scale_deferred", token)
		return
	_apply_window_size_and_center()
	display_applied.emit()


func _apply_window_size_and_center() -> void:
	if DisplayServer.get_name() == "headless" or is_embedded_window() or fullscreen:
		return
	_refresh_decoration_metrics()
	var scr := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(scr)
	var target := get_resolved_window_size(window_scale)
	DisplayServer.window_set_size(target)
	_refresh_decoration_metrics()
	if usable.size.x > 0 and usable.size.y > 0:
		var outer_w := target.x + _cached_dec_size.x
		var outer_h := target.y + _cached_dec_size.y
		var outer_x := usable.position.x + int(floor(float(usable.size.x - outer_w) * 0.5))
		var outer_y := usable.position.y + int(floor(float(usable.size.y - outer_h) * 0.5))
		outer_x = clampi(outer_x, usable.position.x, maxi(usable.position.x, usable.end.x - outer_w))
		outer_y = clampi(outer_y, usable.position.y, maxi(usable.position.y, usable.end.y - outer_h))
		var client_pos := Vector2i(outer_x + _cached_dec_top_left.x, outer_y + _cached_dec_top_left.y)
		DisplayServer.window_set_position(client_pos)
