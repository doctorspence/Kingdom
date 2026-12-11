extends SceneTree
## Synthesises the Tithelands round-4 ambient sounds (crickets, songbird phrases, leaf rustle, wing flaps,
## small-bird flutter, rabbit rustle) into assets/audio/ambience/r4/*.wav. Nothing is recorded or downloaded: every
## sample is computed here (sines, filtered noise), so there is no licence question (CC0, see assets/CREDITS.md).
## Run (from the project folder):
##   Godot --headless --path <project> --script res://tools/synth_ambience.gd
## Seeded: running it again gives the same files. Loops are built to repeat without a click.

const OUT := "res://assets/audio/ambience/r4/"
const SR := 22050

var rng := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	rng.seed = 40404
	_save("cricket_loop_a", _crickets(8.0, [29, 31, 33, 35, 36], [4300.0, 4650.0, 4900.0, 5150.0, 4500.0], 0.0))
	_save("cricket_loop_b", _crickets(8.0, [27, 30, 32, 34, 37], [4100.0, 4550.0, 4800.0, 5300.0, 4700.0], 0.37))
	_save("bird_chaffinch", _bird_chaffinch())
	_save("bird_wren", _bird_wren())
	_save("bird_tit", _bird_tit())
	_save("bird_blackbird", _bird_blackbird())
	_save("bird_robin", _bird_robin())
	_save("leaf_rustle_loop", _leaf_rustle(8.0))
	_save("wing_flap", _wing_flaps(5, 0.125, 0.012, 0.9))
	_save("bird_flutter", _bird_flutter())
	_save("rabbit_rustle", _rabbit_rustle())
	_save("owl_hoot", _owl())
	print("synth_ambience: done")
	quit()


# --- Writing -----------------------------------------------------------------------------

func _save(file_name: String, samples: PackedFloat32Array) -> void:
	var peak := 0.0001
	for s in samples:
		peak = maxf(peak, absf(s))
	var scale := 0.85 / peak
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, clampi(roundi(samples[i] * scale * 32767.0), -32767, 32767))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = bytes
	var err := wav.save_to_wav(OUT + file_name + ".wav")
	print("%s.wav: %.2f s, %s" % [file_name, samples.size() / float(SR), "ok" if err == OK else "ERROR %d" % err])


func _buf(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * SR))
	return b


# --- Building blocks ---------------------------------------------------------------------

## A tone gliding f0 -> f1 (Hz) with a soft raised-cosine envelope, optional vibrato and a quiet 2nd harmonic, mixed in at t0.
func _tone(b: PackedFloat32Array, t0: float, dur: float, f0: float, f1: float, amp := 1.0, vib_hz := 0.0, vib_depth := 0.0) -> void:
	var start := int(t0 * SR)
	var n := int(dur * SR)
	var phase := 0.0
	for i in n:
		var k := start + i
		if k >= b.size():
			break
		var u := float(i) / maxf(n - 1, 1)
		var env := sin(PI * u)
		env = env * env
		var f := lerpf(f0, f1, u) * (1.0 + vib_depth * sin(TAU * vib_hz * i / SR))
		phase += TAU * f / SR
		b[k] += amp * env * (sin(phase) + 0.22 * sin(2.0 * phase))


## One-pole low-pass and high-pass on a buffer (in place).
func _lowpass(b: PackedFloat32Array, cutoff: float) -> void:
	var a := 1.0 - exp(-TAU * cutoff / SR)
	var y := 0.0
	for i in b.size():
		y += a * (b[i] - y)
		b[i] = y


func _highpass(b: PackedFloat32Array, cutoff: float) -> void:
	var a := 1.0 - exp(-TAU * cutoff / SR)
	var y := 0.0
	for i in b.size():
		y += a * (b[i] - y)
		b[i] -= y


func _noise(seconds: float) -> PackedFloat32Array:
	var b := _buf(seconds + 0.00005)
	for i in b.size():
		b[i] = rng.randf_range(-1.0, 1.0)
	return b


## Makes the end of a buffer flow into its start (cross-fade over `fade` seconds), so it loops without a click.
func _loopable(long_buf: PackedFloat32Array, seconds: float, fade: float) -> PackedFloat32Array:
	var n := int(seconds * SR)
	var f := int(fade * SR)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = long_buf[i]
	for i in f:
		var u := float(i) / f
		out[i] = long_buf[i] * u + long_buf[n + i] * (1.0 - u)
	return out


