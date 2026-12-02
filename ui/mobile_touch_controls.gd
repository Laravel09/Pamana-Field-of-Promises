extends Control
class_name MobileTouchControls
## PAMANA: Fields of Promise — Heritage & Harvest Mobile Touch Controls Overlay
## Mounted inside Map01AHud (automatically covers all 7 playable maps).
## - Auto-shown on touch devices (Android/iOS/tablets) and hidden on Desktop/PC when
##   SettingsManager.touch_controls == "auto"; forceable via Settings -> Controls ("On" / "Off").
## - Multi-touch safe virtual thumbstick (left) drives Input actions move_left/right/up/down
##   with analog strength so MapExplorerPlayer works identically to WASD / Arrow keys.
## - Right action cluster dispatches real InputEventKey events:
##     ACT  -> KEY_E      (Talk, enter doors/portals, inspect, harvest, interact)
##     USE  -> KEY_SPACE  (Use equipped farm tool / plant seed)
##     MAP  -> KEY_Z      (Full-Map Overview Zoom)
##     REST -> KEY_N      (Rest / Sleep Until Morning)
## - Automatically hides and releases all directional inputs during cutscenes, dialogue,
##   sleep transitions, area loading, and any open HUD modal.

const COLOR_RING_BG := Color(0.10, 0.16, 0.11, 0.50)
const COLOR_RING_BG_ACTIVE := Color(0.14, 0.24, 0.16, 0.64)
const COLOR_GOLD_DIM := Color(0.84, 0.65, 0.28, 0.78)
const COLOR_GOLD_BRIGHT := Color(1.0, 0.89, 0.48, 0.96)
const COLOR_WALNUT_BG := Color(0.30, 0.17, 0.09, 0.78)
const COLOR_WALNUT_PRESS := Color(0.45, 0.25, 0.13, 0.92)
const COLOR_EMERALD_BG := Color(0.13, 0.34, 0.19, 0.82)
const COLOR_EMERALD_PRESS := Color(0.20, 0.50, 0.28, 0.96)
const COLOR_CREAM := Color(0.98, 0.95, 0.86, 0.96)
const COLOR_DARK_OUTLINE := Color(0.08, 0.05, 0.03, 0.85)

# Layout in 640x360 canvas coordinates — strictly clear of:
# - ClockWidget (8..188, 6..56)
# - ObjectiveTracker + _tools_row (424..632, 6..176)
# - HotbarBar (172..468, 312..354)
const STICK_CENTER := Vector2(66.0, 290.0)
const STICK_OUTER_RADIUS := 38.0
const STICK_HIT_RADIUS := 56.0
const STICK_KNOB_RADIUS := 15.0
const STICK_MAX_TRAVEL := 29.0
const STICK_DEADZONE := 0.20

const ACT_CENTER := Vector2(588.0, 296.0)
const ACT_RADIUS := 24.0
const USE_CENTER := Vector2(528.0, 314.0)
const USE_RADIUS := 18.0
const MAP_RECT := Rect2(496.0, 226.0, 56.0, 20.0)
const REST_RECT := Rect2(560.0, 226.0, 62.0, 20.0)

var _hud: Node = null
var _font_bold: Font = null

var _stick_touch_idx: int = -1 # >=0 for touch finger, -2 for mouse drag in test/ON mode
var _stick_vec: Vector2 = Vector2.ZERO
var _active_move_actions: Dictionary = {
	"move_left": false,
	"move_right": false,
	"move_up": false,
	"move_down": false,
}

# Maps button_id -> touch_idx (-1 idle, >=0 touch finger, -2 mouse)
var _btn_touch: Dictionary = {
	"act": -1,
	"use": -1,
	"map": -1,
	"rest": -1,
}

var _controls_active: bool = false


func setup(hud_ref: Node, bold_font: Font = null) -> void:
	_hud = hud_ref
	_font_bold = bold_font


func _ready() -> void:
	name = "MobileTouchControls"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _font_bold == null:
		_font_bold = PamanaUITheme.load_font_resource("res://art/fonts/heritage_serif_bold.ttf")
	_refresh_visibility()


func _exit_tree() -> void:
	release_all_inputs()


func _process(_delta: float) -> void:
	_refresh_visibility()


