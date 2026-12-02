extends Node
## PAMANA Heritage & Harvest UI & Notification Audio Controller (Autoload: UISfx)
## Routes exclusively to the dedicated "UI" audio bus (no double-attenuation).
## Zero procedural sine/saw arcade beeps, zero typewriter dialogue blips, strict polyphony cap (2)
## and per-event cooldowns to guarantee calm, organic wood & parchment feedback.

const POOL_SIZE := 2

const UI_SOUNDS: Dictionary = {
	"hover": {"path": "res://audio/ui/pam_ui_hover.wav", "db": -10.0, "cd_ms": 45, "jitter": 0.03},
	"click": {"path": "res://audio/ui/pam_ui_click.wav", "db": -4.0, "cd_ms": 50, "jitter": 0.03},
	"confirm": {"path": "res://audio/ui/pam_ui_confirm.wav", "db": -3.0, "cd_ms": 80, "jitter": 0.0},
	"close": {"path": "res://audio/ui/pam_ui_close.wav", "db": -4.5, "cd_ms": 70, "jitter": 0.02},
	"cancel": {"path": "res://audio/ui/pam_ui_close.wav", "db": -4.5, "cd_ms": 70, "jitter": 0.02},
	"tab": {"path": "res://audio/ui/pam_ui_tab.wav", "db": -4.5, "cd_ms": 60, "jitter": 0.03},
	"toggle_on": {"path": "res://audio/ui/pam_ui_toggle_on.wav", "db": -4.0, "cd_ms": 60, "jitter": 0.0},
	"toggle_off": {"path": "res://audio/ui/pam_ui_toggle_off.wav", "db": -4.5, "cd_ms": 60, "jitter": 0.0},
	"slider_tick": {"path": "res://audio/ui/pam_ui_slider_tick.wav", "db": -6.0, "cd_ms": 65, "jitter": 0.02},
	"panel_open": {"path": "res://audio/ui/pam_ui_panel_open.wav", "db": -5.0, "cd_ms": 100, "jitter": 0.02},
	"panel_close": {"path": "res://audio/ui/pam_ui_close.wav", "db": -5.0, "cd_ms": 100, "jitter": 0.02},
	"satchel_open": {"path": "res://audio/ui/pam_ui_satchel_open.wav", "db": -4.0, "cd_ms": 120, "jitter": 0.02},
	"book_open": {"path": "res://audio/ui/pam_ui_book_open.wav", "db": -4.0, "cd_ms": 120, "jitter": 0.02},
	"page": {"path": "res://audio/ui/pam_ui_page_turn.wav", "db": -4.5, "cd_ms": 80, "jitter": 0.04},
	"coin": {"path": "res://audio/sfx/economy/pam_sfx_econ_coin.wav", "db": -3.0, "cd_ms": 90, "jitter": 0.03},
	"forge": {"path": "res://audio/sfx/tools/pam_sfx_tool_upgrade.wav", "db": -2.5, "cd_ms": 180, "jitter": 0.0},
	"success": {"path": "res://audio/ui/pam_ui_subquest_done.wav", "db": -2.5, "cd_ms": 220, "jitter": 0.0},
	"error": {"path": "res://audio/ui/pam_ui_error.wav", "db": -4.0, "cd_ms": 140, "jitter": 0.02},
	"delete_warn": {"path": "res://audio/ui/pam_ui_delete_warn.wav", "db": -3.5, "cd_ms": 150, "jitter": 0.0},
	"quest_update": {"path": "res://audio/ui/pam_ui_quest_update.wav", "db": -3.5, "cd_ms": 220, "jitter": 0.0},
	"subquest_done": {"path": "res://audio/ui/pam_ui_subquest_done.wav", "db": -2.5, "cd_ms": 300, "jitter": 0.0},
	"main_quest_done": {"path": "res://audio/ui/pam_ui_main_quest_done.wav", "db": -1.5, "cd_ms": 600, "jitter": 0.0, "duck_bgm": true},
	"evidence": {"path": "res://audio/ui/pam_ui_evidence.wav", "db": -2.5, "cd_ms": 250, "jitter": 0.0},
	"save": {"path": "res://audio/ui/pam_ui_save.wav", "db": -3.0, "cd_ms": 250, "jitter": 0.0},
	"day_start": {"path": "res://audio/ui/pam_ui_day_start.wav", "db": -2.5, "cd_ms": 400, "jitter": 0.0, "duck_bgm": true},
}

var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0
var _stream_cache: Dictionary = {}
var _last_play_ms: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_ui_bus()
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "UISfxPlayer%d" % i
		p.bus = &"UI"
		add_child(p)
		_players.append(p)


func _ensure_ui_bus() -> void:
	if AudioServer.get_bus_index("UI") < 0:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "UI")
		AudioServer.set_bus_send(idx, "Master")


func _load_stream(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	if not ResourceLoader.exists(path):
		return null
	var st := load(path) as AudioStream
	if st:
		_stream_cache[path] = st
	return st


func play(sfx_name: String, pitch_jitter: float = -1.0) -> void:
	# Strictly silence legacy typewriter dialogue blips (Master Plan V1.0 rule: no speech blips)
	if sfx_name == "blip" or sfx_name.is_empty():
		return
	if DisplayServer.get_name() == "headless":
		return
	if _players.is_empty():
		return
	var meta: Dictionary = UI_SOUNDS.get(sfx_name, UI_SOUNDS["click"]) as Dictionary
	var cd_ms := int(meta.get("cd_ms", 60))
	var now_ms := Time.get_ticks_msec()
	if _last_play_ms.has(sfx_name) and (now_ms - int(_last_play_ms[sfx_name])) < cd_ms:
		return
	_last_play_ms[sfx_name] = now_ms

	var st := _load_stream(str(meta.get("path", "")))
	if st == null:
		return

	if bool(meta.get("duck_bgm", false)):
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("pulse_stinger_duck"):
			am.call("pulse_stinger_duck", 1.35)

	var pl := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	pl.bus = &"UI"
	pl.stream = st
	pl.volume_db = float(meta.get("db", -4.0))
	var jit := pitch_jitter if pitch_jitter >= 0.0 else float(meta.get("jitter", 0.02))
	pl.pitch_scale = randf_range(1.0 - jit, 1.0 + jit) if jit > 0.0 else 1.0
	pl.play()


func clear_cache() -> void:
	_stream_cache.clear()
