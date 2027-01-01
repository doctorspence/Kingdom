class_name CharacterModel
extends Node3D
## The visible body of a character (player or enemy): turns to face where it
## goes, plays animations, holds weapons, and shows effect tints.
##
## Game logic never touches the model's insides, only these functions. When a
## detailed character replaces the mannequin, only this part changes.

## Extra animation libraries on the same skeleton, merged in at start.
const EXTRA_LIBRARIES := {
	&"ual2": "res://assets/characters/mannequin/UAL2_Standard.glb",
}
## An animation just started (or restarted) here, on this machine's copy of the
## character. Sounds listen to this, so every player hears every character.
signal anim_started(anim_name: StringName)
## A foot came down in the recorded stride ("l" or "r"). Footstep sounds listen to this.
signal foot_landed(side: String)

## Makes this character's footsteps, swings and voice (see CharacterAudio).
var audio: CharacterAudio

## Animations that should loop but don't in the source files.
const FORCE_LOOP := [&"Sword_Idle"]

const ANIM_IDLE := &"Idle"
const ANIM_WALK := &"Walk"
const ANIM_RUN := &"Jog_Fwd"
const ANIM_SPRINT := &"Sprint"
## The recorded stride (real_gait): an ordinary person's jog, run and sprint, fitted to this skeleton
## by tools/gait. While a foot is down it moves back exactly as fast as the ground, and all three
## start as the left foot lands, so one takes over from another in mid step.
const GAIT := {&"gait/Jog": 3.2, &"gait/Run": 6.3, &"gait/Sprint": 8.6}
const GAIT_LIBRARY := "res://assets/characters/mannequin/gait.res"
## Jog below this ground speed (m/s), run above it; it changes over a little later than that both ways.
const GAIT_RUN_FROM := 4.5
const GAIT_KEEP := 0.35
## Further from the camera than this nobody sees it (m): FootLock and CounterTwist rest.
const FEET_SEEN := 30.0
const ANIM_JUMP_START := &"Jump_Start"
const ANIM_FALL := &"Jump"
const ANIM_LAND := &"Jump_Land"
const ANIM_ROLL := &"Roll"
const ANIM_DEATH := &"Death01"
const ANIM_HIT := &"Hit_Chest"
const ANIM_STAGGER := &"ual2/Hit_Knockback"
const ANIM_BLOCK := &"ual2/Idle_Shield"
const ANIM_BLOCK_HIT := &"ual2/Sword_Block"  # a blow landing on the guard
const ANIM_GUARD_BREAK := &"ual2/Idle_Shield_Break"
const ANIM_DRINK := &"ual2/Consume"
## Shield Bash: the guard pose held still; GuardShove (guard_shove.gd) drives the shove.
const ANIM_SHOVE := &"cut/Guard_Shove"

static var _library_cache := {}

## Ground speed (m/s) at which each looping animation plays at its normal rate.
## Walk is measured (tests/stride_check.gd): its feet are down most of the cycle.
## The jog and sprint clips only touch the floor ~25% of the time with short leg
## swings, so matching just the planted foot (5.9 / 9 m/s) left ~2.4 m glides
## between footfalls (looked like sliding). These are lower, so the legs cycle
## faster: ~185 steps/min running at 5.8 m/s, ~215 sprinting at 8 (2026-11-28).
## Now set for the locomotion targets (2026-12-06): Jog_Fwd (0.93 s a cycle) plays
## 1.24x at 6.3 m/s = 160 steps/min; Sprint (0.67 s) 1.03x at 8.6 m/s = 185.
## The walk's rate comes from PlayerTuning (walk_speed / walk_stride): ~141 a minute.
@export var walk_anim_speed := 0.95
## Walking steps are this much longer than the clip's (StrideScale), so the walk
## plays slower for the same ground speed. 1 = the clip as it is (enemies); the
## player sets its own (PlayerTuning.walk_stride).
@export_range(1.0, 2.0) var walk_stride_mult := 1.0
## How relaxed the walk looks (0 = as animated, 1 = upright, unhurried stroll with
## weight rolling foot to foot). The player sets its own (PlayerTuning.walk_relax).
@export_range(0.0, 1.0) var walk_relax := 0.0
## The relaxed walk (thighs lead, knees bend less) covers this much more ground per
## cycle than walk_anim_speed * walk_stride_mult (measured, tests/stride_scale_check.gd).
const RELAXED_STRIDE_GAIN := 1.06
## Run with the recorded stride (GAIT) instead of the library's jog and sprint. The player sets it
## (PlayerTuning.real_gait).
@export var real_gait := false
## Planted feet stay where they came down, and feet follow slopes and stairs (FootLock). The player
## sets it (PlayerTuning.foot_lock).
@export var foot_lock := false
## More layers of the movement and combat upgrades, each with its own switch (player.gd sets them from
## PlayerTuning): BodyMotion's lean, the longer steps of RunStride, Inertia and KineticChain.
@export var turn_lean := false
@export var run_stride := false
@export var inertia := false
@export var kinetic_chain := false
## Belt ends, pouches and stowed weapons swing (LooseGear). Set before the clothes go on.
@export var loose_gear := false
## The knees take a landing (BodyMotion), instead of only the short clip.
@export var soft_landing := false
## The hips turn against the shoulders with every step (CounterTwist). The player sets it (PlayerTuning.counter_twist).
@export var counter_twist := false
@export var run_anim_speed := 5.05
@export var sprint_anim_speed := 8.33
## Legs cycle this much faster than the ground needs (1 = planted feet don't slide).
@export var leg_speed_mult := 1.0
## Share of the roll animation that plays during a roll (the rest is the get-up).
@export_range(0.3, 1.0) var roll_anim_portion := 0.8
## Recolor the whole body (alpha 0 = keep the model's own colors).
@export var body_tint := Color(0, 0, 0, 0)
## Idle animation (enemies can use a different one).
@export var idle_anim := ANIM_IDLE
## Sidesteps: the hips and legs turn up to this far toward the way you step while
## the chest keeps facing forward (degrees; 0 = off). See LegTwist.
@export_range(0.0, 90.0) var leg_twist_max := 75.0
## How quickly the legs swing to a new stepping direction (higher = quicker).
@export var leg_twist_sharpness := 10.0

## Moving while in a standing pose (fighting stance, guard up): the feet step
## instead of gliding. See StanceSteps. Side-steps travel this far per cycle (meters) ...
@export var side_step_stride := 0.6
## ... forward and back steps this far ...
@export var shuffle_stride := 0.9
## ... and no more than this many cycles a second (faster = longer steps instead).
@export var max_step_rate := 2.0

## How the guard is held with the weapon itself ("one_hand", "two_hand", "staff"...,
## see weapon_guard.gd). "" = the guard animation as it is (a shield takes the blow).
var guard_style := &""

## Both hands stay on the weapon all the time (WeaponData.both_hands_always, see two_hand_hold.gd).
## Set before attach_to_hand().
var both_hands := false
## Where on the handle (WeaponData.hands_choke and hands_apart).
var hands_choke := 0.08
var hands_apart := 0.2
var _two_hand_hold: SkeletonModifier3D
const TWO_HAND_HOLD := preload("res://game/characters/two_hand_hold.gd")

## Shooting a bow and thrusting a spear (aim_hold.gd).
const AIM_HOLD := preload("res://game/characters/aim_hold.gd")
var _aim_hold: SkeletonModifier3D

const WEAPON_GUARD := preload("res://game/characters/weapon_guard.gd")
var _weapon_guard: SkeletonModifier3D
## Runs over every arm pose above: no bent wrists, no weapon through the body (straight_wrist.gd).
const STRAIGHT_WRIST := preload("res://game/characters/straight_wrist.gd")
var _wrists: SkeletonModifier3D
const GUARD_SHOVE := preload("res://game/characters/guard_shove.gd")
const COMBAT_BODY := preload("res://game/characters/combat_body.gd")

## The combat body's guard walk, low roll and attack variants (combat_body.gd).
## On for the player; reactions (react()) work for everyone.
var combat_life := false
var _combat_body: SkeletonModifier3D


## A blow lands: the body gives with it (combat_body.gd). `push` = the way it pushes
## (world), `strength` about 0.3-2, `kind` &"block" (on the guard) or &"flesh".
func react(push: Vector3, strength: float, kind: StringName) -> void:
	if _combat_body:
		_combat_body.call(&"react", push, strength, kind)


## The number of the animation now playing, the same on every screen (the owner's
## play_count, or the count a copy last mirrored).
func anim_serial() -> int:
	return _mirrored_count if _mirrored_count >= 0 else play_count

## Standing poses the feet can step from.
const STANCE_POSES: Array[StringName] = [ANIM_IDLE, &"Sword_Idle", ANIM_BLOCK]

var _twist: LegTwist
var _stride: StrideScale
var _steps: StanceSteps
var _counter: CounterTwist
var _feet: FootLock
var _inertia: Inertia
var _run_stride: RunStride
var _motion: BodyMotion
var _kinetic: KineticChain
var _timing: SwingTiming
var _loose: LooseGear
var _last_pos := Vector3.ZERO
var _step_velocity := Vector3.ZERO

