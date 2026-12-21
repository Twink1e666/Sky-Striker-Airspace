extends "res://airspace.gd"

const STANCE=preload("res://art/stance.png")
const WEAPONS=preload("res://art/arsenal.png")
const COMBO=preload("res://art/combo.png")
const CUT_PIVOTS=[
	Vector2(184,145),Vector2(494,141),Vector2(786,146),Vector2(1123,176),
	Vector2(157,467),Vector2(465,457),Vector2(753,465),Vector2(1103,491),
	Vector2(173,770),Vector2(470,761),Vector2(770,778),Vector2(1074,807),
	Vector2(164,1071),Vector2(487,1043),Vector2(742,1069),Vector2(1078,1118)]
const SABER=preload("res://art/saber.png")
const EMBER=Color("ff5b14")
const FLOW=Color("37cbff")
const JADE=Color("53ff88")
const WINE=Color("cd2040")
const ELEMENT=[WINE,JADE,EMBER,FLOW,GOLD]

func spray(center,c,r,phase,count=12,heading=0.0,spread=PI):
	for i in count:
		var a=heading+sin(i*5.15+0.52)*spread
		var v=Vector2.RIGHT.rotated(a)
		var p=center+v*r*(0.16+phase)*(0.7+0.3*sin(i*12.1))
		var tip=p+v*(0.13*r+2)
		draw_line(p,tip,Color(c,1-phase),1.8+i%3,true)
		draw_line(p,p.lerp(tip,0.45),Color(WHITE,1-phase),1.5,true)

func jet(p,c,length_px,width,_clock):
	if length_px>0.5: plasma(1 if c==EMBER or c==GOLD else 2,p-Vector2(length_px*0.5,0),length_px,width*2.6,c)

func wake(p,c,dist,width,clock):
	for side in [-1,1]:
		var pts=PackedVector2Array()
		for i in 24:
			var a=i/23.0
			pts.append(p+Vector2(-a*dist,side*width*sqrt(a)*(0.8+0.22*sin(clock*28-a*10))))
		draw_polyline(pts,Color(c,0.61),3,true)
		draw_polyline(pts,Color(WHITE,0.78),1,true)

func shockfront(at,width,c):
	var arc=PackedVector2Array()
	for i in 19:
		var s=(i-9)/9.0
		arc.append(at+Vector2(-s*s*width*0.68,s*width))
	draw_polyline(arc,Color(c,0.55),4,true)
	draw_polyline(arc,Color(WHITE,0.82),1.5,true)

func beam(path,f,k):
	if path.size()<2: return
	var c=ELEMENT[f]
	for i in range(1,path.size()):
		var v=path[i]-path[i-1]
		if v.length_squared()<1: continue
		draw_set_transform((path[i]+path[i-1])*0.5,v.angle())
		plasma(3,Vector2.ZERO,v.length()+1,39*k,Color(c,k))
	reset_view()

func bullet(s):
	var f=s.form
	var c=ELEMENT[f]
	var strong=s.kind in ["laser","bolt","gauntlet","cluster"]
	var size=1.48 if strong else (.68 if s.get("split",false) else 1.)
	if s.kind=="gauntlet": size=1.14
	if s.kind=="laser": beam(s.trail,f,1.0)
	elif s.trail.size()>1:
		draw_polyline(s.trail,Color(c,0.33),7*size,true)
		draw_polyline(s.trail,Color(WHITE,0.67),1.8*size,true)
	draw_set_transform(s.p,s.v.angle(),Vector2.ONE*size)
	match f:
		0:
			jet(Vector2(-6,0),WINE,74,7,t)
			part(8,Vector2(-2,0),41)
		1:
			wake(Vector2.ZERO,JADE,100,14,s.age)
			shockfront(Vector2(11,0),15,JADE)
			jet(Vector2(2,0),JADE,93,11,t)
			part(9,Vector2(-9,0),56)
			if s.kind=="cluster":
				ring(Vector2.ZERO,20,JADE,3,t*12,t*12+4.6)
				plasma(4,Vector2.ZERO,81,49,WHITE)
		3:
			wake(Vector2(-21,0),FLOW,83,19,t)
			plasma(2,Vector2(-42,0),105,47,FLOW)
			for i in 7:
				var a=fposmod(0.16*i+4*t,1)
				disc(Vector2(-37-a*75,sin(i*7.4+t*21)*17*a),1+i%3,Color("b6faff",1-a))
			jet(Vector2(-17,0),FLOW,49,8,t)
			weapon_sprite(1,Vector2(-4,0),Vector2(67,62))
			shockfront(Vector2(20,0),18,FLOW)
		4:
			jet(Vector2(-39,0),EMBER,93,14,t)
			spray(Vector2(-35,0),GOLD,50,fposmod(t*8,1),6,PI,0.52)
			weapon_sprite(0,Vector2(-16,0),Vector2(79,71))
			shockfront(Vector2(15,0),23,GOLD)
	reset_view()

