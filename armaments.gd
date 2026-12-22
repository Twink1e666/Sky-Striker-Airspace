extends "res://airspace.gd"

const EMBER=Color("ff5b14")
const FLOW=Color("37cbff")
const JADE=Color("53ff88")
const WINE=Color("cd2040")
const ELEMENT=[WINE,JADE,EMBER,FLOW,GOLD]
const STEEL=Color("627998")
const BRASS=Color("db9c3e")
const ARMOR=Color("171928")

# All hardpoints use the pilot's local right-facing frame. Mirroring the
# vertical basis in the left hemisphere keeps the pilot upright.
var pose_basis=Transform2D.IDENTITY

func pose_transform(at=Vector2.ZERO,angle=0.,size=Vector2.ONE):
	draw_set_transform_matrix(pose_basis*Transform2D(angle,size,0.,at))

func joint(p,r,c):
	disc(p,r+1.5,ARMOR)
	disc(p,r,STEEL)
	disc(p,r*.73,INK)
	disc(p,r*.42,c)

func strut(a,b,w,c):
	draw_line(a,b,ARMOR,w+3,true)
	draw_line(a,b,STEEL,w,true)
	draw_line(a,a.lerp(b,.64),NAVY,w+1,true)
	draw_line(a.lerp(b,.09),a.lerp(b,.53),c,w*.29,true)

# Four pairs of split blades, each with a hinged socket and a hot central seam.
# Stagger the pairs from the spine out. The sockets stay attached during recoil.
func kagari_rack(center,bank,spread,heat,clock,scale_px=1.):
	var root_frame=pose_basis*Transform2D(bank,Vector2.ONE*scale_px,0.,center)
	for side in [-1,1]:
		for j in 4:
			var phase=clampf(spread*1.27-j*.09,0.,1.)
			var angle=side*(.09+j*.17+phase*(.045+j*.178)+.019*sin(clock*4+j))
			var pivot=Vector2(-13,side*(5+j*3))
			var frame=root_frame.translated_local(pivot).rotated_local(angle)
			var reach=(.54+phase*1.03)*(1.-.055*j)
			var light=clampf(heat*1.45-.14*j,0.,1.)
			var k=Color("bd3721").lerp(GOLD,light)
			draw_set_transform_matrix(frame.scaled_local(Vector2(reach,.74+phase*.43)))
			if light>.06:
				plasma(1,Vector2(-89,0),96,25+12*phase,Color(EMBER,light*.8))
			strut(Vector2(-2,0),Vector2(-52,0),3.5,k)
			poly([-36,0,-49,-6,-64,-5,-113,0,-64,5,-49,6],ARMOR)
			poly([-39,0,-50,-5,-63,-4,-109,0],Color("812220").lerp(EMBER,light))
			poly([-39,0,-51,4,-62,3,-109,0],Color("d7732f").lerp(GOLD,light))
			poly([-46,0,-57,-2,-104,0,-56,2],k.lerp(WHITE,light))
			ln(-49,-4,-104,0,Color(GOLD,.84),.95)
			joint(Vector2(-38,0),3.,k)
			if light>.03:
				plasma(4,Vector2(-50,0),54,26,Color(GOLD,light))
				var q=fposmod(clock*3.+j*.309,1.)
				ln(-82-57*q,2*q,-96-62*q,2*q,Color(GOLD,light*(1.-q)),1.6)
	pose_transform()

