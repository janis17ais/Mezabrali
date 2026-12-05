shader_type spatial;
uniform sampler2D soil: source_color,filter_linear_mipmap,repeat_enable;
uniform float wetness=0.6;
uniform float snow_amount=0.0;
void fragment(){
 float shift=.05*sin(UV.y*2.3)+.025*sin(UV.y*6.1);
 float side=abs(UV.x*3.4-1.7+shift);
 if(side>1.57+.09*sin(UV.y*5.7)+.04*sin(UV.y*17.))discard;
 float rut=1.-smoothstep(.20,.38,abs(side-.78));
 float center=(1.-smoothstep(.22,.48,side))*(.55+.45*sin(UV.y*2.7));
 vec3 dirt=(texture(soil,vec2(UV.x*2.,UV.y)).rgb*vec3(.80,.64,.46)+vec3(.045,.034,.02))*(1.-wetness*.35);
 dirt=mix(dirt,vec3(.13,.17,.065),center*.65);
 dirt*=1.-rut*.25;
 ALBEDO=mix(dirt,vec3(.73,.77,.77),snow_amount*.35*(1.-rut*.8));
 ROUGHNESS=.96;
 SPECULAR=0.;
}
