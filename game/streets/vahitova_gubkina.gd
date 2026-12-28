extends "res://game/streets/vahitova_fahretdina.gd"

func _gubkina(b: Dictionary) -> bool:
	if b.has("rz_plot"):
		_rz_house(b)
		return true
	match b.ks:
		"rz16":_ly_green(b)
		"rz15":_ly_bay(b)
		"zem15":_ly_timber(b)
		"nik14":_ly_corner(b)
		"o26":_near_osipenko(b)
		"gon1":_gn_office(b)
		"gon3","gon5":_gn_pair(b)
		"k15s":_ky_post_annex(b)
		"k15g":_ky_post_garage(b)
		"k19a","k19g":_ky_l10_yard(b)
		"k20u":_ky_rear18(b)
		"k20a":_ky_mangust(b)
		"mor10":_m5_school(b)
		"mor10a":_m5_yardwing(b)
		"gu59":_gu_school3(b)
		"ag2":_gu_ukk(b)
		"sc8":_gu_school9(b)
		"sh65":_gu_rodnichok(b)
		"na14":_gu_pchelka(b)
		"na12":_gu_clinic(b)
		"na12s":_gu_day_unit(b)
		"ag4":_gu_dorm(b)
		"ag46":_gu_link(b)
		"ag6":_gu_rubin(b)
		"ag6a":_gu_rubin_annex(b)
		"ag23":_gu_training(b)
		"ag12":_gu_court(b)
		"ag14":_gu_engine_house(b)
		"ag14h":_gu_rear_shed(b)
		"ag13":_gu_green(b)
		"sc2":_gu_workshop(b)
		"ag15s":_gu_service15(b)
		"ag17":_gu_ag17(b)
		"sc9":_gu_sc9(b)
		"st1":_gu_stad1(b)
		"st3":_gu_stad3(b)
		_:
			if b.ks in GU_FLATS:_gu_flat(b)
			else:return false
	return true