# The two telescoping links meet at a ball joint. The emitter splits into
# upper and lower plates at full extension, then folds back to the backpack.
func shield_arms(center,bank,open,impact):
	if open<=.015: return
	var body=pose_basis*Transform2D(bank,center)
	for side in [-1,1]:
		var base=body.scaled_local(Vector2(1,side))
		draw_set_transform_matrix(base)
		var shoulder=Vector2(-21,14)
		var elbow=Vector2(-27-open*15,16+open*30-impact*6)
		var end=Vector2(-25+open*41,16+open*43-impact*8)
		strut(shoulder,elbow,6,FLOW)
		strut(elbow,end,5,ICE)
		joint(elbow,5,FLOW)
		for j in 2:
			var shift=Vector2((j*2-1)*(8+12*open),0)
			var origin=end+shift
			strut(end,origin,4,STEEL)
			var tilt=lerpf(-.88,.12,open)+.24*(j*2-1)
			var len_px=5+open*13
			draw_set_transform_matrix(base.translated_local(origin).rotated_local(tilt).scaled_local(Vector2(len_px/24.,.4+open*.69)))
			poly([-26,-6,-13,-12,14,-11,26,-1,20,9,-16,12,-26,5],ARMOR)
			poly([-24,-4,-13,-10,13,-9,24,0,19,7,-16,10,-24,4],STEEL)
			poly([-24,-4,-13,-10,13,-9,24,0,9,-3,-14,-3],ICE)
			poly([-21,2,-14,-5,10,-6,18,0,10,6,-12,8],NAVY)
			poly([-14,2,-8,-4,7,-4,13,0,8,5,-8,6],FLOW)
			poly([-10,1,-5,-2,6,-2,9,1,5,3,-5,4],WHITE)
			plasma(4,Vector2.ZERO,54,34,Color(FLOW,.48+open*.48))
			draw_set_transform_matrix(base)
		joint(end,5,FLOW)
	pose_transform()

# Hayate's olive booster bells gimbal separately from the gun.
func booster_pair(center,bank,burn,charge):
	for side in [-1,1]:
		var p=center+Vector2(-26-16*burn,side*(14+14*burn+2*sin(t*4.))+12).rotated(bank)
		var shoulder=center+Vector2(-17,9+side*16).rotated(bank)
		pose_transform()
		strut(shoulder,p,5,BRASS)
		pose_transform(p,bank-side*(.18-.12*burn+.035*sin(t*6.)),Vector2(.75+.25*burn,side*.88))
		plasma(2,Vector2(-51-burn*33,1),69+burn*79,25+burn*15,JADE)
		poly([-30,-11,-8,-14,7,-7,10,7,-8,15,-29,11],ARMOR)
		poly([-25,-9,-6,-12,7,-4,6,6,-9,12,-25,9],Color("495034"))
		poly([-21,-8,-8,-11,6,-4,-9,-6],Color("cfc785"))
		box(-29,-8,4,17,BRASS)
		box(-31,-6,2,13,JADE)
		ln(-20,-11,-20,11,INK,3)
		ln(-9,-11,-9,11,INK,2)
		ln(-18,0,-11,0,JADE,2.6)
		ln(-24,-7,-10,-9,Color("dbedb4"),1.3)
		ln(-23,6,-10,9,Color("82945d"),1.3)
		plasma(4,Vector2(-29,0),42+45*charge,35,JADE)
	pose_transform()

# Splayed white blades pivot from the compact dorsal mount of the base frame.
func eagle_fins(center,bank,open):
	for side in [-1,1]:
		pose_transform(center+Vector2(-23,side*12),bank-side*(.24+.71*open),Vector2(1,side))
		poly([1,-5,-20,-10,-55,-7,-94,3,-26,9,-4,6],ARMOR)
		poly([-12,-6,-52,-5,-90,3,-30,6],ICE)
		poly([-19,-2,-50,-3,-85,3],Color("758caa"))
		ln(-30,5,-87,3,WHITE,1.6)
		joint(Vector2(-14,0),6,FLOW)
		plasma(2,Vector2(-53,-6),88,16,Color(FLOW,open))
	pose_transform()

func kaina_brace(center,bank,kick,raise):
	if maxf(raise,kick)<.015: return
	for side in [-1,1]:
		pose_transform(center,bank,Vector2(1,side))
		var a=Vector2(-13,15)
		var b=Vector2(-23-24*raise-13*kick,12+raise*23+kick*16)
		var p=b+Vector2(7-10*kick,9+raise*15+kick*12)
		strut(a,b,9,GOLD)
		strut(b,p,9,BRASS)
		joint(b,7,GOLD)
		pose_transform(center+p.rotated(bank*side)*Vector2(1,side),bank+side*.21)
		poly([-24,-11,9,-14,16,-7,16,9,9,14,-24,10],ARMOR)
		poly([-21,-9,9,-11,14,-6,-11,-4,-11,8,-21,8],BRASS)
		ln(-21,-9,9,-11,GOLD,2)
		ln(-17,-7,-17,8,ARMOR,2)
		for i in 3:
			box(-6+i*6,-3,4,12,BRASS)
			box(-6+i*6,0,4,3,GOLD)
		ln(13,-5,13,8,BRASS,1.6)
		plasma(1,Vector2(-31-kick*12,0),38+kick*37,19,Color(GOLD,.55+.42*kick))
	pose_transform()

