extends "res://tests/front.gd"

func reset():
	g.block=false
	g.stick=Vector2.ZERO
	near_zeke()
	g.z_axis=g.boss.direction_to(g.pos)
	g.mode=1
	g.timers.clear()

func grab_tests():
	reset()
	g.block=true
	g.start_move("grab")
	step(36)
	check(g.special=="hook" and not g.capture,"windup before grab")
	step(22)
	check(g.capture and not g.guarding,"grab bypasses held guard")
	var held=g.capture
	key(KEY_TAB)
	step(30)
	check(g.screen=="pause" and g.capture==held,"pause during capture")
	key(KEY_TAB)
	key(KEY_2)
	key(KEY_B)
	check(g.kit.form==0 and g.capture,"no equip shortcut")
	var echo=InputEventKey.new()
	echo.keycode=KEY_SPACE
	echo.pressed=true
	echo.echo=true
	g._input(echo)
	check(not g.taps,"reject key repeat")
	key(KEY_SPACE)
	key(KEY_SPACE)
	check(g.capture,"two taps still held")
	key(KEY_SPACE)
	check(not g.capture and g.cd("riposte") and g.hp==1500,"escape counter")
	reset()
	g.start_move("grab")
	step(150)
	check(not g.capture and g.hp==1100 and g.cd("stun"),"throw does 400 once")
	reset()
	g.start_move("grab")
	g.stick=g.z_axis.orthogonal()
	step(69)
	check(not g.capture and not g.special and g.next_attack>.85,"sidestep leaves opening")
	reset()
	g.start_move("grab")
	step(47)
	g.evade(-g.z_axis)
	step(19)
	check(not g.capture and g.hp==1500,"dash through claw")
	reset()
	g.start_move("grab")
	g.apply_stagger(g.BREAK_LIMIT)
	step(90)
	check(not g.special and not g.capture and g.cd("broken"),"interrupted windup")
	reset()
	var p=g.boss
	g.start_move("cross")
	step(46)
	check(g.special=="line" and g.boss.distance_to(p)>400 and g.repeats==1,"second line retargeted")
	step(49)
	check(not g.special and g.repeats==0,"two passes only")

func adaptive_tests():
	for f in 5:
		reset()
		if f: g.kit.equip(f)
		g.strike(1900,0)
		check(g.counter_form()==-1,"read incomplete")
		g.strike(1900,0)
		check(g.counter_form()==f,"active counter %d"%f)
		var before=g.boss_hp
		g.strike(100,0)
		check(before-g.boss_hp==100,"no damage immunity")
		g.pos=g.boss+Vector2(352,0)
		g.mode=0
		g.timers.snare=1
		step(29)
		check(g.mode==int(f in [1,3,4]),"adapted distance %d"%f)
		g.strike(200,0,false,null,false,"spell",(f+1)%5)
		check(g.counter_form()==-1 and g.read_damage==200,"different shooter resets analysis")
	reset()
	g.strike(4500,0)
	step(260)
	check(g.counter_form()==-1 and g.read_damage>0,"disengaging breaks the read")
	reset()
	g.kit.equip(3)
	g.strike(4200,0)
	var grabs=0
	for i in 200:
		if g.choose_move(175)=="grab": grabs+=1
	check(grabs>90 and grabs<190,"water favors grabs but varies")

func reinforcement_tests():
	reset()
	g.boss_hp=g.ZEKE_HP*.28
	g.support_time=0
	step(1)
	check(g.support_count==5 and g.escort_count()==0,"deployment warning")
	step(77)
	check(g.escort_count()==5 and g.mobs.size()==7,"five escorts and independent pods")
	g.support_time=0
	step(82)
	check(g.escort_count()==6,"escort cap")
	var unit=g.mobs.back()
	g.projectile("anchor",unit.p,Vector2.LEFT*15,5,true)
	g.update_shots(.01)
	check(unit.ally>0,"convert escort")
	unit.hp=0
	g.pods_step(.02)
	check(g.stagger==0 and g.escort_count()==5,"no turret bonus on escort")
	for p in [1,2,3]:
		for move in ["burst","orbit"]:
			reset()
			g.mode=0
			g.kit.equip(1)
			g.boss=Vector2(1260,390)
			g.pos=Vector2(165,400)
			g.z_axis=Vector2.LEFT
			g.boss_hp=g.ZEKE_HP*[1.,.57,.25][p-1]
			step(1)
			g.start_move(move)
			step(84 if move=="burst" else 93)
			var count=g.shots.filter(func(s):return s.hostile).size()
			print(move," phase ",p," peak=",count)
			check(count>30 and count<=130,"ranged density")

func check_draw_states():
	g.launch()
	g.wave_index=5
	g.mobs.clear()
	g.spawn_wave()
	g.queue_redraw()
	await process_frame
	for move in ["grab","cross","orbit","withdraw"]:
		reset()
		g.strike(3900,0)
		g.support_time=0
		g.start_move(move)
		for frame in 4:
			step(1 if frame==0 else 18)
			g.queue_redraw()
			await process_frame

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	g.fixed_opening=false
	seed(214)
	grab_tests()
	adaptive_tests()
	reinforcement_tests()
	await check_draw_states()
	print("SIEGE: ",checks," failures: ",failures)
	g.free()
	quit(int(failures>0))
