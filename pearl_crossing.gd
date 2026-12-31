extends RefCounted
# Local transitions on the battlefield. No cut-in, input lock or second camera.
const Tide=preload("res://pearl_tide.gd")
const LIGHT=Color("edffff")
const INDIGO=Color("2d2a8d")
const ROSE=Color("edacff")
const GLASS=Color("68f5ff")

func glint(g,p,r,c,alpha):
	if alpha<.01 or r<1.: return
	var x=Vector2.RIGHT*r
	var y=Vector2.DOWN*r*1.36
	g.draw_line(p-x,p+x,Color(c,alpha*.64),1.1,true)
	g.draw_line(p-y,p+y,Color(c,alpha*.7),1.1,true)
	g.draw_colored_polygon(PackedVector2Array([p-y*.8,p+x*.16,p+y*.8,p-x*.16]),Color(LIGHT,alpha))
	g.draw_colored_polygon(PackedVector2Array([p-x*.92,p-y*.1,p+x*.92,p+y*.1]),Color(LIGHT,alpha))

func pearl(g,p,r,c,alpha):
	if r<.8 or alpha<.01: return
	g.plasma(4,p,r*5.,r*5.,Color(c,.62*alpha))
	g.plasma(30,p,r*2.,r*2.,Color(c,alpha))

# A ribbon-tailed fish. The spine flexes towards the tail and the two
# translucent lobes trail behind it on slightly different beats.
func fry(g,p,angle,s,c,phase,alpha):
	if alpha<.025: return
	var fin=sin(phase)*4.8
	var lag=cos(phase-.65)*7.
	g.draw_set_transform(p,angle,Vector2.ONE*s)
	var notch=lerpf(fin,lag,.50)
	g.poly([-9,fin,-14,fin-3,-29,lag-10,-20,notch,-26,lag+10,-14,fin+3],Color(c,alpha*.85))
	g.poly([-14,fin-.5,-29,lag-10,-14,fin-3],Color(LIGHT,alpha*.87))
	g.poly([-6,0,-7,-8,3,-4,6,0],Color(c,alpha*.62))
	g.poly([-13,fin,-1,-5,7,-4,14,0,9,3,2,5],Color(c,alpha))
	g.poly([-13,fin,0,-4.5,8,-3.5,14,0,1,-1.1],Color(LIGHT,alpha))
	g.poly([-3,2,-11,fin+8,4,2],Color(LIGHT,alpha*.58))
	g.disc(Vector2(8,0),1.2,Color(INDIGO,alpha))
	g.reset_view()

func ascent(g,p,u,scale,c,seed_id):
	# Fine bubbles only. No bright solid outline like the damaging bubbles.
	for i in 22:
		var angle=i*2.399+seed_id
		var k=clampf((u-fmod(i*.71,.38))/.61,0.,1.)
		var alpha=sin(PI*k)
		if alpha<.025: continue
		var x=sin(angle)*(56.+k*103.)+sin(k*6.+angle)*13.
		var y=(13.+cos(angle)*59.)*(1.-.5*k)-k*(74.+i%7*19.)
		var q=p+Vector2(x,y)*scale
		if i%4==0: glint(g,q,scale*(6.+i%7)*alpha,c,alpha)
		elif i%3==1: pearl(g,q,(3.+i%5)*scale,c,alpha)
		else: g.seawater(q,(3.+i%6)*scale,c,alpha*.87)

func school(g,a,p,u,scale,c):
	var origin=a.get("source")
	var joined=origin!=null
	var count=4 if a.minor else (11 if a.id in [Tide.KALEIDO,Tide.RUL] else 8)
	for j in count:
		var z=j*2.399+a.id
		var side=-1. if j%2 else 1.
		var f=(u-.022*j-(.13 if joined else 0.))/.49
		if f<=0. or f>=1.: continue
		var start=p+Vector2(side*(188.+j*19.),113.+55.*sin(z))*scale
		if joined: start=origin+Vector2(cos(z)*47.,23.-j*5.)
		var middle=start.lerp(p,.55)+Vector2(cos(z)*132.,-174.+sin(z)*118.)*scale
		if joined and start.distance_to(p)<250.:
			middle.x+=side*146.*scale
		var q=start.bezier_interpolate(start.lerp(middle,.87),middle,p,f)
		var dir=start.bezier_derivative(start.lerp(middle,.87),middle,p,f)
		var alpha=smoothstep(0.,.14,f)*(1.-smoothstep(.69,1.,f))
		var shade=c.lerp(GLASS,.43) if j%2 else c
		fry(g,q,dir.angle(),scale*(.56+j%4*.16),shade,17.*u+z,alpha)
		if j<3:
			for k in 4:
				var tail=q-dir.normalized()*(32.+10.*k)*scale+Vector2.UP*sin(k+u*28.)*3.
				g.disc(tail,(3.4-.66*k)*scale,Color(shade,alpha*.7))

