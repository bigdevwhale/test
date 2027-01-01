extends RefCounted
## Felt nib paths in a 16-unit handwritten em. Pressure varies at joins.
const GLYPH:={
	"С":[14,[13,4,13,1,9,0,4,2,1,7,0,12,2,15,7,16,12,12]],
	"н":[11,[1,7,1,12,0,16],[1,12,4,11,8,11],[9,7,8,14,9,16,11,14]],
	"и":[11,[1,7,0,14,2,16,6,13,8,7,8,14,9,16,11,14]],
	"м":[13,[0,15,2,13,3,7,5,14,6,14,10,7,11,14,12,16,14,14]],
	"а":[11,[8,9,5,7,1,9,0,14,2,16,6,14,8,7,8,14,9,16,11,14]],
	"л":[11,[-1,14,0,16,3,14,5,7,8,15,10,16,12,14]],
	"Л":[15,[-1,14,0,16,4,15,7,7,9,0,11,9,12,15,14,16,16,14]],
	"д":[11,[8,9,5,7,1,9,0,14,2,16,6,14,8,7,8,16,7,21,4,23,2,22,4,19,11,14]],
	"Я":[15,[0,15,2,16,5,13,8,9,12,9,5,9,2,6,3,2,8,0,12,1,11,13,13,16,15,14]],
	"в":[10,[0,13,1,7,4,1,6,1,6,4,0,12,5,8,8,9,8,13,5,16,2,16,0,13]],
	"к":[10,[1,7,0,16],[0,12,4,10,7,7,9,7],[1,11,5,11,8,16,11,14]],
	"р":[11,[0,8,1,13,0,22],[1,13,4,8,7,7,9,10,8,14,4,16,1,15,7,16,11,14]],
	"е":[10,[0,13,5,11,7,8,5,7,1,9,0,13,2,16,6,16,10,13]],
	".":[6,[1,15,1,16,2,16,2,15,1,15]],
	" ":[7]
}

static func _text(c:CanvasItem,u:float,until:float,words:String,x:float,y:float)->void:
	var dye:=Color("2b3c58")
	var k:=.00413
	for letter in words:
		var glyph:Array=GLYPH[letter]
		for p in range(1,glyph.size()):
			var list:Array=glyph[p]
			var points:=PackedVector2Array()
			for i in range(0,list.size(),2):
				var v:=Vector2(list[i],list[i+1])
				points.append(Vector2(x,y+sin(x*18.)*.0025)+Vector2(v.x+(.25+.035*cos(x*14.))*(16.-v.y),v.y)*k)
			for i in range(1,points.size()):
				var a:=points[i-1]
				var b:=points[i]
				var prev:=points[maxi(i-2,0)]
				var next:=points[mini(i+1,points.size()-1)]
				var last:=a
				for j in range(1,6):
					var to:=a.cubic_interpolate(b,prev,next,.2*j)
					var pressure:=.00295+.00235*smoothstep(-.003,.003,to.y-last.y)
					if maxf(to.y,last.y)<until:c.draw_line(last*u,to*u,dye,pressure*u,true)
					last=to
		x+=float(glyph[0])*k

static func write(c:CanvasItem,u:float,until:float)->void:
	_text(c,u,until,"Снимала Лида.",-.344,.444)
	_text(c,u,until,"Я в кадре.",-.176,.539)
