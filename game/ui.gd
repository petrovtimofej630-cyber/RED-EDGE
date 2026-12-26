extends Control
const DISPLAY=preload("res://art/title.ttf")
const TEXT=preload("res://art/ui.ttf")
const Race=preload("res://game/session.gd")
const RED=Color("ff4d3e")
const SUN=Color("ffbd60")
const ICE=Color("86e5e0")
const LIGHT=Color("e9eef6")
const WHITE=Color("ffffff")
const DIM=Color("acbdcd")
const INK=Color("0c1220")
const PANEL=Color("101a28f5")
const GLASS=Color("0b1321c9")
const EDGE=Color("ffffff36")
var game
var touches:={}
var buttons:={}
var scale_ui:=1.0
var x0:=0.0
var y0:=0.0
var W:=1280.0
var H:=720.0
var steer_val:=0.0
var gas_val:=0.0

func rect(x:float,y:float,w:float,h:float,col:Color,rad:=0):
	if rad==0:
		draw_rect(Rect2(x,y,w,h),col)
	else:
		var s:=StyleBoxFlat.new()
		s.bg_color=col
		s.set_corner_radius_all(rad)
		draw_style_box(s,Rect2(x,y,w,h))

func label(s:String,x:float,y:float,sz:int,c:=WHITE,font:Font=TEXT,align:=0):
	var origin:=Vector2(x,y)
	if align!=0:
		origin.x-=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*align*0.5
	draw_string(font,origin,s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func line(a:Vector2,b:Vector2,c:Color,w:float):
	draw_line(a,b,c,w,true)

func poly(pts:Array,c:Color):
	draw_colored_polygon(PackedVector2Array(pts),c)

func button(id:String,x:float,y:float,w:float,h:float,title:String,bright:=false,sz:=19):
	buttons[id]=Rect2(x,y,w,h)
	var bg:=RED if bright else Color("203045f5")
	if pressed(id):
		bg=bg.lightened(0.23)
	rect(x,y,w,h,bg,9)
	label(title,x+0.5*w,y+0.5*h+sz*0.36,sz,WHITE,TEXT,1)

func event(e):
	if e is InputEventScreenTouch:
		var p:Vector2=(e.position-Vector2(x0,y0))/scale_ui
		if e.pressed:
			for id in buttons:
				if buttons[id].has_point(p):
					if id in ["gas","brake","hand","left","right","slider"]:
						touches[e.index]=[id,p]
					else:
						game.act(id)
					return
		else:
			touches.erase(e.index)
	elif e is InputEventScreenDrag and touches.has(e.index):
		var pos:Vector2=(e.position-Vector2(x0,y0))/scale_ui
		var touch=touches[e.index]
		touch[1]=pos
		if touch[0] in ["left","right","brake","gas"]:
			for key in ["left","right","brake","gas"]:
				if buttons.has(key) and buttons[key].has_point(pos):
					touch[0]=key

func pressed(id:String)->bool:
	for t in touches.values():
		if t[0]==id: return true
	return false

func control()->Vector4:
	var left:=pressed("left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right:=pressed("right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var turn:=float(right)-float(left)
	var accel:=float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var brake:=float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or pressed("brake"))
	var hand:=pressed("hand") or Input.is_key_pressed(KEY_SPACE)
	if Input.get_connected_joypads().size():
		var dev:int=Input.get_connected_joypads()[0]
		var stick:=Input.get_joy_axis(dev,JOY_AXIS_LEFT_X)
		if absf(stick)>0.08: turn=stick
		accel=maxf(accel,Input.get_joy_axis(dev,JOY_AXIS_TRIGGER_RIGHT))
		brake=maxf(brake,Input.get_joy_axis(dev,JOY_AXIS_TRIGGER_LEFT))
		hand=hand or Input.is_joy_button_pressed(dev,JOY_BUTTON_A)
	if game.steering==2 and turn==0:
		turn=clampf(Input.get_accelerometer().x/4.7,-1,1)
	for touch in touches.values():
		if touch[0]=="slider": turn=clampf((touch[1].x-183)/121,-1,1)
		if touch[0]=="gas": accel=clampf((H-24-touch[1].y)/144,0.18,1.0)
	steer_val=turn
	gas_val=accel
	return Vector4(turn,accel,brake,float(hand))

func _draw():
	if not game or not game.car: return
	buttons.clear()
	var padding:=Vector2.ZERO
	if OS.get_name()=="Android":
		var area:=DisplayServer.get_display_safe_area()
		var scr:=DisplayServer.screen_get_size()
		if area.has_area() and scr.x>0 and scr.y>0:
			padding=Vector2(maxi(area.position.x,scr.x-area.end.x),maxi(area.position.y,scr.y-area.end.y))*size/Vector2(scr)
			padding=padding.min(size*0.11)
	x0=padding.x
	y0=padding.y
	scale_ui=minf((size.x-2*x0)/1280,(size.y-2*y0)/720)
	W=(size.x-2*x0)/scale_ui
	H=(size.y-2*y0)/scale_ui
	draw_set_transform(padding,0,Vector2.ONE*scale_ui)
	match game.state:
		game.INTRO: intro()
		game.GARAGE: garage()
		game.DRIVE: drive()
		game.PAUSE,game.FINISH,game.SETTINGS: overlay()

func mark(p:Vector2,k:float):
	for i in 3:
		var q:=p+Vector2(k*i*0.37,0)
		poly([q,q+Vector2(0.29*k,0),q+Vector2(0.7*k,-k),q+Vector2(0.41*k,-k)],RED if i<2 else WHITE)

func intro():
	var t:float=game.time_in
	var shade:=0.42*smoothstep(3.7,4.6,t)
	rect(-500,-400,W+1000,H+800,Color(0.014,0.022,0.042,maxf(shade,1-smoothstep(0,0.7,t))))
	rect(-500,-420,W+1000,492,INK)
	rect(-500,H-72,W+1000,482,INK)
	if t<3.65:
		mark(Vector2(51,H-116),25)
		label("R E D L I N E    /    0 1",106,H-118,16)
		label(game.car.spec.name if t<1.85 else game.road.info.name.to_upper(),W-47,H-118,20,WHITE,TEXT,2)
	else:
		var k:=smoothstep(3.65,4.25,t)
		var y:=H*0.5+32*(1-k)
		mark(Vector2(W*0.5-40,y-77),56)
		label("КРАСНАЯ КРОМКА",W/2,y+41,112,Color(1,1,1,k),DISPLAY,1)
		label("R E D L I N E    P A S S      /      0 1",W/2,y+93,22,LIGHT,TEXT,1)
	rect(0,H-74,W*minf(1,t/6.2),3,RED)
	label("КАСАНИЕ  /  ПРОПУСТИТЬ",W-40,H-29,15,DIM,TEXT,2)

func route_map(x:float,y:float,w:float,h:float):
	var a:=Vector2(INF,INF)
	var b:=-a
	var pts:=PackedVector2Array()
	for i in range(0,game.road.n+1,5):
		var p:Vector2=game.road.points[i]
		var v:=Vector2(p.y,-p.x)
		a=a.min(v)
		b=b.max(v)
		pts.append(v)
	var s:=minf(w/maxf(1,b.x-a.x),h/maxf(1,b.y-a.y))
	for i in pts.size():
		pts[i]=(pts[i]-0.5*(a+b))*s+Vector2(x+w/2,y+h/2)
	draw_polyline(pts,Color("7489a3"),3,true)
	draw_circle(pts[0],4.6,ICE,true,-1,true)
	draw_circle(pts[-1],4.6,RED,true,-1,true)

func selector(y:float,back:String,next:String,desc:String,title:String):
	var x:=W-422
	rect(x,y,378,84,Color("1c293c"),8)
	buttons[back]=Rect2(x,y,55,84)
	buttons[next]=Rect2(x+55,y,323,84)
	label("‹",x+26,y+54,37,DIM,TEXT,1)
	label("›",x+351,y+54,37,LIGHT,TEXT,1)
	label(desc,x+58,y+27,15,DIM)
	label(title,x+57,y+61,24,WHITE)

func garage():
	var data:Dictionary=game.car.spec
	var x:=W-466
	rect(x,-400,1040,H+800,PANEL)
	rect(-400,-400,x+400,501,Color("0a1222d7"))
	mark(Vector2(42,67),34)
	label("КРАСНАЯ КРОМКА",114,66,38,WHITE,DISPLAY)
	label("ГАРАЖ   /   %02d    —    10"%(game.garage+1),x-37,62,18,LIGHT,TEXT,2)
	rect(-400,H-161,x+400,690,Color("0a1222ef"))
	button("previous",40,H-119,74,78,"‹",false,40)
	button("next",x-115,H-119,74,78,"›",false,40)
	label(data.name,143,H-81,53,WHITE,DISPLAY)
	label(data["class"],144,H-46,19,DIM)
	for i in 10:
		rect(144+i*26,H-23,20,4,RED if i==game.garage else Color("486078"))
	label("%d л.с."%data.power,x-144,H-83,27,WHITE,TEXT,2)
	label("%d кг  /  Задний"%data.mass,x-144,H-46,18,DIM,TEXT,2)
	label("НАСТРОЙКА ЗАЕЗДА",x+44,65,33,WHITE,DISPLAY)
	button("settings",W-117,24,72,56,"•••",false,21)
	selector(111,"backtrack","track","ТРАССА  %02d   /   %d м"%[game.course+1,game.road.n],game.road.info.name)
	route_map(x+54,216,359,78)
	label(game.road.info.place,x+44,324,18,LIGHT)
	selector(352,"backmode","mode","РЕЖИМ   %02d / 04"%(game.mode+1),Race.TITLES[game.mode])
	draw_multiline_string(TEXT,Vector2(x+44,474),Race.HELP[game.mode],HORIZONTAL_ALIGNMENT_LEFT,375,18,-1,DIM)
	var record:float=game.best()
	var result:String=game.race.display(record,game.road.info.gates.size()) if record>=0 else "—"
	label("ЛИЧНЫЙ РЕКОРД" if game.mode else "БЕЗ ТАЙМЕРА",x+44,H-165,15,DIM)
	label(result if game.mode else "∞",W-45,H-165,20,ICE,TEXT,2)
	button("go",x+44,H-127,378,83,"НА СТАРТ     ›",true,24)

func overlay():
	rect(-400,-400,W+800,H+800,Color("070c18b7"))
	var x:=W/2-300
	var y:=H/2-316
	var s:int=game.state
	rect(x,y,600,632,PANEL,18)
	mark(Vector2(x+43,y+73),32)
	label("НАСТРОЙКИ" if s==game.SETTINGS else ("ФИНИШ" if s==game.FINISH else "ПАУЗА"),x+108,y+75,41,WHITE,DISPLAY)
	if s==game.SETTINGS:
		var options=[
			["steering","Руление",["Кнопки","Ползунок","Наклон"][game.steering]],
			["assist","Помощь рулём","Вкл" if game.assist else "Выкл"],
			["quality","Графика",["Низкая","Средняя","Высокая"][game.quality]],
			["limit","Лимит FPS",str(game.fps_cap)],
			["telemetry","Шины на экране","Вкл" if game.telemetry else "Выкл"],
			["noise","Звуки","Вкл" if game.noise else "Выкл"]]
		for i in options.size():
			var o:Array=options[i]
			label(o[1],x+43,y+151+i*68,20,LIGHT)
			button(o[0],x+345,y+114+i*68,210,54,o[2]+"   ›")
		button("return",x+44,y+542,511,62,"ГОТОВО",true)
	else:
		label(game.car.spec.name+"   /   "+game.road.info.name,x+42,y+122,20,DIM)
		if s==game.FINISH:
			label(game.race.display(game.race.result(),game.road.info.gates.size()),x+42,y+225,76,WHITE,DISPLAY)
			label("ЛИЧНЫЙ РЕКОРД" if game.record else Race.TITLES[game.mode].to_upper(),x+44,y+276,21,ICE)
			label("Время %.2f с    /    Штраф %.0f с"%[game.race.time,game.race.penalty],x+44,y+327,19,DIM)
		else:
			button("resume",x+44,y+178,512,80,"ПРОДОЛЖИТЬ",true)
			button("settings",x+44,y+275,512,70,"НАСТРОЙКИ")
		button("go",x+44,y+395,512,78,"ПОВТОРИТЬ" if s==game.FINISH else "ЗАНОВО",s==game.FINISH)
		button("menu",x+44,y+497,512,78,"В ГАРАЖ")

func gauge(origin:Vector2,radius:float,value:float,txt:String):
	draw_circle(origin,radius+4,Color("66717a"),true,-1,true)
	draw_circle(origin,radius,INK,true,-1,true)
	for j in 33:
		var a:=2.35+j/32.0*4.74
		var unit:=Vector2(cos(a),sin(a))
		var major:=j%4==0
		line(origin+unit*(radius-(11 if major else 6)),origin+unit*(radius-2),WHITE if j<28 else RED,2.4 if major else 1.0)
		if major:
			label(str(j/4),origin.x+unit.x*(radius-20),origin.y+unit.y*(radius-20)+4,10,WHITE,TEXT,1)
	var angle:=2.35+clampf(value,0,1)*4.74
	line(origin,origin+Vector2(cos(angle),sin(angle))*(radius-8),RED,3.8)
	draw_circle(origin,5,WHITE)
	label(txt,origin.x,origin.y+25,12,ICE,TEXT,1)

func cockpit():
	var m:=W*0.49
	var y:=H*0.68
	var bar:=Color("171b24")
	var dark:=Color("090e17")
	poly([Vector2(-480,-420),Vector2(W+480,-420),Vector2(W+480,142),Vector2(W*0.81,91),Vector2(0.65*W,73),Vector2(W*0.32,73),Vector2(-480,114)],dark)
	for x in [-1,1]:
		var edge:=0.0 if x<0 else W
		poly([Vector2(edge-x*0.198*W,69),Vector2(edge-x*0.132*W,69),Vector2(edge+x*0.027*W,y+56),Vector2(edge-x*0.04*W,y+56)],bar)
		line(Vector2(edge-x*0.195*W,71),Vector2(edge-x*0.04*W,y+45),Color("393f48"),4)
	rect(W*0.75-13,25,24,93,dark,7)
	rect(W*0.75-153,86,306,96,dark,14)
	draw_set_transform(Vector2(x0+W*1.5*scale_ui,y0),0,Vector2(-scale_ui,scale_ui))
	draw_texture_rect(game.rear.get_texture(),Rect2(W*0.75-143,94,286,78),false,Color("bfd2df"))
	draw_set_transform(Vector2(x0,y0),0,Vector2.ONE*scale_ui)
	poly([Vector2(-520,H+440),Vector2(-520,y+66),Vector2(W*0.26,y-28),Vector2(m,y-36),Vector2(W*0.75,y-20),Vector2(W+520,y+70),Vector2(W+520,H+440)],bar)
	rect(-500,y+49,W+1000,7,Color("727585"))
	rect(-500,y+58,W+1000,500,dark)
	for j in 6:
		rect(m+174,y+67+j*11,326,4,Color("26303b"))
	rect(m+164,y-52,148,104,dark,9)
	label(game.car.spec.name,m+176,y-17,16,WHITE)
	label("%03d КМ/Ч  •  %s"%[int(game.car.speed*3.6),"R" if game.car.gear<0 else str(game.car.gear)],m+176,y+23,15,ICE)
	draw_circle(Vector2(m,y+65),142,dark,true,-1,true)
	var v=game.car
	gauge(Vector2(m-69,y+42),59,v.speed*3.6/240.0,"%03d"%int(v.speed*3.6))
	gauge(Vector2(m+69,y+42),59,v.rpm/8000.0,"%d"%int(v.rpm))
	var origin:=Vector2(m,y+H*0.232)
	var a:float=v.steer*5.25
	draw_arc(origin,173,0,TAU,92,Color("444953"),38,true)
	draw_arc(origin,173,0,TAU,92,Color("141923"),31,true)
	for j in [0,PI*0.5,PI]:
		var arm:=Vector2(cos(a+j),sin(a+j))
		line(origin,origin+160*arm,Color("242e3a"),35)
		line(origin,origin+145*arm,Color("707981"),5)
	draw_arc(origin,173,-1.62+a,-1.52+a,5,RED,32,true)
	draw_circle(origin,66,Color("171c24"),true,-1,true)
	draw_circle(origin,31,Color("3c4656"),true,-1,true)
	label(v.spec.tag,m,origin.y+10,26,WHITE,TEXT,1)

func tires_panel():
	var c=game.car
	rect(31,28,315,159,GLASS,10)
	buttons["forces"]=Rect2(31,28,315,202)
	if game.forces:
		label("2 / 2",46,54,13,DIM)
		label("Н / КОЛ.    УВОД    БУКС     СЦЕП.",99,54,13,DIM)
		for j in 4:
			var tire=c.wheels[j]
			var row:=84+29*j
			label(["ПЛ","ПП","ЗЛ","ЗП"][j],52,row,16,ICE)
			label("%d"%int(tire.load),123,row,16,WHITE,TEXT,1)
			label("%.1f°"%rad_to_deg(tire.alpha),185,row,16,WHITE,TEXT,1)
			label("%d%%"%int(clampf(tire.slip*100,-999,999)),245,row,16,WHITE,TEXT,1)
			label("%.2f"%tire.mu,309,row,16,WHITE,TEXT,1)
		return
	label("°C  1/2",46,54,13,DIM)
	label("СЛОЙ   ЯДРО   ДИСК   БАР    ИЗН.",103,54,13,DIM)
	for i in 4:
		var w=c.wheels[i]
		var y:=84+i*29
		var col:=ICE if w.surface<55 else (SUN if w.surface<108 else RED)
		rect(44,y-15,4,17,col)
		label(["ПЛ","ПП","ЗЛ","ЗП"][i],54,y,16,WHITE)
		label("%3d"%int(w.surface),124,y,17,col,TEXT,1)
		label("%3d"%int(w.core),171,y,17,WHITE,TEXT,1)
		label("%3d"%int(w.rim),219,y,17,WHITE,TEXT,1)
		label("%.2f"%w.pressure,266,y,16,LIGHT,TEXT,1)
		label("%.0f%%"%(w.wear*100),312,y,15,DIM,TEXT,1)

func touch_key(id:String,x:float,y:float,w:float,h:float,caption:String,sz:=19):
	buttons[id]=Rect2(x,y,w,h)
	var fill:=Color("101a28b9") if not pressed(id) else Color("ea4b37df")
	rect(x,y,w,h,fill,18)
	if id=="gas":
		var k:=gas_val if gas_val>0 else 0.045
		rect(x+w-16,y+h-14-(h-28)*k,6,(h-28)*k,ICE,3)
	label(caption,x+w*0.5,y+h*0.5+sz*0.34,sz,WHITE,TEXT,1)

func drive():
	if game.cam==2: cockpit()
	var car=game.car
	var race=game.race
	var mid:=W*0.5
	if game.telemetry: tires_panel()
	rect(mid-179,28,358,67,GLASS,11)
	var summary:="СПУСК  %02d    /    %d м"%[race.runs+1,int(game.road.n-car.s)]
	if game.mode==1: summary="%06d     × %.1f"%[int(race.score),race.multiplier]
	if game.mode==2: summary="%.2f с     + %.0f"%[race.time,race.penalty]
	if game.mode==3: summary="ЗОНЫ     %02d  /  %02d"%[race.passed.size(),game.road.info.gates.size()]
	label(summary,mid,68,24,ICE if race.drifting else WHITE,TEXT,1)
	rect(mid-158,81,316,4,EDGE)
	rect(mid-158,81,316*clampf(car.s/game.road.n,0,1),4,RED)
	button("reset",W-335,28,86,59,"СБРОС",false,15)
	button("camera",W-237,28,124,59,"КАМЕРА",false,16)
	button("pause",W-101,28,70,59,"II",false,24)
	if race.message_time>0 or not race.running:
		var msg:String=race.notice if race.message_time>0 else "НАЖМИ ГАЗ ДЛЯ СТАРТА"
		rect(mid-176,113,352,48,GLASS,8)
		label(msg,mid,144,17,WHITE,TEXT,1)
	if game.steering==0:
		touch_key("left",36,H-162,134,128,"‹",72)
		touch_key("right",187,H-162,134,128,"›",72)
	elif game.steering==1:
		touch_key("slider",34,H-157,300,117,"")
		line(Vector2(62,H-96),Vector2(304,H-96),DIM,4)
		draw_circle(Vector2(183+121*steer_val,H-96),31,WHITE,true,-1,true)
	else:
		rect(36,H-116,262,74,GLASS,15)
		label("НАКЛОН",167,H-83,16,WHITE,TEXT,1)
		rect(63,H-67,208,3,DIM)
		draw_circle(Vector2(167+104*steer_val,H-66),9,ICE)
	touch_key("gas",W-158,H-231,126,197,"ГАЗ",23)
	touch_key("brake",W-305,H-153,130,119,"ТОРМОЗ",19)
	touch_key("hand",W-335,H-247,160,79,"РУЧНИК",19)
	if game.cam!=2:
		var sp:=W-462.0 if W>1440 else 178.0
		var sy:=H-34 if W>1440 else H-195
		rect(sp-122,sy-80,242,86,GLASS,13)
		label("%03d"%roundi(car.speed*3.6),sp-40,sy-25,48,WHITE,DISPLAY,1)
		label("КМ/Ч",sp+20,sy-32,14,DIM)
		label("R" if car.gear<0 else str(car.gear),sp+85,sy-27,32,ICE,DISPLAY,1)
		rect(sp-103,sy-13,205,5,EDGE)
		rect(sp-103,sy-13,205*minf(1,car.rpm/car.spec.redline),5,RED)
	if game.telemetry:
		rect(31,192,315,38,GLASS,8)
		label("%04d ОБ/МИН     %02d°    %d FPS"%[int(car.rpm),int(absf(rad_to_deg(car.beta))),Engine.get_frames_per_second()],188,217,15,ICE if race.drifting else LIGHT,TEXT,1)
