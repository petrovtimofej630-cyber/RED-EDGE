extends Node3D
const Batch=preload("res://game/mesh.gd")
var road
var theme:int
var rng:=RandomNumberGenerator.new()
var sun:=DirectionalLight3D.new()
var fronds:=[]
var particles:GPUParticles3D
var markers:MeshInstance3D
var headlamp:SpotLight3D
var backdrop:MeshInstance3D
var env:Environment
var density:=1
var trees:=[]
const DARK=Color("252a37")
const STEEL=Color("939da6")
const RED=Color("e32d27")

func make(path):
	road=path
	theme=road.info.theme
	rng.seed=int(road.info.seed)
	env=Environment.new()
	var we:=WorldEnvironment.new()
	var sky:=Sky.new()
	var sm:=ProceduralSkyMaterial.new()
	sm.sky_top_color=Color(["4086cc","303258","060c21"][theme])
	sm.sky_horizon_color=Color(["b3d3f0","ffa178","314166"][theme])
	sm.ground_horizon_color=sm.sky_horizon_color
	sm.ground_bottom_color=Color("363641")
	sm.sky_curve=0.36
	sky.sky_material=sm
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(["dbeaff","bdc1f3","8397d8"][theme])
	env.ambient_light_energy=[0.57,0.56,0.48][theme]
	env.fog_enabled=true
	env.fog_density=[0.0016,0.0045,0.006][theme]
	env.fog_light_color=Color(["a4c4e7","e29991","243354"][theme])
	we.environment=env
	add_child(we)
	add_child(sun)
	sun.rotation_degrees=Vector3([-44,-16,-36][theme],[-47,16,19][theme],0)
	sun.light_color=Color(["fff4e3","ffad73","9ba9fa"][theme])
	sun.light_energy=[0.76,1.11,0.38][theme]
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=58
	sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias=0.035
	var mountain:=Batch.new()
	for i in 12:
		var theta:=i*TAU/12
		var center:=Vector3(sin(theta)*377,-66,-cos(theta)*377)
		var height:=rng.randf_range(70,118)
		if i==0:
			height=142
			center.x=-19
		var old:=[]
		for level in 9:
			var row:=[]
			for j in 35:
				var a:=TAU*j/34
				var t:=level/8.0
				var radius:=174*pow(1.0-t,1.28)+7
				var pt:=center+Vector3(cos(a)*radius,height*t+rng.randf_range(-6,6),sin(a)*radius)
				if j==34:
					pt=row[0]
				row.append(pt)
				if level and j:
					var c:=Color("60708e").lerp(Color("8795aa"),t) if level<7 or i!=0 else Color("f5f7ff")
					if i==0 and level==6 and j%2==1:
						c=Color("c9d4e5")
					mountain.quad(old[j-1],row[j-1],row[j],old[j],c.darkened(rng.randf_range(0,0.16)))
			old=row
	backdrop=mountain.build(self,1,0,false,false)
	# Chunk the scenery so the renderer can cull unseen hairpins.
	var hw:float=road.half
	for start in range(-20,road.n+32,40):
		var terrain:=Batch.new()
		var verge:=Batch.new()
		var pine:=Batch.new()
		var lamp:=Batch.new()
		var detail:=Batch.new()
		for i in range(start,mini(start+40,road.n+32),2):
			var color:=Color(["404452","454656","505566"][theme]).lightened(rng.randf_range(0.0,0.013))
			strip(terrain,i,i+2,-hw,hw,0,color)
			if posmod(i,8)<4:
				strip(terrain,i,i+2,-0.061,0.061,0.014,Color("f7c861"))
			for side in [-1,1]:
				var edge:float=side*hw
				strip(terrain,i,i+2,edge,edge-side*0.19,0.017,RED)
				strip(terrain,i,i+2,edge-side*0.32,edge-side*0.395,0.018,Color("f2e3ce"))
				var top:float=(8.8+3*sin(i*0.041)) if side==1 and theme==1 else 0
				var grass:=Color(["627548","53503d","3c5143"][theme])
				strip(terrain,i,i+2,edge,edge+side*2.7,-0.02,grass.darkened(0.08))
				terrain.quad(road.at(i,edge+side*2.7,-0.02),road.at(i,edge+side*20,top-1),road.at(i+2,edge+side*20,top-1),road.at(i+2,edge+side*2.7,-0.02),grass)
				terrain.quad(road.at(i,edge+side*20,top-1),road.at(i,edge+side*62,-15),road.at(i+2,edge+side*62,-15),road.at(i+2,edge+side*20,top-1),grass.darkened(0.16))
				var fence:float=edge+side*0.08
				var post:Vector3=road.at(i,fence)
				var nxt:Vector3=road.at(i+2,fence)
				if i%4==0:
					verge.block(post+Vector3.UP*0.37,Vector3(0.094,0.75,0.104),STEEL.darkened(0.23))
					lamp.block(post+Vector3.UP*0.762,Vector3(0.117,0.084,0.1),Color("ff6931"))
				verge.quad(post+Vector3.UP*0.45,post+Vector3.UP*0.69,nxt+Vector3.UP*0.69,nxt+Vector3.UP*0.45,STEEL)
				verge.rod(post+Vector3.UP*0.695,nxt+Vector3.UP*0.695,0.034,Color("d4dde2"),-1,4)
				if i%6==0 and i>0 and i<road.n:
					var bend:float=road.heading(i+8)-road.heading(i-8)
					if absf(bend)>0.26 and signf(bend)!=side:
						var m:Vector3=road.at(i,edge+side*0.55,1.6)
						var u:Vector3=(road.at(i,-side)-road.at(i,0)).normalized()
						var up:=Vector3.UP
						verge.rod(m-1.6*up,m,0.045,STEEL)
						verge.quad(m-u*0.5-up*0.47,m+u*0.5-up*0.47,m+u*0.5+up*0.47,m-u*0.5+up*0.47,Color("101621"))
						for k in [-1,1]:
							var q:=m+(post-nxt).normalized()*0.03
							lamp.quad(q+u*0.36,q-u*0.20+up*k*0.387,q-u*0.45+up*k*0.387,q+u*0.026,Color("ffbf43"))
				if i%4==0:
					var off:float=edge+side*rng.randf_range(1.25,5.25)
					var v:Vector3=road.at(i+rng.randf_range(-0.9,0.9),off,-0.7)
					if theme==0 and (side==1 or i%12==0):
						cherry(pine,v)
					elif theme==1 and side==1:
						pine.ellipsoid(v+Vector3(side*3,1,0),Vector3(rng.randf_range(2,4.0),rng.randf_range(4,10),4),Color("726961").darkened(rng.randf()*0.36),4,7)
					else:
						fir(pine,v)
					fir(detail,road.at(i+1,edge+side*rng.randf_range(7,14),-1.52+0.36*top))
				if theme==0:
					for k in 6:
						var v:Vector3=road.at(i+rng.randf()*2,side*(hw-rng.randf()*2.9),0.027)
						detail.tri(v,v+Vector3(0.052,0.005,0.029),v+Vector3(0.008,0,-0.065),Color("ed98ba"))
				for k in 6:
					var v:Vector3=road.at(i+rng.randf()*2,edge+side*rng.randf_range(0.1,1.65),-0.032)
					detail.tri(v,v+Vector3(0.11,0,0.07),v+Vector3(0.11,rng.randf_range(0.16,0.54),0),grass.lightened(rng.randf_range(0,0.25)))
			if i%24==0:
				var pos:Vector3=road.at(i,-hw-0.83)
				verge.rod(pos,pos+Vector3.UP*7,0.113,DARK,0.074)
				if theme==0:
					verge.block(pos+Vector3.UP*6.86,Vector3(1.6,0.1,0.15),DARK)
					for x in [-0.62,0.62]:
						var next:Vector3=road.at(i+24,-hw-0.83,6.99)
						for k in 6:
							var a:=k/6.0
							var b:=(k+1)/6.0
							verge.rod((pos+Vector3.UP*6.99).lerp(next,a)+Vector3(x,-sin(a*PI)*0.45,0),(pos+Vector3.UP*6.99).lerp(next,b)+Vector3(x,-sin(b*PI)*0.45,0),0.017,DARK,-1,3)
				else:
					var pt:Vector3=road.at(i,-hw+1.6,6.75)
					verge.rod(pos+Vector3.UP*7,pt,0.075,STEEL)
					lamp.block(pt,Vector3(0.88,0.14,0.42),Color("fff3c8"))
					if theme==2:
						var light:=OmniLight3D.new()
						light.position=pt-Vector3.UP*1.35
						light.omni_range=11
						light.light_energy=3.1
						light.light_color=Color("ffb577")
						light.distance_fade_enabled=true
						light.distance_fade_begin=48
						light.distance_fade_length=22
						add_child(light)
		terrain.build(self,1,0,false,false)
		verge.build(self)
		pine.build(self)
		lamp.build(self,1,0,true,false)
		trees.append(detail.build(self,1,0,false,false))
	var flags:=Batch.new()
	for s in [0,road.n]:
		for i in 20:
			for z in 2:
				strip(flags,s+z*0.54,s+(z+1)*0.54,-hw+i*hw/10.0,-hw+(i+1)*hw/10.0,0.021,DARK if (i+z)%2 else Color.WHITE)
		for side in [-1,1]:
			var foot:Vector3=road.at(s,(hw+0.3)*side)
			flags.rod(foot,foot+Vector3.UP*4,0.08,RED)
			flags.rod(foot+Vector3.UP*1.3,foot+Vector3.UP*4,0.27,RED if s==0 else Color.WHITE,-1,4)
	flags.build(self)
	var zones:=Batch.new()
	for gate in road.info.gates:
		var edge:float=gate[1]*hw
		for i in range(gate[0]-7,gate[0]+7):
			strip(zones,i,i+1,edge-gate[1]*0.55,edge-gate[1]*3.2,0.035,Color("2ccdaa") if i%2 else Color("225e62"))
			if i%3==0:
				zones.block(road.at(i,edge,1.1),Vector3(0.1,1.1,0.1),Color("24ffcc"))
	markers=zones.build(self,1,0,true,false)
	markers.visible=false
	headlamp=SpotLight3D.new()
	headlamp.spot_range=46
	headlamp.spot_angle=36
	headlamp.spot_attenuation=0.8
	headlamp.light_energy=6
	headlamp.spot_attenuation=0.66
	headlamp.spot_range=58
	headlamp.light_color=Color("fff0d6")
	headlamp.visible=theme!=0
	add_child(headlamp)
	if theme==0:
		petals()

