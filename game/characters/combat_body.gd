extends SkeletonModifier3D
## The player's combat body: a physical layer on top of the clips, so the body has
## weight and reacts to force instead of only swapping animations.
##
## 1. Reactions. Damped springs, a little loose (they overshoot and settle, like a
##    ragdoll that keeps its feet). react() kicks them:
##      "block": the guard (shield, or the braced weapon) is driven back toward the
##               chest, the chest rocks back, the head snaps, the knees give.
##      "flesh": a clean hit; the body folds and twists away from the blow, the head
##               whips, the arms lag behind the torso.
## 2. Guard walk. Guard up and moving: knees bent lower, the hips bob once per step
##    and sway over the planted foot, the body leans into the way it moves, the
##    shield is held in closer (elbow bent, not a locked arm) and lags when you
##    start, stop or change direction.
## 3. Roll. The clip's roll is a high, flat dive; this keeps the hips low and the
##    body tucked (chin in, back rounded, knees pulled in), so it reads as a
##    shoulder roll across the ground.
## 4. Attack variants. Every swing picks one of three takes on the same clip: as
##    made; "wide" (more hip and shoulder turn, a flatter arc, deeper knees); or
##    "driving" (leaning into the blow, a higher arm, a more downward cut). Two
##    swings in a row never use the same one. Only the pose changes: the timing,
##    reach and hit window are the clip's, so combat is unchanged.
##
## Runs after WeaponGuard and GuardShove (the guard is already placed) and before
## GripPose (the fingers still close round the handle).
## Other players' screens see the same: reactions arrive through Player.net_react,
## variants come from the animation serial (the same on every screen), and the guard
## walk and roll come from the clip and the body's real movement.
## Parts 2-4 only run when CharacterModel.combat_life is on (the player).
##
## Not a class_name: loaded with preload, so it needs no rescan of the project.

const WEAPON_GUARD := preload("res://game/characters/weapon_guard.gd")

# --- Reaction springs: [stiffness (rad/s), damping ratio]. Below 1 = overshoots.
const LEAN_SPRING := Vector2(13.0, 0.42)
const HEAD_SPRING := Vector2(17.0, 0.36)
const ARM_SPRING := Vector2(12.0, 0.40)
const SINK_SPRING := Vector2(11.0, 0.55)
const LAG_SPRING := Vector2(9.0, 0.45)

## Blow on the guard at strength 1: [guard pushed back (m), chest back (deg), head (deg), knees (m)].
const BLOCK_KICK := [0.19, 10.0, 13.0, 0.05]
## The shield face tips back this much per meter it is driven back (deg/m): the top of
## the shield takes the blow, so it rocks back on the arm.
const SHIELD_TIP := 120.0
## Clean hit at strength 1: [chest (deg), twist (deg), head (deg), knees (m), arms lag (deg)].
const FLESH_KICK := [13.0, 15.0, 16.0, 0.06, 14.0]

# --- Guard walk
const GUARD_CROUCH := 0.05    # knees bent this much lower with the guard up (m)
const GUARD_PULL := 0.09      # shield held this much closer to the chest (m)
const GUARD_LIFT := 0.03      # ... and this much higher (m)
const GUARD_CHIN := 7.0       # chin tucked behind the guard (deg)
const GUARD_HUNCH := 5.0      # shoulders forward over the guard (deg)
const STEP_BOB := 0.022       # hips dip this much at each footfall (m)
const STEP_SWAY := 0.022      # hips shift over the planted foot (m)
const MOVE_LEAN := 5.0        # lean into the way you move, at 1 m/s (deg)
const SHIELD_LAG := 0.05      # the shield lags this far per m/s² of change (m)

# --- Roll
const ROLL_HIP_CAP := 0.58    # hips no higher than this through the roll (m)
const ROLL_TUCK := 16.0       # back rounded (deg)
const ROLL_CHIN := 22.0       # chin tucked (deg)
const ROLL_KNEES := 24.0      # knees pulled in (deg)

