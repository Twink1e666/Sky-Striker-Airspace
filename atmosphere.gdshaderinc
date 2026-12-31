// Two depths of city lights below the cloud deck. The silhouettes are keyed to
// blocks, so perspective and speed stay consistent when the camera moves.
vec3 district(vec3 light, vec2 p, float seed, vec3 lamp, float depth){
	float n=floor(p.x);
	float h=hash2(vec2(n,seed));
	float windows=hash2(floor(p*vec2(11.,65.)));
	float x=abs(fract(p.x)-.5);
	float y=p.y+.20*h;
	float edge=.12*step(.29,x)+.036*step(.38,x)+.065*step(.12,x)*step(.7,h);
	float body=smoothstep(edge-.004,edge+.004,y);
	float glass=step(.6,windows)*step(.37,fract(p.x*11.))*step(.67,fract(p.y*65.));
	float stripes=step(.81,h)*step(.965,fract(y*9.));
	vec3 tower=vec3(.034,.043,.11)+lamp*(.03+.095*h+.076*step(.31,x)+.24*glass+.23*stripes);
	return mix(light,tower,depth*body);
}

vec4 skyline(vec2 uv,vec4 dye,float tm){
	vec2 p=vec2(uv.x*1.778,uv.y);
	vec3 c=dye.rgb;
	// The active chapter is material-local. Do not encode a scene number
	// in the red or green channels of ordinary sprites.
	if(sector<3){
		float haze=noise(p*vec2(3.,7.)+vec2(.025*tm,0.));
		vec3 sky=mix(c*.24,c,smoothstep(.22,.98,p.y)*(.79+.29*haze));
		if(sector==1){
			float fog=turbulence(p*vec2(3.2,5.1)+tm*.037);
			float cap=1.-smoothstep(.18,.67,uv.y+.29*(fog-.56));
			sky=mix(sky,vec3(.028,.045,.135)+c*fog*.22,cap);
			sky+=c*pow(max(0.,fog),4.)*.48;
		}
		vec3 lamps=mix(c,vec3(1.,.68,.42),.38);
		float h=sector==0 ? .96 : .89;
		sky=district(sky,vec2(p.x*29.+tm*.22,p.y-h+.05),5.,lamps,.50);
		sky=district(sky,vec2(p.x*16.+tm*.47,p.y-h-.027),3.,lamps,.83);
		sky+=vec3(1.,.66,.57)*.07*exp(-36.*abs(p.y-.82+.03*haze));
		return vec4(sky,dye.a*smoothstep(sector==1 ? -.4 : .38,.85,p.y+.17)+.42*float(sector==1)*(1.-smoothstep(.15,.65,p.y)));
	}
	// Flooded turbine hall. Rays sweep down past support columns at three depths.
	if(sector<6){
		vec2 d=p-vec2(.91,.49);
		float beam=p.x+p.y*.325+.029*sin(.47*tm);
		float light=.53+.28*sin(beam*15.)+.12*sin(beam*31.+1.8)+.07*cos(beam*93.);
		float bay=fract(p.x*3.+tm*.045);
		float pillar=1.-smoothstep(.08,.096,abs(bay-.5));
		float mist=noise(p*vec2(6.,3.)+vec2(.014*tm,0.));
		vec3 air=vec3(.035,.053,.125)+c*(.32+.22*mist-.29*dot(d,d));
		air*=1.-.41*pillar;
		air+=c*(.22*light*(1.-p.y)+.074*step(.928,fract(bay*4.)));
		if(sector==5){
			float radius=length(d*vec2(.88,1.23));
			float track=fract(radius*6.+.075*tm);
			float gap=abs(fract(atan(d.y,d.x)*5.093+.5)-.5);
			air+=c*(.102*step(.95,track)+.04*step(.48,gap)) * smoothstep(.25,.67,radius);
		}
		air*=1.-.5*smoothstep(.46,.95,length(d));
		return vec4(air,dye.a);
	}
	// Limb of the planet seen from the orbital platform.
	float y=uv.y+.12-.37*pow(abs(p.x-.7),2.);
	float edge=y-.77;
	float land=noise(vec2(p.x,2.*uv.y)*8.+.012*tm);
	vec3 earth=vec3(.024,.079,.20)+vec3(.18,.37,.55)*smoothstep(.36,.91,land);
	earth+=c*.52*exp(-31.*abs(edge))+vec3(.58,.77,1.)*.47*exp(-152.*abs(edge));
	return vec4(earth,smoothstep(-.08,.002,edge)*dye.a);
}
