extends "res://tests/front.gd"

# Each form keeps its opening equip. Wind uses ranged attacks and spell cycling. An ejection counts as failure.
func play_hand():
	if g.kit.grave.size()>=12: key(KEY_B)
	elif g.supply>=100 and not g.cd("restock"): key(KEY_G)
	elif g.energy>=g.Kit.HAND_COST:
		for i in 3:
			if g.kit.hand[i]<0 or (g.kit.hand[i]==7 and g.shield): continue
			key(g.HAND_KEYS[i])
			break
	for i in 3:
		if not g.menu: break
		if g.menu in ["search","recover_card","base"] and g.choices:
			var choice=g.choices.front()
			for card in [4,8,7,9]:
				if card in g.choices:
					choice=card
					break
			g.select_item(choice)
		else: g.cancel_menu()

func attempt(form):
	g.stick=Vector2.ZERO
	g.block=false
	g.launch()
	g.enter_zeke()
	key(KEY_ENTER)
	if form: equip(form)
	if form!=1 and not g.close_combat(): key(KEY_X)
	var read_frames=0
	var direction=1
	for frame in 12600:
		if g.screen!="fight" or g.revived: break
		if g.capture:
			if frame%15==0: key(KEY_SPACE)
			step(1)
			continue
		if g.counter_form()==form: read_frames+=1
		g.cursor_at=g.boss
		var gap=g.pos.distance_to(g.boss)
		g.stick=g.pos.direction_to(g.boss) if gap>139 else Vector2.ZERO
		if form in [0,1] and frame%43==0: play_hand()
		if form==1:
			if g.pos.y<178: direction=1
			if g.pos.y>666: direction=-1
			g.stick=Vector2(signf(g.boss.x-g.pos.x)*signf(gap-415),direction).normalized()
		if g.special in ["hook","claw","line","slice"]:
			g.stick=g.z_axis.orthogonal()
			if (g.pos+g.stick*142).clamp(Vector2(43,125),Vector2(1389,709))!=g.pos+g.stick*142:
				g.stick=-g.stick
		var slash=g.z_slash>0 and g.z_slash<.1 and gap<248
		var beam=g.cd("windup") and g.cd("windup")<.1
		var threat=slash or beam or imminent() or g.special=="slice"
		if form==1:
			# Avoid sweeping into the active laser or a pellet while strafing.
			if g.cd("beam") and not g.beam_hit: threat=true
			for shot in g.shots:
				if not shot.hostile: continue
				var relative=shot.v-g.stick*480.
				var near=Geometry2D.get_closest_point_to_segment(g.pos,shot.p,shot.p+relative*.1)
				if near.distance_to(g.pos)<shot.get("radius",34 if shot.kind=="crescent" else 12):
					threat=true
					break
		if form==1 and threat and not g.cd("inv") and not g.cd("hurt") and g.energy>=g.dash_price():
			# Stay at missile range. Use paid dodges along the pilot's escape path.
			g.evade(g.stick)
		defend(threat)
		if frame%30==0 and form and g.energy>=g.Kit.MOUNT_COST and not g.kit.mount_cd[form]: key(KEY_4)
		if not g.cd("attack") and not g.block: g.attack((g.chain=="" or g.chain=="RL") if form==1 else g.can_finish(),false)
		step(1)
	print("End: ",g.Kit.FORMS[form]," ",g.screen," ejection=",g.revived," hp=",g.hp," remaining=",roundi(g.boss_hp)," time=",roundi(g.t)," counter=",roundi(read_frames/60.))
	check(read_frames>60,"sustained counter for "+g.Kit.FORMS[form])
	return g.screen=="win" and not g.revived and g.kit.form==form

func run():
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.audio.muted=true
	g.show_intros=false
	g.fixed_opening=false
	var wins=0
	for f in 5:
		seed(707)
		if attempt(f): wins+=1
	check(wins==5,"single-form victory without emergency ejection")
	print("SOLO: ",wins,"/5 wins. failures: ",failures)
	g.free()
	quit(int(failures>0))
