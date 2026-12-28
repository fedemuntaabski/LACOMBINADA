shader_type canvas_item;
// Piso: dos baldosas que se repiten, mezcladas y aclaradas según un mapa chico de todo el mundo.

uniform sampler2D broken : repeat_enable, filter_linear_mipmap;
uniform sampler2D world_map : repeat_disable, filter_linear;
uniform vec2 world_size;
uniform vec2 map_size;
uniform vec2 block_size;

varying vec2 world;

// El mapa está hecho para la arena de a uno. En las más grandes, las manzanas de más repiten la del medio, ida y vuelta.
float fold(float at, float size, float map, float block) {
	float half_map = map / 2.0;
	if (at < half_map) {
		return at;
	}
	if (at > size - half_map) {
		return at - size + map;
	}
	float along = mod(at - half_map, block);
	return half_map - min(along, block - along);
}

vec2 map_uv(vec2 at) {
	return vec2(fold(at.x, world_size.x, map_size.x, block_size.x), fold(at.y, world_size.y, map_size.y, block_size.y)) / map_size;
}

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec4 place = texture(world_map, map_uv(world));
	vec3 smooth_tile = texture(TEXTURE, UV).rgb;
	vec3 broken_tile = texture(broken, UV).rgb;
	// Lo roto empieza por las grietas, que son lo más oscuro de la baldosa
	float blend = smoothstep(0.0, 1.0, place.g * 1.6 - broken_tile.g * 1.2 * (1.0 - place.g));
	COLOR.rgb = mix(smooth_tile, broken_tile, blend) * place.r;
}