func strip(batch,l:float,r:float,a:float,b:float,y:float,c:Color):
	batch.quad(road.at(l,a,y),road.at(l,b,y),road.at(r,b,y),road.at(r,a,y),c)

func fir(mesh,pos:Vector3):
	var h:=rng.randf_range(6.6,15)
	var col:=Color("214d41").lerp(Color("49663b"),rng.randf())
	mesh.rod(pos,pos+Vector3.UP*h*0.65,0.19,Color("382d31"),0.08,5)
	for i in 4:
		var u:=i/4.0
		mesh.rod(pos+Vector3.UP*h*(0.15+u*0.7),pos+Vector3.UP*h*(0.59+u*0.62),h*0.212*(1.0-0.82*u),col.lightened(0.073*u),0.02,8)

func cherry(mesh,pos:Vector3):
	var h:=rng.randf_range(4.5,6.3)
	var bark:=Color("452e36")
	var fork:=pos+Vector3.UP*h*0.62
	mesh.rod(pos,fork,0.24,bark,0.18)
	for i in 6:
		var a:=TAU*(i+rng.randf()*0.75)/6
		var end:=pos+Vector3(cos(a)*2.1,h+rng.randf_range(-0.72,1.35),sin(a)*2.1)
		mesh.rod(fork,end,0.139,bark,0.048,5)
		var c:=Color("cd527a").lerp(Color("ffbdd4"),rng.randf_range(0.25,0.9))
		mesh.ellipsoid(end,Vector3(2.17,1.74,2.1),c,4,7)
		for j in 3:
			mesh.ellipsoid(end+Vector3(rng.randf_range(-1.78,1.78),rng.randf_range(-1.16,1.36),rng.randf_range(-1.63,1.63)),Vector3(1.02,0.88,1.06),c.lightened(0.08),3,5)

