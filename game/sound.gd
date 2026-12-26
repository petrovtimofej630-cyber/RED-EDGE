extends AudioStreamPlayer
# Local motor and tyre effects. Continuous phases to avoid clicks.
var ph:=0.0
var hiss:=0.0
var smooth_rpm:=900.0
var volume:=0.0
var squeal:=0.0
var playback
var rng:=RandomNumberGenerator.new()
func silence():
	stop()
	playback=null
	stream=null

func _open_audio():
	if DisplayServer.get_name()=="headless":
		return
	var synth:=AudioStreamGenerator.new()
	synth.mix_rate=22050
	synth.buffer_length=0.15
	stream=synth
	play()
	playback=get_stream_playback()
func mix(car,active:bool):
	if not active:
		if playback:
			silence()
		return
	if not playback:
		_open_audio()
	if not playback:
		return
	var n:int=playback.get_frames_available()
	if n<1:
		return
	var buf:=PackedVector2Array()
	buf.resize(n)
	var loss:float=car.wheels[2].power_loss+car.wheels[3].power_loss
	var target:=minf(1,loss/24000)*smoothstep(1.0,7.0,car.speed)
	for i in n:
		volume=lerpf(volume,0.12+car.throttle*0.19 if active else 0.0,0.004)
		smooth_rpm=lerpf(smooth_rpm,car.rpm,0.002)
		squeal=lerpf(squeal,target,0.003)
		ph=fmod(ph+TAU*smooth_rpm/120.0/22050,TAU)
		hiss=fmod(hiss+0.38+0.026*sin(ph*2),TAU)
		var pulse:float=ph*car.spec.cyl
		var engine:=0.6*sin(pulse)+0.25*sin(2*pulse+sin(ph*2))+0.2*sin(ph*2)+0.08*sin(pulse*3)
		var out:=volume*(engine+squeal*(0.17*sin(hiss)+0.36*rng.randf_range(-1,1)))
		buf[i]=Vector2(out,out)
	playback.push_buffer(buf)
