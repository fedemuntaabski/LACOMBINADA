shader_type canvas_item;
// Lo que se mueve de un zombi entre un cuadro de la caminata y el siguiente: rebota, se dobla con un golpe, se tira a
// morder y respira. Lo calcula la placa de video corriendo las puntas de arriba del dibujo; los pies no se mueven.
//
// Todos comparten el mismo material y no hay datos por zombi, que cortarían la pasada de dibujo: lo de cada uno viaja
// adentro del color, en la transparencia, que en un zombi siempre es 1. Lo escribe Lively.pack. Si es menor a 4, es un
// dibujo común (la sombra, la barra de vida) y no se toca.

// El mismo reloj que Lively.clock
uniform float now = 0.0;

void vertex() {
	if (COLOR.a >= 4.0) {
		int code = int(COLOR.a + 0.5) - 4;
		COLOR.a = 1.0;
		// Cuándo, y cuánto se corre la cabeza en ese instante (ver Lively)
		float age = mod(now - float(code & 1023) / 128.0 + 8.0, 8.0);
		vec2 bend = vec2(float((code >> 10) & 127) - 64.0, float((code >> 17) & 63) * 2.0 - 64.0);
		bend *= exp(-age * 7.0) * cos(age * 10.0);
		// Quieto un rato, respira
		bend.y += sin(age * PI) * 1.3 * smoothstep(0.6, 2.0, age) * (1.0 - smoothstep(7.0, 8.0, age));
		int corner = VERTEX_ID % 6;
		bool is_top = corner == 0 || corner == 3 || corner == 4;
		// Si se aplasta se ensancha, y si se estira se afina
		VERTEX.x += (corner == 2 || corner == 3 || corner == 5 ? 0.22 : -0.22) * bend.y;
		if (is_top) {
			VERTEX += bend;
		}
	}
}
