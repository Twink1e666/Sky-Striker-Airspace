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
	a.switch_in=.83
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

func court_chain():
	g.start_malice()
	var a=g.court
	a.arrival=0.
	var initial=g.boss_hp
	g.strike(1000,0,true)
	var normal=initial-g.boss_hp
	for fraction in a.SUMMON:
		g.boss_hp=a.max_life*fraction
		a.thresholds(g)
		check(a.pawn and g.mobs.size()==1,"one pawn at threshold")
		initial=g.boss_hp
		g.strike(1000,0,true)
		check(absf((initial-g.boss_hp)/normal-.22)<.01,"body damage reduced")
		g.hit_unit(a.pawn,1e6)
		a.thresholds(g)
		check(not a.pawn and g.mobs.is_empty(),"pawn retired")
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
		var first=a.pawn.unit
		check(a.queue.size()==1 and a.queue[0]!=first and g.mobs.size()==1,"distinct pair, no overlap")
		check(a.pawn.hp>a.PAWN_HP[first-2],"fortified")
		g.hit_unit(a.pawn,1e7)
		step(1)
		check(not a.pawn and a.queue.size()==1,"pause between paired pawns")
		step(65)
		check(a.pawn and a.pawn.unit!=first and g.mobs.size()==1,"second pawn enters")
		g.hit_unit(a.pawn,1e7)
		step(67)
		drawn+=2
		check(not a.pawn and a.summons.size()==drawn,"end of pair")
	check(a.units_down==9 and a.king.unit==a.HEART,"nine kills, no second phase switches")
	g.strike(1e7,0,true)
	step(1)
	check(g.screen=="win","hard win")
	key(KEY_ENTER)
	check(g.screen=="win" and g.finale==0,"skip victory effect")
	key(KEY_ENTER)
	check(g.screen=="fight" and g.phase==1 and g.court.units_down==0,"retry cleanly")
	g.hp=0.
	g.court.arrival=0.
	step(1)
	check(g.screen=="lose","defeat")
	key(KEY_ESCAPE)
	check(g.screen=="ready" and not g.court,"return to lobby")
	g.easy_mode=true
	g.start_malice()
	g.court.arrival=0.
	g.strike(1e7,0,true)
	step(1)
	check(g.screen=="win" and g.phase==1,"easy ends directly")
	g.easy_mode=false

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
	g.easy_mode=false
	key(KEY_Q)
	click(g.SUPPORT_TILE.get_center())
	check(g.roze and g.roze.links==2 and not g.menu,"support avatar")
	key(KEY_Q)
	click(g.ZEKE_TILE.get_center())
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
	step(56)
	check(projectiles("umbra").size()>=15 and not g.payload.fields,"delayed starburst")
	check(g.roze.disabled>9.8,"ten seconds after collapse")
	step(602)
	check(not g.roze.disabled,"drone recovery")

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
		var who=a.pawn if a.pawn else a.king
		who.unit=id
		a.switch_in=120.
		var seen=[]
		for frame in 1020:
			step(1)
			if who.mode=="cast" and who.move not in seen: seen.append(who.move)
		check(seen.size()==a.SKILLS[id].size(),"complete action deck "+str(id))
		if a.pawn:
			g.hit_unit(a.pawn,1e6)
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
	court_chain()
	water()
	fragments()
	star()
	change_during_charge()
	attacks()
	g.free()
	print("MALICE ",checks," failures ",failures)
	quit(int(failures>0))
