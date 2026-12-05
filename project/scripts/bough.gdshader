shader_type spatial;
// Stumbrs un zari (un augļu koku necaurspīdīgie vainagi): kustas kopā ar lapām (wind.gdshaderinc), bet bez lapu trīsām,
// lai lapas neatrautos no zariem. Materiālus nomaina landscape.gd windy().
#include "res://scripts/wind.gdshaderinc"
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float roughness = 1.0;
void vertex() {
	VERTEX += wind_shift(VERTEX,MODEL_MATRIX,0.0);
}
void fragment() {
	ALBEDO = texture(albedo_tex,UV).rgb*tint.rgb;
	ROUGHNESS = roughness;
}
