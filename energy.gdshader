shader_type canvas_item;
render_mode unshaded;
uniform int sector = 0;
uniform float transit = 0.;
uniform float clock = 0.0;
varying vec4 ink;
// Procedural strips use X offsets of 2,4,...; native sprites retain the regular 0..1 UVs.
void vertex(){ ink=COLOR; }
float hash2(vec2 p){
	vec3 h=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+1.),f.x),f.y);
}
float turbulence(vec2 p){
	return noise(p)*0.57+noise(p*2.17-3.0)*0.29+noise(p*4.6)*0.14;
}
#include "res://deployment.gdshaderinc"
#include "res://atmosphere.gdshaderinc"
void fragment(){
	if(UV.x>=71.9){
		// Tail at x=0, head at x=1. Used for turbines, plasma wakes and sweeping blades.
		vec2 v=UV-vec2(72.,.5);
		float grain=noise(vec2(6.*v.x-clock*11.,v.y*30.));
		float d=abs(v.y+.12*(grain-.5)*(1.-v.x))/max(.025,v.x);
		float mask=smoothstep(0.,.7,v.x)*(1.-smoothstep(.85,1.,v.x));
		COLOR=vec4(mix(ink.rgb,vec3(1.),.88*exp(-30.*d)),ink.a*mask*(exp(-6.*d)*(.6+grain)+exp(-44.*d)));
	}else if(UV.x>=69.9){
		COLOR=skyline(UV-vec2(70.,0.),ink,transit);
	}else if(UV.x>=67.9){
		// Parting doors. The arch of light follows the silver tracery.
		vec2 uv=UV-vec2(68.,0.);
		float y=abs(uv.y-.38);
		float edge=1.19*ink.a-.13-abs(uv.x-.5)*2.+.1*cos(7.*y);
		float line=exp(-118.*abs(edge))+.24*exp(-22.*abs(edge));
		vec3 stone=texture(TEXTURE,uv).rgb*ink.rgb;
		COLOR=vec4(stone+line*vec3(.85,.73,1.),smoothstep(-.028,.001,edge));
	}else if(UV.x>=65.9){
		// Furnace jet, aligned to the locked attack line. Taper the tips of
		// individual tongues without shortening the live center of the jet.
		vec2 p=UV-vec2(66.,0.);
		float x=p.x;
		float y=p.y*2.-1.;
		float t=clock*6.1;
		float wave=.054*sin(25.*x-5.4*t)+.021*sin(58.*x-7.*t);
		y-=wave*(.5+x);
		float hot=turbulence(vec2(8.*x-t,4.*y+sin(x*15.-t)));
		float streak=noise(vec2(x*16.-2.4*t,y*11.));
		float tail=.93+.07*sin(12.*y-t*3.)+.085*streak;
		float width=.34+.17*smoothstep(.02,.68,x)+.31*(hot-.35);
		float edge=abs(y)/width+max(0.,x-tail)*6.+.17*streak;
		float tongue=1.-smoothstep(.89,1.04,edge);
		float heat=1.-smoothstep(.08,.96,edge-.25*hot);
		vec3 flame=mix(vec3(1.,.16,.035),vec3(1.,.68,.025),heat);
		flame=mix(flame,vec3(1.,1.,.76),smoothstep(.54,1.,heat));
		float sparks=.47*exp(-abs(y)*2.)*streak;
		float end=1.-smoothstep(.94,1.,x);
		COLOR=vec4(flame,clamp(tongue+sparks,0.,1.)*end);
	}else if(UV.x>=63.9){
		// Silver Castle: diamond panes light up and dissolve independently.
		vec2 uv=UV-vec2(64.,0.);
		vec4 sprite=texture(TEXTURE,uv);
		vec2 grid=uv*vec2(73.,33.);
		float cell=hash2(floor(vec2(grid.x-grid.y,grid.x+grid.y)));
		float level=1.18*ink.a-.07-.48*cell-.52*(1.-fract(uv.y*2.));
		float edge=1.-smoothstep(.02,.15,level);
		vec3 pigment=mix(sprite.rgb,ink.rgb+.34,edge);
		COLOR=vec4(pigment,smoothstep(.105,.87,sprite.a)*smoothstep(-.06,.02,level));
	}else if(UV.x>=61.9){
		// A shallow water lens. Heights are compressed by the drawing transform.
		vec2 p=(UV-vec2(62.,0.))*2.-1.;
		float r=length(p);
		float theta=atan(p.y,p.x);
		float ripple=.017*sin(theta*6.+clock*3.)+.011*sin(theta*11.-clock*4.);
		float d=r+ripple;
		float lace=turbulence(8.*p+clock*.73);
		float foam=exp(-49.*abs(d-.81))+.44*exp(-73.*abs(d-.93));
		float groove=pow(.5+.5*cos(41.*d+3.*theta+lace*6.-clock*6.),5.);
		float pool=1.-smoothstep(.76,.86,d);
		vec3 water=mix(vec3(.033,.06,.34),ink.rgb,clamp(.33+groove*.36+lace*.64,0.,1.));
		COLOR=vec4(water+foam,ink.a*min(1.,pool*(.36+lace*.49)+foam));
	}else if(UV.x>=59.9){
		// Nacre, with a cool reflected rim and a pair of moving highlights.
		vec2 p=(UV-vec2(60.,0.))*2.-1.;
		float r=length(p);
		vec3 n=vec3(p,sqrt(max(0.,1.-r*r)));
		float lum=clamp(dot(n,vec3(-.38,-.53,.75)),0.,1.);
		vec3 glaze=.5+.5*cos(vec3(0.,2.1,4.2)+n.z*7.+p.y*2.+clock*2.);
		vec3 pearl=mix(ink.rgb,glaze,.31)*(.62+.72*lum);
		pearl+=vec3(.3,.27,.21)*pow(lum,3.)+.74*pow(1.-n.z,3.);
		pearl+=1.1*exp(-56.*dot(p+vec2(.33,.44),p+vec2(.33,.44)));
		pearl+=.55*exp(-22.*abs(r-.82))*smoothstep(-.1,.8,p.y);
		COLOR=vec4(pearl,ink.a*(1.-smoothstep(.94,1.,r)));
	}else if(UV.x>=57.9){
		// Wipe only the inked silhouette of this pose. Ripples cross
		// the two atlas rows in local coordinates, independent of scale.
		vec2 uv=UV-vec2(58.,0.);
		vec4 sprite=texture(TEXTURE,uv);
		float y=fract(uv.y*2.);
		float wave=turbulence(uv*vec2(79.,39.)+vec2(clock*.96,clock*2.1));
		float level=mix(-.21,1.23,ink.a)-y+.18*(wave-.5)+.04*sin(uv.x*134.+clock*7.);
		float foam=1.-smoothstep(.01,.105,abs(level));
		float core=1.-smoothstep(.01,.28,level);
		vec3 dye=mix(sprite.rgb,ink.rgb,core*.86)+foam*vec3(.76,.94,1.);
		COLOR=vec4(dye,smoothstep(.105,.87,sprite.a)*smoothstep(-.016,.03,level));
	}else if(UV.x>=55.9){
		vec4 sprite=texture(TEXTURE,UV-vec2(56.,0.));
		sprite.a=smoothstep(.105,.87,sprite.a);
		COLOR=sprite*ink;
	}else if(UV.x>=53.9){
		vec2 p=UV-vec2(54.,0.);
		float t=clock*.45;
		float shaft=p.x+p.y*.21;
		float rays=pow(.5+.5*sin(56.*shaft+1.6*sin(shaft*33.-t)),5.);
		rays+=pow(.5+.5*sin(117.*shaft+t),7.)*.35;
		vec2 q=vec2(p.x*21.,p.y*31.);
		q+=sin(q.yx*1.34-t)+sin(q*1.15+t);
		float lace=pow(1.-abs(.48*sin(q.x-t)+.5*sin(q.y+t)),11.);
		float a=.23*rays*pow(1.-p.y,2.)+.14*lace*smoothstep(.4,1.,p.y);
		COLOR=vec4(ink.rgb,a*ink.a);
	}else if(UV.x>=51.9){
		// The beam has a dark spine, twisting braid and two turbulent filaments.
		vec2 p=UV-vec2(52.,0.);
		float y=abs(p.y*2.-1.);
		float n=turbulence(vec2(p.x*33.-clock*19.,p.y*6.));
		float edge=abs(y-.7-(n-.5)*.24);
		float glow=exp(-edge*22.);
		float braid=exp(-abs(y-.61*abs(sin(p.x*32.-clock*18.)))*52.);
		vec3 c=mix(vec3(.028,.0,.069),vec3(.41,.025,.8),y*y+.22*n);
		c+=glow*vec3(1.,.63,1.)+.32*braid*vec3(.69,.11,.97);
		COLOR=vec4(c,ink.a*(1.-smoothstep(.69,1.,y)));
	}else if(UV.x>=49.9){
		vec2 p=(UV-vec2(50.,0.))*2.-1.;
		float r=length(p);
		float ang=atan(p.y,p.x);
		float k=ang+clock*3.+r*13.;
		float n=turbulence(vec2(cos(k),sin(k))*4.+r*12.);
		float gas=exp(-abs(r-.53)*7.)*n*1.64;
		float rim=exp(-abs(r-.49)*88.);
		vec3 c=vec3(.45,.045,1.)*gas+vec3(1.,.65,.97)*rim;
		c+=vec3(.31,.01,.44)*exp(-abs(r-.72)*20.)*n;
		c*=smoothstep(.452,.49,r);
		COLOR=vec4(c,ink.a*min(1.,(1.-smoothstep(.49,.57,r))+gas+rim)*(1.-smoothstep(.75,1.,r)));
	}else if(UV.x>=47.9){
		// Through the looking glass: flooded chessboard and falling encrypted files.
		vec2 uv=UV-vec2(48.,0.);
		vec2 p=uv-.5;
		p.x*=1.79;
		float haze=turbulence(vec2(2.3*p.x+clock*.03,3.*p.y)+.6);
		vec3 color=mix(vec3(.018,.012,.063),vec3(.147,.068,.237),haze);
		float a=exp(-abs(p.y-.126)*7.);
		color+=ink.rgb*a*(.125+.22*haze);
		vec2 wall=p*vec2(8.,6.);
		wall=vec2(wall.x+wall.y,wall.x-wall.y);
		color+=vec3(.042,.014,.051)*(1.-step(1.,mod(floor(wall.x)+floor(wall.y),2.)));
		vec2 data=vec2(uv.x*107.,uv.y*76.);
		data.y-=clock*(1.+4.*hash2(vec2(floor(data.x),5.)));
		color+=ink.rgb*step(.959,hash2(floor(data)))*.16*step(fract(data.y),.51);
		float h=max(.001,p.y-.124);
		vec2 plane=vec2(p.x/h*1.5,.94/h+clock*.38);
		float aa=min(.49,fwidth(plane.y)*.39);
		vec2 tile=smoothstep(vec2(.5-aa),vec2(.5+aa),fract(plane*.5));
		float board=abs(tile.x-tile.y);
		vec3 floor_col=mix(vec3(.046,.012,.087),vec3(.18,.089,.265),board);
		floor_col+=ink.rgb*(a*.45+.11*exp(-abs(p.x-.36)*5.));
		color=mix(color,floor_col,smoothstep(.0,.11,h));
		color+=ink.rgb*.19*exp(-h*21.)*step(.124,p.y);
		COLOR=vec4(color*(1.-.46*dot(p,p)),1.);
	}else if(UV.x>=45.9){
		// Project the honeycomb across a curved barrier, leaving the reactor visible.
		vec2 p=((UV-vec2(46.,0.))*2.-1.)*1.09;
		float r=length(p);
		float z=sqrt(max(0.,1.-dot(p,p)));
		vec2 q=p*(7.1-2.4*z)+vec2(.18*clock,0.);
		vec2 pitch=vec2(1.,1.73205);
		vec2 a=mod(q,pitch)-pitch*.5;
		vec2 b=mod(q+pitch*.5,pitch)-pitch*.5;
		vec2 cell=abs(dot(a,a)<dot(b,b)?a:b);
		float edge=max(cell.x,dot(cell,vec2(.5,.866025)));
		float web=smoothstep(.465,.5,edge);
		float band=exp(-17.*abs(p.y-.24*z+1.55-3.1*fract(.32*clock)));
		float fresnel=pow(1.-z,2.);
		float rim=exp(-abs(r-.995)*94.);
		float highlight=pow(max(0.,dot(vec3(p,z),vec3(-.51,-.68,.526))),38.);
		float opacity=.10+.43*fresnel+web*(.12+.22*r+.34*band)+.18*band+.52*rim+.42*highlight;
		vec3 tint=mix(vec3(.18,.39,.94),ink.rgb,.26+.59*r+.22*band);
		tint+=vec3(.54,.3,.2)*(rim+highlight+.28*web);
		COLOR=vec4(tint,ink.a*min(1.,opacity)*(1.-smoothstep(1.,1.072,r)));
	}else if(UV.x>=43.9){
		// The ascending limb of the planet, backlit by the microwave array.
		vec2 uv=UV-vec2(44.,0.);
		vec2 p=uv*vec2(1.78,1.);
		float h=length(p-vec2(1.54,4.35))-3.69;
		float v=turbulence(p*4.+vec2(clock*.025,0.));
		float mist=turbulence(p*vec2(5.,12.)-clock*.012+v);
		vec3 sky=mix(vec3(.018,.017,.092),vec3(.24,.14,.40),uv.y+v*.31);
		sky+=ink.rgb*mist*mist*.45;
		vec2 grid=p*185.;
		float seed=hash2(floor(grid));
		float d=length(fract(grid)-.5);
		sky+=vec3(.78,.83,1.)*step(.986,seed)*(1.-smoothstep(.01,.24,d))*(.64+.32*sin(clock*2.+seed*807.));
		vec3 ground=mix(vec3(.015,.042,.135),vec3(.18,.25,.5),mist);
		ground+=vec3(.94,.62,.34)*smoothstep(.56,.79,noise(p*vec2(140.,410.))*mist)*.65;
		vec3 col=mix(ground,sky,smoothstep(-.005,.005,h));
		col+=(ink.rgb*.48+vec3(.12,.19,.34))*exp(-abs(h)*12.)*(.36+mist);
		col+=vec3(.65,.71,1.)*exp(-abs(h)*196.);
		COLOR=vec4(col,1.);
	}else if(UV.x>=41.9){
		COLOR=vec4(lobby(UV-vec2(42.,0.),clock),1.);
	}else if(UV.x>=39.9){
		COLOR=vec4(deploy(UV-vec2(40.,0.),ink.rgb),ink.a);
	}else if(UV.x>=1.9){
		float kind=floor((UV.x+0.01)/2.0);
		vec2 uv=vec2(UV.x-kind*2.0,UV.y);
		vec2 p=uv*2.-1.;
		float t=clock;
		vec3 c=ink.rgb;
		float a=1.;
		float d=length(p);
		if(kind<1.5){
			// Heat advection along the direction of travel. Thin orange edge and white core.
			float n=turbulence(vec2(uv.x*4.-t*6.,uv.y*6.+t*0.9));
			float width=pow(max(0.,uv.x),0.65);
			float h=width*(0.25+1.05*n)-abs(p.y+(n-0.5)*(1.-uv.x));
			a=smoothstep(-0.085,0.14,h)*(1.-smoothstep(0.88,1.01,uv.x))*smoothstep(0.,0.16,uv.x);
			a*=1.-smoothstep(.78,1.,abs(p.y));
			c=mix(c*0.78,vec3(1.,0.68,0.025),smoothstep(0.03,0.33,h));
			c=mix(c,vec3(1.,1.,0.82),smoothstep(0.29,0.63,h));
		}else if(kind<2.5){
			float n=turbulence(vec2(uv.x*3.8-t*4.,uv.y*4.));
			float y=abs(p.y+0.26*sin(uv.x*15.-t*15.)*(1.-uv.x));
			float line=abs(y-0.55*(1.-uv.x));
			a=(exp(-4.*y)+0.77*exp(-24.*line)+0.27*n)*smoothstep(0.,0.54,uv.x)*(1.-smoothstep(0.85,1.,uv.x));
			a*=1.-smoothstep(.57,1.,abs(p.y));
			c=mix(c,vec3(1.),smoothstep(0.56,1.,a));
		}else if(kind<3.5){
			// Plasma gun with twin counter-rotating filaments.
			float n=noise(vec2(uv.x*14.+t*11.,p.y*9.));
			float h=abs(p.y)/mix(.16,1.,smoothstep(0.,.052,uv.x));
			float e=abs(h-0.41-0.12*sin(uv.x*37.-t*18.));
			float f=1.-smoothstep(0.18,0.38,h+n*0.1);
			a=clamp(f+0.96*exp(-37.*e)+1.25*(1.-h)*(0.5+n),0.,1.);
			a*=1.-smoothstep(.74,1.,h);
			c=mix(c,vec3(1.),f*0.93+0.07*n);
		}else if(kind<4.5){
			// Reactor, charge glow and muzzle ignition.
			float ray=exp(-42.*abs(p.y))*pow(max(0.,1.-abs(p.x)),1.45);
			a=clamp(1.16*pow(max(0.,1.-d),2.)+ray,0.,1.);
			c=mix(c,vec3(1.),smoothstep(0.36,0.95,a));
		}else if(kind<5.5){
			float angle=atan(p.y,p.x+0.00001);
			float n=noise(vec2(cos(angle),sin(angle))*9.+d*4.-t*5.);
			float r=abs(d-0.70+(n-0.5)*0.22);
			a=(1.-smoothstep(0.72,1.,d))*(exp(-10.*r)+n*0.43);
			c=mix(c,vec3(1.),exp(-32.*r));
		}else if(kind<6.5){
			vec2 h=p*vec2(5.2,3.);
			vec2 q=min(abs(fract(h)-0.5),vec2(1.));
			float tile=min(length(q),length(abs(fract(h+0.5)-0.5)));
			float rim=pow(min(d,1.),3.);
			a=(1.-smoothstep(.94,1.,d))*(0.28+0.45*rim+0.13*sin(t*9.-d*27.)+0.38*smoothstep(.32,.35,tile));
			c=mix(c,vec3(0.84,1.,1.),0.78*rim);
		}else if(kind>18.5){
			// Two pressure fronts travelling with the vector projectile.
			float arch=1.-p.y*p.y;
			float x=p.x-.59+1.34*p.y*p.y;
			float n=noise(vec2(p.y*10.,x*5.-t*8.));
			float f=exp(-51.*abs(x))+.83*exp(-75.*abs(x+.31*arch));
			float flow=(.22+.3*n)*exp(-4.*abs(x+.23))+.29*exp(-48.*abs(x+.12));
			a=(f+flow)*smoothstep(0.,.35,arch)*smoothstep(-1.,-.77,p.x);
			c=mix(c,vec3(.95,1.,.8),min(f,1.));
		}else if(kind>17.5){
			// Ignition curls around the rim before it breaks into filaments.
			float phase=atan(p.y,p.x+.00001);
			float turn=phase*4.+d*9.-t*14.;
			float n=turbulence(p*6.+vec2(cos(turn),sin(turn))-t*2.);
			float rim=d-.73+.12*(n-.5)+.055*sin(turn);
			float edge=exp(-58.*abs(rim));
			float heat=smoothstep(.14,.68,n+.23*cos(turn))*exp(-9.*abs(rim+.075));
			a=(edge+1.7*heat+.56*exp(-24.*abs(rim-.095)))*(1.-smoothstep(.91,1.,d));
			c=mix(vec3(1.,.045,.01),vec3(1.,.69,.035),smoothstep(.09,.6,heat+edge));
			c=mix(c,vec3(1.,1.,.85),smoothstep(.47,1.,edge+.42*heat));
		}else if(kind>16.5){
			// Sonar fronts travel through a lattice. The clipped edge is the intercept radius.
			vec2 grid=p*vec2(12.,6.9282);
			vec2 a1=abs(fract(grid)-.5)*vec2(1.,1.73205);
			vec2 a2=abs(fract(grid+.5)-.5)*vec2(1.,1.73205);
			vec2 cell=dot(a1,a1)<dot(a2,a2)?a1:a2;
			float hex=smoothstep(.45,.497,max(cell.x,dot(cell,vec2(.5,.866025))));
			float scan=fract(2.8*d-t*2.6);
			float edge=smoothstep(.72,1.,d);
			float wave=exp(-21.*scan)+exp(-77.*(1.-scan));
			a=.048+.22*edge+(.08+.12*edge)*hex+.21*wave;
			a*=1.-smoothstep(.989,1.,d);
			c=mix(c,vec3(.85,1.,1.),edge*.44+.46*wave);
		}else if(kind>15.5){
			// Advect the flame front away from the barrel, widening into a cone.
			float x=uv.x;
			float distortion=turbulence(vec2(x*5.-t*9.,p.y*4.+t*.8));
			float billow=turbulence(vec2(x*11.-t*15.,p.y*7.+distortion*4.));
			float curl=sin(9.*x-t*13.+distortion*3.)+.54*sin(21.*x-t*20.);
			float rim=abs(p.y+x*(.42*(distortion-.5)+.12*curl))/(.12+x*(.78+.09*sin(t*22.-x*8.)));
			float temp=1.-rim-.64*x+.85*(distortion-.35)+.48*(billow-.5);
			a=smoothstep(-.14,.21,temp)*smoothstep(0.,.06,x)*(1.-smoothstep(.71,1.,x+.32*(.5-billow)+.07*curl));
			a*=1.-smoothstep(.87,1.,x);
			a*=1.-smoothstep(.85,1.,abs(p.y));
			c=mix(vec3(1.,.07,.018),vec3(1.,.69,.03),smoothstep(.14,.62,temp));
			c=mix(c,vec3(1.,1.,.88),smoothstep(.58,1.,temp));
		}else if(kind>14.5){
			// Bright pellet, black keyline, translucent halo. Diameter of the core is the grazing boundary.
			float r=length(p*vec2(.92,1.06));
			float edge=smoothstep(.46,.57,r);
			float halo=exp(-7.*max(0.,r-.62))*(1.-smoothstep(.75,1.,r));
			vec3 shell=mix(vec3(1.),c,smoothstep(.12,.42,r));
			shell=mix(shell,vec3(.08,.025,.15),edge);
			c=mix(shell,c,smoothstep(.59,.71,r));
			a=1.-smoothstep(.59,.71,r)+.44*halo;
		}else if(kind>13.5){
			// A tapered crescent, hot inner edge and turbulent trailing filaments.
			float h=1.-p.y*p.y;
			float x=p.x-.53+1.28*p.y*p.y;
			float tip=abs(x)/max(.02,h);
			float eddy=turbulence(vec2(p.x*7.+t*12.,p.y*8.));
			float tail=exp(-3.*abs(x))*(1.-smoothstep(-.21,.02,x));
			a=(exp(-7.*tip)*2.+tail*eddy*1.55+.66*exp(-34.*abs(x+.26*h)))
				*smoothstep(0.,.24,h)*smoothstep(-1.,-.72,p.x);
			c=mix(c,vec3(1.,.96,.9),exp(-9.*tip));
		}else if(kind>12.5){
			// Compressed air rolls off each side of the dash.
			float f=uv.x;
			float line=abs(abs(p.y)-.68*(1.-f)-.08*sin(f*13.-t*18.));
			a=(exp(-45.*line)+.36*exp(-11.*line)+.21*exp(-5.*abs(p.y)))
				*smoothstep(.0,.42,f)*(1.-smoothstep(.75,1.,f));
			c=mix(c,vec3(1.),exp(-54.*line));
		}else if(kind>11.5){
			// Split diagonal incision and secondary sparks.
			float taper=1.-abs(p.x);
			float y=abs(p.y+sin(uv.x*3.14)*.14);
			float line=exp(-21.*y/max(.06,taper));
			float side=abs(y-.31*taper);
			a=2.4*line+taper*(.54*exp(-4.*y)+exp(-43.*side)*noise(p*13.+t));
			c=mix(c,vec3(1.),min(1.,line*2.));
		}else if(kind>10.5){
			float turn=atan(p.y,p.x+.00001)/6.283185;
			float ramp=fract(turn*12.-t*1.8);
			float plate=step(.11,ramp)*(1.-smoothstep(.06,.069,abs(d-.7)));
			float ticks=step(.64,fract(turn*48.+t*2.))*(1.-smoothstep(.013,.025,abs(d-.88)));
			a=.8*plate+.75*ticks+exp(-91.*abs(d-.56));
			c=mix(c,vec3(1.),.72*plate*ramp);
		}else if(kind>9.5){
			float theta=atan(p.y,p.x+.00001);
			float whirl=theta*3.+d*7.-t*14.;
			float ridge=abs(d-.67-.12*sin(whirl));
			float foam=noise(p*18.-t*3.);
			a=(exp(-49.*ridge)+.58*exp(-8.*ridge)*foam+.46*exp(-74.*abs(d-.87)))*(1.-smoothstep(.89,1.,d));
			c=mix(c,vec3(.94,1.,1.),exp(-69.*ridge));
		}else if(kind>8.5){
			// Twin wave crests along the length of Shizuku's slash.
			float swell=sin(uv.x*16.-t*12.)*.06;
			float ridge=abs(uv.y-.79-swell);
			float spray=noise(uv*vec2(22.,11.)+t);
			a=smoothstep(.0,.51,uv.x)*(exp(-39.*ridge)+.67*exp(-23.*abs(ridge-.11))+
				.66*spray*smoothstep(.23,.75,uv.y))*(1.-smoothstep(.90,1.,uv.y));
			c=mix(vec3(.015,.23,.9),vec3(.12,.97,1.),spray);
			c=mix(c,vec3(1.),exp(-41.*ridge));
		}else{
			// Ribbon runs from oldest to newest on X. Y goes from hilt to tip.
			float n=turbulence(vec2(uv.x*8.-t*4.,uv.y*8.+t*0.6));
			float ridge=uv.y-0.76+0.34*(n-0.45)*(1.-uv.x);
			float hot=1.-smoothstep(0.0,0.19,abs(ridge));
			a=smoothstep(0.,0.78,uv.x+n*0.68-0.39)*smoothstep(0.,0.31,uv.x)*smoothstep(0.,0.35,uv.y)*(1.-smoothstep(0.72+0.2*n,1.,uv.y));
			if(kind<7.5){
				c=mix(vec3(.91,.055,.01),vec3(1.,.67,.035),smoothstep(.29,.78,n*.63+hot*.64));
				a*=smoothstep(.27,.66,n+uv.x*0.38);
			}else{a*=0.33+0.72*hot+0.24*n;}
			c=mix(c,vec3(1.,1.,.93),smoothstep(.68,1.,hot));
		}
		COLOR=vec4(c,clamp(a,0.,1.)*ink.a);
	}
}
