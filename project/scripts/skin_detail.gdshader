shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D skin_texture : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 eye_center = vec2(0.032,1.860);
uniform float mouth_y = 1.783;
uniform float center_x = 0.0;
float spot(vec2 p, vec2 c, vec2 r) { return exp(-dot((p-c)/r,(p-c)/r)*2.0); }
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
void fragment() {
 vec2 p = UV2;
 vec2 q = vec2(abs(p.x-center_x),p.y);
 float front = COLOR.r;
 vec3 base = texture(skin_texture,UV).rgb;
 float socket = spot(q,eye_center,vec2(0.025,0.014));
 float cheek = spot(q,eye_center+vec2(0.009,-0.033),vec2(0.028,0.021));
 float lips = spot(p,vec2(center_x,mouth_y),vec2(0.033,0.006));
 float seam = spot(p,vec2(center_x,mouth_y+0.0005),vec2(0.030,0.0011));
 float brow_y = eye_center.y+0.024-abs(q.x-eye_center.x)*0.20;
 float brow = exp(-pow(abs(q.x-eye_center.x)/0.025,4.0)*2.0)*exp(-pow(abs(q.y-brow_y)/0.004,2.0)*2.0);
 float hairs = 0.75+0.25*sin(p.x*6500.0+p.y*1900.0);
 float beard = spot(p,vec2(center_x,mouth_y-0.023),vec2(0.075,0.037))*(1.0-lips);
 float grain = hash(floor(p*2400.0));
 base = mix(base,base*vec3(0.76,0.69,0.65),socket*0.30*front);
 base = mix(base,vec3(0.48,0.26,0.22),cheek*0.18*front);
 base = mix(base,vec3(0.34,0.17,0.14),lips*0.48*front);
 base *= 1.0-seam*0.40*front;
 base = mix(base,vec3(0.065,0.05,0.036),brow*hairs*0.86*front);
 base *= 1.0-beard*(0.06+step(0.86,grain)*0.23)*front;
 ALBEDO = base*(0.97+grain*0.06);
 ROUGHNESS = 0.70+grain*0.08;
 SPECULAR = 0.26;
}