func jam_screen(field):
	var elapsed=field.maxlife-field.life
	var fade=smoothstep(0.,.17,field.life)
	draw_set_transform(field.p,field.axis.angle())
	# Keep the pulse on the emitter. Only faint broken lines mark the outer
	# contact boundary; they stay anchored where the screen was deployed.
	var charge=1.-smoothstep(0.,.32,elapsed)
	var local_r=48.+19.*(1.-charge)
	if charge>0.:
		plasma(17,Vector2.ZERO,local_r*2.,local_r*2.,Color(FLOW,charge))
	for j in 3:
		var angle=j*TAU/3.+elapsed*2.4
		ring(Vector2.ZERO,local_r,Color(ICE,fade*(.28+charge*.45)),1.4,angle,angle+1.22)
	for side in [-1,1]:
		var r=field.r
		if side<0:
			if not field.water: continue
			r=JAM_NEAR
		var start=-PI*.5 if side>0 else PI*.5
		for i in 12:
			var a=start+(i+.5)*PI/12.
			draw_arc(Vector2.ZERO,r,a-.084,a+.084,6,Color(FLOW,fade*.4),1.45,true)
			var dir=Vector2.RIGHT.rotated(a)
			draw_line(dir*(r-6),dir*r,Color(ICE,fade*.68),1.3,true)
		if side>0:
			for j in [-1,1]:
				draw_dashed_line(Vector2(0,j*(JAM_NEAR if field.water else 0.)),Vector2(0,j*r),Color(FLOW,.25*fade),1.1,8.)
	reset_view()

func diffuser(at,axis,u):
	var k=1.-u
	var c=Color("baff51",k)
	var radius=13+smoothstep(0.,.55,u)*32
	for side in [-1,1]:
		draw_set_transform(at+axis*(55+42*u+side*9),axis.angle(),Vector2(.39,1.))
		ring(Vector2.ZERO,radius,Color(INK,.8*k),7)
		ring(Vector2.ZERO,radius,c,3.)
		for j in 8:
			var a=j*PI/4+u*side*1.72
			var v=Vector2.RIGHT.rotated(a)
			ring(Vector2.ZERO,radius-8,Color(WHITE,.86*k),2.4,a,a+.46)
			draw_line(v*(radius-3),v*radius*1.37,c,3,true)
		draw_set_transform(at+axis*(47+44*u),axis.angle())
		plasma(4,Vector2.ZERO,97,65,c)
		plasma(2,Vector2(32,side*17*u),91,22,c)
	reset_view()

func vector_front(s):
	var extent=174.+7.*sin(s.age*24.)
	var color=Color("afff45") if s.boost else JADE
	var fan=smoothstep(0.,.14,s.age)
	plasma(19,Vector2(-40,0),240,extent*2.21,color)
	for side in [-1,1]:
		for i in 9:
			var q=fposmod(s.age*2.1+i*.277,1.)
			var point=Vector2(18-149*q*q,side*extent*q)
			var len_px=(27+i%4*10)*sin(PI*q)
			draw_line(point,point+Vector2(-len_px,side*len_px*.26),Color(color,fan*.88),2,true)
			disc(point,2.2,Color(WHITE,fan))
	plasma(4,Vector2(12,0),132,66,color)

