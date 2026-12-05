shader_type spatial;
uniform bool moss_only = false;
uniform float pale = 0.0; // 1 — gaišs laukakmens (granīts), 0 — tumšs klints bluķis
varying vec3 world;
float hash(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise(vec3 p){vec3 i=floor(p);vec3 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;}
void fragment(){float n=noise(world*5.)*.6+noise(world*27.)*.3+noise(world*110.)*.1;float moss=smoothstep(.42,.7,noise(world*2.));vec3 rock=mix(vec3(.12,.13,.12),vec3(.42,.43,.38),n);rock=mix(rock,rock*1.7+vec3(.10,.09,.08),pale);ALBEDO=mix(rock,mix(vec3(.055,.085,.025),vec3(.20,.25,.09),n),moss_only?1.:moss*.85);ROUGHNESS=.91;}
