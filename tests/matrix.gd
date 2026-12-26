extends SceneTree
const Car=preload("res://game/car.gd")
const Road=preload("res://game/route.gd")
const Race=preload("res://game/session.gd")
func data(n):
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+n+".json"))
func _init():
	var ok=true
	var count=0
	var tires=data("tires")
	var dynamics=data("dynamics")
	for course in data("tracks"):
		var road=Road.new(course)
		for car in data("cars"):
			var c=Car.new(car,tires,dynamics,road)
			for mode in 4:
				var race=Race.new(mode)
				c.reset(0)
				race.running=true
				for i in 155:
					c.tick(1.0/120,0.0,0.5,0,false)
					race.advance(1.0/120,c)
				ok=ok and c.speed>0.5 and c.s>0.5 and not race.done
				c.beta=0.4
				c.speed=12
				c.longitudinal=11
				for gate in course.gates:
					c.s=gate[0]
					c.offset=(road.half-1.6)*gate[1]
					race.advance(1.0/120,c)
				ok=ok and (mode!=3 or race.passed.size()==course.gates.size())
				race.impact()
				ok=ok and race.multiplier==1 and (mode!=2 or race.penalty==2)
				c.reset(road.n-3.0)
				c.vel=Road.fwd(c.heading)*12.0
				for w in c.wheels:
					w.omega=12/c.spec.radius
				for i in 50:
					c.tick(1.0/120,0.0,0.3,0,false)
					race.advance(1.0/120,c)
					if race.done or race.runs>0:
						break
				ok=ok and ((mode==0 and race.runs==1) or (mode>0 and race.done and race.result()>0))
				count+=1
	print("Start, gate, impact and finish cases: ",count," passed=",ok)
	quit(0 if ok and count==120 else 1)
