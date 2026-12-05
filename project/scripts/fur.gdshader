shader_type spatial;
uniform vec4 tint:source_color=vec4(.42,.31,.17,1.);
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){float aa=1.-smoothstep(.5,1.5,max(fwidth(p.x),fwidth(p.z))*610.);float fur=sin(p.x*610.+sin(p.y*53.)*2.)*sin(p.z*400.+p.y*120.)*aa;float saddle=smoothstep(.60,.78,p.y)*(1.-smoothstep(.20,.45,abs(p.z)));vec3 coat=mix(tint.rgb,vec3(.075,.068,.047),saddle*.85);ALBEDO=coat*(.96+fur*.10);ROUGHNESS=.93;}