# --- Attack variants: when each clip's blow lands (clip seconds; the rest default to 40%).
const SWING_HIT := {
	&"ual2/Sword_Regular_A": 0.15, &"ual2/Sword_Regular_B": 0.17, &"ual2/Sword_Regular_C": 0.56,
	&"ual2/Sword_Heavy_Combo": 0.36, &"ual2/Sword_Dash": 0.12, &"Sword_Attack": 0.3,
	&"ual2/Melee_Hook": 0.22, &"Punch_Jab": 0.12, &"Punch_Cross": 0.16,
}
## Clips that are a heavy blow (bigger variants).
const HEAVY := [&"ual2/Sword_Heavy_Combo", &"cut/Sprint_Spin", &"cut/Jump_Slam"]
## Variant shapes, at full strength:
## [hip and chest turn through the swing (deg), lean into the blow (deg),
##  side lean (deg), knees (m), sword arm raised (deg; + higher arc), shield arm out (m; + away)]
const VARIANTS := [
	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	[22.0, 3.0, 6.0, 0.07, -15.0, 0.08],  # wide
	[-10.0, 14.0, -3.0, 0.04, 17.0, -0.06],  # driving
]

var _dives := 0.0   # 1 = flying over something (dive.gd), not rolling low
var duel: RefCounted
var _model: Node3D
var _anim: AnimationPlayer
var _b := {}  # name -> bone index
var _arms := {}  # side -> [upper arm, forearm, hand]

# Spring state: value and velocity.
var _pitch := Vector2.ZERO   # chest pitch (rad, + = back)
var _roll := Vector2.ZERO    # chest side lean (rad, + = toward the character's right)
var _twist := Vector2.ZERO   # chest turn (rad, + = right shoulder forward)
var _head := Vector2.ZERO    # head pitch (rad, + = back)
var _head_side := Vector2.ZERO
var _arm := Vector2.ZERO     # guard pushed back toward the chest (m)
var _sink := Vector2.ZERO    # knees give (m)
var _lag := Vector2.ZERO     # arms lag behind the torso (rad)
var _shield_lag := Vector3.ZERO  # guard-walk shield lag (character space: x right, z forward), with velocity in _shield_lag_v
var _shield_lag_v := Vector3.ZERO

var _guard_w := 0.0
var _last_vel := Vector3.ZERO
var _last_force := Vector2.ZERO
var _since_flesh := 100.0
var _tell := 0.0
var _variant := 0
var _variant_clip := &""
var _variant_t := 99.0   # seconds into the current swing (through its recovery clip)
var _variant_hit := 0.2
var _variant_heavy := false
var _variant_len := 0.4

## Tests: force every swing to this variant (-1 = choose as usual).
var force_variant := -1


func setup(skeleton: Skeleton3D, anim: AnimationPlayer, model: Node3D) -> bool:
	_model = model
	_anim = anim
	for n in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "thigh_l", "calf_l", "foot_l",
			"thigh_r", "calf_r", "foot_r"]:
		var i := skeleton.find_bone(n)
		if i < 0 and n == "Head":
			i = skeleton.find_bone("head")
		if i < 0:
			return false
		_b[n] = i
	for side in ["l", "r"]:
		var arm: Array = []
		for n in ["upperarm_", "lowerarm_", "hand_"]:
			var b := skeleton.find_bone(n + side)
			if b < 0:
				return false
			arm.append(b)
		_arms[side] = arm
	if model.has_signal(&"anim_started"):
		model.connect(&"anim_started", _on_anim_started)
	return true


