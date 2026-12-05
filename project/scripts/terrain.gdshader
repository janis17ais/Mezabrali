shader_type spatial;
uniform sampler2D soil : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D soil_normal:hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D soil_rough:filter_linear_mipmap,repeat_enable;
uniform sampler2D moss_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float snow_amount = 0.0;
uniform float wetness = 0.0;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec3 base=texture(soil,UV).rgb;
 // Sūnu sega mežā (kā terrain_site.gdshader): fotogrāfiska tekstūra divos mērogos; vietām skuju nobiras; pļavā sūnu nav.
 vec3 moss_color=mix(texture(moss_tex,world.xz*.37).rgb,texture(moss_tex,world.zx*.083+vec2(.37,.11)).rgb,.4);
 float litter=smoothstep(.72,.95,sin(world.x*.19+cos(world.z*.13)*2.)*cos(world.z*.17+sin(world.x*.11)*2.)*.5+.5);
 float meadow=smoothstep(-62.,-58.,world.x)*(1.-smoothstep(-23.,-19.,world.x))*smoothstep(12.,16.,world.z)*(1.-smoothstep(46.,50.,world.z));
 float moss=(1.-litter*.8)*(1.-meadow);
 base=mix(base,moss_color,moss);
 float road_x=8.*sin(world.z*.024)+18.*sin(world.z*.009);
 vec2 a=vec2(8.*sin(-17.*.024)+18.*sin(-17.*.009),-17.);
 vec2 b=vec2(22.,-15.5); vec2 q=world.xz-a;
 float spur=length(q-(b-a)*clamp(dot(q,b-a)/dot(b-a,b-a),0.,1.));
 float dist=min(abs(world.x-road_x),spur);
 float track=1.-smoothstep(1.35,2.1,dist);
 float ruts=1.-smoothstep(.18,.38,abs(dist-.75));
 base=mix(base,vec3(.25,.20,.13)*(0.8+texture(soil,UV*1.3).r),track*.8);
 base*=1.-ruts*.16;
 base*=1.0-wetness*.35;
 ALBEDO=mix(base,vec3(.83,.87,.88),clamp(snow_amount*(.85+.15*sin(world.x*2.))*(1.-track*.65),0.,1.));
 NORMAL_MAP=texture(soil_normal,UV).rgb;
 NORMAL_MAP_DEPTH=.7*(1.-snow_amount)*(1.-.6*moss);
 ROUGHNESS=mix(texture(soil_rough,UV).r,.24,wetness)*(1.-snow_amount)+.85*snow_amount;
}
