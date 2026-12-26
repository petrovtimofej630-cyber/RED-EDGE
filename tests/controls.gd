extends SceneTree
var game
var failures:=0
func _initialize():
	call_deferred("start")
func check(b:bool,label:String):
	if not b:
		printerr("CHECK FAILED: ",label)
		failures+=1
func touch(id:String,index:int,down:bool):
	var e=InputEventScreenTouch.new()
	e.pressed=down
	e.index=index
	if down:
		var r:Rect2=game.hud.buttons[id]
		e.position=r.get_center()*game.hud.scale_ui+Vector2(game.hud.x0,game.hud.y0)
	game._input(e)

func start():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	game.persistence=false
	game.save=ConfigFile.new()
	game.steering=0
	game.mode=0
	game.quality=1
	game.garage=0
	game.cam=0
	game.act("skip")
	await process_frame
	await process_frame
	check(game.state==game.GARAGE,"skip")
	for i in 10:
		game.act("next")
		check(game.body.wheels.size()==4 and game.car.spec.name==game.cars[(i+1)%10].name,"next")
	for i in 3:
		game.act("track")
	game.act("go")
	for i in 4:
		game.act("camera")
		check(game.cam==(i+1)%4,"camera")
	await process_frame
	await process_frame
	if game.hud.buttons.has("gas"):
		touch("gas",0,true)
		touch("right",1,true)
		touch("hand",2,true)
		var data=game.hud.control()
		check(data.x>0.95 and data.y>0.35 and data.w==1,"multitouch")
		touch("",2,false)
		touch("",1,false)
		for j in 160:
			game._physics_process(1.0/120.0)
		touch("",0,false)
		check(game.car.s>1 and game.hud.control().y==0,"gas and release")
	else:
		# Dummy rendering servers may skip Control._draw.
		game.hud.touches={0:["gas",Vector2(1190,553)],1:["right",Vector2(240,605)],2:["hand",Vector2(1000,521)]}
		var data=game.hud.control()
		check(data.x>0.95 and data.y>0.35 and data.w==1,"multitouch mapping")
		game.hud.touches.clear()
	game.act("pause")
	check(game.state==game.PAUSE and game.hud.touches.is_empty(),"pause")
	game.act("settings")
	game.act("steering")
	game.act("quality")
	game.act("return")
	check(game.state==game.PAUSE and game.steering==1,"settings")
	game.act("resume")
	game.act("reset")
	check(game.car.speed==0 and game.state==game.DRIVE,"reset")
	game.act("menu")
	check(game.state==game.GARAGE,"garage")
	print("Controls, model changes, reset, menu, cameras -- failures ",failures)
	quit(0 if failures==0 else 1)
