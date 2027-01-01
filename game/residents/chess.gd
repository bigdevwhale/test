extends RefCounted
## Existing pavilion tables, from promenade.shell(). The other diagonal
## stays empty for the player, who can still sit beside a game.
const Game=preload("res://game/residents/chess_match.gd")
const ChessSet=preload("res://game/residents/chess_set.gd")
const U:=Vector3.UP
const ACTORS:=[[14,9,1,7],[18,11,12,2]]
const TITLE:="Шахматный павильон"
var owners:={}
var benches:=PackedVector2Array()
var people:=[]
var games:Array[Game]=[]
var tables:Array[Transform3D]=[]
var kits:={}
var profiles:={}
var last_tick:=PackedInt32Array([-1,-1])

func build(p)->void:
	reset()
	people.clear()
	owners.clear()
	games.clear()
	tables.clear()
	benches.clear()
	var town=p.player.town
	var centre:=Transform3D(Basis(U,-.59),town.gy(624,113))
	for i in 2:
		var s:=2.*i-1.
		var table:=centre.translated_local(Vector3(s*3.473,.067,s*2.033))
		tables.append(table)
		games.append(Game.new(i))
		var priority:=.177 if i==0 else .342
		for side in 2:
			var direction:=table.basis.z*(2.*side-1.)
			var seat:=table.origin-direction*Game.SEAT
			var root:=seat+direction*Game.ADVANCE
			var other=people[-1] if side==1 else null
			var a=p.neighbour(Vector2(root.x,root.z),Vector2(direction.x,direction.z),"chess",
				ACTORS[i][side*2],ACTORS[i][side*2+1],priority,false,other)
			a.size=Game.SIZE
			a.eyes_high=p.models.heights[a.kind]*a.size*.921
			a.seat=true
			a.sit=1.
			a.y=table.origin.y
			a.job="chess"
			owners[a.uid]=people.size()
			people.append(a)
			benches.append(Vector2(seat.x,seat.z))

func occupied(point:Vector2)->bool:
	for i in benches.size():
		if not people[i].off and point.distance_squared_to(benches[i])<.11:return true
	return false

func check(p,a)->bool:
	if not owners.has(a.uid):return false
	var index:int=owners[a.uid]
	# Custom stools have no Y field. The checked centre of the pavilion
	# disc is three millimetres below the foot of the table.
	if absf(p.height(benches[index])-a.y)>.064:return false
	for b:Dictionary in p.player.town.d.benches:
		if b.get("custom",false) and Vector2(b.x,b.z).distance_squared_to(benches[index])<.0004:
			return Vector2(b.dx,b.dz).dot(a.facing)>.992
	return false

func info(uid:int)->Dictionary:
	if not owners.has(uid):return {}
	var index:int=owners[uid]
	var i:=index>>1
	var game:=games[i]
	var mid:=tables[i].origin
	return {"title":TITLE,"table":i,"side":index&1,"position":Vector2(mid.x,mid.z),
		"phase":game.phase,"ply":game.ply,"move":game.record[game.ply] if game.active>=0 else ""}

func update(p,a,dt:float)->void:
	a.pace=.0
	a.run=.0
	a.look=a.home
	var i:=int(owners[a.uid])>>1
	if last_tick[i]!=p.models.tick:
		last_tick[i]=p.models.tick
		games[i].advance(people[i*2],people[i*2+1],dt)

func draw(p,a,style:Dictionary,distance_squared:float,_dt:float)->void:
	var index:int=owners[a.uid]
	var i:=index>>1
	if distance_squared<3600.:
		var kit:ChessSet=kits.get(i)
		if not kit:
			kit=ChessSet.new()
			kit.profiles=profiles
			p.models.root.add_child(kit)
			kit.transform=tables[i]
			kits[i]=kit
		kit.range_squared=minf(kit.range_squared,distance_squared)
	# Torso twist is applied above the hips by the arm solver. The stool
	# does not rotate away from the table when a visitor greets the player.
	a.body_yaw=.0
	if distance_squared<3600.:
		games[i].pose(style,index&1,p.models.heights[a.kind])
	else:style.mode="sit"

func finish()->void:
	for i in kits.keys():
		var kit:ChessSet=kits[i]
		if kit.range_squared==INF:
			kit.queue_free()
			kits.erase(i)
		else:kit.display(games[i])

func reset()->void:
	for kit:ChessSet in kits.values():
		if is_instance_valid(kit):kit.queue_free()
	kits.clear()
	last_tick.fill(-1)
	for game:Game in games:game.attention=Vector2.ZERO
