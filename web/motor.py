# Motor de Godot para la versión web de La Combinada: solo lo que el juego usa.
# perfil.json saca además, una por una, las clases que no se usan.
#
# motor.patch cambia cuatro archivos del motor: no prepara los shaders 3D (demoraban 4 segundos la carga),
# no reserva memoria de video para la profundidad y dibuja directo a la pantalla, sin una copia en el medio.
#
# Para recompilarlo: código de Godot 4.8-stable, Emscripten 6.0.12 y SCons. En la carpeta de Godot:
#   git apply --ignore-whitespace <motor.patch>
#   scons platform=web target=template_release profile=<este archivo> build_profile=<perfil.json>
# y copiar bin/godot.web.template_release.wasm32.nothreads.zip encima de web/motor.zip.
platform = "web"
target = "template_release"
threads = "no"
production = "yes"
lto = "full"
optimize = "size"
debug_symbols = "no"
deprecated = "no"
minizip = "no"
brotli = "no"
vulkan = "no"
forward_plus_renderer = "no"
forward_mobile_renderer = "no"
accesskit = "no"
sdl = "no"
disable_3d = "yes"
disable_advanced_gui = "yes"
disable_physics_2d = "yes"
disable_physics_3d = "yes"
disable_navigation_2d = "yes"
disable_navigation_3d = "yes"
disable_xr = "yes"
modules_enabled_by_default = "no"
module_gdscript_enabled = "yes"
module_freetype_enabled = "yes"
module_text_server_fb_enabled = "yes"
module_mp3_enabled = "no"
module_webp_enabled = "yes"
module_bcdec_enabled = "yes"  # para las placas que no aceptan imágenes comprimidas
progress = "no"
# La memoria del motor solo crece: empieza cerca de lo que usa el menú y sube de a poco
initial_memory = 28
linkflags = "-sMEMORY_GROWTH_LINEAR_STEP=2MB"
