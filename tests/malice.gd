extends "res://tests/campaign.gd"

class CourtPilot extends StoryPilot:
	func progress_path(): return "res://.godot/court_test.cfg"

func projectiles(kind):
	return g.shots.filter(func(s):return s.kind==kind)

func gate():
	g.prepare()
	g.twins.loaded=true
	g.twins.open()
	g.twins.show_page("secret")
	var entry=g.twins.gate
	entry.field.text="malicex"
	entry.submit()
	check(g.screen=="twins" and entry.field.visible and entry.field.text=="","reject wrong passphrase")
	entry.field.text="mALiCe"
	click(entry.SUBMIT.get_center())
	check(g.screen=="intrusion" and not entry.field.visible,"mixed case accepted, field dismissed")
	for i in 84: g._process(.05)
	check(g.screen=="fight" and g.court and g.court.arrival>0,"auto launch")
	key(KEY_ENTER)
	check(g.court.arrival==0,"skippable intro")

func keyboard_gate():
	g.prepare()
	g.set_process_input(true)
	g.twins.loaded=true
	g.twins.skip=true
	key(KEY_F3)
	click(Vector2(27,521))
	await process_frame
	for code in [KEY_M,KEY_A,KEY_L,KEY_I,KEY_C,KEY_E,KEY_ENTER]:
		for down in [true,false]:
			var e=InputEventKey.new()
			e.keycode=code
			e.unicode=code+32 if code!=KEY_ENTER else 0
			e.pressed=down
			root.push_input(e,true)
	await process_frame
	check(g.screen=="intrusion" and g.audio.muted,"native keyboard typing and enter")
	g.set_process_input(false)
	key(KEY_ESCAPE)
	check(g.screen=="twins" and g.twins.page=="home","cancel intrusion returns to twins")
	g.twins.close()

func immunity():
	var a=g.court
	var initial=g.boss_hp
	a.king.unit=a.RED
	g.strike(500,50,false,null,false,"melee")
	g.strike(50,0,false,null,false,"burn")
	check(g.boss_hp==initial and g.stagger==0,"red rejects melee and fire ticks")
	g.strike(500,0,false,null,false,"gun")
	check(g.boss_hp<initial,"red accepts projectiles")
	check(not a.warning and a.outfit_damage==initial-g.boss_hp,"immunities don't count")
	a.king.left=120.
	a.deal_in=100.
	g.timers.inv=200.
	step(800)
	check(a.king.unit==a.RED and not a.warning,"time alone cannot switch")
	g.strike(a.max_life*.15-a.outfit_damage-1.,0,true)
	check(not a.warning,"just below 15%")
	g.strike(1.,0,true)
	step(1)
	check(a.warning>0 and a.king.unit==a.RED,"preannounce")
	step(51)
	check(a.switch_left>0 and not g.rejects("melee") and not g.rejects("gun"),"punish switch")
	step(94)
	initial=g.boss_hp
	g.strike(500,50,false,null,false,"gun")
	check(g.boss_hp==initial and a.king.unit==a.WHITE and g.stagger==0,"white rejects ranged")
	g.payload.fire(g,g.pos,g.pos.direction_to(g.boss))
	check(g.boss_hp==initial and not g.payload.fields,"white also stops cannon")
	g.strike(500,0,false,null,false,"melee")
	check(g.boss_hp<initial,"white accepts melee")

