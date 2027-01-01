class_name PlayerTuning
extends Resource
## Every movement and stamina number for the player, in one data file.
##
## The values live in data/balance/player_tuning.tres. Open that file in
## Godot and change the numbers in the Inspector; no code needed.

enum LoadTier { LIGHT, MEDIUM, HEAVY, OVERLOADED }

@export_group("Gameplay experiment")
@export var responsive_motion := true
@export var deliberate_combat := true
@export var layered_motion := true
@export var dynamic_camera := true
@export var contact_feedback := true

@export_group("Ground and steering")
@export_range(0.05, 0.4) var stick_deadzone := 0.16
@export_range(0.5, 2.0) var stick_curve := 1.12
@export_range(0.05, 0.6) var floor_snap := 0.36
@export_range(20.0, 55.0) var slope_limit := 46.0
@export_range(0.0, 0.36) var step_height := 0.28
@export_range(0.05, 0.35) var jump_buffer := 0.16
@export_range(0.5, 1.5) var roll_speed_scale := 1.0
@export_range(0.5, 1.5) var roll_range_scale := 1.0
@export_range(0.3, 1.4) var iframe_scale := 1.0

@export_group("Weapon handling")
@export_range(0.5, 2.0) var strike_damage := 1.0
@export_range(0.5, 2.0) var strike_poise := 1.0
@export_range(0.0, 1.5) var lunge_scale := 1.0
@export_range(0.5, 1.6) var attack_cost := 1.0
@export_range(0.0, 0.25) var chain_delay := 0.0
@export_range(90.0, 1080.0) var attack_turn := 620.0
@export_range(0.5, 1.5) var parry_scale := 1.0
@export_range(0.02, 0.12) var perfect_parry := 0.065
@export_range(0.1, 1.2) var counter_window := 0.68
@export_range(1.0, 2.0) var counter_power := 1.25
@export_range(0.0, 4.0) var impact_push := 1.65

@export_group("Presentation")
## Run with a real person's recorded stride instead of the jog and sprint clips. Off: the owner prefers
## the old run and its bigger arm swing (2026-12-30).
@export var real_gait := false
## A foot that is down stays where it landed, and feet follow slopes and stairs (FootLock).
@export var foot_lock := true
## The hips turn against the shoulders with every step (CounterTwist).
@export var counter_twist := true
## The body tips into a bend (BodyMotion).
@export var turn_lean := true
## Steps grow longer with speed, and a sprint leans further forward (RunStride).
@export var run_stride := true
## The knees and back take a landing, deeper the further the fall (BodyMotion). Looks only.
@export var soft_landing := true
## One move melts into the next instead of two clips being mixed (Inertia).
@export var inertia := true
## Swings start in the feet and hips and travel up to the weapon (KineticChain).
@export var kinetic_chain := true
## Belt ends, pouches and sheathed weapons swing a little late (LooseGear).
@export var loose_gear := true
## A roll out of a sprint at a low rail, wall or crate dives over it (Dive).
@export var dive := true
@export_range(0.4, 1.6) var blend_scale := 0.8
@export_range(0.0, 1.5) var weight_shift := 0.85
@export_range(0.0, 1.5) var hitstop_scale := 0.85
@export_range(0.0, 1.5) var shake_scale := 0.72
@export_range(0.0, 1.0) var trail_strength := 0.28
@export_range(0.0, 1.0) var rumble := 0.4
@export_range(5.0, 35.0) var follow_response := 19.0
@export_range(3.0, 20.0) var lock_response := 10.5
@export_range(0.0, 8.0) var sprint_fov := 3.0
@export_range(0.0, 1.0) var duel_zoom := 0.38
@export var recover_target := true

@export_group("Health")
@export var max_health := 100.0

