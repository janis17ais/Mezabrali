shader_type spatial;
render_mode cull_disabled;
uniform sampler2D diff:source_color,filter_linear_mipmap;
uniform sampler2D alpha:filter_linear_mipmap;
uniform sampler2D nor_gl:hint_normal,filter_linear_mipmap;
uniform sampler2D rough:filter_linear_mipmap;
void fragment(){ALBEDO=texture(diff,UV).rgb;ALPHA=texture(alpha,UV).r;ALPHA_SCISSOR_THRESHOLD=.32;ROUGHNESS=max(.85,texture(rough,UV).r);SPECULAR=0.05;NORMAL_MAP=texture(nor_gl,UV).rgb;NORMAL_MAP_DEPTH=.4;BACKLIGHT=ALBEDO*.14;}