## A blow lands. `push` = the way it pushes (world, flat), `strength` about 0.3-2,
## `kind` &"block" (on the guard) or &"flesh" (a clean hit).
func react(push: Vector3, strength: float, kind: StringName) -> void:
	var fwd := _model.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()  # character's own right
	push.y = 0.0
	var dir := push.normalized() if push.length() > 0.001 else -fwd
	var back := -dir.dot(fwd)  # 1 = pushed straight back
	var side := dir.dot(right)  # + = pushed toward the character's right
	var s := clampf(strength, 0.0, 2.2)
	if kind == &"block":
		# The guard takes it: the arm drives back, the body rocks back behind it.
		_kick_v(&"_arm", BLOCK_KICK[0] * s, ARM_SPRING)
		_kick_a(&"_pitch", BLOCK_KICK[1] * s * maxf(back, 0.3), LEAN_SPRING)
		_kick_a(&"_roll", BLOCK_KICK[1] * 0.4 * s * side, LEAN_SPRING)
		_kick_a(&"_twist", BLOCK_KICK[1] * 0.8 * s, LEAN_SPRING)  # the shield shoulder is knocked back
		_kick_a(&"_head", BLOCK_KICK[2] * s, HEAD_SPRING)
		_kick_v(&"_sink", BLOCK_KICK[3] * s, SINK_SPRING)
	else:
		_last_force = Vector2(back, side) * minf(s, 1.25)
		_since_flesh = 0.0
		_kick_a(&"_pitch", FLESH_KICK[0] * s * back, LEAN_SPRING)
		_kick_a(&"_roll", FLESH_KICK[0] * s * side, LEAN_SPRING)
		# A blow from one side turns the body away from it (and a straight one, a little either way).
		var turn := side if absf(side) > 0.2 else (0.35 if randf() < 0.5 else -0.35)
		_kick_a(&"_twist", FLESH_KICK[1] * s * turn, LEAN_SPRING)
		_kick_a(&"_head", FLESH_KICK[2] * s * back, HEAD_SPRING)
		_kick_a(&"_head_side", FLESH_KICK[2] * 0.8 * s * side, HEAD_SPRING)
		_kick_v(&"_sink", FLESH_KICK[3] * s, SINK_SPRING)
		_kick_a(&"_lag", FLESH_KICK[4] * s * back, LAG_SPRING)


## Kick a spring so it peaks near `peak` (spring units): the impulse that does it.
## A non-flashing warning on humanoids, shared with the existing audio cue.
func telegraph() -> void:
	_tell = 0.19


func _kick_v(field: StringName, peak: float, spring: Vector2) -> void:
	var v: Vector2 = get(field)
	v.y += peak * spring.x / _peak_factor(spring.y)
	set(field, v)


func _kick_a(field: StringName, peak_deg: float, spring: Vector2) -> void:
	_kick_v(field, deg_to_rad(peak_deg), spring)


## How far an impulse carries an under-damped spring, as a share of v0 / stiffness.
static func _peak_factor(zeta: float) -> float:
	var r := sqrt(maxf(1.0 - zeta * zeta, 0.0001))
	return exp(-zeta / r * atan2(r, zeta))


static func _step_spring(s: Vector2, spring: Vector2, delta: float, target := 0.0) -> Vector2:
	# Semi-implicit Euler in small steps: stable at any frame rate.
	var steps := maxi(1, ceili(delta / 0.005))
	var h := delta / float(steps)
	for i in steps:
		var acc := -spring.x * spring.x * (s.x - target) - 2.0 * spring.y * spring.x * s.y
		s.y += acc * h
		s.x += s.y * h
	return s


