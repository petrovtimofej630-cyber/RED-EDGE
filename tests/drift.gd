extends SceneTree
# Synthetic flat skid pad. The driver acts only through the usual inputs.
# A run must sustain countersteer and recover. A spin does not pass.
const Car = preload("res://game/car.gd")
const Road = preload("res://game/route.gd")
const STEP = 1.0/120.0

func data(n):
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+n+".json"))

func run_car(c, direction:float) -> Dictionary:
	c.assist=false
	c.reset(400)
	var time:=0.0
	while c.speed<16 and time<10.0:
		c.tick(STEP,0,0.42,0,false)
		time+=STEP
	var held:=0
	var longest:=0
	var peak:=0.0
	var distance:=0.0
	var meters:=0.0
	var clean:bool=c.speed>=16
	for i in 720:
		var t:=i*STEP
		var goal:=0.37*(1-smoothstep(3.5,4.2,t))
		var beta:float=c.beta*direction
		var yaw:float=c.yaw*direction
		var gas:=clampf(0.58+0.6*(goal+beta),0.14,0.86) if t<3.5 else 0.14
		var steer:=beta+0.127+0.33*(beta+goal)-0.25*(yaw-0.42)
		if t<0.24:
			steer=0.135
		if t>=3.5:
			steer=beta+0.24*(beta+goal)-0.27*yaw
		var turn:=clampf(steer*direction/deg_to_rad(c.spec.lock),-1,1)
		c.tick(STEP,turn,gas,0,t>=0.18 and t<0.35)
		var angle:float=-rad_to_deg(c.beta)*direction
		if angle>15 and angle<45 and c.steer*direction<0 and c.speed>8:
			held+=1
			distance+=c.speed*STEP
			if held>longest:
				longest=held
				meters=distance
		else:
			held=0
			distance=0
		peak=maxf(peak,absf(angle))
		clean=clean and not c.hit and c.vel.is_finite() and peak<60
	var good:bool=clean and longest*STEP>2.5 and absf(c.beta)<deg_to_rad(3) and absf(c.yaw)<0.1 and c.speed>8
	return {"peak":peak,"held":longest*STEP,"meters":meters,"exit_speed":c.speed*3.6,"passed":good}

func _init():
	var road=Road.new({"length":1200,"arcs":[[1200,0]],"width":500,"slope":0})
	road.elevations.fill(0)
	var tire=data("tires")
	var dynamics=data("dynamics")
	var ok:=true
	var count:=0
	for spec in data("cars"):
		var left=run_car(Car.new(spec,tire,dynamics,road),-1)
		var right=run_car(Car.new(spec,tire,dynamics,road),1)
		for p in [left,right]:
			count+=int(p.passed)
			ok=ok and p.passed
		ok=ok and absf(left.peak-right.peak)<1 and absf(left.held-right.held)<0.1
		print("%s L/R peak %.1f/%.1f deg, held %.2f/%.2f s, distance %.1f/%.1f m, exit %.1f/%.1f km/h" % [spec.name,left.peak,right.peak,left.held,right.held,left.meters,right.meters,left.exit_speed,right.exit_speed])
	print("Sustained drift with recovery %d/20, overall pass %s"%[count,ok])
	quit(0 if ok and count==20 else 1)