var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _meshes: Array[MeshInstance3D] = []
var _current: StringName
var blend_scale := 1.0
var _overlay: StandardMaterial3D
var _overlay_kind := ""


func _ready() -> void:
	var players := find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		push_error("CharacterModel: the model has no AnimationPlayer.")
		return
	_anim = players[0]
	_skeleton = find_children("*", "Skeleton3D", true, false)[0]
	for m in find_children("*", "MeshInstance3D", true, false):
		_meshes.append(m)
	_merge_extra_libraries()
	# first of all: the clip itself, without a jump when it changes
	_inertia = Inertia.new()
	_inertia.name = "Inertia"
	if _inertia.setup(_skeleton):
		_skeleton.add_child(_inertia)
	else:
		_inertia.free()
		_inertia = null
	_timing = SwingTiming.new()
	_timing.name = "SwingTiming"
	if _timing.setup(_skeleton, _anim):
		_skeleton.add_child(_timing)
	else:
		_timing.free()
		_timing = null
	var twist := LegTwist.new()
	twist.name = "LegTwist"
	if leg_twist_max > 0.0 and twist.setup(_skeleton):
		_skeleton.add_child(twist)
		_twist = twist
	else:
		twist.free()
	var stride := StrideScale.new()
	stride.name = "StrideScale"
	if stride.setup(_skeleton, _anim.get_animation(ANIM_WALK) if _anim.has_animation(ANIM_WALK) else null, self):
		_skeleton.add_child(stride)
		_stride = stride
	else:
		stride.free()
	_run_stride = RunStride.new()
	_run_stride.name = "RunStride"
	if _run_stride.setup(_skeleton, _anim):
		_skeleton.add_child(_run_stride)
	else:
		_run_stride.free()
		_run_stride = null
	var steps := StanceSteps.new()
	steps.name = "StanceSteps"
	if steps.setup(_skeleton):
		_skeleton.add_child(steps)
		_steps = steps
	else:
		steps.free()
	# after the layers that move the legs, before those that place arms and weapons
	_counter = CounterTwist.new()
	_counter.name = "CounterTwist"
	if _counter.setup(_skeleton):
		_skeleton.add_child(_counter)
	else:
		_counter.free()
		_counter = null
	_draw = DrawReach.new()
	_draw.name = "DrawReach"
	if _draw.setup(_skeleton, self):
		_skeleton.add_child(_draw)
	else:
		_draw.free()
		_draw = null
	var chop := OverheadChop.new()
	chop.name = "OverheadChop"
	if chop.setup(_skeleton, _anim, self):
		_skeleton.add_child(chop)
	else:
		chop.free()
	var guard: SkeletonModifier3D = WEAPON_GUARD.new()
	guard.name = "WeaponGuard"
	if guard.setup(_skeleton, _anim, self, ANIM_BLOCK, ANIM_BLOCK_HIT):
		_skeleton.add_child(guard)
		_weapon_guard = guard
	else:
		guard.free()
	# after the guard, which it pushes forward
	var shove: SkeletonModifier3D = GUARD_SHOVE.new()
	shove.name = "GuardShove"
	if shove.setup(_skeleton, _anim, self):
		_skeleton.add_child(shove)
	else:
		shove.free()
	# after the guard and the shove (it moves the guard further), before the grip
	var body: SkeletonModifier3D = COMBAT_BODY.new()
	body.name = "CombatBody"
	if body.setup(_skeleton, _anim, self):
		_skeleton.add_child(body)
		_combat_body = body
	else:
		body.free()
	# the swing travels from the feet up, before both hands are put back on a long weapon
	_kinetic = KineticChain.new()
	_kinetic.name = "KineticChain"
	if _kinetic.setup(_skeleton, _anim):
		_skeleton.add_child(_kinetic)
		if _timing:
			_timing.chain = _kinetic
	else:
		_kinetic.free()
		_kinetic = null
	var aim: SkeletonModifier3D = AIM_HOLD.new()
	aim.name = "AimHold"
	if aim.setup_aim(_skeleton, _anim, self):
		_skeleton.add_child(aim)
		_aim_hold = aim
		if not anim_started.is_connected(_bow_to_its_hand):
			anim_started.connect(_bow_to_its_hand)
	else:
		aim.free()
	# a long weapon kept in both hands, over every arm pose above
	var both: SkeletonModifier3D = TWO_HAND_HOLD.new()
	both.name = "TwoHandHold"
	if both.setup_hold(_skeleton, self):
		_skeleton.add_child(both)
		_two_hand_hold = both
	else:
		both.free()
	# on a ladder the hands and feet go on the rungs (ladder_climb.gd), over the guard and combat poses
	var ladder_mod := LadderClimb.new()
	ladder_mod.name = "LadderClimb"
	if ladder_mod.setup(_skeleton):
		_skeleton.add_child(ladder_mod)
		_ladder_climb = ladder_mod
	else:
		ladder_mod.free()
	# the whole body tips into a turn, gathers for a jump and gives on landing
	_motion = BodyMotion.new()
	_motion.name = "BodyMotion"
	if _motion.setup(_skeleton):
		_skeleton.add_child(_motion)
	else:
		_motion.free()
		_motion = null
	# after everything that moves the legs or the hips
	_feet = FootLock.new()
	_feet.name = "FootLock"
	if _feet.setup(_skeleton):
		_skeleton.add_child(_feet)
	else:
		_feet.free()
		_feet = null
	# over all of those: the wrists straight, the weapon clear of the body
	var wrists: SkeletonModifier3D = STRAIGHT_WRIST.new()
	wrists.name = "StraightWrist"
	if wrists.setup(_skeleton, self):
		_skeleton.add_child(wrists)
		_wrists = wrists
	else:
		wrists.free()
	# last, so the fingers close round the handle whatever the arms were moved to
	var grip := GripPose.new()
	grip.name = "GripPose"
	if grip.setup(_skeleton, self):
		_skeleton.add_child(grip)
		_grip_pose = grip
	else:
		grip.free()
	_loose = LooseGear.new()
	_loose.name = "LooseGear"
	if _loose.setup(_skeleton, self):
		_skeleton.add_child(_loose)
	else:
		_loose.free()
		_loose = null
	_last_pos = global_position
	for anim_name in FORCE_LOOP:
		if _anim.has_animation(anim_name):
			_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	if body_tint.a > 0.0:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(body_tint.r, body_tint.g, body_tint.b)
		mat.roughness = 0.85
		mat.metallic = 0.2
		for m in _meshes:
			m.material_override = mat
	_overlay = StandardMaterial3D.new()
	_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	audio = CharacterAudio.new()
	audio.name = "CharacterAudio"
	add_child(audio)
	play(idle_anim, 0.0)


## One more arm pose (a crossbow, a long axe): it goes before the wrists are straightened and the fingers close.
func add_hold(hold: SkeletonModifier3D) -> void:
	_skeleton.add_child(hold)
	if _wrists:
		_skeleton.move_child(hold, _wrists.get_index())


func _merge_extra_libraries() -> void:
	for lib_name: StringName in EXTRA_LIBRARIES:
		if _anim.has_animation_library(lib_name):
			continue
		if not _library_cache.has(lib_name):
			var scene: Node = (load(EXTRA_LIBRARIES[lib_name]) as PackedScene).instantiate()
			var source: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
			_library_cache[lib_name] = source.get_animation_library(&"")
			scene.free()
		_anim.add_animation_library(lib_name, _library_cache[lib_name])
	if _anim.has_animation(ANIM_RUN) and not _anim.has_animation_library(&"gait"):
		_anim.add_animation_library(&"gait", load(GAIT_LIBRARY))
	_add_cut_clips()


## Clips cut out of longer animations, played as "cut/<name>" like any other:
## name -> [source animation, from, to] (seconds).
const SURGE_POSE := preload("res://game/characters/surge_pose.gd")

const CUT_CLIPS := {
	# Jumping heavy attack: the overhead slam at the end of the heavy combo, down into a crouch.
	&"Jump_Slam": [&"ual2/Sword_Heavy_Combo", 2.2, 3.4],
	# Jumping light attack: a plain airborne pose; OverheadChop (overhead_chop.gd) swings
	# the sword arm through a straight overhead chop on top of it.
	&"Jump_Chop": [&"Jump", 0.4, 1.15],
	# Sprinting heavy attack: the heavy combo's middle, a spin round into a low lunging
	# sweep (a different move from the jump slams, which use its end).
	&"Sprint_Spin": [&"ual2/Sword_Heavy_Combo", 1.45, 2.4],
}