# A piston driven elbow keeps shoulder, wrist and knuckles connected throughout the punch.
func piston(a,b,r):
	for layer in [[r+5,INK],[r,Color("b5690c")],[r*0.7,GOLD],[r*0.23,WHITE]]:
		draw_line(a,b,layer[1],layer[0],true)
	draw_line(a.lerp(b,0.52),b,INK,r+2,true)
	draw_line(a.lerp(b,0.56),b,Color("94a8b8"),r*0.65,true)
	for p in [a,b]:
		disc(p,r*0.73,INK)
		disc(p,r*0.52,Color("e7961b"))
		disc(p,r*0.29,Color("354058"))

# All pose anchors share a local right-facing frame around the hit point.
# Reflect the vertical basis on the left hemisphere to keep the pilot upright.
var pose_basis=Transform2D.IDENTITY

func pose_transform(at=Vector2.ZERO,angle=0.,size=Vector2.ONE):
	var local=Transform2D(angle,size,0.,at)
	draw_set_transform_matrix(pose_basis*local)

func fighter(now):
	var axis=swing_axis if cd("swing") else (volley_axis if cd("kick") else aim())
	var y=Vector2(-axis.y,axis.x)*(-1 if axis.x<0 else 1)
	pose_basis=Transform2D(axis,y,pos).translated_local(-pos)
	pose_transform()
	draw_pilot(now)
	pose_basis=Transform2D.IDENTITY
	reset_view()

func fist_arm(u,side,guard=false):
	var reach=swing_reach
	var strike=smoothstep(0,0.35,u)*(1-smoothstep(0.52,1.0,u))
	var origin=Vector2(-35,-19*side)
	var elbow=Vector2(-59+strike*reach*0.51,(-66+strike*16)*side)
	var wrist=Vector2(-9+(reach-58)*strike,(-57+54*strike)*side)
	if guard:
		elbow=Vector2(-13,side*58)
		wrist=Vector2(47,side*34)
	piston(origin,elbow,26)
	piston(elbow,wrist,24)
	var angle=-side*0.33 if guard else side*lerpf(-0.52,0.12,strike)
	pose_transform(pos+wrist,angle)
	if not guard: jet(Vector2(-11,0),EMBER,34+82*strike,16,t)
	weapon_sprite(0,Vector2(27,0),Vector2(89,86))
	pose_transform(pos)

func defense(f,impact):
	var c=ELEMENT[f]
	var glint=GOLD if cd("parry")>0 else WHITE
	pose_transform(pos)
	match f:
		0,2:
			var p=Vector2(29 if f==0 else 38,0)
			halo(p,22+impact*19,c)
			for i in 8:
				var u=fposmod(t*2+i/8.0,1)
				var v=p+Vector2(sin(i*31.4+t*15)*8,33-88*u)
				draw_line(v,v+Vector2(-2,-8),Color(GOLD if f==2 else glint,1-u),2,true)
		1:
			for i in 3:
				var y=sin(t*9+i*TAU/3)*23
				pose_transform(pos+Vector2(38+i*13,y),-0.15)
				plasma(6,Vector2.ZERO,40,128,Color(JADE,0.74))
		3:
			var width=1.0+impact*0.26
			pose_transform(pos+Vector2(35-impact*9,0),0,Vector2(width,width))
			plasma(6,Vector2(18,0),100,209,FLOW)
			var edge=PackedVector2Array([Vector2(-17,-58),Vector2(22,-84),Vector2(47,-54),Vector2(51,15),Vector2(26,76),Vector2(10,88),Vector2(-16,51),Vector2(-17,-58)])
			draw_colored_polygon(edge,Color("0664cb",0.52+0.23*impact))
			draw_polyline(edge,Color("183872"),6,true)
			draw_polyline(edge,FLOW,4,true)
			draw_polyline(edge,glint,1.6,true)
			poly([-13,-55,21,-78,24,68,-11,46],Color("5fe6ff7a"))
			for row in range(-2,3):
				for col in 2:
					var p=Vector2(col*22+6,row*22+(col-0.5)*11)
					draw_arc(p,12.5,0,TAU,7,Color("c2ffffb0"),1.4,true)
			var tip=Vector2(21,-6)
			halo(tip,32,FLOW)
			poly([21,-23,32,-6,21,11,10,-6],glint)
		4:
			fist_arm(0,1,true)
			fist_arm(0,-1,true)
	pose_transform()
	if impact>0: spray(pos+Vector2(73,0),c,68,1-impact,15)

# Anchors are measured in atlas pixels at the torso, where the white marker sits.
const STANCE_PIVOTS=[
	Vector2(204,176),Vector2(510,176),Vector2(841,180),Vector2(1160,171),Vector2(1480,160),
	Vector2(215,503),Vector2(545,505),Vector2(859,505),Vector2(1170,503),Vector2(1490,507),
	Vector2(136,791),Vector2(461,799),Vector2(790,803),Vector2(1138,784),Vector2(1452,789)]
const SABER_PIVOTS=[Vector2(333,273),Vector2(809,278),Vector2(1308,285),Vector2(272,737),Vector2(779,745),Vector2(1280,750)]
const TIP=[Vector2(110,150),Vector2(765,13),Vector2(1496,61),Vector2(514,714),Vector2(997,918),Vector2(1310,995)]

func weapon_sprite(which,at,size,tint=Color.WHITE):
	var cell=Vector2(which%3,floori(which/3.0))*512
	draw_texture_rect_region(WEAPONS,Rect2(at-size*0.5,size),Rect2(cell+Vector2(3,3),Vector2(506,506)),tint)

