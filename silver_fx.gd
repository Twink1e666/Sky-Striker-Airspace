extends "res://silver.gd"

const SILVER_INK=Color("100e2d")
const SILVER_EDGE=Color("fff9dc")
var silver_rig=preload("res://silver_rig.gd").new()

func draw_silver_shot(s):
	var p=s.p
	var c=s.hue
	var v=s.v.normalized()
	var k=s.silver
	var r=s.radius
	var rot=s.v.angle()
	draw_line(p,p-v*(r*2.35),Color(c,.39),r*.86)
	plasma(4,p,5.*r,5.*r,Color(c,.72))
	if k=="bird":
		rot=.12*sin(s.age*17.)
		if s.age<.39:
			var spring=PackedVector2Array()
			var near=s.spring+v*15.
			var tip=near.lerp(p-v*12.,1.-smoothstep(.205,.39,s.age))
			for i in 15:
				var bend=0. if i in [0,14] else 8.*(1. if i%2 else -1.)
				spring.append(near.lerp(tip,i/14.)+v.orthogonal()*bend)
			draw_polyline(spring,SILVER_INK,4.,true)
			draw_polyline(spring,Color(ICE,1.-smoothstep(.26,.39,s.age)),1.9,true)
	if k in ["axe","candy","star","cup"]: rot=s.age*(10. if k=="axe" else 4.)
	draw_set_transform(p,rot)
	var o=Vector2.ZERO
	match k:
		"bird":
			var flap=sin(s.age*25.)*11.
			for d in [-1,1]:
				poly([9*d,0,23*d,-14+flap,33*d,-6+flap,26*d,0+flap,23*d,10+flap,15*d,5+flap,9*d,8],SILVER_INK)
				ln(10*d,0,23*d,-14+flap,c,2.)
			disc(o,17.,SILVER_INK)
			ring(o,17.,c,2.)
			for d in [-1,1]:
				poly([d*16,-19,d*14,-5,d*6,-12],SILVER_INK)
				disc(Vector2(d*7,0),5.8,WHITE)
				disc(Vector2(d*6,-1),3.,Color("87206c"))
			poly([-3,5,3,5,0,10],GOLD)
		"axe":
			ln(-31,0,24,0,SILVER_INK,7.)
			ln(-30,0,22,0,GOLD,3.)
			for d in [-1,1]:
				poly([-1,0,-10,16*d,-19,23*d,5,29*d,27,20*d,18,12*d,14,0],SILVER_INK)
				poly([1,0,-6,15*d,-13,21*d,6,26*d,23,19*d,13,9*d,11,0],c)
				poly([-13,21*d,6,26*d,23,19*d,8,20*d],WHITE)
			disc(Vector2(6,0),7.,WHITE)
			ring(o,32.,Color(c,.82),2.,.24,3.6)
		"plate":
			draw_set_transform(p,rot+sin(s.age*8.)*.35,Vector2(1.,.54))
			disc(o,21.,SILVER_INK)
			disc(o,18.,WHITE)
			disc(o,14.,Color("7487ac"))
			ring(o,12.,c,3.)
			ln(-8,-5,6,-8,WHITE,2.)
		"cup":
			ring(Vector2(-9,-3),6.,WHITE,3.)
			disc(o,12.,SILVER_INK)
			poly([-11,-8,11,-8,8,5,4,8,-5,8,-8,5],WHITE)
			ln(-10,-5,10,-5,c,3.)
			ln(-12,10,12,10,WHITE,2.)
		"key":
			ln(-11,0,15,0,SILVER_INK,9.)
			ln(-11,0,15,0,c,5.)
			ln(13,0,13,9,SILVER_EDGE,4.)
			ln(7,0,7,6,c,3.)
			disc(Vector2(-9,0),9.,SILVER_INK)
			ring(Vector2(-9,0),6.,WHITE,3.)
			disc(Vector2(-9,0),3.,c)
		"wisp":
			var flame=sin(s.age*31.)*6.
			for j in 4:
				var point=Vector2(-11-j*8.,flame*sin(s.age*16.+j))
				disc(point,8.-j*1.7,Color(c,.64-j*.13))
			poly([-27,flame,-17,-7,-21,-10,-3,-7,7,0,-4,9,-18,10,-13,3],c)
			disc(o,12.,SILVER_INK)
			disc(o,10.,c)
			disc(Vector2(3,0),7.,GOLD)
			disc(Vector2(4,0),4.5,WHITE)
		"candy":
			for d in [-1,1]: poly([9*d,0,20*d,-9,20*d,9],c)
			disc(o,14.,SILVER_INK)
			disc(o,12.,c)
			ring(o,8.,WHITE,3.,0,5.)
			disc(o,4.,WHITE)
		"sword","feather":
			poly([-16,0,-5,-9,23,0,-5,9],SILVER_INK)
			poly([-13,0,-4,-6,21,0,-4,6],c)
			poly([-9,0,-4,-5,19,0],WHITE)
			if k=="sword":
				ln(-8,-11,-8,11,c,3.)
				ln(-8,0,-17,0,WHITE,3.)
			else: ln(-13,0,-18,6,SILVER_EDGE,3.)
		_:
			disc(o,r+1.,SILVER_INK)
			disc(o,r-1.,c)
			if k=="petal":
				poly([-16,0,-6,-10,7,-8,13,0,7,8,-4,10],c)
				ln(-8,2,6,-2,WHITE,3.)
			else:
				poly([-15,0,-4,-4,0,-15,4,-4,15,0,4,4,0,15,-4,4],WHITE)
				disc(o,3.,c)
	reset_view()

