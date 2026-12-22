extends Node
const DEPLOY=preload("res://score/actions/deploy.wav")
const INTROS=[null,DEPLOY,preload("res://score/actions/kagari.wav"),preload("res://score/actions/shizuku.wav"),DEPLOY]
var intro=AudioStreamPlayer.new()
# Short actions in the airspace use pitched variants of the recorded cues.
const VARIANTS={
	"vector":["rush",.91,-11], "latch":["equip",1.17,-12],
	"parry":["equip",1.32,-8], "lock":["equip",.88,-13],
	"hit":["impact",.85,-12],
	"cleave":["rush",1.18,-11],
	"switch":["select",1.0,-12], "draw":["scan",1.25,-11]
}
const LEVELS={"shot":-18,"laser":-14,"splash":-8,"punch":-14,"gust":-15,
	"cut":-12,"clang":-15,"resonance":-15,"alert":-12,"kindle":-13,"boom":-11}
var spray_player=AudioStreamPlayer.new()
var bank := {
	"shot":preload("res://score/effects/shot.ogg"),
	"laser":preload("res://score/effects/laser.ogg"),
	"boom":preload("res://score/effects/boom.ogg"),
	"shift":preload("res://score/effects/shift.ogg"),
	"splash":preload("res://score/effects/splash.ogg"),
	"kindle":preload("res://score/effects/kindle.ogg"),
	"resonance":preload("res://score/effects/resonance.ogg"),
	"punch":preload("res://score/effects/punch.ogg"),
	"clang":preload("res://score/effects/clang.ogg"),
	"alert":preload("res://score/effects/alert.ogg"),
	"gust":preload("res://score/effects/gust.ogg"),
	"cut":preload("res://score/effects/cut.ogg"),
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
			spray_player.stop()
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
	add_child(spray_player)
	spray_player.stream=preload("res://score/effects/spray.ogg")
	spray_player.volume_db=-15

func set_spray(active):
	if muted or not active:
		if spray_player.playing: spray_player.stop()
	elif not spray_player.playing:
		spray_player.play()

func cue(id):
	if muted or voices.is_empty(): return
	var p = voices[cursor]
	cursor = (cursor+1)%voices.size()
	var variant=VARIANTS.get(id)
	p.stream = bank[variant[0] if variant else id]
	p.pitch_scale=variant[1] if variant else 1.0
	p.volume_db=LEVELS.get(id,-8)
	if id in ["select","spell","equip","chain"]: p.volume_db=-12
	if variant: p.volume_db=variant[2]
	p.play(.07 if id=="cut" else 0.)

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


