// Descomprime LZMA (.lzma, https://www.7-zip.org/sdk.html): ocupa un cuarto menos que gzip, que es lo que los navegadores
// saben abrir solos. Es C y no JavaScript porque así abre el juego tres veces más rápido. Lo usa web/descarga.js.
//
// Para compilarlo, con el clang de Emscripten (o cualquiera que apunte a wasm32):
//   clang --target=wasm32 -O3 -nostdlib -Wl,--no-entry -Wl,--export=__heap_base -Wl,-z,stack-size=4096 -Wl,--strip-all -o web/descomprimir.wasm web/descomprimir.c
typedef unsigned char byte;
typedef unsigned short prob;
typedef unsigned int u32;

enum {
	ES_COPIA = 0, ES_REPE = 192, ES_REPE0 = 204, ES_REPE1 = 216, ES_REPE2 = 228, ES_CORTA = 240, RANURA = 432, LEJOS = 688,
	ALINEADO = 802, LARGO = 818, LARGO_REPE = 1332, LITERALES = 1984, PROBABILIDADES = LITERALES + (0x300 << 4)
};

static prob p[PROBABILIDADES];
static u32 rango, codigo, lc, lp, pb, estado, repe[4];
static u32 leido, listo;

// Los parámetros van en el encabezado del archivo. Devuelve 0 si son de los que no se usan (piden más memoria).
__attribute__((export_name("empezar"))) int empezar(u32 propiedades, u32 primeros) {
	if (propiedades >= 225) return 0;
	lc = propiedades % 9;
	lp = propiedades / 9 % 5;
	pb = propiedades / 45;
	if (lc + lp > 4) return 0;
	for (u32 i = 0; i < PROBABILIDADES; i++) p[i] = 1024;
	rango = 0xffffffffu;
	codigo = primeros;
	estado = listo = 0;
	repe[0] = repe[1] = repe[2] = repe[3] = 0;
	return 1;
}

static const byte *entrada;

static inline void normalizar(void) {
	if (rango < 1u << 24) {
		rango <<= 8;
		codigo = codigo << 8 | *entrada++;
	}
}

static inline __attribute__((always_inline)) u32 bit(prob *i) {
	normalizar();
	u32 v = *i, corte = (rango >> 11) * v;
	if (codigo < corte) {
		rango = corte;
		*i = v + ((2048 - v) >> 5);
		return 0;
	}
	rango -= corte;
	codigo -= corte;
	*i = v - (v >> 5);
	return 1;
}

static u32 arbol(prob *base, u32 bits) {
	u32 m = 1;
	for (u32 i = 0; i < bits; i++) m = m << 1 | bit(base + m);
	return m - (1u << bits);
}

static u32 al_reves(prob *base, u32 bits) {
	u32 m = 1, valor = 0;
	for (u32 i = 0; i < bits; i++) {
		u32 b = bit(base + m);
		m = m << 1 | b;
		valor |= b << i;
	}
	return valor;
}

static u32 medida(prob *base, u32 pos) {
	if (!bit(base)) return arbol(base + 2 + (pos << 3), 3);
	if (!bit(base + 1)) return 8 + arbol(base + 130 + (pos << 3), 3);
	return 16 + arbol(base + 258, 8);
}

__attribute__((export_name("leidos"))) u32 leidos(void) { return leido; }

// Lee desde `desde` mientras no pase de `tope` (cada vuelta lee 21 bytes como mucho) y escribe en `salida`, que mide `fin`.
// Devuelve cuánto hay listo en total, o -1 si lo que llegó está dañado.
__attribute__((export_name("seguir"))) int seguir(const byte *desde, const byte *tope, byte *salida, u32 fin) {
	entrada = desde;
	u32 en = listo;
	while (en < fin && entrada < tope) {
		u32 pos = en & ((1u << pb) - 1);
		if (!bit(p + ES_COPIA + (estado << 4) + pos)) {
			u32 previo = en ? salida[en - 1] : 0;
			prob *base = p + LITERALES + 0x300 * (((en & ((1u << lp) - 1)) << lc) + (previo >> (8 - lc)));
			u32 m = 1;
			if (estado >= 7) {
				u32 parecido = salida[en - repe[0] - 1];
				do {
					u32 igual = parecido >> 7 & 1;
					parecido <<= 1;
					u32 b = bit(base + ((1 + igual) << 8) + m);
					m = m << 1 | b;
					if (igual != b) break;
				} while (m < 256);
			}
			while (m < 256) m = m << 1 | bit(base + m);
			salida[en++] = m;
			estado = estado < 4 ? 0 : estado < 10 ? estado - 3 : estado - 6;
			continue;
		}
		u32 largo;
		if (bit(p + ES_REPE + estado)) {
			if (!bit(p + ES_REPE0 + estado)) {
				if (!bit(p + ES_CORTA + (estado << 4) + pos)) {
					if (repe[0] >= en) return -1;
					estado = estado < 7 ? 9 : 11;
					salida[en] = salida[en - repe[0] - 1];
					en++;
					continue;
				}
			} else {
				u32 lejos = repe[1];
				if (bit(p + ES_REPE1 + estado)) {
					lejos = repe[2];
					if (bit(p + ES_REPE2 + estado)) {
						lejos = repe[3];
						repe[3] = repe[2];
					}
					repe[2] = repe[1];
				}
				repe[1] = repe[0];
				repe[0] = lejos;
			}
			largo = 2 + medida(p + LARGO_REPE, pos);
			estado = estado < 7 ? 8 : 11;
		} else {
			repe[3] = repe[2];
			repe[2] = repe[1];
			repe[1] = repe[0];
			largo = 2 + medida(p + LARGO, pos);
			estado = estado < 7 ? 7 : 10;
			u32 ranura = arbol(p + RANURA + ((largo < 5 ? largo - 2 : 3) << 6), 6);
			u32 lejos = ranura;
			if (ranura >= 4) {
				u32 bits = (ranura >> 1) - 1;
				lejos = (2 | (ranura & 1)) << bits;
				if (ranura < 14) lejos += al_reves(p + LEJOS + lejos - ranura, bits);
				else {
					u32 directo = 0;
					for (u32 i = bits - 4; i > 0; i--) {
						normalizar();
						rango >>= 1;
						u32 entra = codigo >= rango;
						if (entra) codigo -= rango;
						directo = directo << 1 | entra;
					}
					lejos += (directo << 4) + al_reves(p + ALINEADO, 4);
				}
			}
			repe[0] = lejos;
		}
		if (repe[0] >= en) return -1; // apunta afuera de lo que ya hay
		const byte *de = salida + en - repe[0] - 1;
		u32 hasta = largo < fin - en ? en + largo : fin;
		while (en < hasta) salida[en++] = *de++;
	}
	leido = entrada - desde;
	listo = en;
	return en;
}
