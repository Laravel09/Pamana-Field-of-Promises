extends Node
## PAMANA Interactive Walk Animation Tester
## Launch in Godot Editor (F6) to walk both Male & Female protagonists manually in all 4 directions.
## Controls: WASD / Arrows = Walk | G = Swap Male/Female | Z = Zoom | Esc = Quit

var _player: MapExplorerPlayer = null
var _status_lbl: Label = null
var _gender: String = "female"


func _ready() -> void:
	SettingsManager.show_tutorials = false
	var farm := (load("res://world/map01a_family_farm.tscn") as PackedScene).instantiate()
	add_child(farm)
	call_deferred("_setup", farm)


func _setup(farm: Node) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	for ch in farm.find_children("*", "CharacterBody2D", true, false):
		if ch is MapExplorerPlayer:
			_player = ch as MapExplorerPlayer
			break
	if _player:
		_player.set_character_id("PAM-MC-FEMALE")
		_player.set_input_locked(false)
		if _player.cam:
			_player.cam.zoom = Vector2(2.0, 2.0)

	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(10, 316)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.14, 0.10, 0.88)
	sb.border_color = Color("#d7a948")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 9)
	_status_lbl.add_theme_color_override("font_color", Color("#f7ebd0"))
	hbox.add_child(_status_lbl)

	var swap_btn := Button.new()
	swap_btn.text = "Swap Male / Female [G]"
	swap_btn.add_theme_font_size_override("font_size", 8)
	swap_btn.pressed.connect(_toggle_gender)
	hbox.add_child(swap_btn)


func _toggle_gender() -> void:
	_gender = "male" if _gender == "female" else "female"
	var cid := "PAM-MC-FEMALE" if _gender == "female" else "PAM-MC-MALE"
	if _player:
		_player.set_character_id(cid)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_G:
			_toggle_gender()
			get_viewport().set_input_as_handled()
		elif kc == KEY_Z and _player and _player.cam:
			var next_z := 1.15 if _player.cam.zoom.x > 1.8 else (2.4 if _player.cam.zoom.x > 1.4 else 1.75)
			_player.cam.zoom = Vector2(next_z, next_z)
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not _status_lbl or not _player:
		return
	var sp := _player.get_node_or_null("AnimatedSprite") as AnimatedSprite2D
	var anim_s := String(sp.animation) if sp else "-"
	var frame_i := sp.frame if sp else 0
	var spd := _player.velocity.length()
	_status_lbl.text = "%s | %s (f%d) | %.0f px/s | WASD Walk • G Swap • Z Zoom" % [
		_gender.capitalize(), anim_s, frame_i, spd
	]