func follow_through(f,u,at,bank,tint):
	var row=[0,1,0,2,3][f]
	var col=0 if u<0.15 else (1 if u<0.35 else (2 if u<0.6 else 3))
	if swing_dir>0 and f in [0,1] and u>=0.15: col=4-col
	var gaps=[[3,319,625,1002,1250],[2,321,613,990,1251],[4,312,613,940,1251],[4,316,618,942,1251]][row]
	var bounds=[[3,307],[313,617],[625,923],[927,1247]][row]
	var src=Rect2(gaps[col],bounds[0],gaps[col+1]-gaps[col],bounds[1]-bounds[0])
	var pivot=CUT_PIVOTS[row*4+col]
	var zoom=(0.41 if f==0 else 0.46)*(1+0.06*sin(PI*u))
	pose_transform(at,bank,Vector2.ONE*zoom)
	# The extended sword crosses the next cell above the neighbouring boot.
	if row<2 and col>=2:
		var top=Rect2(src.position,Vector2(src.size.x,172))
		var bottom=Rect2(src.position+Vector2(0,172),src.size-Vector2(0,172))
		if col==2: bottom.size.x=949-bottom.position.x
		else:
			bottom.size.x+=bottom.position.x-949
			bottom.position.x=949
		for piece in [top,bottom]:
			draw_texture_rect_region(COMBO,Rect2(piece.position-pivot,piece.size),piece,tint)
	else:
		draw_texture_rect_region(COMBO,Rect2(src.position-pivot,src.size),src,tint)
	pose_transform()

func stance_cell(f,row):
	var breaks=[[4,329,648,976,1297,1616],[4,326,642,965,1296,1616],[3,327,643,972,1281,1616]][row]
	var yrange=[[4,341],[368,605],[632,952]][row]
	return Rect2(breaks[f],yrange[0],breaks[f+1]-breaks[f],yrange[1]-yrange[0])

func saber_pose(idx,p,angle,tint,zoom=0.36):
	var src=Rect2(Vector2(idx%3,floori(idx/3.0))*512+Vector2(3,3),Vector2(506,506))
	if idx==3: src.size.x+=10
	pose_transform(p,angle,Vector2.ONE*zoom)
	draw_texture_rect_region(SABER,Rect2(src.position-SABER_PIVOTS[idx],src.size),src,tint)
	var a=HILT[idx]-SABER_PIVOTS[idx]
	var end=TIP[idx]-SABER_PIVOTS[idx]
	var h=(end-a).rotated(angle)*zoom
	pose_transform(p+(a+end).rotated(angle)*zoom*0.5,h.angle())
	plasma(1,Vector2.ZERO,h.length()*1.38,34+11*sin(39*t),EMBER)
	plasma(4,Vector2(h.length()*0.4,0),58,48,GOLD)
	pose_transform()

const HILT=[Vector2(278,190),Vector2(798,149),Vector2(1365,163),Vector2(380,751),Vector2(859,820),Vector2(1283,834)]

func pose_time(u):
	var k=clampf((u-0.12)/0.6,0,1)
	return k if swing_dir<0 else 1.0-k

# Reconstruct the swept surface from the measured hilt and tip on each keyframe.
# Fixed subdivisions keep the ribbon smooth at 30 Hz. No stored sprites or timed particles.
func blade_segment(f,u):
	var phase_u=pose_time(u)
	if double_cut: phase_u=sin(PI*u)
	var offset=Vector2(sin(PI*u)*15,0)
	var rotation=swing_dir*TAU*turns*u if spinning else (.6*cos(PI*u) if double_cut else 0.)
	if f==2:
		var v=phase_u*5
		var i=mini(4,int(v))
		var a=(HILT[i]-SABER_PIVOTS[i]).slerp(HILT[i+1]-SABER_PIVOTS[i+1],v-i)
		var b=(TIP[i]-SABER_PIVOTS[i]).slerp(TIP[i+1]-SABER_PIVOTS[i+1],v-i)
		var base=offset+a.rotated(rotation)*0.41
		var tip=offset+b.rotated(rotation)*0.41
		return [base,offset+(tip-offset).normalized()*(swing_reach*1.08)]
	var dir=Vector2.RIGHT.rotated(rotation+lerpf(-1.36,1.36,phase_u))
	return [offset+dir*28,offset+dir*swing_reach*1.12]

