extends "res://game/streets/kuibysheva_junction.gd"
## Individual sites on Kuybysheva and Shashina. Static building geometry,
## doorways and walkable steps all use the same local datum as the terrain.

func start() -> void:
	super.start()
	market_materials()

func replace_house(b: Dictionary) -> bool:
	if not b.has("ks"):return false
	var key: String = b.ks
	if key=="l13":return model_sites.has("k21")
	dice.seed = int(b.id)
	wear.seed = int(b.id)^1962
	if HOMES.has(key):home(b)
	elif CLASSIC.has(key):historic(b)
	elif not commerce(b):return false
	surroundings(b)
	pollards(b)
	return true