func _add_cut_clips() -> void:
	if _anim.has_animation_library(&"cut"):
		return
	if not _library_cache.has(&"cut"):
		var lib := AnimationLibrary.new()
		for clip_name: StringName in CUT_CLIPS:
			var spec: Array = CUT_CLIPS[clip_name]
			if not _anim.has_animation(spec[0]):
				return  # not a humanoid with the sword animations (a hound...)
			lib.add_animation(clip_name, _cut(_anim.get_animation(spec[0]), spec[1], spec[2]))
		# Shield Bash: the guard clip's first frame, held (see guard_shove.gd).
		if _anim.has_animation(ANIM_BLOCK):
			var shove := _cut(_anim.get_animation(ANIM_BLOCK), 0.0, 0.0)
			shove.length = GUARD_SHOVE.LENGTH
			lib.add_animation(&"Guard_Shove", shove)
		# Arcane Surge: a baked two-handed channel (see surge_pose.gd), so it mirrors like any clip.
		if _skeleton and _anim.has_animation(ANIM_IDLE):
			var surge := SURGE_POSE.build(_skeleton, _anim.get_animation(ANIM_IDLE))
			if surge:
				lib.add_animation(&"Arcane_Surge", surge)
		# A grounded base for the keyed high cut. Runtime arm IK is shared
		# with the airborne chop so the same clip plays on network proxies.
		if _anim.has_animation(&"Sword_Idle"):
			lib.add_animation(&"High_Cut", _cut(_anim.get_animation(&"Sword_Idle"), 0.0, 1.15))
		_library_cache[&"cut"] = lib
	_anim.add_animation_library(&"cut", _library_cache[&"cut"])


## A copy of part of `src` (from..to seconds), resampled at 30 fps and starting at 0.
static func _cut(src: Animation, from: float, to: float) -> Animation:
	var out := Animation.new()
	out.length = to - from
	var step := 1.0 / 30.0
	for i in src.get_track_count():
		var type := src.track_get_type(i)
		if type != Animation.TYPE_POSITION_3D and type != Animation.TYPE_ROTATION_3D and type != Animation.TYPE_SCALE_3D:
			continue
		var j := out.add_track(type)
		out.track_set_path(j, src.track_get_path(i))
		var t := from
		while true:
			var at := minf(t, to)
			match type:
				Animation.TYPE_POSITION_3D:
					out.position_track_insert_key(j, at - from, src.position_track_interpolate(i, at))
				Animation.TYPE_ROTATION_3D:
					out.rotation_track_insert_key(j, at - from, src.rotation_track_interpolate(i, at))
				Animation.TYPE_SCALE_3D:
					out.scale_track_insert_key(j, at - from, src.scale_track_interpolate(i, at))
			if at >= to:
				break
			t += step
	return out


# --- Facing -------------------------------------------------------------------

## Turn the body toward a world direction, at most `max_radians` this frame.
func turn_toward(direction: Vector3, max_radians: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	var target_yaw := atan2(flat.x, flat.z)
	var diff := wrapf(target_yaw - rotation.y, -PI, PI)
	rotation.y += clampf(diff, -max_radians, max_radians)


## Turn smoothly: quick at first, easing in as it lines up. Never slower than
## `min_degrees_per_sec`, so small corrections still finish.
func turn_smooth(direction: Vector3, sharpness: float, min_degrees_per_sec: float, delta: float) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() < 0.0001:
		return
	var diff := absf(wrapf(atan2(flat.x, flat.z) - rotation.y, -PI, PI))
	var step := maxf(diff * (1.0 - exp(-sharpness * delta)), deg_to_rad(min_degrees_per_sec) * delta)
	turn_toward(direction, step)


## Watch which way the body actually travels, and turn the legs that way when
## it's stepping sideways (works for players, other players' copies and enemies).
func _physics_process(delta: float) -> void:
	if _stride:
		var want := walk_stride_mult if _current == ANIM_WALK else 1.0
		_stride.amount = move_toward(_stride.amount, want, delta / 0.2 * maxf(walk_stride_mult - 1.0, 0.01))
		var relax := walk_relax if _current == ANIM_WALK else 0.0
		_stride.relax = move_toward(_stride.relax, relax, delta / 0.25)
	_watch_fall()
	if _twist == null or delta <= 0.0:
		return
	var moved := global_position - _last_pos
	_last_pos = global_position
	moved.y = 0.0
	var v := moved / delta
	if v.length() > 20.0:
		v = Vector3.ZERO  # a teleport or respawn, not a step
	_step_velocity = _step_velocity.lerp(v, 1.0 - exp(-12.0 * delta))
	if _motion:
		_motion.turn(v, delta)
	var target := 0.0
	var stepping := _current == ANIM_WALK or _current == ANIM_RUN or _current == &"gait/Jog" or _current == &"gait/Run"
	if stepping and _step_velocity.length() > 0.3:
		var fwd := forward()
		fwd.y = 0.0
		var angle := fwd.signed_angle_to(_step_velocity, Vector3.UP)
		if get_speed() < 0.0:
			angle = wrapf(angle + PI, -PI, PI)  # walking backwards: legs face away from travel
		var limit := deg_to_rad(leg_twist_max)
		target = clampf(angle, -limit, limit)
	_twist.yaw = lerp_angle(_twist.yaw, target, 1.0 - exp(-leg_twist_sharpness * delta))
	_update_stance_steps(delta)


## Moving while in a fighting stance or with guard up: step the feet.
func _update_stance_steps(delta: float) -> void:
	if _steps == null:
		return
	var speed := _step_velocity.length()
	var want := 0.0
	if (_current == idle_anim or STANCE_POSES.has(_current)) and speed > 0.2:
		want = clampf((speed - 0.2) / 0.3, 0.0, 1.0)
		var fwd := forward()
		fwd.y = 0.0
		fwd = fwd.normalized()
		var dir := _step_velocity / speed
		_steps.facing = fwd
		_steps.move_dir = dir
		var sideways := absf(dir.dot(fwd.cross(Vector3.UP)))
		var stride := lerpf(shuffle_stride, side_step_stride, sideways)
		_steps.stride = maxf(stride, speed / max_step_rate)
		# Feet must not cross: the wider each step, the wider the stance.
		_steps.widen = maxf(0.08, _steps.stride * 0.25 - 0.04)
		_steps.phase = fposmod(_steps.phase + speed * delta / _steps.stride, 1.0)
	# Fade in and out quickly, so starting and stopping don't snap.
	_steps.weight = move_toward(_steps.weight, want, delta / 0.15)


var _ladder_climb: LadderClimb


## Climb pose on a ladder: hands and feet on its rungs, `height` metres up it. `on` false
## lets go (the pose fades out). `rail_top` is the highest point of the rails (ladder space).
func ladder_pose(on: bool, ladder_xf := Transform3D.IDENTITY, height := 0.0, rail_top := 99.0, rung_gap := 0.35) -> void:
	if _ladder_climb == null:
		return
	_ladder_climb.climbing = on
	stow_for_climb(on)
	if on:
		_ladder_climb.ladder_xf = ladder_xf
		_ladder_climb.progress = height / rung_gap
		_ladder_climb.rail_top = rail_top
		_ladder_climb.rung_gap = rung_gap


func face_instantly(direction: Vector3) -> void:
	turn_toward(direction, TAU)


func forward() -> Vector3:
	return global_transform.basis.z.normalized()


# --- Animation ----------------------------------------------------------------

## Pick idle / walk / run / sprint from how fast the character is actually moving.
## `backward`: backpedalling in combat stance. Until real backward animations
## exist, the walk/jog plays in reverse.
func update_locomotion(ground_speed: float, sprinting: bool, walking: bool, backward := false) -> void:
	var dir_sign := -1.0 if backward else 1.0
	if ground_speed < 0.15:
		play(idle_anim, 0.2)
	elif real_gait and (sprinting or (not walking and ground_speed >= 2.3)):
		# The clip's speed follows the ground covered, so the legs always fit it.
		var clip := &"gait/Sprint"
		if not sprinting:
			var edge := GAIT_RUN_FROM + (GAIT_KEEP if _current == &"gait/Jog" else -GAIT_KEEP)
			clip = &"gait/Run" if ground_speed > edge else &"gait/Jog"
		play(clip, 0.2, dir_sign * maxf(ground_speed / GAIT[clip], 0.3))
	elif sprinting:
		play(ANIM_SPRINT, 0.2, clampf(ground_speed / (sprint_anim_speed * _step_share(ANIM_SPRINT, ground_speed)) * leg_speed_mult, 0.6, 2.0))
	elif walking or ground_speed < 2.3:
		play(ANIM_WALK, 0.2, dir_sign * clampf(ground_speed / (walk_anim_speed * walk_stride_mult * lerpf(1.0, RELAXED_STRIDE_GAIN, walk_relax)), 0.5, 3.4))
	else:
		play(ANIM_RUN, 0.2, dir_sign * clampf(ground_speed / (run_anim_speed * _step_share(ANIM_RUN, ground_speed)) * leg_speed_mult, 0.6, 2.0))


## How long the step is now, as a share of the clip's own (RunStride).
func _step_share(clip: StringName, speed: float) -> float:
	if not run_stride or _run_stride == null:
		return 1.0
	return _run_stride.amount if _run_stride._was == clip and _run_stride._w > 0.5 else RunStride.share(clip, speed)


func play_roll(duration: float) -> void:
	play(ANIM_ROLL, 0.06, anim_length(ANIM_ROLL) * roll_anim_portion / duration, true)


## A roll backwards (standing still and tapping roll): the roll played in reverse.
func play_roll_backward(duration: float) -> void:
	if _anim == null or not _anim.has_animation(ANIM_ROLL):
		return
	_current = ANIM_ROLL
	_anim.speed_scale = anim_length(ANIM_ROLL) * roll_anim_portion / duration
	_anim.play_backwards(ANIM_ROLL, 0.0 if _melts(ANIM_ROLL, ANIM_ROLL, _anim.speed_scale) else 0.06)
	play_count += 1
	anim_started.emit(ANIM_ROLL)


## How fast the jump clip plays.
const JUMP_SPEED := 1.6

func play_jump() -> void:
	play(ANIM_JUMP_START, 0.08, JUMP_SPEED, true)


func play_fall() -> void:
	play(ANIM_FALL, 0.25)


func play_land(hard: bool) -> void:
	play(ANIM_LAND, 0.08, 1.0 if hard else 2.2, true)


## The body of a killed enemy, falling or lying where the blow sent it (Ragdoll); null: the death clip does.
var ragdoll: Ragdoll

## Dead: fall as the blow sends him. False: this body can't (an animal, or too far away to see).
func fall_dead(push: Vector3, going: Vector3, struck: StringName, wait: float) -> bool:
	end_fall()
	ragdoll = Ragdoll.fall(self, push, going, struck, wait)
	return ragdoll != null


func end_fall() -> void:
	if is_instance_valid(ragdoll):
		ragdoll.end()
	ragdoll = null


func play_death() -> void:
	play(ANIM_DEATH, 0.15, 1.0, true)


## Fit an animation into `duration` seconds.
func play_fitted(anim_name: StringName, duration: float, blend := 0.08) -> void:
	play(anim_name, blend, anim_length(anim_name) / maxf(duration, 0.05), true)


func play(anim_name: StringName, blend := 0.15, speed := 1.0, restart := false) -> void:
	if _anim == null or not _anim.has_animation(anim_name):
		return
	_anim.speed_scale = speed
	if _current == anim_name:
		if restart:
			_melts(anim_name, anim_name, speed)
			_anim.seek(0.0, true)
			play_count += 1
			anim_started.emit(anim_name)
		return
	var stride := gait_phase()
	var step := step_phase()
	var before := _current
	_current = anim_name
	_anim.play(anim_name, 0.0 if blend > 0.0 and _melts(before, anim_name, speed) else blend * blend_scale)
	_join_loop(anim_name, stride, step)
	play_count += 1
	anim_started.emit(anim_name)


## Counts every animation start, so other players' screens can copy them.
var play_count := 0

## Where in a loop (0-1) this character starts its looping clips (walk, run, idle...),
## so a group that sets off together doesn't step in lockstep. Taken from the
## character's node name, so every machine picks the same one.
var loop_phase := -1.0


## Clips in the air, and clips that step: the left foot lands at about the same share of each (LANDS).
const IN_AIR: Array[StringName] = [ANIM_JUMP_START, ANIM_FALL]
const STEPPING: Array[StringName] = [ANIM_WALK, ANIM_RUN, ANIM_SPRINT]
const LANDS := 0.06


## From one clip to another without mixing them (Inertia): what the body was doing dies away on top of the
## new clip. False when that layer is off or he is too far away to see: then the two are mixed as before.
func _melts(before: StringName, to: StringName, speed: float) -> bool:
	if not inertia or _inertia == null or not _inertia.busy_near or before == &"":
		return false
	var quick := 0.0
	if _kinetic and _kinetic.swings.has(to):
		# all gone before the blow can land
		quick = clampf(float(_kinetic.starts.get(to, 0.15)) / maxf(absf(speed), 0.1) * 0.8, 0.05, 0.14)
	elif to == ANIM_ROLL or to == ANIM_JUMP_START or to == ANIM_LAND:
		quick = 0.10
	elif to == ANIM_BLOCK or to == ANIM_BLOCK_HIT:
		quick = 0.14
	elif not (STEPPING.has(to) or STANCE_POSES.has(to) or to == ANIM_FALL or GAIT.has(to) or String(to).begins_with("Crouch") or String(to).ends_with("_Rec")):
		quick = 0.12  # a flinch, a spell, a drink
	_inertia.begin(quick, IN_AIR.has(before) or before == ANIM_LAND)
	return true


## Where in the step he is (0-1), or -1 when he isn't stepping.
func step_phase() -> float:
	if _anim == null or not STEPPING.has(_current) or _anim.current_animation != _current:
		return -1.0
	return fposmod(_anim.current_animation_position / _anim.current_animation_length, 1.0)


## When each clip's blow can land and how heavy it is (KineticChain, Inertia).
func learn_swing(a: AttackData, clip := &"", heavy := false) -> void:
	if a == null or _kinetic == null or a.projectile_speed > 0.0:
		return
	var which := clip if clip != &"" else a.anim
	if _anim.has_animation(which):
		_kinetic.learn(a, which, heavy)
		_kinetic.starts[which] = a.hit_start


func swing_weight(mass: float, hard := 1.0) -> void:
	if _kinetic:
		_kinetic.mass = mass
		_kinetic.hard = hard


var _fall_top := -INF

## How far he falls, seen from the clips: so copies of other players land as deep as he does.
func _watch_fall() -> void:
	if IN_AIR.has(_current):
		_fall_top = maxf(_fall_top, global_position.y)
	elif _current != ANIM_LAND:
		_fall_top = -INF


## He gathers himself for a jump that comes in `seconds` / leaves the ground / does not jump after all.
func gather(seconds: float) -> void:
	if _motion:
		_motion.gather(seconds, _step_velocity.length() > 1.5)


func launch() -> void:
	if _motion:
		_motion.launch()


func gather_off() -> void:
	if _motion:
		_motion.cancel()


func _join_loop(anim_name: StringName, stride: float, step := -1.0) -> void:
	if step < 0.0 and soft_landing and _fall_top > -INF and STEPPING.has(anim_name) and _skeleton:
		# back on the ground: the lower foot takes the weight, and the run goes on from that step
		var low := func(b: String) -> float: return (_skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(b)).origin).y
		_anim.seek((LANDS + 0.03 + (0.0 if low.call("ball_l") <= low.call("ball_r") else 0.5)) * _anim.get_animation(anim_name).length, true)
	elif step >= 0.0 and STEPPING.has(anim_name):
		_anim.seek(step * _anim.get_animation(anim_name).length, true)
	elif stride >= 0.0 and GAIT.has(anim_name):  # from one running clip to another: keep the step
		_anim.seek(stride * _anim.get_animation(anim_name).length, true)
	else:
		_offset_loop(anim_name)
	_foot_phase = gait_phase()
	if anim_name == ANIM_LAND and soft_landing and _motion and _fall_top > -INF:
		_motion.land(maxf(0.0, _fall_top - global_position.y))


