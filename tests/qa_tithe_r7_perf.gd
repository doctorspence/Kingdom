extends Node
## Round 7 QA: perf_zone with the weather forced and settled (test-side only, no game change). Windowed:
##   Godot --path . --resolution 1920x1080 --script res://tests/run.gd -- qa_tithe_r7_perf storm [only:mill]
## The first word after the check name is the weather: break, overcast, drizzle, rain or storm.
## Runs tests/perf_zone.gd unchanged (its "only:" and other options still work) and, as soon as the zone's
## DayNight exists and every frame after, holds the weather fully settled (rain, storm, cloud, wet ground)
## with the random change switched off. Prints "WEATHER <name>" once, then perf_zone's own PERF lines.

var _dn: DayNight
var _state := DayNight.WEATHER_OVERCAST


func _ready() -> void:
	process_priority = -1000  # before DayNight's own _process, so its _apply sees the settled values
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var i := DayNight.WEATHER_NAMES.find(String(args[1]))
		if i >= 0:
			_state = i
	var perf: Node = (load("res://tests/perf_zone.gd") as GDScript).new()
	perf.name = "PerfZone"
	add_child(perf)


func _process(_d: float) -> void:
	if _dn == null:
		_dn = get_tree().get_first_node_in_group(&"day_night") as DayNight
		if _dn == null:
			return
		_dn.set_weather(_state)
		print("WEATHER %s (rain %.1f, storm %.1f)" % [DayNight.WEATHER_NAMES[_state], DayNight.WEATHER_RAIN_AMOUNT[_state], 1.0 if _state == DayNight.WEATHER_STORM else 0.0])
	if _dn.weather != _state:
		_dn.set_weather(_state)
	_dn.set("_weather_timer", 1.0e9)
	_dn.rain_amount = float(DayNight.WEATHER_RAIN_AMOUNT[_state])
	_dn.storm = 1.0 if _state == DayNight.WEATHER_STORM else 0.0
	_dn.thin_cloud = 1.0 if _state == DayNight.WEATHER_BREAK else 0.0
	_dn.set("wet_ground", 1.0 if DayNight.is_wet(_state) else 0.0)
