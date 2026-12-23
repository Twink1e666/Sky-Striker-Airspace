extends "res://tests/campaign.gd"
# Endurance check using movement, guard, dodge, the unarmored sword and its projectiles.
func threat():
	if imminent(): return true
	for h in g.hazards:
		if h.wait>.11 or h.kind=="aid": continue
		var p=h.from if h.kind=="seed" else Geometry2D.get_closest_point_to_segment(g.pos,h.from,h.to)
		if p.distance_to(g.pos)<=h.r+24: return true
	for a in [g.pilot,g.partner]:
		if not a: continue
		if a.state=="rush": return true
		if a.state=="wind" and a.left<.1 and a.move in ["刺突","追刃","合击","逆袈裟","断空","断月","回锋","贯星"]: return true
	return false

# Move toward the selected node, not the invulnerable hull. Step out of
# telegraphed beam corridors before trying to block the remaining shots.
func siege_controls(at):
	var escape=Vector2.ZERO
	for h in g.hazards:
		if h.wait>.48 or h.hit or h.kind=="aid": continue
		var edge=h.from if h.kind=="seed" else Geometry2D.get_closest_point_to_segment(g.pos,h.from,h.to)
		if edge.distance_to(g.pos)>h.r+32.: continue
		escape+=edge.direction_to(g.pos)
	if escape.length_squared()>.01: g.stick=escape.normalized()
	# Closing distance changes the closest point of a passing round.
	var velocity=g.lunge_dir*g.LUNGE_SPEED if g.lunge>0. else g.stick*392.
	var danger=threat()
	if not danger:
		for shot in g.shots:
			if not shot.hostile: continue
			var incoming=shot.p+(shot.v-velocity)*.075
			var near=Geometry2D.get_closest_point_to_segment(g.pos,shot.p,incoming)
			if near.distance_to(g.pos)<shot.get("radius",13)+4.:
				danger=true
				break
	danger=danger and not g.cd("inv") and not g.cd("hurt")
	var exhausted=g.guard_time>.33 and g.energy>=g.dash_price()
	if danger and (not g.cd("dash_cd") or exhausted):
		g.evade(g.pos.direction_to(at) if escape==Vector2.ZERO else g.stick)
		danger=not g.cd("inv")
	if danger and not g.block: key(KEY_E)
	g.block=danger

func fly():
	g.block=false
	g.stick=Vector2.ZERO
	var seen=[]
	for frame in 14400:
		if g.screen!="fight": break
		if g.gate_time>0:
			step(1)
			continue
		for a in [g.pilot,g.partner]:
			if a and a.move and a.move not in seen: seen.append(a.move)
		var at=g.closest_enemy(g.pos)
		if g.chapter==6 and g.pilot and g.boss_targetable():
			if g.breach>0 or g.cd("broken") or g.pos.distance_to(g.boss)<380.:
				at=g.boss
		if at!=null:
			g.cursor_at=at
			g.stick=g.pos.direction_to(at) if g.pos.distance_to(at)>135 else Vector2.ZERO
			if g.chapter==6 and g.pilot: siege_controls(at)
			else: defend(threat())
			if not g.cd("attack") and not g.block: g.attack(g.can_finish(),false)
		step(1)
	print("DIRECT ",g.chapter," ",g.screen," t=",snappedf(g.t,.1)," hp=",g.hp," remaining=",g.boss_hp," moves=",seen)
	check(g.screen=="win","clear "+str(g.chapter))

func run():
	seed(83)
	fresh()
	for i in [0,4,5,6]:
		g.start_route(i,"story")
		fly()
	g.free()
	print("GAUNTLET ",checks," failures ",failures)
	quit(int(failures>0))