func silver_lane(p,q,r,c,u,live):
	var d=p.direction_to(q)
	if d==Vector2.ZERO: return
	var n=d.orthogonal()*r
	if live:
		draw_line(p,q,Color(c,.67),r*2.)
		draw_line(p,q,Color(WHITE,.36+.59*u),r*(.28+u))
		draw_line(p,q,WHITE,2.)
	else:
		draw_line(p,q,Color("ff4575",.09+u*.12),r*2.)
		draw_line(p,q,Color(c,.54),1.7)
		for side in [-1.,1.]:
			draw_line(p+n*side,q+n*side,Color(c,.55+u*.4),2.)
		for i in range(0,int(p.distance_to(q)),97):
			var at=p+d*minf(p.distance_to(q),i+fposmod(u*173.,97.))
			draw_line(at-d*14.+n*.41,at,Color(SILVER_EDGE,.84),2.)
			draw_line(at-d*14.-n*.41,at,Color(SILVER_EDGE,.84),2.)

func silver_furn_fx(m):
	if m.stun or m.ally: return
	var p=m.p
	var c=Castle.TINT[m.furn]
	var u=1.-m.left/m.span
	if m.furn==Castle.LAMP and m.state in ["hang","rise","watch","drop"]:
		for j in [-1,1]:
			var tip=p+Vector2(j*24.,-17.)
			var tongue=Vector2(6.*sin(m.age*17.+j),-27.)
			if m.state=="drop": tongue.y-=u*56.
			tracer(tip+tongue,tip,29.,Color(c,.87))
			disc(tip,2.8,GOLD)
	elif m.furn==Castle.CLOCK and m.state in ["prime","fire"]:
		var alpha=u if m.state=="prime" else 1.-u
		var angle=floor(m.age*7.)*PI/6.
		for j in 12:
			var d=Vector2.from_angle(j*PI/6.)
			draw_line(p+d*52.,p+d*(65. if j%3==0 else 58.),Color(ICE,.85*alpha),2.,true)
		feather(p+Vector2.from_angle(angle)*54.,Vector2.from_angle(angle),33,5.,Color(GOLD,alpha))
	elif m.furn==Castle.STOVE and m.state in ["fire","prime"]:
		for j in 8:
			var f=fposmod(j*.642+m.age*1.82,1.)
			var at=p+Vector2(25*sin(1.86*j+f),-29.-64.*f)
			feather(at,Vector2.UP,13.,2.,Color(GOLD,1.-f))
	if m.state in ["hang","drop"]:
		var q=Vector2(p.x,742.)
		if p.distance_to(q)>1.: silver_lane(p,q,38.,RED,u,false)
		if m.state=="hang": ring(p,53.,RED,3.,-PI*.5,TAU*u-PI*.5)
		else: draw_line(p-Vector2(0,96),p,Color(c,.4),39.)
	elif m.state=="prime":
		ring(p,50.,c,3.,-PI*.5,TAU*u-PI*.5)
		if m.furn==Castle.STOVE:
			silver_lane(p,p+m.axis*630.,26.,c,u,false)
			for i in 12:
				var t0=fposmod(u*1.9+.0833*i,1.)
				var ember=p+m.axis*28.+Vector2.from_angle(i*2.4)*(1.-t0)*68.
				disc(ember,1.+2.6*t0,Color(GOLD,t0))
			plasma(4,p+m.axis*23.,146.*u,133.*u,Color(c,u))
		elif m.furn==Castle.CLOCK:
			draw_dashed_line(p,p+m.axis*520.,Color(c,.7),2.,13.)
			silver_rig.shard(self,p+m.axis*67.,m.axis.angle(),14.,c)
		else:
			for j in [-1,0,1]:
				var q=p+m.axis.rotated(j*.87)*(81.-u*31.)
				plasma(4,q,45.,45.,c)
				disc(q,4.+u*3.,c)
				disc(q,2.+u*2.,WHITE)
	elif m.state=="fire" and m.furn==Castle.STOVE:
		var reach=castle.flame_length(m)
		if reach<2.: return
		var n=m.axis.orthogonal()
		draw_set_transform(p,m.axis.angle())
		plasma(33,Vector2(reach*.52,0.),reach*1.04,112.,WHITE)
		reset_view()
		for j in 23:
			var f=fposmod(j*.32+m.age*1.36,1.)
			var tip=p+m.axis*reach*f+n*sin(j*33.+m.age*4.)*(15.+28.*f)
			draw_line(tip,tip-m.axis*(14.+j%5*6.),GOLD if j%2 else c,1.8)

