extends SceneTree
# Automated low-speed laps using the same vehicle inputs. No teleportation.
const Car=preload("res://game/car.gd")
const Road=preload("res://game/route.gd")
func data(n):
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+n+".json"))
func _init():
	var count:=0
	var tire=data("tires")
	var dynamics=data("dynamics")
	for spec in data("tracks"):
		var t=Road.new(spec)
		for p in data("cars"):
			var c=Car.new(p,tire,dynamics,t)
			var hits:=0
			var max_offset:=0.0
			var peak:=0.0
			c.assist=false
			for i in 23500:
				var u:=maxf(0.0,c.longitudinal)
				var gap:=5.3+0.29*u
				var target:Vector2=t.pos(c.s+gap)-c.p
				var angle:=wrapf(atan2(target.x,target.y)-c.heading,-PI,PI)
				var delta:=atan2(2*p.base*sin(angle),target.length())
				var bend:=absf(t.heading(c.s+12)-t.heading(c.s))/12
				var cruise:=minf(15,sqrt(3.2/maxf(0.008,bend)))
				var power:=clampf(0.09+0.08*(cruise-u),0,0.31)
				var brake:=clampf((u-cruise)*0.109,0,0.36)
				c.tick(1.0/120.0,clampf(delta/deg_to_rad(p.lock),-1,1),power,brake,false)
				hits+=int(c.hit)
				max_offset=maxf(max_offset,absf(c.offset))
				peak=maxf(peak,c.speed)
				if c.s>=t.n:
					count+=1
					break
			print("%s %d m: %.1f m, hits %d, off %.2f m, max %.1f km/h" % [p.name,t.n,c.s,hits,max_offset,3.6*peak])
	print("Complete routes ",count,"/30")
	quit(0 if count==30 else 1)
