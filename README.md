# slot-racing

Juego de Scalextric para navegador (HTML + JavaScript, sin dependencias). Abre `index.html` para jugar.

- `index.html` — versión actual: carrera de 20 coches en cuatro carriles con zonas de cambio de carril, tráfico y rebufo; 38 circuitos (ocho de Gran Premio, siete clásicos de GT, siete americanos con óvalo y dos urbanos, siete europeos para las fórmulas de ascenso, ocho de karting y la pista de prueba), dos controles (1 dedo, gas + freno), cámara que sigue al coche, minimapa y torre de posiciones.
- `cars/` — imágenes de los coches (48 giros por equipo): cinco categorías con diez equipos cada una, generadas a partir de los modelos 3D.
- `herramientas/equipos/` — define los 50 equipos (nombre, siglas, colores, diseño, logo, nivel del coche y pilotos iniciales).
- `modelos/` — modelos 3D de los dos monoplazas. Los del GT, el kart y el Fórmula América pesan demasiado para el repositorio y están en Google Drive.
- `herramientas/render-coches/` — genera las imágenes de `cars/` a partir del modelo.
- `versiones/scalextric-realista.html` — versión anterior: gatillo analógico (ruleta, barra, deslizar, escalones, pulsar) e imanes.
- `3d.html` — prototipo en 3D (Three.js): misma física y controles, con coches en volumen, luz, sombras, desnivel y cámara trasera.
- `herramientas/circuitos/` — convierte trazados de OpenStreetMap (© colaboradores de OpenStreetMap, licencia ODbL) en circuitos del juego.