func petals():
	particles=GPUParticles3D.new()
	var mat:=ParticleProcessMaterial.new()
	mat.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents=Vector3(14,3,14)
	mat.direction=Vector3(-1,-1,0.5)
	mat.spread=44
	mat.initial_velocity_min=0.9
	mat.initial_velocity_max=2.2
	mat.gravity=Vector3(-0.1,-0.24,0)
	mat.angular_velocity_min=-155
	mat.angular_velocity_max=165
	particles.process_material=mat
	var petal:=QuadMesh.new()
	petal.size=Vector2(0.051,0.044)
	var pink:=StandardMaterial3D.new()
	pink.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	pink.albedo_color=Color("ffaacc")
	petal.material=pink
	particles.draw_pass_1=petal
	particles.lifetime=5
	particles.amount=370
	particles.preprocess=2.5
	particles.visibility_aabb=AABB(Vector3(-32,-22,-32),Vector3(64,39,64))
	add_child(particles)

func quality(level:int):
	sun.shadow_enabled=level>0
	sun.directional_shadow_max_distance=65 if level==2 else 35
	if particles:
		particles.visible=level>0
	for obj in trees:
		obj.visible=level>0
		obj.visibility_range_end=120 if level==2 else 62

func follow(p:Vector3):
	backdrop.position=p*Vector3(1,0.6,1)
	if particles:
		particles.position=p+Vector3(2,4,0)
