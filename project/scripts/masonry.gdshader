shader_type spatial;
// Mūra siena: 0 — laukakmeņi javā, 1 — sarkani ķieģeļi. Raksts ir ēkas vietējās koordinātās (metros), tāpēc nestiepjas.
uniform int kind = 0;
varying vec3 local;
varying vec3 face;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void vertex(){local=VERTEX;face=NORMAL;}
void fragment(){
	vec2 uv=abs(face.x)>0.5?local.zy:(abs(face.z)>0.5?local.xy:local.xz);
	vec3 colour;
	if(kind==1){
		vec2 size=vec2(0.26,0.077);
		float row=floor(uv.y/size.y);
		vec2 q=vec2(uv.x/size.x+0.5*mod(row,2.0),uv.y/size.y);
		vec2 f=fract(q);
		float mortar=clamp(step(f.x,0.045)+step(f.y,0.15),0.0,1.0);
		float tone=hash(floor(q));
		vec3 brick=mix(vec3(0.42,0.19,0.14),vec3(0.60,0.31,0.21),tone);
		colour=mix(brick,vec3(0.63,0.61,0.56),mortar);
	}else{
		vec2 q=uv/0.34;
		vec2 cell=floor(q);
		float near=9.0;
		float next=9.0;
		vec2 best=cell;
		for(int y=-1;y<=1;y++){
			for(int x=-1;x<=1;x++){
				vec2 c=cell+vec2(float(x),float(y));
				vec2 point=c+vec2(hash(c),hash(c+7.3));
				float d=distance(q,point);
				if(d<near){next=near;near=d;best=c;}else if(d<next){next=d;}
			}
		}
		float edge=smoothstep(0.03,0.13,next-near);
		vec3 stone=mix(vec3(0.34,0.34,0.33),vec3(0.62,0.59,0.54),hash(best+3.1));
		stone=mix(stone,vec3(0.56,0.41,0.36),step(0.78,hash(best+9.7))*0.6);
		colour=mix(vec3(0.70,0.68,0.62),stone*(0.9+0.2*hash(floor(q*9.0))),edge);
	}
	ALBEDO=colour;
	ROUGHNESS=0.93;
}
