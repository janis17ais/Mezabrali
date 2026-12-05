// Koka vai krūma kustība vējā (leaf.gdshader, bough.gdshader). Trīs slāņi, visi mēroti metros pasaulē:
//  • stumbrs liecas pa vējam — nobīde aug ar augstumu^1,25 (pie stipruma 1: 9 m augstumā līdz ~0,14 m, 25 m — līdz ~0,5 m);
//  • zari šūpojas katrs savā taktī — nobīde aug ar attālumu no stumbra ass (3 m no ass līdz ~0,1 m);
//  • lapas trīc (tikai lapu virsmām, flutter = 1) — līdz 2,5 cm.
// Pāri mežam lēni iet brāzmu vilnis (gust), tāpēc blakus koki nekustas vienā taktī. Skaitļi ir autora izvēle.
// wind_strength un wind_direction uzliek weather.gd caur landscape.gd set_wind(): stiprums tas pats, kas zālei.
uniform float wind_strength = 1.0;
uniform vec2 wind_direction = vec2(1.0,0.0); // uz kurieni pūš, pasaules (x, z)
vec3 wind_shift(vec3 local, mat4 model, float flutter) {
	vec3 origin = model[3].xyz;
	vec3 size = vec3(length(model[0].xyz),length(model[1].xyz),length(model[2].xyz));
	float h = max(local.y,0.0)*size.y;
	float r = length(local.xz*size.xz);
	vec3 world = (model*vec4(local,1.0)).xyz;
	float gust = 0.65+0.35*sin(TIME*0.31+origin.x*0.045+origin.z*0.038);
	float trunk = (0.35+0.65*sin(TIME*0.9+origin.x*0.13+origin.z*0.11))*pow(h,1.25)*0.009;
	float branch = sin(TIME*2.1+world.x*0.8+world.z*0.6+world.y*0.5)*r*0.035;
	vec3 shift = vec3(wind_direction.x,0.0,wind_direction.y)*(trunk+branch);
	shift.y += sin(TIME*1.6+world.x*0.6-world.z*0.7)*r*0.02;
	shift += vec3(sin(TIME*7.3+world.x*6.1+world.y*4.3),sin(TIME*8.9+world.z*5.7+world.x*3.9),sin(TIME*6.7+world.y*5.3+world.z*6.5))*0.025*flutter*smoothstep(0.3,1.2,h);
	shift *= gust*wind_strength;
	// Pasaules nobīde atpakaļ modeļa telpā: M = R·S, tātad M⁻¹ = S⁻²·Mᵀ.
	return (transpose(mat3(model))*shift)/(size*size);
}
