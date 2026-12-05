shader_type spatial;
// surface.gdshader kopija ar vasaras drēbju pārkrāsošanu (wardrobe.gd). PBR kartes, debess puslodes
// apgaismojums un auduma pūka slīpā skatā.
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap;
uniform sampler2D metal_tex : hint_default_white, filter_linear_mipmap;
uniform bool use_albedo = false;
uniform bool use_normal = false;
uniform vec4 tint : source_color = vec4(1.0);
uniform float normal_depth = 1.0;
uniform float roughness = 0.9;
uniform float metallic = 0.0;
uniform float specular = 0.3;
uniform float fuzz = 0.0;
uniform float saturation = 1.0;
uniform float brightness = 1.0;
uniform float under_light = 0.42;
global uniform vec4 sky_ambient;
// Vasaras zemnieku drēbes uz formas tērpa modeļa (pēc 1949. g. foto, kur grupa atzīmē Kliģenes akciju): pelēkzaļo audumu
// pārkrāso — virs jostas tumši rūtains flaneļa krekls, dažiem virs tā žakete vai veste, zem jostas pašaustas bikses.
// rest = (x + 0,6 z; y) miera pozā metros (UV2), COLOR = (piedurkne; priekšpuse; |x| / 0,3; 0 = pieliktā vēdera daļa) — uzliek wardrobe.gd.
uniform vec3 shirt_a = vec3(0.24,0.26,0.18);   // rūšu pamatkrāsa
uniform vec3 shirt_b = vec3(0.13,0.14,0.11);   // platās joslas
uniform vec3 shirt_c = vec3(0.62,0.52,0.22);   // šaurās līnijas
uniform float plaid = 1.0;
uniform float check = 0.085;
uniform vec3 trousers = vec3(0.38,0.38,0.37);
uniform float stripe = 0.0;                     // 1 — svītrainas bikses
uniform int outer = 0;                          // 0 — tikai krekls, 1 — žakete, 2 — veste
uniform vec3 outer_color = vec3(0.20,0.19,0.14);
uniform float belt_y = 1.08;
uniform float hem_y = 0.932;
// 0.99.29: kails augums (wardrobe.gd, bare_body()) — formas tērpa virsma virs bare_from un piedurknes netiek zīmētas,
// tur redzams pieliktais ķermeņa modelis.
uniform float bare = 0.0;
uniform float bare_from = 1.0;
varying vec2 rest;
varying vec4 zone;
void vertex() {
	rest = UV2;
	zone = COLOR;
}
void fragment() {
	if (bare>0.5 && (rest.y>bare_from || zone.r>0.5)) discard;
	float band = 0.0; // jostas josla, kur formas tērpa jostas reljefs un ēna vairs nav vajadzīgi
	vec3 base = tint.rgb;
	if (use_albedo) base *= texture(albedo_tex,UV).rgb;
	{
		float high = max(base.r,max(base.g,base.b));
		float low = min(base.r,min(base.g,base.b));
		float lum = dot(base,vec3(0.30,0.59,0.11));
		// Audums: maz krāsas, vidējs gaišums; āda (sarkanīga) un zābaki (tumši) paliek.
		float light = smoothstep(0.17,0.24,lum);
		// 0.99.14: krekls, žakete un veste ir pāri biksēm līdz modeļa svārku apakšmalai (hem_y); līdz tam bikšu krāsa sākās
		// pie jostas (belt_y), un platākā svārku mala izskatījās kā riņķis ap gurniem.
		float hem = hem_y;
		float upper = smoothstep(hem+0.045,hem+0.07,rest.y);
		// Virs jostas pārkrāso arī tumšās siksnas un jostu (formas tērpa ekipējums): zemnieka drēbēm tādu nav.
		float cloth = (1.0-smoothstep(0.07,0.13,high-low))*max(light,upper*(1.0-smoothstep(0.10,0.16,high-low)))*(1.0-smoothstep(0.02,0.06,base.r-base.g));
		// Pieliktā vēdera daļa (wardrobe.gd, belly()): tekstūras tur nav, viss ir audums.
		// Jostas josla (y 0,97–1,31): formas tērpa josta, sprādze un apakšmalas raksti tur vairs nav vajadzīgi — viss kā audums.
		float filler = max(1.0-step(0.5,zone.a),step(0.97,rest.y)*step(rest.y,1.31)*(1.0-zone.r));
		cloth = max(cloth,filler);
		band = filler;
		light = max(light,filler);
		// Pieliktajai daļai tekstūras nav: gaišums kā auduma vidējais, ar vieglu plankumainību, lai nav gluda plāksne.
		lum = mix(lum,0.40+0.035*sin(rest.x*41.0+rest.y*17.0)*sin(rest.y*53.0-rest.x*11.0),filler);
		vec2 cell = fract(rest/check);
		float wide_x = step(0.62,cell.x);
		float wide_y = step(0.62,cell.y);
		float thin = max(step(abs(cell.x-0.30),0.035),step(abs(cell.y-0.30),0.035));
		vec3 shirt = mix(shirt_a,shirt_b,plaid*(max(wide_x,wide_y)*0.6+wide_x*wide_y*0.4));
		shirt = mix(shirt,shirt_c,plaid*thin*0.85);
		// Žaketes un vestes priekša ir vaļā: krūšu vidū redzams krekls.
		float opening = zone.g*step(1.16,rest.y)*step(zone.b*0.3,0.018+(rest.y-1.16)*0.20);
		vec3 top = shirt;
		if (outer==1) top = mix(outer_color,shirt,opening);
		if (outer==2) top = mix(mix(outer_color,shirt,opening),shirt,zone.r);
		float weave = 0.94+0.06*step(0.5,fract(rest.y*260.0))+0.04*sin(rest.x*900.0);
		float pin = stripe*step(0.86,fract(rest.x/0.022));
		vec3 worn = mix(mix(trousers,trousers*1.45+0.04,pin)*weave,top,smoothstep(hem-0.012,hem+0.012,rest.y));
		base = mix(base,worn*mix(0.9,clamp(lum/0.36,0.55,1.25),light),cloth);
	}
	float grey = dot(base,vec3(0.30,0.59,0.11));
	base = max(mix(vec3(grey),base,saturation)*brightness,vec3(0.0));
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	if (use_normal) {
		vec3 m = texture(normal_tex,UV).xyz*2.0-1.0;
		m.xy *= normal_depth*(1.0-band);
		m.z = sqrt(max(0.05,1.0-dot(m.xy,m.xy)));
		float side = FRONT_FACING ? 1.0 : -1.0;
		n = normalize(TANGENT*m.x+BINORMAL*m.y+NORMAL*side*m.z);
	}
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX*vec4(n,0.0)).xyz;
	float hemi = mix(under_light,1.0,smoothstep(-0.85,0.75,wn.y));
	ALBEDO = base;
	AO = hemi*mix(texture(ao_tex,UV).r,1.0,band);
	AO_LIGHT_AFFECT = 0.2;
	ROUGHNESS = clamp(roughness*texture(rough_tex,UV).g,0.04,1.0);
	METALLIC = clamp(metallic*texture(metal_tex,UV).b,0.0,1.0)*(1.0-band);
	SPECULAR = specular;
	float ndv = clamp(dot(n,VIEW),0.0,1.0);
	EMISSION = sky_ambient.rgb*base*fuzz*pow(1.0-ndv,3.0)*smoothstep(-0.4,0.6,wn.y);
}
