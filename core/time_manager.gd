extends Node
## PAMANA Dynamic Day & Night System — Authoritative Shared Game Clock,
## Four Dynamic Environmental Time Phases, Smooth 24-Hour Lighting Ramp,
## Lamp/Window Illumination Curve, Sleep Eligibility & Modal Pause Ref-Counter.
##
## Approved Four Time Phases:
##   - Morning      : 6:00 AM – 11:59 AM  (360 –  719 min) — Warm golden sunlight
##   - Afternoon    : 12:00 PM – 4:59 PM  (720 – 1019 min) — Bright natural daylight
##   - Evening/Dusk : 5:00 PM – 6:59 PM   (1020 – 1139 min) — Warm orange-purple dusk
##   - Night        : 7:00 PM onward      (1140+ / <360 min) — Deep blue moonlit night
##
## Sleep Rules:
##   - Voluntary Bed Sleep : 6:30 PM onward (1110 min)
##   - Mandatory Peak Sleep: 11:00 PM (1380 min)

signal ten_minute_changed(day: int, display_hour: int, display_minute: int)
signal minute_changed(day: int, hour: int, minute: int)
signal phase_changed(phase_name: String)
signal day_changed(new_day: int)

const START_MINUTES := 360.0              # 6:00 AM
const VOLUNTARY_SLEEP_MIN_MINUTES := 1110.0 # 6:30 PM
const MANDATORY_SLEEP_MINUTES := 1380.0   # 11:00 PM
const PLAYABLE_END_MINUTES := 1380.0      # 11:00 PM (17-hour playable day)
const MINUTES_PER_DAY := 1440.0           # 24 hours
const DISPLAY_STEP_MINUTES := 10          # HUD displays 6:00, 6:10, 6:20...

# Configurable cycle duration (default: 24 real-world minutes per full 24h cycle -> 1.0 in-game min/sec)
@export var real_minutes_per_game_day: float = 24.0

var current_day: int = 1
var current_minutes: float = START_MINUTES

var _pause_reasons: Array[String] = []
var _last_minute_int: int = -1
var _last_ten_min_bucket: int = -1
var _last_period: String = ""
var _last_day_emitted: int = 1

# Optional cinematic lighting scrub override (used during Sleep Cinematic sunrise transition
# so environmental lighting and lamps animate smoothly without prematurely advancing the clock).
var _cinematic_light_override_active: bool = false
var _cinematic_light_override_minutes: float = START_MINUTES

# Smooth 24-hour outdoor lighting curve keyframes: [minutes_of_day, Color]
# Preserves crisp pixel-art readability across all 4 phases with zero abrupt snaps.
const OUTDOOR_LIGHT_KEYS: Array[Array] = [
	[0.0,    Color(0.47, 0.54, 0.78, 1.0)], # 12:00 AM — Deep Blue Moonlit Night
	[270.0,  Color(0.49, 0.56, 0.79, 1.0)], #  4:30 AM — Pre-dawn deep stillness
	[325.0,  Color(0.76, 0.70, 0.78, 1.0)], #  5:25 AM — Early Dawn violet-rose lift
	[360.0,  Color(0.99, 0.89, 0.74, 1.0)], #  6:00 AM — Warm Golden Morning Sunrise
	[480.0,  Color(1.00, 0.96, 0.88, 1.0)], #  8:00 AM — Soft Golden Morning Sunlight
	[680.0,  Color(1.00, 0.99, 0.96, 1.0)], # 11:20 AM — Late Morning brighten
	[750.0,  Color(1.00, 1.00, 0.99, 1.0)], # 12:30 PM — Bright Natural Afternoon Daylight
	[945.0,  Color(1.00, 0.98, 0.95, 1.0)], #  3:45 PM — Vibrant Mid-Afternoon
	[1005.0, Color(0.99, 0.90, 0.77, 1.0)], #  4:45 PM — Late Afternoon warm golden shift
	[1040.0, Color(0.96, 0.76, 0.58, 1.0)], #  5:20 PM — Evening/Dusk warm orange glow
	[1100.0, Color(0.84, 0.64, 0.70, 1.0)], #  6:20 PM — Evening/Dusk warm orange-purple
	[1140.0, Color(0.62, 0.62, 0.82, 1.0)], #  7:00 PM — Nightfall transition to deep blue
	[1215.0, Color(0.49, 0.56, 0.79, 1.0)], #  8:15 PM — Deep Blue Nighttime
	[1380.0, Color(0.47, 0.54, 0.78, 1.0)], # 11:00 PM — Deep Blue Moonlit Night
	[1440.0, Color(0.47, 0.54, 0.78, 1.0)], # 12:00 AM — Wrap continuity
]


