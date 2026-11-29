class_name WolfModel
extends CharacterModel
## The Forest Wolf: a rigged four-legged body (own quadruped skeleton, not UAL1)
## with its own clips, built by tools/wolf/build_forest_wolf.py from the TRELLIS
## mesh of docs/concept/wolf/. Clips: idle walk trot run sprint bite lunge claw
## hit stagger death howl. Humanoid names from shared enemy code map onto these
## (Idle -> idle, Death01 -> death...), and names it has no clip for are ignored.

## Ground speed (m/s) each loop was made for (printed by the build script).
const NATIVE_SPEED := {&"walk": 0.66, &"trot": 2.14, &"run": 3.8, &"sprint": 6.25}
const LOOPS: Array[StringName] = [&"idle", &"walk", &"trot", &"run", &"sprint"]


func _init() -> void:
	idle_anim = &"idle"
	leg_twist_max = 0.0


func _ready() -> void:
	super._ready()
	if _anim == null:
		return
	for anim_name in LOOPS:
		if _anim.has_animation(anim_name):
			_anim.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
	_offset_loop(_current)  # the first idle started before it was marked as a loop


## The humanoid UAL2 library and cut clips don't fit this skeleton.
func _merge_extra_libraries() -> void:
	pass


## Names from humanoid code map to the wolf's own clips.
func _map(anim_name: StringName) -> StringName:
	match anim_name:
		ANIM_IDLE, &"Sword_Idle", ANIM_BLOCK:
			return &"idle"
		ANIM_WALK:
			return &"walk"
		ANIM_RUN:
			return &"run"
		ANIM_SPRINT:
			return &"sprint"
		ANIM_DEATH:
			return &"death"
		ANIM_HIT, &"ual2/Sword_Block":
			return &"hit"
		ANIM_STAGGER, ANIM_GUARD_BREAK:
			return &"stagger"
	return anim_name


func play(anim_name: StringName, blend := 0.15, speed := 1.0, restart := false) -> void:
	super.play(_map(anim_name), blend, speed, restart)


func mirror(anim_name: StringName, speed: float, count: int) -> void:
	super.mirror(_map(anim_name), speed, count)


func anim_length(anim_name: StringName) -> float:
	return super.anim_length(_map(anim_name))


func has_anim(anim_name: StringName) -> bool:
	return super.has_anim(_map(anim_name))


## Walk when ambling, trot at patrol pace, gallop when chasing, flat out when sprinting.
func update_locomotion(ground_speed: float, sprinting: bool, walking: bool, _backward := false) -> void:
	if ground_speed < 0.15:
		play(&"idle", 0.2)
		return
	var gait := &"walk"
	if sprinting or ground_speed > 5.0:
		gait = &"sprint"
	elif ground_speed > 3.1 and not walking:
		gait = &"run"
	elif ground_speed > 1.3:
		gait = &"trot"
	play(gait, 0.2, clampf(ground_speed / NATIVE_SPEED[gait], 0.6, 1.8))


func attach_to_hand(item: Node3D, _side: String) -> void:
	item.queue_free()  # wolves don't hold things


func set_body(_slender: bool) -> void:
	pass
