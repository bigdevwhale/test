extends "res://game/streets/avenues_murals.gd"
## Stepped city skyline on the blind end wall of Gorkogo 19 and its smaller
## echo on the wing behind it. Drawn anew from the proportions measured in the
## street panorama of May 2025, 0..12 across and metres above the plinth.

const SMOKE_BLUE := Color("76799a")
const TERRACOTTA := Color("d97e3f")
const STRAW := Color("dcc37a")

# Blue tops from left to right, then the orange towers standing in front.
const TOPS := [[0.,.74,4.92],[.74,1.45,5.08],[1.45,1.97,6.4],[1.97,4.1,5.66],[4.1,4.87,8.38],
	[4.87,7.01,5.13],[7.01,7.28,7.3],[7.28,9.07,7.42],[9.07,9.91,4.84],[9.91,10.82,6.4],[10.82,12.,5.34]]
const TOWERS := [[.74,1.45,5.08,6.25],[1.97,2.82,5.66,8.42],[2.82,3.63,5.66,7.4],[3.63,4.1,5.66,8.27],
	[4.79,5.31,5.,9.72],[5.31,5.97,5.,9.88],[5.97,7.01,5.,6.49],[7.68,9.07,7.3,8.18],[9.07,9.91,4.84,8.34],[10.82,11.9,5.34,7.45]]


func box_(a: float,b: float,low: float,high: float,c: Color,level: float) -> void:
	polygon(PackedVector2Array([Vector2(a,low),Vector2(b,low),Vector2(b,high),Vector2(a,high)]),c,level)


func gable_wall(f: Transform3D,w: float,base: float) -> void:
	if t.restoring:return
	prepare(f,w,base,16.,LIME)
	box_(0.,12.,2.04,2.38,STRAW,1.)
	box_(0.,12.,2.97,3.2,STRAW,1.)
	for row: Array in TOPS:box_(row[0],row[1],3.6,row[2],SMOKE_BLUE,1.)
	for row: Array in TOWERS:box_(row[0],row[1],row[2],row[3],TERRACOTTA,2.)


func wing_wall(f: Transform3D,w: float,base: float,wide: float,band: float,top: float) -> void:
	# Only the outer few metres of this wall show between the two parts of
	# the house. The towers are thinner here and stay on the blue field.
	if t.restoring:return
	prepare(f,w,base,16.,LIME)
	var k := 12./w
	box_(0.,wide*k,2.04,2.38,STRAW,1.)
	box_(0.,wide*k,2.97,3.2,STRAW,1.)
	box_(0.,wide*k,3.6,4.9,SMOKE_BLUE,1.)
	for row: Array in [[.35,.75,5.5],[1.0,1.3,6.1],[1.3,1.9,5.6],[2.2,2.5,6.9],[2.5,2.8,5.8],[3.2,3.7,5.5],[4.1,4.5,6.2]]:
		box_(row[0]*k,row[1]*k,4.9,row[2],SMOKE_BLUE,1.)
	box_(wide*k,(wide+band)*k,2.04,top,TERRACOTTA,1.)
