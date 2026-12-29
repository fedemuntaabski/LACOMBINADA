shader_type canvas_item;
render_mode unshaded, blend_mul;
// Hora del día: multiplica todo lo que hay debajo por la luz que le llega a cada punto.
// Hace el trabajo de un CanvasModulate con muchas PointLight2D, pero en una sola pasada.

uniform vec3 ambient = vec3(1.0);
// De 0 (día) a 1 (noche cerrada): cuánto alumbran los faroles y las luces de la camioneta
uniform float lamps = 0.0;
// En un apagón, los faroles de la calle no: solo las luces de la camioneta
uniform float street = 1.0;
uniform sampler2D world_map : repeat_disable, filter_linear;
uniform vec2 world_size;
uniform vec2 map_size;
uniform vec2 block_size;
// Esquina de lo que se ve, en el mundo
uniform vec2 camera;
uniform vec2 truck;
uniform vec2 truck_direction = vec2(0.0, -1.0);
// Fogonazos y explosiones: x, y, radio y fuerza
uniform vec4 lights[6];

const vec3 STREET_LAMP = vec3(1.0, 0.78, 0.46);
const vec3 HEADLIGHT = vec3(1.0, 0.93, 0.74);
const vec3 FIRELIGHT = vec3(1.0, 0.66, 0.34);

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
	world = VERTEX + camera;
}

void fragment() {
	vec3 light = ambient + STREET_LAMP * texture(world_map, map_uv(world)).b * lamps * street * 0.75;

	// Dos faros que se abren hacia adelante, y un poco de luz alrededor de la camioneta
	vec2 from_truck = world - truck;
	vec2 side = vec2(-truck_direction.y, truck_direction.x);
	float ahead = dot(from_truck, truck_direction) - 46.0;
	float beam = 0.0;
	for (int i = 0; i < 2; i++) {
		float off = abs(dot(from_truck, side) - (float(i) * 2.0 - 1.0) * (17.0 + max(ahead, 0.0) * 0.1));
		beam += 1.0 - smoothstep(0.0, 14.0 + max(ahead, 0.0) * 0.36, off);
	}
	beam *= smoothstep(-6.0, 26.0, ahead) * (1.0 - smoothstep(60.0, 520.0, ahead));
	float glow = 1.0 - smoothstep(20.0, 210.0, length(from_truck));
	light += HEADLIGHT * (min(beam, 1.3) * 0.72 + glow * 0.22) * lamps;

	for (int i = 0; i < 6; i++) {
		if (lights[i].w > 0.0) {
			float near = 1.0 - smoothstep(0.0, lights[i].z, distance(world, lights[i].xy));
			light += FIRELIGHT * near * near * lights[i].w;
		}
	}
	// Un ruido mínimo evita que los degradados se vean en escalones
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) / 255.0;
	// Donde sobra luz se baja todo parejo, para que no cambie de color al llegar al tope
	COLOR = vec4(light / max(1.0, max(light.r, max(light.g, light.b))) + grain, 1.0);
}
