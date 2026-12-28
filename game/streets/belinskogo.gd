extends "res://game/streets/belinskogo_kosmos.gd"
## South road landmarks and the blocks around Stepnaya. A map from before the address pass
## continues to use the ordinary district geometry.

const Stepnaya = preload("res://game/streets/avenues_stepnaya.gd")
const Sadrieva = preload("res://game/streets/sadrieva.gd")
var stepnaya: Stepnaya
var sadrieva: Sadrieva


func start() -> void:
	materials(19640809)
	stepnaya=Stepnaya.new(t,range_end)
	sadrieva=Sadrieva.new(t,range_end)
	if not t.mats.has("av_skin"):
		var sheet:=ShaderMaterial.new()
		sheet.shader=preload("res://game/sh/avenues_skin.gdshader")
		t.mats.av_skin=sheet
	if not t.mats.has("av_glass"):
		var glass:=ShaderMaterial.new()
		glass.shader=preload("res://game/sh/avenues_glass.gdshader")
		t.mats.av_glass=glass


func replace_house(b: Dictionary) -> bool:
	if not b.has("bel") or not b.has("bel_frame"):return false
	dice.seed=int(b.id)
	match b.bel:
		"step":
			if not b.has("step"):return false
			var plan:=b.duplicate()
			plan.avenue=b.step
			stepnaya.build(plan)
		"sc":
			if not b.has("scourts"):return false
			var sc_plan:=b.duplicate()
			if b.scourts.has("sections"):
				for group: Dictionary in b.scourts.sections:
					sc_plan.y=group.y
					sc_plan.avenue={"tag":b.scourts.tag,"walls":group.walls}
					sadrieva.build(sc_plan)
			else:
				sc_plan.avenue=b.scourts
				sadrieva.build(sc_plan)
		"nik":church(b)
		"utt":utt(b)
		"kos":kosmos(b)
		"shop":grocery(b)
		_:return false
	return true


func finish() -> void:
	stepnaya.display()
	sadrieva.display()