func slash(f,u):
	var flaming=cd("blaze")>0 or f==2
	var c=EMBER if flaming else ELEMENT[f]
	var fade=smoothstep(0.08,0.27,u)*(1-smoothstep(0.66,0.96,u))
	if fade<=0: return
	pose_transform(pos)
	if f==4:
		var fist=smoothstep(0,0.35,u)*(1-smoothstep(0.52,1,u))
		plasma(11,Vector2(swing_reach*fist,0),85,184,Color(GOLD,fade))
		plasma(4,Vector2(swing_reach*fist,0),140,132,Color(GOLD,fade))
		shockfront(Vector2(swing_reach*fist,0),55*fade,GOLD)
	else:
		var start=maxf(.02,u-(.19 if turns==2 else .39))
		if double_cut: start=maxf(.02,u-.24)
		var end=minf(.96 if spinning or double_cut else .72,u)
		var last=blade_segment(f,start)
		for j in range(1,25):
			var curr=blade_segment(f,lerpf(start,end,j/24.0))
			var x=(j-1)/24.0
			var y=j/24.0
			if last[1].distance_squared_to(curr[1])>0.001:
				var id=14.0 if flaming else (18.0 if f==3 else 16.0)
				var pts=[last[0],curr[0],curr[1],last[1]]
				var uv=[Vector2(id+x,0),Vector2(id+y,0),Vector2(id+y,1),Vector2(id+x,1)]
				for tri in [[0,1,2],[0,2,3]]:
					var p=pts[tri[0]]
					var q=pts[tri[1]]
					var r=pts[tri[2]]
					if absf((q-p).cross(r-p))<0.01: continue
					draw_polygon(PackedVector2Array([p,q,r]),PackedColorArray([Color(c,fade)]),PackedVector2Array([uv[tri[0]],uv[tri[1]],uv[tri[2]]]))
			last=curr
		var vec=last[1]-last[0]
		pose_transform(pos+last[0]+vec*0.42,vec.angle())
		plasma(1 if flaming else 2,Vector2.ZERO,vec.length(),52 if flaming else 26,Color(c,fade))
		plasma(4,Vector2(vec.length()*0.34,0),55,42,Color(WHITE,fade))
	if u>0.36 and u<0.77: spray(Vector2.ZERO,c,67,(u-0.36)*2.3,10,PI,1.3)
	pose_transform()

func cast_pose(center):
	var u=1-ignition/IGNITION_LENGTH
	var up=smoothstep(0,0.45,u)
	var release=smoothstep(0.72,1,u)
	for j in 6:
		var angle=PI+(j-2.5)*(0.12+up*0.34)
		var axis=Vector2.RIGHT.rotated(angle)
		pose_transform(center+axis*(35+up*40),angle)
		var power=smoothstep(j*0.07,j*0.07+0.24,u)
		if power>0:
			plasma(1,Vector2(0,0),86*power,18,EMBER)
			plasma(4,Vector2(33,0),39,33,GOLD)
	pose_transform()
	saber_pose(0 if u<0.21 else (2 if u>0.88 else 1),center+Vector2(0,6-11*up),-0.19+up*0.19+release*0.17,Color.WHITE,0.42)
	if u>0.5:
		plasma(5,center,236*up,245*up,Color(EMBER,0.45*sin((u-0.5)*PI*2)))
		spray(center,GOLD,137,(u-0.5)*2,26)

func dash_wake(f):
	var v=cd("wake")/0.31
	var c=ELEMENT[f]
	draw_set_transform(pos,dash_dir.angle())
	plasma(13,Vector2(-95,0),326,142,Color(MINT,v))
	jet(Vector2(-42,0),c,151*v,17*v,t)
	if f in [1,3]: wake(Vector2(-8,0),c,216*v,50*v,t)
	if f==4:
		for side in [-1,1]: jet(Vector2(-42,side*23),GOLD,129*v,8*v,t)
	if f==2: plasma(1,Vector2(-112,0),182,79,Color(EMBER,v))
	if f==0:
		for i in 5: ln(-21,-18+i*8,-191*v,-12+i*6,Color(WHITE,v),1.7)
	reset_view()