@export_group("Speeds (meters per second)")
## Walking is an easy stroll ("RP walk"), a little quicker than crouching
## (crouch_speed): ~141 steps a minute.
@export var walk_speed := 2.6
## Walking steps are this much longer than the walk animation's own (1 = as
## animated). Longer = the legs cycle slower for the same speed, feet planted.
## Relaxed, one step cycle covers about 1.34 m x walk_stride (tests/stride_scale_check.gd),
## so steps a minute = walk_speed / (1.34 * walk_stride) * 120: 2.6 m/s at 1.65 = ~141.
## Past ~1.8 the foot starts lifting high again.
@export_range(1.0, 2.0) var walk_stride := 1.65
## How laid back the walk looks: upright back, weight rolling foot to foot,
## easy arms (0 = the walk animation as it is).
@export_range(0.0, 1.0) var walk_relax := 1.0
@export var run_speed := 6.3
@export var sprint_speed := 8.6
## Weapon or shield in hand: a brisk walk instead of a run (sprinting is unchanged). Sheathed, you run.
@export var armed_speed := 3.2
## Movement speed while locked on to a target (strafing), going forward.
@export var lock_on_speed := 5.0
## Combat stance (locked on or guarding): backing away is this share of forward speed ...
@export_range(0.3, 1.0) var stance_back_mult := 0.7
## ... and side-stepping is a slow, careful step at this speed (m/s), feet stepping
## out and in while you keep your fighting stance.
@export var stance_side_speed := 1.3
## Below this stick tilt (0–1) you walk instead of run.
@export_range(0.1, 0.9) var walk_stick_threshold := 0.55
## Crouched (toggle): slow and quiet. A gently tilted stick is a little slower still.
@export var crouch_speed := 2.2
@export_range(0.3, 1.0) var crouch_gentle_mult := 0.7

@export_group("Stealth")
## Multiplies an enemy's sight range while you are crouched and moving ...
@export var crouch_seen_mult := 0.45
## ... and crouched and still.
@export var crouch_still_seen_mult := 0.35
## Multiplies an enemy's hearing range: crouched and moving, walking, standing still,
## and loud (sprinting, attacking, rolling).
@export var crouch_heard_mult := 0.35
@export var walk_heard_mult := 0.6
@export var still_heard_mult := 0.3
@export var loud_heard_mult := 2.0
## Sneak attack (first blow on an enemy that hasn't noticed you): balance damage
## multiplier, and the most a named rare can take from the damage bonus.
@export var sneak_poise_mult := 2.0
@export var sneak_named_cap := 1.5
## Hits from behind (more than this many degrees off its facing) always do this
## much more damage, in or out of a fight. A sneak attack uses the larger: no stacking.
@export var flank_angle := 120.0
@export var flank_damage_mult := 1.5

@export_group("Weight and turning")
## How fast you reach your target speed (m/s per second).
@export var acceleration := 16.0
## How fast you stop when you let go (m/s per second).
@export var deceleration := 20.0
## How fast your body turns while walking/running (degrees per second).
@export var turn_speed := 360.0
## How quickly the body swings round to face where you push (higher = snappier).
@export var turn_sharpness := 9.0
## How fast your movement swings to a new direction while walking/running (degrees per second).
## You keep your speed through the turn instead of slowing to a stop.
@export var direction_change_speed := 360.0
## How fast you turn while sprinting. Low = wide, heavy turns.
@export var sprint_turn_speed := 620.0
## How much you can steer in the air (0 = none, 1 = full).
@export_range(0.0, 1.0) var air_control := 0.2
@export var gravity := 22.0

@export_group("Jump")
@export var jump_height := 1.1
## Invincible for this long right after jumping (seconds).
@export var jump_iframes := 0.12
@export var jump_stamina := 12.0
## He gathers himself for this long before he leaves the ground (seconds; 0 = at once, as before; at most 0.12).
@export_range(0.0, 0.12) var jump_windup := 0.08
## Gravity around the top of a jump, as a share of normal: he hangs there a little. 1 = as before.
## The jump stays exactly jump_height high.
@export_range(0.4, 1.0) var hang_gravity := 0.7
## Grace period to still jump after walking off a ledge (seconds).
@export var coyote_time := 0.12

@export_group("Dodge roll")
## Stamina per roll. You need at least this much to roll (5 rolls empty a full 100 bar).
## A roll you can't afford doesn't start and costs nothing.
@export var roll_stamina := 20.0
## Light, medium, heavy load: how long a roll lasts (seconds).
@export var roll_duration := PackedFloat32Array([0.45, 0.52, 0.68])
## Light, medium, heavy load: how far a roll goes (meters).
@export var roll_distance := PackedFloat32Array([4.8, 4.2, 3.1])
## Light, medium, heavy load: invincible time at the start of a roll (seconds).
@export var roll_iframes := PackedFloat32Array([0.28, 0.24, 0.19])
## Gear weight ÷ capacity at or below which you count as light / medium / heavy.
@export var load_light_max := 0.30
@export var load_medium_max := 0.70
@export var load_heavy_max := 1.00

@export_group("Stamina")
@export var max_stamina := 100.0
@export var stamina_regen := 35.0
## Pause after spending stamina before it refills (seconds).
@export var stamina_regen_delay := 0.6
@export var sprint_stamina_per_second := 9.0
## After running dry while sprinting, you must recover this much before sprinting again.
@export var sprint_restart_stamina := 20.0

