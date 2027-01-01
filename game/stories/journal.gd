extends RefCounted
## step 0 is a fresh reel. At 1,3,5,7 and 8 a page is still waiting for the
## reader. A completed exercise survives quitting even before choosing a line.
const Program=preload("res://game/stories/program.gd")
const TASKS:=[2,4,6]
const LETTERS:=[1,3,5,7,8]
const DONE:=9
var rolls:={}
var active:=""
var selected:="plate"
var watched:=false
# The letter is kept independently of the compass. Choosing an ordinary
# destination must never reset a reel or erase the decision at the pier.
var opened:=false
var pier:=false
var cut:=-1
var aligned:=false
const MIXED:=[2,0,3,1]
const TOGETHER:=[0,1,2,3]
var order:Array=MIXED.duplicate()
var developed:=false
# After the show: the route to the old window, and the answer behind it.
var sill:=false
var knocked:=false
# Remarks by neighbours about the film club. Only their short ids are kept.
var heard:=[]

func _init()->void:
	restore({})

static func digit(v:Variant,highest:int,fallback:int)->int:
	if (v is float or v is int) and is_finite(v) and v>=0 and v<=highest and int(v)==v:return int(v)
	return fallback

func restore(data:Dictionary)->void:
	rolls.clear()
	for id:String in Program.IDS:
		var state:Dictionary=data[id] if data.get(id) is Dictionary else {}
		var step:=digit(state.get("step"),DONE,0)
		var a:=digit(state.get("a"),1,-1)
		var b:=digit(state.get("b"),1,-1)
		var end:=digit(state.get("print"),3,-1)
		# Return malformed choices to the decision itself instead of inventing an outcome.
		if a<0:step=mini(step,3)
		if b<0:step=mini(step,7)
		if step<=3:a=-1
		if step<=7:b=-1
		if step==DONE:end=2*a+b
		rolls[id]={"step":step,"a":a,"b":b,"print":end}
	active=data.active if data.get("active") is String and rolls.has(data.active) and rolls[data.active].step<DONE else ""
	selected=data.selected if data.get("selected") is String and rolls.has(data.selected) else "plate"
	watched=data.get("watched") is bool and data.watched and unlocked()
	opened=data.get("opened") is bool and data.opened
	pier=data.get("pier") is bool and data.pier and unlocked() and active==""
	cut=digit(data.get("cut"),1,-1) if unlocked() else -1
	aligned=cut>=0 or (unlocked() and data.get("aligned") is bool and data.aligned)
	order=MIXED.duplicate()
	if watched and data.get("contact") is Array and data.contact.size()==4:
		var prints:=[]
		for value in data.contact:
			var k:=digit(value,3,-1)
			if k<0 or prints.has(k):break
			prints.append(k)
		if prints.size()==4:order=prints
	developed=watched and order==TOGETHER and data.get("developed") is bool and data.developed
	# A print developed by an earlier version has already been received.
	knocked=watched and (developed or (data.get("knocked") is bool and data.knocked))
	sill=epilogue() and active=="" and not pier and data.get("sill") is bool and data.sill
	heard=[]
	if data.get("heard") is Array:
		for id in data.heard:
			if id is String and id.length()<24 and heard.size()<64 and not heard.has(id):heard.append(id)

func checkpoint()->Dictionary:
	var data:=rolls.duplicate(true)
	data.active=active
	data.selected=selected
	data.watched=watched
	data.opened=opened
	data.pier=pier
	data.cut=cut
	data.aligned=aligned
	data.contact=order.duplicate()
	data.developed=developed
	data.sill=sill
	data.knocked=knocked
	data.heard=heard.duplicate()
	return data

func swap_prints(a:int,b:int)->bool:
	if not watched or developed or a==b or a<0 or a>=4 or b<0 or b>=4:return false
	var first:int=order[a]
	order[a]=order[b]
	order[b]=first
	return true

func found()->int:
	var count:=0
	for entry:Dictionary in rolls.values():
		if entry.print>=0:count+=1
	return count

func unlocked()->bool:return found()==Program.IDS.size()

func decisions()->Dictionary:
	var result:={}
	for id:String in Program.IDS:
		var v:int=rolls[id].print
		if v>=0:result[id]=[v>>1,v%2]
	return result

func mark(id:String)->void:
	if not rolls.has(id):return
	selected=id
	pier=false
	sill=false
	active=id if rolls[id].step<DONE else ""

func pause()->void:
	active=""
	pier=false
	sill=false

func begun()->bool:
	for id:String in Program.IDS:
		if at(id)>0:return true
	return active!="" or unlocked()

func screening_route()->bool:
	if not unlocked():return false
	active=""
	sill=false
	pier=true
	return true

## The film is over, but nobody has collected the grandfather's photograph.
func epilogue()->bool:return watched and not developed

func window_route()->bool:
	if not epilogue():return false
	active=""
	pier=false
	sill=true
	return true

func answer()->bool:
	if not watched or knocked:return false
	knocked=true
	sill=false
	return true

func splice(which:int)->bool:
	if not unlocked() or which not in [0,1]:return false
	cut=which
	aligned=true
	return true

func at(id:String)->int:
	return rolls[id].step if rolls.has(id) else -1

func site(id:String)->int:
	var step:=at(id)
	if step<=3:return 0
	if step<=5:return 1
	return 2

func resume(id:String)->void:
	if not rolls.has(id) or at(id)==DONE:return
	mark(id)
	if at(id)==0:rolls[id].step=1

func solved(id:String)->bool:
	if id!=active or at(id) not in TASKS:return false
	rolls[id].step+=1
	return true

func read_page(id:String,pick:=-1)->bool:
	if id!=active or at(id) not in LETTERS:return false
	var record:Dictionary=rolls[id]
	if record.step in [3,7]:
		if pick not in [0,1]:return false
		if record.step==3:record.a=pick
		else:record.b=pick
	record.step+=1
	if record.step==DONE:
		record.print=2*record.a+record.b
		active=""
	return true

func restart(id:String)->void:
	if not rolls.has(id) or at(id)!=DONE:return
	# Keep the last complete cut for the bonus screening until the new one is finished.
	mark(id)
	rolls[id].merge({"step":0,"a":-1,"b":-1},true)
	active=id

func page(id:String,part:=-1)->Array:
	var entry:Dictionary=rolls[id]
	return Program.page(id,entry.step if part<0 else part,entry.a,entry.b)

func readable(id:String)->Array[int]:
	var pages:Array[int]=[]
	for p:int in LETTERS:
		if p<=at(id):pages.append(p)
	return pages