func _should_be_visible() -> bool:
	var ml := Engine.get_main_loop() as SceneTree
	if ml == null or ml.root == null:
		return false
	var sm := ml.root.get_node_or_null("SettingsManager")
	if sm == null or not sm.has_method("is_touch_controls_enabled"):
		return false
	if not bool(sm.call("is_touch_controls_enabled")):
		return false
	if WorldRouter and WorldRouter.is_transitioning():
		return false
	var lt := ml.root.get_node_or_null("LoadingTransition")
	if lt and lt.has_method("is_active") and bool(lt.call("is_active")):
		return false
	var scm := ml.root.get_node_or_null("SleepCycleManager")
	if scm and scm.has_method("is_gameplay_locked") and bool(scm.call("is_gameplay_locked")):
		return false
	var cc := ml.root.get_node_or_null("CinematicCoordinator")
	if cc and cc.has_method("is_active") and bool(cc.call("is_active")):
		return false
	if _hud != null and is_instance_valid(_hud):
		if _hud.has_method("is_modal_open") and bool(_hud.call("is_modal_open")):
			return false
		if _hud.has_method("is_quest_panel_suppressed") and bool(_hud.call("is_quest_panel_suppressed")):
			return false
		var hud_parent := _hud.get_parent()
		if hud_parent != null:
			var dlg := hud_parent.get_node_or_null("PamanaDialogueBox")
			if dlg and dlg.has_method("is_dialogue_active") and bool(dlg.call("is_dialogue_active")):
				return false
	var tm := ml.root.get_node_or_null("TimeManager")
	if tm and tm.has_method("is_paused") and bool(tm.call("is_paused")):
		return false
	return true


func _refresh_visibility() -> void:
	var want := _should_be_visible()
	if want != _controls_active or visible != want:
		_controls_active = want
		visible = want
		if not want:
			release_all_inputs()
		queue_redraw()


func is_controls_active() -> bool:
	return _controls_active and visible


func get_stick_vector() -> Vector2:
	return _stick_vec


func release_all_inputs() -> void:
	_stick_touch_idx = -1
	_stick_vec = Vector2.ZERO
	for action_name: String in _active_move_actions.keys():
		if bool(_active_move_actions[action_name]):
			Input.action_release(action_name)
			_active_move_actions[action_name] = false
	for bid: String in _btn_touch.keys():
		_btn_touch[bid] = -1
	queue_redraw()


func _to_canvas_pos(raw_pos: Vector2) -> Vector2:
	var inv := get_global_transform_with_canvas().affine_inverse()
	return inv * raw_pos


func _hit_button_id(p: Vector2) -> String:
	if p.distance_to(ACT_CENTER) <= ACT_RADIUS + 6.0:
		return "act"
	if p.distance_to(USE_CENTER) <= USE_RADIUS + 6.0:
		return "use"
	if MAP_RECT.grow(4.0).has_point(p):
		return "map"
	if REST_RECT.grow(4.0).has_point(p):
		return "rest"
	return ""


func _hits_any_control(p: Vector2) -> bool:
	if p.distance_to(STICK_CENTER) <= STICK_HIT_RADIUS:
		return true
	return not _hit_button_id(p).is_empty()


func _input(event: InputEvent) -> void:
	if not is_controls_active():
		return

	# 1. Native multi-touch events (Android / iOS / Touchscreens)
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		var p := _to_canvas_pos(st.position)
		if st.pressed:
			if _stick_touch_idx == -1 and p.distance_to(STICK_CENTER) <= STICK_HIT_RADIUS:
				_stick_touch_idx = st.index
				_update_stick_from_pos(p)
				get_viewport().set_input_as_handled()
				return
			var bid := _hit_button_id(p)
			if not bid.is_empty():
				_btn_touch[bid] = st.index
				_trigger_button(bid)
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
		else:
			if st.index == _stick_touch_idx:
				_reset_stick()
				get_viewport().set_input_as_handled()
				return
			for bid: String in _btn_touch.keys():
				if int(_btn_touch[bid]) == st.index:
					_btn_touch[bid] = -1
					queue_redraw()
					get_viewport().set_input_as_handled()
					return

	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.index == _stick_touch_idx:
			_update_stick_from_pos(_to_canvas_pos(sd.position))
			get_viewport().set_input_as_handled()
			return
		for bid: String in _btn_touch.keys():
			if int(_btn_touch[bid]) == sd.index:
				get_viewport().set_input_as_handled()
				return

	# 2. Mouse events:
	# - If emulated from touch (DEVICE_ID_EMULATION), swallow clicks on our controls
	#   so map01a_family_farm doesn't ALSO receive a stray world-click tool swing!
	# - If real desktop mouse (when user turned Touch Controls: ON to test on PC),
	#   allow dragging the stick and clicking buttons with the mouse.
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		var p := _to_canvas_pos(mb.position)
		var is_emulated := (mb.device == InputEvent.DEVICE_ID_EMULATION)
		if is_emulated:
			if _stick_touch_idx >= 0 or _hits_any_control(p):
				get_viewport().set_input_as_handled()
			return
		if mb.pressed:
			if _stick_touch_idx == -1 and p.distance_to(STICK_CENTER) <= STICK_HIT_RADIUS:
				_stick_touch_idx = -2
				_update_stick_from_pos(p)
				get_viewport().set_input_as_handled()
				return
			var bid := _hit_button_id(p)
			if not bid.is_empty():
				_btn_touch[bid] = -2
				_trigger_button(bid)
				queue_redraw()
				get_viewport().set_input_as_handled()
				return
		else:
			if _stick_touch_idx == -2:
				_reset_stick()
				get_viewport().set_input_as_handled()
				return
			for bid: String in _btn_touch.keys():
				if int(_btn_touch[bid]) == -2:
					_btn_touch[bid] = -1
					queue_redraw()
					get_viewport().set_input_as_handled()
					return

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			if _stick_touch_idx >= 0:
				get_viewport().set_input_as_handled()
			return
		if _stick_touch_idx == -2:
			_update_stick_from_pos(_to_canvas_pos(mm.position))
			get_viewport().set_input_as_handled()
			return