# The fan is built from separate translucent, overlapping nacre plates.
# Each has a folded ridge, a scalloped lip and a small inlaid gem.
func scallop(g,p,c,s,spread,alpha,facets):
	var root=p+Vector2.DOWN*s*55.
	var n=6 if facets else 5
	for i in range(-n,n+1):
		var f=i/float(n)
		var turn=f*spread*(1.48 if facets else 1.26)
		var length=(178.-58.*f*f+(19. if facets and i%2==0 else 0.))*s
		var w=(.035+.116*spread)*length
		var edge=length*(.72 if facets else .95)
		var color=c.lerp(ROSE,.15+.28*absf(f))
		var body=INDIGO.lerp(color,.26+.24*absf(f))
		g.draw_set_transform(root,turn)
		g.poly([0,0,-w,-length*.71,-w*.81,-edge,0,-length,w*.81,-edge,w,-length*.71],Color(body,alpha*.78))
		g.poly([0,0,-w*.81,-edge,0,-length],Color(color,alpha*.49))
		g.poly([0,-length*.26,0,-length,w*.6,-length*.7],Color(GLASS,alpha*.33))
		var points=PackedVector2Array([Vector2.ZERO,Vector2(-w,-length*.71),Vector2(-w*.81,-edge),Vector2(0,-length),Vector2(w*.81,-edge),Vector2(w,-length*.71),Vector2.ZERO])
		g.draw_polyline(points,Color(color,alpha*.91),1.4,true)
		g.draw_line(Vector2(0,-length*.43),Vector2(0,-length),Color(LIGHT,alpha),1.1,true)
		g.disc(Vector2(0,-length*.84),2.8*s,Color(LIGHT,alpha))
		g.reset_view()
		if i%2==0: glint(g,root+Vector2.UP.rotated(turn)*length,11.*s,color,alpha)


# A pair of crescent knives uncurls out of the two reflections. The red
# hunter has a single, heavier arc that cuts across the surface instead.
func moon_blades(g,p,c,s,u,alpha,red):
	var spin=smoothstep(.06,.88,u)
	for sign_x in ([1] if red else [1,-1]):
		var base=p+Vector2(sign_x*(13.+45.*spin),0.)*s
		var angle=(1.-spin)*2.46
		if red: angle+=spin*3.1
		g.draw_set_transform(base,angle,Vector2(sign_x,1.)*s)
		for i in 22:
			var f=i/22.
			var a=(f-.5)*2.94
			var b=a+2.94/22.
			var outer=Vector2(cos(a)*81.,sin(a)*124.)
			var tip=Vector2(cos(b)*81.,sin(b)*124.)
			var width=(41. if red else 24.)*sin(PI*(i+.5)/22.)
			var inset=Vector2(width,0.)
			g.draw_colored_polygon(PackedVector2Array([outer,tip,tip-inset,outer-inset]),Color(c,alpha*.68))
			g.draw_line(outer,tip,Color(LIGHT,alpha),2.,true)
			g.draw_line(outer-inset,tip-inset,Color(ROSE,alpha),1.3,true)
			if i%3==2: g.disc(outer-inset*.5,2.6,Color(LIGHT,alpha))
		g.reset_view()
		for j in [-1,1]:
			glint(g,base+Vector2(sign_x*8.,j*124.).rotated(angle)*s,16.*s,c,alpha)

# Kitkallos draws two floating silk fins around the pearl before unfurling.
func veil(g,p,s,u,alpha):
	for side in [-1,1]:
		var root=p+Vector2(side*15.,52.)*s
		var spread=smoothstep(.1,.51,u)
		var previous=root
		for j in 21:
			var k=j/20.
			var swing=3.*k+u*7.
			var dir=Vector2(side*(52.+131.*k),-119.+158.*k+24.*sin(swing))
			var q=root+dir*s*spread
			if j>0:
				var tint=INDIGO.lerp(GLASS,.48+.45*cos(1.95*j+u*4.))
				g.draw_colored_polygon(PackedVector2Array([root,previous,q]),Color(tint,alpha*.84))
				g.draw_line(previous,q,Color(GLASS,alpha),2.*s,true)
				if j%5==0: glint(g,q,9.*s,ROSE,alpha)
			previous=q

