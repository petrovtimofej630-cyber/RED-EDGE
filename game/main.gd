extends Node3D
const Car=preload("res://game/car.gd")
const Road=preload("res://game/route.gd")
const Body=preload("res://game/body.gd")
const World=preload("res://game/pass.gd")
const Session=preload("res://game/session.gd")
const HUD=preload("res://game/ui.gd")
const Sound=preload("res://game/sound.gd")
enum {INTRO, GARAGE, DRIVE, PAUSE, FINISH, SETTINGS}
const CAMERAS=["Погоня","У бампера","Из салона","Кино"]
var state:=INTRO
var last_page:=GARAGE
var cars:Array
var tracks:Array
var tires:Dictionary
var dyn:Dictionary
var garage:=1
var course:=0
var mode:=0
var cam:=0
var quality:=1
var steering:=0
var assist:=true
var noise:=true
var telemetry:=true
var fps_cap:=60
var record:=false
var save:=ConfigFile.new()
var road
var world
var car
var body
var race
var hud
var audio
var camera:=Camera3D.new()
var rear:SubViewport
var mirror:Camera3D
var elapsed:=0.0
var time_in:=0.0
var forces:=false
var framing:=0.0
var started:=false
var persistence:=true

func data(n:String):
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+n+".json"))

func _ready():
	cars=data("cars")
	tracks=data("tracks")
	tires=data("tires")
	dyn=data("dynamics")
	if save.load("user://pass.cfg")==OK:
		for k in ["garage","course","mode","cam","quality","steering","assist","noise","telemetry","fps_cap"]:
			set(k,save.get_value("options",k,get(k)))
	add_child(camera)
	camera.current=true
	camera.near=0.055
	camera.far=750
	var layer:=CanvasLayer.new()
	add_child(layer)
	hud=HUD.new()
	hud.game=self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	audio=Sound.new()
	add_child(audio)
	rear=SubViewport.new()
	rear.size=Vector2i(320,86)
	rear.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(rear)
	mirror=Camera3D.new()
	mirror.fov=27
	mirror.far=140
	rear.add_child(mirror)
	mirror.current=true
	change_track()
	if OS.get_cmdline_user_args().has("--garage"):
		state=GARAGE
	if OS.get_cmdline_user_args().has("--race"):
		state=DRIVE
	view(0.0,true)
	started=true

func save_options():
	if not persistence:
		return
	for k in ["garage","course","mode","cam","quality","steering","assist","noise","telemetry","fps_cap"]:
		save.set_value("options",k,get(k))
	save.save("user://pass.cfg")

func key()->String:
	return "%d-%d-%d"%[garage,course,mode]
func best():
	return save.get_value("records",key(),-1.0)

func settings():
	get_viewport().scaling_3d_scale=[0.6,0.82,1.0][quality]
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality==2 else Viewport.MSAA_DISABLED
	Engine.max_fps=fps_cap
	world.quality(quality)
	car.assist=assist

func change_track():
	if body and world and is_instance_valid(world.headlamp):
		world.headlamp.reparent(world,false)
	if world:
		world.free()
	road=Road.new(tracks[course])
	world=World.new()
	add_child(world)
	world.make(road)
	change_car()
	settings()

func change_car():
	if body:
		if world and is_instance_valid(world.headlamp) and world.headlamp.get_parent()==body:
			world.headlamp.reparent(world,false)
		body.free()
	car=Car.new(cars[garage],tires,dyn,road)
	car.assist=assist
	body=Body.new()
	add_child(body)
	body.make(car.spec)
	world.headlamp.reparent(self,false)
	world.headlamp.position=Vector3(0,0.69,-car.spec.length*0.5-0.09)
	world.headlamp.rotation.x=-0.12
	world.headlamp.reparent(body,false)
	race=Session.new(mode)
	world.markers.visible=mode==3
	view(0,true)

func change(page:int):
	state=page
	time_in=0.0
	hud.touches.clear()
	hud.buttons.clear()
	if state!=DRIVE and audio.playback:
		audio.silence()
	if state==DRIVE:
		view(0,true)
	if state==GARAGE:
		change_car()
	rear.render_target_update_mode=SubViewport.UPDATE_DISABLED

func act(id:String):
	match id:
		"skip": change(GARAGE)
		"next","previous":
			garage=posmod(garage+(1 if id=="next" else -1),cars.size())
			change_car()
		"track","backtrack":
			course=posmod(course+(1 if id=="track" else -1),tracks.size())
			change_track()
		"mode","backmode":
			mode=posmod(mode+(1 if id=="mode" else -1),4)
			race=Session.new(mode)
			world.markers.visible=mode==3
		"go":
			save_options()
			change_car()
			change(DRIVE)
		"resume": change(DRIVE)
		"pause": change(PAUSE)
		"menu": change(GARAGE)
		"settings":
			last_page=state
			change(SETTINGS)
		"return":
			settings()
			save_options()
			change(last_page)
		"assist":
			assist=not assist
			car.assist=assist
		"noise": noise=not noise
		"telemetry": telemetry=not telemetry
		"forces": forces=not forces
		"quality":
			quality=(quality+1)%3
			settings()
		"limit":
			fps_cap=30 if fps_cap==60 else 60
			settings()
		"steering": steering=(steering+1)%3
		"camera":
			cam=(cam+1)%4
			race.message(CAMERAS[cam].to_upper())
			view(0,true)
		"reset":
			car.reset(car.s)
			race.impact()
			hud.touches.clear()
			view(0,true)

func _notification(what):
	if not started:
		return
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		if state==DRIVE:
			change(PAUSE)
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		back()

func back():
	match state:
		INTRO: act("skip")
		GARAGE: get_tree().quit()
		DRIVE: act("pause")
		PAUSE: act("resume")
		SETTINGS: act("return")
		FINISH: act("menu")

