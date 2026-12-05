shader_type spatial;
// Lauku dzīvnieka gaita (animal.gd, gait()): modelis ir nekustīgs tīkls, tāpēc kājas kustina virsotņu ēnotājs.
// Dzīvnieka telpā (x pa labi, y uz augšu, priekša -z) viss, kas zemāk par gurnu augstumu hip, tiek pabīdīts uz priekšu
// un atpakaļ jo vairāk, jo tuvāk zemei; kāja, kas iet uz priekšu, paceļas. Četrkājim pa diagonāli pretējās kājas iet reizē (rikši),
// putnam kājas mijas.
uniform sampler2D albedo:source_color,filter_linear_mipmap_anisotropic;
uniform mat4 to_animal;
uniform mat4 from_animal;
uniform float hip=0.3;
uniform float phase=0.0;
uniform float swing=0.0;
uniform float lift=0.0;
uniform bool biped=false;
void vertex(){
	vec3 p=(to_animal*vec4(VERTEX,1.0)).xyz;
	float w=clamp((hip-p.y)/hip,0.0,1.0);
	float a=phase+(p.x<0.0?0.0:PI)+((!biped&&p.z>0.0)?PI:0.0);
	p.z+=swing*sin(a)*w;
	p.y+=lift*max(0.0,-cos(a))*w*w;
	VERTEX=(from_animal*vec4(p,1.0)).xyz;
}
void fragment(){
	ALBEDO=texture(albedo,UV).rgb;
	ROUGHNESS=1.0;
}
