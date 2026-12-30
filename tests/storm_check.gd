extends Node
## Automated storm check (game/world/storm.gd): no lightning in dry weather, strikes
## come on their own in rain, each flash lights up then dies away, the thunder arrives
## after distance / 343 m/s, and the thunder sounds made in code are real, loud sound.
##   ... --headless --script res://tests/run.gd -- storm_check

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var dn := DayNight.new()
	add_child(dn)
	var st := dn.storm
	_check("DayNight makes a storm", st != null)
	st.strike_gap = Vector2(0.4, 0.6)
	dn.raining = false
	dn.rain_amount = 0.0
	await get_tree().create_timer(1.5).timeout
	_check("no lightning in dry weather (%d strikes)" % st.strikes, st.strikes == 0)

	dn.raining = true
	dn.rain_amount = 1.0
	st._wait = 0.3
	await get_tree().create_timer(3.0).timeout
	_check("lightning strikes on its own in heavy rain (%d strikes)" % st.strikes, st.strikes >= 2)
	dn.raining = false
	dn.rain_amount = 0.0
	st.strike_gap = Vector2(999, 999)
	await get_tree().create_timer(12.0).timeout  # let the last thunder roll in

	var claps := st.claps
	st.strike(true)
	var due: Array = st.thunder_due()
	_check("a bolt's thunder is on its way, 0.5 to 1.6 s behind (%s)" % str(due),
			due.size() == 1 and due[0] > 0.5 and due[0] < 1.6)
	_check("the flash is bright at once (%.2f)" % st.flash, st.flash > 0.6)
	await get_tree().create_timer(1.8).timeout
	_check("the thunder came (%d claps)" % (st.claps - claps), st.claps == claps + 1)
	_check("and the flash has died away (%.3f)" % st.flash, st.flash < 0.02)

	st.strike(false)
	due = st.thunder_due()
	_check("sheet lightning thunders from further off, 1.1 to 12 s (%s)" % str(due),
			due.size() == 1 and due[0] > 1.1 and due[0] < 12.0)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for near: bool in [true, false]:
		var wav := Storm._thunder_wav(rng, near)
		var n := wav.data.size() / 2
		var loud := 0
		var peak := 0
		for i in range(0, n, 7):
			var v := absi(wav.data.decode_s16(i * 2))
			peak = maxi(peak, v)
			if v > 3000:
				loud += 1
		_check("%s thunder: %.1f s of sound, peak %d, %d loud samples" % ["near" if near else "far", wav.get_length(), peak, loud],
				wav.get_length() > 5.0 and peak > 25000 and loud > 500)
	dn.queue_free()
	print("\n%s: %d problem(s)" % ["PASS" if failures == 0 else "FAIL", failures])
	get_tree().quit(1 if failures > 0 else 0)


func _check(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])
	if not ok:
		failures += 1
