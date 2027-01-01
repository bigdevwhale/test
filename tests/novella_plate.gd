extends RefCounted
## Script the same camera movements, detents and exposures as the player.
const ANGLES:=[Vector2(-13.,5.7),Vector2(11.,-7.2),Vector2(10.,-8.5)]
const STEPS:=[0,7,9]

func frames(instrument,count:int)->void:
	for i in count:
		instrument.tick(1./60.)

func click(instrument,button:=MOUSE_BUTTON_LEFT,pressed:=true)->void:
	var event:=InputEventMouseButton.new()
	event.button_index=button
	event.pressed=pressed
	instrument.handle(event)

func key(instrument,code:Key,pressed:bool)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=pressed
	instrument.handle(event)

func motion(instrument,pixels:Vector2)->void:
	var event:=InputEventMouseMotion.new()
	event.relative=pixels
	instrument.handle(event)

func aim(instrument,index:int,weight:=1.)->void:
	var ratio:float=.00082*instrument.camera.fov/45.
	motion(instrument,ANGLES[index]*deg_to_rad(1.)*weight/ratio)

func dial(instrument,count:int)->void:
	for i in count:
		click(instrument,MOUSE_BUTTON_WHEEL_UP)
		frames(instrument,3)
	frames(instrument,18)

func pose(instrument,index:int)->void:
	frames(instrument,40)
	aim(instrument,index,.74)
	dial(instrument,[0,4,5][index])

func exercise(instrument,index:int)->bool:
	var count:=[0]
	instrument.solved.connect(func()->void:count[0]+=1)
	frames(instrument,34)
	click(instrument)
	click(instrument,MOUSE_BUTTON_LEFT,false)
	frames(instrument,44)
	if count[0]!=0 or instrument.exposed>=0.:return false
	key(instrument,KEY_SPACE,true)
	key(instrument,KEY_SPACE,false)
	frames(instrument,19)
	if not instrument.comparing:return false
	aim(instrument,index)
	if index>0:
		frames(instrument,5)
		click(instrument)
		frames(instrument,40)
		if instrument.exposed>=0.:return false
	dial(instrument,STEPS[index])
	frames(instrument,5)
	if not instrument.match_view:return false
	click(instrument)
	click(instrument,MOUSE_BUTTON_LEFT,false)
	frames(instrument,120)
	if count[0]!=0:return false
	if index==2:
		frames(instrument,120)
		if count[0]!=0:return false
		click(instrument)
		motion(instrument,Vector2(0.,80.))
		click(instrument,MOUSE_BUTTON_LEFT,false)
		if instrument.margin<=0. or instrument.margin>=1.:return false
		key(instrument,KEY_SPACE,true)
		frames(instrument,55)
		key(instrument,KEY_SPACE,false)
	frames(instrument,200)
	click(instrument)
	frames(instrument,6)
	return count[0]==1