func silver_device(p,c,u,theta,active):
	var core=Color(c,.5+u*.5)
	plasma(4,p,113.,111.,Color(c,.54))
	disc(p,28.,SILVER_INK)
	ring(p,26.,core,2.2)
	for j in 8:
		var a=TAU*j/8.+theta
		silver_rig.shard(self,p+Vector2.from_angle(a)*23.,a,10. if not j%2 else 6.,core)
	ring(p,15.,WHITE,1.6,-PI*.5,-PI*.5+u*TAU)
	disc(p,4.+u*6.,WHITE if active else core)
	if active: ring(p,60.-u*39.,Color(c,u),2.)

func silver_seal(w,u):
	var p=w.p
	var r=w.r
	var c=w.c
	var clock=w.kind=="watch"
	if not w.fired:
		disc(p,r,Color(RED,.1+.16*u) if not clock else Color(c,.15))
		ring(p,r,SILVER_INK,5.)
		ring(p,r,c,2.3)
		ring(p,r*.92,Color(WHITE,.78),2.4,-PI*.5,TAU*u-PI*.5)
		var inner=r*(1.-u)
		if inner>2.: ring(p,inner,Color(c,.68),2.)
		for j in 12:
			var theta=TAU*j/12.
			var d=Vector2.from_angle(theta)
			silver_rig.shard(self,p+d*r*.93,theta,14. if not j%3 else 7.,c)
			if not clock and not j%2:
				draw_line(p+d*r*.76,p+Vector2.from_angle(theta+2.094)*r*.76,Color(c,.4),1.3)
		if clock:
			draw_line(p,p+Vector2.from_angle(u*TAU-PI*.5)*r*.8,WHITE,4.)
			draw_line(p,p+Vector2.from_angle(u*.78-2.35)*r*.5,c,6.)
		else:
			disc(p-Vector2(0,6),8.,c)
			poly([p.x-4,p.y-5,p.x+4,p.y-5,p.x+8,p.y+13,p.x-8,p.y+13],c)
	else:
		plasma(4,p,r*2.92,r*2.92,Color(c,u))
		if u>.41 and not clock: disc(p,r,Color(c,u*.4))
		ring(p,r,Color(WHITE,u),u*6.)
		ring(p,r*(1.34-.34*u),Color(c,u),2.)
		for j in 12:
			var d=Vector2.from_angle(j*TAU/12.)
			silver_rig.shard(self,p+d*r*(1.6-u),d.angle(),21.*u,Color(WHITE,u))

