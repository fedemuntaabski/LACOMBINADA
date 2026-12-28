---
name: balance
description: Ajustar o analizar el balance de La Combinada (daño, vida, velocidad, oleadas, experiencia, mejoras, combustible, jefes). Usar cuando se pida que algo sea más fuerte, débil, difícil, fácil, largo o justo, cuando un arma "no sirva" o "esté rota", o antes de tocar scripts/config/game_config.gd.
---

# Balance

Todos los números del juego están en `scripts/config/game_config.gd`. No pongas valores de balance en otro archivo.

## Pasos

1. Mirá cómo está: `python herramientas/balance informe`.
2. Traducí el pedido a una o dos constantes. Ejemplos: "el lanzallamas mata todo" → `FLAMETHROWER_DAMAGE`; "se hace eterno" → `WAVE_ENEMY_INCREMENT`, `WAVE_HEALTH_SCALING`; "me quedo sin nafta" → `STATION_*`.
3. Probalo **sin guardar**, contra lo actual y con las mismas semillas:
   `python herramientas/balance simular 60 FLAMETHROWER_DAMAGE=9 SNIPER_FIRE_DELAY=3`
   (60 partidas tardan unos 15 segundos en 12 núcleos). Con `todos` juegan los tres conductores.
   Con `equipo=2` juegan dos juntos (hasta cuatro); tarda bastante más. Con `vehiculo=moto` (o `auto`, `blindado`) salen con ese.
   Si hay que mover muchos valores a la vez, no lo hagas a mano: ver "Buscar solo".
4. Contale al usuario qué cambia, con números de antes y después. No guardes un cambio de balance que no pidió.
5. Guardá: `python herramientas/balance cambiar FLAMETHROWER_DAMAGE=9`. Revisa solo y avisa si algo quedó roto.
6. Corré las pruebas (skill `probar`): algunas fijan valores a propósito.

Para que el usuario pruebe por su cuenta: doble clic en `Abrir balance.cmd`.

Para ver qué cambió en total desde la última versión guardada, incluidos los cambios de código: `python herramientas/comparar.py 30 todos`.

## Cómo leer los resultados

- Cambiá de a un valor por vez y de a 10 a 25 %. Si no se nota, duplicá el paso; no toques cinco cosas juntas.
- Con menos de 60 partidas, una diferencia de una o dos oleadas es suerte. Para comparar armas entre sí, 200 o más.
- En "qué arma ayuda más" cada partida recibe un arma distinta como primera mejora. Una muy por arriba es obligada; una muy por abajo, una trampa.
- El daño por segundo solo no alcanza: el francotirador es el que menos hace y de los que más ayuda, porque pega de lejos.
- Hay tres conductores: `novato` (reacciona tarde, no ve los avisos), `normal` (elige mejoras al azar) y `experto` (esquiva y planea). Sirven para comparar dos balances, no para predecir a una persona. Fede juega mejor que el experto: si dice que algo es fácil, creéle a él y mirá el experto.
- "Qué saca el blindaje" muestra la causa. Antes de bajar la vida de un jefe, fijate si lo que mata es otra cosa.
- "Mejoras: niveles de más" compara contra los que eligieron otra cosa en ese mismo momento. Una siempre arriba de +1 es obligada; una debajo de −1, una trampa.
- Un arma de corto alcance puede pegar más: el riesgo es parte del precio.

## Buscar solo

`python herramientas/balance buscar 6` prueba combinaciones hasta acercarse a `herramientas/balance/objetivos.json` (unos 4 minutos por ronda; corrélo en segundo plano). Todos los candidatos juegan con la misma suerte y los peores quedan afuera con pocas partidas. No guarda: imprime la orden para hacerlo.

- `metas`: por conductor, `"dato": [ideal, margen]`. El dato es una clave del resumen de `partidas.py`, por ejemplo `jefes.5.segundos`.
- `valores`: qué constantes puede mover y entre qué límites. Los límites son lo que pidió el usuario: si pidió más zombis, el mínimo va por encima de lo que había.
- Mientras busca no edites `scripts/` ni `tests/`: cada tanda copia el proyecto.
- Confirmá el resultado con `simular 200 todos`: el buscador elige con pocas partidas y siempre es optimista.

## Si cambian las reglas del juego

`herramientas/balance/cuentas.py` repite con fórmulas lo que hacen las armas. Si cambia el código de un arma o se agrega una constante,
actualizá la fórmula y comprobá que coincida con `tiro` (lo medido en el juego), que sale de `tests/simulacion.gd`.
Si se agrega un ataque que una persona puede ver venir, enseñale a esquivarlo a `tests/simulacion.gd` (`_boss_danger`, `_acid_danger`); si no, el resultado exagera cuánto lastima.
Cada constante nueva lleva su comentario `##` arriba: es el texto que muestra el panel.

Las ideas detrás de esto (DPS, TTK, curvas de poder) están explicadas en `docs/GLOSARIO.md`.
