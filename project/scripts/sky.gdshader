shader_type sky;
uniform vec3 sun_direction=vec3(0.,1.,0.);
uniform vec3 moon_direction=vec3(0.,-1.,0.);
uniform float moon_phase=0.;
uniform vec3 moon_light_direction=vec3(0.,1.,0.);
uniform float cloud_cover=1.0;
uniform float daylight=1.;
uniform float direct_visibility=0.;
uniform float clock_seconds=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void sky(){
 vec3 d=normalize(EYEDIR);
 vec3 base=mix(vec3(.012,.02,.04),mix(vec3(.48,.57,.64),vec3(.17,.34,.51),max(d.y,0.)),daylight);
 float solar=dot(d,sun_direction);
 if(cloud_cover<.55 && direct_visibility>.01 && sun_direction.y>0.)base+=vec3(1.,.8,.5)*smoothstep(.99985,.99997,solar)*daylight*direct_visibility;
 vec3 right=normalize(cross(vec3(0,1,0),moon_direction));
 vec3 up=cross(moon_direction,right);
 vec2 disk=vec2(dot(d,right),dot(d,up))/.006;
 float radius=dot(disk,disk);
 if(cloud_cover<.55 && direct_visibility>.01 && moon_direction.y>0. && dot(d,moon_direction)>.9998 && radius<1.){
  vec3 normal=right*disk.x+up*disk.y-moon_direction*sqrt(1.-radius);
  float lit=max(dot(normal,moon_light_direction),0.);
  base+=vec3(.72,.78,.84)*lit;
 }
 vec2 p=d.xz/max(.1,d.y)*2. + vec2(clock_seconds*.00009,0.);
 float n=noise(p)*.55+noise(p*2.)*.28+noise(p*4.)*.17;
 float c=smoothstep(1.-cloud_cover-.16,1.-cloud_cover+.18,n);
 vec3 cloud=mix(vec3(.035,.045,.065),vec3(.58,.63,.65),daylight)*(0.85+n*.2);
 base=mix(base,cloud,c*step(0.,d.y));
 if(d.y<0.)base=mix(vec3(.025,.035,.024),vec3(.22,.27,.24),daylight);
 if(cloud_cover>=.55 && d.y>=0.)base=cloud;
 COLOR=base;
}
