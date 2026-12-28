// La mete medir.py en la página antes de que cargue el juego. Anota cuánto tarda cada cuadro y cuánta memoria
// se pide: la del motor (WebAssembly) y, una por una, las imágenes y los buffers que van a la placa.
(() => {
	const sonda = window.sonda = { cuadros: [], placa: [], memoria: null, dibujos: 0, carga: 0 };
	// El cartel de carga se va cuando el juego ya está listo
	new MutationObserver((_, vigia) => {
		if (sonda.memoria && !document.getElementById('carga')) {
			sonda.carga = performance.now();
			vigia.disconnect();
		}
	}).observe(document, { childList: true, subtree: true });

	// Memoria del motor
	for (const nombre of ['instantiate', 'instantiateStreaming']) {
		const original = WebAssembly[nombre];
		WebAssembly[nombre] = async (...args) => {
			const resultado = await original.apply(WebAssembly, args);
			const exportado = Object.values((resultado.instance ?? resultado).exports);
			sonda.memoria = exportado.find((valor) => valor instanceof WebAssembly.Memory) ?? sonda.memoria;
			return resultado;
		};
	}

	// Memoria de la placa: se anota el tamaño de cada textura, buffer y superficie de dibujo
	const gl = WebGL2RenderingContext.prototype;
	const recursos = new Map();
	const atados = { textura: {}, buffer: {}, superficie: null, unidad: 0 };
	const anotar = (recurso, parte, bytes, detalle) => {
		if (!recurso) return;
		if (!recursos.has(recurso)) recursos.set(recurso, { partes: {}, detalle });
		const dato = recursos.get(recurso);
		dato.partes[parte] = bytes;
		if (parte === 0) dato.detalle = detalle;
	};
	const BYTES = { 0x190A: 2, 0x1909: 1, 0x1906: 1, 0x8229: 1, 0x822B: 2, 0x8051: 3, 0x8C41: 3, 0x1907: 3, 0x8D62: 2, 0x8056: 2, 0x8057: 2, 0x81A5: 2, 0x881A: 8, 0x8814: 16, 0x822D: 2, 0x822F: 4, 0x8230: 8 };
	const pixel = (formato) => BYTES[formato] ?? 4;
	const envolver = (nombre, antes) => {
		const original = gl[nombre];
		gl[nombre] = function (...args) { antes.apply(this, args); return original.apply(this, args); };
	};
	const textura = (destino) => atados.textura[atados.unidad + ':' + (destino >= 0x8515 && destino <= 0x851A ? 0x8513 : destino)];
	envolver('activeTexture', (unidad) => { atados.unidad = unidad; });
	envolver('bindTexture', (destino, valor) => { atados.textura[atados.unidad + ':' + destino] = valor; });
	envolver('texImage2D', (destino, nivel, formato, ancho, alto) => anotar(textura(destino), nivel, ancho * alto * pixel(formato), `imagen ${ancho}x${alto}`));
	envolver('texImage3D', (destino, nivel, formato, ancho, alto, capas) => anotar(textura(destino), nivel, ancho * alto * capas * pixel(formato), `imagen ${ancho}x${alto}x${capas}`));
	envolver('compressedTexImage2D', (destino, nivel, formato, ancho, alto, borde, datos, desde, largo) =>
		anotar(textura(destino), nivel, typeof datos === 'number' ? datos : largo || datos.byteLength, `comprimida ${ancho}x${alto}`));
	envolver('texStorage2D', (destino, niveles, formato, ancho, alto) =>
		anotar(textura(destino), 0, ancho * alto * pixel(formato) * (niveles > 1 ? 4 / 3 : 1), `imagen ${ancho}x${alto}`));
	envolver('generateMipmap', (destino) => {
		const base = recursos.get(textura(destino));
		if (base) base.partes = { 0: base.partes[0], 1: base.partes[0] / 3 };
	});
	envolver('bindBuffer', (destino, valor) => { atados.buffer[destino] = valor; });
	envolver('bindBufferBase', (destino, indice, valor) => { atados.buffer[destino] = valor; });
	envolver('bufferData', (destino, datos, uso, desde, largo) =>
		anotar(atados.buffer[destino], 0, typeof datos === 'number' ? datos : largo ? largo * (datos.BYTES_PER_ELEMENT ?? 1) : datos?.byteLength ?? 0, 'buffer'));
	envolver('bindRenderbuffer', (destino, valor) => { atados.superficie = valor; });
	envolver('renderbufferStorage', (destino, formato, ancho, alto) => anotar(atados.superficie, 0, ancho * alto * pixel(formato), `superficie ${ancho}x${alto}`));
	for (const nombre of ['deleteTexture', 'deleteBuffer', 'deleteRenderbuffer']) envolver(nombre, (recurso) => recursos.delete(recurso));
	for (const nombre of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced']) envolver(nombre, () => { sonda.dibujos++; });

	// Tiempo de la placa por cuadro. No todos los navegadores lo dan
	let contexto = null, reloj = null, consultas = [];
	const pedirContexto = HTMLCanvasElement.prototype.getContext;
	HTMLCanvasElement.prototype.getContext = function (...args) {
		const resultado = pedirContexto.apply(this, args);
		if (args[0] === 'webgl2' && resultado && !contexto) {
			contexto = resultado;
			reloj = resultado.getExtension('EXT_disjoint_timer_query_webgl2');
		}
		return resultado;
	};
	const leerPlaca = () => {
		while (consultas.length && contexto.getQueryParameter(consultas[0], contexto.QUERY_RESULT_AVAILABLE)) {
			const consulta = consultas.shift();
			sonda.placa.push(contexto.getQueryParameter(consulta, contexto.QUERY_RESULT) / 1e6);
			contexto.deleteQuery(consulta);
		}
	};

	// Tiempo de cada cuadro en el procesador
	const pedir = window.requestAnimationFrame.bind(window);
	window.requestAnimationFrame = (dibujar) => pedir((momento) => {
		let consulta = null;
		if (reloj) {
			leerPlaca();
			consulta = contexto.createQuery();
			contexto.beginQuery(reloj.TIME_ELAPSED_EXT, consulta);
		}
		sonda.dibujos = 0;
		const inicio = performance.now();
		dibujar(momento);
		const fin = performance.now();
		if (consulta) {
			contexto.endQuery(reloj.TIME_ELAPSED_EXT);
			consultas.push(consulta);
		}
		sonda.cuadros.push({ t: inicio, ms: fin - inicio, dibujos: sonda.dibujos });
	});

	// Lo que se junta desde el momento `desde`
	sonda.resumen = (desde = 0, saltear = 0) => {
		const cuadros = sonda.cuadros.filter((cuadro) => cuadro.t >= desde).slice(saltear);
		const tiempos = cuadros.map((cuadro) => cuadro.ms).sort((a, b) => a - b);
		const promedio = (lista) => lista.length ? lista.reduce((suma, valor) => suma + valor, 0) / lista.length : 0;
		const peso = (dato) => Object.values(dato.partes).reduce((suma, bytes) => suma + bytes, 0);
		const lista = [...recursos.values()].map((dato) => ({ detalle: dato.detalle, mb: peso(dato) / 1048576 })).sort((a, b) => b.mb - a.mb);
		return {
			cuadros: tiempos.length,
			procesador: promedio(tiempos),
			p99: tiempos[Math.floor(tiempos.length * 0.99)] ?? 0,
			peor: tiempos.at(-1) ?? 0,
			placa: promedio(sonda.placa.slice(-tiempos.length)),
			dibujos: promedio(cuadros.map((cuadro) => cuadro.dibujos)),
			motor: (sonda.memoria?.buffer.byteLength ?? 0) / 1048576,
			video: lista.reduce((suma, dato) => suma + dato.mb, 0),
			detalle: lista.filter((dato) => dato.mb > 0.2),
		};
	};
})();
