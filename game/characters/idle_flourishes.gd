extends RefCounted
## The character-select hero's idle flourishes (CharacterPreview, main menu only):
## short one-off moves played between stretches of the plain idle, so the hero on
## the pedestal looks alive and full of fight while you pick.
##
## There are no such clips in the mannequin libraries, so they are baked here, like
## Arcane Surge (surge_pose.gd): a base clip is copied and the spine, head, shoulders
## and arms are posed on top of it (two-bone IK for the arms, the hand turned to hold
## the weapon the right way). The results are ordinary Animations in the library
## "flourish", played as "flourish/<name>".
##
## The clips (seconds):
## - Shield_Bang_Roar (needs a shield): guard up, four hard smacks of the sword's flat
##   on the shield's face, then the chest thrust forward and a roar, arms flung out.
## - Battle_Roar (no shield): a crouch, then the weapon thrust overhead and a roar.
## - Look_Around: a wary glance over the left shoulder, then a sharp turn to the right.
## - Neck_Roll: head rolled round to loosen the neck, a shrug, a stretch.
## - Weapon_Check: the weapon lifted to the face and turned in the light, then lowered.

const LIB := &"flourish"
const STEP := 1.0 / 30.0

## name -> [base clip, length]
const CLIPS := {
	&"Shield_Bang_Roar": [&"ual2/Idle_Shield", 5.8],
	&"Battle_Roar": [&"Idle", 4.6],
	&"Look_Around": [&"Idle", 4.8],
	&"Neck_Roll": [&"Idle", 4.2],
	&"Weapon_Check": [&"Idle", 4.6],
}

## Sounds, played by the preview: name -> [[time, cue, pitch]].
const CUES := {
	&"Shield_Bang_Roar": [[0.68, &"swing_light", 1.1], [0.8, &"shield_bash", 1.0], [1.3, &"shield_bash", 1.05],
		[1.8, &"shield_bash", 1.0], [2.24, &"swing_light", 1.0], [2.35, &"shield_bash", 1.1], [3.0, &"roar", 1.12]],
	&"Battle_Roar": [[0.7, &"swing_heavy", 1.0], [0.8, &"roar", 1.15]],
	&"Weapon_Check": [[0.45, &"steady", 0.9]],
}

## When the sword hits the shield in Shield_Bang_Roar (seconds).
const BANGS := [0.8, 1.3, 1.8, 2.35]
## Strikes take this long from the raised sword to the shield.
const STRIKE_TIME := 0.12

## Where things sit in the hands (measured, tests/measure_hand_items.gd): the shield's
## front face is on the back-of-hand side (-X) of the left hand; a blade runs along the
## hand's +Z with its flat facing along the fingers (+Y), its axis this far off the wrist.
const SHIELD_FACE := Vector3(-0.13, 0.13, 0.0)
const SHIELD_NORMAL := Vector3(-1.0, 0.0, 0.0)
const BLADE_AXIS := Vector3(-0.042, 0.13, 0.0)
## Where along the blade it meets the shield (m from the hand).
const BLADE_HIT := 0.45
## The shield during the bangs: held in close to the chest (wrist, chest frame) and its
## face turned out toward the sword arm, so the sword can reach round onto it.
const BANG_SHIELD_AT := Vector3(-0.15, -0.1, 0.2)
const BANG_SHIELD_FACE := Vector3(0.45, 0.05, 0.9)

const SPINE := [&"spine_01", &"spine_02", &"spine_03"]
const SPINE_SHARE := [0.35, 0.35, 0.3]

static var _cache: AnimationLibrary


## The flourish clips for this skeleton (built once, then shared by every preview).
static func library(sk: Skeleton3D, anim: AnimationPlayer) -> AnimationLibrary:
	if _cache:
		return _cache
	for b in [&"spine_03", &"neck_01", &"Head", &"clavicle_l", &"clavicle_r", &"hand_l", &"hand_r", &"ball_l"]:
		if sk.find_bone(b) < 0:
			return null
	var lib := AnimationLibrary.new()
	for clip: StringName in CLIPS:
		var spec: Array = CLIPS[clip]
		if not anim.has_animation(spec[0]):
			continue
		lib.add_animation(clip, _bake(sk, anim.get_animation(spec[0]), spec[1], clip))
	_cache = lib
	return lib


