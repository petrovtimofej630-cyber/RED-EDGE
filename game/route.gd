extends RefCounted

var info: Dictionary
var n: int
var half: float
var points := PackedVector2Array()
var angles := PackedFloat32Array()
var elevations := PackedFloat32Array()

func _init(spec: Dictionary):
	info = spec
	n = int(info.length)
	half = info.width * 0.5
	var p := Vector2.ZERO
	var ang := 0.0
	for arc in info.arcs:
		var meters := int(arc[0])
		# Ease curvature into and out of each bend. Integral equals total turn.
		for k in meters:
			points.append(p)
			angles.append(ang)
			var m := points.size() - 1
			elevations.append(info.slope*m + 1.35*sin(m*0.021) + 0.6*sin(m*0.039))
			var da := deg_to_rad(float(arc[1]))/meters*(1.0 - 0.9*cos(TAU*(k+0.5)/meters))
			p += fwd(ang+0.5*da)
			ang += da
	points.append(p)
	angles.append(ang)
	elevations.append(info.slope*n + 1.35*sin(n*0.021) + 0.6*sin(n*0.039))
	assert(points.size()==n+1)

static func fwd(a: float) -> Vector2:
	return Vector2(sin(a),cos(a))

static func side(a: float) -> Vector2:
	return Vector2(cos(a),-sin(a))

func height(s: float) -> float:
	var i := clampi(floori(s),0,n-1)
	return lerpf(elevations[i],elevations[i+1],s-i)

func heading(s: float) -> float:
	var i := clampi(floori(s),0,n-1)
	return lerpf(angles[i],angles[i+1],s-i)

func pos(s: float, off:=0.0) -> Vector2:
	var i := clampi(floori(s),0,n-1)
	return points[i].lerp(points[i+1],s-i)+side(heading(s))*off

func at(s: float, off:=0.0, h:=0.0) -> Vector3:
	var p := pos(s,off)
	return Vector3(p.x,height(s)+h,-p.y)

func project(p: Vector2, around: float) -> Vector2:
	var i := clampi(roundi(around),0,n)
	var best := i
	var dd := INF
	for j in range(maxi(0,i-5),mini(n,i+5)+1):
		var d := p.distance_squared_to(points[j])
		if d < dd:
			best = j
			dd = d
	var q := p-points[best]
	return Vector2(best+q.dot(fwd(angles[best])),q.dot(side(angles[best])))
