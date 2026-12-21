extends Node
const DEPLOY=preload("res://score/actions/deploy.wav")
const INTROS=[null,DEPLOY,preload("res://score/actions/kagari.wav"),preload("res://score/actions/shizuku.wav"),DEPLOY]
var intro=AudioStreamPlayer.new()
# Short actions in the airspace use pitched variants of the recorded cues.
const VARIANTS={
	"parry":["equip",1.32,-8], "lock":["equip",.88,-13],
	"clang":["impact",1.58,-15], "hit":["impact",.85,-12],
	"cut":["rush",1.46,-13], "cleave":["rush",1.18,-11],
	"switch":["select",1.0,-12], "draw":["scan",1.25,-11]
}
var bank := {
	"select":preload("res://score/actions/select.wav"),
	"equip":preload("res://score/actions/equip.wav"),
	"spell":preload("res://score/actions/spell.wav"),
	"chain":preload("res://score/actions/chain.wav"),
	"scan":preload("res://score/actions/scan.wav"),
	"rush":preload("res://score/actions/rush.wav"),
	"impact":preload("res://score/actions/impact.wav"),
}
var voices := []
var cursor := 0
var muted := false:
	set(value):
		muted=value
		if value:
			stop_intro()
			for player in voices: player.stop()

func play_intro(form):
	if muted or not intro.is_inside_tree(): return
	intro.stream=INTROS[form]
	intro.volume_db=-5
	intro.play()

func stop_intro():
	if intro.is_inside_tree(): intro.stop()

func _ready():
	add_child(intro)
	setup_score()
	for i in 10:
		var p = AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	var noise=RandomNumberGenerator.new()
	noise.seed=286
	for spec in [["shot",1120,350,0.075,0.04],["alert",480,500,0.16,0.04],
		["boom",130,24,0.64,0.75],["shift",77,520,0.69,0.45],
		["gust",1320,680,0.13,0.8],["splash",280,815,0.2,0.64],["punch",130,35,0.22,0.39],
		["kindle",48,123,0.79,0.76]]:
		var clip = AudioStreamWAV.new()
		clip.mix_rate = 22050
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		var count = int(spec[3]*clip.mix_rate)
		var samples = PackedByteArray()
		samples.resize(count*2)
		var phase = 0.0
		var rumble=0.0
		for j in count:
			var a = float(j)/count
			phase += TAU * lerpf(spec[1],spec[2],a)/clip.mix_rate
			var hiss=noise.randf_range(-1,1)
			rumble=lerpf(rumble,hiss,0.065)
			var v = lerpf(sin(phase),hiss,spec[4])
			var envelope=(1-a)*(1-a)*minf(1,a*50)
			if spec[0] in ["kindle","boom","punch"]:
				v=lerpf(v,rumble*3.6,0.63)+0.25*sin(phase*0.51)
				if spec[0]=="kindle": envelope=sqrt(a)*smoothstep(0,0.13,1-a)
			samples.encode_s16(2*j,int(v*envelope*12000))
		clip.data = samples
		bank[spec[0]] = clip

func cue(id):
	if muted or voices.is_empty(): return
	var p = voices[cursor]
	cursor = (cursor+1)%voices.size()
	var variant=VARIANTS.get(id)
	p.stream = bank[variant[0] if variant else id]
	p.pitch_scale=variant[1] if variant else 1.0
	p.volume_db = -15 if id in ["shot","splash","punch","gust"] else -8
	if id in ["select","spell","equip","chain"]: p.volume_db=-12
	if variant: p.volume_db=variant[2]
	p.play()

const SCORE=[preload("res://score/phase1.ogg"),preload("res://score/phase2.ogg"),preload("res://score/phase3.ogg")]
var channels=[]
var gains=[0.0,0.0,0.0]
var music_off=false
var music_stage=0

func setup_score():
	for stream in SCORE:
		# tests/score.py has mixed these first 1.2 seconds into each tail.
		stream.loop=true
		stream.loop_offset=1.2
		var p=AudioStreamPlayer.new()
		p.stream=stream
		p.volume_db=-80
		add_child(p)
		channels.append(p)

func reset_score():
	music_stage=0
	gains.fill(0.0)
	for p in channels:
		p.stream_paused=false
		p.stop()

func score_step(stage,paused,dt):
	# Repair drones can heal across a boundary. Never restart an earlier cue.
	music_stage=maxi(stage,music_stage) if stage>0 else 0
	for i in channels.size():
		var p=channels[i]
		p.stream_paused=paused
		var active=music_stage==i+1
		if active and not muted and not paused and not p.playing: p.play()
		if not paused:
			gains[i]=move_toward(gains[i],1.0 if active else 0.0,dt/0.85)
		var gain=sin(gains[i]*PI*0.5)
		p.volume_db=-80 if muted or music_off else (-16 if intro.playing else -9)+linear_to_db(maxf(gain,0.0003))
		if not active and gains[i]<=0 and p.playing: p.stop()


