extends SceneTree
# Fixed 60 fps input sequence for visual review, including the real cast and attack paths.
var g

func _initialize():
	run.call_deferred()

func frames(n,guard=false):
	for j in n:
		g._process(1.0/60)
		if guard: g.guarding=true
		await RenderingServer.frame_post_draw

func dash():
	g.dash_dir=Vector2.RIGHT
	g.timers.dash=0.16
	g.timers.wake=0.31
	g.audio.cue("cut")

func scene(f,x):
	g.begin()
	if f: g.change_form(f)
	g.cutin_left=0
	g.pos=Vector2(x,400)
	g.next_attack=12
	g.timers.note=0
	g.effects.clear()
	g.timers.inv=0

func run():
	seed(2038)
	g=load("res://battle.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	await process_frame
	g.show_intros=false
	# Rehearse the final portion of a stagger bar. Damage comes from the normal combat code.
	scene(1,714)
	g.mode=1
	g.plating=1300
	g.stagger=1490
	var slot=g.kit.hand.find(1)
	if slot<0:
		slot=0
		g.kit.deck[g.kit.deck.find(1)]=g.kit.hand[0]
		g.kit.hand[0]=1
	await frames(12)
	g.cast(slot)
	await frames(16)
	g.change_form(2)
	while g.menu: g.select_item(g.choices.front())
	await frames(26)
	g.cast(3)
	await frames(55)
	dash()
	await frames(12)
	for j in 3:
		g.attack(false,false)
		await frames([26,30,43][j])
	g.hold_time=0.0
	await frames(36)
	g.hold_time=-1
	g.attack(true,true)
	await frames(62)
	scene(1,339)
	g.mode=0
	g.plating=0
	g.turn=0
	g.pattern()
	for i in 5:
		g.attack(false,false)
		await frames(15)
	g.hold_time=0
	await frames(36)
	g.hold_time=-1
	g.attack(true,true)
	await frames(42)
	g.next_mode=2
	g.shift_mode()
	g.kit.unlock()
	g.change_form(3)
	await frames(56)
	g.turn=0
	g.pattern()
	for i in 5:
		g.attack(false,false)
		await frames(15)
	g.guarding=true
	g.timers.parry=0.21
	g.hurt(80)
	await frames(36,true)
	g.guarding=false
	g.next_mode=3
	g.shift_mode()
	g.kit.unlock()
	g.change_form(4)
	await frames(56)
	g.summon()
	g.next_attack=12
	g.cast(3)
	await frames(48)
	if g.cd("tether"): g.cast(3)
	for i in 5:
		g.attack(false,false)
		await frames(14)
	g.melee=true
	g.attack(true,true)
	await frames(60)
	scene(0,383)
	g.mode=0
	g.plating=0
	g.turn=1
	g.pattern()
	g.melee=true
	g.attack(true,true)
	await frames(54)
	g.evade(Vector2.DOWN)
	await frames(82)
	scene(2,932)
	g.mode=0
	g.plating=0
	g.timers.broken=3
	g.boss_hp=540
	g.old_health=540
	g.attack(true,true)
	await frames(137)
	g.queue_free()
	await process_frame
	quit()
