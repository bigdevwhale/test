extends "res://game/commercial.gd"
## Kutuzova and Zavarykina. Street-facing bays and courtyard stairwells
## have independent spacing. See the orientation notes in docs/kutuzova.md.

const Public = preload("res://game/streets/kutuzova_public.gd")
const OldHouses = preload("res://game/streets/kutuzova_villas.gd")
const Street = preload("res://game/streets/kutuzova_walk.gd")
const Avenue = preload("res://game/streets/avenues.gd")
const CIVIC := ["K3","K3a","K6","K13","K14","K14w","K16a","K21","K21b","Z5","Z13a"]

const Flats = preload("res://game/streets/kutuzova_flats.gd")
const Courts = preload("res://game/streets/kutuzova_courts.gd")

var flats: Flats
var court_facades: Courts
var public_builder: Public
var old_builder: OldHouses
var walks: Street
var pollards := []
var globes := []


func start() -> void:
	materials(1961)
	flats=Flats.new(t,range_end)
	court_facades=Courts.new(t,range_end)
	public_builder=Public.new(t,range_end)
	old_builder=OldHouses.new(t,range_end)
	walks=Street.new(t,range_end)


func replace_house(b: Dictionary) -> bool:
	if not b.has("kutuzova"):return false
	var tag: String=b.kutuzova.tag
	var plan := b.duplicate()
	plan.avenue=b.kutuzova
	# Previously baked tiles contain provisional counts for several
	# back-court houses. Keep these records usable until the next bake.
	match tag:
		"K21a":plan.lv=3
		"K22a":plan.lv=6
		"K5","K7":plan.lv=4
		"Z2a":plan.lv=6
		"Z4a":plan.lv=6
		"Z13a":plan.lv=2
	if tag in CIVIC:
		public_builder.build(plan)
	elif Courts.COURTS.has(tag):
		court_facades.build(plan)
	elif Flats.FLATS.has(tag):
		flats.build(plan)
	else:
		old_builder.build(plan)
	walks.outside(plan)
	for row in plan.avenue.get("pollards",[]):
		var mid := t.gy(row[0],row[1])
		pollards.append(Transform3D(Basis(U,mid.x*.832+mid.z),mid).scaled_local(Vector3.ONE*row[2]))
	for row in plan.avenue.get("globes",[]):globe(t.gy(row[0],row[1]),row[2])
	return true


func finish() -> void:
	court_facades.display()
	flats.display()
	old_builder.display()
	if not globes.is_empty():t.many(t.hedge,globes,[],150.)
	if not pollards.is_empty():
		var shared := Avenue.new(t,range_end)
		for k in 6:
			var row := []
			for i in range(k,pollards.size(),6):row.append(pollards[i])
			t.many(t.shape(shared.linden.bind(k)),row,[],119.,true)


# Clipped head on one limed stem, after the limes of Tukaya 5.
func globe(p: Vector3,size: float) -> void:
	var f := Transform3D(Basis(U,p.x*1.7+p.z),p).scaled_local(Vector3.ONE*size)
	var bark := Color("6b5948")
	var top := f*Vector3(.05,2.05,.02)
	rod(f*Vector3(0,-.2,0),f*Vector3(.01,.82,0),.15*size,Color("dfded2"),"av_bark",10,.118*size)
	rod(f*Vector3(.01,.8,0),top,.118*size,bark,"av_bark",10,.094*size)
	for i in 5:
		var out := Basis(U,i*TAU/5.+.4).x
		rod(top-U*.1,top+f.basis*(out*.5+U*.5),.05*size,bark,"av_bark",6,.02*size)
	obstacle(p,.17*size,7)
	# The hedge cushion is centred .54 above its origin.
	globes.append(f.translated_local(Vector3(.05,1.8,.02)).scaled_local(Vector3(1.5,1.45,1.5)))
	for i in 6:
		var out := Basis(U,i*TAU/6.).x
		globes.append(f.translated_local(Vector3(.05,2.1,.02)+out*.4+U*(.2 if i%2 else -.16)).rotated_local(U,i*1.9).scaled_local(Vector3(.95,.98,.95)))