func _on_anim_started(anim_name: StringName) -> void:
	if not _model.get(&"combat_life"):
		return
	var n := String(anim_name)
	if n.ends_with("_Rec"):
		return  # the follow-through of the same swing: keep its variant
	if SWING_HIT.has(anim_name) or HEAVY.has(anim_name):
		var serial: int = _model.call(&"anim_serial")
		var next := (_variant + 1 + (absi(hash(serial)) % 2)) % 3
		_variant = force_variant if force_variant >= 0 else next
		_variant_clip = anim_name
		_variant_t = 0.0
		_variant_len = _anim.get_animation(anim_name).length if _anim.has_animation(anim_name) else 0.6
		_variant_hit = SWING_HIT.get(anim_name, _variant_len * 0.4)
		_variant_heavy = HEAVY.has(anim_name)
	else:
		_variant_t = 99.0


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or _anim == null:
		return
	delta = minf(delta, 0.1)
	var life: bool = _model.get(&"combat_life")
	var clip := _anim.current_animation

	# --- Springs settle (a frozen animation, hit-stop, holds them too) ---
	var dt := delta if _anim.speed_scale != 0.0 or _anim.current_animation == &"" else delta * 0.25
	_pitch = _step_spring(_pitch, LEAN_SPRING, dt)
	_roll = _step_spring(_roll, LEAN_SPRING, dt)
	_twist = _step_spring(_twist, LEAN_SPRING, dt)
	_head = _step_spring(_head, HEAD_SPRING, dt)
	_head_side = _step_spring(_head_side, HEAD_SPRING, dt)
	_arm = _step_spring(_arm, ARM_SPRING, dt)
	_sink = _step_spring(_sink, SINK_SPRING, dt)
	_lag = _step_spring(_lag, LAG_SPRING, dt)

	# Pose offsets this frame (all in the character's own terms).
	var pitch := _pitch.x        # + = chest back
	var side_lean := _roll.x     # + = toward the right
	var twist := _twist.x        # + = right shoulder forward
	var head := _head.x
	var head_side := _head_side.x
	var sink := _sink.x          # knees bend, feet stay planted
	var drop := 0.0              # whole body lower, feet NOT kept (airborne parts of a roll)
	var arm_back := _arm.x       # guarding hand toward the chest
	var arm_up := 0.0
	var arm_side := 0.0
	var lag := _lag.x
	var sword_raise := 0.0
	var thigh_tuck := 0.0
	var hip_shift := Vector2.ZERO  # x right, y forward (m)

	if life:
		# --- Guard walk ---
		var guarding := clip == CharacterModel.ANIM_BLOCK or clip == CharacterModel.ANIM_BLOCK_HIT
		_guard_w = move_toward(_guard_w, 1.0 if guarding else 0.0, delta / 0.18)
		var vel: Vector3 = _model.get(&"_step_velocity")
		var fwd := _model.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var v_fwd := vel.dot(fwd)
		var v_right := vel.dot(right)
		var accel := (vel - _last_vel) / maxf(delta, 0.001)
		_last_vel = vel
		if _guard_w > 0.0:
			var g := _guard_w
			var shield: bool = _model.get(&"guard_style") == &""
			sink += GUARD_CROUCH * g
			head += deg_to_rad(-GUARD_CHIN) * g
			pitch += deg_to_rad(-GUARD_HUNCH) * g
			if shield:
				arm_back += GUARD_PULL * g
				arm_up += GUARD_LIFT * g
			var steps: Object = _model.get(&"_steps")
			var w: float = steps.get(&"weight") if steps else 0.0
			if w > 0.01:
				var ph: float = steps.get(&"phase")
				# Two footfalls per cycle: the hips dip as each foot takes the weight...
				sink += STEP_BOB * w * g * (0.5 - 0.5 * cos(TAU * 2.0 * ph))
				# ... and shift over the planted foot.
				hip_shift.x += STEP_SWAY * w * g * sin(TAU * ph)
				# Lean into the way you go (back when backing off, into a side-step).
				pitch += deg_to_rad(-MOVE_LEAN) * clampf(v_fwd, -1.5, 1.5) * g
				side_lean += deg_to_rad(MOVE_LEAN * 0.8) * clampf(v_right, -1.5, 1.5) * g
				# The chest counters the hips a little with each step.
				twist += deg_to_rad(3.0) * w * g * sin(TAU * ph)
			# The shield is heavy: it lags behind when you start, stop or turn.
			var a_local := Vector3(accel.dot(right), 0.0, accel.dot(fwd)).limit_length(8.0)
			var target := -a_local * SHIELD_LAG / 8.0 * 3.0
			_shield_lag_v += ((target - _shield_lag) * LAG_SPRING.x * LAG_SPRING.x - _shield_lag_v * 2.0 * LAG_SPRING.y * LAG_SPRING.x) * delta
			_shield_lag += _shield_lag_v * delta
			arm_back += -_shield_lag.z * g
			arm_side += _shield_lag.x * g
		else:
			_shield_lag = Vector3.ZERO
			_shield_lag_v = Vector3.ZERO

		# --- Roll: low and tucked ---
		if clip == CharacterModel.ANIM_ROLL:
			var portion: float = _model.get(&"roll_anim_portion")
			var u := _anim.current_animation_position / maxf(_anim.current_animation_length * portion, 0.01)
			var tuck := smoothstep(0.02, 0.14, u) * (1.0 - smoothstep(0.55, 0.8, u))
			# a dive (dive.gd) plays its flight slowly and stretched out; it tucks in as the hands come down
			var flies := (_anim.speed_scale < 1.4 and _anim.speed_scale > 0.0) or (_dives > 0.5 and _anim.current_animation_position < 0.5)
			_dives = move_toward(_dives, 1.0 if flies else 0.0, delta / (0.02 if flies else 0.16))
			tuck *= 1.0 - _dives
			pitch += deg_to_rad(-ROLL_TUCK) * tuck
			head += deg_to_rad(-ROLL_CHIN) * tuck
			thigh_tuck += deg_to_rad(ROLL_KNEES) * tuck
			var meters := skeleton.global_basis.get_scale().x
			var to_skel := skeleton.global_basis.orthonormalized().inverse()
			var up_s := (to_skel * Vector3.UP).normalized()
			var hip_h := skeleton.get_bone_global_pose(_b["pelvis"]).origin.dot(up_s) * meters
			var cap := lerpf(1.3, ROLL_HIP_CAP, tuck)
			if hip_h > cap:
				drop += (hip_h - cap) * 0.9

		# --- Attack variants ---
		# The swing's own clock: the clip's position, carried on through its follow-through clip.
		if clip == _variant_clip:
			_variant_t = _anim.current_animation_position
		elif _variant_t < 50.0 and String(clip).ends_with("_Rec"):
			_variant_t = _variant_len + _anim.current_animation_position
		else:
			_variant_t = 99.0
		if _variant_t < 50.0:
			if _variant != 0:
				var t := _variant_t
				var h := _variant_hit
				var span := maxf(h, 0.12)
				# Wound up before the blow (-1), unwinding through it, carried past after (+1).
				var swing := clampf((t - h) / span, -1.0, 1.0)
				var env := smoothstep(0.0, minf(0.1, h * 0.6), t) * (1.0 - smoothstep(h + 0.2, h + 0.6, t))
				# Into the blow: leaning and knees peak at the hit.
				var into := env * exp(-pow((t - h) / (span * 1.2), 2.0))
				var k := 1.35 if _variant_heavy else 1.0
				var vs: Array = VARIANTS[_variant]
				twist += deg_to_rad(vs[0]) * swing * env * k
				pitch += deg_to_rad(-vs[1]) * (0.4 * env + 0.6 * into) * k
				side_lean += deg_to_rad(vs[2]) * env * k
				sink += vs[3] * into * k
				# The sword arm: higher or flatter before the blow, settling as it lands.
				sword_raise += deg_to_rad(vs[4]) * env * clampf(1.0 - (swing + 1.0) * 0.5, 0.0, 1.0) * k
				# The shield arm swings out for balance (wide) or tucks in (driving); not on
				# a two-handed grip, where that hand is on the handle.
				var style: StringName = _model.get(&"guard_style")
				if not WEAPON_GUARD.POSES.get(style, {}).has("off"):
					arm_side += vs[5] * env

	_since_flesh += dt
	if _tell > 0.0:
		_tell = maxf(0.0, _tell - dt)
		var gather := sin(PI * _tell / 0.19)
		if clip != CharacterModel.ANIM_DEATH:
			sink += 0.032 * gather
			pitch += deg_to_rad(4.0) * gather
			twist -= deg_to_rad(5.0) * gather
	if clip == CharacterModel.ANIM_DEATH and _since_flesh < 0.86:
		var fall := smoothstep(0.0, 0.22, _since_flesh) * (1.0 - smoothstep(0.32, 0.86, _since_flesh))
		pitch += deg_to_rad(11.0) * _last_force.x * fall
		side_lean += deg_to_rad(14.0) * _last_force.y * fall
		twist += deg_to_rad(9.0) * _last_force.y * fall
	if duel:
		pitch += duel.rotation.x
		side_lean += duel.rotation.y
		twist += duel.rotation.z
		sink += duel.dip
		hip_shift += duel.shift
		sword_raise += duel.raise
	var active := absf(pitch) + absf(side_lean) + absf(twist) + absf(head) + absf(head_side) \
			+ absf(sink) * 10.0 + absf(drop) * 10.0 + absf(arm_back) * 10.0 + absf(arm_up) * 10.0 \
			+ absf(arm_side) * 10.0 + absf(lag) + absf(sword_raise) + absf(thigh_tuck) + hip_shift.length() * 10.0
	if active < 0.002:
		return
	_apply(skeleton, pitch, side_lean, twist, head, head_side, sink, drop, arm_back, arm_up, arm_side, lag,
			sword_raise, thigh_tuck, hip_shift)


