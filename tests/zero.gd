extends "res://tests/campaign.gd"

class DuoPilot extends StoryPilot:
	func progress_path(): return "res://.godot/zero_test.cfg"

func boot():
	g.free()
	g=DuoPilot.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false

func inventory():
	g.prepare()
	var regular=g.counts.duplicate()
	check(g.zero_selected==false and not g.counts[13],"standard deck")
	click(Vector2(83,58))
	check(g.zero_selected and g.counts[13]==1 and not g.roze_selected,"profile swaps in gate")
	boot()
	check(g.zero_selected and g.counts[13]==1,"profile persists")
	g.start_route(2,"duel")
	g.gate_time=0.
	check(g.kit.valid(g.counts) and not g.support and g.fusion.cooldown==50.,"sortie starts locked")
	g.show_intros=true
	key(KEY_Q)
	check(g.wheel_pick(g.sector_pos(5))==5,"slot 5")
	click(g.sector_pos(5))
	check(g.zero_active() and g.cutin_left>0 and g.menu=="zero_search","entry movie then pick")
	key(KEY_ENTER)
	check(not g.cutin_left and g.menu=="zero_search","skip keeps search")
	var choice=g.choices.front()
	click(g.choice_rect(0).get_center())
	check(g.menu=="zero_slot" and g.kit.valid(g.counts),"choice escrow")
	click(g.choice_rect(1).get_center())
	check(g.kit.hand[1]==choice and not g.menu and g.kit.valid(g.counts),"replace selected slot")
	check(g.frame_name(0)=="零露" and g.face_data(0)==g.ZERO_FACE,"face and name")
	g.kit.tick(200.)
	g.kit.unlock()
	g.change_form(1,true)
	check(g.zero_active() and g.kit.sealed and g.kit.lock.slice(1)==[9999.,9999.,9999.,9999.],"seal survives refresh")
	g.kit.hand[0]=1
	g.cast(0)
	check(not g.kit.sealed and not g.kit.lock.max(),"link clears lock")
	g.show_intros=false
	g.change_form(1)
	check(not g.zero_active() and g.kit.form==1,"leaving after link")
	g.prepare()
	click(Vector2(83,58))
	check(not g.zero_selected and g.counts==regular,"restore deck")
	g.start_lab()
	g.run_option(213)
	check(not g.kit.hand.has(13),"cannot debug-equip gate outside Zero")
	g.prepare()
	g.set_zero(true)

func deploy_zero():
	g.start_lab()
	g.instant_cd=false
	g.immortal=false
	g.infinite=false
	g.console_open=false
	g.pos=Vector2(576,411)
	g.cursor_at=Vector2(998,411)
	key(KEY_5)
	check(g.zero_active(),"direct support input")
	g.cancel_menu()
	g.energy=500.
	g.timers.inv=0.
	return g.fusion

func gate():
	var z=deploy_zero()
	g.kit.hand=[13,6,9]
	g.cast(0)
	check(g.kit.hand[0]==13 and g.energy==500.,"no wasted cast")
	g.kit.used=[0,2,0,1,0]
	g.kit.stock=[0,0,1,1,1]
	g.kit.grave=[0,0,1,4]
	g.hp=610.
	g.cast(0)
	check(g.menu=="gate_card" and g.energy==350 and g.kit.hand[0]==-1,"one spell pays for all pairs")
	for i in 2:
		g.select_item(0)
		check(g.menu=="gate_frame" and g.kit.used[1]==2-i,"awaiting pair")
		g.select_item(1)
		check(g.hp==810.+200*i and g.kit.used[1]==1-i and g.kit.sealed,"200 HP, no unlock")
	g.select_item(4)
	g.cancel_menu()
	check(g.hp==1010. and g.kit.grave.has(4) and g.kit.used[3]==1 and g.gate_pairs==2,"partial pair cancels")
	g.cast(1)
	g.select_item(4,true)
	g.select_item(3)
	check(g.kit.lock[3]==9999. and g.kit.sealed and z.active,"scissors cannot clear seal")
	g.run_option(213)
	check(g.kit.hand[0]==13 and not g.sea,"new lab button distinct from secret boss")

