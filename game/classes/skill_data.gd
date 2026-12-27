class_name SkillData
extends Resource
## One medallion in a path's skill tree. You put points into it, up to `max_rank`.
## A skill either teaches an ability (rank 1 learns it, later ranks make it
## better) or is a passive that grows with every rank. Skills don't run code of
## their own: they add modifiers, the same named numbers talents use.

## Permanent ID used by saves. Never change it.
@export var id := &"skill_unnamed"
@export var display_name := "Skill"
## What it does. "{0}", "{1}"... are filled in from `amounts` for the rank shown.
@export_multiline var description := ""
## Icon file: res://assets/ui/skills/<icon>.svg (abilities use their own icon).
@export var icon := ""
@export var max_rank := 5
@export var required_level := 10
## The skill that needs at least one point first ("" = none).
@export var requires := &""
## Where it sits in the tree: column 0-2, row 0-4.
@export var column := 1
@export var row := 0
## The ability it teaches, if any.
@export var ability: AbilityData
## Modifier name -> amount PER RANK. Names ending in "_mult" are shares
## (0.03 = +3% a rank, -0.05 = 5% less a rank); the others simply add up.
## On a skill with an ability, rank 1 teaches it and these start at rank 2.
@export var mods := {}
## Numbers for the description: [value at rank 1, added by each further rank].
@export var amounts: Array[Vector2] = []


## How many times `mods` counts at this rank.
func steps(rank: int) -> int:
	return maxi(0, rank - 1) if ability else maxi(0, rank)


func text_at(rank: int) -> String:
	var out := description
	for i in amounts.size():
		var v := amounts[i].x + amounts[i].y * (maxi(rank, 1) - 1)
		out = out.replace("{%d}" % i, String.num(v, 2).trim_suffix(".0"))
	return out
