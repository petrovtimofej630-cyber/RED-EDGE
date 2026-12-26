extends SceneTree
const Car = preload("res://game/car.gd")
const Road = preload("res://game/route.gd")
func data(n):
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+n+".json"))
func _init():
	var road = Road.new({"length":1200,"arcs":[[1200,0]],"width":500,"slope":0})
	road.elevations.fill(0)
	var tire = data("tires")
	var dynamics = data("dynamics")
	var ok = true
	for tr in data("tracks"):
		var t = Road.new(tr)
		var dist = INF
		for i in range(0,t.n,5):
			for j in range(i+50,t.n,5):
				dist = min(dist,t.points[i].distance_to(t.points[j]))
		print(tr.name," ",dist)
		ok = ok and dist>15
	for spec in data("cars"):
		var c = Car.new(spec,tire,dynamics,road)
		c.assist=false
		var m:=0.0
		# Use the same entry speed to compare stopping distances.
		var launch_ticks=0
		while c.speed*3.6<60 and launch_ticks<1440:
			c.tick(1.0/120.0,0,1,0,false)
			launch_ticks+=1
			m = maxf(m,c.speed)
		var start=c.p.y
		var brake_ticks=0
		while c.speed>0.3 and brake_ticks<1100:
			c.tick(1.0/120.0,0,0,1,false)
			brake_ticks+=1
		var distance=c.p.y-start
		var peak=0.0
		var spin=0.0
		c.reset(0)
		for i in 760:
			c.tick(1.0/120.0,0.22 if i>=360 and i<470 else 0.0,1,0,i>=390 and i<427)
			if i>375 and i<530:
				peak=maxf(peak,absf(rad_to_deg(c.beta)))
			spin=maxf(spin,absf(c.yaw))
		print("%s   0-60 in %.2fs, %.1f m, %d ticks, %.1f deg, %.2f rad/s, %.1f C, %.2f bar" % [spec.name,launch_ticks/120.0,distance,brake_ticks,peak,spin,c.wheels[3].surface,c.wheels[3].pressure])
		ok=ok and launch_ticks<1440 and m*3.6>=60 and brake_ticks<1100 and distance>8 and peak>5 and c.p.is_finite() and c.wheels[3].surface>22
	quit(0 if ok else 1)
