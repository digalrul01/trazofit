# TrazoFit 🏋️‍♂️🥗

> **Tu diario personal de entrenamiento y nutrición: 100% privado, offline-first y sin distracciones.**

[![Flutter](https://img.shields.io/badge/Flutter-3.24+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.8+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/State-Riverpod_2.6-00D2B8)](https://riverpod.dev)
[![Isar](https://img.shields.io/badge/Database-Isar_3.1-blue)](https://isar.dev)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

---

## 📌 ¿Qué es TrazoFit?

**TrazoFit** es una aplicación móvil diseñada para quienes desean registrar sus entrenamientos y su alimentación de forma ágil, precisa y sin fricciones.

A diferencia de las aplicaciones comerciales convencionales repletas de muros de pago, muros sociales y sincronizaciones lentas, TrazoFit está construida bajo una filosofía clara:
- **Uso 100% personal e íntimo:** Sin redes sociales, sin feeds de amigos, sin perfiles públicos ni distracciones.
- **Arranque instantáneo:** La app inicia directamente en tu panel principal, sin pantallas de login obligatorias ni esperas de red.
- **Offline-First:** Todos tus datos (rutinas, pesos, comidas y sesiones) se almacenan localmente en tu dispositivo mediante una base de datos de alta velocidad (**Isar Database**).
- **Control total de tus datos:** Copia de seguridad en un toque mediante exportación e importación en formato **JSON** (al portapapeles o archivo local).

---

## ✨ Características Principales

### 1. 🏠 Inicio y Objetivos Diarios
- **Métricas diarias clave:** Visualiza el progreso calórico de la jornada y una tarjeta destacada para el objetivo de **Proteína hoy** (consumida vs. recomendada).
- **Acceso rápido y despejado:** Entrada directa a la biblioteca de ejercicios y rutinas activas.
- **Perfil y configuración:** Ajusta tus datos físicos (peso, altura, edad, sexo, nivel de entrenamiento y días semanales) para recalcular automáticamente tus calorías de mantenimiento y reparto óptimo de macronutrientes.

---

### 2. 🏋️ Rutinas y Entrenamiento en Vivo
- **Catálogo de más de 1.300 ejercicios:**
  - Ejercicios clasificados por grupos musculares, tipo de movimiento y equipamiento requerido.
  - Nombres traducidos al español de forma natural (cero Spanglish) con instrucciones técnicas detalladas.
- **Creador de rutinas modular:**
  - Configuración limpia y rápida sin scroll infinito: añade, edita o elimina ejercicios mediante un modal de búsqueda dedicado.
  - Gestión de series, pesos objetivo, repeticiones y tiempos de descanso.
- **Sesión de entrenamiento activa:**
  - Registro serie a serie en tiempo real con control de RPE/RIR y descansos temporizados.
  - Detección automática de **Récords Personales (PRs)** evitando marcas falsas (como 0 kg).
  - Protección contra guardado accidental de sesiones vacías.

---

### 3. 🥗 Módulo de Nutrición (*Estilo "My Diary"*)
Inspirado en una estética limpia y moderna: tarjetas blancas redondeadas, sombras sutiles y modo claro optimizado.

- **Navegación por fechas:** Selector interactivo (`< Ayer | Hoy | Mañana >`) con acceso a calendario para revisar o editar registros anteriores.
- **Resumen macro visual:**
  - Anillo circular interactivo de **Calorías** (consumidas vs. objetivo diario).
  - 3 barras de progreso horizontal para **Proteínas, Carbohidratos y Grasas**.
- **Bloques del día:**
  - 4 bloques de ingesta: `Desayuno`, `Comida`, `Merienda` y `Cena`.
  - Botón circular `+` en cada tarjeta para añadir alimentos en un toque.
  - Estado limpio y minimalista si no hay alimentos registrados.
- **Biblioteca "Mis Comidas" (Plantillas Reutilizables):**
  - Guarda tus platos habituales (ej. *Batido post-entreno*, *Bol de avena y yogur*).
  - **Dos modos de creación:**
    1. *Por ingredientes:* añade ingredientes con sus gramos y calcula automáticamente las calorías y macros totales.
    2. *Manual directo:* introduce kcal y macros a mano.
  - **Añadir en 1 toque:** Al pulsar `+`, accede a tus comidas guardadas con selector rápido de porciones (`0.5x`, `1.0x`, `1.5x`).
- **Registro Rápido y Open Food Facts:**
  - Registro manual ultra-rápido en 5 segundos (nombre + kcal + proteína opcional).
  - Escáner de código de barras y buscador de productos conectado a **Open Food Facts** con edición previa de datos para corregir valores incompletos.

---

### 4. 📊 Resumen Semanal de Nutrición y Evolución de Peso
Visualizaciones potentes y fluidas mediante **`fl_chart`**:

#### 📈 Resumen Semanal de Nutrición
- Selector de semana (`< Semana pasada | Esta semana | Semana siguiente >`).
- **Gráfica de barras de 7 días (Lunes a Domingo):**
  - Calorías registradas por jornada frente a una línea de referencia con el objetivo diario.
  - Tooltips interactivos con desglose de kcal y macronutrientes.
- **Métricas semanales reales:**
  - **Media de calorías:** Calculada **únicamente sobre los días con registros** para evitar distorsiones con días futuros o no registrados.
  - **Media de proteína diaria**.
  - **Días en objetivo calórico** (ej. `5 / 7 días`).

#### ⚖️ Evolución de Peso Corporal (Pestaña `Historial`)
- Selector de doble vista: `[ Entrenamientos | Peso corporal ]`.
- **Panel de resumen:** Muestra el peso actual registrado y la variación respecto a los últimos 7 días con etiqueta de tendencia (ej. `+0.3 kg esta sem.`).
- **Botón `+ Registrar peso`:** Modal rápido para introducir peso en kg (con 1 decimal), fecha (por defecto hoy) y notas personales.
- **Gráfica de línea suavizada:**
  - Línea curvada con degradado inferior y puntos interactivos.
  - Filtros de rango temporal en chips: `1M` (1 mes), `3M` (3 meses) y `Todo`.
- **Gestión completa:** Lista desplegable para editar o eliminar registros erróneos en cualquier momento.

---

### 5. 💾 Copia de Seguridad y Respaldo Local
Ubicada en **Perfil y Ajustes**, permite cambiar de dispositivo o resguardar tus datos con total facilidad:
- **Exportar copia de seguridad (JSON):** Genera un archivo JSON con toda la información (rutinas, historial de entrenamientos, registros de peso, biblioteca de comidas y diarios nutricionales), lo copia al portapapeles y genera un archivo fechado en la memoria local.
- **Importar copia de seguridad (JSON):** Permite restaurar toda la base de datos pegando el JSON desde el portapapeles o mediante texto, validando la integridad del contenido.

---

## 🛠️ Stack Tecnológico

| Componente | Tecnología | Propósito |
| :--- | :--- | :--- |
| **Framework** | [Flutter](https://flutter.dev) (Dart 3) | Desarrollo multiplataforma móvil |
| **State Management** | [Flutter Riverpod](https://riverpod.dev) | Gestión de estado reactiva, desacoplada y predecible |
| **Enrutamiento** | [GoRouter](https://pub.dev/packages/go_router) | Navegación declarativa y URLs de rutas limpias |
| **Persistencia Local** | [Isar Database](https://isar.dev) | Base de datos NoSQL embebida de altísimo rendimiento |
| **Gráficas** | [fl_chart](https://pub.dev/packages/fl_chart) | Gráficas interactivas de barras y líneas |
| **Escaneo de Código** | [mobile_scanner](https://pub.dev/packages/mobile_scanner) | Lector de código de barras para productos alimenticios |
| **Datos Nutricionales** | [Open Food Facts API](https://world.openfoodfacts.org) | Base de datos abierta de productos y tablas nutricionales |

---

## 📁 Estructura del Proyecto

```text
lib/
├── app/
│   ├── router/          # Configuración y rutas de GoRouter (AppRoutes)
│   └── theme/           # Paleta de colores, tipografías y espaciados
├── core/
│   ├── database/        # Esquemas y adaptadores de Isar Database
│   ├── models/          # Modelos de datos de dominio (AppState, Exercise, Routine, etc.)
│   └── services/        # Notificaciones locales y utilidades centrales
├── features/
│   ├── home/            # Vista de Inicio y TrazofitController central
│   ├── routines/        # Creador, visor y gestión de rutinas de fuerza
│   ├── exercises/       # Catálogo de 1300+ ejercicios con dataset normalizado
│   ├── workout_session/ # Modo de entreno activo y temporizador de series
│   ├── nutrition/       # Diario estilo My Diary, Mis Comidas y Resumen semanal
│   ├── history/         # Historial de entrenamientos y evolución de peso (fl_chart)
│   └── profile/         # Ajustes físicos, cálculo de macros y respaldo JSON
└── shared/
    └── widgets/         # Componentes y widgets compartidos (AppButton, PepeMark, etc.)
```

---

## 🚀 Primeros Pasos

### Prerrequisitos
- Tener instalado el [Flutter SDK](https://docs.flutter.dev/get-started/install) (versión 3.24 o superior).
- Un emulador configurado (Android / iOS) o un dispositivo físico conectado.

### Instalación

1. **Clonar el repositorio:**
   ```bash
   git clone https://github.com/tu-usuario/trazofit.git
   cd trazofit
   ```

2. **Instalar las dependencias:**
   ```bash
   flutter pub get
   ```

3. **Ejecutar el generador de código (si se modifican modelos Isar o Freezed):**
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Comprobar análisis estático:**
   ```bash
   flutter analyze --no-fatal-infos
   ```

5. **Iniciar la aplicación:**
   ```bash
   flutter run
   ```

---

## 📄 Licencia

Este proyecto está bajo la Licencia **MIT**. Consulta el archivo `LICENSE` para más detalles.
