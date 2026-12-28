---
name: arte
description: Cambiar cómo se ve o suena La Combinada (piso, efectos de armas, partículas, tablero o HUD, menús, íconos, día y noche, sonidos) y sacar fotos del juego para comprobarlo. Usar cuando se pida mejorar algo visual o de audio, o cuando haga falta ver una pantalla.
---

# Arte y sonido

Las imágenes de `assets/img` salen de un programa: no las edites a mano, cambiá el generador y volvé a generarlas.

| Qué | Generador | Orden |
|---|---|---|
| Zombis, jefes, vehículos, surtidor, chatarra, ícono (`arte/*.png`) | `herramientas/blender/` y `herramientas/arte/figuras.py` | `python herramientas/arte figuras [zombi]` (con Blender, unos 20 minutos todos) |
| Runas, charcos, gas, orbes, y juntar todo en `atlas.png` y `jefes.png` | `herramientas/arte/atlas.py` | `python herramientas/arte atlas` |
| Asfalto, pintura, manchas, faroles | `herramientas/arte/suelo.py` | `python herramientas/arte suelo` |
| Fuego, humo, chispas, sangre | `herramientas/arte/efectos.py` | `python herramientas/arte efectos` |
| Tablero, chapas, íconos | `herramientas/arte/hud.py` | `python herramientas/arte hud` |

El lugar de cada pieza queda escrito en un `*_atlas.gd`, que tampoco se edita a mano.

## Pasos

1. Sacá la foto de cómo está: `python herramientas/fotos.py noche granada` (sin nombres las saca todas; los nombres están en `tests/fotos.gd`).
   Quedan en `.capturas/`. Miralas con Read.
2. Cambiá el generador, el shader (`shaders/`) o el script.
3. Volvé a sacarlas. La anterior queda como `<nombre>.antes.png`, y la orden dice cuánto cambió cada una. Mirá las que cambiaron: nada se da por bueno sin verlo.
   `noche`, `jefes`, `sin_combustible` y `derrota` siempre cambian cerca de un 1 %, porque las luces titilan.
4. Al terminar borrá `.capturas/`.

## Reglas para que siga liviano en el navegador

- Todo lo que se dibuja junto sale del mismo atlas: cambiar de textura corta la pasada de dibujo.
- `atlas.png` y `jefes.png` no pueden pasar de 2048×1024: Godot les reservaría el doble de memoria al abrirlas. Las dos están llenas: para que entre algo nuevo hay que bajar `ACHICAR` en `atlas.py`, y mirar que no se vea borroso.
- Las imágenes grandes se guardan en la placa comprimidas (S3TC; en Godot, `compress/mode=2` en el `.import`): ocupan la cuarta parte. Sus lados tienen que ser múltiplos de 4. `hud.png` y `luces.png` van sin comprimir, porque ahí sí se nota.
- Las partículas van por `ParticlePool`, nunca un nodo por partícula.
- El piso se dibuja una sola vez. El HUD solo redibuja la capa que cambió.
- La noche es un solo shader (`shaders/night.gdshader`). No agregues `PointLight2D`: cuesta mucho en la web.
- El motor web es a medida (`web/motor.py`): no tiene 3D, física ni controles avanzados. Si usás una clase nueva de Godot, exportá y probá.
- Lo que aparece y desaparece: heredá de `FadeIn` y llamá a `appear()`. Para pasar del menú a la partida, `Curtain.change()`. Entre 0,15 y 0,3 segundos; más largo se siente lento. No hay `Tween` en la web.
- Sonidos: WAV mono de 22 o 32 kHz, cortos, con licencia CC0. Anotá el origen en `assets/sfx/CREDITOS.md`.
- Lo que se traiga de afuera tiene que ser CC0 y figurar en `CREDITOS.md` y en `credits_screen.gd`.
  Claude no puede escuchar: pedile al usuario que los juzgue.
