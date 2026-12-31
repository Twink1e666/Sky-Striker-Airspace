extends "res://tests/campaign.gd"

func controls_and_wheel():
	g.prepare()
	g.bindings.path="res://.godot/test_keys.cfg"
	g.bindings.codes=g.bindings.ACTIONS.duplicate()
	key(KEY_ESCAPE)
	key(KEY_K)
	check(g.screen=="bindings","settings entry")
	click(g.binding_cell(8).get_center())
	key(KEY_E)
	check(g.bindings.waiting==8 and g.bindings.feedback,"blocked duplicate")
	key(KEY_F)
	click(g.binding_cell(19).get_center())
	key(KEY_Y)
	click(g.binding_cell(17).get_center())
	key(KEY_J)
	click(g.KEY_SAVE.get_center())
	var restored=preload("res://controls.gd").new()
	restored.path=g.bindings.path
	restored.load_keys()
	check(restored.codes==g.bindings.codes and restored.text(KEY_Q)=="F","persistent remap")
	g.roze_selected=false
	g.start_lab()
	key(KEY_Q)
	check(not g.menu,"old binding disabled")
	key(KEY_F)
	check(g.menu=="wheel","new binding activates")
	g.cursor_at=g.sector_pos(1)
	key(KEY_J)
	check(g.menu=="wheel" and not g.kit.form,"attack key cannot impersonate a menu click")
	for i in 5:
		var p=g.sector_pos(i)
		check(g.wheel_pick(p)==i and absf(p.distance_to(Vector2(720,401))-265)<.001,"pentagon "+str(i))
	click(g.sector_pos(1))
	g.kit.unlock()
	key(KEY_F)
	click(g.sector_pos(0))
	check(not g.kit.form and not g.menu,"click to eject")
	key(KEY_Y)
	check(g.screen=="pause","new pause")
	key(KEY_Y)
	check(g.screen=="fight","same key resumes")
	step(65)
	key(KEY_J)
	check(g.cd("attack") or g.pending_attack or g.cd("swing"),"keyboard normal attack")
	g.prepare()
	g.home_key(KEY_K)
	click(g.KEY_RESET.get_center())
	click(g.KEY_SAVE.get_center())
	check(g.bindings.codes==g.bindings.ACTIONS,"restore defaults")
	g.roze_selected=true
	g.start_lab()
	key(KEY_Q)
	click(g.sector_pos(0))
	check(g.roze and g.support_sector()==5,"support converts into zeke")
	key(KEY_Q)
	click(g.sector_pos(5))
	check(g.kit.form==2 and g.support_sector()==0,"Zeke in fifth slot")

func health_and_damage():
	g.easy_mode=false
	g.start_route(0,"duel")
	g.gate_time=0.
	g.timers.inv=100.
	step(903)
	check(g.clean_bonus and g.incoming_multiplier()==1.05,"clean flight damage")
	g.hurt(250)
	check(g.clean_bonus,"invulnerable hits ignored")
	g.lose_health(200,false)
	check(g.took_hit and not g.clean_bonus and g.wound==200 and g.cd("impact_red") and g.cd("clean_lost"),"loss feedback and penalty")
	g.start_route(4,"duel")
	g.gate_time=0.
	g.kit.equip(3)
	g.melee=true
	g.lose_health(150,false)
	check(not g.took_hit and not g.cd("impact_red"),"energy absorption preserves clean run")
	g.easy_mode=true
	g.start_malice()
	g.court.arrival=0.
	g.timers.inv=100.
	g.court.deal_in=0.
	step(1)
	check(g.mobs.size()==1 and g.mobs[0].has("card_suit") and not g.court.guarded(),"sentry is not a pawn")
	var unit=g.mobs[0]
	for id in [0,1,3,5]:
		unit.card_suit=id
		unit.vector=Vector2.LEFT
		unit.fire=.001
		g.shots.clear()
		step(1)
		check(g.shots.any(func(s):return s.get("suit",-1)==id),"signature cards "+str(id))
	g.hit_unit(unit,1e6)
	step(1)
	check(not g.mobs and g.court.units_down==0,"minor does not consume pawn count")
	g.strike(1e8,0,true)
	step(1)
	check(g.phase==2 and g.court.switch_left>0 and g.easy_boss(),"easy second phase")
	step(170)
	g.boss_hp=g.court.max_life*.77
	step(1)
	check(g.court.pawns.size()==2,"easy draws simultaneous guards")

