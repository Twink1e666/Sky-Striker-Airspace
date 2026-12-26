extends "res://tests/front.gd"

func fresh(armored=false):
	g.block=false
	g.stick=Vector2.ZERO
	g.launch_azalea()
	if armored:
		g.az_transform()
		g.az_set("rest",.5)
	g.pos=Vector2(460,391)
	g.boss=Vector2(892,391)
	g.energy=0.
	g.cursor_at=g.boss

func transitions():
	g.prepare()
	key(KEY_F2)
	check(g.arena==g.Arena.AZALEA and g.boss_hp==30000 and g.phase==1,"F2 starts Azalea")
	g.strike(20999,0)
	check(g.phase==1 and g.boss_hp==9001,"above 30%")
	g.hp=790.
	g.energy=530.
	g.ignite_enemy(null)
	g.pellet(g.pos,Vector2.RIGHT,40.)
	g.strike(1,0)
	check(g.phase==2 and g.boss_hp==84000 and g.old_health==84000,"at exactly 30%, refill the second bar")
	check(g.az_state=="equip" and g.boss_mark.is_empty() and not g.burns and not g.shots,"equipment purges lingering hazards")
	check(g.hp==790 and g.energy==530,"no player refill on change")
	g.strike(500000,g.BREAK_LIMIT,true)
	check(g.boss_hp==84000 and not g.cd("broken"),"no spill through the docking interval")
	key(KEY_TAB)
	var left=g.az_left
	step(60)
	check(g.screen=="pause" and left==g.az_left,"pause freezes assembly")
	key(KEY_TAB)
	step(70)
	check(g.phase==2 and g.az_state!="equip","assembly ends in real combat")
	g.strike(65000,0)
	check(g.phase==2 and g.boss_hp==19000,"second bar cannot transform again")
	g.strike(19999,0)
	step(1)
	check(g.screen=="win" and not g.epilogue,"victory only after Temperance")
	key(KEY_ENTER)
	key(KEY_ESCAPE)
	check(g.screen=="ready","exit results")
	fresh()
	g.strike(1000000,0,true)
	check(g.phase==2 and g.boss_hp==84000 and g.summary.spell==21000,"overkill cannot bypass the second phase or inflate damage")
	g.hp=0
	step(1)
	check(g.screen=="lose","player can lose")
	key(KEY_ENTER)
	check(g.phase==1 and g.boss_hp==30000 and g.hp==1500 and g.az_state=="arrival","clean retry")
	fresh()
	g.boss_hp=11000
	for f in [1,2,3,4]:
		g.kit.form=f
		g.strike(5,0)
	check(g.phase==1 and g.boss_hp>10960. and g.boss_mark.marks.size()==4,"four marks accumulate without bypassing health gate")
	g.strike(3000.,0,true)
	check(g.phase==2 and g.boss_hp==84000 and g.boss_mark.is_empty(),"transition clears marks")
	fresh()
	g.boss_hp=9010
	g.ignite_enemy(null)
	step(26)
	check(g.phase==2 and not g.burns,"burn triggers transition once")
	fresh()
	g.boss_hp=9001
	g.projectile("shot",g.boss,Vector2.RIGHT*200.,200.)
	g.pellet(g.pos,Vector2.LEFT,330.)
	g.update_shots(.016)
	check(g.phase==2 and g.hp==1500,"hostile shots queued behind the transforming hit are purged")

