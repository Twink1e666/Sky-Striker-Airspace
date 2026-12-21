extends SceneTree
# Directed scenes for visual regression. No user saves.
class Demo extends "res://flight.gd":
	var stick=Vector2.ZERO
	var block=false
	func guard_pressed(): return block
	func direction(): return stick
	func pause_flight(): pass
	func progress_path(): return "res://.godot/reel.cfg"

var g=Demo.new()
var movie=false

func _initialize(): run.call_deferred()

func frames(n):
	for i in n:
		g._process(1./60)
		if movie: await RenderingServer.frame_post_draw

func snap(id):
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/"+id+".png")

func run():
	movie=OS.get_cmdline_user_args().has("movie")
	seed(247)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.show_intros=false
	g.hp=g.MAX_HP
	g.audio.muted=not movie
	await process_frame
	g.train(0)
	await frames(92)
	await snap("sage")
	g.stick=g.pos.direction_to(g.GATES[0])
	await frames(31)
	g.stick=Vector2.ZERO
	g.train(1)
	g.cursor_at=g.boss
	await frames(32)
	g.attack(false,false)
	await frames(18)
	await snap("scarlet")
	await frames(12)
	g.attack(false,false)
	await frames(35)
	g.train(4)
	await frames(58)
	await snap("himmel")
	await frames(38)
	g.launch()
	g.pos=Vector2(497,358)
	g.cursor_at=Vector2(987,542)
	await frames(111)
	g.attack(false,false)
	await frames(17)
	await snap("invasion")
	await frames(13)
	g.cursor_at=g.closest_enemy(g.pos)
	g.attack(false,false)
	await frames(30)
	g.attack(true,false)
	await frames(46)
	g.mobs.clear()
	g.shots.clear()
	g.wave_index=2
	g.spawn_wave()
	g.kit.equip(2)
	g.pos=Vector2(713,372)
	g.cursor_at=Vector2(300,525)
	await frames(101)
	g.timers.blaze=4
	g.cursor_at=g.closest_enemy(g.pos,Vector2.LEFT)
	g.attack(false,false)
	await frames(19)
	await snap("flame")
	await frames(16)
	g.pos=Vector2(729,385)
	g.cursor_at=Vector2(340,465)
	for j in 3:
		var m=g.mobs[j]
		m.p=g.cursor_at+Vector2(35*j,59*j-48)
		m.stun=1
	g.attack(false,false)
	await frames(33)
	await snap("fireblast")
	await frames(49)
	g.launch()
	g.enter_zeke()
	g.z_move=9
	await frames(60)
	await snap("arrival")
	await frames(144)
	g.cursor_at=g.boss
	await frames(55)
	await snap("guns")
	await frames(43)
	g.evade(Vector2.UP)
	await frames(24)
	g.cursor_at=g.boss
	g.attack(false,false)
	await frames(55)
	g.pos=g.boss+Vector2(-177,24)
	g.z_move=2
	g.z_last=""
	g.z_burst=0
	g.next_attack=1.35
	g.cursor_at=g.boss
	await frames(57)
	await snap("blade")
	await frames(4)
	g.block=true
	g.timers.parry=.15
	await frames(18)
	g.block=false
	g.cursor_at=g.boss
	g.attack(false,false)
	await frames(27)
	g.z_move=0
	g.next_attack=2
	await frames(16)
	await snap("overdrive")
	await frames(28)
	g.pos=Vector2(1155,358) if g.boss.x<720 else Vector2(265,468)
	g.cursor_at=g.boss
	g.shots.clear()
	g.hitstop=0
	g.z_slash=0
	g.mode=0
	g.z_switch=0
	g.timers.z_cut=0
	g.timers.z_dash=0
	g.timers.windup=0
	g.z_last=""
	g.boss_hp=g.ZEKE_HP*.28
	g.old_health=g.boss_hp
	g.next_attack=0
	g.z_move=4
	g.z_burst=0
	g.phase=3
	g.start_move("laser")
	await frames(25)
	await snap("lock")
	await frames(19)
	g.evade(Vector2.UP)
	await frames(9)
	await snap("lasers")
	assert(g.cd("beam")>0,"laser capture")
	await frames(45)
	g.boss_hp=70
	g.old_health=240
	g.pos=g.boss+Vector2(157 if g.boss.x<720 else -157,-39)
	g.timers.stun=0
	g.timers.attack=0
	g.cursor_at=g.boss
	g.attack(true,true)
	await frames(108)
	await frames(65)
	assert(g.epilogue>0,"rescue capture")
	await snap("rescue")
	await frames(199)
	await snap("together")
	await frames(209)
	g.audio.reset_score()
	g.audio.muted=true
	g.free()
	await create_timer(.4).timeout
	quit()