func draw_pilot(now):
	var f=kit.form
	var c=ELEMENT[f]
	var dash=cd("dash")>0
	var u=1.0-cd("swing")/maxf(motion_length,0.001)
	var swinging=u<1
	var impact=cd("block_glow")/0.32
	var guard=guarding or impact>0.56
	var charge=clampf(hold_time/(LASER_MAX if f==1 and melee else .55),0,1)
	var kick=cd("kick")/0.105
	var pose=sin(u*PI) if swinging else 0.0
	var bank=move_dir.y*0.14+0.12*sin(now*55)*cd("hurt")+0.12*kick
	var drift=Vector2(pose*15-9*kick-8*impact,2.4*sin(now*4))
	var breath=0.
	if spinning and swinging:
		if f==3:
			bank+=.34*sin(swing_dir*TAU*turns*u)
			drift=Vector2(6.*cos(TAU*turns*u),4.*sin(TAU*turns*u))
		else: bank+=swing_dir*TAU*u
	if double_cut and swinging: bank+=.6*cos(PI*u)
	if f==1 and cd("volley"): bank-=kick*(.12 if melee else .24)
	if spraying: bank+=.06*sin(now*46.)-.15
	if f==4 and swinging: drift.x+=21.*sin(PI*u)
	if not (swinging or dash or guard or kick or charge):
		breath=sin(floor(now*18.)/18.*[2.8,3.7,3.1,2.4,2.1][f])
		drift.y+=breath*[3.,5.,3.,4.,2.][f]
		bank+=.035*breath
		for side in [-1,1]:
			var port=pos+drift+Vector2(-34,side*(15+f*3+breath*2))
			pose_transform(port,side*(.18+.05*breath))
			plasma(1 if f==2 else 2,Vector2(-32,0),77+breath*15,13+3*f,c)
		pose_transform()
	if cd("inv")>0 or cd("eagle")>0 or shield: halo(pos,81,ICE if not shield else GOLD)
	if shield: drone(pos+Vector2(cos(now*3)*74,sin(now*3)*62))
	if cd("wake")>0:
		dash_wake(f)
		pose_transform()
	if ignition>0 and f==2:
		cast_pose(pos)
		return
	if ignition>0:
		plasma(5,pos,207,216,EMBER)
		pose_transform(pos+Vector2(48,-27),-1.5)
		plasma(1,Vector2.ZERO,147,55,EMBER)
		pose_transform()
	if cd("blaze")>0:
		for i in 21:
			var v=fposmod(i*0.38+now*(1+i%3),1)
			var q=pos+Vector2(sin(i*34.5)*64-v*27,50-v*104)
			halo(q,12*(1-v),EMBER)
			draw_line(q,q+Vector2(3,11*(1-v)),Color(GOLD,1-v),3,true)
	if f==4 and swinging:
		pose_transform(pos)
		fist_arm(u,swing_dir)
		pose_transform()
	var tint=Color("ff998c") if cd("hurt")>0 and int(now*18)%2 else Color.WHITE
	if f==2 and (swinging or charge>0) and not guard:
		var idx=roundi((sin(PI*u) if double_cut else pose_time(u))*5) if swinging else 1
		saber_pose(idx,pos+drift,bank,tint,0.41)
	elif f==3 and spinning and swinging and not guard:
		follow_through(f,fposmod(u*turns,1.),pos+drift,bank,tint)
	elif swinging and not guard and u<0.88:
		follow_through(f,u,pos+drift,bank,tint)
	else:
		var active=cd("skill")>0.12 or (f==1 and cd("volley")>0) or spraying
		var cell=5 if f==0 and charge>0 else f
		if cell==5: active=false
		var src=ATTACK_CELLS[cell] if active else FLIGHT_CELLS[cell]
		var pivot=ATTACK_PIVOTS[f] if active else FLIGHT_PIVOTS[cell]
		var tex=MOVES if active else ACE_SHEET
		var zoom=0.247 if f==0 else 0.287
		var row=-1
		if guard: row=0
		elif dash: row=1
		elif charge>0 and close_combat(): row=0
		elif cd("volley")>0 and f in [0,4]: row=2
		if row>=0:
			tex=STANCE
			src=stance_cell(f,row)
			pivot=STANCE_PIVOTS[row*5+f]
			zoom=[0.38,0.45,0.45,0.45,0.45][f]
		var dest=Rect2(src.position-pivot,src.size)
		if dash:
			for j in [3,2,1]:
				pose_transform(pos-pose_basis.basis_xform_inv(dash_dir)*j*29,bank,Vector2.ONE*zoom)
				draw_texture_rect_region(tex,dest,src,Color(c,0.34-j*0.08))
		pose_transform(pos+drift,bank,Vector2(1.+breath*.009,1.-breath*.018)*zoom)
		draw_texture_rect_region(tex,dest,src,tint)
		pose_transform()
	if swinging and not guard:
		if f==3 and spinning:
			# Draw the trailing water along the same angular path as the blade.
			var angle=swing_dir*TAU*(u*turns-.47)
			var fade=smoothstep(0.,.1,u)*(1.-smoothstep(.84,1.,u))
			pose_transform(pos,angle)
			for j in 24:
				var a=-swing_dir*j*.095
				var k=1.-j/24.
				var radius=swing_reach*(.94+.035*sin(a*6.+t*13.))
				var edge=Vector2.RIGHT.rotated(a)
				var prev=edge.rotated(-swing_dir*.10)*(swing_reach*(.94+.035*sin((a-swing_dir*.10)*6.+t*13.)))
				draw_line(edge*radius,prev,Color(FLOW,.49*k*fade),23*k,true)
				draw_line(edge*radius,prev,Color(ICE,k*fade),4*k,true)
				disc(edge*(radius-25*sin(j*7.)),k*3.,Color(WHITE,k*fade))
			plasma(2,Vector2(swing_reach*.64,0),swing_reach*.69,49,Color(FLOW,fade))
			plasma(14,Vector2(swing_reach*.84,0),swing_reach*.42,swing_reach*.58,Color(FLOW,fade))
			ln(61,0,swing_reach*.93,0,Color(WHITE,fade),2)
			pose_transform()
		else: slash(f,u)
	if spraying and not cd("attack") and not guard:
		pose_transform(pos)
		var length_px=(354.+8.*sin(17.*t))*smoothstep(0.,.085,spray_age)
		var wave=sin(t*14.)*4.
		var base=Vector2(49,0)
		for i in 12:
			var x=(i+1)/12.
			var tip=Vector2(49+x*length_px,x*x*(spray_lag*370.+wave))
			var h=Vector2(0,139)
			if length_px>1.: quad([base-h,tip-h,tip+h,base+h],16,EMBER,i/12.,x)
			base=tip
		plasma(4,Vector2(66,0),129,85,GOLD)
		for j in 22:
			var q=fposmod(t*2.6+j*.37,1.)
			var tip=Vector2(53+q*length_px,sin(j*41.+t*4.)*q*92+spray_lag*370*q*q)
			draw_line(tip,tip+Vector2(16,0),Color(GOLD,1-q),2)
		pose_transform()
	if f==3 and cd("hurt")>0: impact=maxf(impact,cd("hurt")/0.65)
	if guard or impact>0: defense(f,impact)
	if guarding:
		reset_view()
		var factor=guard_factor()
		var edge=GOLD if cd("parry") else Color(ICE,.22+.78*factor)
		for side in [-1,1]:
			var start=side*PI*.5
			ring(pos,67+impact*10,edge,1.5+2*factor,start-1.48*factor,start+1.48*factor)
		pose_transform()
	var muzzle=pos+Vector2([66,84,52,65,50][f],-5)
	if kick>0 and not guard:
		halo(muzzle,34*kick,c)
		spray(muzzle,c,45,1-kick,7,0,1.2)
	if f==3 and cd("volley")>0 and not swinging and not guard and not dash:
		for side in [-1,1]:
			var at=pos+Vector2(19+19*kick,side*(28+10*kick))
			pose_transform(at,-side*0.22)
			jet(Vector2(-14,0),FLOW,28,6,now)
			weapon_sprite(1,Vector2.ZERO,Vector2(39,39))
		pose_transform()
	if charge>0:
		if f==1 and melee:
			var guide_color=Color(JADE,.1+.35*charge)
			draw_dashed_line(pos+Vector2(94,0),pos+Vector2(1770,0),guide_color,1.6,18.)
			if charge>=.5:
				var width=lerpf(21.,34.,2.*charge-1.)
				for side in [-1,1]:
					draw_line(pos+Vector2(96,side*width),pos+Vector2(1760,side*width),Color(JADE,.27),1.3)
			ring(muzzle,32,JADE,3,-PI/2,-PI/2+charge*TAU)
			if charge>=.5: plasma(4,muzzle,119*charge,49*charge,JADE)
		if close_combat(): muzzle=pos+Vector2(33,-39)
		halo(muzzle,49*charge,c)
		for i in 13:
			var v=fposmod(i*0.34+now*2,1)
			var dir=Vector2.RIGHT.rotated(i*2.4+v)
			draw_line(muzzle+dir*(1-v)*54,muzzle+dir*(1-v)*43,Color(c,v),3,true)
		disc(muzzle,8*charge,WHITE if charge==1 else c)
		if charge==1: ln(muzzle.x-41,muzzle.y,muzzle.x+42,muzzle.y,Color(WHITE,0.7),1.5)

