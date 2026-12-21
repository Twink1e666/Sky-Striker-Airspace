extends SceneTree
class Demo extends "res://flight.gd":
	var stick=Vector2.ZERO
	var block=false
	func guard_pressed(): return block
	func direction(): return stick
	func pause_flight(): pass
	func progress_path(): return "res://.godot/barrage-demo.cfg"

var g=Demo.new()
var movie=false

func _initialize(): run.call_deferred()

func frames(n,firing=false):
	for i in n:
		if firing:
			var target=g.closest_enemy(g.pos)
			if target!=null:
				g.cursor_at=target
				g.attack(g.can_finish(),false)
		g._process(1./60)
		if movie: await RenderingServer.frame_post_draw

func snap(id):
	print(id," shots=",g.shots.size()," hp=",g.hp," mode=",g.screen)
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://build/"+id+".png")

func run():
	movie=OS.get_cmdline_user_args().has("movie")
	seed(478)
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.show_intros=false
	g.audio.muted=not movie
	await process_frame
	g.launch()
	g.cursor_at=Vector2(940,417)
	await frames(72)
	g.change_form(1)
	await frames(122)
	await snap("petals")
	g.stick=Vector2.DOWN
	await frames(24,true)
	g.evade(Vector2.UP)
	g.stick=Vector2.ZERO
	await frames(27,true)
	await snap("fan")
	g.change_form(3)
	g.block=true
	await frames(54)
	await snap("reservoir")
	g.block=false
	g.menu="wheel"
	await frames(72)
	await snap("pair-wheel")
	g.cancel_menu()
	g.change_form(2)
	while g.menu: g.cancel_menu()
	await frames(9)
	await snap("steam")
	await frames(85,true)
	g.launch()
	g.mobs.clear()
	g.wave_index=3
	g.spawn_wave()
	g.pos=Vector2(723,390)
	g.change_form(3)
	g.cursor_at=Vector2(1100,381)
	await frames(165)
	await snap("pincer")
	g.block=true
	await frames(72)
	await snap("spiral")
	g.block=false
	g.change_form(4)
	await frames(24)
	g.cast(3)
	await frames(14)
	await snap("earth-heal")
	await frames(46,true)
	g.release_frame()
	await frames(58,true)
	g.launch()
	g.enter_zeke()
	g.z_intro=0
	g.boss_hp=g.ZEKE_HP*.6
	g.old_health=g.boss_hp
	g.boss=Vector2(1092,407)
	g.pos=Vector2(570,393)
	g.cursor_at=g.boss
	g.change_form(3)
	g.z_move=7
	g.next_attack=3.2
	await frames(91)
	await snap("pods")
	await frames(42)
	g.cast(3)
	await frames(53,true)
	g.change_form(1)
	await frames(90,true)
	g.evade(Vector2.DOWN)
	await frames(41,true)
	g.audio.reset_score()
	g.audio.muted=true
	g.free()
	await create_timer(.4).timeout
	quit()
