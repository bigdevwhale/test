extends "res://game/streets/krasnokamskaya.gd"
## Street dispatcher for both world tiles.

func replace_house(original: Dictionary) -> bool:
	if not original.has("vah"):return false
	var key: String = original.vah
	if not model_sites.has(key):return false
	var b: Dictionary = model_sites[key]
	dice.seed = int(b.id)
	wear.seed = int(b.id)^1972
	match key:
		"mk1":_m_row(b)
		"kr4":_kr_lux(b)
		"kr6":_kr_windows(b)
		"kr8","kr8b":_kr_pavilion(b)
		"v3","v5","v6","h7","h9","kr5":_v_apartments(b)
		"h7a":_h_wings(b)
		"v1":_v_worker(b)
		"v4":_v_fire(b)
		"v10":_v_station(b)
		"v12":_v_shifa(b)
		"h2":_h_green(b)
		"h6":_h_brick(b)
		"h12":_h_discount(b)
		"h12b":return model_sites.has("h12")
		"s54":_v_bank(b)
		"sh40a":_sh_kiosk(b)
		"sh41a","sh53b":_sh_corner_house(b)
		"sh53a":_sh_substation(b)
		"gar53":_sh_garages(b)
		"sh55":_sh_school(b)
		"sh68":_sh_tower(b)
		_:
			if key in SH_WINGS:_sh_low(b)
			elif key in V_WALL:_sh_slab(b)
			else:return _gubkina(b)
	verges(b)
	return true