func _apply(skeleton: Skeleton3D, pitch: float, side_lean: float, twist: float, head: float, head_side: float,
		sink: float, drop: float, arm_back: float, arm_up: float, arm_side: float, lag: float,
		sword_raise: float, thigh_tuck: float, hip_shift: Vector2) -> void:
	var meters := skeleton.global_basis.get_scale().x
	var to_skel := skeleton.global_basis.orthonormalized().inverse()
	var up := (to_skel * Vector3.UP).normalized()
	var forward := to_skel * _model.global_basis.z
	forward = (forward - up * forward.dot(up)).normalized()
	var right := forward.cross(up).normalized()
	var shoulders := skeleton.get_bone_global_pose(_arms["r"][0]).origin - skeleton.get_bone_global_pose(_arms["l"][0]).origin
	if shoulders.dot(right) < 0.0:
		right = -right
		forward = up.cross(right).normalized()

	# Where the guarding hands are before the body moves, relative to the chest:
	# they ride along with the torso, then the arm offsets are added.
	var style: StringName = _model.get(&"guard_style")
	var guard_sides: Array = ["l"] if style == &"" else ["r"]
	if style != &"" and WEAPON_GUARD.POSES.get(style, {}).has("off"):
		guard_sides.append("l")

	# 1. Hips: knees give (feet kept planted), the whole body lower (roll), shift over a foot.
	var ankles := [skeleton.get_bone_global_pose(_b["foot_l"]).origin, skeleton.get_bone_global_pose(_b["foot_r"]).origin]
	var pelvis := skeleton.get_bone_global_pose(_b["pelvis"])
	pelvis.origin += (-up * (sink + drop) + right * hip_shift.x + forward * hip_shift.y) / meters
	skeleton.set_bone_global_pose(_b["pelvis"], pelvis)
	if absf(sink) > 0.0005 or hip_shift.length() > 0.0005:
		for i in 2:
			var leg := [_b["thigh_l"], _b["calf_l"], _b["foot_l"]] if i == 0 else [_b["thigh_r"], _b["calf_r"], _b["foot_r"]]
			# The roll's own drop goes with the body (it's in the air); only the knee bend keeps the feet.
			_place_foot(skeleton, leg, ankles[i] - up * drop / meters, right)
	if absf(thigh_tuck) > 0.0005:
		_rotate_bone(skeleton, _b["thigh_l"], right, thigh_tuck)
		_rotate_bone(skeleton, _b["thigh_r"], right, thigh_tuck)

	# 2. Torso: spread over the three spine bones, so the back bends rather than kinks.
	for bone in [_b["spine_01"], _b["spine_02"], _b["spine_03"]]:
		_rotate_bone(skeleton, bone, right, pitch / 3.0)
		_rotate_bone(skeleton, bone, forward, side_lean / 3.0)
		_rotate_bone(skeleton, bone, up, twist / 3.0)

	# 3. Head and neck: the head follows the chest, plus its own whip.
	_rotate_bone(skeleton, _b["neck_01"], right, head * 0.4)
	_rotate_bone(skeleton, _b["Head"], right, head * 0.6)
	_rotate_bone(skeleton, _b["Head"], forward, head_side)

	# 4. Arms lag behind a lurch of the torso (inertia), the sword arm raised or flattened.
	if absf(lag) > 0.0005:
		_rotate_bone(skeleton, _arms["l"][0], right, lag)
		_rotate_bone(skeleton, _arms["r"][0], right, lag)
	if absf(sword_raise) > 0.0005:
		# Lift the elbow out and up (about the forward axis): a higher or flatter arc.
		_rotate_bone(skeleton, _arms["r"][0], forward, -sword_raise)

	# 5. The guard: driven back toward the chest (a blow, the shield held close, its lag),
	# lifted, or swung out; the hand keeps its angle so the shield face stays square.
	if absf(arm_back) > 0.0005 or absf(arm_up) > 0.0005 or absf(arm_side) > 0.0005:
		var sides := guard_sides
		if absf(arm_back) < 0.0005 and absf(arm_up) < 0.0005:
			sides = ["l"]  # a swing's balance arm only
		for side in sides:
			var arm: Array = _arms[side]
			var shoulder := skeleton.get_bone_global_pose(arm[0]).origin
			var elbow := skeleton.get_bone_global_pose(arm[1]).origin
			var hand := skeleton.get_bone_global_pose(arm[2])
			var outward := -right if side == "l" else right
			var target := hand.origin + (-forward * arm_back + up * arm_up + outward * arm_side) / meters
			# The elbow bends down and out, as an arm braced behind a shield does.
			var pole := elbow - (shoulder + hand.origin) * 0.5 + (outward - up) * 0.05 / meters
			_reach(skeleton, arm, target, pole)
			var moved := skeleton.get_bone_global_pose(arm[2])
			# The blow tips the shield (or the braced weapon) back on the arm.
			moved.basis = Basis(right, deg_to_rad(SHIELD_TIP) * maxf(_arm.x, -0.05)) * hand.basis
			skeleton.set_bone_global_pose(arm[2], moved)


