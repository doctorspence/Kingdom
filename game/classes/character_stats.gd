class_name CharacterStats
extends RefCounted
## A character's class, level, XP, stats and talents, and the "modifiers"
## that talents and the class passive add (see TalentData).

signal leveled_up(new_level: int)
signal changed

const PROGRESSION: ProgressionData = preload("res://data/balance/progression.tres")

var class_data: ClassData
## The subclass chosen at level 10, or null. It adds abilities and a passive on
## top of the class and never takes anything away.
var subclass: SubclassData
var level := 1
var xp := 0
## Talent ids picked.
var talents: Array[StringName] = []
## The path's skill tree: skill id -> points spent in it.
var skills := {}
## Equipped gear adds stats, armor and legendary effects (set by the player).
var gear: Inventory


func _init(c: ClassData) -> void:
	class_data = c


# --- Stats --------------------------------------------------------------------

func strength() -> float:
	return class_data.strength + class_data.strength_per_level * (level - 1) + _gear("strength")


func agility() -> float:
	return class_data.agility + class_data.agility_per_level * (level - 1) + _gear("agility")


func intellect() -> float:
	return class_data.intellect + class_data.intellect_per_level * (level - 1) + _gear("intellect")


func vitality() -> float:
	return class_data.vitality + class_data.vitality_per_level * (level - 1) + _gear("vitality")


func armor() -> float:
	return class_data.armor + class_data.armor_per_level * (level - 1) + mod_add("armor_add") + (gear.armor_total() if gear else 0.0)


func max_health() -> float:
	return (PROGRESSION.base_health + vitality() * PROGRESSION.health_per_vitality) * mod_mult("max_health_mult")


## Armor as it counts against blows: the Vanguard's armor protects more ("armor_effect_mult").
func effective_armor() -> float:
	return armor() * mod_mult("armor_effect_mult")


func max_stamina() -> float:
	return (PROGRESSION.base_stamina + PROGRESSION.stamina_per_level * (level - 1)) * mod_mult("max_stamina_mult")


func resource_max() -> float:
	var extra := mod_add("oil_max_add") if class_data.resource_kind == ClassData.ResourceKind.OIL else 0.0
	if class_data.resource_kind == ClassData.ResourceKind.TALLY:
		extra = mod_add("tally_max_add")
	return class_data.resource_max + extra


## Weapon damage bonus from stats: Σ(stat × weapon scaling) ÷ 100.
func damage_bonus(weapon: WeaponData) -> float:
	return (strength() * weapon.scaling_strength + agility() * weapon.scaling_agility
			+ intellect() * weapon.scaling_intellect) / 100.0


func crit_chance(weapon: WeaponData) -> float:
	return weapon.crit_chance + agility() * 0.0005 + mod_add("crit_chance_add") + _gear("crit_chance")


## Healing and ability power scale with Intellect.
func ability_power() -> float:
	return 1.0 + intellect() / 100.0


# --- Modifiers (talents + passive) ----------------------------------------------

## Multiply: names ending in _mult (default 1).
func mod_mult(key: String) -> float:
	var v := float(class_data.passive_mods.get(key, 1.0))
	if subclass:
		v *= float(subclass.passive_mods.get(key, 1.0))
		for n in subclass.skills:
			if skills.has(n.id) and n.mods.has(key):
				v *= maxf(0.0, 1.0 + float(n.mods[key]) * n.steps(skills[n.id]))
	for t in _picked():
		if t.mods.has(key):
			v *= float(t.mods[key])
	if gear:
		var lm := gear.legendary_mods()
		if lm.has(key):
			v *= float(lm[key])
	return v


## Add: everything else (default 0).
func mod_add(key: String) -> float:
	var v := float(class_data.passive_mods.get(key, 0.0))
	if subclass:
		v += float(subclass.passive_mods.get(key, 0.0))
		for n in subclass.skills:
			if skills.has(n.id) and n.mods.has(key):
				v += float(n.mods[key]) * n.steps(skills[n.id])
	for t in _picked():
		if t.mods.has(key):
			v += float(t.mods[key])
	if gear:
		v += float(gear.legendary_mods().get(key, 0.0))
	return v


func _picked() -> Array[TalentData]:
	var out: Array[TalentData] = []
	for t in class_data.talents:
		if t.id in talents:
			out.append(t)
	return out


# --- XP and levels --------------------------------------------------------------

func xp_to_next() -> int:
	return PROGRESSION.xp_to_next(level)


func add_xp(amount: int) -> void:
	if level >= PROGRESSION.max_level:
		return
	xp += amount
	while level < PROGRESSION.max_level and xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		leveled_up.emit(level)
	changed.emit()


func set_level(new_level: int) -> void:
	level = clampi(new_level, 1, PROGRESSION.max_level)
	xp = 0
	while talents.size() > talent_points_total():
		talents.pop_back()
	load_skills(skills.duplicate())  # drops them if the level no longer pays for them
	changed.emit()


# --- Talents ------------------------------------------------------------------

func talent_points_total() -> int:
	return level / PROGRESSION.levels_per_talent_point


func talent_points_free() -> int:
	return talent_points_total() - talents.size()


func row_open(row: int) -> bool:
	match row:
		2:
			return talents.size() >= PROGRESSION.row2_points
		3:
			return talents.size() >= PROGRESSION.row3_points
	return true