func silver_clock(w,u):
	var c=w.c
	var p=w.p
	var phase=1.-u if w.fired else 0.
	var axis=castle.hand_axis(w,phase)
	var dir=signf(w.sweep)
	var alpha=.82 if w.fired else .47
	ring(p,w.reach,Color(c,.25),1.6)
	for j in 24:
		var d=Vector2.from_angle(j*TAU/24.)
		draw_line(p+d*(w.reach-(19. if j%3==0 else 8.)),p+d*w.reach,Color(c,alpha),2.)
	for sign_dir in [-1.,1.]:
		var v=axis*sign_dir
		var end=p+v*w.reach
		var origin=p+v*62.
		if w.fired:
			draw_line(origin,end,Color(c,.32),w.r*2.)
			draw_line(origin,end,SILVER_INK,7.)
			draw_line(origin,end,c,4.)
			draw_line(origin,end,WHITE,1.8)
		else:
			draw_dashed_line(origin,end,Color(c,.94),3.,11.)
		for j in 3:
			var a=v.angle()+dir*(.17+j*.17)
			var at=p+Vector2.from_angle(a)*w.reach*.73
			var tangent=Vector2.from_angle(a+dir*PI*.5)
			draw_line(at-tangent*11.+tangent.orthogonal()*7.,at,Color(c,.82),2.6)
			draw_line(at-tangent*11.-tangent.orthogonal()*7.,at,Color(c,.82),2.6)
		silver_rig.shard(self,end,v.angle(),21.,c)
	ring(p,61.,Color(MINT,.7),2.)
	silver_device(p,c,u,axis.angle(),w.fired)

func silver_pendulum(w,u):
	var tip=w.q
	var c=w.c
	var path=PackedVector2Array()
	for i in 43: path.append(castle.pendulum_point(w,i/42.))
	draw_polyline(path,Color(c,.075),w.r*2.,true)
	draw_polyline(path,Color(c,.48),2.,true)
	for j in range(7,38,5):
		var a=path[j].angle_to_point(path[j+1])
		silver_rig.shard(self,path[j],a,11.,Color(c,.8))
	draw_line(w.p,tip,SILVER_INK,7.)
	draw_line(w.p,tip,c,1.7)
	for i in range(1,int(w.reach/21.)):
		ring(w.p.lerp(tip,i*21./w.reach),6.,SILVER_EDGE,1.6)
	silver_device(w.p,c,u,w.p.angle_to_point(tip),w.fired)
	var rot=castle.age*2.4
	disc(tip,39.,SILVER_INK)
	for j in 12:
		var a=rot+j*TAU/12.
		var d=Vector2.from_angle(a)
		silver_rig.shard(self,tip+d*39.,a,19.,c)
	ring(tip,34.,c,3.)
	ring(tip,26.,SILVER_EDGE,1.8)
	ring(tip,20.,c,3.,-PI/2,TAU*u-PI/2)
	disc(tip,12.,WHITE if w.fired else RED)
	plasma(4,tip,143.,143.,Color(c,.53))