## Two-bone leg IK: put the ankle on `target` (skeleton space), keeping the sole's angle.
func _place_foot(skeleton: Skeleton3D, leg: Array, target: Vector3, right: Vector3) -> void:
	var thigh := skeleton.get_bone_global_pose(leg[0])
	var calf := skeleton.get_bone_global_pose(leg[1])
	var foot := skeleton.get_bone_global_pose(leg[2])
	var hip := thigh.origin
	var knee := calf.origin
	var ankle := foot.origin
	var a := hip.distance_to(knee)
	var b := knee.distance_to(ankle)
	if a < 0.0001 or b < 0.0001:
		return
	var reach := clampf(hip.distance_to(target), absf(a - b) + 0.0001, (a + b) * 0.999)
	var now := hip.distance_to(ankle)
	var bend_now := acos(clampf((a * a + b * b - now * now) / (2.0 * a * b), -1.0, 1.0))
	var bend_want := acos(clampf((a * a + b * b - reach * reach) / (2.0 * a * b), -1.0, 1.0))
	var hinge := (knee - hip).cross(ankle - knee)
	hinge = right if hinge.length() < 0.0001 else hinge.normalized()
	var turn := bend_want - bend_now
	var shin := ankle - knee
	var try_a := knee + Basis(hinge, turn) * shin
	var try_b := knee + Basis(hinge, -turn) * shin
	var use := turn if absf(hip.distance_to(try_a) - reach) < absf(hip.distance_to(try_b) - reach) else -turn
	calf.basis = Basis(hinge, use) * calf.basis
	skeleton.set_bone_global_pose(leg[1], calf)
	var new_ankle := knee + Basis(hinge, use) * shin
	var from := (new_ankle - hip).normalized()
	var to := (target - hip).normalized()
	if from.cross(to).length() > 0.00001:
		thigh.basis = Basis(Quaternion(from, to)) * thigh.basis
		skeleton.set_bone_global_pose(leg[0], thigh)
	var sole := foot.basis
	foot = skeleton.get_bone_global_pose(leg[2])
	foot.basis = sole
	skeleton.set_bone_global_pose(leg[2], foot)


