extends "res://tests/front.gd"

class StoryPilot extends "res://chronicle.gd":
	var stick=Vector2.ZERO
	var block=false
	func direction(): return stick
	func guard_pressed(): return block
	func progress_path(): return "res://.godot/route_test.cfg"

func click(at):
	var e=InputEventMouseButton.new()
	e.pressed=true
	e.button_index=1
	e.position=at
	g._input(e)

func fresh():
	g.free()
	g=StoryPilot.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.checkpoint=12
	g.show_intros=false

func dismantle():
	check(g.core_seals.size()==g.phase+1,"detachment count on phase "+str(g.phase))
	for part in g.core_seals: g.hit_unit(part,1e6)
	step(1)
	check(g.core_seals.is_empty() and g.breach>0,"breach after last node")

func kill():
	g.gate_time=0.
	if g.arena==g.Arena.ZEKE and not g.enraged:
		g.strike(1e6,0,true)
		g.gate_time=0.
	if g.arena==g.Arena.AZALEA and g.phase==1:
		g.strike(1e6,0,true)
		g.az_set("rest",.4)
	if g.partner: g.hit_unit(g.partner,1e6)
	if g.chapter==6:
		for i in 2:
			dismantle()
			g.strike(1e6,0,true)
			step(1)
			check(g.phase==2+i and g.gate_time>0,"spectra stage cannot be skipped")
			g.gate_time=0.
		dismantle()
	g.strike(1e6,0,true)
	g.finish_battle()
	check(g.screen=="win","boss victory "+str(g.chapter))
	g.finale=0.

func navigation():
	click(Vector2(200,58))
	check(g.screen=="build","profile enters deck")
	key(KEY_ESCAPE)
	for y in [431,498,571]: click(Vector2(1100,y))
	check(g.screen=="ready","removed side shortcuts have no hit boxes")
	click(Vector2(160,350))
	check(g.screen=="fight" and g.lesson==0 and g.checkpoint==12,"tutorial replay keeps progress")
	g.prepare()
	g.selected=3
	key(KEY_ENTER)
	check(g.lesson==0 and g.checkpoint==12,"tutorial via keyboard")
	g.prepare()
	click(Vector2(128,235))
	check(g.lab and g.console_open,"LAB")
	g.prepare()
	click(Vector2(177,699))
	check(g.screen=="records","achievements")
	key(KEY_ESCAPE)
	g.checkpoint=0
	g.choose_home(0)
	check(g.lesson==0,"first launch leads to tutorial")
	g.lesson=11
	g.graduate()
	key(KEY_ENTER)
	check(g.screen=="route" and g.lesson<0,"tutorial to chapter selection")
	click(g.stage_rect(4).get_center())
	check(g.focus_stage==0,"locked chapter")
	key(KEY_ESCAPE)
	click(Vector2(180,290))
	click(g.stage_rect(5).get_center())
	click(g.LAUNCH_BUTTON.get_center())
	check(g.screen=="fight" and g.partner and g.run_kind=="duel","pair from menu")
	g.prepare()