func silver_hazard(w):
	var p=w.p
	var q=w.q
	var c=w.c
	var u=clampf(w.left/w.life if w.fired else 1.-w.wait/w.delay,.001,1.)
	match w.kind:
		"seal","watch":
			silver_seal(w,u)
		"cut","path":
			if w.kind=="path" and w.fired:
				draw_line(p,q,Color(c,.25*u),w.r*2.)
				return
			silver_lane(p,q,w.r,c,u,w.fired)
			if not w.fired and p.y==70.: silver_rig.shard(self,p+Vector2(0,22.),1.57,27.,c)
		"pendulum": silver_pendulum(w,u)
		"dial": silver_clock(w,u)
		"shutter":
			var d=w.q
			var line=Color(c,.36 if not w.fired else u*.46)
			draw_line(Vector2(p.x,98),Vector2(p.x,718),line,3.)
			for at in castle.gate_ports(w):
				if not w.fired:
					draw_dashed_line(at,at+d*238.,line,1.6,10.)
					silver_rig.shard(self,at+d*31.,w.angle,16.,c)
				ring(at,13.,c,2.)
				disc(at,4.+5.*u,WHITE)
			for side in [-1,1]:
				var at=p+Vector2(0,side*65.)
				draw_line(at,at+d*178.,Color(MINT,.57),2.4)
				silver_rig.shard(self,at+d*27.,w.angle,14.,MINT)
		"salvo":
			var beat=mini(w.count,w.beats-1)
			var theta=w.angle+w.turn*beat
			silver_device(p,c,u,theta,w.fired)
			if w.count<w.beats:
				for i in w.barrels:
					var d=castle.heading(w,beat,i)
					var length=96. if w.arc>=TAU else 181.
					draw_line(p+d*34.,p+d*length,Color(c,.36 if w.fired else .62),1.6)
					silver_rig.shard(self,p+d*46.,d.angle(),11.,c)
				if w.turn:
					var from_angle=theta if w.turn>0 else theta+w.turn*(w.beats-1-beat)
					ring(p,65.,Color(c,.89),3.,from_angle,from_angle+absf(w.turn)*(w.beats-1-beat)+.08)
		"portcullis":
			ln(p.x,110,p.x,715,Color(c,.53),1.5)
			for j in 9:
				var at=Vector2(p.x,134.+68.*j)
				if absf(at.y-q.y)>78.:
					silver_device(at,c,u,.78*u,w.fired)
					if not w.fired: draw_dashed_line(at,at+Vector2.LEFT*490.,Color(c,.36),1.6,12.)
				elif not w.fired:
					silver_rig.shard(self,at,0.,18.,MINT)
					draw_line(at-Vector2(55,0),at+Vector2(24,0),Color(MINT,.62),1.6)
		"organ":
			for j in range(-2,3):
				var at=p+Vector2(j*110.,0.)
				var lift=(29.+17.*(2-abs(j)))*u
				for side in [-1,1]:
					var x=at.x+side*17
					box(x-5,at.y-lift,10,lift+43.,Color(SILVER_INK,.85))
					ln(x,at.y-lift,x,at.y+34.,Color(SILVER_EDGE,.86),2.)
					ln(x-4,at.y-lift,x+4,at.y-lift,c,4.)
				silver_device(at,c,u,PI*u,w.fired)
				if not w.fired:
					draw_dashed_line(at,at-Vector2(0,495.),Color(c,.5),2.,13.)
					silver_rig.shard(self,at-Vector2(0,52.),1.57,20.,c)
		"mirror":
			var angle=p.angle_to_point(q) if p!=q else w.angle
			var face=signf(cos(angle))
			silver_rig.pose(self,Castle.RAPIER,1,p,face,.0,.32,Color(c,.27*u))
			ring(p,48.,Color(c,u),2.,angle-PI*u,angle+PI*u)
			if not w.fired:
				for j in range(-2,3):
					var theta=angle+j*.375
					var d=Vector2.from_angle(theta)
					silver_rig.shard(self,p+d*(75.-u*25.),theta,16.,c)
					draw_line(p+d*52.,p+d*148.,Color(c,.42),1.6)
		"tea":
			plasma(4,p,94.,99.,Color(c,.68))
			if not w.fired:
				for j in [-1,0,1]:
					draw_dashed_line(p,p+p.direction_to(q).rotated(.385*j)*234.,Color(c,.59),1.6,10.)
				ring(p,33.,c,2.2,-PI*.5,TAU*u-PI*.5)
				draw_set_transform(p,.32*sin(u*TAU))
				ring(Vector2(16,-3),9.,WHITE,3.)
				poly([-18,-11,18,-11,11,10,-11,10],WHITE)
				ln(-17,-8,17,-8,c,4.)
				ln(-21,14,21,14,WHITE,3.)
				reset_view()
		"crossbow","sun":
			var fan_shot=w.kind=="crossbow"
			var theta=p.angle_to_point(q) if fan_shot else w.angle
			if fan_shot:
				draw_set_transform(p,theta)
				for side in [-1,1]:
					var tip=Vector2(29.,side*59.)
					draw_line(Vector2(-17,0),tip,SILVER_INK,8.,true)
					draw_line(Vector2(-17,0),tip,SILVER_EDGE,3.,true)
					draw_line(tip,Vector2(-21.-27.*u,0),Color(c,.85),1.8,true)
				feather(Vector2(27,0),Vector2.RIGHT,98,6,Color(SILVER_EDGE,.89))
				reset_view()
			else:
				for j in 8:
					var d=Vector2.from_angle(theta+j*TAU/8.+u*.65)
					feather(p+d*36.,d,33.,6.,Color(c,.92))
			silver_device(p,c,u,theta+PI*u,w.fired)
			if not w.fired:
				for j in (5 if fan_shot else 16):
					var a=theta+((j-2)*.3275 if fan_shot else TAU*j/16.)
					var d=Vector2.from_angle(a)
					draw_line(p+d*31.,p+d*(246. if fan_shot else 105.),Color(c,.5),1.8)
					silver_rig.shard(self,p+d*51.,a,15.,c)
				if fan_shot: ring(p,49.,SILVER_EDGE,3.,theta-.96,theta+.96)
