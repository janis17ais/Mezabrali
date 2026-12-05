shader_type spatial;
render_mode cull_disabled;
uniform float wind_strength = 1.0;
uniform vec3 base_color = vec3(0.14,0.19,0.085);
uniform vec3 tip_color = vec3(0.39,0.40,0.18);
varying float height;
varying vec3 world_position;
void vertex() {
 height = VERTEX.y;
 vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 world_position = world;
 VERTEX.x += sin(TIME * 1.8 + world.x * 0.4 + world.z * 0.3) * height * 0.16 * wind_strength;
}
void fragment() {
 if(distance(world_position,CAMERA_POSITION_WORLD)<1.8)discard;
 ALBEDO = mix(base_color,tip_color,clamp(height,0.0,1.0));
 ROUGHNESS = 1.0;
}
