---
name: balance
description: Ajustar o analizar el balance de La Combinada (daño, vida, velocidad, oleadas, experiencia, mejoras, combustible, jefes). Usar cuando se pida que algo sea más fuerte, débil, difícil, fácil, largo o justo, cuando un arma "no sirva" o "esté rota", o antes de tocar scripts/config/game_config.gd.
---

# Balance

Todos los números del juego están en `scripts/config/game_config.gd`. No pongas valores de balance en otro archivo.

## Pasos

1. Mirá cómo está. Cada experimento aísla una cosa y da el margen de error (qué hace cada uno: `docs/SIMULADOR.md`):
   - `python herramientas/balance armas`: cada arma contra una horda, en tres momentos. Tarda 20 segundos.
   - `python herramientas/balance vehiculos 30`: cada vehículo solo, de a dos iguales, y cuánto aporta en todas las parejas. Tarda 9 minutos.
   - `python herramientas/balance propias 40`: cuánto suma cada mejora propia, contra la misma apagada. Tarda 30 minutos. Una mejora propia nueva hay que sumarla a `APAGADAS`, en `experimentos.py`.
   - `python herramientas/balance eventos 40`: qué pasa si solo sale ese evento, contra ninguno. Tarda 13 minutos.
   - `python herramientas/balance informe`: las cuentas, sin jugar.
2. Traducí el pedido a una o dos constantes. Ejemplos: "el lanzallamas mata todo" → `FLAMETHROWER_DAMAGE`; "se hace eterno" → `WAVE_ENEMY_INCREMENT`, `WAVE_HEALTH_SCALING`; "me quedo sin nafta" → `STATION_*`.
3. Probalo **sin guardar**: a cualquiera de esas órdenes se le agregan valores, `NOMBRE=valor`. Para ver hasta dónde se llega:
   `python herramientas/balance simular 40 equipo=2 vehiculo=mezcla FLAMETHROWER_DAMAGE=9`
4. Contale al usuario qué cambia, con números de antes y después. No guardes un cambio de balance que no pidió.
5. Guardá: `python herramientas/balance cambiar FLAMETHROWER_DAMAGE=9`. Revisa solo y avisa si algo quedó roto.
6. Corré las pruebas (skill `probar`): algunas fijan valores a propósito, como cuánto mejora cada evolución (1,4 a 1,8 veces).

Contra una versión guardada, código incluido: `python herramientas/balance simular 40 equipo=2 contra=HEAD`.
Para que el usuario pruebe por su cuenta: doble clic en `Abrir balance.cmd`.

## Cómo leer los resultados

- **Se juega de a dos.** Es como juega Fede: mirá primero `equipo=2`, y después solo.
- El conductor `normal` está ajustado con una partida de personas: Fede y un compañero llegaron a la 10. Si cuenta otra, anotala en `docs/SIMULADOR.md`.
- Creele a «se nota», no a la diferencia. Con 24 partidas, menos de 2 oleadas suele ser suerte.
- En `armas`, la nota 100 es lo normal, y de 85 a 120 está bien. El francotirador y la pistola recién conseguidos dan menos a propósito: uno pega de lejos, que ahí no se ve, y la otra viene gratis.
- En `vehiculos`, un aporte de más de 2 oleadas para cualquier lado es un problema. Mirá también los equipos de dos iguales: mezclados, el fuerte tapa al flojo. Vida efectiva = vida / (1 − blindaje).
- "Qué saca el blindaje" muestra la causa. Antes de bajar la vida de un jefe, fijate si lo que mata es otra cosa.
- "Mejoras: niveles de más" compara contra los que eligieron otra cosa en ese mismo momento. Las que aparecen poco dan cualquier número: mirá cuántas veces salió.
- Cambiá de a 10 a 25 %. Si no se nota, duplicá el paso.

## Buscar solo

`python herramientas/balance buscar 6` prueba combinaciones hasta acercarse a `herramientas/balance/objetivos.json` (unos 4 minutos por ronda; corrélo en segundo plano). Todos los candidatos juegan con la misma suerte y los peores quedan afuera con pocas partidas. No guarda: imprime la orden para hacerlo.

- `equipo` y `vehiculo`: cuántos juegan y con qué.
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