func stages():
	for i in 7:
		g.start_route(i,"story")
		var n=g.SECTORS[i].size()
		for wave in n:
			check(g.wave_index==wave and g.mobs.size()>=5 and g.arena==g.Arena.SWARM,"formation %d %d"%[i,wave])
			step(35)
			for m in g.mobs: g.hit_unit(m,50000)
			step(74)
		check(g.arena==[5,2,3,4,5,5,5][i] and g.gate_time>0 and g.screen=="fight","mandatory encounter %d"%i)
		key(KEY_ENTER)
		if i==0:
			g.energy=0.
			g.lose_health(2000,false)
			g.finish_battle()
			check(g.screen=="lose","defeat")
			key(KEY_ENTER)
			check(g.arena==g.Arena.ACE and g.chapter==0 and g.hp==1500,"retry after drones")
			g.gate_time=0.
			g.lose_health(500,false)
			g.hp=1500
		if i==1:
			g.hp=1011
			g.energy=620
			g.kit.lock[2]=3.
			g.projectile("bolt",g.boss,Vector2.RIGHT,1e6)
			g.projectile("orb",g.pos,Vector2.LEFT,g.HIGH)
			g.update_shots(.016)
			check(g.enraged and g.boss_hp==65100 and g.phase==2,"Zeke reload on overflow")
			check(g.hp==1011 and g.energy==620 and g.kit.lock[2]==3. and not g.shots,"no collateral reset or stale hit")
			g.strike(9999,0)
			check(g.boss_hp==65100,"phase lock")
			key(KEY_ENTER)
			step(1)
			check(g.phase==2 and g.z_pods,"berserk pods")
		if i==5:
			g.projectile("shark",g.partner.p,Vector2.LEFT,600,true)
			g.update_shots(.016)
			check(g.partner.ally==0 and g.partner.hp<g.WING_HP,"cannot convert second boss")
			g.strike(1e6,0)
			g.finish_battle()
			check(not g.partner and g.pilot.id==3 and g.screen=="fight" and g.boss_hp>0,"promote Azalea")
		kill()
		check(g.logbook.clears==(1<<(i+1))-1,"only completed story counts")
		key(KEY_ENTER)
		if i<6: check(g.screen=="route" and g.focus_stage==i+1,"next mission")
	check(g.screen=="records" and g.logbook.wins==7 and g.logbook.flawless==126,"healing does not restore perfect")
	fresh()
	check(g.logbook.clears==127 and g.unlocked_stage==6 and g.logbook.drones>150 and g.logbook.losses==1,"persist progress and stats")
	g.start_route(5,"duel")
	g.hit_unit(g.partner,50000)
	g.finish_battle()
	check(g.pilot.id==4 and not g.partner and g.phase==2,"Camellia survives")
	kill()
	g.start_route(5,"duel")
	kill()
	g.prepare()
	key(KEY_F2)
	key(KEY_UP)
	key(KEY_ENTER)
	check(g.run_kind=="rush" and g.chapter==0,"boss rush launch")
	g.hp=310
	kill()
	key(KEY_ENTER)
	check(g.hp==610 and g.chapter==1 and g.arena==g.Arena.ZEKE,"rush health")
	g.hp=0.
	g.finish_battle()
	key(KEY_ENTER)
	check(g.chapter==0 and g.hp==1500 and g.run_kind=="rush","reset on defeat")
	for i in 7:
		check(g.chapter==i and g.arena!=g.Arena.SWARM,"rush order")
		kill()
		key(KEY_ENTER)
	check(g.logbook.rush==1 and g.trophy_count()==15 and g.screen=="records","all medals")

func skills():
	g.start_route(6,"duel")
	g.gate_time=0.
	dismantle()
	g.pilot.bag=["天坠"]
	g.set_action(g.pilot,"idle",.001)
	step(1)
	check(g.hazards.size()==8 and g.laser_charging(),"satellite channels")
	var openings=0
	for i in 8:
		if not g.hazards.any(func(h):return h.from.x==86+179*i): openings+=1
	check(openings==1,"one full opening")
	g.jam(true)
	check(not g.hazards and not g.laser_charging(),"interrupt satellite")
	g.pilot.bag=["天坠"]
	g.set_action(g.pilot,"idle",.001)
	g.pos=Vector2(265,410)
	step(1)
	g.pos=Vector2(444,410)
	step(142)
	check(g.hp==1500 and g.boss_hp<142000,"safe lane and ally assistance")
	g.start_route(4,"duel")
	g.gate_time=0.
	g.cue_move(g.pilot,"碧落")
	step(45)
	check(g.hp==1500,"warning deals no damage")
	step(15)
	check(g.hp<1500 and g.shots.size()>=8,"seed blasts into bullets")
	g.start_route(0,"duel")
	g.gate_time=0.
	g.cue_move(g.pilot,"刺突")
	step(73)
	check(g.pilot.move=="追刃" and g.hp<1500,"return slash")
	g.start_route(5,"duel")
	g.gate_time=0.
	g.resonance=.02
	step(12)
	check(g.pilot.move=="合击" and g.partner.move=="合击","synchronized pincer")

func run():
	seed(789)
	var f=ConfigFile.new()
	f.save("res://.godot/route_test_story.cfg")
	fresh()
	navigation()
	stages()
	skills()
	g.free()
	print("CAMPAIGN ",checks," failures ",failures)
	quit(int(failures>0))
