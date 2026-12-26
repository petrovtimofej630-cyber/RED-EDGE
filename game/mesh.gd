extends RefCounted
# Compact mesh builder. One vertex-coloured surface per material batch.
var pts:=PackedVector3Array()
var ns:=PackedVector3Array()
var cs:=PackedColorArray()
func tri(a:Vector3,b:Vector3,c:Vector3,col:Color):
	var nor:=(c-a).cross(b-a).normalized()
	pts.append(a)
	pts.append(b)
	pts.append(c)
	for i in 3:
		ns.append(nor)
		cs.append(col)

func quad(a:Vector3,b:Vector3,c:Vector3,e:Vector3,col:Color):
	tri(a,b,c,col)
	tri(a,c,e,col)

func block(center:Vector3, size:Vector3, col:Color, basis:=Basis.IDENTITY):
	var v:=[]
	for i in 8:
		v.append(center+basis*(size*Vector3(0.5 if i&1 else -0.5,0.5 if i&2 else -0.5,0.5 if i&4 else -0.5)))
	for f in [[0,1,3,2],[4,6,7,5],[0,2,6,4],[1,5,7,3],[2,3,7,6],[0,4,5,1]]:
		quad(v[f[0]],v[f[1]],v[f[2]],v[f[3]],col)

func rod(a:Vector3,b:Vector3,rad:float,col:Color,r2:=-1.0,num:=6):
	if r2<0:
		r2=rad
	var ax:=(b-a).normalized()
	var x:=ax.cross(Vector3.UP if absf(ax.y)<0.9 else Vector3.RIGHT).normalized()
	var y:=ax.cross(x)
	for i in num:
		var j:=TAU*i/num
		var k:=TAU*(i+1)/num
		var p:=cos(j)*x+sin(j)*y
		var q:=cos(k)*x+sin(k)*y
		quad(a+p*rad,b+p*r2,b+q*r2,a+q*rad,col)
		if r2>0:
			tri(b,b+q*r2,b+p*r2,col)
		tri(a,a+p*rad,a+q*rad,col)

func ellipsoid(p:Vector3,scale:Vector3,c:Color,rings:=5,steps:=9):
	var prev:=[]
	for i in rings+1:
		var row:=[]
		var lat:=-PI/2+PI*i/rings
		for j in steps+1:
			var a:=TAU*j/steps
			row.append(p+scale*Vector3(cos(a)*cos(lat),sin(lat),sin(a)*cos(lat)))
			if i and j:
				quad(prev[j-1],prev[j],row[j],row[j-1],c)
		prev=row

func build(root:Node,rough:=0.85,metal:=0.0,flat:=false,cast:=true) -> MeshInstance3D:
	var mi:=MeshInstance3D.new()
	if pts.is_empty():
		root.add_child(mi)
		return mi
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=rough
	mat.metallic=metal
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if flat:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var ar:=[]
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX]=pts
	ar[Mesh.ARRAY_NORMAL]=ns
	ar[Mesh.ARRAY_COLOR]=cs
	var surface:=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
	surface.surface_set_material(0,mat)
	mi.mesh=surface
	if not cast:
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi
