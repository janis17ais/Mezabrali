shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D base_texture : source_color, filter_linear_mipmap_anisotropic;
uniform bool textured = true;
uniform vec4 tint : source_color = vec4(0.3,0.32,0.26,1);
uniform float under_light = 0.42;
global uniform vec4 sky_ambient;
void fragment() {
 vec3 base = textured ? texture(base_texture,UV).rgb : tint.rgb;
 vec2 weave_uv = UV*900.0;
 float attenuation = 1.0/(1.0+length(fwidth(weave_uv))*4.0);
 float warp = sin(weave_uv.x*6.2831853);
 float weft = sin(weave_uv.y*6.2831853);
 float weave = warp*weft*attenuation;
 ALBEDO = base*(0.97+0.03*weave);
 ROUGHNESS = 0.94;
 SPECULAR = 0.15;
 vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
 vec3 wn = (INV_VIEW_MATRIX*vec4(n,0.0)).xyz;
 AO = mix(under_light,1.0,smoothstep(-0.85,0.75,wn.y));
 AO_LIGHT_AFFECT = 0.2;
 float ndv = clamp(dot(n,VIEW),0.0,1.0);
 EMISSION = sky_ambient.rgb*base*0.55*pow(1.0-ndv,3.0)*smoothstep(-0.4,0.6,wn.y);
 NORMAL_MAP = vec3(0.5+0.065*warp*attenuation,0.5+0.065*weft*attenuation,1.0);
 NORMAL_MAP_DEPTH = 0.35;
}
