shader_type canvas_item;
// Piso: dos baldosas que se repiten, mezcladas y aclaradas según un mapa chico de todo el mundo.

uniform sampler2D broken : repeat_enable, filter_linear_mipmap;
uniform sampler2D world_map : repeat_disable, filter_linear;
uniform vec2 world_size;

varying vec2 world_uv;

void vertex() {
	world_uv = VERTEX / world_size;
}

void fragment() {
	vec4 place = texture(world_map, world_uv);
	vec3 smooth_tile = texture(TEXTURE, UV).rgb;
	vec3 broken_tile = texture(broken, UV).rgb;
	// Lo roto empieza por las grietas, que son lo más oscuro de la baldosa
	float blend = smoothstep(0.0, 1.0, place.g * 1.6 - broken_tile.g * 1.2 * (1.0 - place.g));
	COLOR.rgb = mix(smooth_tile, broken_tile, blend) * place.r;
}
