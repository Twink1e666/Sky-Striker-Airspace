extends SceneTree
# Capture representative attacks at native simulation speed, with a test save.
class Diver extends "res://chronicle.gd":
	var stick=Vector2.ZERO
	func direction(): return stick
	func guard_pressed(): return false
	func pause_flight(): pass
	func progress_path(): return "res://.godot/pearl_review.cfg"

var g=Diver.new()

func _initialize():
	run.call_deferred()

func run():
	seed(13579)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.show_intros=false
	g.audio.muted=false
	g.audio.music_off=false
	g.easy_mode=false
	g.start_pearl()
	var ocean=g.sea
	ocean.order=[0,1,2]
	for id in [0,1,2,3,4,6,7]:
		ocean.index=mini(id,3)
		g.pos=Vector2(358.,431.)
		g.hp=g.MAX_HP
		ocean.deploy(g,id)
		var chosen=[0,1,0,0,2,0,2,0][id]
		ocean.main.deck=[ocean.DECK[id][chosen]]
		if id==6:
			ocean.assist(g)
			ocean.escort.deck=["赤鳍斧"]
		if id==7: ocean.summon_in=2.5
		var count=114 if id<3 else (140 if id<6 else 175)
		for j in count:
			g.stick=Vector2(.32*cos(j*.061),sin(j*.066+id)).normalized()*.64
			if g.pos.y>575.: g.stick.y=-.5
			if g.pos.y<240.: g.stick.y=.5
			g.cursor_at=g.boss
			if j%17==3 and j>12: g.attack(false,false)
			if j==65: g.evade(Vector2.UP if g.pos.y>400 else Vector2.DOWN)
			g._process(1./30.)
			await RenderingServer.frame_post_draw
	g.free()
	quit()
