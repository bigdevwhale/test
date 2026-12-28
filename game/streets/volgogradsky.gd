extends "res://game/streets/zavodskaya.gd"
## Unpaved Volgogradskaya and both Volgogradsky lanes, axes and colour
## from the overhead picture.

const BL_LANES := [
	[Vector2(-220.8,2385.4),Vector2(-183.7,2428.9),Vector2(-163.6,2456.2)],
	[Vector2(-155.9,2466.7),Vector2(-111.8,2524.9),Vector2(-59.6,2600.7)],
	[Vector2(-275.7,2427.1),Vector2(-265.9,2452.2),Vector2(-244.6,2486.2),Vector2(-226.4,2507.5),Vector2(-215.9,2518.4)],
	[Vector2(-212.6,2524.6),Vector2(-208.3,2543.9),Vector2(-179.9,2587.5),Vector2(-152.7,2629.5),Vector2(-134.3,2659.5)],
	[Vector2(-345.6,2477.3),Vector2(-311.8,2523.2),Vector2(-275.4,2570.9),Vector2(-243.0,2621.6),Vector2(-211.4,2672.8),Vector2(-187.3,2707.3)],
	[Vector2(-479.8,2475.5),Vector2(-458.8,2507.3),Vector2(-432.7,2537.7),Vector2(-408.2,2569.3),Vector2(-386.0,2597.7)],
	[Vector2(-380.3,2607.2),Vector2(-342.9,2657.9),Vector2(-299.0,2712.5),Vector2(-251.1,2774.1)],
	[Vector2(-60.7,2607.7),Vector2(-123.5,2659.0),Vector2(-172.5,2703.8),Vector2(-233.0,2763.3),Vector2(-250.4,2783.5),Vector2(-282.9,2813.6),Vector2(-311.9,2845.0)],
	[Vector2(-164.3,2465.4),Vector2(-194.5,2495.2),Vector2(-210.7,2517.0)],
]


func finish() -> void:
	for line: Array in BL_LANES:gravel(line,4.6)
	super.finish()