# --- Crickets ----------------------------------------------------------------------------

## Several crickets, each a train of short chirps (4 buzzy pulses of a ~4-5 kHz carrier). Each cricket's chirp period divides
## the loop length exactly, so the whole loop repeats seamlessly.
func _crickets(seconds: float, chirps_per_loop: Array, carriers: Array, phase_shift: float) -> PackedFloat32Array:
	var b := _buf(seconds)
	for c in chirps_per_loop.size():
		var period := seconds / float(chirps_per_loop[c])
		var carrier: float = carriers[c]
		var offset := fmod(rng.randf() * period + phase_shift, period)
		var amp := rng.randf_range(0.7, 1.0)
		var chirps: int = chirps_per_loop[c]
		for k in chirps:
			# a few chirps in a row, then a rest: crickets sing in short bouts
			if (k + c * 3) % 9 > 5:
				continue
			var t0 := offset + k * period
			for pulse in 4:
				var pt := t0 + pulse * 0.026
				_pulse(b, pt, 0.016, carrier * (1.0 + 0.01 * pulse), amp * (0.7 + 0.1 * pulse))
	return b


## One cricket pulse: a short burst of a carrier with a smooth envelope, wrapped around the loop end.
func _pulse(b: PackedFloat32Array, t0: float, dur: float, f: float, amp: float) -> void:
	var n := int(dur * SR)
	var start := int(t0 * SR)
	for i in n:
		var u := float(i) / n
		var env := sin(PI * u)
		var s := amp * env * env * (sin(TAU * f * i / SR) + 0.3 * sin(TAU * f * 2.0 * i / SR)) * 0.2
		b[(start + i) % b.size()] += s


# --- Birds -------------------------------------------------------------------------------

func _bird_chaffinch() -> PackedFloat32Array:
	var b := _buf(2.0)
	var t := 0.05
	var f := 5200.0
	for i in 9:  # a quick descending run
		_tone(b, t, 0.075, f, f * 0.88, 0.8 - i * 0.03)
		t += 0.085
		f *= 0.935
	_tone(b, t + 0.03, 0.09, 3300.0, 4700.0, 0.8)  # the flourish
	_tone(b, t + 0.14, 0.12, 4800.0, 3000.0, 0.9)
	return b


func _bird_wren() -> PackedFloat32Array:
	var b := _buf(2.0)
	var t := 0.05
	for i in 38:  # a loud rattling trill that builds
		var hi := i % 2 == 0
		_tone(b, t, 0.026, 5400.0 if hi else 4300.0, 5000.0 if hi else 4700.0, 0.35 + 0.65 * minf(i / 14.0, 1.0))
		t += 0.032
	_tone(b, t + 0.02, 0.18, 4900.0, 3600.0, 0.9, 25.0, 0.04)
	return b


func _bird_tit() -> PackedFloat32Array:
	var b := _buf(2.2)
	var t := 0.05
	for i in 5:  # "teacher, teacher": a two-note see-saw
		_tone(b, t, 0.16, 3100.0, 3250.0, 0.7)
		_tone(b, t + 0.2, 0.2, 4300.0, 4150.0, 1.0)
		t += 0.5
	return b


func _bird_blackbird() -> PackedFloat32Array:
	var b := _buf(3.2)
	var t := 0.1
	var notes := [[0.34, 1800.0, 2500.0], [0.26, 2500.0, 2100.0], [0.4, 2000.0, 3000.0], [0.2, 3000.0, 2300.0], [0.5, 2300.0, 1700.0], [0.18, 2700.0, 3300.0], [0.34, 3300.0, 2100.0]]
	for n in notes:
		_tone(b, t, n[0], n[1], n[2], 0.9, 6.0, 0.015)
		t += n[0] + rng.randf_range(0.05, 0.16)
	return b


func _bird_robin() -> PackedFloat32Array:
	var b := _buf(2.8)
	var t := 0.08
	var f := 5000.0
	for i in 12:  # thin tinkling notes that step down, with little wobbles
		var d := rng.randf_range(0.07, 0.17)
		_tone(b, t, d, f, f * rng.randf_range(0.78, 1.12), 0.55, 18.0, 0.05)
		t += d + rng.randf_range(0.03, 0.09)
		f = clampf(f * rng.randf_range(0.86, 1.04), 2400.0, 5600.0)
	return b


