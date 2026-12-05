shader_type spatial;
uniform vec4 tint:source_color=vec4(.3,.32,.22,1);
varying vec3 pos;
void vertex(){pos=VERTEX;}
void fragment(){float aa=1.-smoothstep(.5,1.5,max(fwidth(pos.x),fwidth(pos.y))*420.);float weave=sin(pos.x*420.)*sin(pos.y*420.)*aa;float worn=.035*sin(pos.y*52.+pos.x*31.);ALBEDO=tint.rgb*(.94+weave*.045+worn);ROUGHNESS=.94;}
