shader_type spatial;
// Apģērbs, āda (jostas), cepures un ieroči: PBR kartes, debess puslodes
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
void fragment() {
	vec3 base = tint.rgb;
	if (use_albedo) base *= texture(albedo_tex,UV).rgb;
	float grey = dot(base,vec3(0.30,0.59,0.11));
	base = max(mix(vec3(grey),base,saturation)*brightness,vec3(0.0));
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	if (use_normal) {
		vec3 m = texture(normal_tex,UV).xyz*2.0-1.0;
		m.xy *= normal_depth;
		m.z = sqrt(max(0.05,1.0-dot(m.xy,m.xy)));
		float side = FRONT_FACING ? 1.0 : -1.0;
		n = normalize(TANGENT*m.x+BINORMAL*m.y+NORMAL*side*m.z);
	}
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX*vec4(n,0.0)).xyz;
	float hemi = mix(under_light,1.0,smoothstep(-0.85,0.75,wn.y));
	ALBEDO = base;
	AO = hemi*texture(ao_tex,UV).r;
	AO_LIGHT_AFFECT = 0.2;
	ROUGHNESS = clamp(roughness*texture(rough_tex,UV).g,0.04,1.0);
	METALLIC = clamp(metallic*texture(metal_tex,UV).b,0.0,1.0);
	SPECULAR = specular;
	float ndv = clamp(dot(n,VIEW),0.0,1.0);
	EMISSION = sky_ambient.rgb*base*fuzz*pow(1.0-ndv,3.0)*smoothstep(-0.4,0.6,wn.y);
}