func ornaments():
	if cd("slip"):
		draw_set_transform(pos,dash_dir.angle())
		plasma(13,Vector2(-61,0),204,120,Color(MINT,minf(.83,cd("slip")*3)))
		reset_view()
	if cd("riposte"):
		plasma(11,pos,152,152,Color(GOLD,minf(.82,cd("riposte")*3)))
	if cd("enhanced"):
		plasma(4,pos,281,167,Color(WHITE,cd("enhanced")*1.85))
	if cd("swap_fx"):
		var k=cd("swap_fx")/.48
		var r=367-237*k
		var c=Color(ELEMENT[kit.form],k)
		if kit.form==2:
			for j in 7:
				draw_set_transform(pos,j*TAU/7+k*.54)
				plasma(1,Vector2(r*.33,0),r*.68,43,c)
			reset_view()
		else: plasma(11 if kit.form==4 else 10,pos,r,r,c)
	if cd("field"): plasma(6,pos,385,211,Color(FLOW,0.52))
	if cd("work"): drone(pos+Vector2(-73,-54+8*sin(t*7)))
	if cd("base"): plasma(5,pos,170,166,Color(GOLD,0.46))
	if cd("eagle"): plasma(6,pos,137,154,Color(JADE,0.76))
	if cd("shell"): plasma(6,pos,150,157,FLOW)
	if cd("tether"):
		draw_line(pos,boss,INK,4,true)
		draw_dashed_line(pos,boss,GOLD,2.5,11,true)
	if cd("commandeer"):
		draw_set_transform(pos+Vector2(-44,-51),PI)
		part(6,Vector2.ZERO,69)
		reset_view()
	if cd("combo_fx"):
		var u=1-cd("combo_fx")/0.55
		var src=FLIGHT_CELLS[linked_from]
		draw_set_transform(pos.lerp(boss,u)+Vector2(-64,-sin(PI*u)*100),0,Vector2.ONE*0.31)
		draw_texture_rect_region(ACE_SHEET,Rect2(src.position-FLIGHT_PIVOTS[linked_from],src.size),src,Color(1,1,1,1-u))
		reset_view()

const BULLET_TINT=[Color("ff214b"),Color("ff59ba"),Color("55f2ff"),Color("ffc42a")]
const DRONE_TINT={"fan":Color("ff9191"),"bloom":Color("ff8ce5"),"spiral":Color("6deaff"),
	"medic":Color("68ffac"),"sniper":Color("ffbd53"),"ram":Color("ff6242"),"pod":Color("ff5387")}

func draw_stamp(target,at):
	var remaining=target.get("expires",0.)-t
	if remaining<=0: return
	var f=target.stamp
	var c=Color(Kit.TINT[f]) if f else WINE
	disc(at,14,INK)
	ring(at,12,c,2.5,-PI/2,-PI/2+TAU*remaining/MARK_TIME)
	draw_set_transform(at,PI*.25)
	box(-5,-5,10,10,c)
	reset_view()
	if f!=kit.form: ring(at,16+sin(t*9.),WHITE,1.5)