@export_group("Stamina: regen pauses (seconds)")
## After a dodge roll ...
@export var roll_regen_delay := 0.9
## ... after a sprinting attack (counted from when it ends: no stamina comes back mid-swing) ...
@export var sprint_attack_regen_delay := 0.8
## ... after a blow lands on your guard ...
@export var block_hit_regen_delay := 1.0
## ... and after you lower your guard. Nothing comes back while the guard is up.
@export var block_release_regen_delay := 0.7

@export_group("Stamina: blocking")
## Holding guard drains this share of max stamina per second, even with nothing hitting it.
@export_range(0.0, 0.5) var block_drain_per_second := 0.05
## Each blow that lands on your guard costs this share of max stamina (0.125 = 8 blows empty
## the bar). A deflect costs nothing (it gives stamina back instead).
@export_range(0.0, 1.0) var block_hit_stamina := 0.125
## Heavy blows on your guard cost this many times more. "Heavy" = the blow freezes the action
## for at least `block_heavy_hit_stop` seconds, as heavy and crushing attacks do.
@export var block_heavy_hit_mult := 1.5
@export var block_heavy_hit_stop := 0.09
## Guarding with only a weapon (no shield) costs this many times more per blow.
@export var block_weapon_hit_mult := 1.25
## Shield stability: a shield whose "stamina per damage" is this costs exactly block_hit_stamina
## (the round wooden shield, 0.6); sturdier shields (lower number) cost proportionally less.
@export var block_shield_reference := 0.6

@export_group("Stamina: exhaustion")
## Stamina hit 0: you can't roll, raise your guard or use sprinting attacks, and the stamina
## bar blinks with a green glow, until it has come back to this share of max stamina.
@export_range(0.0, 1.0) var exhaustion_recover := 0.15

@export_group("Sprinting attacks")
## You must be sprinting at least this share of your own top sprint speed (gear, slows and
## water included) for light / heavy to become a sprinting attack.
@export_range(0.0, 1.0) var sprint_attack_min_speed_ratio := 0.8
## Stamina: the weapon's first light attack × this, and its heavy attack × this.
## You need the full cost to start one; otherwise nothing happens.
@export var sprint_light_stamina_mult := 1.3
@export var sprint_heavy_stamina_mult := 1.25
## The lunge: the strike carries you this far forward (meters), starting at your running
## speed and slowing to a stop (stops early against an enemy or a wall).
@export var sprint_light_lunge := 3.0
@export var sprint_heavy_lunge := 3.6
## After a sprinting attack ends, another can't start for this long (seconds).
@export var sprint_attack_cooldown := 0.5

@export_group("Fall damage")
## Falls shorter than this do no damage (meters).
@export var safe_fall_height := 5.0
## Falls this long or longer kill you (meters).
@export var lethal_fall_height := 15.0
## Above this height you land hard and stumble briefly (meters).
@export var hard_landing_height := 3.0
@export var hard_landing_time := 0.35

@export_group("Combat")
## How fast your attacks play (1 = original speed). Raises wind-ups, swings, recovery and lunges together.
@export_range(0.7, 1.6) var attack_speed := 1.2
## After a light swing plays out, pressing light again within this time (seconds) carries
## on the combo with the next swing (the blade comes back the other way) instead of
## starting over. Pressing during the swing chains as before.
@export var combo_keep_time := 0.45
## Hits you can take before you stagger (refills after a pause).
@export var poise := 30.0
@export var poise_regen_delay := 3.0
@export var stagger_time := 0.45
## Stunned after your stamina runs out while blocking (seconds).
@export var guard_break_time := 1.2
## Guard up: movement speeds as a share of block_speed_reference (m/s): the normal
## exploring walking speed (walk_speed, 1.5). Strafing is the slowest. The feet step
## procedurally (StanceSteps) in the guard pose; above about 2 m/s they can't keep
## up without sliding, so raise this with care.
@export var block_speed_reference := 1.5
@export_range(0.1, 1.0) var block_forward_mult := 0.65
@export_range(0.1, 1.0) var block_back_mult := 0.45
@export_range(0.1, 1.0) var block_side_mult := 0.35
## Stamina refills at this fraction of normal speed while blocking (0 = not at all).
@export_range(0.0, 1.0) var block_regen_mult := 0.0
## Blocks work against blows from this wide in front of you (degrees).
@export var block_arc := 120.0
## A light attack this soon after a roll becomes a rolling attack (seconds).
@export var rolling_attack_window := 0.35
## How close you must be to a stunned enemy to riposte (meters).
@export var riposte_range := 2.4
## Pushed back this hard (m/s) by a blow you block (not by a deflect).
@export var block_pushback := 3.0

