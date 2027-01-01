extends RefCounted
## Fix each original run before individual street builders produce their
## architecture and collision rails. The order and paint of intact rows stay
## in their original tables. Coordinates in the second column guard against
## data from a different survey being applied by index.

# Source positions, in the same precision as the Flora batch. The third
# coordinate is the species, not the ordinal in the exported survey.
const VERGES:={
	Vector3(3797.80,846.20,4):Vector2(3796.91,841.75),
	Vector3(2260.72,-627.91,5):Vector2(2257.51,-630.19),
	Vector3(2141.89,-117.97,6):Vector2(2141.71,-115.19),
	Vector3(3228.11,562.61,6):Vector2(3234.19,557.71)
}
const POST:=Vector2(2973.99,50.89)
const SHOULDER:=Vector2(2976.99,52.69)

# Match before building either the visible cells or their collision grid.
# Keep the planting depth and painted-trunk order on sloping terrain.
static func plant(f:PackedFloat32Array,ground:Callable)->bool:
	var moves:={}
	for src:Vector3 in VERGES:
		var i:=f.find(src.x)
		while i>=0:
			if i%6==0 and i+5<f.size() and f[i+2]==src.y and f[i+3]==src.z:
				if moves.has(src):return false
				moves[src]=i
			i=f.find(src.x,i+1)
	if moves.size()!=VERGES.size():return false
	for src:Vector3 in moves:
		var p:Vector2=VERGES[src]
		var i:int=moves[src]
		f[i]=p.x
		f[i+1]+=float(ground.call(p.x,p.y))-float(ground.call(src.x,src.y))
		f[i+2]=p.y
	return true

# The wire, pole body and its collision are all built from this same point.
static func pole(local:Dictionary,install:=true)->bool:
	var lines:Array=local.get("rows",{}).get("northeast",{}).get("lower",{}).get("wires",[])
	var site:Array=[]
	for line:Array in lines:
		for p:Array in line:
			if Vector2(p[0],p[1])!=POST:continue
			if not site.is_empty():return false
			site=p
	if site.is_empty():return false
	if not install:return true
	site[0]=SHOULDER.x
	site[1]=SHOULDER.y
	return true

# Move the source anchor before the lamp mesh, pedestrian rail, lights
# and glow are built. Validate the sparse table before any write.
static func lamps(local:Dictionary,outer:Dictionary,moves:Array)->bool:
	var tables:=[local.get("lamps",[]),outer.get("lamps",[])]
	var seen:={}
	for row:Array in moves:
		if row.size()!=6:return false
		var source:=int(row[0])
		var i:=int(row[1])
		if source<0 or source>=tables.size() or i<0 or i>=tables[source].size():return false
		var key:=Vector2i(source,i)
		if seen.has(key):return false
		seen[key]=true
		var item:Array=tables[source][i]
		if item[0]!=row[2] or item[1]!=row[3]:return false
		var delta:=Vector2(row[4]-row[2],row[5]-row[3])
		if not delta.is_finite() or delta.length_squared()>64.:return false
	for row:Array in moves:
		var item:Array=tables[int(row[0])][int(row[1])]
		item[0]=row[4]
		item[1]=row[5]
	return true

static func apply(local:Dictionary,outer:Dictionary,edits:Array)->bool:
	var base:=[local,outer]
	var updates:=[]
	for revision:Array in edits:
		var table:Variant=base
		for field:Variant in revision[0]:
			if table is Array:
				var index:=int(field)
				if index<0 or index>=table.size():return false
				table=table[index]
			elif table is Dictionary and table.has(field):
				table=table[field]
			else:
				return false
		var role:String=revision[1]
		if not table is Dictionary or role not in ["gates","fences"]:return false
		var source:Array=table.get(role,[])
		var result:=[]
		var previous:=0
		for change:Array in revision[2]:
			var start:=int(change[0])
			var expected:Array=change[1]
			var stop:=start+expected.size()
			if start<previous or stop>source.size():return false
			if source.slice(start,stop)!=expected:return false
			result.append_array(source.slice(previous,start))
			result.append_array(change[2])
			previous=stop
		result.append_array(source.slice(previous))
		updates.append([table,role,result])
	# Resolve the overhead line as well before committing the lamp anchors.
	if not pole(local,false):return false
	var moved:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/plot_lamps.json"))
	if not moved is Array or not lamps(local,outer,moved):return false
	if not pole(local):return false
	for row:Array in updates:row[0][row[1]]=row[2]
	return true