## What a flourish does to the body at one moment. Angles are radians; hand targets
## are metres from the chest in the body's own axes (x = the character's right, y = up,
## z = forward); directions use the same axes.
class Pose:
	var lean := 0.0     # + forward
	var twist := 0.0    # + turned to the left
	var tilt := 0.0     # + leaning to the right
	var head := Vector3.ZERO  # pitch (+ looks down), yaw (+ left), roll (+ ear to right shoulder)
	var shrug := {"l": 0.0, "r": 0.0}
	## side -> {at: Vector3, w: float, blade: Vector3, fingers: Vector3, ow: float, elbow: Vector3}
	var hands := {}
	## Shield_Bang_Roar: 0 = the sword raised, 1 = its flat on the shield's face.
	var strike := -1.0
	var strike_w := 0.0


static func _bake(sk: Skeleton3D, base: Animation, length: float, clip: StringName) -> Animation:
	var n := sk.get_bone_count()
	var rot_track := PackedInt32Array()
	var pos_track := PackedInt32Array()
	rot_track.resize(n)
	pos_track.resize(n)
	rot_track.fill(-1)
	pos_track.fill(-1)
	var prefix := ""
	for t in base.get_track_count():
		var path := String(base.track_get_path(t))
		if not ":" in path:
			continue
		prefix = path.get_slice(":", 0)
		var bone := sk.find_bone(path.get_slice(":", 1))
		if bone < 0:
			continue
		match base.track_get_type(t):
			Animation.TYPE_ROTATION_3D: rot_track[bone] = t
			Animation.TYPE_POSITION_3D: pos_track[bone] = t

	# Body axes, from the rest pose.
	var rest_g: Array[Transform3D] = []
	rest_g.resize(n)
	for i in n:
		var p := sk.get_bone_parent(i)
		rest_g[i] = (rest_g[p] if p >= 0 else Transform3D.IDENTITY) * sk.get_bone_rest(i)
	var up := Vector3.UP
	var right := rest_g[sk.find_bone(&"clavicle_r")].origin - rest_g[sk.find_bone(&"clavicle_l")].origin
	right = Vector3(right.x, 0.0, right.z).normalized()
	var fwd := rest_g[sk.find_bone(&"ball_l")].origin - rest_g[sk.find_bone(&"foot_l")].origin
	fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
	if fwd.length() < 0.5:
		fwd = up.cross(right)
	var chest := sk.find_bone(&"spine_03")
	var chest_rest_inv := rest_g[chest].basis.inverse()
	var neck := sk.find_bone(&"neck_01")
	var head := sk.find_bone(&"Head")
	var spine_idx: Array[int] = []
	for s in SPINE:
		spine_idx.append(sk.find_bone(s))

	var out := Animation.new()
	out.length = length
	var out_rot := {}
	var out_pos := {}
	for i in n:
		var j := out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(j, NodePath("%s:%s" % [prefix, sk.get_bone_name(i)]))
		out_rot[i] = j
		if pos_track[i] >= 0:
			var j2 := out.add_track(Animation.TYPE_POSITION_3D)
			out.track_set_path(j2, NodePath("%s:%s" % [prefix, sk.get_bone_name(i)]))
			out_pos[i] = j2

	var t := 0.0
	while true:
		var at := minf(t, length)
		var tb := fposmod(at, base.length)
		var pose := Pose.new()
		_pose(clip, at, pose)
		# 1. Base locals.
		var rot: Array[Quaternion] = []
		var pos: Array[Vector3] = []
		rot.resize(n)
		pos.resize(n)
		for i in n:
			var rest := sk.get_bone_rest(i)
			rot[i] = base.rotation_track_interpolate(rot_track[i], tb) if rot_track[i] >= 0 else rest.basis.get_rotation_quaternion()
			pos[i] = base.position_track_interpolate(pos_track[i], tb) if pos_track[i] >= 0 else rest.origin
		# 2. Forward kinematics, bending the spine, neck and shoulders on the way.
		# (rotating v about v x u turns it toward u)
		var q_spine := Quaternion(fwd.cross(-right), pose.twist) * Quaternion(up.cross(fwd), pose.lean) \
				* Quaternion(up.cross(right), pose.tilt)
		var g: Array[Transform3D] = []
		g.resize(n)
		for i in n:
			var p := sk.get_bone_parent(i)
			var pg := g[p] if p >= 0 else Transform3D.IDENTITY
			var gi := pg * Transform3D(Basis(rot[i]), pos[i])
			var turn := Quaternion.IDENTITY
			var si := spine_idx.find(i)
			if si >= 0:
				turn = Quaternion.IDENTITY.slerp(q_spine, SPINE_SHARE[si])
			elif i == neck or i == head:
				var cb := g[chest].basis * chest_rest_inv
				var r_c := (cb * right).normalized()
				var u_c := (cb * up).normalized()
				var f_c := (cb * fwd).normalized()
				var qh := Quaternion(f_c.cross(-r_c), pose.head.y) * Quaternion(f_c.cross(-u_c), pose.head.x) \
						* Quaternion(u_c.cross(r_c), pose.head.z)
				turn = Quaternion.IDENTITY.slerp(qh, 0.4 if i == neck else 0.6)
			elif sk.get_bone_name(i).begins_with("clavicle_"):
				var side := sk.get_bone_name(i).right(1)
				var amount: float = pose.shrug[side]
				if absf(amount) > 0.0001:
					var arm := gi.basis * pos[sk.find_bone("upperarm_" + side)]
					var axis := arm.cross(up)
					if axis.length() > 0.001:
						turn = Quaternion(axis.normalized(), amount)
			if turn != Quaternion.IDENTITY:
				gi.basis = Basis(turn) * gi.basis
				rot[i] = (pg.basis.get_rotation_quaternion().inverse() * gi.basis.get_rotation_quaternion()).normalized()
			g[i] = gi
		var cb2 := g[chest].basis * chest_rest_inv
		var to_dir := func(v: Vector3) -> Vector3: return cb2 * (right * v.x + up * v.y + fwd * v.z)
		var to_point := func(v: Vector3) -> Vector3: return g[chest].origin + to_dir.call(v)
		# 3. Arms: the left first, so the right can find the shield.
		for side in ["l", "r"]:
			var h_spec: Dictionary = pose.hands.get(side, {})
			if side == "r" and pose.strike >= 0.0 and pose.strike_w > 0.0:
				var st := _strike_hand(pose, g[sk.find_bone(&"hand_l")], right, up, fwd, to_dir, to_point)
				if not h_spec.is_empty():
					# handing over from the strikes to another pose (the roar)
					var k: float = h_spec["w"] / (h_spec["w"] + st["w"])
					st["world"] = (st["world"] as Vector3).lerp(to_point.call(h_spec["at"]), k)
					st["hand_q"] = (st["hand_q"] as Quaternion).slerp(_hand_q(to_dir.call(h_spec["blade"]), to_dir.call(h_spec["fingers"])), k)
					st["w"] = maxf(st["w"], h_spec["w"])
					st["elbow"] = (st["elbow"] as Vector3).lerp(h_spec["elbow"], k)
				h_spec = st
			if h_spec.is_empty() or h_spec["w"] <= 0.0:
				continue
			_solve_arm(sk, side, h_spec, rot, pos, g, right, up, to_dir, to_point)
		# 4. Write the keys.
		for i in out_rot:
			out.rotation_track_insert_key(out_rot[i], at, rot[i])
		for i in out_pos:
			out.position_track_insert_key(out_pos[i], at, pos[i])
		if at >= length:
			break
		t += STEP
	return out