func change_by_damage():
	g.start_malice()
	var a=g.court
	a.arrival=0.
	g.timers.inv=100.
	var board=a.king.unit
	g.strike(5600.,0,true,null,false,"spell",1)
	g.strike(6100.,0,true,null,false,"spell",2)
	check(a.mixed and not a.warning and a.outfit_damage==11700.,"two suits use combined threshold")
	g.strike(11519.,0,true,null,false,"spell",1)
	check(not a.warning,"just below 30%")
	g.strike(1.,0,true,null,false,"spell",1)
	check(a.warning and a.outfit_damage==23220.,"trigger at 30%")
	step(45)
	check(a.king.unit!=board and not a.mixed and not a.outfit_damage,"reset with outfit")
	g.strike(300.,0,true)
	check(not a.outfit_damage,"free punish")
	step(96)
	var hp=g.boss_hp
	g.strike(1000.,0,true)
	check(a.outfit_damage==hp-g.boss_hp and a.outfit_damage<300.,"guard reduction before threshold")
	a.shift(g,true)
	a.switch_left=0.
	a.deal_in=0.
	a.sentries(g,.01)
	check(g.mobs.size()==3,"larger queen deal")
	a.sentries(g,7.)
	check(g.mobs.size()==4,"queen tops up even with survivors")
	a.sentries(g,8.)
	check(g.mobs.size()==4,"bounded sentries")

func court_chain():
	g.start_malice()
	var a=g.court
	a.arrival=0.
	var initial=g.boss_hp
	g.strike(1000,0,true)
	var normal=initial-g.boss_hp
	check(initial==77400.,"first phase hull")
	for fraction in a.SUMMON:
		g.boss_hp=a.max_life*fraction
		a.thresholds(g)
		check(a.pawns.size()==1 and g.mobs.size()==1,"one pawn at threshold")
		var guard=a.pawns[0]
		check(guard.max_hp==a.PAWN_HP[guard.unit-a.RABBIT]*1.5,"first phase pawn hull")
		initial=g.boss_hp
		g.strike(1000,0,true)
		check(absf((initial-g.boss_hp)/normal-.22)<.01,"body damage reduced")
		g.hit_unit(guard,1e6)
		a.thresholds(g)
		check(not a.pawns and g.mobs.is_empty(),"pawn retired")
		a.pause_spawn=0.
	check(a.summons.size()==3 and a.deck.slice(0,3)==a.summons,"three drawn without replacement")
	g.strike(1e7,0,true)
	step(1)
	check(g.screen=="fight" and g.phase==2 and a.king.unit==a.HEART and g.boss_hp==a.max_life,"overkill cannot skip hard queen")
	step(160)
	var drawn=3
	for fraction in a.SUMMON:
		g.boss_hp=a.max_life*fraction
		step(1)
		check(a.pawns.size()==2 and g.mobs.size()==2 and not a.queue,"simultaneous pair")
		var first=a.pawns[0]
		var second=a.pawns[1]
		check(first.unit!=second.unit and first.p.distance_to(second.p)>300.,"distinct guards and lanes")
		for m in a.pawns:
			check(is_equal_approx(m.max_hp,a.PAWN_HP[m.unit-a.RABBIT]*1.38),"original queen guard hull")
		var wait=a.king.left
		step(60)
		check(a.king.mode=="wait" and absf(wait-a.king.left-.24)<.01,"queen slows while both guard")
		g.hit_unit(second,1e7)
		step(1)
		check(a.pawns.size()==1 and a.pawns[0].unit==first.unit and a.guarded() and g.mobs.size()==1,"one remaining guard")
		wait=a.king.left
		step(24)
		check(absf(wait-a.king.left-.4)<.01,"normal tempo after one kill")
		g.hit_unit(first,1e7)
		check(not a.guarded(),"damage reduction ends on final hit")
		step(67)
		drawn+=2
		check(not a.pawns and a.summons.size()==drawn,"end of pair")
	check(a.units_down==9 and a.king.unit==a.HEART,"nine kills, no second phase switches")
	g.strike(1e7,0,true)
	step(1)
	check(g.screen=="win","hard win")
	key(KEY_ENTER)
	check(g.screen=="win" and g.finale==0,"skip victory effect")
	key(KEY_ENTER)
	check(g.screen=="fight" and g.phase==1 and g.court.units_down==0,"retry cleanly")
	a=g.court
	a.arrival=0.
	a.shift(g,true)
	a.switch_left=0.
	g.boss_hp=a.max_life*.19
	step(1)
	check(a.pawns.size()==2 and a.queue.size()==2,"burst damage queues whole pairs")
	for m in a.pawns: g.hit_unit(m,1e6)
	step(1)
	check(a.pawns.is_empty() and a.queue.size()==2,"double kill pauses next wave")
	step(64)
	check(a.pawns.size()==2 and a.queue.size()==1,"next pair draws together")
	g.hit_unit(a.pawns[0],1e6)
	step(75)
	check(a.pawns.size()==1 and a.queue.size()==1,"no early reinforcements")
	g.hp=0.
	g.court.arrival=0.
	step(1)
	check(g.screen=="lose","defeat")
	key(KEY_ESCAPE)
	check(g.screen=="ready" and not g.court,"return to lobby")
	g.easy_mode=true
	g.start_malice()
	g.court.arrival=0.
	check(g.boss_hp==77400.,"easy first phase hull")
	g.boss_hp*=.77
	g.court.thresholds(g)
	var easy_guard=g.court.pawns[0]
	check(easy_guard.hp==g.court.PAWN_HP[easy_guard.unit-g.court.RABBIT]*1.5,"easy pawn hull")
	g.strike(1e7,0,true)
	step(1)
	check(g.screen=="fight" and g.phase==2 and g.court.king.unit==a.HEART,"easy coronation")
	step(167)
	g.strike(1e7,0,true)
	step(1)
	check(g.screen=="win","easy two phase victory")
	g.easy_mode=false

