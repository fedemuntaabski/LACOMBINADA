# La Combinada

Juego de supervivencia contra oleadas de zombis. Manejás una camioneta en un estacionamiento, las armas disparan solas y en cada nivel elegís una mejora.

**[Jugar en el navegador](https://fedemuntaabski.github.io/LACOMBINADA/)**, sin instalar nada. Hace falta un teclado.

Está hecho en Godot 4.8. Es la continuación de [Atropellalo](https://github.com/fedemuntaabski/ATROPELLALO), la versión original en Java.

![Una partida con varios enemigos](docs/partida.png)

## Controles

| Acción | Teclas |
|---|---|
| Manejar | W, A, S, D o las flechas |
| Elegir una mejora | 1, 2 o 3; o las flechas (o A y D) y Enter |
| Pausa y estadísticas | Esc |
| Reiniciar después de perder | R |

La camioneta gasta combustible al moverse; sin combustible va a la mitad de la velocidad. En el piso aparecen bidones y chatarra, que la repara.

## Publicar una versión nueva

Alcanza con subir los cambios a `main`. GitHub corre las pruebas, exporta el juego y actualiza la página en unos minutos. Si una prueba falla, queda publicada la versión anterior. El avance se ve en la pestaña **Actions**.

## Trabajar en el juego

Se abre con Godot 4.8 importando `project.godot`.

```sh
# Pruebas
godot --headless --path . res://tests/tests.tscn

# Exportar a build/ (GODOT indica dónde está el ejecutable)
python herramientas/exportar.py web
python herramientas/exportar.py windows
```

Para exportar a Windows hace falta la plantilla oficial de Godot; su ubicación está en `export_presets.cfg`.

| Carpeta | Qué hay |
|---|---|
| `scripts/` | El código. Los valores de balance están en `scripts/config/game_config.gd` |
| `arte/` | Las imágenes sueltas. Después de cambiar una, correr `python herramientas/armar_atlas.py` |
| `music/` | La música. En la web se baja aparte, mientras se juega |
| `web/` | La página que carga el juego y el motor recortado (`motor.zip`) |
| `tests/` | Las pruebas y `rendimiento.tscn`, que mide el peor caso |

`web/motor.zip` es Godot 4.8 compilado solo con lo que usa el juego, para que pese la mitad. Las opciones están en `web/motor.py`. Si el juego empieza a usar física, 3D o controles avanzados de interfaz, hay que recompilarlo o vaciar `custom_template/release` en `export_presets.cfg` para usar el oficial.

## Licencias

Motor: [Godot](https://godotengine.org/license), licencia MIT. Fuentes: SIL OFL 1.1 y DejaVu, con sus textos en `assets/fonts/`.