## Two-bone IK for one arm onto spec["at"], then the hand turned so its blade points
## along spec["blade"] with the fingers toward spec["fingers"] (by spec["ow"]).
static func _solve_arm(sk: Skeleton3D, side: String, spec: Dictionary, rot: Array[Quaternion], pos: Array[Vector3],
		g: Array[Transform3D], right: Vector3, up: Vector3, to_dir: Callable, to_point: Callable) -> void:
	var out_sign := -1.0 if side == "l" else 1.0
	var c := sk.find_bone("clavicle_" + side)
	var u := sk.find_bone("upperarm_" + side)
	var l := sk.find_bone("lowerarm_" + side)
	var h := sk.find_bone("hand_" + side)
	var w: float = spec["w"]
	var target: Vector3 = spec["world"] if spec.has("world") else to_point.call(spec["at"])
	var gu_base := g[c].basis.get_rotation_quaternion() * rot[u]
	var shoulder := g[c] * pos[u]
	var l1 := sk.get_bone_rest(l).origin.length()
	var l2 := sk.get_bone_rest(h).origin.length()
	var d := target - shoulder
	var dist := clampf(d.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.005)
	var dhat := d.normalized()
	var x := (dist * dist + l1 * l1 - l2 * l2) / (2.0 * dist)
	var hh := sqrt(maxf(l1 * l1 - x * x, 0.0))
	var elbow_hint: Vector3 = spec.get("elbow", Vector3(0.5 * out_sign, -0.9, -0.15))
	var hint: Vector3 = to_dir.call(elbow_hint)
	var perp := (hint - dhat * hint.dot(dhat)).normalized()
	var elbow := shoulder + dhat * x + perp * hh
	var tip := shoulder + dhat * dist
	var dir_u := (elbow - shoulder).normalized()
	var dir_l := (tip - elbow).normalized()
	var axis_u := sk.get_bone_rest(l).origin.normalized()
	var axis_l := sk.get_bone_rest(h).origin.normalized()
	var gu := Quaternion(gu_base * axis_u, dir_u) * gu_base
	var gl_base := gu * rot[l]
	var gl := Quaternion(gl_base * axis_l, dir_l) * gl_base
	var gh := gl * rot[h]
	var ow: float = spec.get("ow", 0.0)
	if spec.has("face"):
		# a shield: turn the hand so the shield's face looks along spec["face"]
		var want_face: Vector3 = (to_dir.call(spec["face"]) as Vector3).normalized()
		var have_face := (gh * SHIELD_NORMAL).normalized()
		gh = (Quaternion(have_face, want_face).slerp(Quaternion.IDENTITY, 1.0 - ow) * gh).normalized()
	elif ow > 0.0:
		var want: Quaternion = spec["hand_q"] if spec.has("hand_q") else _hand_q(to_dir.call(spec["blade"]), to_dir.call(spec["fingers"]))
		gh = gh.slerp(want, ow)
	var cq := g[c].basis.get_rotation_quaternion()
	rot[u] = rot[u].slerp((cq.inverse() * gu).normalized(), w)
	rot[l] = rot[l].slerp((gu.inverse() * gl).normalized(), w)
	var gl_w := cq * rot[u] * rot[l]
	var gh_w := (gl_w * rot[h]).slerp(gh, w)
	rot[h] = (gl_w.inverse() * gh_w).normalized()
	# Keep the globals up to date (the strike reads the shield hand).
	g[u] = g[c] * Transform3D(Basis(rot[u]), pos[u])
	g[l] = g[u] * Transform3D(Basis(rot[l]), pos[l])
	g[h] = g[l] * Transform3D(Basis(rot[h]), pos[h])


