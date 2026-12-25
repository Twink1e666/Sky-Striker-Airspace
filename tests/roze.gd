extends "res://tests/campaign.gd"

func run():
	seed(176)
	ConfigFile.new().save("res://.godot/route_test_story.cfg")
	fresh()
	click(Vector2(83,58))
	check(not g.roze and g.screen=="ready","avatar locked")
	g.start_route(1,"duel")
	kill()
	check(not g.roze_available(),"challenge not story")
	g.prepare()
	g.start_route(1,"story")
	g.start_target()
	kill()
	g.prepare()
	click(Vector2(83,58))
	check(g.roze_selected,"story unlock")
	fresh()
	check(g.roze_selected and not g.roze,"saved rescue choice, Raye starts")
	g.start_lab()
	g.instant_cd=false
	g.infinite=false
	g.immortal=false
	g.cursor_at=Vector2(1200,411)
	check(g.support.links==1 and not g.roze and g.frame_name(0)=="零衣","initial link")
	key(KEY_5)
	check(not g.roze and not g.kit.form,"cannot skip Roze")
	key(KEY_Q)
	key(KEY_2)
	check(g.kit.form==2 and g.frame_name(2)=="燎里","Kagari remains selectable")
	g.hp=210
	key(KEY_0)
	check(g.roze and g.kit.form==0 and g.hp==1500 and g.support.cooldown==60,"first entry")
	check(g.face_data(0)[0]==g.ROZE_PORTRAIT and g.face_data(0)[1].get_center().x>800,"support portrait")
	key(KEY_0)
	g.energy=0
	key(KEY_4)
	key(KEY_4)
	check(g.roze.links==2 and g.roze.barrier==1500 and g.roze.mounts[0]==50 and not g.energy,"free barrier once")
	step(60)
	check(abs(g.roze.barrier-1200)<1,"decay")
	g.lose_health(300,false)
	check(g.hp==1500 and abs(g.roze.barrier-900)<1,"absorb")
	var test_mark={}
	for i in 4: check(not g.mark_hit(test_mark,g.pos,0).z,"build mark")
	check(g.mark_hit(test_mark,g.pos,0).z==185,"pursuit")
	g.attack(true,true)
	step(190)
	check(g.roze.barrier==0,"expired")
	key(KEY_5)
	check(g.kit.form==2 and not g.melee and g.roze.links==1,"equip zeke")
	g.evade(Vector2.UP)
	step(11)
	check(g.dash_price()==0,"second dash")
	g.evade(Vector2.DOWN)
	step(15)
	check(g.dash_price()>0,"two charges")
	g.pos=Vector2(460,411)
	g.attack(false,false)
	check(g.shots.filter(func(s):return s.kind=="seek").size()>=3,"three seeks")
	step(30)
	g.attack(true,1.1)
	check(g.roze.dash_attack and g.cd("inv"),"invulnerable dash")
	step(9)
	check(g.roze.flash.min()>0,"triple beam")
	step(35)
	g.pos=Vector2(460,411)
	g.melee=true
	g.place(Vector2(713,556))
	g.attack(true,true)
	step(40)
	check(g.shots.any(func(s):return s.get("shard",false)),"giant splits")
	step(12)
	check(g.mobs.back().get("last_hit",0)>0,"shard hits secondary target")
	step(8)
	g.pos=Vector2(460,411)
	g.chain=""
	for i in 3:
		g.attack(false,false)
		step(27)
	check(g.pos.x>713,"three cuts pass behind")
	var fracture={}
	for i in 4: g.mark_hit(fracture,g.pos,2)
	check(g.mark_hit(fracture,g.pos,2).y==2.5,"fracture")
	g.immortal=false
	g.timers.clear()
	g.hurt(150)
	check(g.last_loss==300,"base zeke penalty")
	for i in 3:
		g.roze.mounts[2]=0
		g.cast(3)
		g.cast(3)
		check(g.roze.sealed.size()==i+1 and g.roze.mounts[2]==45,"seal "+str(i))
		var slot_id=g.roze.sealed.back()
		var before=g.summary.hands
		g.cast(slot_id)
		check(g.summary.hands==before,"sealed slot")
		g.hp=1500
		g.timers.clear()
		g.hurt(150)
		check(g.last_loss==[300,250,0][i],"incoming damage stage "+str(i))
		check(g.roze.boost()==1.55,"pilot and drone boost")
		if i==1:
			for j in 3:
				check(g.dash_price()==0,"free consecutive dash "+str(j))
				g.evade(Vector2.RIGHT)
				step(11)
			check(g.dash_price()>0,"fourth dash needs energy")
	check(g.hp==1500 and not g.roze.ward,"ward spent")
	g.timers.clear()
	g.hurt(150)
	check(g.last_loss==200,"third stage damage reduction")
	g.roze.advance(g,19.)
	check(not g.roze.ward,"ward cooldown")
	g.roze.advance(g,1.)
	check(g.roze.ward,"ward renewed")
	g.kit.unlock()
	key(KEY_Q)
	key(KEY_2)
	check(not g.roze and not g.support.ward and not g.support.sealed and g.flame_frame(),"leave clears seals and re-equips Kagari")
	g.hp=450
	key(KEY_0)
	check(not g.roze,"support still cooling")
	g.support.tick(g.support.cooldown)
	key(KEY_Q)
	key(KEY_KP_0)
	check(g.roze and g.hp==450 and g.roze.links==2,"recall grants link but no healing")
	key(KEY_KP_5)
	check(g.kit.form==2 and g.roze.links==1,"keypad 5")
	g.start_route(0,"story")
	g.change_form(2)
	g.request_support()
	g.request_support(true)
	check(g.kit.used[2]==1 and g.kit.valid(g.counts),"Zeke never borrows a second Kagari")
	check(g.face_data(2)[0]==g.ZEKE_ART,"armor portrait")
	g.melee=true
	g.cast(3)
	g.wave_index=g.SECTORS[0].size()-1
	g.mobs.clear()
	g.wave_pause=.001
	g.swarm_step(.02)
	check(g.kit.form==2 and g.roze.links==1 and g.roze.sealed.size()==1 and g.roze.mounts[2]>44,"boss handoff")
	check(g.kit.valid(g.counts) and g.melee and g.support.cooldown==60.,"boss handoff keeps support and stock separate")
	g.change_form(2,true)
	check(g.kit.valid(g.counts) and g.flame_frame() and not g.kit.guest,"Kagari after Zeke")
	g.start_route(0,"duel")
	g.gate_time=0
	g.change_form(1)
	g.energy=1500
	g.hp=100
	g.lose_health(1800,false)
	check(g.roze and not g.revived and g.hp==1500 and g.roze.links==2 and g.roze.cooldown==60,"auto with energy")
	check(g.took_hit,"automatic rescue counts as a hit")
	g.change_form(3,true)
	g.melee=false
	g.energy=0
	g.lose_health(1800,false)
	g.finish_battle()
	check(g.screen=="lose" and not g.revived and not g.roze,"no second rescue")
	g.prepare()
	click(Vector2(83,58))
	check(not g.roze_selected,"switch back")
	g.start_route(1,"duel")
	g.gate_time=0
	g.energy=0
	g.change_form(1)
	g.energy=0
	g.lose_health(1800,false)
	check(g.revived and g.hp==1500 and not g.support,"standard ejection unchanged")
	wind_fan()
	g.free()
	print("ROZE ",checks," failures ",failures)
	quit(int(failures>0))


func wind_fan():
	g.start_lab()
	g.fit(1)
	g.mobs.clear()
	var origin=Vector2(699,411)
	g.ranged_shot("cluster",origin,Vector2.RIGHT*670,410.)
	g.shots.back().reward={"amount":20}
	g.shots.back().age=.72
	g.update_shots(0.)
	check(g.shots.size()==5,"five fragments")
	for i in 5:
		g.place(origin+Vector2.from_angle(i*TAU/5.+.22)*225)
	# Before lock-on, even the closest hostile or a teammate must not bend the fan.
	g.place(origin+Vector2(95,0))
	g.mobs.back().ally=10.
	for j in 7: g.update_shots(1./60.)
	for s in g.shots:
		check(is_equal_approx(s.p.distance_to(origin),610.*7./60.),"free flight distance")
		check(s.v.normalized().dot(origin.direction_to(s.p))>.999,"outward before lock")
		check(g.wind_target(s.p)==g.mobs[g.shots.find(s)].p,"nearest to each missile")
	for j in 22: g.update_shots(1./60.)
	for i in 5: check(g.mobs[i].hp<g.DUMMY_HP,"independent target "+str(i))
	check(g.mobs.back().hp==g.DUMMY_HP,"friendly ignored")