func _ready() -> void:
	_sync_emit_trackers()


func get_minutes_per_real_sec() -> float:
	return MINUTES_PER_DAY / maxf(1.0, real_minutes_per_game_day * 60.0)


func _process(delta: float) -> void:
	if is_paused():
		return
	var step := clampf(delta, 0.0, 0.25) * get_minutes_per_real_sec()
	current_minutes += step
	if current_minutes >= MINUTES_PER_DAY:
		current_minutes = fposmod(current_minutes, MINUTES_PER_DAY)
		current_day += 1
		if current_day != _last_day_emitted:
			_last_day_emitted = current_day
			day_changed.emit(current_day)

	var total_min := int(current_minutes) % 1440
	if total_min != _last_minute_int:
		_last_minute_int = total_min
		minute_changed.emit(current_day, total_min / 60, total_min % 60)

	var ten_bucket := total_min / DISPLAY_STEP_MINUTES
	if ten_bucket != _last_ten_min_bucket:
		_last_ten_min_bucket = ten_bucket
		var disp_min := ten_bucket * DISPLAY_STEP_MINUTES
		ten_minute_changed.emit(current_day, disp_min / 60, disp_min % 60)

	var period := get_period_id()
	if period != _last_period:
		_last_period = period
		phase_changed.emit(period)


func set_time(day: int, minutes: float, emit_signals: bool = true) -> void:
	current_day = maxi(1, day)
	current_minutes = fposmod(minutes, MINUTES_PER_DAY)
	_sync_emit_trackers()
	if emit_signals:
		var total_min := int(current_minutes) % 1440
		var disp_min := (total_min / DISPLAY_STEP_MINUTES) * DISPLAY_STEP_MINUTES
		minute_changed.emit(current_day, total_min / 60, total_min % 60)
		ten_minute_changed.emit(current_day, disp_min / 60, disp_min % 60)
		phase_changed.emit(get_period_id())


func set_cinematic_lighting_override(active: bool, minutes_val: float = START_MINUTES) -> void:
	_cinematic_light_override_active = active
	_cinematic_light_override_minutes = fposmod(minutes_val, MINUTES_PER_DAY)


func clear_cinematic_lighting_override() -> void:
	_cinematic_light_override_active = false


func get_effective_lighting_minutes() -> float:
	if _cinematic_light_override_active:
		return _cinematic_light_override_minutes
	return fposmod(current_minutes, MINUTES_PER_DAY)


func _sync_emit_trackers() -> void:
	var total_min := int(current_minutes) % 1440
	_last_minute_int = total_min
	_last_ten_min_bucket = total_min / DISPLAY_STEP_MINUTES
	_last_period = get_period_id()
	_last_day_emitted = current_day


func add_pause_reason(reason: String) -> void:
	if not reason.is_empty() and not _pause_reasons.has(reason):
		_pause_reasons.append(reason)


func remove_pause_reason(reason: String) -> void:
	_pause_reasons.erase(reason)


func is_paused() -> bool:
	return not _pause_reasons.is_empty()


func has_pause_reason(reason: String) -> bool:
	return _pause_reasons.has(reason)


func get_pause_reasons() -> Array[String]:
	return _pause_reasons.duplicate()


func can_voluntarily_sleep() -> bool:
	## Voluntary bed sleep is allowed starting at 6:30 PM (1110 min) onward.
	var m := fposmod(current_minutes, MINUTES_PER_DAY)
	return m >= VOLUNTARY_SLEEP_MIN_MINUTES or m < START_MINUTES


func is_mandatory_sleep_time() -> bool:
	## Mandatory peak rest triggers at 11:00 PM (1380 min) onward.
	var m := fposmod(current_minutes, MINUTES_PER_DAY)
	return m >= MANDATORY_SLEEP_MINUTES or m < 300.0