func _update_stick_from_pos(p: Vector2) -> void:
	var delta := p - STICK_CENTER
	var dist := delta.length()
	if dist > STICK_MAX_TRAVEL and dist > 0.001:
		delta = delta * (STICK_MAX_TRAVEL / dist)
	_stick_vec = delta / STICK_MAX_TRAVEL
	if _stick_vec.length() < STICK_DEADZONE:
		_apply_move_vector(Vector2.ZERO)
	else:
		_apply_move_vector(_stick_vec)
	queue_redraw()


func _reset_stick() -> void:
	_stick_touch_idx = -1
	_stick_vec = Vector2.ZERO
	_apply_move_vector(Vector2.ZERO)
	queue_redraw()


func _apply_move_vector(v: Vector2) -> void:
	_set_move_action("move_left", maxf(0.0, -v.x))
	_set_move_action("move_right", maxf(0.0, v.x))
	_set_move_action("move_up", maxf(0.0, -v.y))
	_set_move_action("move_down", maxf(0.0, v.y))


func _set_move_action(action_name: String, strength: float) -> void:
	if strength >= STICK_DEADZONE:
		Input.action_press(action_name, clampf(strength, 0.0, 1.0))
		_active_move_actions[action_name] = true
	elif bool(_active_move_actions.get(action_name, false)):
		Input.action_release(action_name)
		_active_move_actions[action_name] = false


func _trigger_button(bid: String) -> void:
	match bid:
		"act":
			_dispatch_key(KEY_E)
		"use":
			_dispatch_key(KEY_SPACE)
		"map":
			PamanaUITheme.play_sfx("click")
			_dispatch_key(KEY_Z)
		"rest":
			PamanaUITheme.play_sfx("click")
			_dispatch_key(KEY_N)


func _dispatch_key(kc: Key) -> void:
	var ev_down := InputEventKey.new()
	ev_down.keycode = kc
	ev_down.physical_keycode = kc
	ev_down.pressed = true
	ev_down.echo = false
	Input.parse_input_event(ev_down)
	call_deferred("_dispatch_key_release", kc)


func _dispatch_key_release(kc: Key) -> void:
	var ev_up := InputEventKey.new()
	ev_up.keycode = kc
	ev_up.physical_keycode = kc
	ev_up.pressed = false
	ev_up.echo = false
	Input.parse_input_event(ev_up)


