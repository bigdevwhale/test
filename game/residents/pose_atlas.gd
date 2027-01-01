extends RefCounted
## Godot evaluates the vertex shader once at the previous MultiMesh offset
## and once at the current offset to generate the velocity buffer. A single
## writable state row would give both invocations today's head and hands.
## Alternate banks and put the physical row in INSTANCE_CUSTOM.x. The old
## instance then retains the old pose even when draw order changes.
var image:Image
var capacity:int
var base:=0
var frame:=-1
var keep_history:=true
var current:={}
var previous:={}

func _init(width:int,size:int)->void:
	capacity=size
	image=Image.create(width,2*size+1,false,Image.FORMAT_RGBAF)

func begin(draw:int)->void:
	# Several passes (camera cuts, screenshots) can share one drawn frame.
	if draw!=frame:
		base=capacity-base if keep_history and frame>=0 else 0
		frame=draw
		var swap:=previous
		previous=current
		current=swap
	current.clear()

func focus(row:int,id:int,target:Vector2,dt:float)->Vector2:
	# Look around at a different speed than nodding. Body and eye movement
	# already have their own timing. Only limit sudden changes introduced
	# by a new gesture or a prop, leaving lip and eyelid timing unchanged.
	if id==-1:return target
	var before:int=previous.get(id,0)
	current[id]=row
	if before==0 or dt<=.0 or dt>.18:return target
	var last:Color=image.get_pixel(1,before)
	var d:=target-Vector2(last.r,last.g)
	var delta:=Vector2(d.x/4.15,d.y/2.93)
	return Vector2(last.r,last.g)+d*minf(1.,dt/maxf(.0001,delta.length()))
