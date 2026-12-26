extends RefCounted
const Tire = preload("res://game/tire.gd")
const Route = preload("res://game/route.gd")

var spec: Dictionary
var d: Dictionary
var wheels := []
var road
var p := Vector2.ZERO
var vel := Vector2.ZERO
var heading := 0.0
var yaw := 0.0
var s := 0.0
var offset := 0.0
var longitudinal := 0.0
var beta := 0.0
var steer := 0.0
var rpm := 950.0
var gear := 1
var shift_time := 0.0
var reverse_time := 0.0
var ax := 0.0
var ay := 0.0
var roll := 0.0
var pitch := 0.0
var grade := 0.0
var speed := 0.0
var hit := false
var assist := true
var throttle := 0.0
var braking := 0.0
var lockout := 0.0

func _init(data: Dictionary, tire: Dictionary, dynamics: Dictionary, path):
	spec = data
	d = dynamics
	road = path
	for i in 4:
		wheels.append(Tire.new(tire))
	reset(0.0)

func reset(distance: float):
	s = clampf(distance,0.0,road.n-3.0)
	p = road.pos(s)
	offset = 0.0
	heading = road.heading(s)
	grade = road.height(s+0.5)-road.height(s-0.5)
	vel = Vector2.ZERO
	yaw = 0.0
	speed = 0.0
	longitudinal = 0.0
	steer = 0.0
	ax = 0.0
	ay = 0.0
	roll = 0.0
	pitch = 0.0
	beta = 0.0
	gear = 1
	rpm = d.idle_rpm
	reverse_time = 0.0
	shift_time = 0.0
	lockout = 0.0
	for w in wheels:
		w.omega = 0.0
		w.shear = Vector2.ZERO
		w.stroke = 0.0
		w.stroke_v = 0.0

func engine_torque() -> float:
	var c: Array = spec.rpm_curve
	for i in range(1,c.size()):
		if rpm <= c[i][0]:
			var blend := inverse_lerp(float(c[i-1][0]),float(c[i][0]),rpm)
			return minf(spec.torque*lerpf(c[i-1][1],c[i][1],blend),spec.power*7023.5/maxf(1,rpm))
	return 0.0

