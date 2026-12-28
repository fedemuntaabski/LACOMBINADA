# La Combinada

Juego en Godot 4.8 (GDScript) pensado para el navegador. Fede no programa: explicale en español rioplatense, simple y sin jerga.

- **Skills**: `balance` para números, `arte` para lo que se ve o se oye, `probar` antes de dar algo por terminado.
- **No publicar ni subir nada** sin que lo pida.
- Código con nombres en inglés y comentarios `##` en español, tabulaciones y finales de línea LF.
- Se dibuja a mano con `DrawUtil` y los atlas, sin nodos de interfaz. En `step` no se crean listas ni lambdas: dan tirones en la web.
- En equipo decide todo el anfitrión (`scripts/net/`, `web/red.js`); los invitados ven un reflejo. Lo nuevo que pase en la partida hay que contárselo, y probarlo en `tests/test_coop.gd`.
- El motor de la web está recortado (`web/perfil.json`): sin física, 3D, `Tween` ni controles avanzados. `exportar.py` avisa si falta una clase.
- Optimizar es medir: `medir.py` antes y después, y las partidas simuladas tienen que dar lo mismo.
- Al cambiar el balance, anotar en `docs/BALANCE.md` qué se cambió y con qué resultado. Los términos nuevos van en `docs/GLOSARIO.md`.
- Las fotos van en `.capturas/`, que no se sube. No dejar en el proyecto archivos que no se usan.
