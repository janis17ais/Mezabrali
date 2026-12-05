shader_type spatial;
// Acs ābols, varavīksnene un zīlīte vienā ēnotājā; UV2 = vieta acs plaknē (−1…1).
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform int part = 0; // 0 sklēra, 1 varavīksnene, 2 zīlīte
uniform vec3 iris_color : source_color = vec3(0.30,0.36,0.33);
global uniform vec4 sky_ambient;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) { vec2 i=floor(p); vec2 f=fract(p); f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y); }
void fragment() {
	vec2 p = UV2;
	float r = length(p);
	float lid = 1.0-0.68*smoothstep(-0.10,0.70,p.y);
	vec3 col; float rough = 0.22; float coat = 0.0;
	if (part==0) {
		float vein = smoothstep(0.62,0.9,noise(p*vec2(9.0,23.0)+3.0))*smoothstep(0.35,0.9,r);
		col = mix(vec3(0.47,0.45,0.42),vec3(0.38,0.27,0.25),smoothstep(0.45,1.0,r)*0.55+vein*0.35);
		col *= lid*mix(1.0,0.62,smoothstep(0.3,1.0,r));
	} else if (part==1) {
		float a = atan(p.y,p.x);
		float fibre = noise(vec2(a*9.0,r*3.0))*0.6+noise(vec2(a*31.0,r*7.0))*0.4;
		col = iris_color*(0.45+0.65*fibre);
		col = mix(col,vec3(0.33,0.24,0.13),smoothstep(0.62,0.36,r)*0.45);
		col *= 1.0-0.85*smoothstep(0.80,1.0,r);
		col *= 1.0-smoothstep(0.42,0.36,r);
		col *= lid;
		rough = 0.10; coat = 1.0;
	} else {
		col = vec3(0.012);
		rough = 0.06; coat = 1.0;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.55;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.06;
	AO = 0.70;
	// Debess atspulgs radzenē: mīksts gaišums augšējā malā, nevis balts punkts.
	if (part>0) {
		vec2 c = (part==1 ? p : p*0.37)-vec2(-0.26,0.40);
		float glint = exp(-dot(c,c)/0.014);
		EMISSION = sky_ambient.rgb*glint*0.45;
	}
}
