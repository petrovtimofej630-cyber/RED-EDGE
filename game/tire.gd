extends RefCounted

var t: Dictionary
var surface: float
var core: float
var rim: float
var pressure: float
var wear := 0.0
var slip := 0.0
var alpha := 0.0
var load := 0.0
var omega := 0.0
var angle := 0.0
var mu := 0.0
var power_loss := 0.0
var steer := 0.0
var stroke := 0.0
var stroke_v := 0.0
var shear := Vector2.ZERO
var force := Vector2.ZERO

func _init(params: Dictionary):
	t = params
	surface = t.ambient_c
	core = surface
	rim = core
	pressure = t.cold_bar

func grip(normal: float) -> float:
	var temp := 1.0
	if surface < t.optimal_c:
		temp = lerpf(t.cold_grip,1.0,smoothstep(t.ambient_c,t.optimal_c,surface))
	elif surface > t.hot_c:
		temp = lerpf(1.0,t.hot_grip,smoothstep(t.hot_c,t.hot_c+65.0,surface))
	var pressure_factor := clampf(1.0 - 0.12*pow(pressure-t.optimal_bar,2),0.60,1.0)
	var load_factor := pow(clampf(normal/3300.0,0.2,3.0),-float(t.load_sensitivity))
	return temp * load_factor * pressure_factor * lerpf(1.0,t.worn_grip,wear)

func solve(dt: float, longitudinal: float, lateral: float, normal: float, drive: float, brake: float, car: Dictionary) -> Vector2:
	# Two short slip steps per chassis tick for the wheel's smaller inertia.
	load = normal
	mu = car.mu * grip(load)
	var r: float = car.radius
	var v := maxf(absf(longitudinal),t.slip_floor)
	var a_peak := deg_to_rad(t.peak_angle_deg)
	var slope := tan(PI/(2.0*t.shape))
	alpha = atan2(lateral,v)
	force = Vector2.ZERO
	power_loss = 0.0
	for step in 2:
		var sub := dt*0.5
		var dv := omega*r-longitudinal
		slip = dv / v
		var target := Vector2(slip/t.peak_ratio,-alpha/a_peak)
		var rate := minf(1.0,sub*maxf(17.0,v)/t.relaxation_m)
		shear = shear.lerp(target,rate)
		var mag := shear.length()
		var f := shear * (mu*normal*sin(t.shape*atan(slope*mag))/maxf(mag,0.00001))
		force += 0.5*f
		power_loss += 0.5*maxf(0.0,f.x*dv - f.y*lateral)
		omega += sub*(drive - f.x*r)/t.wheel_inertia
		omega = move_toward(omega,0.0,sub*brake/t.wheel_inertia)
		angle = fposmod(angle+omega*sub,TAU)
	var to_core: float = (surface-core)*t.core_transfer
	var to_rim: float = (core-rim)*t.rim_transfer
	var cooling: float = (surface-t.ambient_c)*(t.air_cooling+t.air_speed_cooling*absf(longitudinal))
	# When tread starts shedding, energy carried off by rubber no longer heats the contact layer.
	var abrasion:float=pow(maxf(0.0,surface-t.rubber_loss_start_c)/t.rubber_loss_heat_scale,2.0)
	var retained:float=1.0/(1.0+abrasion)
	surface += dt*(t.heat_fraction*power_loss*retained - to_core - cooling - t.road_transfer*(surface-t.road_c))/t.heat_capacity_surface
	core += dt*(to_core-to_rim)/t.heat_capacity_core
	rim += dt*(to_rim+0.085*brake*absf(omega)-t.rim_cooling*(rim-t.ambient_c))/t.heat_capacity_rim
	pressure = (1.013+t.cold_bar)*((0.72*core+0.28*rim)+273.15)/(t.ambient_c+273.15)-1.013
	wear = minf(1.0,wear + dt*power_loss*(1.0+(1.0-retained)*t.hot_wear_multiplier)/t.wear_joules)
	return force
