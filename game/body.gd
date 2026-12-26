extends Node3D
const Batch=preload("res://game/mesh.gd")
const DARK=Color("111722")
const TRIM=Color("303840")
const BRIGHT=Color("c4ccda")
const GLASS=Color("20364c")
const LED=Color("ff2135")
const FONT=preload("res://art/ui.ttf")
# cowl, roof start, roof end, rear deck, belt, nose, tail, roof width, spoiler
const PROFILE={
	"s15":[-0.41,-0.114,0.27,0.66,0.81,0.64,0.81,0.73,1],
	"r9":[-0.50,-0.18,0.155,0.86,0.79,0.58,0.83,0.72,0],
	"e36":[-0.39,-0.11,0.37,0.66,0.83,0.76,0.84,0.78,2],
	"07":[-0.41,-0.24,0.39,0.56,0.83,0.78,0.83,0.84,0],
	"a80":[-0.40,-0.08,0.25,0.79,0.84,0.64,0.84,0.72,3],
	"fd":[-0.44,-0.1,0.20,0.78,0.76,0.57,0.73,0.69,2],
	"jzx":[-0.43,-0.17,0.37,0.63,0.85,0.72,0.87,0.76,1],
	"ae":[-0.43,-0.18,0.31,0.89,0.81,0.68,0.81,0.76,2],
	"z33":[-0.49,-0.155,0.2,0.86,0.87,0.67,0.87,0.70,0],
	"v8":[-0.31,-0.05,0.25,0.78,0.88,0.76,0.89,0.73,2]}
var wheels:=[]
var shell:=Node3D.new()
var rear_lamps:MeshInstance3D
var spec:Dictionary
var paint:Color
var low:=Batch.new()
var high:=Batch.new()
var lights:=Batch.new()
var tails:=Batch.new()

func label3(text:String,pos:Vector3,px:float,c:Color):
	var l:=Label3D.new()
	l.font=FONT
	l.text=text
	l.font_size=42
	l.pixel_size=px/42.0
	l.modulate=c
	l.position=pos
	l.outline_size=0
	l.double_sided=false
	shell.add_child(l)

