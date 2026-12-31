extends Node
const DEPLOY=preload("res://score/duel/deploy.wav")
const INTROS=[null,DEPLOY,preload("res://score/duel/kagari.wav"),preload("res://score/duel/shizuku.wav"),DEPLOY,preload("res://score/duel/zero.wav")]
var intro=AudioStreamPlayer.new()
# Isolated from the supplied 22.00.19.02 recording after the music was muted.
# Separate takes preserve the original pitch of each action.
const LEVELS={
	"thud":-14,
	"silver_bell":-16,"cuckoo":-18,
	"shot":-19,"clang":-18,"splash":-16,"gust":-16,"punch":-15,
	"defeat":-12,"select":-15,"switch":-15,"draw":-15,"remove":-16,"lock":-15,
	"equip":-14,"alert":-16,"cut":-14,"cleave":-14,"rush":-13,
	"impact":-13,"boom":-13,"spell":-13,"scan":-14,"chain":-12,
}
const MIN_GAP_MS={"thud":145,"shot":82,"clang":95,"impact":110,"boom":240,"lock":130,"alert":200,"cleave":130,"chain":95}
var last_played={}
var bank := {
	"defeat":preload("res://score/duel/defeat.wav"),
	"select":preload("res://score/duel/select.wav"),
	"switch":preload("res://score/duel/switch.wav"),
	"draw":preload("res://score/duel/draw.wav"),
	"remove":preload("res://score/duel/remove.wav"),
	"equip":preload("res://score/duel/equip.wav"),
	"spell":preload("res://score/duel/spell.wav"),
	"chain":preload("res://score/duel/chain.wav"),
	"scan":preload("res://score/duel/scan.wav"),
	"lock":preload("res://score/duel/lock.wav"),
	"alert":preload("res://score/duel/alert.wav"),
	"rush":preload("res://score/duel/rush.wav"),
	"cut":preload("res://score/duel/cut.wav"),
	"cleave":preload("res://score/duel/cleave.wav"),
	"shot":preload("res://score/duel/shot.wav"),
	"impact":preload("res://score/duel/impact.wav"),
	"hit":preload("res://score/duel/hit.wav"),
	"boom":preload("res://score/duel/boom.wav"),
	"shift":preload("res://score/duel/shift.wav"),
	"gust":preload("res://score/duel/gust.wav"),
	"splash":preload("res://score/duel/splash.wav"),
	"punch":preload("res://score/duel/punch.wav"),
	"kindle":preload("res://score/duel/kindle.wav"),
	"vector":preload("res://score/duel/vector.wav"),
	"latch":preload("res://score/duel/latch.wav"),
	"parry":preload("res://score/duel/parry.wav"),
	"clang":preload("res://score/duel/clang.wav"),
}
var synthesized={}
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
	intro.volume_db=-10
	intro.play()

func stop_intro():
	if intro.is_inside_tree(): intro.stop()

func _init():
	add_child(intro)

# Two descending wooden whistles for the clock. Inharmonic partials give
# the entrance bell a longer, metallic decay over the music.
func castle_chime(bird):
	var rate=24000
	var count=int(rate*(.37 if bird else 1.43))
	var pcm=PackedByteArray()
	pcm.resize(count*2)
	for i in count:
		var t=i/float(rate)
		var wave=0.
		if bird:
			var local=fmod(t,.185)
			var freq=988. if t<.185 else 784.
			var phase=TAU*(freq*local+1.6*sin(12.*local))
			wave=(.55*sin(phase)+.09*sin(phase*2.))*sin(PI*local/.185)
		else:
			var phase=TAU*523.25*t
			wave=.36*sin(phase)*exp(-2.9*t)+.25*sin(phase*2.008)*exp(-4.1*t)+.16*sin(phase*2.71)*exp(-6.8*t)+.11*sin(phase*4.18)*exp(-9.*t)
		var envelope=smoothstep(0.,.003,t)*smoothstep(0.,.084,(count-i)/float(rate))
		pcm.encode_s16(i*2,roundi(wave*envelope*32767.))
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=pcm
	return stream

# A short downward pitch sweep under heavy contacts. Generated once, with
# no random draws from the encounter's RNG stream.
func impact_body():
	var sound=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=24000
	var data=PackedByteArray()
	data.resize(7200)
	for i in 3600:
		var seconds=i/24000.
		var phase=TAU*(65.*seconds+1.85*(1.-exp(-seconds*87.)))
		var wave=.74*sin(phase)+.19*sin(phase*2.14)
		var envelope=smoothstep(0.,.002,seconds)*exp(-seconds*31.)*smoothstep(0.,.025,.15-seconds)
		data.encode_s16(2*i,roundi(32767.*wave*envelope))
	sound.data=data
	return sound

func _ready():
	synthesized.thud=impact_body()
	setup_score()
	for i in 10:
		var p = AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)

func cue(id):
	if muted or voices.is_empty(): return
	var now=Time.get_ticks_msec()
	if now-last_played.get(id,-1000)<MIN_GAP_MS.get(id,0): return
	last_played[id]=now
	var p=voices[cursor]
	cursor=(cursor+1)%voices.size()
	if id in ["silver_bell","cuckoo"] and not synthesized.has(id): synthesized[id]=castle_chime(id=="cuckoo")
	p.stream=bank[id] if bank.has(id) else synthesized[id]
	p.volume_db=LEVELS.get(id,-11)
	p.play()

const CASTLE_SCORE=[preload("res://score/silver_walk.ogg"),preload("res://score/silver_duel.ogg")]
const PEARL_SCORE=[preload("res://score/pearl1.ogg"),preload("res://score/pearl2.ogg"),preload("res://score/pearl3.ogg")]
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

var current_score=SCORE
func use_score(tracks):
	current_score=tracks
	for i in tracks.size():
		var stream=tracks[i]
		stream.loop=true
		stream.loop_offset=0. if current_score==CASTLE_SCORE else 1.2
		if channels[i].stream!=stream: channels[i].stream=stream

func reset_score():
	menu_gain.fill(0.)
	for p in menus: p.stop()
	music_stage=0
	gains.fill(0.0)
	for p in channels:
		p.stream_paused=false
		p.stop()
	use_score(SCORE)

func score_step(stage,paused,dt):
	# Repair drones can heal across a boundary. Never restart an earlier cue.
	music_stage=stage if current_score==CASTLE_SCORE else (maxi(stage,music_stage) if stage>0 else 0)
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