func battery():
	g.easy_mode=false
	g.start_route(2,"duel")
	g.gate_time=0.
	g.timers.inv=100.
	for move in g.BATTERY_NAMES:
		g.hamp_last=move
		g.fire_control(move)
		var p=g.battery.front().p
		g.pos+=Vector2(27,0)
		g.battery_step(.25)
		check(g.battery.front().p==p,"emplacement locked "+move)
		for j in 200: g.battery_step(1./60.)
		check(g.battery.is_empty(),"salvo retires "+move)
	for phase in [2,3]:
		g.phase=phase
		g.timers.clear()
		g.pattern()
		check(g.hamp_last==("rail" if phase==2 else "siege"),"hull band "+str(phase))
		g.jam(false)
		check(g.cd("jam_break") and g.battery.is_empty() and not g.hamp_chain,"jam stops combo")
	for role in ["lance","relay"]:
		g.spawn_drone(Vector2(900,405),Vector2(900,405),role,300.,0,.65)
		g.shots.clear()
		for j in 57: g.squad_step(1./60.)
		check(g.shots.any(func(s):return s.get("emitter")==g.mobs.back()),role+" fires")
	for id in [0,4]:
		g.start_route(id,"duel")
		g.gate_time=0.
		g.timers.inv=100.
		g.boss_hp*=.6
		g.next_move(g.pilot)
		check(g.pilot.move==("绯樱" if not id else "棘冠") and g.hazards.size()>=3,"personal sequence")
		step(90)
		check(g.pilot.move in ["追刃","逆袈裟"],"chained dash")
	g.start_route(6,"duel")
	g.phase=3
	g.boss_hp*=.13
	g.pilot.bag.clear()
	check(g.select_salvo(g.pilot)=="食甚" and g.select_salvo(g.pilot)=="贯星","final combo")
	g.pilot.bag=["食甚"]
	g.set_action(g.pilot,"idle",.001)
	g.gate_time=0.
	step(2)
	check(g.hazards.size()==8 and g.hazards.back().get("binary",false),"seven conduits and a delayed nova")
	g.jam(false)
	check(g.cd("jam_break") and g.hazards.is_empty(),"interrupt before convergence")

func impact_feedback():
	g.prepare()
	g.roze_selected=false
	g.zero_selected=false
	g.start_pearl(g.Tide.REINO)
	g.timers.clear()
	var at=g.pos
	g.projectile("heavy",at-Vector2(23.,0.),Vector2(900.,0.),230.)
	g.update_shots(.025)
	check(g.wound_axis==Vector2.LEFT and g.wound>0 and g.kick_vector.x>0.,"projectile bearing wins over boss position")
	check(g.pos==at and g.hitstop>0. and g.hitstop<.05,"brief impact does not displace the hitbox")
	var before=g.t
	g._process(.01)
	check(g.t==before and g.position.length()<=9.,"world held and camera movement bounded")
	key(KEY_TAB)
	key(KEY_RIGHT)
	check(g.screen=="pause" and g.guide_page==1,"keyboard guide page")
	click(g.GUIDE_TABS[0].get_center())
	check(g.guide_page==0,"pointer guide page")
	click(g.RESUME.get_center())
	check(g.screen=="fight" and g.t==before,"resume without time jump")
	g.start_pearl(g.Tide.KIT)
	g.timers.clear()
	g.kit.equip(3)
	g.melee=true
	g.hurt(100,true,0,null,Vector2.DOWN)
	check(g.hp==g.MAX_HP and g.cd("hurt") and not g.cd("impact_red"),"full absorption preserves protection without red flash")
	check(g.effects.any(func(e): return e.kind=="contact" and e.style=="guard" and e.axis==Vector2.DOWN),"absorption sparks on the source side")
	g.timers.clear()
	g.effects.clear()
	g.guarding=true
	g.timers.parry=.18
	g.hurt(100)
	check(g.cd("perfect_guard") and not g.cd("impact_red") and g.effects.any(func(e): return e.kind=="contact" and e.style=="guard"),"perfect block with no damage")
	g.start_pearl(g.Tide.RUL)
	g.timers.clear()
	g.strike(400.,0.,true,null,false,"melee")
	g.strike(100.,0.,true,null,false,"melee")
	g.strike(180.,0.,true,null,false,"gun")
	g.strike(60.,0.,true,null,false,"gun")
	var numbers=g.effects.filter(func(e): return e.kind=="number")
	check(numbers.size()==2 and absf(numbers[0].p.x-numbers[1].p.x)>110.,"separate melee and ranged readouts")
	check(numbers[0].r==roundi(g.summary.melee),"burst display reflects resistance")
	check(numbers[1].r==roundi(g.summary.gun),"last bullet counted even if firing stops")
	g.apply_stagger(g.BREAK_LIMIT)
	check(g.effects.any(func(e): return e.kind=="fracture") and g.cd("broken"),"break feedback")
	g.prepare()
	check(not g.hitstop and not g.effects and not g.cd("impulse") and not g.cd("impact_red"),"feedback cleared on restart")
	g.audio.muted=false
	g.audio.cue("thud")
	var clip=g.audio.synthesized.thud
	check(clip.get_length()>.1 and g.audio.voices[g.audio.cursor-1].stream==clip,"heavy layer playback")
	g.audio.muted=true
	check(g.audio.voices.all(func(p): return not p.playing),"heavy layer honors mute")

func run():
	seed(482)
	fresh()
	controls_and_wheel()
	health_and_damage()
	battery()
	impact_feedback()
	g.free()
	print("REFINEMENT ",checks," failures ",failures)
	quit(int(failures>0))
