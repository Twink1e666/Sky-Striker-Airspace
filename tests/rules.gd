extends "res://tests/front.gd"

func controls():
	g.launch()
	g.kit.hand=[9,7,8]
	key(KEY_E)
	check(not g.summary.hands and g.cd("parry"),"E prepares guard, never casts")
	key(KEY_1)
	key(KEY_2)
	key(KEY_3)
	check(g.kit.form==0 and g.summary.hands==3,"1-3 cast from hand")
	key(KEY_4)
	check(g.kit.form==0 and not g.summary.mounts,"no direct equip")
	key(KEY_Q)
	key(KEY_4)
	check(g.kit.form==4 and not g.menu,"Q then 4 equips earth")
	key(KEY_4)
	check(g.summary.mounts==1,"4 activates mount")
	step(60)
	key(KEY_Q)
	key(KEY_0)
	check(g.kit.form==4 and g.menu=="wheel","release blocked during extended swap cooldown")
	key(KEY_Q)
	step(50)
	key(KEY_0)
	check(g.kit.form==4 and not g.kit.swap_cd,"release requires wheel after cooldown")
	key(KEY_Q)
	key(KEY_0)
	check(g.kit.form==0,"Q then 0 releases")
	key(KEY_SHIFT)
	check(not g.cd("dash"),"old shift binding removed")
	key(KEY_SPACE)
	check(g.cd("dash") and g.cd("dash_cd")==1.5,"space dodges")

func guard():
	for f in [0,1,2,3,4]:
		g.launch()
		if f: g.kit.equip(f)
		g.block=true
		g.energy=0
		key(KEY_E)
		step(30)
		check(g.guarding and g.guard_factor()==1,"half second guard")
		g.hurt(400)
		check(g.hp==1500,"full protection")
		g.guard_tick(.50)
		check(is_equal_approx(g.guard_factor(),.95 if f==3 else .75),"one second")
		g.timers.clear()
		g.guard_tick(.50)
		g.hurt(400)
		check(g.hp==(1425 if f==3 else 1250),"decayed damage")
		g.block=false
		g.guard_tick(.1)
		g.block=true
		key(KEY_E)
		g.guard_tick(.02)
		check(g.guard_factor()<.85 and not g.cd("parry"),"rapid tap cannot refresh")
		g.guard_tick(8.)
		check(g.guard_factor()==(.5 if f==3 else .1),"floor")
		g.block=false
		g.guard_tick(.3)
		check(g.guard_factor()==1.,"released guard rearms")

func beams():
	g.launch()
	g.kit.equip(1)
	g.pos=Vector2(220,350)
	g.mobs.clear()
	for p in [Vector2(540,350),Vector2(815,350),Vector2(880,406),Vector2(114,350)]:
		g.spawn_drone(p,p,"fan",1000,0,3)
	point(Vector2(1230,350))
	g.timers.slip=.7
	g.melee=true
	g.anchors=2
	g.hold_time=.6
	g.queue_redraw()
	await process_frame
	await process_frame
	g.hold_time=-1
	g.attack(true,.55)
	var damage=1000-g.mobs[0].hp
	check(g.shots.is_empty() and g.effects.filter(func(e):return e.kind=="ray").size()==1,"single ray, even with slip and anchor")
	check(damage>0 and damage<625*g.Kit.GUN_DAMAGE[1] and g.mobs[0].hp==g.mobs[1].hp,"line pierces with reduced power")
	check(g.mobs[2].hp==1000 and g.mobs[3].hp==1000,"off axis and behind")
	point(g.mobs[2].p)
	step(12)
	check(1000-g.mobs[0].hp==damage and g.mobs[2].hp==1000,"no second tick or steering")
	for dodge in [true,false]:
		g.launch()
		g.mobs.clear()
		var p=Vector2(1100,400)
		g.pos=Vector2(250,400)
		g.spawn_drone(p,p,"sniper",500,0,.75)
		step(1)
		check(g.mobs[0].warn,"sniper warning")
		if dodge: g.pos.y+=75
		step(43)
		check(g.hp==1500,"no early hit")
		step(2)
		check(g.hp==(1500 if dodge else 1150) and g.shots.is_empty(),"instant locked line")
		g.queue_redraw()
		await process_frame

func density():
	g.fixed_opening=false
	var totals=[]
	for melee in [false,true]:
		for hamp in [false,true]:
			seed(213)
			g.launch()
			if hamp: g.launch_hamp()
			else: g.enter_zeke()
			g.kit.equip(3)
			g.melee=melee
			g.mode=0
			var count=0
			for i in 600:
				if hamp:
					g.pattern()
					if g.hamp_last in ["spread","missiles"]: count+=1
					g.shots.clear()
					g.timers.clear()
				elif g.choose_move(760) in ["burst","orbit"]: count+=1
			totals.append(count)
	print("Dense draws (Zeke, HAMP ranged then melee): ",totals)
	check(totals[2]<totals[0]/2. and totals[3]<totals[1]/2.,"both bosses ease barrage pressure")

func hamp_flow():
	g.prepare()
	g.checkpoint=g.LESSONS.size()
	g.queue_redraw()
	await process_frame
	await process_frame
	key(KEY_H)
	check(g.arena==g.Arena.HAMP and g.screen=="fight" and g.kit.sortie,"direct HAMP challenge")
	g.strike(5000,0,true)
	check(g.counter_form()==0,"HAMP adapts")
	g.summon()
	g.guarding=true
	g.guard_time=2.
	g.mobs[0].ally=5
	for i in 4:
		g.mode=i
		g.timers.windup=.8
		g.beam_lanes=[400.]
		g.queue_redraw()
		await process_frame
	g.timers.clear()
	g.hp=0
	g.finish_battle()
	key(KEY_ENTER)
	check(g.arena==g.Arena.HAMP and g.hp==1500 and g.read_form==-1 and g.mobs.is_empty(),"retry reset")
	g.boss_hp=0
	g.finish_battle()
	g.queue_redraw()
	await process_frame
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.screen=="fight" and g.arena==g.Arena.AZALEA and g.phase==1,"Azalea after HAMP victory")
	key(KEY_TAB)
	key(KEY_BACKSPACE)
	key(KEY_ENTER)
	check(g.screen=="fight" and g.arena==g.Arena.SWARM and g.wave_index==0,"restart campaign from lobby")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.show_intros=false
	g.audio.muted=true
	seed(103)
	controls()
	guard()
	await beams()
	density()
	await hamp_flow()
	print("RULES: ",checks," failures: ",failures)
	g.free()
	quit(int(failures>0))