func attacks():
	fresh()
	g.az_warn("fan")
	step(39)
	check(not g.shots,"opening windup is safe")
	step(3)
	check(g.shots.size()==3,"opening sword waves precede the needle rounds")
	step(16)
	check(g.shots.size()==15,"melee opener includes two lighter trailing volleys")
	for armored in [false,true]:
		fresh(armored)
		var moves=[]
		for i in 20:
			var move=g.az_pick()
			moves.append(move)
			g.az_previous=move
		for item in ["fan","rush","lotus"]:
			check(item in moves,"shared move "+item)
		for item in ["chain","orbit","prism","shield","gate","echo"]:
			check((item in moves)==armored,"phase-specific move "+item)
	fresh()
	g.pos=g.boss+Vector2.LEFT*126
	g.az_warn("cut")
	step(35)
	check(g.hp==1500,"cut windup")
	step(22)
	check(g.hp==1087,"cut once")
	fresh(true)
	g.az_warn("shield")
	g.strike(1000,0,false,null,false,"gun")
	var guarded=84000-g.boss_hp
	g.pos=g.boss+Vector2.RIGHT*144
	g.strike(1000,0,false,null,false,"gun")
	check(is_equal_approx(guarded,324.8) and is_equal_approx(84000-g.boss_hp-guarded,1160.),"shield only covers the announced front")
	g.apply_stagger(g.BREAK_LIMIT)
	step(65)
	check(g.cd("broken") and g.az_state=="recover" and not g.az_paths and g.hp==1500,"break interrupts bash")
	fresh(true)
	g.az_warn("prism")
	var paths=g.az_paths.duplicate(true)
	step(60)
	check(g.hp==1500 and paths==g.az_paths,"fixed beam telegraph")
	step(20)
	check(g.hp==930,"intersecting beams only hit once")
	fresh(true)
	g.az_warn("prism")
	g.jam(false)
	step(70)
	check(not g.laser_charging() and g.hp==1500 and not g.az_paths,"jam cancels charging beam")
	for dist in [70,165,320]:
		fresh(true)
		g.pos=g.boss+Vector2.LEFT*dist
		g.az_warn("orbit")
		step(75)
		check(g.hp==(930 if dist==165 else 1500),"annular scythe hitbox %d"%dist)
	for hz in [30,60,120]:
		fresh(true)
		g.az_warn("chain")
		var lines=[]
		for i in 3*hz:
			if g.az_state=="wind" and lines.size()==g.az_hits:
				lines.append(g.az_aim)
				g.pos.y+=35
			g.simulate(1./hz)
		check(lines.size()==3 and lines[0].dot(lines[1])<0 and lines[1].dot(lines[2])<0,"three independently aimed passes at %d Hz"%hz)
		check(g.hp<=1500-413 and g.hp>=1500-3*413,"swept hitbox at %d Hz"%hz)
	fresh(true)
	g.az_warn("rush")
	g.pos.y+=100
	step(68)
	check(g.hp==1500,"stepping outside the announced lane evades")

func wings():
	fresh()
	step(65)
	check(g.az_inbound.size()==2 and g.mobs.is_empty(),"first two escorts telegraphed")
	step(52)
	check(g.mobs.size()==2 and g.az_inbound.is_empty(),"first wave deployed early")
	check(g.mobs[0].p.x>720 and g.mobs[1].p.x<720,"wing enters from opposite sides")
	var escort=g.mobs[0]
	g.fire_pattern(escort)
	check(g.shots.back().emitter==escort and g.enemy_damage(g.shots.back().damage,escort)==250,"escorts retain drone damage")
	g.az_reinforce(8.)
	g.az_reinforce(1.)
	check(g.escort_count()==3,"first phase cap")
	g.mobs[2].ally=4.
	g.az_transform()
	check(g.mobs.size()==1 and g.mobs[0].ally>0 and not g.shots and not g.az_inbound,"transition removes enemy drones and rounds but keeps allies")
	g.az_reinforce(5.)
	check(not g.az_inbound,"no reinforcement while docking")
	fresh(true)
	step(90)
	check(g.az_inbound.size()==3,"second phase calls three escorts")
	g.apply_stagger(g.BREAK_LIMIT)
	step(61)
	check(g.mobs.is_empty() and g.az_inbound.size()==3,"stagger pauses incoming wave")
	step(ceili(60*(g.cd("broken")+g.az_support))+2)
	check(g.mobs.size()==3,"wave resumes after stagger")
	if g.mobs.is_empty(): return
	var supply=g.supply
	g.hit_unit(g.mobs[0],1000.)
	step(1)
	check(g.mobs.size()==2 and g.supply==supply+4,"kill gives supply once")
	g.az_reinforce(8.)
	g.az_reinforce(1.)
	check(g.escort_count()==5,"second phase cap")
	g.boss_hp=30000
	g.az_reinforce(8.)
	g.az_reinforce(1.)
	check(g.escort_count()==6,"final stretch adds one escort")
	g.az_reinforce(8.)
	check(not g.az_inbound,"no incoming signal at capacity")

