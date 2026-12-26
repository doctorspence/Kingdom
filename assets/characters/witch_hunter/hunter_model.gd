extends "res://assets/characters/bandit/bandit_model.gd"
## A witch hunter of the Ashen Chapter: WH_hat.scn or WH_helm.scn (hunter_outfits.gd) on the shared
## skeleton. Everything else (calm crossbow at the hip, holding it in both hands) is the bandits'.


func _init() -> void:
	outfit = preload("res://assets/characters/witch_hunter/WH_hat.scn")
