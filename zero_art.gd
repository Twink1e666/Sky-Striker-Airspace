extends RefCounted

const POSES=preload("res://art/zero_poses.png")
const DUET=preload("res://art/zero_duet.png")
const CUTS=[Rect2(0,0,510,512),Rect2(510,0,514,512),Rect2(1024,0,512,512),
	Rect2(0,512,505,512),Rect2(505,512,475,512),Rect2(980,512,556,512)]
# Hand pivots in the same coordinates as the pose sheet.
const GRIPS={2:Vector2(1319,36),3:Vector2(325,667),5:Vector2(1389,716),4:Vector2(751,834)}
const ROOTS=[Vector2(355,190),Vector2(910,255),Vector2(1371,171),Vector2(260,704),Vector2(735,736),Vector2(1270,732)]
const DUET_SCALE=.181
const TWINS=[Rect2(0,0,674,724),Rect2(674,0,690,724),Rect2(1364,0,808,724)]
const CENTER=[Vector2(325,329),Vector2(1030,361),Vector2(1814,381)]
const HILT=[Vector2(331,24),Vector2(1284,319),Vector2(2059,512)]
const WHITE=Color("f4ffff")
const ICE=Color("63edff")
const ROSE=Color("ff355a")
const INK=Color("180e2c")

func cel(g,tex,region,pivot,where,angle,size,face,tint):
	g.draw_set_transform(where,angle,Vector2(size*face,size))
	var vertices=PackedVector2Array()
	var uv=PackedVector2Array()
	for point in [region.position,Vector2(region.end.x,region.position.y),region.end,Vector2(region.position.x,region.end.y)]:
		vertices.append(point-pivot)
		uv.append(point/tex.get_size()+Vector2(56.,0.))
	g.draw_polygon(vertices,PackedColorArray([tint]),uv,tex)
	g.reset_view()

func crystal(g,p,angle,c,size):
	g.draw_set_transform(p,angle,Vector2.ONE*size)
	g.plasma(4,Vector2.ZERO,83,45,Color(c,.62))
	g.poly([-17,0,-2,-9,14,-4,18,0,12,6,-3,9],INK)
	g.poly([-15,0,-2,-8,13,-3,16,0,12,4,-3,7],c)
	g.poly([-15,0,0,-6,13,-3,-1,1],WHITE)
	g.poly([0,1,14,0,-3,7],c.darkened(.48))
	g.ln(-6,0,12,0,WHITE,1.3)
	g.reset_view()