@export_group("Timing and rhythm")
## Deflect window when you raise a weapon (no shield) to guard (seconds). Shields have their own.
@export var deflect_window_weapon := 0.15
## Press guard again this soon after the last press and the deflect window shrinks (no mashing).
@export var deflect_spam_time := 0.45
## Each rushed press multiplies the window by this (0.5 = half, then a quarter...).
@export_range(0.1, 1.0) var deflect_spam_mult := 0.5
## Stamina you get back from a clean deflect.
@export var deflect_stamina_gain := 8.0
## Steady: tap guard within this long after an attack's recovery point (seconds) ...
@export var tempo_window := 0.25
## ... and get back this share of the stamina that attack cost.
@export_range(0.0, 1.0) var tempo_refund := 0.6
## Light attacks: guard can cut the follow-through short this long after the blade passes (animation seconds).
@export var guard_cancel_after_hit := 0.04
## A blow that reaches you in the first this-many seconds of a roll is a perfect dodge.
@export var perfect_dodge_time := 0.15
## After a perfect dodge your next blow within this long hits harder and shakes their balance more.
@export var evade_bonus_time := 0.9
@export var evade_damage_mult := 1.3
@export var evade_balance_mult := 2.0
## Step-in: perfect-dodge *toward* a red (unblockable) attack and the attacker loses this
## share of its full balance ...
@export_range(0.0, 1.0) var step_in_balance := 0.45
## ... and recoils this long (seconds; bosses don't recoil).
@export var step_in_recoil := 0.7
## Attack out of a roll from this far through it (0-1; earlier after a perfect dodge).
@export_range(0.0, 1.0) var roll_attack_from := 0.6
## Guard out of a roll from this far through it (0-1).
@export_range(0.0, 1.0) var roll_guard_from := 0.7
## Deflects in a row (each within this long of the last) ring higher and higher.
@export var deflect_chain_time := 1.2
## Pitch step per deflect in a row (0.06 = 6% higher each time, up to 5 steps).
@export var deflect_chain_pitch := 0.06
## Flinch: a clean hit during your light attack's wind-up knocks you out of it for
## this long (seconds). Heavy swings power through. Swing into their blade and you lose.
@export var flinch_time := 0.3
## Heavy attacks: their wind-up (the raise before the blow) plays at this speed
## (0.5 = takes twice as long, about 0.5 s with a sword). Charging holds at the top as before.
@export_range(0.2, 1.0) var heavy_windup_scale := 0.5
## Attack reach: a melee swing aimed at someone just out of reach closes up to this much
## extra distance during its wind-up (meters), so blows connect instead of falling short ...
@export var reach_assist := 1.2
## ... moving no faster than this while doing it (m/s).
@export var reach_assist_speed := 7.0

@export_group("Flasks")
@export var flask_count := 4
## Share of max health one flask heals.
@export_range(0.0, 1.0) var flask_heal := 0.4
@export var drink_time := 1.2
## The heal lands this many seconds into drinking.
@export var drink_heal_at := 0.75
@export var drink_move_speed := 1.5

@export_group("Downed and revive (co-op)")
## Bleed-out time for your 1st, 2nd, 3rd+ time going down (resets when you rest).
@export var downed_bleed_times := PackedFloat32Array([20.0, 12.0, 6.0])
@export var downed_crawl_speed := 0.6
## How long a friend holds Interact to revive you (seconds). Costs them one flask.
@export var revive_time := 3.0
## Share of max health you get back when revived.
@export_range(0.05, 1.0) var revive_health := 0.3
@export var revive_range := 2.0

@export_group("Input feel")
## A button pressed slightly early (during a roll) still counts (seconds).
@export var input_buffer_time := 0.2
## How long drawing and sheathing take (seconds). An attack, guard or ability cuts it short.
@export var draw_time := 0.45
@export var sheathe_time := 0.6
## Shift / gamepad B held longer than this is a sprint, not a roll (seconds).
@export var dodge_hold_time := 0.2


func load_tier(load_ratio: float) -> LoadTier:
	if load_ratio <= load_light_max:
		return LoadTier.LIGHT
	if load_ratio <= load_medium_max:
		return LoadTier.MEDIUM
	if load_ratio <= load_heavy_max:
		return LoadTier.HEAVY
	return LoadTier.OVERLOADED


## Damage from a fall of `height` meters, as a share of max health (0 to 1).
func fall_damage_fraction(height: float) -> float:
	if height <= safe_fall_height:
		return 0.0
	var t := clampf((height - safe_fall_height) / (lethal_fall_height - safe_fall_height), 0.0, 1.0)
	return pow(t, 1.5) if t < 1.0 else 1.0
