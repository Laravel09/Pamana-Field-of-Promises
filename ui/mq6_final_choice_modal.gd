extends Control
class_name MQ6FinalChoiceModal
## PAMANA Main Quest 6 — SQ 6.3 ("The Promise We Keep") Consequential Decision Modal
## Strict PDF Section 10 & Appendix A Rules:
##   - Uses exact existing approved choices from QuestManager.MQ6_FINAL_CHOICES
##   - ZERO ending labels, ZERO Good/Bad/Safe/Unsafe spoiler tags in player-facing text
##   - Deliberate two-step selection + explicit Confirmation (Cancel/Esc leaves choice pending!)
##   - Never auto-selects on skip, Esc, or focus

signal choice_confirmed(choice_id: String)
signal choice_cancelled

var _panel: PanelContainer
var _option_buttons: Dictionary = {} # choice_id -> Button
var _selected_choice_id: String = ""
var _selection_lbl: Label
var _confirm_btn: Button
var _cancel_btn: Button


func _ready() -> void:
	position = Vector2.ZERO
	size = Vector2(640, 360)
	z_index = 128
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _exit_tree() -> void:
	if TimeManager:
		TimeManager.remove_pause_reason("mq6_final_choice")


func _build_ui() -> void:
	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.06, 0.05, 0.80)
	add_child(scrim)

	_panel = PanelContainer.new()
	_panel.position = Vector2(68, 40)
	_panel.size = Vector2(504, 280)
	_panel.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("modal"))
	add_child(_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_panel.add_child(vb)

	var hdr_bar := PanelContainer.new()
	hdr_bar.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("header"))
	vb.add_child(hdr_bar)

	var title := Label.new()
	title.text = "THE PROMISE WE KEEP — CHOOSE YOUR RESPONSE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	PamanaUITheme.apply_heritage_label(title, "bold", 10, PamanaUITheme.COLOR_GOLD, 1)
	hdr_bar.add_child(title)

	var prompt_lbl := Label.new()
	prompt_lbl.text = "Rogelio Vargas blocks the Restricted Annex threshold while responding authorities hold the yard.\nSelect your response carefully, then confirm your decision."
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PamanaUITheme.apply_heritage_label(prompt_lbl, "italic", 8, Color("#4b341c"), 0)
	vb.add_child(prompt_lbl)

	var choices_card := PanelContainer.new()
	choices_card.add_theme_stylebox_override("panel", PamanaUITheme.make_heritage_panel_style("card"))
	vb.add_child(choices_card)

	var choices_vb := VBoxContainer.new()
	choices_vb.add_theme_constant_override("separation", 8)
	choices_card.add_child(choices_vb)

	var ordered_ids: Array[String] = [
		"choice_lawful_stand_together",
		"choice_rush_confront_alone",
	]
	for cid: String in ordered_ids:
		var def_d: Dictionary = QuestManager.MQ6_FINAL_CHOICES.get(cid, {}) as Dictionary
		var label_txt := str(def_d.get("label", cid))
		var btn := Button.new()
		btn.name = "Choice_" + cid
		btn.text = label_txt
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(448, 38)
		PamanaUITheme.style_heritage_button(btn, "secondary", Vector2(448, 38), 9, "click")
		var bound_id := cid
		btn.pressed.connect(func(): select_choice(bound_id))
		choices_vb.add_child(btn)
		_option_buttons[cid] = btn

	_selection_lbl = Label.new()
	_selection_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_selection_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	PamanaUITheme.apply_heritage_label(_selection_lbl, "bold", 8, Color("#563e24"), 0)
	vb.add_child(_selection_lbl)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	vb.add_child(foot)

	_cancel_btn = Button.new()
	_cancel_btn.text = "Cancel (Decide Later)"
	PamanaUITheme.style_heritage_button(_cancel_btn, "secondary", Vector2(168, 26), 8, "close")
	_cancel_btn.pressed.connect(cancel_modal)
	foot.add_child(_cancel_btn)

	_confirm_btn = Button.new()
	_confirm_btn.text = "Confirm Response"
	PamanaUITheme.style_heritage_button(_confirm_btn, "primary", Vector2(188, 26), 9, "confirm")
	_confirm_btn.disabled = true
	_confirm_btn.pressed.connect(confirm_selected_choice)
	foot.add_child(_confirm_btn)


func open_modal() -> void:
	_selected_choice_id = ""
	_refresh_selection_ui()
	visible = true
	TimeManager.add_pause_reason("mq6_final_choice")
	PamanaUITheme.animate_modal_open(self, _panel)


func close_modal() -> void:
	if not visible:
		return
	visible = false
	TimeManager.remove_pause_reason("mq6_final_choice")


func select_choice(choice_id: String) -> bool:
	if not _option_buttons.has(choice_id):
		return false
	_selected_choice_id = choice_id
	_refresh_selection_ui()
	return true


func get_selected_choice_id() -> String:
	return _selected_choice_id


func get_rendered_choice_labels() -> Dictionary:
	var out: Dictionary = {}
	for cid: String in _option_buttons.keys():
		var b := _option_buttons[cid] as Button
		if b:
			out[cid] = b.text
	return out


func confirm_selected_choice() -> bool:
	if _selected_choice_id.is_empty() or not QuestManager.MQ6_FINAL_CHOICES.has(_selected_choice_id):
		return false
	var chosen := _selected_choice_id
	close_modal()
	choice_confirmed.emit(chosen)
	return true


func cancel_modal() -> void:
	_selected_choice_id = ""
	close_modal()
	choice_cancelled.emit()


func _refresh_selection_ui() -> void:
	for cid: String in _option_buttons.keys():
		var b := _option_buttons[cid] as Button
		if b:
			var is_sel := (cid == _selected_choice_id)
			PamanaUITheme.style_heritage_button(b, "selected" if is_sel else "secondary", Vector2(448, 38), 9, "click")
	if _selected_choice_id.is_empty():
		_selection_lbl.text = "Select one response above. Pressing Cancel or Esc leaves your decision unmade."
		_selection_lbl.add_theme_color_override("font_color", Color("#563e24"))
		_confirm_btn.disabled = true
	else:
		_selection_lbl.text = "Response selected. Click 'Confirm Response' to commit your decision."
		_selection_lbl.add_theme_color_override("font_color", Color("#1b5227"))
		_confirm_btn.disabled = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cancel_modal()
