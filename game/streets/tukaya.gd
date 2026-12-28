extends "res://game/streets/tukaya_estates.gd"
## Street entrance from the central grid and the outer district pass.
## Both wings of the corner at Gagarina 42 are drawn as one building.

func replace_house(original: Dictionary) -> bool:
	if not original.has("tuk"):return false
	var key: String = original.tuk
	if not model_sites.has(key):return false
	var b: Dictionary = model_sites[key]
	dice.seed = int(b.id)
	wear.seed = int(b.id)^1963
	if T_HOMES.has(key):_t_home(b)
	elif T_SMALL.has(key):_t_two_storey(b)
	elif key in ["t30","t33"]:_t_walk_block(b)
	elif key=="g42" and model_sites.has("t33"):return true
	elif T_GARDENS.has(key) or key in ["t7","t9"]:_t_institution(b)
	elif key=="t5":_t_five(b)
	elif key=="t34":_t_fabric(b)
	elif key=="l38a":_t_timber(b)
	elif key in ["t26a","t36","l75a"]:_t_huts(b)
	else:return false
	if key=="t5":_t_globes(b)
	else:pollards(b)
	_t_street_marks(key)
	return true