func setup_pair(left,right):
	g.start_malice()
	var a=g.court
	a.arrival=0.
	a.shift(g,true)
	a.switch_left=0.
	g.timers.inv=400.
	a.take_turn(a.king,"tell",.1)
	a.summon(g,left)
	a.summon(g,right)
	check(a.king.mode=="wait","pair interrupts queen wind-up")
	return a

func pair_attacks():
	# Every possible pair uses its full action deck on both difficulties.
	for easy in [false,true]:
		g.easy_mode=easy
		for left in range(2,5):
			for right in range(left+1,6):
				var a=setup_pair(left,right)
				var order=[]
				var queen_casts=0
				var last_threat=-1.
				var overlap=false
				var shortest_gap=INF
				for frame in 2700:
					step(1)
					if a.king.mode=="cast" and a.king.left==a.king.span: queen_casts+=1
					var active=false
					for pawn in a.pawns:
						if pawn.mode=="wait": continue
						if pawn.unit!=a.pawn_turn: overlap=true
						if pawn.left==pawn.span:
							if pawn.mode=="tell" and last_threat>=0.:
								shortest_gap=minf(shortest_gap,a.clock-last_threat)
							if pawn.mode=="cast": order.append(pawn.unit)
						active=true
					for trap in a.traps:
						if trap.owner==a.HEART: continue
						if trap.owner!=a.pawn_turn: overlap=true
						active=true
					for s in g.shots:
						if s.get("suit",-1) not in [left,right]: continue
						if s.suit!=a.pawn_turn: overlap=true
						active=true
					if active: last_threat=a.clock
					if order.size()==7: break
				var tag=str([easy,left,right])
				check(order==[left,right,left,right,left,right,left],"strict turn order "+tag+str(order))
				check(not overlap and shortest_gap>=a.HANDOFF_GAP-.02,"separate wind-ups, traps and volleys "+tag)
				check(queen_casts>0 and queen_casts<=3,"queen still attacks at slower pace "+tag)
	g.easy_mode=false
	# A stun delays the lead, and the waiting pawn cannot steal its turn.
	var a=setup_pair(g.Court.RABBIT,g.Court.CAT)
	var lead=a.pawns[0]
	var reserve=a.pawns[1]
	lead.combo=[0]
	lead.stun=1.3
	step(100)
	check(lead.mode=="wait" and reserve.mode=="wait","stun respected by both")
	step(165)
	check(a.passing and a.traps and reserve.mode=="wait","late clock still owns turn")
	g.hit_unit(lead,1e6)
	step(1)
	check(a.pawn_turn==-1 and not a.passing and not a.traps and not g.shots.any(func(s):return s.has("guard_owner")),"death retires delayed effects")
	step(36)
	check(reserve.mode=="tell","survivor takes over")
	a=setup_pair(g.Court.CAT,g.Court.HARE)
	step(74)
	g.hit_unit(a.pawns[1],1e6)
	step(35)
	check(a.pawns[0].mode=="cast" and a.pawn_turn==-1,"losing reserve preserves current attack")
	a=setup_pair(g.Court.CAT,g.Court.HARE)
	a.arc(g,a.CAT,g.boss,Vector2.LEFT,3,.5,230.)
	a.arc(g,a.CAT,g.boss,Vector2.LEFT,3,.5,230.,-.54,0.,true)
	a.bullet(g,a.HEART,g.boss,Vector2.LEFT,270.)
	a.clear_volley(g,a.CAT)
	check(g.shots.size()==4 and g.shots.back().suit==a.HEART,"handoff preserves queen and same-suit sentry shots")

