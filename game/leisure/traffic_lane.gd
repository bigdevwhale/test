extends RefCounted
## Roads are supplied as closed right-hand polylines. Round the joins in
## metres so incoming and outgoing traffic share one continuous trajectory.

static func clean(points:PackedVector2Array)->void:
	# Two neighbouring corner arcs may overlap. The connector then goes
	# backwards even though both arcs travel in the same direction. Cut
	# their overlapping ends at a common midpoint, keeping actual U-turns.
	for i in range(points.size()-3,0,-1):
		if i+2>=points.size():continue
		var axis:=points[i+1].direction_to(points[i])
		if axis.dot(points[i-1].direction_to(points[i]))<.97:continue
		if axis.dot(points[i+1].direction_to(points[i+2]))<.97:continue
		var joint:=(points[i]+points[i+1])*.5
		var a:=i-1
		var b:=i+2
		while a>0 and (joint-points[a]).dot(axis)<.32:a-=1
		while b+1<points.size() and (points[b]-joint).dot(axis)<.32:b+=1
		for j in range(b-1,a+1,-1):points.remove_at(j)
		points[a+1]=joint

static func build(curve:Curve2D,raw:Curve2D,bus:bool)->void:
	var points:=PackedVector2Array()
	for i in raw.point_count-1:points.append(raw.get_point_position(i))
	clean(points)
	var n:=points.size()
	var directions:=PackedVector2Array()
	var edges:=PackedFloat64Array()
	for i in n:
		var delta:=points[(i+1)%n]-points[i]
		directions.append(delta.normalized())
		edges.append(delta.length())
	var turns:=PackedVector2Array()
	for i in n:turns.append(directions[i]-directions[i-1])
	# A moving average of the centreline over [-r,r] has a tangent equal
	# to the chord across that interval. Each change of direction adds a
	# quadratic term within r metres. Straight stretches need no extra
	# control points. Sum the offsets locally before adding world x/z.
	var r:=2.68 if bus else 1.72
	for i in n:
		var span:=edges[i]
		var side:=minf(span*.5,r)
		var turn:=maxf(turns[i].length(),turns[(i+1)%n].length())
		var samples:=maxi(1,ceili(side*clampf(turn*18.,1.,6.)))
		var count:=samples*2+int(span>2.*r)
		for j in count:
			var u:=side*j/samples if j<=samples else span-side*(count-j)/samples
			var offset:=Vector2.ZERO
			for way:int in [-1,1]:
				var k:=i if way<0 else (i+1)%n
				var left:=r-(u if way<0 else span-u)
				while left>.0:
					offset+=turns[k]*(left*left/(4.*r))
					if way<0:k=posmod(k-1,n)
					left-=edges[k]
					if way>0:k=(k+1)%n
			curve.add_point(points[i]+(directions[i]*u+offset))
	curve.add_point(curve.get_point_position(0))
