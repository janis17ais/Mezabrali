shader_type spatial;
render_mode cull_disabled;
void fragment(){
 float edge=length((UV-.5)*2.);
 if(edge>1.)discard;
 ALBEDO=mix(vec3(.12,.16,.15),vec3(.3,.38,.42),.5+.1*sin(UV.x*90.+TIME*3.)*cos(UV.y*80.-TIME*4.));
 ROUGHNESS=.16;
 METALLIC=.4;
 NORMAL=normalize(vec3(sin(UV.x*100.+TIME*3.)*.05,cos(UV.y*90.+TIME*4.)*.05,1.));
}