func water():
	g.start_lab()
	g.immortal=false
	g.infinite=false
	g.fit(3)
	g.cursor_at=Vector2(1130,411)
	g.melee=true
	g.lose_health(90,false)
	check(g.cd("surge")==2 and is_equal_approx(g.payload.attack_factor(g),2.5),"damage immediately boosts")
	g.attack(false,false)
	step(11)
	check(projectiles("breaker").size()==1,"single wave at sword contact")
	step(12)
	var forks=projectiles("ripple")
	check(forks.size()==2 and absf(forks[0].v.normalized().dot(Vector2.RIGHT))<.001 and forks[0].v==-forks[1].v,"perpendicular split")
	step(37)
	check(absf(g.payload.attack_factor(g)-1.75)<.002,"decay")
	step(61)
	check(is_equal_approx(g.payload.attack_factor(g),1.),"expires")
	g.melee=false
	g.place(Vector2(713,551))
	var m=g.mobs.front()
	g.shoot(Vector2.RIGHT,1.,false,false)
	step(15)
	var ready=m.foam_ready
	check(m.foam>g.t and is_equal_approx(ready-m.foam,g.MARK_COOLDOWN-g.MARK_TIME),"extra water seal")
	g.shoot(Vector2.RIGHT,1.,true,true)
	step(16)
	check(not m.has("foam") and m.foam_ready==ready and g.payload.fields.size()==1,"charged detonation respects lockout")
	var other=g.mobs.back()
	check(other.get("foam",0)>g.t and other.get("marks",{}).has(3),"splash spreads both marks")
	var age=other.foam_ready
	step(12)
	check(g.payload.fields.front().hits.size()==2,"rotating rays hit once per enemy")
	g.fit(4)
	check(not other.has("foam") and other.foam_ready==age,"form change removes seal, preserves cooldown")

func fragments():
	for mode in 3:
		g.start_lab()
		g.fit(4)
		g.melee=mode!=2
		g.attack(mode==1,mode==1)
		step([10,25,16][mode])
		var chips=projectiles("chip")
		var n=chips.size()
		check(n>=[5,7,1][mode] and n<=[6,8,3][mode],"chip count "+str(mode)+" got "+str(n))
		for s in chips:
			check(is_same(s.skip,g.mobs.front()) and s.damage==[41.,63.,15.][mode],"fragments ignore source victim")
		step(65)
		check(not projectiles("chip"),"bounded shard distance")

