class_name DangerSense
extends CanvasLayer
## Your body's answer to danger, for your own character only (looks and sound, no rules):
##   One more ordinary blow could kill you: your heart pounds, the world goes muffled and
##     its colour drains. It comes on fast and lets go slowly once you heal or get clear.
##   Badly hurt with nothing after you: the same, faintly.
##   Out of stamina: ragged breathing until you have your wind back.
## The attack warnings (white glint, red rattle) play on the "Senses" sound group, which is
## never muffled, and strong reds keep their colour: the fight must stay readable.
## Off switch: Settings > Gameplay (Prefs.danger_effects). The HUD makes this.

const SHADER := preload("res://game/player/danger_sense.gdshader")
## The sound groups that go dull.
const MUFFLED: Array[StringName] = [&"Effects", &"Ambience", &"Music"]
const OPEN_HZ := 20000.0
const DULL_HZ := 900.0
## Enemies fighting within this many meters count.
const FOE_RANGE := 16.0
const FIGHTING := [Enemy.State.CHASE, Enemy.State.ATTACK, Enemy.State.STAGGER, Enemy.State.PARRIED,
		Enemy.State.RIPOSTED, Enemy.State.GUARD]
## Strength (0..1) when a blow could just kill you; it climbs to 1 as your health runs out.
const LETHAL := 0.6
## Strength when badly hurt but nobody is after you, and the share of health that counts as that.
const HURT := 0.22
const HURT_BELOW := 0.3
## How fast it comes on and lets go (strength per second).
const RISE := 3.0
const FALL := 0.35
## Heartbeats per minute, faint to full.
const BPM := Vector2(75.0, 145.0)
## How long the breathing takes to settle after you have your wind back (seconds).
const BREATH_SETTLE := 3.0
const RATE := 22050

static var _heart_wav: AudioStreamWAV
static var _breath_wav: AudioStreamWAV

var player: Player
## 0 = calm, 1 = about to die (eased).
var level := 0.0
## 0 = breathing easily, 1 = spent (eased).
var breath := 0.0
## Beats so far (the check reads this).
var beats := 0

var _want := 0.0
var _look_again := 0.0
var _next_beat := 0.0
var _pulse := 0.0
var _rect: ColorRect
var _mat: ShaderMaterial
var _heart: AudioStreamPlayer
var _breathing: AudioStreamPlayer
var _filters: Array = []  # [bus name, AudioEffectLowPassFilter]


func _ready() -> void:
	layer = 0  # over the world, under the HUD
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect = ColorRect.new()
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)
	if _heart_wav == null:
		_heart_wav = _make_heart()
		_breath_wav = _make_breath()
	_heart = _voice(_heart_wav)
	_breathing = _voice(_breath_wav)