func _draw() -> void:
	if not visible:
		return
	var font := _font_bold if _font_bold != null else ThemeDB.fallback_font

	# 1. Left Virtual Thumbstick
	var stick_hot := (_stick_touch_idx != -1)
	draw_circle(STICK_CENTER, STICK_OUTER_RADIUS, COLOR_RING_BG_ACTIVE if stick_hot else COLOR_RING_BG)
	draw_arc(STICK_CENTER, STICK_OUTER_RADIUS, 0.0, TAU, 36, COLOR_GOLD_BRIGHT if stick_hot else COLOR_GOLD_DIM, 1.8, true)
	draw_arc(STICK_CENTER, STICK_OUTER_RADIUS - 3.0, 0.0, TAU, 32, Color(0.95, 0.82, 0.45, 0.25), 1.0, true)

	# Cardinal brass direction pips inside the ring
	var pip_offset := STICK_OUTER_RADIUS - 7.5
	for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var pip_pos := STICK_CENTER + dir * pip_offset
		draw_circle(pip_pos, 1.8, Color(0.95, 0.82, 0.46, 0.65))

	# Thumbstick knob
	var knob_pos := STICK_CENTER + _stick_vec * STICK_MAX_TRAVEL
	draw_circle(knob_pos + Vector2(0, 1.5), STICK_KNOB_RADIUS, Color(0.05, 0.03, 0.01, 0.45))
	draw_circle(knob_pos, STICK_KNOB_RADIUS, COLOR_EMERALD_PRESS if stick_hot else Color(0.24, 0.38, 0.24, 0.88))
	draw_arc(knob_pos, STICK_KNOB_RADIUS, 0.0, TAU, 28, COLOR_GOLD_BRIGHT if stick_hot else COLOR_GOLD_DIM, 1.8, true)
	draw_circle(knob_pos, 4.5, Color(0.98, 0.90, 0.62, 0.88))

	# 2. Primary ACT button (KEY_E)
	var act_hot := int(_btn_touch["act"]) != -1
	_draw_circle_button(ACT_CENTER, ACT_RADIUS, "ACT", "E", act_hot, COLOR_EMERALD_BG, COLOR_EMERALD_PRESS, font, 10)

	# 3. Secondary USE button (KEY_SPACE)
	var use_hot := int(_btn_touch["use"]) != -1
	_draw_circle_button(USE_CENTER, USE_RADIUS, "USE", "", use_hot, COLOR_WALNUT_BG, COLOR_WALNUT_PRESS, font, 8)

	# 4. Compact MAP (Z) and REST (N) pills
	_draw_pill_button(MAP_RECT, "MAP", int(_btn_touch["map"]) != -1, font)
	_draw_pill_button(REST_RECT, "REST", int(_btn_touch["rest"]) != -1, font)


func _draw_circle_button(center: Vector2, radius: float, label_txt: String, sub_txt: String, pressed: bool, bg_norm: Color, bg_press: Color, font: Font, font_sz: int) -> void:
	draw_circle(center + Vector2(0, 1.5), radius, Color(0.04, 0.02, 0.01, 0.48))
	draw_circle(center, radius, bg_press if pressed else bg_norm)
	draw_arc(center, radius, 0.0, TAU, 32, COLOR_GOLD_BRIGHT if pressed else COLOR_GOLD_DIM, 1.8, true)
	draw_arc(center, radius - 2.6, 0.0, TAU, 28, Color(0.98, 0.88, 0.56, 0.28), 1.0, true)
	var text_w := font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
	var base_y := center.y + (2.0 if not sub_txt.is_empty() else 3.5)
	draw_string(font, Vector2(center.x - text_w * 0.5 + 1.0, base_y + 1.0), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, COLOR_DARK_OUTLINE)
	draw_string(font, Vector2(center.x - text_w * 0.5, base_y), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, COLOR_CREAM)
	if not sub_txt.is_empty():
		var sub_sz := 6
		var sub_w := font.get_string_size(sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz).x
		draw_string(font, Vector2(center.x - sub_w * 0.5, center.y + 12.0), sub_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_sz, COLOR_GOLD_BRIGHT)


func _draw_pill_button(rect: Rect2, label_txt: String, pressed: bool, font: Font) -> void:
	var bg := COLOR_WALNUT_PRESS if pressed else COLOR_WALNUT_BG
	var border := COLOR_GOLD_BRIGHT if pressed else COLOR_GOLD_DIM
	draw_rect(Rect2(rect.position + Vector2(0, 1.0), rect.size), Color(0.04, 0.02, 0.01, 0.42), true)
	draw_rect(rect, bg, true)
	draw_rect(rect, border, false, 1.3)
	var font_sz := 8
	var text_w := font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
	var tx := rect.position.x + (rect.size.x - text_w) * 0.5
	var ty := rect.position.y + rect.size.y * 0.5 + 3.0
	draw_string(font, Vector2(tx + 1.0, ty + 1.0), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, COLOR_DARK_OUTLINE)
	draw_string(font, Vector2(tx, ty), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, COLOR_CREAM)