func advance_to_morning() -> void:
	# If sleeping after midnight (0:00-4:59 AM), wake up at 6:00 AM of the already-rolled day.
	if current_minutes >= 300.0:
		current_day += 1
	current_minutes = START_MINUTES
	var emitted_new_day := (current_day != _last_day_emitted)
	_sync_emit_trackers()
	if emitted_new_day:
		day_changed.emit(current_day)
	minute_changed.emit(current_day, 6, 0)
	ten_minute_changed.emit(current_day, 6, 0)
	phase_changed.emit(get_period_id())


func get_period_id() -> String:
	## Four approved dynamic time phases:
	##   morning   : 6:00 AM – 11:59 AM  (360..719)
	##   afternoon : 12:00 PM – 4:59 PM  (720..1019)
	##   evening   : 5:00 PM – 6:59 PM   (1020..1139)
	##   night     : 7:00 PM onward      (>=1140 or <360)
	var m := fposmod(current_minutes, MINUTES_PER_DAY)
	if m >= 360.0 and m < 720.0:
		return "morning"
	elif m >= 720.0 and m < 1020.0:
		return "afternoon"
	elif m >= 1020.0 and m < 1140.0:
		return "evening"
	return "night"


func get_period_label() -> String:
	match get_period_id():
		"morning":   return "Morning"
		"afternoon": return "Afternoon"
		"evening":   return "Evening"
		_:           return "Night"


func get_period_icon_kind() -> String:
	match get_period_id():
		"morning":
			return "sunrise"
		"afternoon":
			return "sun"
		"evening":
			return "sunset"
		_:
			return "moon"


func get_phase_name() -> String:
	# Canonical 4-bucket legacy alias preserved for NPC schedule compatibility
	var m := fposmod(current_minutes, MINUTES_PER_DAY)
	if m >= 300.0 and m < 450.0:
		return "early_morning"
	elif m >= 450.0 and m < 1020.0:
		return "day"
	elif m >= 1020.0 and m < 1260.0:
		return "evening"
	return "night"


func get_ambient_tint(area_id: String = "") -> Color:
	var m := get_effective_lighting_minutes()
	var outdoor := Color.WHITE
	for i in range(OUTDOOR_LIGHT_KEYS.size() - 1):
		var t0 := float(OUTDOOR_LIGHT_KEYS[i][0])
		var t1 := float(OUTDOOR_LIGHT_KEYS[i + 1][0])
		if m >= t0 and m <= t1:
			var span := maxf(1.0, t1 - t0)
			var raw_t := clampf((m - t0) / span, 0.0, 1.0)
			var s := raw_t * raw_t * (3.0 - 2.0 * raw_t)
			var c0: Color = OUTDOOR_LIGHT_KEYS[i][1] as Color
			var c1: Color = OUTDOOR_LIGHT_KEYS[i + 1][1] as Color
			outdoor = c0.lerp(c1, s)
			break

	var resolved_area := area_id
	if resolved_area.is_empty():
		var ml := Engine.get_main_loop() as SceneTree
		var wr := ml.root.get_node_or_null("WorldRouter") if ml else null
		if wr:
			resolved_area = str(wr.get("current_area_id"))

	if resolved_area.ends_with("interior"):
		# Keep interiors cozy, warm, and always clearly readable across all 4 phases
		var warm_lamp := Color(0.93, 0.88, 0.80, 1.0)
		return outdoor.lerp(warm_lamp, 0.62)
	return outdoor


func get_lamp_intensity() -> float:
	## Smoothly illuminates windows & outdoor lanterns during Evening/Dusk (5:00 PM–6:50 PM),
	## stays lit throughout Night, and gradually turns off as Morning begins (4:50 AM–6:00 AM).
	var m := get_effective_lighting_minutes()
	if m >= 1020.0 and m < 1130.0:
		return smoothstep(1020.0, 1130.0, m)
	elif m >= 1130.0 or m < 290.0:
		return 1.0
	elif m >= 290.0 and m < 360.0:
		return 1.0 - smoothstep(290.0, 360.0, m)
	return 0.0


func get_formatted_day() -> String:
	return "DAY %02d" % current_day


func get_formatted_time() -> String:
	var total_min := int(fposmod(current_minutes, MINUTES_PER_DAY))
	var floored_min := (total_min / DISPLAY_STEP_MINUTES) * DISPLAY_STEP_MINUTES
	var h24 := (floored_min / 60) % 24
	var m := floored_min % 60
	var ampm := "AM" if h24 < 12 else "PM"
	var h12 := h24 % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, m, ampm]
