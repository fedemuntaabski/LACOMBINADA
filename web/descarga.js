// Abre los archivos del juego (.lzma) mientras bajan. Lo usan la página y guardado.js.
self.abrirLzma = (() => {
	// web/descomprimir.wasm, que lo pone exportar.py
	const modulo = WebAssembly.compile(Uint8Array.from(atob('DESCOMPRIMIR_WASM'), (letra) => letra.charCodeAt(0)));
	const ENCABEZADO = 18, MARGEN = 32, MAXIMO = 1 << 26;

	// Recibe lo que baja de a pedazos y devuelve lo descomprimido, también de a pedazos.
	return (comprimido) => {
		let motor, memoria, fin, salida, entrada, lugar;
		let resto = new Uint8Array(), listo = 0;
		const abrir = async () => {
			const datos = new DataView(resto.buffer, resto.byteOffset, resto.length);
			fin = datos.getUint32(5, true);
			motor = (await WebAssembly.instantiate(await modulo)).exports;
			if (fin > MAXIMO || !motor.empezar(resto[0], datos.getUint32(14))) throw new Error('No es LZMA');
			salida = motor.__heap_base.value;
			entrada = salida + fin;
			lugar = 0;
			resto = resto.slice(ENCABEZADO);
		};
		// Cada vez se leen los bytes nuevos menos unos pocos, que esperan al pedazo que sigue: así nunca se corta a la mitad
		const seguir = (control, tope, relleno) => {
			const hace_falta = entrada + resto.length + relleno - motor.memory.buffer.byteLength;
			if (hace_falta > 0) motor.memory.grow(Math.ceil(Math.max(hace_falta, lugar) / 65536));
			memoria = new Uint8Array(motor.memory.buffer);
			memoria.set(resto, entrada);
			const hay = motor.seguir(entrada, entrada + tope, salida, fin);
			if (hay < 0) throw new Error('El archivo llegó dañado');
			resto = resto.slice(motor.leidos());
			if (hay > listo) control.enqueue(memoria.slice(salida + listo, salida + hay));
			listo = hay;
		};
		return comprimido.pipeThrough(new TransformStream({
			async transform(pedazo, control) {
				const junto = new Uint8Array(resto.length + pedazo.length);
				junto.set(resto);
				junto.set(pedazo, resto.length);
				resto = junto;
				if (!motor && resto.length < ENCABEZADO + MARGEN) return;
				if (!motor) await abrir();
				if (resto.length > MARGEN) seguir(control, resto.length - MARGEN, 0);
			},
			flush(control) {
				if (motor) seguir(control, resto.length, MARGEN);
				if (!motor || listo !== fin) throw new Error('El archivo llegó cortado');
			},
		}));
	};
})();
