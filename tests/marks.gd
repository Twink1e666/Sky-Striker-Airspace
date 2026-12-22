extends "res://tests/lab.gd"

func mark_lifetime():
	setup(1)
	g.place(Vector2(532,220))
	var a=g.mobs[0]
	var b=g.mobs[1]
	g.hit_unit(a,100)
	g.t=11.99
	g.hit_unit(a,100)
	g.hit_unit(b,100)
	check(a.marks[1]==12. and is_equal_approx(b.marks[1],23.99),"each enemy tracks its own deadline")
	g.t=12.
	g.hit_unit(a,100)
	check(a.marks.is_empty() and b.marks.has(1),"expiry does not reset application cooldown")
	g.t=23.99
	g.hit_unit(a,100)
	check(a.marks.is_empty(),"cannot reapply early")
	g.t=24.
	g.hit_unit(a,100)
	check(a.marks[1]==36. and a.mark_ready[1]==48.,"ready exactly 24 seconds from application")

func water_source():
	setup(3)
	var a=g.mobs[0]
	g.hit_unit(a,10)
	check(g.incoming_scale(a)==1.,"water does not shield itself")
	g.fire_pattern(a)
	g.fit(1)
	check(is_equal_approx(g.incoming_scale(g.shots[0].emitter),.8),"launched bullet remembers the marked drone")
	check(g.incoming_scale({})==1. and g.incoming_scale(null)==1.,"other drones and boss unaffected")
	g.energy=0.
	g.hit_unit(a,10)
	check(g.energy==60.,"water restores energy")
	g.shots=[g.shots[0]]
	g.shots[0].p=g.pos
	g.update_shots(.001)
	check(g.hp==1380,"marked drone pellet deals 120")
	g.timers.clear()
	a.role="sniper"
	a.vector=a.p.direction_to(g.pos)
	g.fire_pattern(a)
	check(g.hp==1180,"marked sniper deals 200")

func boss_marks():
	g.start_lab(1)
	g.fit(0)
	g.timers.clear()
	g.strike(80.,0.)
	g.fit(2)
	g.energy=0
	g.hp=900
	var before=g.boss_hp
	g.strike(80.,40.)
	check(before-g.boss_hp==90. and g.stagger==50.,"Raye half wind and half fire")
	check(g.energy==30. and g.hp==907.5 and is_equal_approx(g.incoming_scale(null),.9),"Raye half water and earth")
	g.fit(4)
	g.strike(80.,40.)
	check(g.boss_mark.marks.keys()==[0,2,4] and g.stagger==120.,"third mark arms without consuming earlier marks")
	g.strike(46.,0.,false,null,false,"burn",2)
	check(g.boss_mark.marks.size()==3,"burn cannot consume marks")
	before=g.boss_hp
	g.energy=0
	g.hp=900
	g.strike(80.,40.)
	check(g.boss_mark.marks.is_empty() and before-g.boss_hp==100. and g.stagger==220.,"same-form detonation doubles all three weights")
	check(g.energy==60. and g.hp==945. and is_equal_approx(g.incoming_scale(null),.8),"doubled healing, energy and debuff")
	g.strike(80.,40.)
	check(g.boss_mark.marks.is_empty() and g.stagger==260.,"no repeated burst or cooldown reset")
	g.t+=3.
	check(g.incoming_scale(null)==1.,"detonation debuff expires")

func any_trigger():
	for form in 5:
		setup(1)
		var target=g.mobs[0]
		for f in [1,3,4]:
			g.fit(f)
			g.hit_unit(target,10)
		g.fit(form)
		g.energy=0
		g.hp=1000
		var before=target.hp
		g.hit_unit(target,100)
		check(before-target.hp==150. and g.energy==120. and g.hp==1030. and target.marks.is_empty(),"all forms can detonate %d"%form)
		check(is_equal_approx(g.incoming_scale(target),.6),"water burst weakens only this target")

	setup(1)
	for f in [1,2,4]:
		g.fit(f)
		g.hit_unit(g.mobs[0],10)
	g.fit(0)
	g.hit_unit(g.mobs[0],10,4)
	check(g.mobs[0].marks.is_empty(),"a shot already in flight can consume a full set")

func columns_and_modes():
	g.start_lab(2)
	g.fit(1)
	g.next_mode=1
	g.shift_mode()
	check(g.cd("resist_notice")>0 and g.resists_weapon(),"HAMP resistant mode change")
	g.next_mode=0
	g.shift_mode()
	check(not g.cd("resist_notice") and not g.resists_weapon(),"no notice on weakness")
	g.run_option(50)
	check(g.columns.size()==4 and g.columns[0].locked and not g.columns[1].locked,"first telegraph only")
	var x=g.pos.x
	g.pos.x+=180.
	step(46)
	check(g.hp==1500 and g.columns[0].x==x and g.columns[1].locked,"lock never follows player")
	g.pos.x=x
	step(5)
	check(g.hp==1250 and g.columns[0].fired,"column fires after warning")
	step(9)
	check(g.hp==1250,"one hit per beam")
	g.jam(false)
	check(g.columns.is_empty() and not g.cd("vertical"),"jamming interrupts the sequence")
	g.start_lab(2)
	g.phase=3
	g.start_columns()
	check(g.columns.size()==6,"six beams in final phase")
	g.apply_stagger(g.BREAK_LIMIT)
	check(g.columns.is_empty() and not g.cd("vertical"),"break cancels all queued beams")
	g.start_lab(1)
	g.fit(1)
	g.melee=true
	g.mode=0
	g.mode_changed()
	check(g.cd("resist_notice")>0,"Hayate B is a gun")
	g.fit(2)
	g.melee=true
	g.mode_changed()
	check(not g.cd("resist_notice"),"no warning on Zeke melee weakness")

func samples():
	for key in ["shot","laser","alert","boom","shift","gust","splash","punch","kindle","resonance","cut","clang"]:
		var clip=g.audio.bank[key]
		check(clip is AudioStreamOggVorbis and clip.resource_path.begins_with("res://score/effects/") and clip.get_length()>.05,key+" file sample")
	g.audio.muted=false
	g.audio.set_spray(true)
	check(g.audio.spray_player.playing,"spray sample starts")
	g.audio.muted=true
	check(not g.audio.spray_player.playing,"mute stops spray")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	mark_lifetime()
	water_source()
	boss_marks()
	any_trigger()
	columns_and_modes()
	samples()
	print("MARKS ",count," failures ",errors)
	g.free()
	quit(1 if errors else 0)