## Where in the recorded stride this character is (0-1, 0 = the left foot lands), or -1 when it isn't
## running on it. When each foot is down is in the clip: gait_down().
func gait_phase() -> float:
	if _anim == null or not GAIT.has(_current) or _anim.current_animation != _current:
		return -1.0
	return fposmod(_anim.current_animation_position / _anim.current_animation_length, 1.0)


## Left lands, left lifts, right lands, right lifts, as shares of the stride (empty = not running on it).
func gait_down() -> PackedFloat32Array:
	return _anim.get_animation(_current).get_meta(&"down") if _anim and GAIT.has(_current) else PackedFloat32Array()


var _foot_phase := -1.0

## Tell the sounds when a foot comes down.
func _watch_feet() -> void:
	var now := gait_phase()
	var before := _foot_phase
	_foot_phase = now
	if now < 0.0 or before < 0.0 or now == before:
		return
	var back := get_speed() < 0.0
	var from := now if back else before
	var to := before if back else now
	var down := gait_down()
	for i in [0, 2]:
		if fposmod(down[i] - from, 1.0) <= fposmod(to - from, 1.0) and not is_equal_approx(down[i], from):
			foot_landed.emit("l" if i == 0 else "r")


func _process(_delta: float) -> void:
	_watch_feet()
	var eye := get_viewport().get_camera_3d()
	var near := eye == null or eye.global_position.distance_squared_to(global_position) < FEET_SEEN * FEET_SEEN
	if _counter:
		_counter.on = counter_twist and near
		if _counter.on and _anim.current_animation == _current and _current != &"":
			_counter.clip = _current
			_counter.phase = _anim.current_animation_position / maxf(_anim.current_animation_length, 0.01)
			_counter.pace = _step_velocity.length()
			_counter.sideways = _twist.yaw if _twist else 0.0
	var climbs := _ladder_climb != null and _ladder_climb.weight > 0.01
	if _inertia:
		_inertia.active = inertia and near and not climbs
		_inertia.busy_near = near and not climbs
		if not _inertia.active:
			_inertia.reset()
	var both := _two_hand_hold != null and bool(_two_hand_hold.get(&"holding"))
	if _run_stride:
		_run_stride.active = run_stride and near
		_run_stride.on = true
		_run_stride.clip = _current
		_run_stride.pace = _step_velocity.length()
		_run_stride.free_left = _sheathed or not _hand_items.has("l") and not both
		_run_stride.free_right = _sheathed or not _hand_items.has("r")
	if _kinetic:
		_kinetic.active = kinetic_chain and near
		_kinetic.on = true
		if _timing:
			_timing.active = _kinetic.active
	if _motion:
		_motion.active = near
		_motion.lean_on = turn_lean
		_motion.clip = _current
		_motion.travel = _step_velocity
		_motion.facing = _twist.yaw if _twist else 0.0
		_motion.free_left = _sheathed or not _hand_items.has("l")
		_motion.free_right = _sheathed or not _hand_items.has("r")
		_motion.held_both = both
	if _feet:
		_feet.active = foot_lock and near
		_feet.plants = inertia or kinetic_chain
		if _feet.active:
			_feet.clip = _current
			_feet.travel = _step_velocity
			_feet.stepping = _steps != null and _steps.weight > 0.01
			_feet.climbing = _ladder_climb != null and _ladder_climb.weight > 0.01
			_feet.cycle = _anim.current_animation_length / maxf(absf(get_speed()), 0.2) if _anim.current_animation else 0.8