# A spring-loaded three-claw anchor. The cable is world-space so the spool
# stays on the pilot even when the projectile steers or the pilot changes aim.
func winch_line(a,b,slack,pull,color):
	var delta=b-a
	if delta.length_squared()<4: return
	var normal=delta.normalized().orthogonal()
	var line=PackedVector2Array()
	for i in 21:
		var q=i/20.
		var bend=(.68+.32*sin(q*TAU*2.-t*23.))*sin(q*PI)
		line.append(a+q*delta+normal*bend*minf(delta.length()*.14,slack))
	draw_polyline(line,Color(ARMOR,color.a),4.,true)
	draw_polyline(line,color,1.5,true)
	for j in 3:
		var q=fposmod(j/3.+t*(1.65 if not pull else -2.55),1.)
		var i=int(q*19.)
		draw_line(line[i],line[i+1],Color(WHITE,color.a),3,true)

func grapnel(s):
	var deploy=smoothstep(.01,.15,s.age)
	var k=1.12 if s.boost else .9
	var glow=Color("fff285") if s.boost else GOLD
	var back=s.p-s.v.normalized()*23*k
	var spool=pos+(back-pos).limit_length(48.)
	winch_line(spool,back,17.,false,GOLD)
	var angle=s.v.angle()
	draw_set_transform(s.p,angle,Vector2.ONE*k)
	plasma(1,Vector2(-32,0),80,26,glow)
	poly([-24,-5,5,-7,23,0,5,7,-24,5],ARMOR)
	ln(-21,0,18,0,glow,3.)
	for j in 3:
		var a=j*TAU/3.+s.age*7.
		var y=sin(a)*(.36+.64*deploy)
		var root_v=Vector2(-4+6*cos(a),0)
		var elbow=root_v+Vector2(13,y*25)
		var tip=elbow+Vector2(19-5*deploy,-y*11)
		strut(root_v,elbow,4.8,glow)
		strut(elbow,tip,4,WHITE)
		joint(elbow,3,glow)
	joint(Vector2.ZERO,6,glow)
	plasma(4,Vector2.ZERO,55,42,glow)

func reel_in():
	# Both tips move. Wind in the last span when the pilot reaches the stop distance.
	var span=smoothstep(0.,.09,cd("winch"))
	var hook=pos.lerp(boss,span)
	var spool=pos+(hook-pos).limit_length(39.)
	winch_line(spool,hook,2.,true,Color(GOLD,span))
	plasma(4,hook,67,45,Color(GOLD,span))

func clamp_ring(at,r,u,alpha,c):
	var dist=r*(1.38-.55*smoothstep(0.,.53,u))
	draw_set_transform(at)
	for j in 3:
		var angle=TAU*j/3.+u*.47
		draw_set_transform(at,angle)
		ring(Vector2.ZERO,dist,Color(c,alpha),2.5,-.72,.72)
		draw_set_transform(at+Vector2.RIGHT.rotated(angle)*dist,angle)
		poly([-11,0,6,-9,3,0,6,9],Color(c,alpha))
		plasma(4,Vector2.ZERO,51,38,Color(c,alpha))
	reset_view()

# Zeke's four star-shaped bits have a fixed gold cage and rotating red lens.
func zeke_bits(at,axis,charge,release):
	var deployment=smoothstep(0.,.32,charge)
	var alpha=deployment*(1.-release)
	if alpha<.01: return
	for j in 4:
		var angle=j*TAU/4.+charge*1.27+.14*t
		var offset=Vector2(cos(angle)*55,sin(angle)*105)*deployment
		var p=at+offset.rotated(axis.angle())+axis*(12+release*34)
		draw_set_transform(p,angle*.64,Vector2.ONE*(.71+charge*.31))
		disc(Vector2.ZERO,15,Color(ARMOR,alpha))
		ring(Vector2.ZERO,13,Color(GOLD,alpha),1.6)
		for i in 8:
			var v=Vector2.RIGHT.rotated(i*TAU/8.)
			draw_line(v*11,v*19,Color(INK,alpha),6,true)
			draw_line(v*11,v*19,Color(BRASS,alpha),3.2,true)
		draw_set_transform(p,-angle*2.)
		poly([-11,0,-3,-3,0,-11,3,-3,11,0,3,3,0,11,-3,3],Color("ff296d",alpha))
		plasma(4,Vector2.ZERO,35+39*charge,28+21*charge,Color("ff3988",alpha))
		disc(Vector2.ZERO,2.6,Color(WHITE,alpha))
	reset_view()
