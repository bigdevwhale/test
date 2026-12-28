extends RefCounted
## Compact local lookup of pavement and depth at full snow cover, in metres.
## Derived offline from terrain and snow_banks with tests/keepers_sites.gd.
const PATH := "res://data/keeper_sites.bin"
const STRIDE := 65
const MID := 32
const STEP := .3125
var bytes := FileAccess.get_file_as_bytes(PATH)


func sample(index:int,offset:Vector2) -> Vector2:
	var grid := offset/STEP+Vector2.ONE*MID
	var i := clampi(roundi(grid.x),0,STRIDE-1)
	var j := clampi(roundi(grid.y),0,STRIDE-1)
	var at := ((index*STRIDE+j)*STRIDE+i)*2
	if at+1>=bytes.size():return Vector2(.5,.01)
	return Vector2(bytes[at]/255.,bytes[at+1]/400.)