func _offset_loop(anim_name: StringName) -> void:
	var a := _anim.get_animation(anim_name)
	if a == null or a.loop_mode == Animation.LOOP_NONE or a.length <= 0.0:
		return
	if loop_phase < 0.0:
		# The character's body (enemy, player), not a wrapper such as "Visual".
		var body: Node = self
		while body.get_parent() and not body is CharacterBody3D:
			body = body.get_parent()
		if not body is CharacterBody3D:
			body = get_parent() if get_parent() else self
		# Names like Spawn_1 / Spawn_2 hash to neighbouring numbers: spread them over the loop.
		loop_phase = fposmod(float(hash(String(body.name))) * 0.6180339887, 1.0)
	_anim.seek(fmod(loop_phase, 1.0) * a.length, true)


func get_speed() -> float:
	return _anim.speed_scale if _anim else 1.0


## Copy what another machine's character is doing (used for remote players/enemies).
func mirror(anim_name: StringName, speed: float, count: int) -> void:
	if count != _mirrored_count:
		_mirrored_count = count
		if _anim and _anim.has_animation(anim_name):
			var stride := gait_phase()
			var step := step_phase()
			var before := _current
			_current = anim_name
			_anim.play(anim_name, 0.0 if _melts(before, anim_name, speed) else 0.1)
			_anim.seek(0.0, true)
			_join_loop(anim_name, stride, step)
			anim_started.emit(anim_name)
	if _anim:
		_anim.speed_scale = speed


var _mirrored_count := -1


func set_speed(speed: float) -> void:
	if _anim:
		_anim.speed_scale = speed


var _held_speed := NAN

## Freeze the animation in place (hit-stop), then resume at the same speed.
func hold(frozen: bool) -> void:
	if _anim == null:
		return
	if frozen and is_nan(_held_speed):
		_held_speed = _anim.speed_scale
		_anim.speed_scale = 0.0
	elif not frozen and not is_nan(_held_speed):
		_anim.speed_scale = _held_speed
		_held_speed = NAN


func seek(time: float) -> void:
	if _anim:
		_anim.seek(time, true)


func anim_length(anim_name: StringName) -> float:
	return _anim.get_animation(anim_name).length if _anim and _anim.has_animation(anim_name) else 1.0


func has_anim(anim_name: StringName) -> bool:
	return _anim != null and _anim.has_animation(anim_name)


func current_anim() -> StringName:
	return _current


## Seconds into the clip that is playing.
func anim_time() -> float:
	return _anim.current_animation_position if _anim and _anim.is_playing() else 0.0


# --- Weapons ------------------------------------------------------------------

var _held: Array[Node] = []
var _body_mesh_original: MeshInstance3D
var _female_mesh: MeshInstance3D

## Remove everything held in the hands.
func clear_hands() -> void:
	for h in _held:
		if is_instance_valid(h):
			h.queue_free()
	_held.clear()
	_bow_holder = null   # on its way out too: a new bow must not go into it
	_hand_holders.clear()
	_hand_items.clear()
	_stow_holders.clear()
	_sheathed = false


## Recolor the body (placeholder for real outfits).
func set_tint(color: Color) -> void:
	body_tint = color
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b)
	mat.roughness = 0.85
	mat.metallic = 0.2
	for m in _meshes:
		m.material_override = mat


## Swap between the broad (male) and slender (female) mannequin. Both share
## the same skeleton, so every animation works on both.
func set_body(slender: bool) -> void:
	if _body_mesh_original == null:
		for m in _meshes:
			if m.get_parent() == _skeleton:
				_body_mesh_original = m
				break
	if slender and _female_mesh == null:
		var scene: Node = (load("res://assets/characters/mannequin/Mannequin_F.glb") as PackedScene).instantiate()
		var src: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		_female_mesh = MeshInstance3D.new()
		_female_mesh.mesh = src.mesh
		_female_mesh.skin = src.skin
		scene.free()
		_skeleton.add_child(_female_mesh)
		_female_mesh.skeleton = NodePath("..")
		_meshes.append(_female_mesh)
		set_tint(body_tint)
	_body_slender = slender
	_fit_slender_head()
	_show_body()


var _body_slender := false


## The mannequin shows unless a full Outcast model (head, hands and all) is worn over it.
func _show_body() -> void:
	var covered := _outfit.has("head") or _outfit.has("body")
	if _female_mesh:
		_female_mesh.visible = _body_slender and not covered
	if _body_mesh_original:
		_body_mesh_original.visible = not _body_slender and not covered


const SHIELD_HOLD := preload("res://game/characters/shield_hold.gd")

## How an enemy takes a two-handed sword or a staff: both hands, where the player has them (WeaponData.hands_choke, hands_apart).
## Call it before the weapon goes in the hand.
func hold_for(weapon: PackedScene, other_hand_full: bool) -> void:
	var path := weapon.resource_path if weapon else ""
	var staff := "/Staves/" in path
	both_hands = not other_hand_full and (staff or "/TwoHandedSwords/" in path)
	if both_hands:
		hands_choke = 0.06 if staff else 0.0
		hands_apart = 0.34 if staff else 0.14


## Put a weapon (or shield) in a hand. Weapons are built with the grip at their
## origin and the blade pointing up (+Y). `side` is "r" or "l".
func attach_to_hand(item: Node3D, side: String) -> void:
	var holder := BoneAttachment3D.new()
	holder.bone_name = "hand_" + side
	_skeleton.add_child(holder)
	holder.add_child(item)
	_held.append(holder)
	_hand_holders[side] = holder
	_hand_items[side] = item
	if SHIELD_HOLD.is_shield(item):
		SHIELD_HOLD.fit(item)
	_place_in_hand(item)
	_bow_to_its_hand(_current)


## How far an axe is turned round its haft in the hand so the blade leads the swing (degrees,
## right hand; the left hand mirrors it). Measured from the sword swing clips: the head travels
## along item -Z with a little -X.
const AXE_EDGE_TURN := 105.0
const AXE_SCENES := ["BD_axe", "AxePlaceholder", "HandAxePlaceholder"]


func _is_axe(item: Node3D) -> bool:
	return String(item.name).begins_with("BD_axe") or item.name in AXE_SCENES or item.has_meta(&"axe")


## In the hand bone, fingers point along +Y and the knuckles along +Z, so a
## held blade points along +Z. Rotate the item's +Y onto +Z. The grip sits on
## the palm side at the base of the fingers (GripPose.GRIP), where the fingers
## close round it: +X is out of the left palm, -X out of the right.
func _place_in_hand(item: Node3D) -> void:
	var holder := item.get_parent() as BoneAttachment3D
	var mirror := -1.0 if holder and String(holder.bone_name).ends_with("_r") else 1.0
	item.position = Vector3(GripPose.GRIP.x * mirror, GripPose.GRIP.y, GripPose.GRIP.z)
	item.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	# Axes are built with the cutting edge toward +X, but the swing clips (made for swords) carry
	# the head along -Z in this frame, so the edge has to be turned round the haft to lead the swing.
	if _is_axe(item):
		item.basis = Basis(Vector3.RIGHT, deg_to_rad(90.0)) * Basis(Vector3.UP, deg_to_rad(AXE_EDGE_TURN) * -mirror)
	if both_hands and mirror < 0.0:
		item.position -= item.basis.y.normalized() * hands_choke
	item.set_meta(&"in_hand", item.transform)


# What straight_wrist.gd asks about the things in the hands ------------------------

## Where an item sits in the hand bone when the handle lies square across the palm. (Its transform is this, turned a little in the grip.)
func place_in_hand(item: Node3D) -> Transform3D:
	return item.get_meta(&"in_hand", item.transform)


## What a hand is holding right now (a bow counts for the hand it is in), or null.
func in_hand(side: String) -> Node3D:
	if not _sheathed or not _hand_items.has(side):
		var item: Variant = _hand_items.get("r" if side == "l" and bow_in_left() else side)
		if is_instance_valid(item):
			var at: Node = (item as Node3D).get_parent()
			if at == (_bow_holder if side == "l" and bow_in_left() else _hand_holders.get(side)):
				return item
	var carried: Variant = _carried.get(side)
	if is_instance_valid(carried) and (carried as Node3D).get_child_count() > 0:
		return (carried as Node3D).get_child(0) as Node3D
	return null