func star():
	g.start_malice()
	g.court.arrival=0.
	g.court.king.unit=g.court.RED
	g.court.king.left=22.
	# The cannon triggers a random reinforcement. Keep this cooldown test alive for its full duration.
	g.timers.inv=15.
	g.easy_mode=false
	key(KEY_Q)
	click(g.sector_pos(0))
	check(g.roze and g.roze.links==2 and not g.menu,"support avatar")
	key(KEY_Q)
	click(g.sector_pos(5))
	check(g.kit.form==2 and g.roze.links==1 and not g.menu,"Zeke avatar")
	for i in 3:
		g.roze.mounts[2]=0.
		g.cast(3)
	step(178)
	check(g.roze.fusion>0 and not g.payload.beam,"3 second charge")
	g.energy=1150.
	var hp=g.boss_hp
	var midline=g.pos.lerp(g.boss,.65)
	g.spawn_drone(midline,midline,"fan",100,1,INF)
	var out=midline+g.pos.direction_to(g.boss).orthogonal()*181.
	g.spawn_drone(out,out,"ram",100,1,INF)
	g.pellet(g.boss,Vector2.UP,100,100,1)
	g.projectile("shot",g.pos,Vector2.RIGHT*900.,100.)
	step(3)
	check(g.roze.disabled and g.payload.beam and not g.shots,"shot and full screen cancel")
	check(g.mobs[0].hp<=0 and g.mobs[1].hp>0,"only enemies on beam erased")
	check(g.payload.power_spent>=1150 and g.energy<2 and hp-g.boss_hp>15000 and (g.cd("broken")>0 or g.stagger>1000),"energy damage and poise")
	check(g.payload.fields.size()==2,"singularities")
	# Count the actual burst before collisions with the newly switching queen.
	step(50)
	check(not projectiles("umbra") and g.payload.fields.size()==1,"singularity persists until collapse")
	g.payload.tick(g,.10)
	check(projectiles("umbra").size()==19 and not g.payload.fields,"delayed starburst")
	step(6)
	check(g.roze.disabled>9.8,"ten seconds after collapse")
	step(602)
	check(g.screen=="fight" and not g.roze.disabled,"drone recovery")

func change_during_charge():
	g.start_lab()
	g.request_support()
	g.request_support(true)
	g.place(Vector2(525,184))
	for i in 3:
		g.roze.mounts[2]=0.
		g.cast(3)
	step(112)
	g.kit.unlock()
	g.change_form(4)
	check(not g.roze and g.support.fusion>0,"automatic cannon independent of switching")
	# The lab resets every injured dummy after each simulation tick.
	g.mobs.back().hp=g.DUMMY_HP+2000.
	step(69)
	check(g.payload.beam and g.payload.beam.axis.y<-.8,"retarget highest current HP at discharge")
	g.shots.clear()
	g.fit(3)
	g.payload.wet(g,g.mobs.front())
	g.emergency_eject()
	check(not g.mobs.front().has("foam") and g.mobs.front().foam_ready>g.t,"ejection cleans up auxiliary marks")

func attacks():
	g.start_malice()
	g.court.arrival=0.
	var a=g.court
	g.timers.inv=400.
	for id in 7:
		if id>1 and id!=6: a.summon(g,id)
		if id==6:
			a.shift(g,true)
			a.switch_left=0.
		var who=a.pawns[0] if a.pawns else a.king
		who.unit=id
		var seen=[]
		for frame in 1020:
			step(1)
			if who.mode=="cast" and who.move not in seen: seen.append(who.move)
		check(seen.size()==a.SKILLS[id].size(),"complete action deck "+str(id))
		if a.pawns:
			g.hit_unit(a.pawns[0],1e6)
			step(1)
		check(g.shots.size()<200 and a.traps.size()<40,"bounded projectiles")

func run():
	seed(1482)
	g.free()
	g=CourtPilot.new()
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	g.easy_mode=false
	g.roze_selected=true
	await keyboard_gate()
	gate()
	immunity()
	change_by_damage()
	court_chain()
	water()
	fragments()
	star()
	change_during_charge()
	attacks()
	pair_attacks()
	g.free()
	print("MALICE ",checks," failures ",failures)
	quit(int(failures>0))