func can_pick(t: TalentData) -> bool:
	return not (t.id in talents) and talent_points_free() > 0 and row_open(t.row)


func pick(t: TalentData) -> bool:
	if not can_pick(t):
		return false
	talents.append(t.id)
	changed.emit()
	return true


func reset_talents() -> void:
	talents.clear()
	changed.emit()


# --- The path's skill tree ------------------------------------------------------

## Points per level from the level the path is chosen: 2 (levels 10-14), 3 (15-19), then 4
## (69 at level 30, about half of what a tree can take).
func skill_points_total() -> int:
	if subclass == null or subclass.skills.is_empty():
		return 0
	var n := 0
	for l in range(Subclasses.CHOOSE_LEVEL, level + 1):
		n += 2 if l < 15 else (3 if l < 20 else 4)
	return n


func skill_points_spent() -> int:
	var n := 0
	for id in skills:
		n += int(skills[id])
	return n


func skill_points_free() -> int:
	return skill_points_total() - skill_points_spent()


func skill_rank(id: StringName) -> int:
	return int(skills.get(id, 0))


func skill_by_id(id: StringName) -> SkillData:
	if subclass:
		for n in subclass.skills:
			if n.id == id:
				return n
	return null


## The skill that teaches this ability, or null if it unlocks by level alone.
func skill_for(a: AbilityData) -> SkillData:
	if subclass and a:
		for n in subclass.skills:
			if n.ability and n.ability.id == a.id:
				return n
	return null


## Why a point can't go into this skill right now ("" = it can).
func why_not_raise(n: SkillData) -> String:
	if n == null or skill_by_id(n.id) != n:
		return "Not on your path"
	if skill_rank(n.id) >= n.max_rank:
		return "Mastered"
	var missing := missing_parents(n)
	if not missing.is_empty():
		return "Learn %s first" % " and ".join(missing)
	if level < n.level_for_next(skill_rank(n.id)):
		return "Needs level %d" % n.level_for_next(skill_rank(n.id))
	if skill_points_free() < 1:
		return "No skill points left"
	return ""


## Names of the skills above this one that still have no point in them.
func missing_parents(n: SkillData) -> PackedStringArray:
	var out := PackedStringArray()
	for id in n.requires:
		if skill_rank(id) < 1:
			out.append(skill_by_id(id).display_name)
	return out


## Points in the skill that teaches this ability: abilities get better at 5 and at 10.
func ability_rank(a: AbilityData) -> int:
	var n := skill_for(a)
	return skill_rank(n.id) if n else 0


func raise_skill(n: SkillData) -> bool:
	if why_not_raise(n) != "":
		return false
	skills[n.id] = skill_rank(n.id) + 1
	changed.emit()
	return true


func reset_skills() -> void:
	skills.clear()
	changed.emit()


## Take saved ranks, keeping only what the rules allow. If more points were spent
## than the level gives, they all come back to be spent again.
func load_skills(saved: Dictionary) -> void:
	skills.clear()
	if subclass == null:
		return
	for n in subclass.skills:
		var r := clampi(int(saved.get(n.id, saved.get(String(n.id), 0))), 0, mini(n.max_rank, level - n.required_level + 1))
		if r > 0 and missing_parents(n).is_empty():
			skills[n.id] = r
	if skill_points_free() < 0:
		skills.clear()


func ability_unlocked(a: AbilityData) -> bool:
	return ability_lock(a) == ""


## Why an ability is still locked ("" = it isn't).
func ability_lock(a: AbilityData) -> String:
	if level < a.unlock_level:
		return "Unlocks at level %d" % a.unlock_level
	var n := skill_for(a)
	if n and skill_rank(n.id) < 1:
		return "Learn it in your skill tree"
	return ""


## The hotbar, in slot order: the class's three abilities, then the subclass's.
func abilities() -> Array[AbilityData]:
	var out: Array[AbilityData] = []
	out.append_array(class_data.abilities)
	if subclass:
		out.append_array(subclass.abilities)
	return out


# --- Subclass ----------------------------------------------------------------------

## At the choosing level with no subclass yet.
func can_choose_subclass() -> bool:
	return subclass == null and level >= Subclasses.CHOOSE_LEVEL


## Why this subclass can't be taken right now ("" = it can).
func why_not_subclass(s: SubclassData) -> String:
	if s == null:
		return "No such path"
	if s.primary_class != class_data.id:
		return "Belongs to another class"
	if not s.available:
		return "Coming later"
	if subclass != null:
		return "You already follow a path"
	if level < Subclasses.CHOOSE_LEVEL:
		return "Unlocks at level %d" % Subclasses.CHOOSE_LEVEL
	return ""


## Set the subclass without any checks (loading a save, copying a friend).
func set_subclass(s: SubclassData) -> void:
	if s != subclass:
		skills.clear()
	subclass = s
	changed.emit()


## Take a subclass if the rules allow. Returns "" or the reason it can't.
func choose_subclass(s: SubclassData) -> String:
	var why := why_not_subclass(s)
	if why == "":
		set_subclass(s)
	return why


## Give the path up (for a future re-pick: a rare item, New Game+...).
func clear_subclass() -> void:
	subclass = null
	skills.clear()
	changed.emit()


## A stat from worn gear (base stats + bonus rolls).
func _gear(stat_name: String) -> float:
	return gear.stat_total(stat_name) if gear else 0.0