## A hand rotation with the blade (hand +Z) along `blade` and the fingers (+Y) toward `fingers`.
static func _hand_q(blade: Vector3, fingers: Vector3) -> Quaternion:
	var z := blade.normalized()
	var y := (fingers - z * fingers.dot(z))
	if y.length() < 0.001:
		y = z.cross(Vector3.RIGHT)
	y = y.normalized()
	var x := y.cross(z)
	return Basis(x, y, z).get_rotation_quaternion()


## The sword hand for Shield_Bang_Roar: between the raised sword and the flat of its
## blade lying on the shield's face, found from where the shield hand is this frame.
static func _strike_hand(pose: Pose, shield_hand: Transform3D, right: Vector3, up: Vector3, fwd: Vector3,
		to_dir: Callable, to_point: Callable) -> Dictionary:
	var face := shield_hand * SHIELD_FACE
	var normal := (shield_hand.basis * SHIELD_NORMAL).normalized()
	# On the shield: the blade lying across its face toward the left and a little up,
	# the palm up and the fingers toward the shield (so the fist stays clear of it):
	# a chop down and across from the raised sword, the wrist rolling as it falls.
	var across: Vector3 = to_dir.call(Vector3(-1.0, 0.35, 0.0))
	var blade_s := (across - normal * across.dot(normal)).normalized()
	var q_s := _hand_q(blade_s, -normal)
	var axis_off := Basis(q_s) * BLADE_AXIS
	var hit := face + normal * 0.025 - blade_s * 0.06
	var at_s := hit - blade_s * BLADE_HIT - axis_off
	# Raised: by the right shoulder, the blade up and leaning back over it, palm out.
	var q_w := _hand_q(to_dir.call(Vector3(-0.15, 0.9, -0.3)), to_dir.call(Vector3(0.0, 0.0, -1.0)))
	var at_w: Vector3 = to_point.call(Vector3(0.36, 0.3, 0.12))
	var s := clampf(pose.strike, 0.0, 1.0)
	var at := at_w.lerp(at_s, s) + (to_dir.call(Vector3(0.05, 0.04, 0.12)) as Vector3) * sin(PI * s)
	return {"world": at, "w": pose.strike_w, "hand_q": q_w.slerp(q_s, s), "ow": 1.0,
		"elbow": Vector3(0.8, -0.5, -0.1)}