func descending_blade(g,p,c,s,u):
	var slide=smoothstep(.11,.48,u)
	var alpha=slide*(1.-smoothstep(.49,.68,u))
	if alpha<.01: return
	var point=p+Vector2.UP*(1.-slide)*160.*s
	g.draw_set_transform(point,0.,Vector2.ONE*s)
	g.poly([0,15,-15,-83,-7,-120,0,-109,7,-120,15,-83],Color("194eba",alpha))
	g.poly([0,15,-15,-83,-8,-115,0,-109],Color(GLASS,alpha))
	g.poly([0,15,0,-80,15,-83],Color(LIGHT,alpha))
	for sign_x in [-1,1]:
		g.poly([0,-96,sign_x*57,-122,sign_x*37,-93,sign_x*17,-85],Color(c,alpha))
		g.draw_line(Vector2(sign_x*57,-122),Vector2(0,-97),Color(LIGHT,alpha),2.)
	g.draw_line(Vector2(0,-100),Vector2(0,-150),Color(LIGHT,alpha),6.,true)
	g.poly([0,-123,12,-103,0,-82,-12,-103],Color(c,alpha))
	g.poly([0,-118,8,-103,0,-88,-8,-103],Color(INDIGO,alpha))
	g.reset_view()
	pearl(g,point+Vector2.UP*150.*s,7.*s,c,alpha)
	glint(g,point+Vector2.UP*103.*s,13.*s,ROSE,alpha)

func abyss(g,p,c,s,u,alpha,evolved):
	var n=8 if evolved else 4
	var growth=smoothstep(.04,.5,u)
	if growth<.012: return
	for j in n:
		var side=1. if j%2 else -1.
		var row=floori(j/2)
		var q=p+Vector2.DOWN*62.*s
		var turn=u*5.+row*1.7
		var dist=161.-row*31.
		var end=p+Vector2(side*(dist+32.*sin(turn)),32.-row*59.+26.*cos(turn))*s
		var arch=q+Vector2(26.*side,-128.+47.*cos(turn))*s
		var hook=end+Vector2(66.*side,78.*sin(turn))*s
		var path=PackedVector2Array()
		for i in 24:
			path.append(q.bezier_interpolate(arch,hook,end,i/23.*growth))
		for i in range(1,24):
			var radius=(1.-i/24.)*6.+1.8
			var prev=path[i-1]
			var tip=path[i]
			var normal=prev.direction_to(tip).orthogonal()*s*side
			g.draw_line(prev,tip,Color(c,alpha*.88),radius*s*2.5,true)
			g.draw_line(prev,tip,Color("21124c",alpha),radius*s*2.,true)
			if i%3==1: g.disc(tip+normal*radius*.53,1.7*s,Color(ROSE,alpha))
		var fwd=path[-2].direction_to(path[-1])*s
		var tip=path[-1]
		var v=fwd.orthogonal()
		g.draw_colored_polygon(PackedVector2Array([tip-fwd*5.,tip+v*7.,tip+fwd*22.,tip-v*7.]),Color(c,alpha))
		glint(g,tip+fwd*14.,9.*s,c,alpha)