func timing():
	var z=deploy_zero()
	g.cast(3)
	check(not z.ultimate,"no early mount")
	step(120)
	g.hurt(100.)
	check(g.hp==1250 and is_equal_approx(z.cooldown,53.),"vulnerability and penalty")
	g.hurt(100.)
	check(g.hp==1250 and is_equal_approx(z.cooldown,53.),"no phantom hit")
	step(3181)
	check(not z.cooldown,"first cast ready")
	g.place(Vector2(580,165))
	g.place(Vector2(570,663))
	g.place(Vector2(55,411))
	g.projectile("orb",Vector2(30,351),Vector2(100,0),0)
	var round=g.shots.back()
	var old=g.total
	var before=g.hp
	g.cast(3)
	check(z.cooldown==50. and z.ultimate>0 and g.cd("inv"),"phase and cooldown")
	g.hurt(100.)
	step(12)
	check(absf(round.p.x-48.)<.05 and g.hp==before,"enemy shots at 90 percent and pilot phased")
	step(100)
	check(not z.ultimate and not g.shots and z.hits.size()==3 and is_equal_approx(g.total-old,9504.),"sweep hits once across front and flanks")
	g.start_route(2,"duel")
	g.gate_time=0.
	for i in range(8):
		g.clean_time=i*15.
		g.energy=0
		g.regenerate(1.)
		var expected=1.+.05*mini(i,6)
		check(is_equal_approx(g.energy,25.*expected) and is_equal_approx(g.incoming_multiplier(),expected),"clean step "+str(i))
	g.request_zero()
	g.cancel_menu()
	check(is_equal_approx(g.incoming_multiplier(),1.6),"doubled bonus")
	g.timers.power=9.
	g.timers.amp=9.
	g.timers.relay=4.
	g.boss_mark={"marks":{1:g.t+12.,2:g.t+12.},"mark_ready":{}}
	var maximum=g.boss_hp
	g.fusion.deal(g,null,z.CROSS_DAMAGE,485.,"cross")
	check(maximum-g.boss_hp==7500. and g.summary.spell==7500.,"damage ceiling with stacked clean, power, relay and marks")
	g.lose_health(1.,true)
	check(not g.clean_time and g.incoming_multiplier()==1.,"even one HP resets both")

func attacks():
	var z=deploy_zero()
	g.attack(false,false)
	check(z.bolts.size()==3 and z.bolts[1].gem and z.bolts[2].gem and z.bolts[0].depth==-1,"two gems and wave")
	step(45)
	check(is_equal_approx(g.total,733.*.66) and not z.bolts and z.tempo==1 and z.force_layers==1,"homing impacts")
	g.reset_meter()
	g.attack(true,true)
	check(z.combo.connected,"first slash hit")
	step(75)
	check(g.total>3200. and not z.combo and z.force_layers==2 and z.tempo==2,"rapid hits amplified")
	z=deploy_zero()
	g.cursor_at=Vector2(0,411)
	g.attack(true,true)
	check(not z.combo.connected,"back turned misses")
	step(44)
	check(z.bolts.filter(func(s):return not s.gem).size()>=3,"miss becomes wave train")
	z=deploy_zero()
	key(KEY_X)
	check(g.melee,"B mode")
	g.attack(false,false)
	var first=g.cd("attack")
	step(26)
	g.attack(false,false)
	step(1)
	check(g.cd("attack")<first and z.tempo==2 and not z.bolts and is_equal_approx(g.total,2.*385.*1.47*.66),"contact haste, echo, no projectile")
	step(20)
	g.place(Vector2(648,180))
	g.attack(true,true)
	step(25)
	check(not z.shock,"slow windup")
	step(3)
	check(z.shock>9.9 and g.mobs.back().stun>2.,"discharge and paralysis")
	step(55)
	g.attack(true,true)
	step(29)
	check(z.shock<9.,"proc lockout")
	z=deploy_zero()
	key(KEY_X)
	g.cursor_at=Vector2(125,411)
	g.attack(true,true)
	step(83)
	check(not z.shock and g.total==0.,"whiff cannot discharge")
	g.cursor_at=g.mobs[0].p
	g.chain="LL"
	g.timers.chain=.7
	g.attack(true,false)
	check(z.bolts.size()==1 and z.bolts.front().depth==0,"combo wave in melee mode")
	step(2)
	check(z.bolts.size()==3 and z.bolts[0].depth==1,"first split")
	for depth in range(1,4):
		var child=z.bolts.pop_back()
		z.bolts.clear()
		z.burst(g,child,null,g.pos)
		check(z.bolts.size()==(3 if depth<3 else 0),"depth "+str(depth))
	step(180)
	check(not z.bolts,"off-screen cleanup")

