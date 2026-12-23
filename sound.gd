extends Node
const DEPLOY=preload("res://score/actions/deploy.wav")
const INTROS=[null,DEPLOY,preload("res://score/actions/kagari.wav"),preload("res://score/actions/shizuku.wav"),DEPLOY]
var intro=AudioStreamPlayer.new()
# Short actions in the airspace use pitched variants of the recorded cues.
const VARIANTS={
	"vector":["rush",.91,-11], "latch":["equip",1.17,-12],
	"parry":["equip",1.32,-8], "lock":["equip",.88,-13],
	"clang":["impact",1.58,-15], "hit":["impact",.85,-12],
	"cut":["rush",1.46,-13], "cleave":["rush",1.18,-11],
	"switch":["select",1.0,-12], "draw":["scan",1.25,-11]
}
var bank := {
	"shot":preload("res://score/classic/shot.wav"),
	"alert":preload("res://score/classic/alert.wav"),
	"boom":preload("res://score/classic/boom.wav"),
	"shift":preload("res://score/classic/shift.wav"),
	"gust":preload("res://score/classic/gust.wav"),
	"splash":preload("res://score/classic/splash.wav"),
	"punch":preload("res://score/classic/punch.wav"),
	"kindle":preload("res://score/classic/kindle.wav"),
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

func _init():
	add_child(intro)

func _ready():
	setup_score()
	for i in 10:
		var p = AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)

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
# The two supplied menu recordings differ in mean level by 13 dB.
const MENU_MUSIC=[preload("res://score/lobby.ogg"),preload("res://score/twins.ogg")]
const MENU_DB=[1.,-12.]
var menus=[]
var menu_gain=[0.,0.]
var channels=[]
var gains=[0.0,0.0,0.0]
var music_off=false
var music_stage=0

func setup_score():
	for track in MENU_MUSIC:
		track.loop=true
		var player=AudioStreamPlayer.new()
		player.stream=track
		player.volume_db=-80
		add_child(player)
		menus.append(player)
	for stream in SCORE:
		# tests/score.py has mixed these first 1.2 seconds into each tail.
		stream.loop=true
		stream.loop_offset=1.2
		var p=AudioStreamPlayer.new()
		p.stream=stream
		p.volume_db=-80
		add_child(p)
		channels.append(p)

func menu_step(screen,dt):
	var target=1 if screen=="twins" else (0 if screen in ["ready","build","collection","route","records","raid"] else -1)
	for i in menus.size():
		var p=menus[i]
		var active=i==target
		if active and not (muted or music_off) and not p.playing: p.play()
		menu_gain[i]=move_toward(menu_gain[i],1. if active else 0.,dt/.55)
		var gain=sin(menu_gain[i]*PI*.5)
		p.volume_db=-80 if muted or music_off else MENU_DB[i]+linear_to_db(maxf(gain,.00001))-(8. if intro.playing else 0.)
		if not active and menu_gain[i]<=0. and p.playing: p.stop()

func reset_score():
	menu_gain.fill(0.)
	for p in menus: p.stop()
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