func combatant(g,z,now):
	var d=g.aim()
	var i=1 if g.move_dir.length()>.1 or g.cd("dash") else 0
	var turn=g.move_dir.y*.16*z.facing
	var charging=g.hold_time>=0.
	if z.swing>0.:
		d=z.axis
		i=z.pose
		var u=1.-z.swing/z.duration
		turn=z.facing*(.46-u*.79)*(-1. if i==4 else 1.)
	elif charging or g.guarding: i=2
	var cleave=z.combo.get("weight",false) or z.blade>0.
	var progress=0.
	if cleave:
		progress=1.-z.combo.left/z.duration if z.combo else 2.-z.blade/z.blade_span
		i=2 if progress<.67 else (3 if progress<.91 else (5 if progress<1.14 else 4))
		turn=(.22*progress-.11)*z.facing
	var angle=clampf(atan2(d.y,absf(d.x)),-1.,1.)*z.facing
	var origin=g.pos+Vector2(0,3.*sin(now*6.3))
	var span=1.-z.swing/z.duration
	if i>=3: origin+=d*13.*sin(PI*span)
	var tilt=turn+angle*(.79 if i>=3 else .34)
	for side in [-1,1]:
		var p=z.gem_origin(g,side)
		var c=ROSE if side<0 else ICE
		if charging:
			var fill=minf(g.hold_time/.55,1.)
			g.plasma(4,p,63+fill*82,54+fill*42,c)
			g.ring(p,22.,Color(c,.93),2.,now*3.,now*3.+fill*TAU)
		else:
			g.draw_line(p,origin,Color(c,.32),1.5,true)
		crystal(g,p,angle+side*(.15+sin(now*4.)*.15),c,.76)
	if g.cd("dash") or i>=3:
		for j in [2,1]:
			cel(g,POSES,CUTS[i],ROOTS[i],origin-d*j*12.,tilt+j*.11*z.facing,.254,z.facing,Color(ROSE if j==2 else ICE,.22))
	cel(g,POSES,CUTS[i],ROOTS[i],origin,tilt,.254,z.facing,Color(WHITE,.55 if g.cd("hurt") and sin(now*36.)>0 else 1.))
	if cleave:
		var sweep=(-2.82+2.82*smoothstep(.32,1.,progress)+1.13*smoothstep(1.,1.7,progress))*z.facing
		var blade_dir=z.axis.rotated(sweep)
		var strength=smoothstep(0.,.48,progress)*(1.-smoothstep(1.48,2.,progress))
		var grip=origin+((GRIPS[i]-ROOTS[i])*Vector2(z.facing,1.)*.254).rotated(tilt)
		g.draw_set_transform(grip,blade_dir.angle(),Vector2(strength,strength))
		g.plasma(4,Vector2(144,0),523,146,Color(ROSE,.67))
		g.poly([0,0,22,-12,249,-12,303,-7,250,12,23,13],INK)
		g.poly([1,0,31,-9,292,-7,246,8,27,10],ROSE)
		g.poly([3,0,30,-6,292,-7,71,4],WHITE)
		g.ln(29,8,247,6,ICE,2.)
		g.ln(32,-20,24,22,ICE,4.)
		g.plasma(4,Vector2(26,0),94,68,WHITE)
		for j in 5:
			var k=fposmod(now*2.4+j*.2,1.)
			var x=25.+k*208.
			var y=(13.+7.*sin(PI*k))*(1. if j%2 else -1.)
			g.ln(x,y,x+32.,y,Color(ICE,sin(PI*k)),1.6)
		g.reset_view()
	if g.guarding:
		g.draw_arc(g.pos,68,d.angle()-1.18,d.angle()+1.18,32,ICE,3,true)
		g.draw_arc(g.pos,73,d.angle()-.85,d.angle()+.85,32,WHITE,1,true)
	if charging:
		g.ring(g.pos,69.,Color(WHITE,.67),2.,-PI*.5,-PI*.5+TAU*minf(1.,g.hold_time/.55))
	if g.cd("swap_fx"):
		var f=g.cd("swap_fx")*2.
		for j in 6: crystal(g,g.pos+Vector2.from_angle(j*TAU/6.+f)*180.*f,f+j,ICE if j%2 else ROSE,f*.96)

func scythe(g,p,d,r,progress,c,sign_dir):
	var a=1.-progress
	g.draw_set_transform(p,d.angle(),Vector2(1,sign_dir))
	for j in 16:
		var u=j/16.
		var span=1.12*(1.-u)
		g.draw_arc(Vector2.ZERO,r*(1.-.24*u),-span,span,28,Color(c,a*(.64 if not j else .19)),maxf(2.,r*.017),true)
	g.draw_arc(Vector2.ZERO,r,-1.11,1.11,40,Color(WHITE,a),2.,true)
	g.draw_arc(Vector2.ZERO,r*.9,-.98,.98,40,Color(ROSE,a*.86),2.,true)
	g.reset_view()

func trace(g,x):
	var a=x.left/x.span
	var u=1.-a
	match x.kind:
		"arc":
			scythe(g,x.p,x.q.rotated((u-.5)*1.3*signf(x.r)),absf(x.r)*(.72+.28*sin(PI*u)),u,x.c,signf(x.r))
		"echo":
			var head=x.p.lerp(x.q,minf(1.,u*3.3))
			var tail=x.p.lerp(x.q,u*u)
			g.draw_line(tail,head,Color(INK,a),10.*a,true)
			g.draw_line(tail,head,Color(x.c,a),7.*a,true)
			g.draw_line(tail,head,Color(WHITE,a),3.*a,true)
		"flare":
			var r=x.r*(1.-pow(a,3.))
			g.plasma(4,x.p,x.r*3.4,x.r*1.34,Color(x.c,a))
			g.ring(x.p,r,Color(x.c,a*.76),1.+3.*a)
			for j in 12:
				var d=Vector2.from_angle(x.seed+j*2.4)
				g.draw_line(x.p+d*r*.48,x.p+d*r*(.7+j%4*.13),Color(WHITE if j%2 else x.c,a),a*3.,true)
		"bolt":
			var points=PackedVector2Array([x.p])
			var normal=x.p.direction_to(x.q).orthogonal()
			for j in range(1,14):
				var k=j/14.
				points.append(x.p.lerp(x.q,k)+normal*sin(PI*k)*sin(x.seed+j*14.+floor(u*8.)*3.4)*24.)
			points.append(x.q)
			for j in 4:
				g.draw_polyline(points,Color([INK,ROSE,ICE,WHITE][j],a),x.r*[1.7,1.3,.73,.33][j],true)