# --- The clips ----------------------------------------------------------------------------

static func _pose(clip: StringName, t: float, p: Pose) -> void:
	match clip:
		&"Shield_Bang_Roar": _shield_bang_roar(t, p)
		&"Battle_Roar": _battle_roar(t, p)
		&"Look_Around": _look_around(t, p)
		&"Neck_Roll": _neck_roll(t, p)
		&"Weapon_Check": _weapon_check(t, p)


static func _shield_bang_roar(t: float, p: Pose) -> void:
	# The bangs: the sword arm in over the first half second, out as the roar starts.
	var arm_in := _ease(t / 0.45)
	var roar_in := _ease((t - 2.6) / 0.35)
	var out := 1.0 - _ease((t - 4.8) / 0.9)
	var hit := 0.0  # a sharp pulse on each impact, for the body's jolt
	var s := 0.0
	for b: float in BANGS:
		if t >= b - STRIKE_TIME and t < b:
			var x := (t - (b - STRIKE_TIME)) / STRIKE_TIME
			s = maxf(s, x * x)  # speeding up into the shield
		elif t >= b:
			var since := t - b
			hit += exp(-since * 22.0) * (1.0 if since >= 0.0 else 0.0)
			s = maxf(s, 1.0 - _ease((since - 0.03) / 0.3))
	p.strike = s
	p.strike_w = arm_in * (1.0 - roar_in)
	# Hunched behind the shield, glaring over it, jolted by every hit.
	var bangs := arm_in * (1.0 - roar_in)
	p.lean = (0.1 + 0.05 * hit) * bangs
	p.twist = (0.12 + 0.03 * hit) * bangs
	p.head = Vector3((0.12 + 0.1 * hit) * bangs, -0.1 * bangs, 0.0)
	p.shrug = {"l": 0.1 * bangs, "r": 0.06 * hit * bangs}
	# The roar: a short hunch, then the chest thrown up and out, head back, arms flung wide.
	var draw := _ease((t - 2.5) / 0.25) * (1.0 - _ease((t - 2.8) / 0.25))
	var roar := roar_in * out
	var shake := sin(t * 47.0) * 0.012 + sin(t * 31.0) * 0.008
	var swell := _ease((t - 3.0) / 1.2)  # the roar grows
	p.lean += 0.14 * draw + (-0.2 - 0.06 * swell + shake) * roar
	p.head += Vector3(0.2 * draw + (-0.6 - 0.1 * swell + shake * 2.0) * roar, 0.0, shake * roar)
	p.shrug["l"] += 0.3 * roar
	p.shrug["r"] += 0.3 * roar
	if roar > 0.0:
		p.hands["r"] = {"at": Vector3(0.62, -0.12 + 0.04 * swell, -0.08), "w": roar, "blade": Vector3(1.0, -0.6, -0.1),
			"fingers": Vector3(0.0, 0.0, 1.0), "ow": roar, "elbow": Vector3(0.4, -0.5, -0.9)}
	# The shield: pulled in close and turned out for the bangs (jolted back by each hit),
	# then flung out wide for the roar.
	var bang_at := BANG_SHIELD_AT + Vector3(0.0, 0.0, -0.035 * hit)
	p.hands["l"] = {"at": bang_at.lerp(Vector3(-0.6, -0.12 + 0.04 * swell, -0.04), roar_in), "w": arm_in * out,
		"face": BANG_SHIELD_FACE, "ow": arm_in * (1.0 - roar_in), "elbow": Vector3(-0.7, -0.5, -0.4).lerp(Vector3(-0.4, -0.5, -0.9), roar_in)}