func tick(dt: float, turn: float, gas: float, brake: float, hand: bool):
	hit = false
	var f := Route.fwd(heading)
	var r := Route.side(heading)
	var u := vel.dot(f)
	var v := vel.dot(r)
	var m: float = spec.mass
	var g: float = d.gravity
	var wheelbase: float = spec.base
	var half: float = spec.track*0.5
	var a: float = wheelbase*(1.0-spec.bias)
	var b: float = wheelbase*spec.bias
	beta = atan2(v,maxf(2.0,absf(u)))
	var limit := deg_to_rad(spec.lock)
	var target := turn*limit
	if assist:
		target /= (1.0+absf(u)*d.steer_damping)
		target += clampf((beta-yaw*0.09)*d.countersteer,-0.65,0.65)*smoothstep(3,10,u)
	var rate := deg_to_rad(d.steer_return if absf(target)<absf(steer) else d.steer_rate)
	steer = move_toward(steer,clampf(target,-limit,limit),rate*dt)
	if brake > 0.4 and gas < 0.05 and speed<1.6 and not hand:
		reverse_time += dt
		if reverse_time>0.48:
			gear = -1
	else:
		reverse_time = 0.0
	if gear<0 and gas>0.05 and u > -0.5:
		gear = 1
	throttle = brake if gear<0 else gas
	braking = gas if gear<0 else brake
	lockout = maxf(0,lockout-dt)
	shift_time = maxf(0.0,shift_time-dt)
	var ratio: float = spec.final*(spec.gears[gear-1] if gear>0 else -d.reverse_ratio)
	var shaft: float = 0.5*(wheels[2].omega+wheels[3].omega)*ratio*9.5493
	var road_rpm: float = absf(u)*absf(ratio)*9.5493/spec.radius
	var revs := maxf(lerpf(d.idle_rpm,d.clutch_launch_rpm,throttle),shaft)
	if hand:
		revs = lerpf(d.idle_rpm,spec.redline*0.94,throttle)
	rpm = lerpf(rpm,clampf(revs,d.idle_rpm,spec.redline+80),dt*18)
	if gear>0 and lockout<=0 and not hand:
		if gear<spec.gears.size() and (road_rpm>spec.redline*0.88 or (rpm>spec.redline*0.92 and road_rpm>spec.redline*0.53)):
			gear += 1
			shift_time = 0.12
			lockout = 0.62
		elif gear>1 and road_rpm<spec.redline*0.32:
			gear -= 1
			shift_time = 0.09
			lockout = 0.46
	var torque: float = throttle*engine_torque()
	if rpm>=spec.redline or shift_time>0 or hand:
		torque = 0.0
	torque -= 0.105*spec.torque*(1.0-throttle)*smoothstep(1100,3000,shaft)
	var axle: float = torque*ratio*d.drive_efficiency
	if gear<0:
		axle = clampf(axle,-1600,0)
	var lsd := clampf((wheels[3].omega-wheels[2].omega)*spec.lsd,-520,520)
	var fx := 0.0
	var fy := 0.0
	var moment := 0.0
	var trans: float = m*ax*spec.cg/wheelbase
	var front := clampf(m*g*spec.bias-trans,m*g*0.1,m*g*0.9)
	for i in 4:
		var w = wheels[i]
		var side := -1.0 if i%2==0 else 1.0
		var front_wheel := i<2
		var x := a if front_wheel else -b
		var y := side*half
		var stat: float = m*g*0.5*(spec.bias if front_wheel else 1.0-spec.bias)
		var expected := (front if front_wheel else m*g-front)*clampf(0.5-side*ay*spec.cg/(2*half*g),0.04,0.96)
		var spring: float = w.stroke*spec.spring_n_m+w.stroke_v*spec.damper_ns_m
		w.stroke_v += (expected-stat-spring)*dt/(m*0.25)
		w.stroke = clampf(w.stroke+w.stroke_v*dt,-0.115,0.125)
		var load := maxf(0.0,stat+spring)
		var delta := 0.0
		if front_wheel:
			delta = atan2(wheelbase*tan(steer),wheelbase-y*tan(steer))
		w.steer = delta
		var co := cos(delta)
		var si := sin(delta)
		var ux := u-yaw*y
		var vy := v+yaw*x
		var drive := 0.0 if front_wheel else 0.5*axle-side*lsd
		var stop: float = braking*d.brake_torque*(d.brake_front if front_wheel else 1.0-d.brake_front)
		if hand and not front_wheel:
			stop += d.handbrake_torque
		var q: Vector2 = w.solve(dt,ux*co+vy*si,vy*co-ux*si,load,drive,stop,spec)
		var push := co*q.x-si*q.y
		var lat := si*q.x+co*q.y
		fx += push
		fy += lat
		moment += x*lat-y*push
	roll = (wheels[0].stroke+wheels[2].stroke-wheels[1].stroke-wheels[3].stroke)/(4*half)
	pitch = (wheels[2].stroke+wheels[3].stroke-wheels[0].stroke-wheels[1].stroke)/(2*wheelbase)
	grade = 0.5*(road.height(s+1)-road.height(s-1))
	var accel: Vector2 = (f*fx+r*fy-vel*d.drag*vel.length())/m - Route.fwd(road.heading(s))*grade*g
	vel = (vel+dt*accel).move_toward(Vector2.ZERO,g*d.rolling*dt)
	ax = lerpf(ax,clampf(fx/m,-14,14),dt*d.transfer_rate)
	ay = lerpf(ay,clampf(fy/m,-14,14),dt*d.transfer_rate)
	yaw += dt*moment/(m*wheelbase*wheelbase*d.inertia_factor)
	if vel.length()<0.17 and throttle<0.03 and (braking>0.1 or hand):
		vel = Vector2.ZERO
		yaw = 0
		for wheel in wheels:
			wheel.shear = Vector2.ZERO
			wheel.omega = 0.0
	heading = wrapf(heading+yaw*dt,-PI,PI)
	p += vel*dt
	var proj: Vector2 = road.project(p,s)
	s = proj.x
	offset = proj.y
	var side_axis: Vector2 = Route.side(road.heading(s))
	var bound: float = road.half-0.5*(spec.width*absf(r.dot(side_axis))+spec.length*absf(f.dot(side_axis)))
	if absf(offset)>bound:
		var out := side_axis*signf(offset)
		p -= out*(absf(offset)-bound)
		offset = bound*signf(offset)
		var impact := vel.dot(out)
		if impact>0:
			vel -= (1.0+d.wall_rebound)*impact*out
			vel *= pow(d.wall_damping,minf(1,impact/4))
			yaw *= 0.65
			hit = impact>0.7
	if s< -3:
		reset(0)
	speed = vel.length()
	longitudinal = vel.dot(f)