# A current folds around the body on the wind-up and flows out along the
# locked vector. The tip follows the real swimmer throughout a dash.
func undertow(g,a,p,c,r,k):
	var wind=a.state=="tell"
	var fade=k if wind else 1.-k
	var d=a.axis
	var n=d.orthogonal()
	var id=a.id
	var s=r/110.
	if fade<.012: return
	if a.state=="dash":
		for side in [-1,1]:
			var wake=PackedVector2Array()
			for i in 19:
				var f=i/18.
				var q=p.lerp(a.from,f)+n*side*(18.+29.*f+sin(f*8.+k*9.)*7.)
				wake.append(q)
				if i%4==2:
					g.ring(q,2.+5.*f,Color(GLASS,fade*.74),1.2)
			g.draw_polyline(wake,Color(c,fade*.31),12.,true)
			g.draw_polyline(wake,Color(GLASS,fade*.83),1.8,true)
		return
	var opacity=smoothstep(0.,.8,fade)*(.63 if a.minor else .87)
	var beat=a.age
	match id:
		Tide.MER:
			# Hammer bubbles roll up the haft and coalesce at its head.
			for i in 7:
				var u=fposmod(i/7.+beat*.63,1.)
				var q=p+d*(u-.28)*r*1.7+n*sin(u*TAU+i)*r*(1.-u)
				pearl(g,q,(6.+6.*u)*s,c,opacity)
			pearl(g,p+d*87.*s,24.*s,c,opacity)
		Tide.SIR:
			# A plucked five-line staff. Each resonance follows the blade.
			for j in range(-2,3):
				var wave=PackedVector2Array()
				for i in 24:
					var f=i/23.
					var z=sin(f*PI)*sin(f*TAU-beat*8.+j*.52)
					wave.append(p+d*(f-.5)*r*3.+n*(j*12.+z*38.))
				g.draw_polyline(wave,Color(c,opacity*.82),1.65,true)
				glint(g,wave[clampi(int(20.*fade)+j,0,23)],10.,GLASS,opacity)
		Tide.HAV,Tide.RED_FIN:
			moon_blades(g,p,c,s,.19+.53*fade,opacity,id==Tide.RED_FIN)
		Tide.REINO,Tide.KALEIDO:
			abyss(g,p,c,s*(.72+.29*fade),.24+.58*fade,opacity,id==Tide.KALEIDO)
		Tide.KIT:
			veil(g,p,s,.19+.66*fade,opacity*.74)
			for j in 7:
				var theta=-PI*.5+(j-3)*.39
				var at=p+Vector2.from_angle(theta)*r*(1.04+.16*sin(j+beat*4.))
				pearl(g,at,(6.+3.*cos(j))*s,c,opacity)
		Tide.RUL:
			# Rose window of seven sword points, bright on the inside only.
			for j in range(-3,4):
				var theta=-PI*.5+j*.425
				var axis=Vector2.from_angle(theta)
				var at=p+axis*r*(.97+.45*fade-.054*absf(j))
				g.feather(at,axis,(96.-10.*abs(j))*s,8.*s,Color(c,opacity))
				g.feather(at-axis*18.,axis.orthogonal(),34.*s,3.*s,Color(GLASS,opacity))
				glint(g,at-axis*18.,12.*s,c,opacity)
				if j<3: g.ring(p,r*1.14,Color(GLASS,.57*opacity),1.7,theta,theta+.425)

func awakening(g,a,p,u,c):
	# Carry both colours through the handoff instead of fading one boss out
	# before its awakened body has a silhouette.
	var old=Tide.TINT[a.id-3]
	var k=smoothstep(.04,.81,u)
	var opacity=sin(k*PI)
	if opacity<.015: return
	for side in [-1,1]:
		var trail=PackedVector2Array()
		for i in 26:
			var v=i/25.
			var z=clampf(k-.32*(1.-v),0.,1.)
			var at=p+Vector2(side*sin(PI*z)*221.*cos(z*TAU),165.-333.*z)
			trail.append(at)
			if i%6==1: pearl(g,at,3.+6.*v,old.lerp(c,z),opacity)
		g.draw_polyline(trail,Color(old.lerp(c,k),opacity*.32),13.,true)
		g.draw_polyline(trail,Color(LIGHT,opacity*.88),1.75,true)
		glint(g,trail[-1],32.,c,opacity)

