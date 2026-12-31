shader_type canvas_item;
render_mode skip_vertex_transform, unshaded, blend_premul_alpha;
// Partículas calculadas por la placa de video. El juego anota cada una una sola vez, al nacer, y de ahí
// en más su lugar, tamaño y color salen de su edad: no cuestan procesador mientras viven.
//
// Datos de cada partícula (los escribe ParticlePool.emit):
//   matriz: velocidad | nacimiento y duración | lugar
//   INSTANCE_CUSTOM: figura | tamaño al nacer | tamaño al morir | giro
//
// Con blend_premul_alpha entran en la misma pasada las que suman luz (fuego) y las que tapan (humo).

uniform float now = 0.0;
// Color de la hora del día: tiñe el humo y la sangre, pero no lo que da luz propia
uniform vec3 ambient = vec3(1.0);

// Una fila por figura, en el orden de ParticlePool.Kind: frenado, caída, luz propia, vueltas por segundo
const vec4 MOTION[17] = {
	vec4(0.0, 0.0, 1.0, 0.0),     // GLOW
	vec4(4.5, 0.0, 1.0, 0.0),     // SPARK
	vec4(2.2, -25.0, 0.0, 0.08),  // SMOKE_A
	vec4(2.2, -25.0, 0.0, -0.08), // SMOKE_B
	vec4(2.45, -30.0, 0.85, 0.3), // FIRE_A
	vec4(2.45, -30.0, 0.85, -0.3),// FIRE_B
	vec4(0.0, 0.0, 0.9, 0.0),     // MUZZLE
	vec4(0.0, 0.0, 0.7, 0.0),     // SHOCKWAVE
	vec4(5.0, 0.0, 0.0, 1.6),     // CASING
	vec4(5.0, 0.0, 0.0, 0.0),     // DROPS
	vec4(0.0, 0.0, 0.0, 0.0),     // SPLAT_A
	vec4(0.0, 0.0, 0.0, 0.0),     // SCORCH
	vec4(3.2, 0.0, 0.0, 1.2),     // DEBRIS
	vec4(0.0, 0.0, 1.0, 0.0),     // BURST
	vec4(0.0, 0.0, 0.85, 0.0),    // TRAIL
	vec4(0.0, 0.0, 0.0, 0.0),     // SPLAT_B
	vec4(0.0, 0.0, 0.0, 0.0)      // SKID
};

varying flat float self_light;

void vertex() {
	vec2 velocity = MODEL_MATRIX[0].xy;
	float age = now - MODEL_MATRIX[1].x;
	float life = MODEL_MATRIX[1].y;
	int kind = int(INSTANCE_CUSTOM.x + 0.5);
	vec4 motion = MOTION[kind];
	float t = age / max(life, 0.0001);

	float size = mix(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, 1.0 - (1.0 - t) * (1.0 - t));
	float travel = motion.x > 0.0 ? (1.0 - exp(-motion.x * age)) / motion.x : age;
	vec2 center = MODEL_MATRIX[3].xy + velocity * travel + vec2(0.0, 0.5 * motion.y * age * age);

	bool lasts = kind == 8 || kind == 10 || kind == 11 || kind == 12 || kind >= 15;
	bool is_smoke = kind == 2 || kind == 3;
	bool is_fire = kind == 4 || kind == 5;
	float fade = lasts ? 1.0 - smoothstep(0.7, 1.0, t) : (is_fire ? 1.0 - t * t : 1.0 - t);
	if (is_smoke) {
		fade *= smoothstep(0.0, 0.18, t);
	}

	// El tamaño alto de TRAIL es un grosor fijo: el largo lo da `size`
	vec2 corner = (UV - 0.5) * vec2(size, kind == 14 ? 26.0 : (kind == 1 ? size * 0.5 : size));
	if (kind == 6) {
		corner.x += size * 0.5;
	}
	// Las huellas de goma usan los dos tamaños de otro modo: largo y ancho
	if (kind == 16) {
		corner = (UV - 0.5) * INSTANCE_CUSTOM.yz;
	}
	float angle = INSTANCE_CUSTOM.w + motion.w * TAU * travel;
	corner = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * corner;

	self_light = motion.z;
	COLOR.a *= fade;
	if (is_fire) {
		COLOR.rgb *= mix(vec3(1.0), vec3(0.85, 0.3, 0.12), smoothstep(0.15, 0.9, t));
		self_light = mix(motion.z, 0.35, t);
	}
	if (kind == 16) {
		// Salen de la parte pareja de TRAIL: no tienen dibujo propio
		UV = vec2(0.6, 0.3) + UV * vec2(0.3, 0.4);
		kind = 14;
	}
	UV = (UV + vec2(float(kind % 4), float(kind / 4))) * 0.25;
	// Las que no nacieron o ya terminaron se juntan en un punto y no se dibujan
	VERTEX = age >= 0.0 && t < 1.0 ? center + corner : vec2(-100000.0);
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	float alpha = texel.a * COLOR.a;
	COLOR = vec4(texel.rgb * COLOR.rgb * mix(ambient, vec3(1.0), self_light) * alpha, alpha * (1.0 - self_light));
}