func ordnance():
	for m in mobs:
		var c=Color("5899ff") if m.ally>0 else (GOLD if m.stun>0 else RED)
		if arena!=Arena.LEGACY:
			var role=m.role
			if not m.ally and not m.stun: c=DRONE_TINT[role]
			if m.warn and not m.stun and not m.ally:
				var end=m.p+m.vector*(494 if role=="ram" else 1590)
				draw_line(m.p,end,Color(c,.22),19)
				draw_dashed_line(m.p,end,c,2,13)
				if role=="sniper":
					var edge=m.vector.orthogonal()
					var width=9.+m.fire*21.
					for side in [-1,1]:
						var offset=edge*width*side
						draw_line(m.p+offset,end+offset,Color(c,.53),1.)
					if m.fire<.16: draw_line(m.p,end,Color(WHITE,.72),2.)
			var rushing=m.get("rush",0.)>0
			var locked=m.warn or rushing
			var bank=m.get("bank",0.)+.13*sin(t*4+m.slot)
			var face=-1 if m.p.x<pos.x else 1
			if m.ally>0:
				face=-1 if m.p.x<boss.x else 1
				for i in 3:
					var angle=-t*1.9+i*TAU/3.
					ring(m.p,42,c,3,angle,angle+1.48)
				draw_polyline(PackedVector2Array([m.p+Vector2(-11,-55),m.p+Vector2(0,-46),m.p+Vector2(11,-55)]),WHITE,3,true)
			if locked:
				bank=m.vector.angle()+PI
				face=1
			if m.stun: bank=.24*sin(t*31.)
			draw_set_transform(m.p,bank,Vector2(face,1))
			var flare=1.+.12*sin(t*33.+m.slot)
			if rushing: flare=2.6
			if m.stun: flare=.18
			plasma(2,Vector2(38*flare,0),89*flare,24,c)
			if m.warn:
				var charge=clampf(1.-m.fire/.76,0,1)
				plasma(4,Vector2(-32,0),36+76*charge,32+40*charge,c)
				ring(Vector2(-32,0),28-19*charge,WHITE,1.5)
			if role=="sniper":
				for side in [-1,1]:
					ln(-54,side*6,-17,side*12,INK,6)
					ln(-54,side*6,-17,side*12,c,2)
			if role=="pod":
				var pod_tex=preload("res://art/interceptor.png")
				draw_texture_rect_region(pod_tex,Rect2(-61,-15,122,30),Rect2(13,165,376,94),WHITE)
			else:
				part(7,Vector2.ZERO,99 if role in ["medic","ram"] else 78,c)
			if role=="medic" and not m.ally:
				ln(-12,0,12,0,MINT,6)
				ln(0,-12,0,12,MINT,6)
			plasma(4,Vector2.ZERO,57,53,c)
			reset_view()
			box(m.p.x-26,m.p.y-39,52,5,INK)
			box(m.p.x-25,m.p.y-38,50*maxf(0,m.hp/m.max_hp),3,c)
			if role in ["spiral","bloom"] and not m.ally:
				for j in 3: ring(m.p,31,c,2,m.angle+j*TAU/3,m.angle+j*TAU/3+.73)
			if m.fire<.56 and not m.ally:
				ring(m.p,28+20*m.fire,GOLD,2)
			continue
		draw_set_transform(m.p,sin(t*6+m.slot)*0.28)
		part(7,Vector2.ZERO,66,WHITE if m.ally>0 else Color("ffadaf"))
		plasma(4,Vector2.ZERO,32,32,c)
		ring(Vector2.ZERO,29,c,1.6)
		reset_view()
	for e in effects:
		var k=e.life/e.maxlife
		var c=Color(e.color,k)
		var r=e.r*(1-k*k)
		match e.kind:
			"resonance":
				var old=Color(Kit.TINT[e.from_form],k) if e.from_form else Color(WINE,k)
				plasma(11,e.p,2*r,2*r,old)
				ring(e.p,r,c,4*k)
				spray(e.p,old,122,1.-k,18)
				plasma(4,e.p,280*k,120*k,c)
			"detonation":
				plasma(5,e.p,2.6*r,2.6*r,c)
				plasma(4,e.p,531*k,355*k,Color(GOLD,k))
				ring(e.p,r,Color(GOLD,k),3)
				spray(e.p,GOLD,e.r,1-k,32)
			"embers": spray(e.p,e.color,e.r,1-k,15)
			"cleave":
				draw_set_transform(e.p,e.angle+0.76)
				plasma(12,Vector2.ZERO,e.r*1.75,142,c)
				draw_set_transform(e.p,e.angle-0.72)
				plasma(12,Vector2.ZERO,e.r*1.21,75,Color(WHITE,k))
				reset_view()
				spray(e.p,e.color,e.r*.9,1-k,22)
			"surge","counter":
				plasma(11 if e.kind=="counter" else 10,e.p,2*r,2*r,c)
			"sigil":
				plasma(11,e.p,r*2.5,r*2.5,c)
				plasma(4,e.p,254,163,c)
			"burst","nova","relay":
				plasma(5,e.p,r*2.46,r*2.46,c)
				spray(e.p,e.color,e.r,1-k,16)
			"jam": plasma(5,e.p+Vector2(r*0.48,0),r*1.22,r*1.78,c)
			"impact":
				spray(e.p,e.color,e.r,1-k,15)
				plasma(4,e.p,e.r*k*2.9,e.r*k*2,c)
			"repair_ray": draw_dashed_line(e.p,boss,c,3,9)
			"beam_trail": beam(e.trail,e.form,k)
			"ray":
				var axis=e.end-e.p
				draw_set_transform(e.p,axis.angle())
				plasma(3,Vector2(axis.length()*.5,0),axis.length(),49*k*e.r,c)
				ln(0,0,axis.length(),0,Color(WHITE,k),maxf(1,5*k*e.r))
				plasma(4,Vector2.ZERO,152*k*sqrt(e.r),101*k*sqrt(e.r),c)
				for side in [-1,1]:
					var y=side*(1.-k)*14
					ln(24,y,axis.length(),y,Color(e.color,k*.65),1.5)
				reset_view()
			"graze":
				ring(e.p,r,c,1.8)
			"heal":
				var p=e.p+Vector2(-48,-46-(1.-k)*58)
				draw_string(font,p+Vector2(2,2),"+"+str(roundi(e.r)),HORIZONTAL_ALIGNMENT_CENTER,96,23,Color(INK,k))
				draw_string(font,p,"+"+str(roundi(e.r)),HORIZONTAL_ALIGNMENT_CENTER,96,23,c)
			"number":
				var p=e.p+Vector2(0,-(1-k)*53)
				var size=24 if e.r<440 else 32
				draw_string(font,p+Vector2(2,2),str(e.r),HORIZONTAL_ALIGNMENT_CENTER,100,size,Color(INK,k))
				draw_string(font,p,str(e.r),HORIZONTAL_ALIGNMENT_CENTER,100,size,c)
	# Hostile rounds are always above friendly effects.
	for hostile in [false,true]:
		# Readable above friendly fire, never obscure incoming bullets.
		if hostile:
			reset_view()
			for m in mobs:
				if m.ally<=0 and m.hp>0: draw_stamp(m,m.p+Vector2(-39,-26))
			if arena!=Arena.SWARM and boss_hp>0:
				draw_stamp(boss_mark,boss+Vector2(-69,-66) if arena==Arena.ZEKE else boss+Vector2(-105,-80))
		for s in shots:
			if s.hostile!=hostile: continue
			if s.has("palette"):
				var tint=BULLET_TINT[s.palette]
				var diameter=s.radius*4
				draw_set_transform(s.p,s.v.angle())
				plasma(15,Vector2.ZERO,diameter,diameter,tint)
				reset_view()
				continue
			if s.kind in ["scarlet","flare","crescent","heatwave"]:
				var fire=s.kind in ["flare","heatwave"]
				var fade=clampf((FLARE_RANGE-s.get("distance",0.))/106.,0,1) if fire else 1.
				var color=EMBER if fire else (Color("db62ff") if hostile else Color("ff1749"))
				var h=(167 if fire else (115 if hostile else 98))*(.68+.32*fade)
				draw_set_transform(s.p,s.v.angle())
				if fire: weapon_sprite(3,Vector2(-37,0),Vector2(175,175),Color(WHITE,fade))
				plasma(14,Vector2(-h*.18,0),h*.87,h,Color(color,fade))
				plasma(4,Vector2.ZERO,h*.6,h*.37,Color(color,fade))
				reset_view()
				continue
			if s.kind in ["shot","seek","bolt","laser","cluster","gauntlet"]:
				bullet(s)
				continue
			draw_set_transform(s.p,s.v.angle())
			if hostile:
				var id=["orb","heavy","rocket","lance"].find(s.kind)
				var size=[34,54,72,65][id]
				var c=[RED,GOLD,EMBER,Color("da64ff")][id]
				plasma(2,Vector2(-size*0.73,0),size*1.96,size*0.62,c)
				draw_set_transform(s.p,s.v.angle()+PI)
				part(id,Vector2.ZERO,size)
				plasma(4,Vector2(-6,0),size*0.65,size*0.68,c)
			else:
				match s.kind:
					"fire","wave":
						var r=57 if s.kind=="fire" else 177
						var c=EMBER if r==57 else JADE
						for j in 16:
							var a=(j-8)*0.17
							var b=a+0.17
							var center=Vector2(-r,0)
							var p=Vector2.RIGHT.rotated(a)
							var q=Vector2.RIGHT.rotated(b)
							quad([center+p*r*0.29,center+p*r*1.13,center+q*r*1.13,center+q*r*0.29],1 if r==57 else 2,c)
					"return","anchor","shark":
						var anchor=s.kind=="anchor"
						if anchor: draw_line(Vector2.ZERO,(pos-s.p).rotated(-s.v.angle()),Color("ffc562aa"),2,true)
						jet(Vector2(-9,0),GOLD,82,16,t)
						part(10 if anchor else 11,Vector2.ZERO,62 if anchor else 78)
			reset_view()

