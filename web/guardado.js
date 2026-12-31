// Guarda el juego en el disco del jugador, para que volver a entrar no baje nada y una versión nueva baje solo lo que cambió.
//
// - La página se pide siempre a la red: nadie se queda en una versión vieja. La guardada se usa solo si no hay internet.
// - Lo demás se pide con la huella de su contenido (`?v=`): si está guardado con esa huella, es exactamente ese archivo.
// - Se guarda recién con el juego andando, y solo si lo que llegó tiene esa huella: mientras GitHub publica puede dar uno viejo.
//
// Si algún día hay que sacarlo, no alcanza con borrar este archivo, porque los jugadores ya lo tienen. Hay que publicarlo con esto solo:
//   self.addEventListener('activate', (e) => e.waitUntil(caches.delete('lacombinada').then(() => self.registration.unregister())));
//
// El motor y los recursos se guardan ya descomprimidos: la segunda vez abren más rápido.
importScripts('descarga.js?v=HUELLA(descarga.js)');
const CAJA = 'lacombinada'; // las otras páginas de la misma cuenta de GitHub comparten el lugar: no hay que tocar lo ajeno
const PAGINA = self.registration.scope;

const guardado = async (direccion) => {
	try {
		return await (await caches.open(CAJA)).match(direccion);
	} catch {
		return undefined; // sin disco se sigue por la red, como si esto no existiera
	}
};

const pedirPagina = async () => {
	try {
		// "no-cache" le pregunta a GitHub si cambió, en vez de confiar 10 minutos en la que ya bajó
		const respuesta = await fetch(PAGINA, { cache: 'no-cache', redirect: 'manual' });
		if (respuesta.status < 500) return respuesta;
		return await guardado(PAGINA) ?? respuesta;
	} catch (error) {
		const vieja = await guardado(PAGINA);
		if (vieja) return vieja;
		throw error;
	}
};

const pedirArchivo = async (pedido) => await guardado(pedido.url) ?? fetch(pedido);

const pedirSinHuella = (pedido) => fetch(pedido).catch(async (error) => {
	const viejo = await guardado(pedido.url);
	if (viejo) return viejo;
	throw error;
});

const huella = async (bytes) => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', bytes)), (n) => n.toString(16).padStart(2, '0')).join('');

const guardar = async ({ version, archivos }) => {
	const pagina = await fetch(PAGINA, { cache: 'no-cache' });
	const texto = await pagina.text();
	// Una pestaña que quedó abierta con la versión anterior no borra ni pisa lo de la nueva
	if (!pagina.ok || !texto.includes(version)) return;
	const caja = await caches.open(CAJA);
	const quedan = new Set([PAGINA]);
	let completo = true;
	for (const [archivo, esperada] of Object.entries(archivos)) {
		const direccion = new URL(archivo, PAGINA).href;
		quedan.add(direccion);
		const conHuella = archivo.includes('?v=');
		if (conHuella && await caja.match(direccion)) continue;
		const viajaComprimido = /\.(wasm|pck)\?/.test(archivo);
		// Recién se bajó: sale de lo que guarda el navegador, no de internet
		const respuesta = await fetch(viajaComprimido ? direccion.replace('?', '.lzma?') : direccion);
		if (!respuesta.ok) {
			completo = false;
			continue;
		}
		const bytes = await (viajaComprimido ? new Response(abrirLzma(respuesta.body)) : respuesta).arrayBuffer();
		if ((await huella(bytes)).startsWith(esperada)) {
			const tipo = archivo.startsWith('index.wasm') ? 'application/wasm' : respuesta.headers.get('Content-Type') ?? '';
			await caja.put(direccion, new Response(bytes, { headers: { 'Content-Type': tipo } }));
		} else completo = false;
	}
	// Lo viejo se borra al final: hasta acá, sin internet se podía seguir jugando con lo anterior
	if (!completo) return;
	await caja.put(PAGINA, new Response(texto, { headers: { 'Content-Type': 'text/html; charset=utf-8' } }));
	for (const pedido of await caja.keys()) if (!quedan.has(pedido.url)) await caja.delete(pedido);
};

self.addEventListener('install', () => self.skipWaiting());

self.addEventListener('message', (evento) => evento.waitUntil(guardar(evento.data).catch((error) => console.warn('No se pudo guardar el juego:', error))));

self.addEventListener('fetch', (evento) => {
	const pedido = evento.request;
	const url = new URL(pedido.url);
	if (pedido.method !== 'GET' || !url.href.startsWith(PAGINA)) return;
	if (pedido.mode === 'navigate') {
		if (url.origin + url.pathname === PAGINA) evento.respondWith(pedirPagina());
	} else if (url.searchParams.has('v')) evento.respondWith(pedirArchivo(pedido));
	else if (url.pathname.endsWith('.worklet.js')) evento.respondWith(pedirSinHuella(pedido));
	// La música no pasa por acá: se escucha a medida que baja y el navegador ya la guarda
});