func _voice(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = &"Senses"
	add_child(p)
	return p


func _exit_tree() -> void:
	_set_muffle(0.0)


func _process(delta: float) -> void:
	var on := Prefs.danger_effects and is_instance_valid(player) and player.is_inside_tree()
	_look_again -= delta
	if not on:
		_want = 0.0
	elif _look_again <= 0.0:
		_look_again = 0.1
		_want = danger()
	level = move_toward(level, _want, (RISE if _want > level else FALL) * delta) if on else 0.0
	_beat(delta)
	_breathe(delta, on)
	_set_muffle(level)
	_rect.visible = level > 0.01
	if _rect.visible:
		_mat.set_shader_parameter(&"level", level)
		_mat.set_shader_parameter(&"pulse", _pulse)


## How much danger you are in right now (0..1), before easing.
func danger() -> float:
	if player.state == Player.State.DEAD:
		return 0.0
	if player.state == Player.State.DOWNED:
		return 1.0
	var blow := next_blow()
	if blow > 0.0 and blow >= player.health:
		return lerpf(1.0, LETHAL, player.health / blow)
	return HURT if player.health < player.max_health() * HURT_BELOW else 0.0


## The hardest ordinary blow (not a red one) that anyone fighting you nearby can land,
## after your armor. 0 = nobody is after you.
func next_blow() -> float:
	var worst := 0.0
	for n in get_tree().get_nodes_in_group(&"enemies"):
		var e := n as Enemy
		if e == null or not e.state in FIGHTING or e.global_position.distance_to(player.global_position) > FOE_RANGE:
			continue
		# (Only the host knows who an enemy is after; a guest counts any that is fighting.)
		if multiplayer.is_server() and e.target != player:
			continue
		var armor := player.stats.effective_armor() if player.stats else player.armor()
		var through := (1.0 - HitInfo.player_armor_reduction(armor, e.data.level)) * player.effects.damage_taken_mult()
		for a in e.data.attacks:
			if a and not a.unblockable:
				worst = maxf(worst, a.base_damage * through)
	return worst


func _beat(delta: float) -> void:
	_pulse = move_toward(_pulse, 0.0, delta * 3.5)
	if level <= 0.05:
		_next_beat = 0.0
		return
	_next_beat -= delta
	if _next_beat > 0.0:
		return
	_next_beat = 60.0 / lerpf(BPM.x, BPM.y, level)
	_pulse = 1.0
	beats += 1
	_heart.volume_db = lerpf(-16.0, -1.0, level)
	_heart.play()
	if player._using_pad:
		for pad in Input.get_connected_joypads():
			Input.start_joy_vibration(pad, 0.1 * level, 0.35 * level, 0.09)


func _breathe(delta: float, on: bool) -> void:
	var alive := on and player.state != Player.State.DEAD
	if alive and player.exhausted:
		breath = move_toward(breath, 1.0, delta * 4.0)
	else:
		breath = move_toward(breath, 0.0, delta / BREATH_SETTLE) if alive else 0.0
	if breath > 0.02:
		_breathing.volume_db = lerpf(-24.0, -5.0, breath)
		_breathing.pitch_scale = lerpf(0.85, 1.15, breath)
		if not _breathing.playing:
			_breathing.play()
	elif _breathing.playing:
		_breathing.stop()


## Dull the world's sound (0 = clear). The filters are only there while they are needed.
func _set_muffle(amount: float) -> void:
	if amount <= 0.01:
		for f in _filters:
			var bus := AudioServer.get_bus_index(f[0])
			for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
				if AudioServer.get_bus_effect(bus, i) == f[1]:
					AudioServer.remove_bus_effect(bus, i)
		_filters.clear()
		return
	if _filters.is_empty():
		for g in MUFFLED:
			var low := AudioEffectLowPassFilter.new()
			AudioServer.add_bus_effect(AudioServer.get_bus_index(g), low)
			_filters.append([g, low])
	for f in _filters:
		(f[1] as AudioEffectLowPassFilter).cutoff_hz = OPEN_HZ * pow(DULL_HZ / OPEN_HZ, amount)


# --- The sounds, made in code (nothing borrowed) --------------------------------------

## One "lub-dub": two low thumps, the second softer.
static func _make_heart() -> AudioStreamWAV:
	var out := PackedFloat32Array()
	out.resize(int(RATE * 0.42))
	for thump in [[0.0, 1.0, 62.0], [0.17, 0.65, 74.0]]:
		var phase := 0.0
		for i in range(int(thump[0] * RATE), out.size()):
			var t: float = float(i) / RATE - thump[0]
			phase += TAU * thump[2] * (0.7 + 0.8 * exp(-t * 30.0)) / RATE
			var s := sin(phase) + 0.35 * sin(phase * 2.0)  # (the overtone carries on small speakers)
			out[i] += s * minf(t / 0.006, 1.0) * exp(-t * 24.0) * thump[1] * 0.68
	return _wav(out, false)


## A hard breath in, then out: shaped noise, looping.
static func _make_breath() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var out := PackedFloat32Array()
	out.resize(int(RATE * 1.25))
	var low := 0.0
	var band := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var breath_in := t < 0.5
		var x := t / 0.5 if breath_in else (t - 0.55) / 0.6
		var loud := pow(sin(PI * x), 1.4) * (0.55 if breath_in else 0.9) if x > 0.0 and x < 1.0 else 0.0
		# A band of noise: higher breathing in, lower breathing out.
		var f := 2.0 * sin(PI * (1500.0 if breath_in else 800.0) / RATE)
		low += f * band
		band += f * (rng.randf_range(-1.0, 1.0) - low - 0.7 * band)
		out[i] = band * loud * 0.6
	return _wav(out, true)


static func _wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w
