shader_type spatial;
// Lapu virsmas (lapu koki, krūmi): tas pats, ko deva StandardMaterial3D — tekstūra ar izgriezumu pēc caurspīdības,
// abas puses, matēts — un kustība vējā (wind.gdshaderinc). Materiālus nomaina landscape.gd windy().
render_mode cull_disabled;
#include "res://scripts/wind.gdshaderinc"
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float scissor = 0.4;
void vertex() {
	VERTEX += wind_shift(VERTEX,MODEL_MATRIX,1.0);
}
void fragment() {
	vec4 colour = texture(albedo_tex,UV)*tint;
	ALBEDO = colour.rgb;
	ALPHA = colour.a;
	ALPHA_SCISSOR_THRESHOLD = scissor;
	ROUGHNESS = 1.0;
}