func stacks():
	var z=deploy_zero()
	check(is_equal_approx(z.speed_rate(),.66) and is_equal_approx(z.damage_rate(),.66),"66 percent on entry")
	g.attack(false,false)
	check(is_equal_approx(g.cd("attack"),.217/.66),"initial A cadence")
	step(20)
	g.attack(false,false)
	check(z.bolts.all(func(s):return not s.gem or s.age>.2),"second swing respects independent gem reload")
	step(20)
	g.attack(false,false)
	check(z.bolts.filter(func(s):return s.gem).size()==2,"gems reload after 600 ms")
	step(34)
	check(z.tempo==3 and z.force_layers==3,"three attacks, several projectiles, three layers")
	key(KEY_X)
	check(g.melee and z.tempo==3 and z.force_layers==3,"toggle retains layers")
	g.place(Vector2(698,391))
	g.attack(false,false)
	check(z.tempo==4 and z.force_layers==3,"two enemies and echoes still one swing")
	step(26)
	for i in 3:
		g.attack(false,false)
		step(25)
	check(z.tempo==6 and is_equal_approx(z.speed_rate(true),1.78) and is_equal_approx(z.speed_rate(),1.),"previous speed caps")
	g.cursor_at=Vector2(1.,411.)
	g.attack(false,false)
	check(is_equal_approx(g.cd("attack"),.266/1.78) and z.tempo==5,"miss loses one speed layer")
	step(22)
	key(KEY_X)
	g.cursor_at=Vector2(999,411)
	for i in 4:
		g.attack(false,false)
		step(40)
	check(z.force_layers==6 and is_equal_approx(z.damage_rate(),1.),"original damage cap")
	g.mobs.clear()
	g.attack(true,true)
	check(z.bolts.size()==6 and is_equal_approx(z.bolts.back().age,-.75),"six gems over 750 ms")
	step(12)
	check(z.bolts.filter(func(s):return s.gem and s.age>=0.).size()==2 and z.force_layers==6,"staggered launches and pending group")
	step(217)
	check(z.force_layers==4 and not z.bolts,"full charged miss loses only two")
	for i in 3:
		g.attack(false,false)
		step(190)
	check(z.force_layers==0 and z.tempo==2,"miss floor and independent counters")
	z.tempo=z.LAYERS
	g.attack(true,true)
	step(42)
	g.attack(true,true)
	var ages=z.bolts.filter(func(s):return s.gem).map(func(s):return s.age)
	check(ages.size()==12 and is_equal_approx(ages[5]-ages[6],.15),"full tempo does not overlap consecutive charged salvos")
	z.leave()
	check(z.tempo==0 and z.force_layers==0,"leave clears layers")

func pearl():
	for id in [3,4]:
		g.start_pearl(id)
		var sea=g.sea
		check(sea.maximum<60000.,"shorter initial boss")
		sea.assist(g)
		sea.rest(g,sea.main,false)
		sea.prepare_reprise(g,sea.main)
		check(sea.main.left>1.7 and not sea.pursuit,"escort suppresses pressure")
		sea.escort.hp=0.
		step(1)
		check(sea.summon_in>12.9,"less frequent")
		sea.assist(g)
		sea.deploy(g,id+3)
		check(sea.maximum<75000. and sea.summons==2,"carry budget through fusion")
		sea.assist(g)
		sea.escort.hp=0.
		step(1)
		sea.assist(g)
		check(not sea.escort and sea.summons==3,"no fourth summon")

func run():
	seed(41266)
	ConfigFile.new().save("res://.godot/zero_test_story.cfg")
	boot()
	inventory()
	gate()
	timing()
	attacks()
	stacks()
	pearl()
	g.free()
	print("ZERO ",checks," failures ",failures)
	quit(int(failures>0))
