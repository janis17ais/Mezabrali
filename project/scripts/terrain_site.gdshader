shader_type spatial;
// Vēsturiskās misijas apvidus zeme: ceļi, mežs, pļavas un pagalmi nāk no maskas tekstūras (site.gd, bake_mask()).
// R — ceļš, G — mežs, B — pagalms vai krasts. Krāsas — vasaras beigas.
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_normal:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D soil_rough:filter_linear_mipmap,repeat_enable;
uniform sampler2D mask : filter_linear;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 world_origin = vec2(0.0);
uniform vec2 world_size = vec2(1.0);
uniform float snow_amount = 0.0;
uniform float wetness = 0.0;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec3 dirt=texture(soil,UV).rgb;
 vec4 zones=texture(mask,(world.xz-world_origin)/world_size);
 float patch=sin(world.x*.043+sin(world.z*.031)*2.)*cos(world.z*.037+cos(world.x*.029)*2.)*.5+.5;
 vec3 meadow=mix(vec3(.27,.36,.12),vec3(.45,.44,.19),patch)*(0.8+0.5*dirt.r);
 vec3 floor_=mix(dirt*vec3(.80,.86,.62),vec3(.12,.20,.075),smoothstep(.35,.8,patch)*.6);
 // Sūnas sila dziļumā (maskas A kanāls mežā; site.gd, bake_mask()).
 // Sūnu sega: fotogrāfiska sūnu tekstūra divos mērogos (lai neredz atkārtošanos); vietām paliek skuju nobiras.
 vec3 moss=mix(texture(moss_tex,world.xz*.37).rgb,texture(moss_tex,world.zx*.083+vec2(.37,.11)).rgb,.4);
 float litter=smoothstep(.72,.95,sin(world.x*.19+cos(world.z*.13)*2.)*cos(world.z*.17+sin(world.x*.11)*2.)*.5+.5);
 float mossy=zones.a*zones.g*(1.-litter*.8);
 floor_=mix(floor_,moss,mossy);
 vec3 base=mix(meadow,floor_,zones.g);
 // Augusta lauki (site.gd, field_kind()): 0,5 — nenopļauta labība, 1 — rugaine ar vagām.
 vec3 grain=vec3(.62,.50,.22)*(0.8+0.4*dirt.r);
 vec3 stubble=vec3(.60,.53,.33)*(0.75+0.4*dirt.r)*(0.9+0.1*sin((world.x+world.z*.35)*5.0));
 float open=1.0-zones.g;
 // Uzarts lauks: brūna, kunkuļaina zeme ar vagām ik pa 0,75 m (gaišāka velēnas mugura, tumša vagas ēna).
 float clods=texture(soil,UV*2.7).r;
 float lumps=texture(soil,UV*9.0).g;
 float across=(world.x*.94+world.z*.34)/0.75+clods*.35+(lumps-.5)*.9; // vagu malas nelīdzenas: kunkuļi
 float ridge=1.0-abs(fract(across)*2.0-1.0); // 0 — vagas dibens, 1 — velēnas mugura
 vec3 ploughed=mix(vec3(.20,.14,.10),vec3(.50,.38,.27),smoothstep(.1,.75,ridge))*(0.55+0.5*clods+0.45*lumps);
 base=mix(base,grain,open*smoothstep(.17,.27,zones.a)*(1.0-smoothstep(.45,.55,zones.a)));
 base=mix(base,stubble,open*smoothstep(.45,.55,zones.a)*(1.0-smoothstep(.78,.88,zones.a)));
 base=mix(base,ploughed,open*smoothstep(.78,.88,zones.a));
 base=mix(base,dirt*vec3(1.05,.95,.80),zones.b*.75);
 float ruts=1.-smoothstep(.25,.45,abs(zones.r-.55));
 base=mix(base,vec3(.30,.25,.17)*(0.8+dirt.r),smoothstep(.05,.45,zones.r)*.9);
 base*=1.-ruts*.10*zones.r;
 base*=1.0-wetness*.35;
 ALBEDO=mix(base,vec3(.83,.87,.88),clamp(snow_amount,0.,1.));
 NORMAL_MAP=texture(soil_normal,UV).rgb;
 NORMAL_MAP_DEPTH=.7*(1.-snow_amount)*(1.-.6*mossy);
 ROUGHNESS=mix(texture(soil_rough,UV).r,.24,wetness)*(1.-snow_amount)+.85*snow_amount;
}