## Which way the elbows point from the shoulders while both hands swing one weapon (skeleton space), and how far that goes (w).
func elbows_in_swing() -> Dictionary:
	if both_hands and _two_hand_hold:
		return {"w": _two_hand_hold.elbows, "l": _two_hand_hold.elbow.l, "r": _two_hand_hold.elbow.r}
	return {"w": 0.0}


## x: how much the left hand is on the haft the right one holds (0 to 1); y: how far below the right hand (metres, negative = above).
func off_hand_on_haft() -> Vector2:
	if both_hands and _two_hand_hold:
		return _two_hand_hold.on_haft
	for hold in [_aim_hold, _weapon_guard]:
		if hold and hold.on_haft.x > 0.0:
			return hold.on_haft
	return Vector2.ZERO


## Holds a crossbow: the hands come to the stock, not the other way round.
func holds_stock() -> bool:
	return get(&"holds_crossbow") == true


func is_shield(item: Node3D) -> bool:
	var n := String(item.name).to_lower()
	return "shield" in n or "buckler" in n


func on_ladder() -> bool:
	return _ladder_climb != null and (_ladder_climb.climbing or _ladder_climb.weight > 0.01)


## How a handle lies in the palm (radians from square across it): the fingers close round it like that (grip_pose.gd).
func grip_tilt(side: String) -> float:
	return _wrists.tilt[side] if _wrists else 0.0


## Whether a hand is closed round something right now (GripPose reads this):
## a weapon or shield that is not stowed, or a carried item (a torch).
func is_gripping(side: String) -> bool:
	if _carried.has(side) and is_instance_valid(_carried[side]):
		return true
	# hands closed round the rungs on a ladder
	if _climb_stow:
		return true
	if side == "l" and both_hands and _two_hand_hold and _two_hand_hold.call(&"has_left"):
		return is_gripping("r")
	if bow_in_left():
		return side == "l" or (_aim_hold != null and _aim_hold.right_closed)
	if side == "l" and _aim_hold and _aim_hold.left_closed:
		return true
	# the second hand on the handle while guarding with a two-handed weapon
	if side == "l" and _current in [ANIM_BLOCK, ANIM_BLOCK_HIT, ANIM_SHOVE] and WEAPON_GUARD.POSES.get(guard_style, {}).has("off"):
		return is_gripping("r")
	if _sheathed or not _hand_items.has(side):
		return false
	var item := _hand_items[side] as Node3D
	return is_instance_valid(item) and item.get_parent() == _hand_holders.get(side)


var _bow_holder: BoneAttachment3D


## "bow" or "spear" when one is in the right hand's keeping and drawn, else "" (aim_hold.gd).
func aimed_weapon() -> StringName:
	if _sheathed or not is_instance_valid(_hand_items.get("r")):
		return &""
	var item: Node3D = _hand_items["r"]
	var called := String(item.name).to_lower()
	if "bow" in called and not "cross" in called:
		return &"bow"
	return &"spear" if "spear" in called else &""


func left_hand_free() -> bool:
	return not is_instance_valid(_hand_items.get("l")) and not is_instance_valid(_carried.get("l"))


func bow_item() -> Node3D:
	return _hand_items["r"] if bow_in_left() else null


func bow_in_left() -> bool:
	return is_instance_valid(_bow_holder) and is_instance_valid(_hand_items.get("r")) and (_hand_items["r"] as Node3D).get_parent() == _bow_holder


## A bow belongs in the left hand, so the right can draw it. Only for a blow with the bow itself (sword clips)
## and the guard (weapon_guard.gd) does the right hand take it.
func _bow_to_its_hand(clip: StringName) -> void:
	if aimed_weapon() != &"bow" or not left_hand_free():
		return
	var item := _hand_items["r"] as Node3D
	var said := String(clip)
	var right := clip in [ANIM_BLOCK, ANIM_BLOCK_HIT, ANIM_SHOVE] or ("Sword" in said and not said.ends_with("Idle"))
	if right:
		if item.get_parent() == _bow_holder:
			item.reparent(_hand_holders["r"], false)
			_place_in_hand(item)
		return
	if not is_instance_valid(_bow_holder):
		_bow_holder = BoneAttachment3D.new()
		_bow_holder.bone_name = "hand_l"
		_skeleton.add_child(_bow_holder)
		_held.append(_bow_holder)
	if item.get_parent() != _bow_holder:
		item.reparent(_bow_holder, false)
	# upright along the fist, the string toward the archer
	item.position = GripPose.GRIP
	item.basis = Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
	item.set_meta(&"in_hand", item.transform)


var _carried := {}  # side -> BoneAttachment3D holding a carried item

## Carry something light in a hand besides the weapons (a watcher's torch), held
## like a weapon grip. null takes it away (freed with its holder).
func carry(side: String, item: Node3D) -> void:
	var old: Node = _carried.get(side)
	if old and is_instance_valid(old):
		old.queue_free()
	_carried.erase(side)
	if item == null or _skeleton == null:
		return
	var holder := BoneAttachment3D.new()
	holder.bone_name = "hand_" + side
	_skeleton.add_child(holder)
	holder.add_child(item)
	_carried[side] = holder
	_place_in_hand(item)


# --- Weapons on the belt and back ----------------------------------------------
## While calm (enemies on their post) the hand items are stowed: the weapon on the
## left hip, grip forward for a right-hand draw; the off-hand item (shield) on the
## back; a bow across the back. Positions are in the model's own space (+Z is
## forward, +X the character's left), measured from a bone's rest pose.

## Per hand: "hip", "back" or "bow" (across the back). Set before sheathe().
var stow_places := {"r": "hip", "l": "back"}
var _sheathed := false
var _hand_holders := {}   # side -> BoneAttachment3D in the hand
var _hand_items := {}     # side -> the item
var _stow_holders := {}   # side -> BoneAttachment3D on the hip / back

const STOW := {
	# place: [bone, offset from the bone, item +Y (blade / handle up), item +Z,
	#         true = the item's middle goes there (false = its grip)]
	"hip": [&"pelvis", Vector3(0.2, 0.04, 0.1), Vector3(0.18, -0.75, -0.62), Vector3(1.0, 0.0, 0.0), false],
	# a second blade, point down on the right hip (watcher_model.gd)
	"hip_right": [&"pelvis", Vector3(-0.205, 0.02, 0.075), Vector3(-0.10, -1.0, -0.12), Vector3(-1.0, 0.0, 0.0), false],
	# a shield's face is its -X side, so its +Z points to -X to turn the face backward
	"back": [&"spine_03", Vector3(0.0, -0.12, -0.24), Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0), true],
	"bow": [&"spine_03", Vector3(0.0, -0.1, -0.2), Vector3(0.6, 0.8, 0.0), Vector3(0.0, 0.0, -1.0), true],
	# a weapon slung diagonally across the back, grip over the right shoulder, outside the shield
	"back_blade": [&"spine_03", Vector3(0.0, -0.08, -0.33), Vector3(-0.55, 0.83, 0.0), Vector3(0.0, 0.0, -1.0), true],
	# a long sword with no shield over it: close to the back, hilt over the right shoulder, point down
	"back_sword": [&"spine_03", Vector3(0.0, -0.14, -0.2), Vector3(0.5, -0.86, 0.0), Vector3(0.0, 0.0, -1.0), true],
	# a staff, spear or long axe with no shield under it: close to the back, head up
	"back_haft": [&"spine_03", Vector3(0.0, -0.08, -0.21), Vector3(-0.5, 0.86, 0.0), Vector3(0.0, 0.0, -1.0), true],
	# a pointed shield: face backward like "back", point down (a held shield's point is its +Z)
	"back_point": [&"spine_03", Vector3(0.0, -0.12, -0.285), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0), true],
}


# --- On a ladder: everything in the hands goes on the back --------------------
var _climb_stow := false
var _climb_restore := {}  # stow_places and sheathed state from before the climb


## Both hands are needed for the rungs: the weapon is slung across the back, the shield
## (or other off-hand item) on the back under it, a bow across the back as usual, and a
## carried item (a torch) is put away. Off again puts everything back as it was.
func stow_for_climb(on: bool) -> void:
	if _skeleton == null:
		return
	if on:
		if _climb_stow and (_sheathed or _hand_items.is_empty()):
			return
		if not _climb_stow:
			_climb_restore = {"places": stow_places.duplicate(), "sheathed": _sheathed}
		_climb_stow = true
		var r: String = "bow" if stow_places.get("r") == "bow" else "back_blade"
		_restow({"r": r, "l": "back"}, true)
		for h in _carried.values():
			if is_instance_valid(h):
				(h as Node3D).visible = false
	elif _climb_stow:
		_climb_stow = false
		_restow(_climb_restore.get("places", stow_places), _climb_restore.get("sheathed", false))
		for h in _carried.values():
			if is_instance_valid(h):
				(h as Node3D).visible = true


