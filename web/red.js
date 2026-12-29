// La red del multijugador. Las partidas van directo de un navegador al otro (WebRTC): no hay servidor del juego.
//
// Para encontrarse, los navegadores se dejan mensajes en dos carteleras públicas y gratuitas (MQTT). Por ahí pasa solo
// la presentación, cifrada; apenas se conectan entre ellos, la cartelera se cierra. Con una de las dos alcanza.
// El juego lo usa desde scripts/net/web_link.gd.
window.redCombinada = (() => {
	const CARTELERAS = ['wss://broker.emqx.io:8084/mqtt', 'wss://broker.hivemq.com:8884/mqtt'];
	// Le dicen a cada uno cuál es su dirección en internet
	const STUN = [{ urls: ['stun:stun.l.google.com:19302', 'stun:stun.cloudflare.com:3478'] }];
	// Solo se encuentran los que tienen la misma versión del juego
	const RAIZ = 'lacombinada/' + (new URL(document.currentScript.src).searchParams.get('v') || 'local') + '/';
	const LUGARES = 3; // además del anfitrión
	const LETRAS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; // sin las que se confunden: I, L, O, 0 y 1
	const LARGO_CODIGO = 5;
	const TODOS = 255;
	const ANUNCIO = 2000, ESCUCHA = 2600, SALUDO = 1000, SIN_RESPUESTA = 7000, SIN_CONEXION = 12000, SIN_SENALES = 9000;
	const MENSAJE_MAXIMO = 16384;
	// Lo que puede quedar esperando para salir: unas tres fotos de la partida. Con más, llegarían viejas
	const COLA_MAXIMA = 1500;
	// Con cuántas mediciones se calcula la demora
	const MEDICIONES = 7;
	const ESTADO = 0, ENTRO = 1, SALIO = 2, DATOS = 3;

	const texto = new TextEncoder(), lector = new TextDecoder();
	const esperar = (ms) => new Promise((listo) => setTimeout(listo, ms));
	const azar = (largo) => Array.from(crypto.getRandomValues(new Uint8Array(largo)), (n) => LETRAS[n % LETRAS.length]).join('');
	const aTexto = (bytes) => btoa(String.fromCharCode(...new Uint8Array(bytes)));
	const aBytes = (cadena) => Uint8Array.from(atob(cadena), (letra) => letra.charCodeAt(0));

	// ---------- Lo que lee el juego: bytes con el tipo, de quién es y el contenido

	let bandeja = [];
	const avisar = (tipo, lugar, contenido = new Uint8Array()) => {
		const mensaje = new Uint8Array(contenido.byteLength + 2);
		mensaje[0] = tipo;
		mensaje[1] = lugar;
		mensaje.set(new Uint8Array(contenido), 2);
		bandeja.push(mensaje.buffer);
	};
	const estado = (cual) => avisar(ESTADO, 0, texto.encode(cual));

	// ---------- Cartelera: lo mínimo de MQTT para publicar y escuchar

	const campo = (cadena) => { const b = texto.encode(cadena); return [b.length >> 8, b.length & 255, ...b]; };
	const paquete = (tipo, cuerpo) => {
		const largo = [];
		let falta = cuerpo.length;
		do {
			largo.push((falta % 128) | (falta > 127 ? 128 : 0));
			falta >>= 7;
		} while (falta > 0);
		return new Uint8Array([tipo, ...largo, ...cuerpo]);
	};

	class Cartelera {
		constructor(alRecibir) {
			this.alRecibir = alRecibir;
			this.temas = new Set();
			this.vistos = new Set();
			this.cerrada = false;
			this.lista = new Promise((listo) => { this.hayUna = listo; });
			this.conexiones = CARTELERAS.map((direccion) => this.conectar({ direccion }));
			this.latido = setInterval(() => this.mandar(paquete(0xc0, [])), 25000);
		}

		conectar(conexion) {
			const ws = new WebSocket(conexion.direccion, 'mqtt');
			ws.binaryType = 'arraybuffer';
			conexion.ws = ws;
			conexion.lista = false;
			let sobra = new Uint8Array();
			ws.onopen = () => ws.send(paquete(0x10, [...campo('MQTT'), 4, 2, 0, 60, ...campo('lc' + azar(16))]));
			ws.onmessage = ({ data }) => {
				const junto = new Uint8Array(sobra.length + data.byteLength);
				junto.set(sobra);
				junto.set(new Uint8Array(data), sobra.length);
				sobra = this.leer(conexion, junto);
			};
			ws.onclose = () => {
				conexion.lista = false;
				if (!this.cerrada) setTimeout(() => this.cerrada || this.conectar(conexion), 4000);
			};
			return conexion;
		}

		// Un mensaje de la conexión puede traer varios paquetes, o la mitad de uno. Devuelve lo que quedó sin leer.
		leer(conexion, bytes) {
			let desde = 0;
			while (bytes.length - desde >= 2) {
				let largo = 0, i = desde + 1, peso = 1, byte;
				do {
					if (i >= bytes.length) return bytes.slice(desde);
					byte = bytes[i++];
					largo += (byte & 127) * peso;
					peso *= 128;
				} while (byte & 128);
				if (i + largo > bytes.length) return bytes.slice(desde);
				this.recibir(conexion, bytes[desde] >> 4, bytes.subarray(i, i + largo));
				desde = i + largo;
			}
			return bytes.slice(desde);
		}

		recibir(conexion, tipo, cuerpo) {
			if (tipo === 2 && cuerpo[1] === 0) {
				conexion.lista = true;
				for (const tema of this.temas) conexion.ws.send(this.suscripcion(tema));
				this.hayUna(true);
			} else if (tipo === 3 && cuerpo.length < MENSAJE_MAXIMO) {
				const fin = 2 + (cuerpo[0] << 8 | cuerpo[1]);
				// Cualquiera puede escribir en una cartelera pública: lo que no se entiende se ignora
				try {
					const mensaje = JSON.parse(lector.decode(cuerpo.subarray(fin)));
					if (typeof mensaje.m !== 'string' || this.vistos.has(mensaje.m)) return; // ya llegó por la otra
					this.vistos.add(mensaje.m);
					this.alRecibir(lector.decode(cuerpo.subarray(2, fin)).slice(RAIZ.length), mensaje);
				} catch { /* basura */ }
			}
		}

		suscripcion(tema) { return paquete(0x82, [0, 1, ...campo(RAIZ + tema), 0]); }

		mandar(bytes) {
			for (const { ws, lista } of this.conexiones) if (lista && ws.readyState === 1) ws.send(bytes);
		}

		escuchar(tema) {
			this.temas.add(tema);
			this.mandar(this.suscripcion(tema));
		}

		publicar(tema, mensaje) {
			this.mandar(paquete(0x30, [...campo(RAIZ + tema), ...texto.encode(JSON.stringify({ ...mensaje, m: azar(12) }))]));
		}

		cerrar() {
			this.cerrada = true;
			clearInterval(this.latido);
			for (const { ws } of this.conexiones) ws.close();
		}
	}

	// ---------- Cifrado de la presentación: ahí viajan las direcciones de internet, y las carteleras son públicas

	const CURVA = { name: 'ECDH', namedCurve: 'P-256' };
	const crearClaves = async () => {
		const par = await crypto.subtle.generateKey(CURVA, false, ['deriveKey']);
		return { par, publica: aTexto(await crypto.subtle.exportKey('raw', par.publicKey)) };
	};
	const compartida = async (claves, ajena) => crypto.subtle.deriveKey(
		{ name: 'ECDH', public: await crypto.subtle.importKey('raw', aBytes(ajena), CURVA, false, []) },
		claves.par.privateKey, { name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt']);
	const cifrar = async (clave, cadena) => {
		const iv = crypto.getRandomValues(new Uint8Array(12));
		return aTexto(iv) + '.' + aTexto(await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, clave, texto.encode(cadena)));
	};
	const descifrar = async (clave, cadena) => {
		const [iv, datos] = cadena.split('.').map(aBytes);
		return lector.decode(await crypto.subtle.decrypt({ name: 'AES-GCM', iv }, clave, datos));
	};

	// ---------- Conexión directa con otro navegador

	class Enlace {
		constructor(lugar, alAbrir, alCerrar) {
			this.lugar = lugar;
			this.abierto = false;
			this.cerrado = false;
			this.ida = 0; // milisegundos que tarda un mensaje en ir y volver: lo típico de las últimas mediciones
			this.mediciones = [];
			this.alCerrar = alCerrar;
			this.pc = new RTCPeerConnection({ iceServers: STUN });
			// Uno no reenvía lo que se pierde (posiciones: enseguida llega otra más nueva); el otro no pierde nada
			this.rapido = this.pc.createDataChannel('rapido', { negotiated: true, id: 0, ordered: false, maxRetransmits: 0 });
			this.seguro = this.pc.createDataChannel('seguro', { negotiated: true, id: 1 });
			const abrir = () => {
				if (this.abierto || this.cerrado || this.rapido.readyState !== 'open' || this.seguro.readyState !== 'open') return;
				this.abierto = true;
				this.senal = performance.now();
				this.latido = setInterval(() => this.latir(), 1000);
				this.latir();
				alAbrir(this);
			};
			for (const canal of [this.rapido, this.seguro]) {
				canal.binaryType = 'arraybuffer';
				canal.onopen = abrir;
				canal.onclose = () => this.cerrar();
				canal.onmessage = ({ data }) => this.recibir(data);
			}
			this.pc.onconnectionstatechange = () => { if (this.pc.connectionState === 'failed') this.cerrar(); };
			this.limite = setTimeout(() => this.abierto || this.cerrar(), SIN_CONEXION);
		}

		recibir(datos) {
			this.senal = performance.now();
			if (typeof datos !== 'string') {
				if (this.abierto && datos.byteLength <= MENSAJE_MAXIMO) avisar(DATOS, this.lugar, datos);
			} else if (datos[0] === '?') {
				if (this.seguro.readyState === 'open') this.rapido.send('!' + datos.slice(1, 24));
			} else if (datos[0] === '!') {
				const tardo = performance.now() - Number(datos.slice(1));
				if (tardo >= 0 && tardo < 10000) this.medir(tardo);
			}
		}

		// La del medio y no el promedio: una sola lenta (el juego cargando, un tirón) la dejaría mal por varios segundos
		medir(tardo) {
			this.mediciones.push(tardo);
			if (this.mediciones.length > MEDICIONES) this.mediciones.shift();
			this.ida = [...this.mediciones].sort((a, b) => a - b)[this.mediciones.length >> 1];
		}

		// Va por acá y no por el juego: sigue latiendo aunque el juego esté ocupado cargando
		latir() {
			if (performance.now() - this.senal > SIN_SENALES) this.cerrar();
			else if (this.rapido.readyState === 'open') this.rapido.send('?' + performance.now());
		}

		enviar(confiable, bytes) {
			const canal = confiable ? this.seguro : this.rapido;
			// Con la conexión tapada, una posición vieja solo la taparía más
			if (canal.readyState === 'open' && (confiable || canal.bufferedAmount < COLA_MAXIMA)) canal.send(bytes);
		}

		// La descripción con todas las direcciones adentro, para mandarla en un solo mensaje
		async describir(descripcion) {
			const completa = new Promise((listo) => {
				this.pc.onicecandidate = ({ candidate }) => {
					if (!candidate) listo();
					// Con la dirección pública ya alcanza: esperar a que contesten todos los STUN puede tardar segundos
					else if (candidate.type === 'srflx') setTimeout(listo, 200);
				};
			});
			await this.pc.setLocalDescription(descripcion);
			await Promise.race([completa, esperar(2500)]);
			return this.pc.localDescription.sdp;
		}

		cerrar() {
			if (this.cerrado) return;
			this.cerrado = true;
			clearTimeout(this.limite);
			clearInterval(this.latido);
			this.pc.close();
			this.alCerrar(this);
		}
	}

	// ---------- Salas

	let intento = 0; // cambia al salir: lo que quedó a medio hacer se da cuenta y no sigue
	let cartelera = null;
	let enlaces = new Map(); // por lugar: 0 es el anfitrión, y los invitados van de 1 a LUGARES
	let sala = null; // la que tengo abierta como anfitrión
	let alMensaje = () => {}; // respuestas que espero como invitado
	let vistas = new Map(); // salas públicas anunciadas
	let evitar = new Set(); // salas con las que no me pude conectar

	const abrirCartelera = async (este) => {
		cartelera = new Cartelera((tema, mensaje) => {
			if (tema.startsWith('publicas/')) {
				vistas.set(tema.slice(9), { hora: Number(mensaje.h) || 0, jugadores: Number(mensaje.n) || 1, visto: performance.now() });
			} else if (sala && tema === 's/' + sala.id) atender(sala, mensaje).catch(() => {});
			else alMensaje(tema, mensaje);
		});
		const lista = await Promise.race([cartelera.lista, esperar(9000)]);
		if (este !== intento) return false;
		if (!lista) fallar('sin_servidor');
		return Boolean(lista);
	};

	const cerrarCartelera = () => {
		cartelera?.cerrar();
		cartelera = null;
	};

	const salir = () => {
		intento++;
		clearInterval(sala?.anuncio);
		sala = null;
		cerrarCartelera();
		const abiertos = [...enlaces.values()];
		enlaces = new Map();
		for (const enlace of abiertos) enlace.cerrar();
		vistas = new Map();
		alMensaje = () => {};
		bandeja = [];
	};

	const fallar = (motivo) => {
		salir();
		estado('error:' + motivo);
	};

	const abrirSala = async (este, id, publica) => {
		const claves = await crearClaves();
		if (este !== intento) return;
		sala = { id, publica, claves, saludos: new Map(), abierta: true };
		cartelera.escuchar('s/' + id);
		if (publica) {
			const anunciar = () => {
				if (sala?.abierta && enlaces.size < LUGARES) {
					cartelera?.publicar('publicas/' + id, { h: new Date().getTimezoneOffset(), n: enlaces.size + 1 });
				}
			};
			sala.anuncio = setInterval(anunciar, ANUNCIO);
			anunciar();
		}
		estado('anfitrion:' + (publica ? '' : id));
	};

	// Alguien llama a la puerta de mi sala
	const atender = async (esta, mensaje) => {
		const de = mensaje.de;
		if (typeof de !== 'string' || !/^[A-Z0-9]{8,24}$/.test(de)) return;
		const responder = (respuesta) => cartelera?.publicar('j/' + de, respuesta);
		if (mensaje.t === 'hola' && typeof mensaje.k === 'string') {
			if (!esta.abierta || enlaces.size >= LUGARES) return responder({ t: 'llena' });
			if (esta.saludos.size > 60) esta.saludos.clear();
			esta.saludos.set(de, await compartida(esta.claves, mensaje.k));
			responder({ t: 'clave', k: esta.claves.publica });
		} else if (mensaje.t === 'oferta' && esta.saludos.has(de)) {
			const clave = esta.saludos.get(de);
			esta.saludos.delete(de);
			const sdp = await descifrar(clave, mensaje.d);
			let lugar = 1;
			while (enlaces.has(lugar)) lugar++;
			if (sala !== esta || !esta.abierta || lugar > LUGARES) return responder({ t: 'llena' });
			const enlace = new Enlace(lugar, () => avisar(ENTRO, lugar), () => {
				if (enlaces.get(lugar) !== enlace) return;
				enlaces.delete(lugar);
				if (enlace.abierto) avisar(SALIO, lugar);
			});
			enlaces.set(lugar, enlace);
			await enlace.pc.setRemoteDescription({ type: 'offer', sdp });
			const respuesta = await enlace.describir(await enlace.pc.createAnswer());
			responder({ t: 'respuesta', l: lugar, d: await cifrar(clave, respuesta) });
		}
	};

	// Entra en una sala. Devuelve '' si pudo, o el motivo por el que no.
	const entrar = async (este, id) => {
		const yo = azar(16);
		const claves = await crearClaves();
		const esperarRespuesta = (tipo, limite) => new Promise((listo) => {
			const reloj = setTimeout(() => listo(null), limite);
			alMensaje = (tema, mensaje) => {
				if (tema !== 'j/' + yo || (mensaje.t !== tipo && mensaje.t !== 'llena')) return;
				clearTimeout(reloj);
				listo(mensaje);
			};
		});
		cartelera.escuchar('j/' + yo);
		const saludar = () => cartelera?.publicar('s/' + id, { t: 'hola', de: yo, k: claves.publica });
		const insistir = setInterval(saludar, SALUDO);
		const saludo = esperarRespuesta('clave', SIN_RESPUESTA);
		saludar();
		const suClave = await saludo;
		clearInterval(insistir);
		if (este !== intento) return 'cancelado';
		if (!suClave) return 'no_existe';
		if (suClave.t === 'llena') return 'llena';
		estado('conectando');
		const clave = await compartida(claves, suClave.k);
		let resolver;
		const conectado = new Promise((listo) => { resolver = listo; });
		const enlace = new Enlace(0, () => resolver(true), () => {
			resolver(false);
			if (enlaces.get(0) !== enlace) return;
			enlaces.delete(0);
			if (enlace.abierto) avisar(SALIO, 0);
		});
		enlaces.set(0, enlace);
		const oferta = await enlace.describir(await enlace.pc.createOffer());
		if (este !== intento) return 'cancelado';
		const espera = esperarRespuesta('respuesta', SIN_RESPUESTA);
		cartelera.publicar('s/' + id, { t: 'oferta', de: yo, d: await cifrar(clave, oferta) });
		const respuesta = await espera;
		if (este !== intento) return 'cancelado';
		if (respuesta?.t !== 'respuesta') {
			enlace.cerrar();
			return respuesta ? 'llena' : 'sin_conexion';
		}
		await enlace.pc.setRemoteDescription({ type: 'answer', sdp: await descifrar(clave, respuesta.d) });
		if (!await conectado) return este === intento ? 'sin_conexion' : 'cancelado';
		cerrarCartelera();
		estado('unido:' + Number(respuesta.l));
		return '';
	};

	// Primero las de husos horarios parecidos (suelen estar más cerca) y, entre esas, las que ya tienen gente
	// Con una sala propia y vacía, solo se deja por otra con gente o de nombre menor: así dos no se cruzan.
	const mejorSala = (mia = null) => {
		const aca = new Date().getTimezoneOffset();
		return [...vistas].filter(([id, s]) => performance.now() - s.visto < ANUNCIO * 2.5 && !evitar.has(id) && id !== mia
			&& (mia === null || s.jugadores > 1 || id < mia))
			.sort(([a, x], [b, y]) => Math.round(Math.abs(x.hora - aca) / 180) - Math.round(Math.abs(y.hora - aca) / 180)
				|| y.jugadores - x.jugadores || (a < b ? -1 : 1))[0]?.[0];
	};

	const comenzar = async (tarea) => {
		salir();
		const este = intento;
		if (!window.RTCPeerConnection || !crypto.subtle) return fallar('navegador');
		estado('buscando');
		try {
			if (await abrirCartelera(este)) await tarea(este);
		} catch (error) {
			console.error(error);
			if (este === intento) fallar('sin_conexion');
		}
	};

	// Se suma a una sala abierta. Si no hay, abre una y espera, pero sigue mirando: si dos abren a la vez, uno se pasa a la del otro.
	const buscar = () => comenzar(async (este) => {
		cartelera.escuchar('publicas/+');
		const limite = performance.now() + ESCUCHA;
		while (performance.now() < limite && !mejorSala()) await esperar(100);
		if (mejorSala()) await esperar(400); // por si aparece otra mejor
		const mia = azar(8);
		while (este === intento) {
			const otra = mejorSala(sala ? mia : null);
			const solo = !sala || (enlaces.size === 0 && sala.saludos.size === 0);
			if (otra && solo) {
				clearInterval(sala?.anuncio);
				sala = null;
				const motivo = await entrar(este, otra);
				if (!motivo || este !== intento) return;
				evitar.add(otra);
				estado('buscando');
			} else if (!sala) {
				await abrirSala(este, mia, true);
			} else if (!sala.abierta) {
				return;
			}
			await esperar(300);
			// Un saludo que no siguió no puede dejar la sala trabada
			if (sala?.saludos.size && enlaces.size === 0) {
				sala.desde ??= performance.now();
				if (performance.now() - sala.desde > SIN_RESPUESTA) { sala.saludos.clear(); sala.desde = undefined; }
			}
		}
	});

	// ---------- El juego sigue andando con la pestaña tapada: si es el anfitrión, los demás dependen de él

	const pedirCuadro = window.requestAnimationFrame.bind(window);
	const cancelarCuadro = window.cancelAnimationFrame.bind(window);
	const pendientes = new Map();
	let reloj = null;
	const correrPendientes = () => {
		const ahora = performance.now();
		for (const [id, funcion] of [...pendientes]) {
			if (!pendientes.delete(id)) continue;
			cancelarCuadro(id);
			funcion(ahora);
		}
	};
	window.requestAnimationFrame = (funcion) => {
		const id = pedirCuadro((ahora) => { if (pendientes.delete(id)) funcion(ahora); });
		pendientes.set(id, funcion);
		return id;
	};
	window.cancelAnimationFrame = (id) => {
		pendientes.delete(id);
		cancelarCuadro(id);
	};
	// Los relojes de una pestaña tapada van a uno por segundo; los de un Worker, no
	const revisarReloj = () => {
		const hace_falta = document.hidden && enlaces.size > 0;
		if (hace_falta && !reloj) {
			reloj = new Worker(URL.createObjectURL(new Blob(['setInterval(() => postMessage(0), 33)'])));
			reloj.onmessage = correrPendientes;
		} else if (!hace_falta && reloj) {
			reloj.terminate();
			reloj = null;
		}
	};
	document.addEventListener('visibilitychange', revisarReloj);
	// Al cerrar la página los demás se enteran en el acto, sin esperar a que se corte la señal
	window.addEventListener('pagehide', () => { if (cartelera || enlaces.size) fallar('cortado'); });
	setInterval(revisarReloj, 1000);

	return {
		leer: () => bandeja.shift() ?? null,
		enviar(lugar, confiable, base64) {
			const bytes = aBytes(base64);
			for (const enlace of enlaces.values()) {
				if (enlace.abierto && (lugar === TODOS || lugar === enlace.lugar)) enlace.enviar(confiable, bytes);
			}
		},
		latencia: (lugar) => enlaces.get(lugar)?.ida ?? 0,
		buscar: () => { buscar(); },
		crear: () => { comenzar((este) => abrirSala(este, azar(LARGO_CODIGO), false)); },
		unirse: (codigo) => { comenzar(async (este) => { const motivo = await entrar(este, codigo); if (motivo && este === intento) fallar(motivo); }); },
		// La partida empieza: no entra nadie más y las carteleras ya no hacen falta
		empezar() {
			clearInterval(sala?.anuncio);
			if (sala) sala.abierta = false;
			cerrarCartelera();
		},
		salir,
		// El código que viene en un enlace de invitación (…/#sala=ABCDE), una sola vez
		invitacion() {
			const codigo = new URLSearchParams(location.hash.slice(1)).get('sala') ?? '';
			if (codigo) history.replaceState(null, '', location.pathname + location.search);
			return codigo.toUpperCase().slice(0, LARGO_CODIGO);
		},
		copiarEnlace(codigo) {
			navigator.clipboard?.writeText(location.origin + location.pathname + '#sala=' + codigo).catch(() => {});
		},
	};
})();