func _input(e):
	if not started:
		return
	if state==INTRO and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventKey and e.pressed) or (e is InputEventJoypadButton and e.pressed)):
		act("skip")
		return
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:
			back()
		elif state==DRIVE:
			match e.keycode:
				KEY_C: act("camera")
				KEY_T: act("telemetry")
				KEY_R: act("reset")
		elif state==GARAGE:
			match e.keycode:
				KEY_ENTER: act("go")
				KEY_RIGHT: act("next")
				KEY_LEFT: act("previous")
				KEY_UP: act("track")
				KEY_DOWN: act("mode")
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_START:
			if state==DRIVE: act("pause")
			elif state==PAUSE: act("resume")
			elif state==GARAGE or state==FINISH: act("go")
		elif state==DRIVE and e.button_index==JOY_BUTTON_Y: act("camera")
		elif state==DRIVE and e.button_index==JOY_BUTTON_B: act("reset")
		elif state==GARAGE:
			match e.button_index:
				JOY_BUTTON_DPAD_RIGHT: act("next")
				JOY_BUTTON_DPAD_LEFT: act("previous")
				JOY_BUTTON_DPAD_UP: act("track")
				JOY_BUTTON_DPAD_DOWN: act("mode")
	hud.event(e)

func _physics_process(dt):
	if state!=DRIVE:
		return
	var c:Vector4=hud.control()
	if not race.running:
		if c.y<0.03 and c.z<0.1:
			return
		race.running=true
	car.tick(dt,c.x,c.y,c.z,c.w>0.1)
	race.advance(dt,car)
	if race.done:
		record=best()<0 or (race.result()<best() if mode==2 else race.result()>best())
		if record:
			save.set_value("records",key(),race.result())
			save_options()
		change(FINISH)

func _process(dt):
	elapsed+=dt
	time_in+=minf(dt,0.09)
	if state==INTRO and time_in>6.25:
		act("skip")
	view(dt,false)
	hud.queue_redraw()
	audio.mix(car,noise and state==DRIVE)

func view(dt:float,snap:bool):
	var focus:=Vector3(car.p.x,road.height(car.s)+0.013,-car.p.y)
	var axis:=Basis(Vector3.UP,-car.heading)
	var along:=axis*Vector3.FORWARD
	var incline:float=atan(car.grade)*cos(car.heading-road.heading(car.s))
	body.basis=axis*Basis(Vector3.RIGHT,incline)
	body.position=focus+body.basis*Vector3(0,0,(car.spec.bias-0.5)*car.spec.base)
	body.animate(car)
	world.follow(focus)
	var center:Vector3=body.position+Vector3.UP*0.66
	var eye:Vector3
	var look:Vector3
	var fov:=51.0
	var inside:=false
	if state==INTRO:
		var t:=time_in
		if t<1.85:
			eye=center+axis*Vector3(-1.36+t*0.84,0.14+t*0.11,3.55)
			look=center+axis*Vector3(-0.2,0.0,2.1)
			fov=32
		elif t<3.65:
			var s:=76.0+(t-1.85)*27.0
			eye=road.at(s,4.0,20-(t-1.85)*4.0)
			look=road.at(s+26,-1.0)
			fov=59
		else:
			eye=center+axis*Vector3(3.55,0.68,3.7+(t-3.65)*1.24)
			look=center
			fov=34
	elif state==GARAGE or (state==SETTINGS and last_page==GARAGE):
		var angle:=0.70+0.08*sin(elapsed*0.36)
		eye=center+axis*Vector3(9.24*sin(angle),1.68,9.24*cos(angle))
		look=center+axis*Vector3(cos(angle)*1.53,-0.08,-sin(angle)*1.53)
		fov=34
	else:
		var move_angle:float=car.heading
		if car.longitudinal>2.0:
			move_angle+=clampf(car.beta,-0.73,0.73)*0.68
		framing=move_angle if snap else lerp_angle(framing,move_angle,1.0-exp(-dt*7.9))
		var chase:=Basis(Vector3.UP,-framing)
		match cam:
			0,1:
				var low:=cam==1
				var distance:=6.95 if low else 8.3
				eye=center+chase*Vector3(0,0.77 if low else 2.45,distance)
				eye.y-=sin(incline)*distance
				look=center+chase*Vector3(0,0.26 if low else -0.23,-3.6)
				look.y+=sin(incline)*3.6
				fov=(37.0 if low else 50.0)+minf(7,car.speed*0.23)
			2:
				inside=true
				eye=body.position+body.basis*Vector3(-0.328,car.spec.height-0.14,0.12)
				look=eye+body.basis*Vector3(0.0,-0.038,-1)
				fov=64
			3:
				var idx:=floori((car.s+8)/52)
				var s:=idx*52.0+21.0
				match idx%3:
					0: eye=road.at(s,-road.half+0.35,1.64)
					1: eye=road.at(car.s-1,2.4,16.9)
					2: eye=road.at(s,road.half-0.38,1.21)
				look=center+along*0.32
				fov=49.0 if idx%3==1 else clampf(335.0/eye.distance_to(center),21,64)
	body.shell.visible=not inside
	for wheel in body.wheels:
		wheel.visible=not inside
	if inside:
		mirror.position=body.position+body.basis*Vector3(0,1.15,0.2)
		mirror.look_at(mirror.position+body.basis*Vector3(0,-0.065,1))
		if snap or Engine.get_process_frames()%3==0:
			rear.render_target_update_mode=SubViewport.UPDATE_ONCE
	else:
		rear.render_target_update_mode=SubViewport.UPDATE_DISABLED
	camera.position=eye
	camera.look_at(look)
	camera.fov=fov