## Change where the hand items stow (the holders are rebuilt) and stow or unstow them.
func _restow(places: Dictionary, sheathed: bool) -> void:
	if is_drawing():
		_draw.cancel()
	sheathe(false)
	for side in _stow_holders:
		var h: Node = _stow_holders[side]
		if is_instance_valid(h):
			_held.erase(h)
			h.queue_free()
	_stow_holders.clear()
	stow_places = places.duplicate()
	sheathe(sheathed)


func is_stowed_for_climb() -> bool:
	return _climb_stow


func is_sheathed() -> bool:
	return _sheathed


var _draw: DrawReach

## Draw the sword from the hip with a reach of the right arm (DrawReach); the
## items jump to the hands halfway. Instant when there is nothing on the hip.
func draw_weapon(duration := 0.45) -> void:
	if not _sheathed or is_drawing():
		return
	var grip := _stow_holder("r") if _hand_items.has("r") and stow_places.get("r", "hip") == "hip" else null
	if _draw == null or grip == null:
		sheathe(false)
		return
	_draw.begin(duration, grip)


## The player's draw and sheathe: like draw_weapon(), but it also reaches over the shoulder
## for a weapon on the back, and plays backwards to put the weapon away.
func move_weapon(out: bool, duration: float) -> void:
	if _draw and _draw.active():
		_draw.cancel()
	if out != _sheathed:
		return
	var holder := _stow_holder("r") if is_instance_valid(_hand_items.get("r")) else null
	if _draw == null or holder == null:
		sheathe(not out)
		return
	_draw.begin(duration, holder, not String(stow_places.get("r", "hip")).begins_with("hip"), not out)


func is_putting_away() -> bool:
	return _draw != null and _draw.putting_away()


## Cut a draw short (an attack, a hit): the sword is in the hand at once.
func finish_draw() -> void:
	if _draw:
		_draw.finish()


func is_drawing() -> bool:
	return _draw != null and _draw.active()


## Stow the hand items (true) or take them back in hand (false). Instant, unless
## draw_weapon() is used for the draw.
func sheathe(on: bool) -> void:
	if on and is_drawing() and not is_putting_away():
		_draw.cancel()
	if on == _sheathed or _skeleton == null:
		return
	_sheathed = on
	for side: String in _hand_items:
		var item := _hand_items[side] as Node3D
		if not is_instance_valid(item):
			continue
		if on:
			var holder := _stow_holder(side)
			if holder == null:
				continue
			item.reparent(holder, false)
			item.transform = holder.get_meta(&"stow") as Transform3D
		else:
			item.reparent(_hand_holders[side], false)
			_place_in_hand(item)
			_bow_to_its_hand(_current)


func _stow_holder(side: String) -> BoneAttachment3D:
	if _stow_holders.has(side) and is_instance_valid(_stow_holders[side]):
		return _stow_holders[side]
	var spec: Array = STOW.get(stow_places.get(side, "hip"), STOW["hip"])
	var bone := _skeleton.find_bone(spec[0])
	if bone < 0:
		return null
	var holder := BoneAttachment3D.new()
	holder.bone_name = spec[0]
	_skeleton.add_child(holder)
	_held.append(holder)
	_stow_holders[side] = holder
	# Wanted place in model space -> the bone's own space (rest pose).
	var model_from_skel := global_transform.affine_inverse() * _skeleton.global_transform
	var rest := model_from_skel * _skeleton.get_bone_global_rest(bone)
	var up := (spec[2] as Vector3).normalized()
	var fwd := spec[3] as Vector3
	fwd = (fwd - up * up.dot(fwd)).normalized()
	var basis := Basis(up.cross(fwd), up, fwd)
	var spot := rest.origin + (spec[1] as Vector3)
	if spec[4]:
		spot -= basis * _middle_of(_hand_items[side])
	var local := rest.affine_inverse() * Transform3D(basis, spot)
	local.basis = local.basis.orthonormalized()
	if side == "r" and (_hand_items[side] as Node).has_meta(&"blade_up_on_hip"):
		# an axe: the blade turned up, so the head clears the ground
		local *= Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	holder.set_meta(&"stow", local)
	if _loose and loose_gear:
		holder.bone_name = _loose.hang_up(side, spec[0], model_from_skel.affine_inverse() * (rest.origin + (spec[1] as Vector3)))
	return holder


## The middle of an item's meshes, in the item's own space.
func _middle_of(item: Node3D) -> Vector3:
	return box_of(item).get_center()