func arrive(g,a,p,c,size):
	var u=clampf(a.born/a.birth,0.,1.)
	var wake=sin(PI*u)
	var reveal=smoothstep(.30,.84,u)
	var opening=smoothstep(.06,.43,u)*(1.-smoothstep(.57,.91,u))
	var s=size/.39
	var minor=a.minor
	if a.id in [Tide.KALEIDO,Tide.RUL]: awakening(g,a,p,u,c)
	var ledge=p+Vector2.DOWN*67.*s
	var pool=(.21+smoothstep(0.,.43,u))*(1.-smoothstep(.51,1.,u))
	g.plasma(31,ledge,s*278.*pool,s*68.*pool,Color(c,wake))
	g.plasma(4,p,s*386.,s*412.,Color(c,.51*wake))
	if opening>.01:
		if a.id in [Tide.REINO,Tide.KALEIDO]:
			abyss(g,p,c,s,u,opening,a.id==Tide.KALEIDO)
		elif a.id in [Tide.HAV,Tide.RED_FIN]:
			moon_blades(g,p,c,s,u,opening,a.id==Tide.RED_FIN)
		else:
			var facets=a.id in [Tide.SIR,Tide.RUL]
			scallop(g,p,c,s*(.6+.4*smoothstep(.04,.39,u)),.10+.94*smoothstep(.07,.6,u),opening*(.64 if minor else 1.),facets)
	if a.id==Tide.KIT and opening>.04 and u>.12: veil(g,p,s,u,opening)
	if a.id==Tide.RUL: descending_blade(g,p,c,s,u)
	ascent(g,p,u,s,c,a.id)
	school(g,a,p,u,s,c)
	var opacity=1.-smoothstep(.36,.62,u)
	var r=(7.+smoothstep(0.,.37,u)*31.)*s
	if opacity>.01:
		pearl(g,p,r,c,opacity)
		glint(g,p+Vector2(-.39,-.52)*r,r*.8,c,opacity)
	if reveal>0.:
		g.merfolk.draw(g,a.id,p,a.face,size,a.face*(1.-reveal)*.24,(u-1.)*a.birth,0,Color.WHITE if reveal>=1. else c,Vector2.UP*288.*(1.-u),false,reveal)
	var shine=sin(smoothstep(.32,.71,u)*PI)
	g.plasma(4,p,433.*s*shine,29.*s,Color(LIGHT,shine*.84))
	if shine>.01: glint(g,p,29.*s*shine,c,shine)
	if u>.55:
		for i in 12:
			var k=(u-.55)/.45
			var dir=Vector2.from_angle(i*TAU/12.+a.id+k*.49)
			var q=p+dir*s*(62.+97.*k)
			glint(g,q,s*(7.+6.*sin(4.*i)),c,sin(PI*k))

func leave(g,a,u,broken=false,finale=false):
	if u>=1.: return
	var id=a.id
	var c=Tide.TINT[id]
	var size=g.WATER_SIZE[id]*(.76 if a.minor else 1.)
	var s=size/.39
	var beat=a.age
	var p=a.p+Vector2.UP*sin(beat*3.5)*5.
	var rise=smoothstep(.0,.79,u)
	var at=p+Vector2(-a.face*29.,-84.)*s*rise
	var k=1.-a.left/a.span
	var pose=1 if a.state=="tell" and k>.1 else (2 if a.state=="dash" or (a.state=="cast" and k<.83) else 0)
	var lean=-a.face*(.46 if broken else .04)
	if a.state=="dash": lean-=clampf(atan2(-a.axis.y,absf(a.axis.x)),-.78,.78)*a.face
	if broken or a.stun: pose=0
	var reveal=1.-smoothstep(.04,.58,u)
	if a.born<a.birth: reveal*=smoothstep(.30,.84,a.born/a.birth)
	var flash=sin(PI*smoothstep(.0,.55,u))
	if reveal>.0:
		g.merfolk.draw(g,id,at,a.face,size,lean-a.face*rise*.36,beat+u,pose,Color.WHITE if reveal>=1. else c,a.drift,false,reveal)
	g.plasma(4,at,474.*s,69.*s,Color(c,flash*.81))
	ascent(g,p,u,s,c,id)
	for j in (18 if finale else (5 if a.minor else 9)):
		var z=j*2.399+id
		var t=clampf((u-.09-fmod(j*.59,.29))/.61,0.,1.)
		if t<=0. or t>=1.: continue
		var side=1. if j%2 else -1.
		var from=p+Vector2(cos(z)*54.,66.-119.*fmod(j*.59,.29)/.29)*s
		var d=Vector2(side*(116.+fmod(j*93.,202.)),-119.-j%5*39.)*s
		var q=from+d*Vector2(t,pow(t,1.7))+Vector2(19.*sin(7.*t+z),-21.*sin(PI*t))*s
		var alpha=smoothstep(0.,.17,t)*(1.-smoothstep(.59,1.,t))
		fry(g,q,Vector2(d.x,d.y*1.7*pow(t,.7)).angle(),(.47+.14*(j%5))*s,c,u*18.+z,alpha)
	if finale:
		if id in [Tide.REINO,Tide.KALEIDO]:
			abyss(g,at,c,s,1.-u,sin(u*PI)*.79,id==Tide.KALEIDO)
		elif id in [Tide.KIT,Tide.RUL]:
			scallop(g,at,c,s,.07+.97*(1.-u),sin(u*PI)*.69,id==Tide.RUL)
		var lift=smoothstep(.26,.97,u)
		var seed_at=at+Vector2.UP*lift*137.
		var alpha=sin(PI*lift)
		pearl(g,seed_at,(13.+21.*alpha)*s,c,alpha)
		glint(g,seed_at,67.*alpha,c,alpha)