## Two-bone arm reach: bend the elbow toward `pole` so the hand lands on `target`.
func _reach(skeleton: Skeleton3D, arm: Array, target: Vector3, pole: Vector3) -> void:
	var s := skeleton.get_bone_global_pose(arm[0]).origin
	var e := skeleton.get_bone_global_pose(arm[1]).origin
	var h := skeleton.get_bone_global_pose(arm[2]).origin
	var a := s.distance_to(e)
	var b := e.distance_to(h)
	var to := target - s
	var d := clampf(to.length(), absf(a - b) + 0.01, a + b - 0.01)
	var u := to.normalized()
	var cos_s := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var n := pole - u * pole.dot(u)
	n = n.normalized() if n.length() > 0.001 else Vector3.UP
	var elbow := s + u * a * cos_s + n * a * sqrt(1.0 - cos_s * cos_s)
	_aim(skeleton, arm[0], e - s, elbow - s)
	e = skeleton.get_bone_global_pose(arm[1]).origin
	h = skeleton.get_bone_global_pose(arm[2]).origin
	_aim(skeleton, arm[1], h - e, s + u * d - e)


func _aim(skeleton: Skeleton3D, bone: int, from: Vector3, to: Vector3) -> void:
	if from.length() < 0.0001 or to.length() < 0.0001:
		return
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(Quaternion(from.normalized(), to.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


func _rotate_bone(skeleton: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if absf(angle) < 0.0001:
		return
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
