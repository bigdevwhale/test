extends RefCounted
## Set the resting position of the palms on the already clothed thighs.
## Millimetres to lower the left and right wrist for each summer, autumn and
## winter body, measured in tests/wardrobe_lap.gd. Negative values lift a
## buried finger clear of the fabric. Children use their own original pose.
const WRISTS:=[
	[
		-1,-6, 1,0, 9,7, -2,-1, 8,8, 1,0, -5,-3, -4,-6,
		2,-1, 8,11, 1,-1, 2,-2, -2,3, 7,8, 11,11, -2,-8,
		7,10, -6,-9, -15,-6, 1,1, 1,0, 4,3, -3,-1, 7,4
	],[
		3,0, 1,1, 10,7, 9,10, 8,9, 1,0, 6,4, 7,7,
		2,-1, 4,7, 0,-1, 1,-3, 15,6, 7,8, 10,6, 3,-1,
		7,10, -6,-8, 9,11, 11,9, 0,-2, 3,-1, -2,0, 11,8
	],[
		-4,-2, -5,1, 6,0, 8,9, 6,-5, -4,-8, 9,-1, 10,13,
		-7,-9, 3,5, -3,1, -2,-4, 10,11, 2,6, 5,9, -4,-2,
		3,6, -8,-13, 17,14, 9,12, -11,-9, -4,4, -6,-11, 5,3
	]
]

# Palm inclination in degrees. A padded hem supports the heel of the hand
# higher than the knee under its fingertips. Draped wool has a gentler fall.
const TILT:=[
	[0,0,0,4,0,1,0,0,6,0,3,0,0,1,0,0,0,5,0,0,6,4,0,1],
	[0,0,0,1,0,1,10,13,6,5,3,0,0,1,0,0,0,5,8,13,7,4,1,0],
	[0,0,3,1,9,1,9,17,5,4,17,0,0,5,4,0,0,4,0,17,5,16,0,0]
]

static func point(y:Color,z:Color,p:Vector3)->Vector2:
	return Vector2(y.r*p.x+y.g*p.y+y.b*p.z+y.a,z.r*p.x+z.g*p.y+z.b*p.z+z.a)

static func apply(skin:Image,joints:PackedVector3Array,people:int,seasons:int,walk:int,stand:int,sit:int)->void:
	if people!=28 or seasons!=3:return
	var rows:=walk+stand+sit+4
	for season in seasons:
		for k in 24:
			var person:=people*season+k
			var first:=person*rows+walk+stand+2
			for hand in 2:
				var drop:float=WRISTS[season][2*k+hand]*.001
				var tilt:=deg_to_rad(float(TILT[season][k]))
				if is_zero_approx(drop) and is_zero_approx(tilt):continue
				var palm_c:=cos(tilt)
				var palm_s:=sin(tilt)
				var x:=3*(7+8*hand)+1
				var elbow:=joints[8*person+3*hand+1]
				var wrist:=joints[8*person+3*hand+2]
				for row in range(first,first+sit+1):
					# Rotate the entire forearm around the unchanged elbow.
					# Translate the hand with its wrist, then turn the palm
					# around that pivot. This same pose blends into and
					# out of both the sit transition and any later hand IK.
					var y:=skin.get_pixel(x,row)
					var z:=skin.get_pixel(x+1,row)
					var anchor:=point(y,z,elbow)
					var arm:=point(y,z,wrist)-anchor
					var near_y:=arm.x-drop
					var near_z:=sqrt(maxf(.0001,arm.length_squared()-near_y*near_y))
					var target:=Vector2(near_y,near_z)
					var angle:=arm.angle_to(target)
					var c:=cos(angle)
					var s:=sin(angle)
					var next_y:=y*c-z*s
					var next_z:=y*s+z*c
					next_y.a+=anchor.x*(1.-c)+anchor.y*s
					next_z.a+=anchor.y*(1.-c)-anchor.x*s
					skin.set_pixel(x,row,next_y)
					skin.set_pixel(x+1,row,next_z)
					y=skin.get_pixel(x+3,row)
					z=skin.get_pixel(x+4,row)
					var pin:=point(y,z,wrist)
					var hand_y:=y*palm_c-z*palm_s
					var hand_z:=y*palm_s+z*palm_c
					hand_y.a+=pin.x*(1.-palm_c)+pin.y*palm_s-drop
					hand_z.a+=pin.y*(1.-palm_c)-pin.x*palm_s+near_z-arm.y
					skin.set_pixel(x+3,row,hand_y)
					skin.set_pixel(x+4,row,hand_z)