func patterns():
	for armored in [false,true]:
		for melee in [false,true]:
			fresh(armored)
			g.kit.form=2
			g.melee=melee
			g.az_warn("lotus")
			g.pos=Vector2(150,400)
			g.boss=Vector2(934,400)
			step(46)
			check(not g.shots,"no early lotus")
			step(80)
			var expected=(54 if melee else 90) if armored else (24 if melee else 36)
			check(g.shots.size()==expected,"lotus strands honor combat range")
			check(g.shots.all(func(s):return s.hostile and s.kind=="orb" and not s.has("emitter")),"lotus is a cancellable boss attack")
	for hz in [30,60,120]:
		fresh(true)
		g.az_warn("echo")
		for i in hz*2: g.simulate(1./hz)
		check(g.hp==1087,"echo crossing hits once at %d Hz"%hz)
		fresh(true)
		g.az_warn("echo")
		g.pos.y+=140
		for i in hz*2: g.simulate(1./hz)
		check(g.hp==1500,"crossing does not track after telegraph")
	for late in [false,true]:
		fresh(true)
		g.kit.form=1
		if late: g.boss_hp=30000
		g.az_warn("gate")
		var row_count=4 if late else 3
		check(g.az_paths.size()==row_count,"curtain count")
		var first=g.az_paths[0][0]
		check(absf(first.x-g.pos.x)>720,"curtain uses the far edge")
		g.melee=true
		step(135)
		check(g.az_volley==row_count and g.shots.size()==row_count*16,"full staggered walls")
		for i in row_count:
			var origin=g.az_paths[i][0]
			check(absf(first.y-origin.y)==32*i,"curtain corridor shifts one lane")
			var row=g.shots.slice(i*16,(i+1)*16)
			check(row.all(func(shot):return absf(shot.p.y-origin.y)>=64),"no round inside advertised gap")

	fresh(true)
	g.az_warn("gate")
	g.boss_hp=30000.
	g.az_fire()
	check(g.az_paths.size()==3 and g.az_length==1.04,"crossing 40% during the warning preserves the announced pattern")

func followups():
	for sample in [["chain",170,"orbit"],["chain",620,"echo"],["shield",172,"cut"],["shield",427,"lotus"],["orbit",511,"prism"],["prism",119,"cut"],["rush",398,"fan"],["echo",440,"fan"],["gate",545,"echo"],["lotus",500,"rush"],["fan",265,"shield"]]:
		fresh(true)
		g.kit.form=1
		g.boss_hp=31000
		g.pos=g.boss+Vector2.LEFT*sample[1]
		g.az_warn(sample[0])
		g.az_hits=2
		check(g.az_follow() and g.az_move==sample[2] and g.az_state=="wind" and g.az_left>.4,"readable follow-up from "+sample[0])
		check(not g.az_follow(),"no endless strings")
	fresh(true)
	g.az_warn("orbit")
	g.timers.silenced=1.
	check(not g.az_follow(),"no beam while silenced")
	fresh(true)
	g.az_warn("shield")
	g.timers.snare=1.
	check(not g.az_follow(),"anchor stops branches")

# No artificial damage, forced moves, health resets or cooldown overrides.
func duel():
	g.launch_azalea()
	equip(2)
	if not g.close_combat(): key(KEY_X)
	var seen=[]
	var clock=0.
	var second_at=0.
	for frame in 15000:
		if g.screen!="fight": break
		if g.phase==2 and not second_at: second_at=clock
		if g.az_state=="wind" and not g.az_move in seen: seen.append(g.az_move)
		g.cursor_at=g.boss
		var gap=g.pos.distance_to(g.boss)
		g.stick=g.pos.direction_to(g.boss) if gap>76. else Vector2.ZERO
		var danger=(g.az_state=="wind" and g.az_left<.105) or g.az_state=="active"
		var threat=imminent() or (danger and g.az_move!="fan" and (g.az_move!="orbit" or gap>=g.AZ_INNER))
		if threat and not g.cd("inv") and not g.cd("hurt") and not g.cd("dash_cd"):
			g.evade(g.az_aim.orthogonal())
		var block=threat and not g.cd("inv") and not g.cd("hurt")
		if block and not g.block: key(KEY_E)
		g.block=block
		if not block and not g.cd("attack") and gap<288: g.attack(g.can_finish(),false)
		step(1)
		clock+=1./60.
	print("Duel ",g.screen," first ",snappedf(second_at,.1)," total ",snappedf(clock,.1)," HP ",g.hp," remaining ",g.boss_hp," moves ",seen)
	check(second_at>0. and g.screen=="win","both phases beatable via player actions")

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	seed(191)
	transitions()
	attacks()
	duel()
	wings()
	patterns()
	followups()
	print("AZALEA ",checks," failures ",failures)
	g.free()
	quit(int(failures>0))