## The box round an item's meshes, in the item's own space.
func box_of(item: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m in item.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var to_item := item.global_transform.affine_inverse() * mi.global_transform
		var b := to_item * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


# --- Worn armor ----------------------------------------------------------------

var _armor := {}  # slot key ("head", "chest", "legs", ...) -> Array[MeshInstance3D]


## Armor without a slender fit of its own wears the nearest older piece on the slender body.
const SLENDER_FIT := {
	"norman_hauberk": "res://assets/equipment/Armor/Chainmail/chainmail_body_f.scn", "norman_hose": "res://assets/equipment/Armor/Chainmail/chainmail_legs_f.scn",
	"knight_breastplate": "res://assets/equipment/Armor/Plate/platebody_f.scn", "knight_leg_plates": "res://assets/equipment/Armor/Plate/plate_legs_f.scn",
}


const SunseamHem := preload("res://assets/equipment/Armor/Sunseam/hem.gd")


## Wear armor in a slot (null takes it off). The armor scene holds skinned meshes built on this
## skeleton (assets/equipment); they are copied onto it so they move with every animation.
func set_armor(slot: String, scene: PackedScene, rarity := 0) -> void:
	for old in _armor.get(slot, []):
		if is_instance_valid(old):
			old.queue_free()
	_armor.erase(slot)
	if scene == null or _skeleton == null:
		_refresh_outfit()
		return
	var made: Array = []
	# armor is fitted to the real Outcast; the slender mannequin body wears the "<id>_f.scn" fit
	if _body_slender and scene.resource_path.ends_with(".scn"):
		var alt := scene.resource_path.replace(".scn", "_f.scn")
		alt = SLENDER_FIT.get(scene.resource_path.get_file().get_basename(), alt)
		if ResourceLoader.exists(alt):
			scene = load(alt)
	var inst: Node = scene.instantiate()
	var tailored: String = inst.get_meta("sunseam", "")
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var src := mi as MeshInstance3D
		if tailored != "" and (rarity < src.get_meta("first", 0) or rarity > src.get_meta("last", 4)):
			continue
		var n: MeshInstance3D = SunseamHem.new() if tailored in ["top", "bottom"] and made.is_empty() else MeshInstance3D.new()
		n.name = "Armor_" + slot
		if inst.get_meta("kit", "") == "hero":
			n.set_meta(&"soft", true)
		if src.name == &"Mantle":
			n.set_meta(&"mantle", true)   # a hood's shoulder cape (tools/build_hero_armor.gd)
		n.set_meta(&"covers", Outcast.Bare.covers(slot, scene.resource_path))
		n.set_meta(&"item", scene.resource_path.get_file().get_basename())
		n.mesh = src.mesh
		n.skin = src.skin
		_skeleton.add_child(n)
		n.skeleton = NodePath("..")
		if tailored == "bottom":
			n.set_meta(&"skirt", true)
		if tailored != "":
			n.set_instance_shader_parameter(&"grade", float(rarity))
			n.set_instance_shader_parameter(&"dye", float(inst.get_meta("dye", 0)))
		made.append(n)
	inst.free()
	_armor[slot] = made
	if _overlay_kind != "":
		for n in made:
			n.material_overlay = _overlay
	_refresh_outfit()


## Change the whole outfit an enemy is made with (EnemyLook). Kinds that can, override these two.
func wear_outfit(_scene: PackedScene) -> void:
	pass


func outfit_path() -> String:
	return ""


func armor_in(slot: String) -> bool:
	return _armor.has(slot)


# --- Base outfit ---------------------------------------------------------------

const Outcast := preload("res://assets/equipment/eq_outcast.gd")
var _outfit := {}  # piece ("shirt", "cloak", "hair", ...) -> Array[MeshInstance3D]
var _outfit_female := false
var _outfit_look := "outcast"
var _grip_pose: GripPose
const FaceKit := preload("res://game/characters/faces/face_kit.gd")
const HdFace := preload("res://game/characters/faces/hd_face.gd")
const CapeSim := preload("res://game/characters/cape_sim.gd")
## The face-kit code (face_kit.gd), "" = the outfit's own painted head.
var _face := ""
var _face_worn := ""
const StyleKit := preload("res://game/characters/looks/style_kit.gd")
## The clothes chosen at character creation (style_kit.gd), for looks that have a choice.
var _style := StyleKit.default_choice()
## Pieces of bare skin that take the face's skin colour.
const SKIN_PIECES := ["skin", "arms", "hands", "bare_upper", "bare_hands"]


## Wear a face from the face kit. Call before set_outfit(), which puts it on.
func set_face(code: String) -> void:
	_face = code if not FaceKit.decode(code).is_empty() else ""


## Choose the clothes under the armor (a style_kit.gd code). Call before set_outfit(), which puts them on.
func set_style(code: String) -> void:
	_style = StyleKit.decode(code)


## The plain slender body has a head of its own: it comes off while a kit face is worn.
func _fit_slender_head() -> void:
	if _female_mesh == null:
		return
	if not _female_mesh.has_meta(&"whole"):
		_female_mesh.set_meta(&"whole", _female_mesh.mesh)
	var whole: Mesh = _female_mesh.get_meta(&"whole")
	_female_mesh.mesh = FaceKit.without_head(whole, _female_mesh.skin, _skeleton) if _face != "" else whole


## Swap the outfit's head, hair and beard for the kit's, and match the bare skin to it.
func _with_face(parts: Dictionary) -> Dictionary:
	var made := FaceKit.meshes(_face, _outfit_female)
	if made.is_empty():
		return parts
	var out := {}
	for piece in parts:
		if piece in ["head", "hair", "scalp", "beard"]:
			continue
		out[piece] = parts[piece]
	var skin: Skin = FaceKit.bind_skin()
	if parts.has("head"):
		out["head"] = []   # _show_body: this outfit brings its own body
	out["kit_head"] = [[made.head, skin]]
	out["kit_helm"] = [[made.helm, skin]]
	if made.hair:
		out["kit_hair"] = [[made.hair, skin]]
	return out


## Wear the base Outcast clothes (DESIGN.md 12.1), sized for the broad or slender body. Each piece
## hides while armor covers that part of the body. on = false takes the outfit off. look: a class's
## own base look (eq_outcast.gd LOOKS, e.g. "mystic"), "outcast" for the usual clothes.
func set_outfit(on: bool, female := false, look := "outcast") -> void:
	if on and not _outfit.is_empty() and female == _outfit_female and look == _outfit_look and _face == _face_worn:
		_refresh_outfit()
		return
	for piece in _outfit:
		for n in _outfit[piece]:
			if is_instance_valid(n):
				var hung: Node = n.get_parent()
				(hung if hung is CapeSim else n).queue_free()
	_outfit.clear()
	if not on or _skeleton == null:
		_show_body()
		return
	_outfit_female = female
	_outfit_look = look
	_face_worn = _face
	_fit_slender_head()
	var parts: Dictionary = Outcast.parts(female, look)
	var hd := Outcast.has_hd_face(look, female)
	var face := _face if _face != "" or not hd else Outcast.own_face(look, female)
	if _grip_pose:
		_grip_pose.thumb_path = Outcast.thumb_path(look, female)
	if hd:
		parts = HdFace.with_face(parts, face)
	elif _face != "":
		parts = _with_face(parts)
	for piece in parts:
		var made: Array = []
		for pair in parts[piece]:
			if (pair[0] as Mesh).has_meta(&"cape"):
				var cape := CapeSim.new()
				_skeleton.add_child(cape)
				cape.lively = loose_gear or look == "watcher"
				var cloth := cape.hang(_skeleton, pair[0], "Outfit_" + piece)
				cloth.material_overlay = _overlay if _overlay_kind != "" else null
				made.append(cloth)
				continue
			var n := MeshInstance3D.new()
			n.name = "Outfit_" + piece
			n.mesh = pair[0]
			var bare: bool = String(piece).begins_with("bare_") and piece != "bare_hips" if hd else _face != "" and piece in SKIN_PIECES
			if bare and hd:
				n.material_override = HdFace.body_skin(piece, pair[0].surface_get_material(0), face, look)
			elif bare:
				n.material_override = FaceKit.skin_material(pair[0].surface_get_material(0), _face)
			n.skin = pair[1]
			_skeleton.add_child(n)
			n.skeleton = NodePath("..")
			if _overlay_kind != "":
				n.material_overlay = _overlay
			made.append(n)
		_outfit[piece] = made
	if _loose and loose_gear:
		_loose.dress(Outcast._worn_look(look, female), _outfit)
	_refresh_outfit()
	_show_body()


func _refresh_outfit() -> void:
	# a hood's shoulder cape goes over the leather and cloth chest pieces it was cut for: class clothes have
	# a collar or cape there already, and mail and plate are thicker than it
	var soft: bool = _armor.get("chest", []).any(func(c): return is_instance_valid(c) and c.has_meta(&"soft"))
	for n in _armor.get("head", []):
		if is_instance_valid(n) and n.has_meta(&"mantle"):
			n.visible = _outfit.is_empty() or soft or (not _armor.has("chest") and Outcast.shows_hood_cape(_outfit_look, _outfit_female))
	var styled := StyleKit.has_style(_outfit_look, _outfit_female)
	var chosen := StyleKit.for_look(_style, _outfit_look, _outfit_female)
	var off := StyleKit.left_off(chosen) if styled else []
	var bared := StyleKit.bared(off)
	# the class's own hood, drawn up, covers the hair as a helmet does
	var hooded := _outfit.has("hood") and not Outcast.is_hidden("hood", _outfit_female, _armor, _outfit_look, off, bared)
	for piece in _outfit:
		var hidden: bool = Outcast.is_hidden(piece, _outfit_female, _armor, _outfit_look, off, bared)
		if String(piece).begins_with("kit_"):
			# under a helmet: the head made to fit in one, and no hair (unless it is a hat worn over hair)
			var helm := hooded or (_armor.has("head") and not Outcast._keeps_hair(_armor["head"]))
			hidden = helm != (piece == "kit_helm")
			if helm and piece == "kit_helm":
				for n: MeshInstance3D in _outfit[piece]:
					HdFace.make_helm(n.mesh)
		var tuck: Dictionary = Outcast.tucked(piece, _outfit_female, _armor, _outfit_look, off)
		# These hose finish inside the boot wraps. Keep the wraps at their actual depth.
		if piece == "leg_wraps" and _armor.get("legs", []).any(func(n): return n.has_meta(&"skirt")):
			tuck = {}
		for n in _outfit[piece]:
			if is_instance_valid(n):
				n.visible = not hidden
				if not tuck.is_empty() or n.has_meta(&"tucked") or (styled and not String(piece).begins_with("kit_")):
					for i in n.mesh.get_surface_count():
						var own: Material = n.mesh.surface_get_material(i)
						var swap: String = tuck.get(own.resource_name, "") if own else ""
						var want: Material = load(swap) if swap != "" else own
						if styled and want:
							want = StyleKit.dyed(want, chosen)
						n.set_surface_override_material(i, want if want != own else null)
					n.set_meta(&"tucked", true)
	for panel in _armor.get("legs", []):
		if panel.has_meta(&"skirt"):
			var matching: bool = _armor.get("chest", []).any(func(n): return n.get_meta(&"item", "") == "sunseam_top")
			panel.set_instance_shader_parameter(&"tucked", 0.0 if matching else 1.0)
	_tuck_shafts()


## Closed greaves and mail hose are made to the leg, not to a boot: under them boots, wraps and shins end at the ankle.
const CLOSED_GREAVES := ["knight_leg_plates", "norman_hose"]
const ANKLE := 0.150
static var _low_boots := {}


func _tuck_shafts() -> void:
	var closed: bool = _armor.get("legs", []).any(func(n): return is_instance_valid(n) and n.get_meta(&"item", "") in CLOSED_GREAVES)
	if closed:
		for n in _outfit.get("leg_wraps", []):
			if is_instance_valid(n):
				n.visible = false
	for group in [_armor.get("feet", []), _outfit.get("boots", []), _outfit.get("bare_shins", [])]:
		for n in group:
			if not is_instance_valid(n) or (not closed and not n.has_meta(&"whole")):
				continue
			if not n.has_meta(&"whole"):
				n.set_meta(&"whole", n.mesh)
			var whole: Mesh = n.get_meta(&"whole")
			n.mesh = _below_ankle(whole) if closed else whole


## The same mesh without the triangles that reach above the ankle (measured in the resting pose).
static func _below_ankle(whole: Mesh) -> Mesh:
	if _low_boots.has(whole):
		return _low_boots[whole]
	var out := ArrayMesh.new()
	for s in whole.get_surface_count():
		var a := whole.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix := PackedInt32Array()
		if a[Mesh.ARRAY_INDEX] != null:
			ix = a[Mesh.ARRAY_INDEX]
		else:
			ix = PackedInt32Array(range(v.size()))
		var keep := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			if maxf(v[ix[i]].y, maxf(v[ix[i + 1]].y, v[ix[i + 2]].y)) < ANKLE:
				keep.append_array([ix[i], ix[i + 1], ix[i + 2]])
		if keep.is_empty():
			keep = PackedInt32Array([0, 0, 0])   # every surface stays, so material numbers still match
		a[Mesh.ARRAY_INDEX] = keep
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, whole.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, whole.surface_get_material(s))
	_low_boots[whole] = out
	return out


# --- Tints --------------------------------------------------------------------

## Show a colored see-through tint over the whole body. kind = "" turns it off.
func set_overlay(kind: String, color := Color.WHITE) -> void:
	if kind == _overlay_kind and kind != "":
		_overlay.albedo_color = color
		return
	_overlay_kind = kind
	_overlay.albedo_color = color
	for m in _meshes:
		m.material_overlay = _overlay if kind != "" else null
	for group in [_armor, _outfit]:
		for slot in group:
			for n in group[slot]:
				if is_instance_valid(n):
					n.material_overlay = _overlay if kind != "" else null


func overlay_kind() -> String:
	return _overlay_kind
