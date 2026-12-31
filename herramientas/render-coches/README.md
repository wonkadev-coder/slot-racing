# Render de coches

Genera las hojas de imágenes de `cars/` (64 giros por decoración) a partir de `modelos/f1.glb`.

1. Copia en esta carpeta `three.min.js` y `examples/js/loaders/GLTFLoader.js` de three 0.128.0, y `modelos/f1.glb`.
2. `node run.js ../../cars silver red blue green orange black white` (necesita Playwright con Chromium).

El modelo no trae colores: `render.html` decide el material de cada pieza por su posición en el coche.
