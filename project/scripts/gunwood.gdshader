shader_type spatial;
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){float rings=sin(pos.z*11.+sin(pos.x*120.)*.6+sin(pos.y*100.)*.3);float grain=sin(pos.x*430.+pos.z*16.+sin(pos.z*8.)*3.);ALBEDO=mix(vec3(.12,.055,.022),vec3(.31,.17,.065),.5+rings*.22+grain*.1);ROUGHNESS=.56;}
