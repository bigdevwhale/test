extends "res://game/commercial.gd"
## Individual buildings and garden plots. The park, spring boardwalk,
## swimming pool, sanatorium and existing shops have independent builders.
const Homes = preload("res://game/streets/gorky_street_homes.gd")
const Yards = preload("res://game/streets/gorky_street_gardens.gd")
const Blocks = preload("res://game/streets/gorky_street_blocks.gd")
const Zavarykina = preload("res://game/streets/zavarykina.gd")
const Moryakova = preload("res://game/streets/moryakova.gd")
const NorthSide = preload("res://game/streets/north_side.gd")

var homes: Homes
var yards: Yards
var blocks: Blocks
var zavarykina: Zavarykina
var moryakova: Moryakova
var north_side: NorthSide
var partitions := []
var outbuildings := []
var grounds := []


func start() -> void:
	materials(31132553)
	if not t.mats.has("av_skin"):
		var sheet := ShaderMaterial.new()
		sheet.shader=preload("res://game/sh/avenues_skin.gdshader")
		t.mats.av_skin=sheet
	homes=Homes.new(t,range_end)
	yards=Yards.new(t,range_end)
	blocks=Blocks.new(t,range_end)
	zavarykina=Zavarykina.new(t,range_end)
	zavarykina.beds=Yards.BEDS.new(t)
	zavarykina.dice.seed=24966070
	moryakova=Moryakova.new(t,range_end)
	moryakova.start()
	moryakova.beds=Yards.BEDS.new(t)
	moryakova.dice.seed=24966059
	north_side=NorthSide.new(t,range_end)
	north_side.beds=Yards.BEDS.new(t)
	north_side.dice.seed=31132766


func replace_house(b: Dictionary) -> bool:
	if not b.has("gorky_street"):return zavarykina.owns(b) or moryakova.owns(b) or north_side.owns(b)
	var record: Dictionary=b.gorky_street
	if record.has("walls"):
		blocks.assemble(b)
		grounds.append(b)
	else:
		homes.assemble(record)
		yards.assemble(record)
		for next in record.get("additional",[]):
			homes.assemble(next)
			yards.assemble(next)
		partitions.append_array(record.get("partitions",[]))
		outbuildings.append_array(record.get("sheds",[]))
	return true


func finish() -> void:
	for row in outbuildings:
		var frame_ := yards.origin(row[0],row[1])
		if row[1]<31.5 or row[1]>62.:frame_=frame_.rotated_local(U,PI)
		homes.shed(row,frame_)
	if not partitions.is_empty():yards.partitions(partitions)
	yards.grounds(grounds)
	yards.display()
	blocks.display()
	zavarykina.dice.seed=24966070
	zavarykina.street()
	moryakova.dice.seed=24966059
	moryakova.street()
	north_side.dice.seed=31132766
	north_side.street()
