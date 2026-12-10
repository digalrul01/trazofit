# TrazoFit 🏋️‍♂️🥗

> **Tu diario personal de entrenamiento y nutrición: rápido, claro y centrado en tus datos.**

[![Flutter](https://img.shields.io/badge/Flutter-3.24+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.8+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Riverpod](https://img.shields.io/badge/State-Riverpod_2.6-00D2B8)](https://riverpod.dev)
[![Isar](https://img.shields.io/badge/Database-Isar_3.1-blue)](https://isar.dev)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

---

## 📌 ¿Qué es TrazoFit?

**TrazoFit** es una aplicación móvil pensada para registrar entrenamientos y alimentación sin muros sociales ni distracciones innecesarias.

- **Arranque directo:** Entra al flujo principal sin pantallas intermedias de marca ni esperas bloqueantes.
- **Persistencia local primero:** Guarda rutinas, sesiones, registros de peso, comidas y caché localmente con **Isar Database**, con soporte de sincronización y respaldo según configuración.
- **Enfoque práctico:** Métricas claras de entrenamiento, constancia y nutrición en español e inglés.

---

## ✨ Características Principales

### 1. 🏠 Inicio y Objetivos Diarios
- **Resumen diario:** Calorías restantes/consumidas, objetivo de proteína, agua y entrenamientos de la semana.
- **Acceso directo:** Inicio rápido a tu rutina o entrenamiento activo, registro de comida y registro de peso corporal.
- **Perfil y objetivos:** Configuración de datos físicos y objetivos diarios en español e inglés.

---

### 2. 🏋️ Rutinas, Entrenamiento en Vivo e Importación
- **Catálogo de ejercicios:** Amplio catálogo de ejercicios con filtros, búsqueda y detalle técnico.
- **Rutinas y sesión activa:** Creación y gestión de rutinas, registro de series, pesos y repeticiones en tiempo real, temporizador de descanso con notificaciones locales y mini-barra de entrenamiento activo.
- **Importación desde Hevy:** Soporte para importar historiales desde archivos **CSV** o **JSON** (incluyendo conversión de unidades, lectura en segundo plano para lotes grandes y recepción directa de archivos desde el sistema).

---

### 3. 📈 Historial, Semana Natural y Constancia
- **Ventana semanal Lun–Dom:** Cálculo de entrenamientos semanales, volumen y mapa muscular semanal por semana natural (de lunes a domingo), con navegación entre semanas.
- **Constancia en el gimnasio:** Mapa de actividad con vista mensual/anual para revisar días entrenados y de descanso a lo largo del año.
- **Evolución de peso corporal:** Registro de peso, variación reciente, gráficos temporales y gestión de entradas.

---

### 4. 🥗 Nutrición y Calidad de Alimentos
- **Registro diario por comidas:** Organización en bloques diarios, resumen de calorías y macronutrientes, y plantillas/comidas guardadas para registrar más rápido.
- **Búsqueda, escáner y caché:** Consulta de productos mediante **Open Food Facts** y lector de código de barras con caché local versionada y distinción entre dato conocido (`0`) y dato desconocido.
- **Evaluación nutricional:** Nota con desglose por componentes (nutrición, procesado y aditivos), estimación orientativa cuando faltan datos y avisos informativos basados en criterios de referencia.

---

## 🛠️ Stack Tecnológico

| Componente | Tecnología | Propósito |
| :--- | :--- | :--- |
| **Framework** | [Flutter](https://flutter.dev) (Dart 3) | Aplicación móvil multiplataforma |
| **Estado** | [Flutter Riverpod](https://riverpod.dev) | Gestión de estado reactiva |
| **Navegación** | [GoRouter](https://pub.dev/packages/go_router) | Rutas y navegación de la app |
| **Base de datos local** | [Isar Database](https://isar.dev) | Almacenamiento local rápido en dispositivo |
| **Backend / Sync** | [Supabase](https://supabase.com) | Sincronización y servicios configurables |
| **Gráficas** | [fl_chart](https://pub.dev/packages/fl_chart) | Visualización de progreso y evolución |
| **Escáner y datos** | [mobile_scanner](https://pub.dev/packages/mobile_scanner) / [Open Food Facts](https://world.openfoodfacts.org) | Lectura de códigos y consulta de alimentos |

---

## 📁 Estructura del Proyecto

```text
lib/
├── app/         # Rutas, tema, traducciones y configuración global
├── core/        # Modelos, repositorios, servicios (notificaciones, caché, sync) y base de datos
├── features/    # Módulos funcionales (inicio, rutinas, entrenamiento, nutrición, historial, perfil)
└── main.dart    # Punto de entrada de la aplicación

---

## 🚀 Primeros Pasos

### Prerrequisitos
- **[Flutter SDK](https://docs.flutter.dev/get-started/install)** y Dart SDK configurados.
- **Dispositivo o emulador:** Android o iOS listo para pruebas.

### Instalación

1. **Clonar el repositorio:**
   ```bash
   git clone https://github.com/digalrul01/trazofit.git
   cd trazofit
   ```

2. **Instalar dependencias:**
   ```bash
   flutter pub get
   ```

3. **Generar código** (si aplica tras cambios en modelos o generadores):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Verificar análisis y tests:**
   ```bash
   flutter analyze --no-fatal-infos
   flutter test
   ```

5. **Ejecutar la app:**
   ```bash
   flutter run
   ```

---

## ⚖️ Aviso Legal y Licencia

- **Uso informativo:** Los cálculos nutricionales, estimaciones de calidad alimentaria y métricas de entrenamiento son orientativos y no sustituyen el criterio médico, sanitario o nutricional profesional.
- **Atribuciones:** Los datos de productos alimenticios provienen de fuentes como [Open Food Facts](https://world.openfoodfacts.org), y los recursos de terceros conservan sus respectivas licencias y avisos.
- **Licencia:** Revisa el archivo [`LICENSE`](LICENSE) en la raíz del repositorio para conocer los términos de uso del código.
