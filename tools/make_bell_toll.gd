extends SceneTree
## Makes the Blackthorn monastery's bell (assets/audio/sfx/bell_toll.res): one slow toll, built from the
## tones of a cracked church bell (hum, prime, minor third, fifth, octave and up). No recording used.
##   Godot_console --headless --path . --script res://tools/make_bell_toll.gd

func _initialize() -> void:
	var rate := 22050
	var secs := 8.0
	var prime := 174.0
	var parts := [[0.5, 0.55, 5.2], [1.0, 0.8, 3.6], [1.006, 0.35, 3.3], [1.19, 0.6, 2.8], [1.5, 0.28, 2.0], [2.0, 0.55, 1.7], [2.013, 0.3, 1.5],
			[2.52, 0.22, 0.9], [3.01, 0.2, 0.7], [4.17, 0.14, 0.4], [5.43, 0.10, 0.25]]  # [times prime, loudness, fade seconds]
	var n := int(rate * secs)
	var out := PackedFloat32Array()
	out.resize(n)
	var top := 0.0
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for p: Array in parts:
			v += float(p[1]) * exp(-t / float(p[2])) * sin(TAU * prime * float(p[0]) * t)
		v *= minf(t / 0.004, 1.0) * minf((secs - t) / 1.0, 1.0)
		out[i] = v
		top = maxf(top, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(out[i] / top * 27000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	print("bell saved: ", error_string(ResourceSaver.save(w, "res://assets/audio/sfx/bell_toll.res", ResourceSaver.FLAG_COMPRESS)))
	quit()
