extends SceneTree
class Pilot extends "res://flight.gd":
	var stick=Vector2.ZERO
	func pause_flight():
		if testing_pause: super()
	var testing_pause=false
	func progress_path(): return "res://.godot/preview-course.cfg"
	func direction(): return stick

var g=Pilot.new()
var errors=0
func _initialize(): call_deferred("run")

func verify(value,what):
	if not value:
		errors+=1
		push_error(what)

func frames(n):
	for i in n:
		g._process(1.0/60)
		await RenderingServer.frame_post_draw

func run():
	seed(132)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.show_intros=false
	g.checkpoint=0
	await frames(50)
	g.train(0)
	await frames(24)
	for p in g.GATES:
		for j in 100:
			if g.pos.distance_to(p)<49: break
			g.stick=(p-g.pos).normalized()
			await frames(1)
		g.stick=Vector2.ZERO
	verify(g.screen=="reward","flying gates")
	await frames(66)
	g.train(5)
	await frames(167)
	g.evade(Vector2.RIGHT)
	await frames(61)
	verify(g.screen=="reward","timed dash")
	g.train(8)
	g.cast(0)
	await frames(60)
	g.select_item(3)
	await frames(55)
	g.cast(0)
	await frames(45)
	g.train(11)
	g.change_form(1)
	await frames(26)
	g.cast(2)
	await frames(18)
	g.cast(0)
	for i in 5:
		if g.screen=="reward": break
		g.attack(false,false)
		await frames(16)
	await frames(58)
	g.begin()
	g.next_attack=3.0
	g.change_form(1)
	g.mode=0
	g.plating=0
	g.next_mode=2
	g.mode_time=8.5
	for j in 3:
		if j==1:
			g.boss_hp=0.675*g.BOSS_HP
			g.old_health=g.boss_hp+2100
		if j==2:
			g.boss_hp=0.293*g.BOSS_HP
			g.old_health=g.boss_hp+4100
			g.next_mode=3
			g.shift_mode()
		for i in 24:
			if i==4 and j>0:
				g.kit.unlock()
				g.change_form(3 if j==1 else 4)
			if i==12:
				g.cast(3)
			if i==7 or i==20: g.evade(Vector2.DOWN if g.pos.y<400 else Vector2.UP)
			g.stick=Vector2(0,sin((i+7*j)*0.45)*0.62)
			if i%3!=0: g.attack(i%4==0,false)
			await frames(17)
			if i==1 and j>0:
				verify(g.audio.channels[j-1].playing and g.audio.channels[j].playing,"overlap")
			if i==5:
				verify(g.audio.music_stage==j+1 and g.audio.channels[j].playing,"phase %d"%(j+1))
				verify(g.audio.gains.count(1.0)==1 and g.audio.gains.count(0.0)==2,"fade complete")
		print("Phase ",j+1," position ",g.audio.channels[j].get_playback_position())
	g.testing_pause=true
	g.pause_flight()
	g._process(0.017)
	verify(g.audio.channels[2].stream_paused,"music paused")
	g.screen="fight"
	g.audio.music_off=true
	g._process(0.017)
	verify(not g.audio.channels[2].stream_paused and g.audio.channels[2].volume_db<=-79,"music mute")
	g.begin()
	g._process(0.017)
	verify(g.audio.music_stage==1 and not g.audio.channels[2].playing,"restart")
	print("SCORE failures: ",errors)
	g.audio.reset_score()
	g.queue_free()
	await process_frame
	await process_frame
	quit(int(errors>0))