func cross_zero(g,z):
	var time=z.DURATION-z.ultimate
	var arrive=smoothstep(.0,.38,time)
	var fade=1.-smoothstep(1.46,z.DURATION,time)
	var a=arrive*fade
	var step=smoothstep(z.SWEEP_START,z.SWEEP_END,time)
	var i=0 if step<.24 else (1 if step<.6 else 2)
	var side=z.facing
	var dir=z.axis.rotated(z.sweep_angle(time))
	var hand=HILT[i]-CENTER[i]
	var origin=g.pos+Vector2(0,-12.*a)
	var tip=origin+dir*hand.length()*DUET_SCALE
	var angle=dir.angle()-Vector2(hand.x*side,hand.y).angle()
	g.ring(origin,66.+10.*a,Color(ICE,a),2.)
	for j in 12:
		var theta=j*TAU/12.+time*.78
		var c=ROSE if j%2 else ICE
		var p=origin+Vector2.from_angle(theta)*88.
		g.draw_arc(origin,88.,theta,theta+.37,14,Color(c,a*.72),2,true)
		crystal(g,p,theta,c,a*.42)
	if a<1.: cel(g,POSES,CUTS[2],ROOTS[2],origin,0.,.252,side,Color(ICE,1.-a))
	var reach=1820.*smoothstep(.15,.55,time)*fade
	if reach>4.:
		var foot=minf(1.,reach/125.)
		for j in range(1,25):
			var v=j/25.
			var trail=z.axis.rotated(z.sweep_angle(time-v*.24))
			g.draw_line(origin+trail*66.,origin+trail*reach,Color(ROSE if j>17 else ICE,(1.-v)*.085*a),19.+v*45.,true)
		g.draw_set_transform(tip,dir.angle())
		g.plasma(4,Vector2(0,0),196,123,Color(WHITE,a))
		g.plasma(3,Vector2(reach*.5,0),reach,242,Color(ICE,a))
		for j in 3:
			var w=[53.,34.,19.][j]*a
			g.poly([-4,0,38*foot,-w*.67,reach*.72,-w,reach,0,reach*.72,w,38*foot,w*.67],Color([ICE,Color("b8f8ff"),WHITE][j],a))
		g.ln(26,25,reach,41,Color(ROSE,a),4)
		g.ln(26,-26,reach,-42,Color(WHITE,a),2)
		# A faceted guard keeps both hands readable against the white core.
		for h in [-1,1]:
			g.draw_set_transform(tip,dir.angle(),Vector2(1,h))
			g.poly([0,0,7,-14,44,-40,84,-48,46,-14,32,0],Color(INK,a))
			g.poly([4,0,10,-13,46,-37,78,-45,45,-17,28,0],Color(ICE if h<0 else ROSE,a))
			g.poly([4,0,12,-13,78,-45,33,-15],Color(WHITE,a))
			g.poly([20*foot,-1,45*foot,-14,reach*.42,-3,reach*.6,0],Color(ICE if h<0 else ROSE,a*.5))
			g.ln(11,-11,53,-26,Color(WHITE,a),1.8)
		g.reset_view()
	cel(g,DUET,TWINS[i],CENTER[i],origin,angle,DUET_SCALE,side,Color(WHITE,a))

func paint(g,z,now):
	for s in z.bolts:
		if s.age<0: continue
		if s.gem:
			for j in range(1,s.trail.size()):
				var f=j/float(s.trail.size())
				g.draw_line(s.trail[j-1],s.trail[j],Color(s.c,f),f*6.,true)
			crystal(g,s.p,s.v.angle(),s.c,.71)
		else:
			scythe(g,s.p-s.v.normalized()*s.r,s.v.normalized(),s.r,0.,s.c,1.)
	for x in z.traces: trace(g,x)
	if not z.active: return
	if z.ultimate>0.: cross_zero(g,z)
	else: combatant(g,z,now)
