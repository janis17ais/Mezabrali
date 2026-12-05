shader_type spatial;
// Āda: mikroreljefs no fotogrāfiskās tekstūras, debess puslodes apgaismojums,
// slīpā skata atspīdums; Augstajā režīmā arī zemvirsmas izkliede.
render_mode diffuse_burley, specular_schlick_ggx, sss_mode_skin, cull_disabled;
uniform sampler2D skin_texture : source_color, filter_linear_mipmap_anisotropic;
uniform float bump_height = 0.0011;
uniform float under_light = 0.40;
uniform vec3 tone = vec3(1.0);
uniform float mottle = 0.0;
global uniform vec4 sky_ambient;
global uniform float quality_high;
float luma(vec2 uv) { return dot(texture(skin_texture,uv).rgb,vec3(0.30,0.59,0.11)); }
void fragment() {
	vec3 base = texture(skin_texture,UV).rgb;
	vec2 px = 1.5/vec2(textureSize(skin_texture,0));
	float l0 = dot(base,vec3(0.30,0.59,0.11));
	float lx = luma(UV+vec2(px.x,0.0))-luma(UV-vec2(px.x,0.0));
	float ly = luma(UV+vec2(0.0,px.y))-luma(UV-vec2(0.0,px.y));
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	// Reljefs bez tangentēm (Mikkelsen): tumšākais tekstūrā ir padziļinājums.
	vec3 dpx = dFdx(VERTEX); vec3 dpy = dFdy(VERTEX);
	vec2 dux = dFdx(UV); vec2 duy = dFdy(UV);
	vec3 r1 = cross(dpy,n); vec3 r2 = cross(n,dpx);
	float det = dot(dpx,r1);
	vec2 grad_uv = vec2(lx,ly)/(2.0*px)*bump_height;
	float fade = 1.0/(1.0+length(fwidth(UV))*900.0);
	vec3 surf = sign(det)*((grad_uv.x*dux.x+grad_uv.y*dux.y)*r1+(grad_uv.x*duy.x+grad_uv.y*duy.y)*r2);
	surf *= fade;
	// UV polos atvasinājumi kļūst milzīgi un veidoja zvaigznīti pakausī; novirzi ierobežo.
	float limit = abs(det)*0.7;
	float amount = length(surf);
	if (amount>limit) surf *= limit/max(amount,1e-9);
	n = normalize(abs(det)*n-surf);
	NORMAL = n;
	vec3 wn = (INV_VIEW_MATRIX*vec4(n,0.0)).xyz;
	float hemi = mix(under_light,1.0,smoothstep(-0.85,0.75,wn.y));
	float blur = dot(textureLod(skin_texture,UV,4.0).rgb,vec3(0.30,0.59,0.11));
	float cavity = clamp(1.0+(l0-blur)*1.6,0.72,1.0);
	// Plaukstu tekstūra ir gandrīz vienkrāsaina: nelīdzens tonis un sārtāki pirkstu kauliņi.
	float blotch = sin(UV.x*310.0+sin(UV.y*170.0)*2.0)*sin(UV.y*260.0+sin(UV.x*140.0)*2.0);
	ALBEDO = base*tone*(1.0+mottle*(blotch*0.07-0.03))*mix(vec3(1.0),vec3(1.05,0.93,0.92),mottle*smoothstep(0.2,0.9,blotch));
	AO = hemi*cavity;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = clamp(0.56-(l0-blur)*0.9,0.40,0.78);
	SPECULAR = 0.36;
	float ndv = clamp(dot(n,VIEW),0.0,1.0);
	float rim = pow(1.0-ndv,4.0)*smoothstep(-0.2,0.6,wn.y);
	EMISSION = sky_ambient.rgb*rim*0.16*mix(vec3(1.0),base,0.5);
	SSS_STRENGTH = 0.22*quality_high;
}
