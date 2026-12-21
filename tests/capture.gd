extends SceneTree
var game
func _initialize():
	run.call_deferred()

func snap(id):
	game.queue_redraw()
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png("res://build/"+id+".png")

func run():
	seed(324)
	game=load("res://battle.tscn").instantiate()
	root.add_child(game)
	game.audio.muted=true
	game.show_intros=false
	game.set_process(false)
	await process_frame
	await snap("start")
	game.begin()
	await snap("raye")
	game.change_form(1)
	game.t=5.5
	game.turn=1
	game.pattern()
	game.turn=0
	game.pattern()
	for i in 100: game.simulate(0.016)
	game.pos=Vector2(311,335)
	game.attack(false,false)
	for i in 4: game.simulate(0.016)
	await snap("fight")
	game.pos=Vector2(305,184)
	game.boss_hp=4200
	game.turn=4
	game.pattern()
	await snap("laser")
	game.disrupt()
	game.menu="wheel"
	await snap("wheel")
	game.menu="search"
	game.choices=range(1,13)
	game.searches=2
	await snap("search")
	game.screen="build"
	await snap("cards")
	game.screen="pause"
	await snap("pause")
	game.screen="win"
	await snap("win")
	game.begin()
	game.change_form(2)
	game.pos=Vector2(921,426)
	game.t=4.8
	game.next_attack=2.0
	game.close_time=4.0
	for i in 32: game.simulate(1.0/60.0)
	await snap("overload")
	game.show_intros=true
	for f in range(1,5):
		game.begin()
		game.pos=Vector2(886,406)
		game.change_form(f)
		game.cutin_left=game.INTRO_LENGTH*0.43
		await snap("intro%d"%f)
		game.cutin_left=0
		game.simulate(0.02)
		game.cast(3)
		if f==2:
			for j in 4:
				game.ignition=game.IGNITION_LENGTH-[0.14,0.38,0.55,0.69][j]
				await snap("ignition%d"%j)
			game.ignition=0
		game.attack(false,false)
		for i in (9 if f==2 else 5): game.simulate(0.02)
		await snap("action%d"%f)
	game.show_intros=false
	for f in range(5):
		game.begin()
		if f: game.kit.equip(f)
		game.pos=Vector2(592,415)
		game.melee=true
		game.attack(false,false)
		for j in 10: game.simulate(0.016)
		await snap("cut%d"%f)
	game.queue_free()
	await process_frame
	await process_frame
	quit()
