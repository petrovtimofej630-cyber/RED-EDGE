extends SceneTree
const Tire=preload("res://game/tire.gd")
func data(n):
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+n+".json"))
func _init():
	var p=data("tires")
	var w=Tire.new(p)
	var cold=w.grip(3300)
	w.surface=p.optimal_c
	var warm=w.grip(3300)
	var load=w.grip(6000)
	w.surface=180
	var hot=w.grip(3300)
	w.surface=p.ambient_c
	var car=data("cars")[0]
	# Constant-speed test drum. Torque cut as tread speed reaches 38 m/s.
	for i in 7800:
		w.solve(1.0/120,18,4,3350,1580.0*clampf((38-w.omega*car.radius)/2.0,0,1),0,car)
	var high=w.surface
	for i in 6000:
		w.solve(1.0/120,0,0,3350,0,2000,car)
	print("Cold / in range / hot ",cold," ",warm," ",hot,"; peak then cooled ",high," -> ",w.surface," pressure ",w.pressure)
	var ok=high>p.hot_c and high<220 and warm>cold and warm>hot and load<warm and high>w.surface and w.pressure>p.cold_bar and w.wear>0 and w.core>p.ambient_c and w.rim>p.ambient_c
	quit(0 if ok else 1)