func make(car:Dictionary):
	spec=car
	paint=Color(car.paint)
	add_child(shell)
	var id:String=car.shape
	var pr:Array=PROFILE[id]
	var w:float=car.width/2
	var l:float=car.length/2
	var h:float=car.height
	var b:float=car.base/2
	var r:float=car.radius
	var belt:float=pr[4]
	var nose:float=pr[5]
	var tail:float=pr[6]
	var boxy:bool=id in ["07","ae","jzx","e36"]
	var wide:bool=id in ["r9","a80","z33","fd"]
	var end_factor:=0.97 if boxy else 0.92
	var prev:=[]
	var prev_bottom:=0.0
	# Variable sections with open wheel arches and flared shoulders.
	for i in 97:
		var t:=i/48.0-1.0
		var z:=l*t
		var dist:=absf(absf(z)-b)
		var arch:=r+0.06
		var bottom:=0.14
		if dist<arch:
			bottom=r+sqrt(arch*arch-dist*dist)
		var ht:=lerpf(belt,nose if t<0 else tail,pow(absf(t),4.0))
		var flare:=(0.077 if wide else 0.055)*exp(-pow(dist/0.43,2))
		var width:=w*(1.0-(1.0-end_factor)*pow(absf(t),6))-0.023+0.53*flare
		var row:=[]
		for side in [-1,1]:
			var x:float=side*width
			var e:float=maxf(ht-0.115+flare,bottom+0.025)
			var points:=[Vector3(x*0.99,bottom,z),Vector3(x,e,z),Vector3(x*0.96,ht-0.033+flare,z),Vector3(x*0.83,ht+0.4*flare,z),Vector3(0,ht+0.015,z)]
			if prev.size():
				var last:Array=prev[0 if side<0 else 1]
				for j in 4:
					var c:=paint
					if j==0:
						c=paint.darkened(0.13)
						if id=="ae":
							c=DARK
					high.quad(last[j],last[j+1],points[j+1],points[j],c)
				if prev_bottom>0.14 or bottom>0.14:
					low.rod(last[0],points[0],0.017,TRIM,-1,4)
					low.quad(last[0],points[0],points[0]-Vector3(side*0.22,0,0),last[0]-Vector3(side*0.22,0,0),DARK)
			row.append(points)
		if i==0 or i==96:
			for j in 4:
				high.quad(row[0][j],row[1][j],row[1][j+1],row[0][j+1],paint)
		prev=row
		prev_bottom=bottom
	low.block(Vector3(0,0.31,0),Vector3(w*1.35,0.37,l*1.91),DARK)
	# Body-coloured pillars, roof rails, windscreen and backlight.
	var rw:float=pr[7]*w
	var base_y:=belt-0.053
	var last_row:=[]
	for i in 4:
		var zz:float=pr[i]*l
		var top:=i==1 or i==2
		var ww:=rw if top else w*0.90
		var yy:=h-0.045 if top else base_y
		var row:=[]
		for j in 13:
			var u:=j/6.0-1.0
			var bulge:=1-u*u
			row.append(Vector3(ww*u,yy+bulge*(0.047 if top else 0.092),zz+(-1 if i<=1 else 1)*bulge*(0.036 if boxy else 0.095)))
			if i and j:
				high.quad(last_row[j-1],row[j-1],row[j],last_row[j],paint if i==2 or j==1 or j==12 else GLASS)
		if i==3 and id=="r9":
			for j in range(1,7):
				low.block(Vector3(0,yy+0.09+j*0.011,zz+0.10-j*0.034),Vector3(1.13,0.022,0.026),DARK)
		last_row=row
	for side in [-1,1]:
		var a:=Vector3(side*0.9*w,base_y,l*pr[0])
		var c:=Vector3(side*rw,h-0.045,l*pr[1])
		var e:=Vector3(side*rw,h-0.045,l*pr[2])
		var f:=Vector3(side*0.9*w,base_y,l*pr[3])
		high.quad(a,c,e,f,GLASS)
		high.rod(a,c,0.035,paint)
		high.rod(c,e,0.03,paint)
		high.rod(e,f,0.055,paint,0.109 if wide else 0.075)
		low.rod(a,f,0.02,DARK)
		var ink:=paint.darkened(0.71)
		var rear_cut:=0.22 if id in ["07","jzx"] else 0.48
		var forward_cut:float=maxf(-b+r+0.11,a.z+0.088)
		for edge in [forward_cut,rear_cut]:
			low.rod(Vector3(side*(w-0.017),belt-0.101,edge),Vector3(side*(w-0.019),0.195,edge+0.046),0.007,ink,-1,4)
		low.rod(Vector3(side*(w-0.014),0.198,forward_cut),Vector3(side*(w-0.019),0.198,rear_cut),0.009,ink,-1,4)
		var post:=0.4 if id in ["07","jzx"] else 0.64
		low.rod(a.lerp(f,post),c.lerp(e,post),0.032,DARK)
		low.block(Vector3(side*w,0.145,0),Vector3(0.073,0.084,(b-r-0.05)*2),TRIM)
		if boxy:
			low.block(Vector3(w*side,0.47,0),Vector3(0.042,0.051,2*(b-r-0.058)),DARK)
		for j in (2 if id in ["07","jzx"] else 1):
			low.block(Vector3(side*w,belt-0.19,(post-0.5)*l+0.72*j),Vector3(0.027,0.038,0.16),TRIM)
		var mirror:=Vector3(side*(w+0.069),belt+0.076,a.z+0.19)
		low.rod(a+Vector3(0,0,0.15),mirror,0.027,DARK)
		high.ellipsoid(mirror,Vector3(0.127,0.061,0.078),paint)
		low.ellipsoid(mirror+Vector3(0,0,0.039),Vector3(0.112,0.052,0.045),GLASS)
		for end in [-1,1]:
			if side==1:
				continue
			low.block(Vector3(0,0.171,end*l),Vector3(w*end_factor*2,0.084,0.095),DARK)
			if boxy:
				low.block(Vector3(0,0.405,end*l),Vector3(w*end_factor*2,0.061,0.085),TRIM)
	var wing:int=pr[8]
	if wing:
		var height:float=tail+[0.0,0.19,0.096,0.29][wing]
		for side in [-1,1]:
			high.block(Vector3(side*w*0.66,(tail+height)/2,l-0.16),Vector3(0.061,height-tail+0.06,0.153),paint,Basis(Vector3.RIGHT,0.25))
			if wing==1:
				low.block(Vector3(side*w*0.98,height,l-0.135),Vector3(0.021,0.126,0.245),DARK)
		high.block(Vector3(0,height,l-0.14),Vector3(w*2.00,0.045,0.187),DARK if wing==1 else paint,Basis(Vector3.RIGHT,-0.11))
	# Model-specific front and rear lighting, exhaust and identification.
	var lamp_y:=tail-0.139
	var ww:=w*end_factor
	low.block(Vector3(0,0.294,-l-0.012),Vector3(ww*1.72,0.16,0.054),DARK)
	low.block(Vector3(0,nose-0.144,-l-0.023),Vector3(ww*0.78,0.16,0.048),TRIM)
	for side in [-1,1]:
		var x:float=side*ww*0.677
		if id=="r9":
			low.ellipsoid(Vector3(x,nose-0.016,-l+0.123),Vector3(0.18,0.15,0.22),DARK)
			lights.ellipsoid(Vector3(x,nose-0.002,-l+0.085),Vector3(0.142,0.124,0.206),Color("e7fbff"))
		else:
			var flip:bool=id in ["ae","fd"]
			var y:=nose+0.062 if flip else nose-0.122
			var z:float=-l+0.216 if flip else -l-0.023
			low.block(Vector3(x,y,z),Vector3(ww*0.57,0.165,0.23 if flip else 0.072),DARK)
			lights.block(Vector3(x,y,z-(0.119 if flip else 0.042)),Vector3(ww*0.51,0.101 if boxy else 0.076,0.018),Color("fffbe7"))
			if id=="e36":
				for xx in [-0.102,0.102]:
					lights.rod(Vector3(x+xx,y,z-0.054),Vector3(x+xx,y,z-0.071),0.067,Color("d4e6f5"),-1,12)
		var mid:=Vector3(x,lamp_y,l+0.013)
		low.block(mid,Vector3(ww*0.665,0.195 if id!="r9" else 0.11,0.052),Color("291424"))
		if id in ["a80","fd"]:
			for k in [-1,1]:
				var c:=mid+Vector3(k*0.118,0,0.024)
				tails.rod(c,c+Vector3(0,0,0.021),0.089,LED,-1,18)
				low.rod(c+Vector3(0,0,0.022),c+Vector3(0,0,0.031),0.052,Color("6d1822"),-1,14)
		elif id=="v8":
			for k in [-1,0,1]:
				tails.block(mid+Vector3(k*0.139,0,0.031),Vector3(0.066,0.174,0.02),LED,Basis(Vector3.BACK,-side*0.15))
		elif id=="z33":
			tails.tri(mid+Vector3(side*0.23,0.10,0.04),mid+Vector3(side*0.22,-0.09,0.04),mid+Vector3(-side*0.23,-0.08,0.04),LED)
		else:
			tails.block(mid+Vector3(0,0.024,0.034),Vector3(ww*0.60,0.101 if boxy else 0.044,0.014),LED)
			lights.block(mid+Vector3(-side*0.127,-0.05,0.032),Vector3(0.139,0.027,0.015),Color("ffe5cc"))
		if side<0 or id in ["r9","v8","z33","fd"]:
			for k in (2 if id in ["r9","v8","e36"] else 1):
				var c:=Vector3(side*(ww*0.77-0.142*k),0.218,l+0.019)
				low.rod(c-Vector3(0,0,0.1),c+Vector3(0,0,0.069),0.067,BRIGHT,-1,16)
				low.rod(c+Vector3(0,0,0.07),c+Vector3(0,0,0.075),0.055,Color("08080b"),-1,16)
	if id in ["r9","fd","jzx"]:
		tails.block(Vector3(0,lamp_y+0.026,l+0.052),Vector3(1.36,0.032,0.018),LED)
	# Rear valance, fins, seam, and reflectors.
	low.block(Vector3(0,0.224,l+0.019),Vector3(ww*1.94,0.162 if not boxy else 0.112,0.051),TRIM)
	low.block(Vector3(0,0.174,l+0.032),Vector3(ww*1.92,0.082,0.057),DARK)
	if not boxy:
		for j in [-3,-2,-1,1,2,3]:
			low.block(Vector3(j*0.096,0.198,l+0.062),Vector3(0.021,0.117,0.121),DARK,Basis(Vector3.RIGHT,0.4))
		low.block(Vector3(0,0.518,l+0.009),Vector3(ww*1.92,0.011,0.019),paint.darkened(0.68))
		for side in [-1,1]:
			var u:float=side*ww
			low.block(Vector3(u*0.803,0.398,l+0.013),Vector3(ww*0.257,0.076,0.045),TRIM)
			tails.block(Vector3(u*0.803,0.408,l+0.039),Vector3(ww*0.222,0.027,0.022),LED)
			low.block(Vector3(u*0.67,0.24,l+0.043),Vector3(0.315,0.142,0.018),DARK)
	else:
		low.block(Vector3(0,0.516,l+0.019),Vector3(ww*1.94,0.044,0.036),paint.darkened(0.47))
	low.block(Vector3(0,0.382,l+0.049),Vector3(0.49,0.144,0.027),DARK)
	lights.block(Vector3(0,0.382,l+0.065),Vector3(0.452,0.115,0.012),Color("eeeede"))
	label3("RP • %02d 07" % (PROFILE.keys().find(id)+1),Vector3(0,0.382,l+0.074),0.085,DARK)
	label3(car.name.to_upper(),Vector3(0,lamp_y-0.032,l+0.059),0.069,BRIGHT if paint.v<0.7 else DARK)
	low.block(Vector3(0,nose-0.14,-l-0.06),Vector3(0.125,0.11,0.018),BRIGHT)
	label3(car.tag,Vector3(0,nose-0.14,-l-0.074),0.109,DARK)
	shell.get_child(-1).rotation.y=PI
	var enamel:=high.build(shell,0.32,0.34)
	enamel.mesh.surface_get_material(0).clearcoat_enabled=true
	enamel.mesh.surface_get_material(0).clearcoat=0.36
	low.build(shell,0.49,0.13)
	lights.build(shell,0.5,0,true,false)
	rear_lamps=tails.build(shell,0.5,0,true,false)
	for i in 4:
		var batch:=Batch.new()
		var pivot:=Node3D.new()
		add_child(pivot)
		var side:=1 if i%2 else -1
		pivot.position=Vector3(side*car.track/2,r,-b if i<2 else b)
		var axis:=Vector3.RIGHT*side
		var width:float=w-car.track*0.5+0.024
		batch.rod(-axis*width,axis*width,r,Color("151823"),-1,32)
		batch.rod(axis*width,axis*(width+0.008),r*0.761,BRIGHT,-1,32)
		batch.rod(axis*(width+0.009),axis*(width+0.012),r*0.7,DARK,-1,32)
		batch.rod(axis*(width+0.013),axis*(width+0.016),r*0.49,TRIM,-1,24)
		var count:=int([5,5,8,6,5,6,8,4,6,5][PROFILE.keys().find(id)])
		for k in count:
			var mat:=Basis(Vector3.RIGHT,k*TAU/count)
			batch.block(axis*(width+0.025)+mat*Vector3(0,r*0.408,0),Vector3(0.021,r*0.62,0.036),BRIGHT,mat)
		batch.rod(axis*width,axis*(width+0.049),r*0.17,BRIGHT,-1,12)
		batch.rod(axis*(width+0.050),axis*(width+0.056),r*0.091,DARK,-1,12)
		for j in 5:
			var dot:=Vector3(0,cos(TAU*j/5),sin(TAU*j/5))*r*0.132
			batch.rod(dot+axis*(width+0.048),dot+axis*(width+0.056),0.008,TRIM,-1,5)
		wheels.append(batch.build(pivot,0.54,0.19))

func animate(car):
	shell.rotation=Vector3(car.pitch,0.0,car.roll)
	for i in 4:
		var wheel=car.wheels[i]
		wheels[i].get_parent().rotation.y=-wheel.steer
		wheels[i].rotation.x=-wheel.angle
	rear_lamps.mesh.surface_get_material(0).albedo_color=Color.WHITE if car.braking>0.02 else Color(0.73,0.39,0.41)