## A tawny owl at a distance: one short "hoo", a pause, then a wavering "hoo-hoo-oo" (low breathy tones, slight vibrato).
func _owl() -> PackedFloat32Array:
	var b := _buf(3.2)
	_tone(b, 0.1, 0.45, 470.0, 440.0, 0.8, 5.0, 0.01)
	_tone(b, 1.15, 0.22, 430.0, 430.0, 0.6)
	_tone(b, 1.5, 1.3, 440.0, 390.0, 0.9, 6.5, 0.025)
	var breath := _noise(3.2)
	_lowpass(breath, 900.0)
	for i in b.size():
		b[i] += breath[i] * 0.05 * absf(b[i])
	return b


# --- Leaves, wings, rabbit -----------------------------------------------------------------

## Wind through leaves: bright filtered noise with slow gusts and fine crackle. Gust periods divide the loop length.
func _leaf_rustle(seconds: float) -> PackedFloat32Array:
	var fade := 1.2
	var long_buf := _noise(seconds + fade)
	_highpass(long_buf, 1400.0)
	_lowpass(long_buf, 6500.0)
	var crackle := _noise(seconds + fade)
	_highpass(crackle, 3000.0)
	for i in long_buf.size():
		var t := float(i) / SR
		var gust := 0.55 + 0.25 * sin(TAU * t / seconds * 2.0 + 0.7) + 0.2 * sin(TAU * t / seconds * 5.0 + 2.1)
		var flutter := 0.5 + 0.5 * sin(TAU * t * 3.2 + 4.0 * sin(TAU * t * 0.37))
		var c := crackle[i] * crackle[i] * crackle[i] * 6.0  # sparse little clicks
		long_buf[i] = (long_buf[i] * (0.5 + 0.5 * flutter) + c * 0.5) * gust
	return _loopable(long_buf, seconds, fade)


## A burst of wingbeats: soft thumps of low noise, each a bit slower and quieter than the last.
func _wing_flaps(count: int, gap: float, gap_growth: float, amp: float) -> PackedFloat32Array:
	var b := _buf(count * (gap + gap_growth * count) + 0.3)
	var t := 0.02
	for i in count:
		_flap(b, t, 0.1, amp * pow(0.88, i))
		t += gap + gap_growth * i
	return b


func _flap(b: PackedFloat32Array, t0: float, dur: float, amp: float) -> void:
	var n := int(dur * SR)
	var seg := _noise(dur)
	_lowpass(seg, 1100.0)
	_highpass(seg, 180.0)
	var start := int(t0 * SR)
	for i in n:
		if start + i >= b.size():
			break
		var u := float(i) / n
		var env := pow(sin(PI * minf(u * 1.6, 1.0) * 0.5), 2.0) * pow(1.0 - u, 2.0)  # quick rise, softer fall
		b[start + i] += seg[i] * env * amp * 3.0


## Small birds bursting out of a hedge: a clatter of fast light flaps and two short chirps.
func _bird_flutter() -> PackedFloat32Array:
	var b := _buf(1.1)
	var t := 0.02
	for i in 14:
		var seg := _noise(0.035)
		_highpass(seg, 600.0)
		_lowpass(seg, 3200.0)
		var start := int(t * SR)
		for k in seg.size():
			b[start + k] += seg[k] * sin(PI * k / seg.size()) * 2.2 * pow(0.9, i)
		t += 0.04 + 0.004 * i
	_tone(b, 0.03, 0.07, 4300.0, 5200.0, 0.5)
	_tone(b, 0.19, 0.06, 5000.0, 4100.0, 0.4)
	return b


## A rabbit through dry leaves: a few short crackly rustles.
func _rabbit_rustle() -> PackedFloat32Array:
	var b := _buf(0.5)
	var seg := _noise(0.5)
	_highpass(seg, 1500.0)
	_lowpass(seg, 5000.0)
	var starts := [0.0, 0.11, 0.2, 0.33]
	for s in starts:
		var from := int(float(s) * SR)
		var n := int(0.07 * SR)
		for i in n:
			var u := float(i) / n
			b[from + i] += seg[from + i] * pow(sin(PI * u), 2.0) * (0.6 + 0.4 * rng.randf())
	return b