static func _battle_roar(t: float, p: Pose) -> void:
	var gather := _ease(t / 0.55) * (1.0 - _ease((t - 0.6) / 0.15))
	var up_ := _ease((t - 0.6) / 0.22)
	var out := 1.0 - _ease((t - 3.2) / 1.1)
	var held := up_ * out
	var shake := sin(t * 47.0) * 0.012 + sin(t * 29.0) * 0.008
	var pump := exp(-maxf(t - 1.6, 0.0) * 9.0) * (1.0 if t >= 1.6 else 0.0) + exp(-maxf(t - 2.3, 0.0) * 9.0) * (1.0 if t >= 2.3 else 0.0)
	p.lean = 0.18 * gather - (0.16 + shake) * held
	p.head = Vector3(0.25 * gather + (-0.5 + shake * 2.0) * held, 0.0, shake * held)
	p.shrug = {"l": 0.22 * held, "r": 0.3 * held}
	var w := maxf(gather, held)
	var r_at := Vector3(0.22, -0.32, 0.2).lerp(Vector3(0.16, 0.62 + 0.07 * pump, 0.08), up_)
	p.hands["r"] = {"at": r_at, "w": w, "blade": Vector3(-0.1, 1.0, -0.15).lerp(Vector3(0.1, 0.6, 0.6), 1.0 - up_),
		"fingers": Vector3(0.0, 0.0, 1.0), "ow": w, "elbow": Vector3(0.7, -0.4, -0.3)}
	p.hands["l"] = {"at": Vector3(-0.2, -0.3, 0.22).lerp(Vector3(-0.56, -0.02 + 0.04 * pump, 0.12), up_), "w": w,
		"elbow": Vector3(-0.6, -0.6, -0.4)}


static func _look_around(t: float, p: Pose) -> void:
	var left := _ease((t - 0.3) / 0.6) * (1.0 - _ease((t - 1.9) / 0.35))
	var right_ := _ease((t - 1.95) / 0.3) * (1.0 - _ease((t - 3.5) / 0.8))
	var settle := sin(t * 2.3) * 0.02
	p.twist = 0.26 * left - 0.3 * right_
	p.lean = 0.05 * (left + right_)
	p.head = Vector3(0.06 * left - 0.05 * right_ + settle, 0.5 * left - 0.55 * right_ + settle, -0.08 * left + 0.06 * right_)
	p.shrug = {"l": 0.05 * left, "r": 0.08 * right_}


static func _neck_roll(t: float, p: Pose) -> void:
	# The head rolls round: ear to the right shoulder, chin down, ear to the left, back up.
	var w := _ease(t / 0.4) * (1.0 - _ease((t - 2.5) / 0.5))
	var a := clampf((t - 0.2) / 2.3, 0.0, 1.0) * TAU * 0.9 - 0.15
	var snap := exp(-maxf(t - 1.55, 0.0) * 18.0) * (1.0 if t >= 1.55 else 0.0)
	p.head = Vector3(0.3 * maxf(-sin(a + PI * 0.5), -0.3) * w, 0.0, (0.42 * cos(a) + 0.08 * snap) * w)
	# Then the shoulders: up, round, and a stretch back.
	var sh := _ease((t - 2.6) / 0.35) * (1.0 - _ease((t - 3.4) / 0.5))
	p.shrug = {"l": 0.35 * sh + 0.04 * sin(t * 3.0) * w, "r": 0.35 * sh - 0.04 * sin(t * 3.0) * w}
	p.lean = -0.1 * sh + 0.04 * w
	p.head.x += -0.15 * sh


static func _weapon_check(t: float, p: Pose) -> void:
	var w := _ease((t - 0.1) / 0.5) * (1.0 - _ease((t - 3.4) / 0.7))
	var turn := _ease((t - 0.9) / 0.6) - 2.0 * _ease((t - 1.7) / 0.7) + _ease((t - 2.6) / 0.5)
	# Blade up in front of the face, turned to catch the light.
	var fingers := Vector3(-cos(turn * 0.8), 0.0, sin(turn * 0.8))
	p.hands["r"] = {"at": Vector3(0.14, 0.06 + 0.03 * sin(t * 1.7), 0.36), "w": w,
		"blade": Vector3(-0.08, 0.95, 0.25), "fingers": fingers, "ow": w, "elbow": Vector3(0.8, -0.6, -0.2)}
	p.head = Vector3(-0.08 * w, -0.22 * w - 0.06 * turn * w, 0.05 * w)
	p.twist = -0.08 * w
	p.lean = 0.03 * w


static func _ease(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
