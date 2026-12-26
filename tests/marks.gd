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

func synergy():
	setup(1)
	var a=g.mobs[0]
	g.hit_unit(a,10)
	for f in [2,3,4,0]:
		g.t+=1.
		var n=a.marks.size()
		var before=a.hp
		var expiry=a.marks[1]
		g.fit(f)
		g.hit_unit(a,100)
		check(is_equal_approx(before-a.hp,100+30*n),"additive cross-form bonus")
		check(a.marks[1]==expiry+3. and a.mark_ready[1]==24.,"extends expiry only")
		before=a.hp
		g.hit_unit(a,100)
		check(is_equal_approx(before-a.hp,100+30*n) and a.marks[1]==expiry+3.,"no self bonus or repeated extension")
	check(a.marks.size()==5,"no fourth-mark consumption")
	g.t=24.
	check(g.active_marks(a).is_empty(),"all extensions bounded")
	g.start_lab(1)
	g.fit(0)
	g.strike(80.,0.)
	g.fit(2)
	g.energy=0
	g.hp=900
	var before=g.boss_hp
	g.strike(80.,40.)
	check(is_equal_approx(before-g.boss_hp,104.) and g.stagger==40.,"boss damage only")
	check(g.energy==0 and g.hp==900,"no old sustain")

func swap_timing():
	for f in range(1,5):
		var k=g.Kit.new()
		k.sortie=true
		k.equip(f)
		k.tick(1.79)
		check(k.blocked(0)!="","global cooldown still running")
		k.tick(.02)
		check(k.blocked(0)=="","global cooldown ends at 1.8s")
		k.equip(0)
		var delay=[0.,13.,17.,15.,16.][f]
		check(k.lock[f]==delay,"extended delay for form %d"%f)
		k.tick(delay-.01)
		check(k.blocked(f)!="" and k.used[f]==1,"unavailable before recharge")
		k.tick(.02)
		check(k.blocked(f)=="" and k.stock[f]==k.STOCK[f],"form recharges at the deadline")
	setup(1)
	g.kit.grave.resize(9)
	g.change_form(3)
	check(g.kit.swap_cd==1.55 and g.kit.swap_duration==1.55,"grave bonus still reduces swap time")
	g.kit.unlock()
	g.timers.cascade=2.
	g.change_form(4)
	check(g.kit.swap_cd==1.24 and g.kit.swap_duration==1.24,"Linkage cooldown and dial")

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
	check(g.hp==1087 and g.columns[0].fired,"column fires after warning")
	step(9)
	check(g.hp==1087,"one hit per beam")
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
	g.audio.muted=false
	for key in g.audio.bank:
		var clip=g.audio.bank[key]
		check(clip is AudioStreamWAV and clip.resource_path.begins_with("res://score/duel/") and clip.get_length()>.05,key+" recorded sample")
		g.audio.cue(key)
		await process_frame
		check(g.audio.voices[g.audio.cursor-1].stream==clip,key+" registered cue")
	g.audio.muted=true
	check(g.audio.voices.all(func(p): return not p.playing),"mute interrupts samples")
	for key in ["cut","clang","latch","vector","draw","remove","switch"]:
		check(g.audio.bank.has(key),key+" dedicated take")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	mark_lifetime()
	synergy()
	swap_timing()
	columns_and_modes()
	await samples()
	print("MARKS ",count," failures ",errors)
	await create_timer(.30).timeout
	g.free()
	await create_timer(.15).timeout
	quit(1 if errors else 0)
