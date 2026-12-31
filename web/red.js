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
	const ANUNCIO = 2000, ESCUCHA = 1000, PREGUNTA = 400, INSISTIR = 1200, SIN_RESPUESTA = 7000, SIN_CONEXION = 12000;
	// Sin señales por este tiempo se vuelven a buscar por la cartelera, y si pasa tanto más se da por perdido
	const SE_CORTO = 3000, SIN_SENALES = 20000;
	// Cuánto queda abierta la cartelera si se mira la pantalla del equipo y no se busca nada
	const SIN_USAR = 120000;
	const MENSAJE_MAXIMO = 16384;
	// Con esto esperando para salir (una o dos fotos de la partida) no se agrega más: queda lista solo la última
	const COLA_MAXIMA = 1200;
	// Lo más que se le guarda al juego mientras no lee (está cargando, o frenado): de lo que se reemplaza, solo lo último
	const FOTOS_GUARDADAS = 16, AVISOS_GUARDADOS = 5000;
	// Con cuántas mediciones se calcula la demora
	const MEDICIONES = 7;
	// Si la demora sube tantos milisegundos sobre la mejor del último minuto, hay cola en el camino: no da abasto. Deja de
	// contar como tapada cuando baja de la segunda.
	const TAPADA = 100, DESTAPADA = 50, UN_MINUTO = 60;
	const ESTADO = 0, ENTRO = 1, SALIO = 2, DATOS = 3, DEMORA = 4;

	const texto = new TextEncoder(), lector = new TextDecoder();
	const esperar = (ms) => new Promise((listo) => setTimeout(listo, ms));
	const azar = (largo) => Array.from(crypto.getRandomValues(new Uint8Array(largo)), (n) => LETRAS[n % LETRAS.length]).join('');
	const aTexto = (bytes) => btoa(String.fromCharCode(...new Uint8Array(bytes)));
	// La de los navegadores nuevos es cuatro veces más rápida
	const aBytes = Uint8Array.fromBase64 ? (cadena) => Uint8Array.fromBase64(cadena) : (cadena) => {
		const letras = atob(cadena), bytes = new Uint8Array(letras.length);
		for (let i = 0; i < letras.length; i++) bytes[i] = letras.charCodeAt(i);
		return bytes;
	};

	// ---------- Lo que lee el juego: mensajes con el tipo, de quién es y el contenido

	let bandeja = [];
	let fotos = 0; // cuántos de los que esperan llegaron por el canal rápido
	const avisar = (tipo, lugar, contenido = new Uint8Array(), rapido = false) => {
		if (rapido && ++fotos > FOTOS_GUARDADAS) {
			bandeja.splice(bandeja.findIndex((mensaje) => mensaje.rapido), 1);
			fotos--;
		}
		bandeja.push({ tipo, lugar, contenido: new Uint8Array(contenido), rapido });
	};
	// Todo lo que llegó, en un solo viaje: cada mensaje con su largo adelante. Cruzar de a uno costaba más que el mensaje.
	const leer = () => {
		if (!bandeja.length) return null;
		const todo = new Uint8Array(bandeja.reduce((suma, { contenido }) => suma + contenido.length + 4, 0));
		let en = 0;
		for (const { tipo, lugar, contenido } of bandeja) {
			const largo = contenido.length + 2;
			todo[en] = largo & 255;
			todo[en + 1] = largo >> 8;
			todo[en + 2] = tipo;
			todo[en + 3] = lugar;
			todo.set(contenido, en + 4);
			en += largo + 2;
		}
		bandeja = [];
		fotos = 0;
		return todo.buffer;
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
				if (!this.cerrada) setTimeout(() => this.cerrada || this.conectar(conexion), 2000);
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
					if (this.vistos.size > 5000) this.vistos.clear();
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
			this.rescatando = false;
			this.vuelta = 0; // cuántas veces se rehízo el camino
			this.mediciones = []; // milisegundos que tardó cada mensaje en ir y volver, en el último minuto
			this.pierde = 0; // qué parte de lo que le mando por el canal rápido no le llega
			this.salieron = 0;
			this.llegaron = 0;
			this.contados = null; // cuántos había mandado el otro la última vez que lo dijo
			this.faltan = 0;
			this.ultima = null; // la que espera lugar para salir
			this.tiradas = 0; // cuántas no salieron por eso
			this.tapada = false;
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
				alAbrir(this);
				this.latir();
			};
			for (const canal of [this.rapido, this.seguro]) {
				canal.binaryType = 'arraybuffer';
				canal.onopen = abrir;
				canal.onclose = () => this.cerrar();
				canal.onmessage = ({ data }) => this.recibir(data, canal === this.rapido);
			}
			this.rapido.bufferedAmountLowThreshold = COLA_MAXIMA / 2;
			this.rapido.onbufferedamountlow = () => {
				const bytes = this.ultima;
				this.ultima = null;
				if (bytes) this.mandar(bytes);
			};
			this.pc.onconnectionstatechange = () => {
				if (this.pc.connectionState !== 'failed') return;
				if (this.abierto) rescatar(this);
				else this.cerrar();
			};
		}

		// Desde que los dos saben la dirección del otro, tiene un rato para abrirse
		apurar() {
			clearTimeout(this.limite);
			this.limite = setTimeout(() => this.abierto || this.cerrar(), SIN_CONEXION);
		}

		mandar(datos) {
			if (this.rapido.readyState !== 'open') return;
			this.salieron++;
			this.rapido.send(datos);
		}

		recibir(datos, rapido) {
			this.senal = performance.now();
			if (rapido) this.llegaron++;
			if (typeof datos !== 'string') {
				if (bandeja.length > AVISOS_GUARDADOS) this.cerrar(); // inunda: no es el juego
				else if (this.abierto && datos.byteLength <= MENSAJE_MAXIMO) avisar(DATOS, this.lugar, datos, rapido);
			} else if (datos.length > 60) {
				return;
			} else if (datos[0] === '?') {
				const [hora, total] = datos.slice(1).split(',');
				this.contar(Number(total));
				this.mandar('!' + hora + ',' + this.faltan.toFixed(3));
			} else if (datos[0] === '!') {
				const [hora, faltan] = datos.slice(1).split(',').map(Number);
				const tardo = performance.now() - hora;
				if (!(tardo >= 0 && tardo < 10000 && faltan >= 0 && faltan <= 1)) return;
				this.pierde = faltan;
				this.medir(tardo);
			}
		}

		// Cada tanto el otro dice cuántos mandó en total: comparado con los que llegaron, se sabe qué parte se pierde
		contar(total) {
			if (!Number.isFinite(total)) return;
			const esperados = total - (this.contados ?? total);
			if (this.contados !== null && esperados >= 0 && esperados < 8) return; // con tan pocos no se puede decir
			if (esperados > 0) this.faltan += (Math.max(0, 1 - this.llegaron / esperados) - this.faltan) * 0.3;
			this.contados = total;
			this.llegaron = 0;
		}

		// La del medio y no el promedio: una sola lenta (el juego cargando, un tirón) la dejaría mal por varios segundos
		medir(tardo) {
			this.mediciones.push(tardo);
			if (this.mediciones.length > UN_MINUTO) this.mediciones.shift();
			const recientes = this.mediciones.slice(-MEDICIONES).sort((a, b) => a - b);
			const ida = Math.round(recientes[recientes.length >> 1]);
			const cola = Math.min(...this.mediciones.slice(-3)) - Math.min(...this.mediciones);
			this.tapada = this.tiradas > 2 || cola > (this.tapada ? DESTAPADA : TAPADA);
			this.tiradas = 0;
			avisar(DEMORA, this.lugar, [ida & 255, ida >> 8, Math.round(this.pierde * 255), Number(this.tapada)]);
		}

		// Va por acá y no por el juego: sigue latiendo aunque el juego esté ocupado cargando
		latir() {
			const callado = performance.now() - this.senal;
			if (callado > SIN_SENALES) return this.cerrar();
			if (callado > SE_CORTO) rescatar(this);
			if (this.rapido.bufferedAmount < COLA_MAXIMA) this.mandar('?' + performance.now().toFixed(1) + ',' + (this.salieron + 1));
		}

		enviar(confiable, bytes) {
			if (confiable) {
				if (this.seguro.readyState === 'open') this.seguro.send(bytes);
			} else if (this.rapido.bufferedAmount < COLA_MAXIMA) {
				this.ultima = null;
				this.mandar(bytes);
			} else {
				this.tiradas++;
				this.ultima = bytes; // con la conexión tapada, la que esperaba ya es vieja: sale esta
			}
		}

		// La descripción con todas las direcciones adentro, para mandarla en un solo mensaje
		async describir(crear) {
			const completa = new Promise((listo) => {
				this.pc.onicecandidate = ({ candidate }) => {
					if (!candidate) listo();
					// Con la dirección pública ya alcanza: esperar a que contesten todos los STUN puede tardar segundos
					else if (candidate.type === 'srflx') setTimeout(listo, 80);
				};
			});
			await this.pc.setLocalDescription(await crear());
			await Promise.race([completa, esperar(2000)]);
			return this.pc.localDescription.sdp;
		}

		ofrecer(opciones) { return this.describir(() => this.pc.createOffer(opciones)); }

		async responder(oferta) {
			await this.pc.setRemoteDescription({ type: 'offer', sdp: oferta });
			return this.describir(() => this.pc.createAnswer());
		}

		aceptar(respuesta) { return this.pc.setRemoteDescription({ type: 'answer', sdp: respuesta }); }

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

	let vence = null; // el reloj de la cartelera que se abrió por las dudas
	let intento = 0; // cambia al salir: lo que quedó a medio hacer se da cuenta y no sigue
	let cartelera = null;
	let enlaces = new Map(); // por lugar: 0 es el anfitrión, y los invitados van de 1 a LUGARES
	let sala = null; // la que tengo abierta como anfitrión
	let alMensaje = () => {}; // respuestas que espero como invitado
	let vistas = new Map(); // salas públicas anunciadas
	let evitar = new Set(); // salas con las que no me pude conectar

	const nuevaCartelera = () => new Cartelera((tema, mensaje) => {
		if (tema.startsWith('publicas/')) {
			if (mensaje.n === 0) vistas.delete(tema.slice(9)); // ya no está
			else if (vistas.size < 500) vistas.set(tema.slice(9), { hora: Number(mensaje.h) || 0, jugadores: Number(mensaje.n) || 1, visto: performance.now(),
				k: typeof mensaje.k === 'string' ? mensaje.k : null });
		} else if (tema === 'preguntas') sala?.anunciar?.();
		else if (sala && tema === 's/' + sala.id) atender(sala, mensaje).catch(() => {});
		else alMensaje(tema, mensaje);
	});

	const abrirCartelera = async (este) => {
		clearTimeout(vence);
		cartelera ??= nuevaCartelera();
		const lista = await Promise.race([cartelera.lista, esperar(9000)]);
		if (este !== intento) return false;
		if (!lista) fallar('sin_servidor');
		return Boolean(lista);
	};

	const cerrarCartelera = () => {
		clearTimeout(vence);
		cartelera?.cerrar();
		cartelera = null;
	};

	const cerrarSala = () => {
		clearInterval(sala?.reloj);
		if (sala?.publica && sala.abierta) cartelera?.publicar('publicas/' + sala.id, { n: 0 });
	};

	// `conserva`: si la cartelera está abierta y nadie la usó, sirve para lo que sigue
	const salir = (conserva = false) => {
		intento++;
		cerrarSala();
		sala = null;
		if (!conserva || cartelera?.temas.size) cerrarCartelera();
		const abiertos = [...enlaces.values()];
		enlaces = new Map();
		for (const enlace of abiertos) enlace.cerrar();
		vistas = new Map();
		alMensaje = () => {};
		bandeja = [];
		fotos = 0;
	};

	const fallar = (motivo) => {
		salir();
		estado('error:' + motivo);
	};

	const abrirSala = async (este, id, publica) => {
		const claves = await crearClaves();
		if (este !== intento) return;
		sala = { id, publica, claves, abierta: true };
		cartelera.escuchar('s/' + id);
		if (publica) {
			let ultimo = -Infinity;
			// Con la clave en el anuncio, el que entra se ahorra un ida y vuelta para pedirla
			sala.anunciar = () => {
				if (!sala?.abierta || enlaces.size >= LUGARES || performance.now() - ultimo < 200) return;
				ultimo = performance.now();
				cartelera?.publicar('publicas/' + id, { h: new Date().getTimezoneOffset(), n: enlaces.size + 1, k: claves.publica });
			};
			sala.reloj = setInterval(sala.anunciar, ANUNCIO);
			cartelera.escuchar('preguntas');
			sala.anunciar();
		}
		estado('anfitrion:' + (publica ? '' : id));
	};

	// Alguien llama a la puerta de mi sala, o el que se cortó quiere volver. Las ofertas llevan adelante su número de vuelta:
	// va cifrado, así nadie puede mandar de nuevo una vieja.
	const atender = async (esta, mensaje) => {
		const de = mensaje.de;
		if (typeof de !== 'string' || !/^[A-Z0-9]{8,24}$/.test(de)) return;
		const responder = (respuesta) => cartelera?.publicar('j/' + de, respuesta);
		const conocido = [...enlaces.values()].find((enlace) => enlace.de === de);
		const hayLugar = () => sala === esta && esta.abierta && enlaces.size < LUGARES;
		if (mensaje.t === 'hola') {
			responder(hayLugar() ? { t: 'clave', k: esta.claves.publica } : { t: 'llena' });
		} else if (mensaje.t === 'oferta' && typeof mensaje.d === 'string') {
			// Insiste porque no le llegó la respuesta, o todavía se está armando
			if (conocido && !conocido.abierto) return conocido.respuesta && responder(conocido.respuesta);
			if (!conocido && typeof mensaje.k !== 'string') return;
			const clave = conocido?.clave ?? await compartida(esta.claves, mensaje.k);
			const [vuelta, oferta] = separar(await descifrar(clave, mensaje.d));
			if (conocido) {
				if (vuelta <= conocido.vuelta) return;
				conocido.vuelta = vuelta;
				const respuesta = await conocido.responder(oferta);
				if (conocido.vuelta === vuelta) responder({ t: 'respuesta', d: await cifrar(clave, vuelta + '\n' + respuesta) });
				return;
			}
			if (vuelta !== 0) return;
			if ([...enlaces.values()].some((enlace) => enlace.de === de)) return; // llegó dos veces a la vez
			if (!hayLugar()) return responder({ t: 'llena' });
			let lugar = 1;
			while (enlaces.has(lugar)) lugar++;
			const enlace = new Enlace(lugar, () => avisar(ENTRO, lugar), () => {
				if (enlaces.get(lugar) !== enlace) return;
				enlaces.delete(lugar);
				if (enlace.abierto) avisar(SALIO, lugar);
			});
			enlace.de = de;
			enlace.clave = clave;
			enlaces.set(lugar, enlace);
			enlace.apurar();
			try {
				const respuesta = await enlace.responder(oferta);
				enlace.respuesta = { t: 'respuesta', l: lugar, d: await cifrar(clave, '0\n' + respuesta) };
			} catch {
				return enlace.cerrar();
			}
			responder(enlace.respuesta);
		}
	};
	const separar = (cadena) => {
		const corte = cadena.indexOf('\n');
		return [Number(cadena.slice(0, corte)), cadena.slice(corte + 1)];
	};

	// Repite un pedido hasta que contesten algo de ese tipo. Devuelve la respuesta, o null si nadie contestó.
	const insistir = (yo, tipo, pedir, limite = SIN_RESPUESTA) => new Promise((listo) => {
		const este = intento;
		const terminar = (mensaje) => {
			clearTimeout(reloj);
			clearInterval(repetir);
			if (alMensaje === escuchar) alMensaje = () => {};
			listo(mensaje);
		};
		const escuchar = (tema, mensaje) => { if (tema === 'j/' + yo && (mensaje.t === tipo || mensaje.t === 'llena')) terminar(mensaje); };
		const reloj = setTimeout(() => terminar(null), limite);
		const repetir = setInterval(() => (este !== intento || pedir() === false) && terminar(null), INSISTIR);
		alMensaje = escuchar;
		pedir();
	});

	// Entra en una sala. `suClave` ya se sabe si es pública. Devuelve '' si pudo, o el motivo por el que no.
	const entrar = async (este, id, suClave = null) => {
		const yo = azar(16);
		const publica = suClave !== null;
		let resolver;
		const conectado = new Promise((listo) => { resolver = listo; });
		const enlace = new Enlace(0, () => resolver(true), () => {
			resolver(false);
			if (enlaces.get(0) !== enlace) return;
			enlaces.delete(0);
			if (enlace.abierto) avisar(SALIO, 0);
		});
		enlaces.set(0, enlace);
		const sinEntrar = (motivo) => {
			enlace.cerrar();
			return este === intento ? motivo : 'cancelado';
		};
		// Mientras contestan se van averiguando las direcciones propias: las dos cosas tardan
		const preparado = Promise.all([crearClaves(), enlace.ofrecer()]);
		preparado.catch(() => {});
		cartelera.escuchar('j/' + yo);
		if (!publica) {
			const saludo = await insistir(yo, 'clave', () => cartelera?.publicar('s/' + id, { t: 'hola', de: yo }));
			if (este !== intento || !saludo) return sinEntrar('no_existe');
			if (saludo.t === 'llena') return sinEntrar('llena');
			suClave = saludo.k;
		}
		estado('conectando');
		const [claves, oferta] = await preparado;
		const clave = await compartida(claves, suClave);
		const pedido = { t: 'oferta', de: yo, k: claves.publica, d: await cifrar(clave, '0\n' + oferta) };
		if (este !== intento) return sinEntrar('cancelado');
		// Si avisó que esa sala ya no está, no tiene sentido seguir
		const respuesta = await insistir(yo, 'respuesta', () => (publica && !vistas.has(id) ? false : cartelera?.publicar('s/' + id, pedido)));
		if (este !== intento || respuesta?.t !== 'respuesta') return sinEntrar(respuesta ? 'llena' : 'sin_conexion');
		enlace.apurar();
		await enlace.aceptar(separar(await descifrar(clave, respuesta.d))[1]);
		if (!await conectado) return sinEntrar('sin_conexion');
		Object.assign(enlace, { clave, yo, sala: id });
		cerrarCartelera();
		estado('unido:' + Number(respuesta.l));
		return '';
	};

	// Se cortó la conexión en el medio (cambió de wifi, se cayó internet un rato). Se vuelven a encontrar por la cartelera y
	// arman otro camino por debajo: los canales son los mismos, así que lo que no llegó llega ahora y la partida sigue.
	const rescatar = async (enlace) => {
		if (enlace.rescatando || enlace.cerrado) return;
		enlace.rescatando = true;
		const este = intento;
		const seguia = enlace.senal;
		const sigue = () => !enlace.cerrado && enlace.senal === seguia;
		try {
			if (enlace.lugar === 0) estado('reconectando');
			cartelera ??= nuevaCartelera();
			if (enlace.lugar === 0) {
				cartelera.escuchar('j/' + enlace.yo);
				await Promise.race([cartelera.lista, esperar(SIN_SENALES)]);
				while (sigue()) {
					const vuelta = ++enlace.vuelta;
					const d = await cifrar(enlace.clave, vuelta + '\n' + await enlace.ofrecer({ iceRestart: true }));
					const respuesta = await insistir(enlace.yo, 'respuesta', () => (sigue() ? cartelera?.publicar('s/' + enlace.sala, { t: 'oferta', de: enlace.yo, d }) : false), INSISTIR * 2.5);
					if (!respuesta || !sigue()) continue;
					const [cual, sdp] = separar(await descifrar(enlace.clave, respuesta.d));
					if (cual !== vuelta) continue;
					await enlace.aceptar(sdp);
					for (let i = 0; i < 25 && sigue(); i++) await esperar(100);
				}
			} else {
				cartelera.escuchar('s/' + sala.id);
				while (sigue()) await esperar(200);
			}
		} catch (error) {
			console.warn('No se pudo rehacer la conexión:', error);
		} finally {
			enlace.rescatando = false;
			if (enlace.lugar === 0 && !enlace.cerrado) estado('volvio');
			// La cartelera se cierra cuando ya no falta nadie, salvo que la sala siga abierta
			if (este === intento && !sala?.abierta && ![...enlaces.values()].some((otro) => otro.rescatando)) cerrarCartelera();
		}
	};

	// Primero las de husos horarios parecidos (suelen estar más cerca) y, entre esas, las que ya tienen gente
	// Con una sala propia y vacía, solo se deja por otra con gente o de nombre menor: así dos no se cruzan.
	const mejorSala = (mia = null) => {
		const aca = new Date().getTimezoneOffset();
		return [...vistas].filter(([id, s]) => performance.now() - s.visto < ANUNCIO * 2.5 && s.k && !evitar.has(id) && id !== mia
			&& (mia === null || s.jugadores > 1 || id < mia))
			.sort(([a, x], [b, y]) => Math.round(Math.abs(x.hora - aca) / 180) - Math.round(Math.abs(y.hora - aca) / 180)
				|| y.jugadores - x.jugadores || (a < b ? -1 : 1))[0]?.[0];
	};

	const comenzar = async (tarea) => {
		salir(true);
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
		// Las salas se anuncian cada tanto, pero si alguien pregunta contestan en el acto
		let pregunto = -Infinity;
		while (este === intento && performance.now() < limite && !mejorSala()) {
			if (performance.now() - pregunto > PREGUNTA) {
				pregunto = performance.now();
				cartelera.publicar('preguntas', {});
			}
			await esperar(50);
		}
		if (mejorSala()) await esperar(200); // por si aparece otra mejor
		const mia = azar(8);
		evitar.add(mia);
		while (este === intento) {
			const otra = mejorSala(sala ? mia : null);
			if (otra && enlaces.size === 0) {
				cerrarSala();
				sala = null;
				// Cualquiera puede anunciar una sala que no existe: si no se puede entrar, se sigue con otra
				const motivo = await entrar(este, otra, vistas.get(otra).k).catch(() => 'sin_conexion');
				if (!motivo || este !== intento) return;
				enlaces.get(0)?.cerrar();
				evitar.add(otra);
				estado('buscando');
			} else if (!sala) {
				await abrirSala(este, mia, true);
			} else if (!sala.abierta) {
				return;
			}
			await esperar(100);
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
		leer,
		enviar(lugar, confiable, base64) {
			const bytes = aBytes(base64);
			for (const enlace of enlaces.values()) {
				if (enlace.abierto && (lugar === TODOS || lugar === enlace.lugar)) enlace.enviar(confiable, bytes);
			}
		},
		// Se abrió la pantalla del equipo: la cartelera se va conectando, que es lo que más tarda de encontrarse
		preparar() {
			if (cartelera || enlaces.size || !window.RTCPeerConnection) return;
			cartelera = nuevaCartelera();
			vence = setTimeout(cerrarCartelera, SIN_USAR);
		},
		buscar: () => { buscar(); },
		crear: () => { comenzar((este) => abrirSala(este, azar(LARGO_CODIGO), false)); },
		unirse: (codigo) => { comenzar(async (este) => { const motivo = await entrar(este, codigo); if (motivo && este === intento) fallar(motivo); }); },
		// La partida empieza: no entra nadie más y las carteleras ya no hacen falta
		empezar() {
			cerrarSala();
			if (sala) sala.abierta = false;
			cerrarCartelera();
		},
		salir: () => salir(),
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
