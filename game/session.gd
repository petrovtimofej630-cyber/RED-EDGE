extends RefCounted
const TITLES=["Свободный заезд","Дрифт на очки","Спринт","Клиппинг"]
const HELP=["Езжай в своём темпе. На финише начнётся новый спуск.","Набирай очки в заносе. Удар сбрасывает множитель.","Покажи лучшее время. Касание ограждения +2 с.","Коснись бирюзовых зон в заносе от 9°."]
var mode:int
var time:=0.0
var penalty:=0.0
var score:=0.0
var chain:=0.0
var grace:=0.0
var multiplier:=1.0
var running:=false
var done:=false
var progress:=0.0
var cooldown:=0.0
var passed:={}
var notice:=""
var message_time:=0.0
var drifting:=false
var runs:=0

func _init(chosen:int):
	mode=chosen

func message(text:String):
	notice=text
	message_time=1.5

func impact():
	if cooldown>0:
		return
	cooldown=1.1
	chain=0
	multiplier=1
	if mode==2:
		penalty+=2.0
		message("+2 С   /   КОНТАКТ")
	elif mode==1:
		message("СЕРИЯ СБРОШЕНА")

func advance(dt:float,car):
	if not running or done:
		return
	time+=dt
	cooldown=maxf(0,cooldown-dt)
	message_time=maxf(0,message_time-dt)
	if car.hit:
		impact()
	var angle:=absf(rad_to_deg(car.beta))
	var gain:=maxf(0,car.s-progress)
	progress=maxf(car.s,progress)
	drifting=angle>9 and angle<74 and car.longitudinal>3.5 and car.speed>5 and cooldown<=0
	if drifting and gain>0:
		chain+=gain
		grace=1.15
		multiplier=minf(5,1.0+floorf(chain/22)*0.5)
		score+=gain*angle*multiplier*minf(2,car.speed/12)
		if mode==3:
			for z in car.road.info.gates:
				if absf(car.s-z[0])<7 and car.offset*z[1]+car.spec.width*0.5>=car.road.half-3.2 and not passed.has(z[0]):
					passed[z[0]]=true
					message("ЗОНА   +1")
	else:
		grace-=dt
		if grace<0:
			multiplier=1
			chain=0
	if car.s>=car.road.n:
		if mode==0:
			runs+=1
			car.reset(0)
			progress=0
			message("СПУСК  %02d" % (runs+1))
		else:
			done=true

func result()->float:
	match mode:
		1: return floorf(score)
		2: return time+penalty
		3: return passed.size()
	return 0.0

func display(v:float,total:int)->String:
	match mode:
		1: return "%d ОЧК." % int(v)
		2: return "%.2f С" % v
		3: return "%d / %d ЗОН" % [int(v),total]
	return "ТРЕНИРОВКА"
