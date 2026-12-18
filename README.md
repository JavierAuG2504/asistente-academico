# Asistente Académico Inteligente

Aplicación móvil Android para organizar la vida académica de un estudiante: materias, tareas, calendario de entregas y un asistente con inteligencia artificial (Gemini) que responde preguntas usando la información académica del propio usuario.

Proyecto integrador de la carrera de **Ingeniería en Sistemas Computacionales** — Universidad del Valle de México (UVM).

| | |
|---|---|
| **Alumno** | Javier Audelo Gallo |
| **Matrícula** | 340461070 |
| **Docente** | Ernesto González Cárdenas |
| **Versión** | 1.0.0 |

## Descarga

- **APK firmado (v1.0.0):** [Descargar desde Google Drive](https://drive.google.com/file/d/1riAyfc41EAsWLqrZMbxoZzOnT-LdjMO0/view)
- **SHA-256:** `9aff377d1457f04edaf821312aab9b8a41b44c01d4d25d3ea135287faefb0890`

Para instalarlo en Android, descarga el archivo, ábrelo y permite la instalación de apps de origen desconocido cuando el teléfono lo pida.

## Funcionalidades

- **Registro e inicio de sesión** con correo y contraseña (Firebase Authentication).
- **Materias:** alta, edición y eliminación de asignaturas con docente y color.
- **Tareas:** creación, edición y eliminación de tareas ligadas a una materia, con fecha de entrega.
- **Calendario:** vista de las entregas por fecha.
- **Asistente académico con Gemini:** responde preguntas sobre las materias y tareas del usuario (por ejemplo, qué entregar primero). Límite de 20 consultas por día.
- **Perfil** del estudiante y cierre de sesión.

## Tecnologías

- **Flutter** 3.47.7 / **Dart** 3.13.5
- **Firebase Authentication** — cuentas de usuario
- **Cloud Firestore** — base de datos (`usuarios`, `asignaturas`, `tareas`)
- **Firebase AI Logic** (Gemini Developer API) — modelo `gemini-3.5-flash-lite`
- **Provider** — manejo de estado

## Arquitectura

La app está organizada en capas:

```
Pantalla  →  Provider  →  Repositorio  →  DatabaseService  →  Firestore
```

- `lib/` — código de la aplicación (pantallas, providers, repositorios, servicios y utilidades).
- `test/` — pruebas unitarias y de widgets.
- `firestore.rules` — reglas de seguridad de la base de datos.
- `pruebas_reglas/` — pruebas automatizadas de las reglas con el emulador de Firestore.

## Seguridad y privacidad

- Las reglas de Firestore permiten que cada usuario lea y modifique **solo sus propios datos**, y validan tipos, campos y longitudes. Están verificadas con **22 pruebas automatizadas**.
- El asistente de IA recibe únicamente el contexto académico (materias y tareas); **no** se le envían el nombre, el correo ni el identificador del usuario.
- La llave de firma del APK y sus contraseñas **no** forman parte del repositorio.

## Ejecutar el proyecto

Requisitos: Flutter 3.47 o superior, Android SDK y un emulador o teléfono Android.

```bash
git clone https://github.com/JavierAuG2504/asistente-academico.git
cd asistente-academico
flutter pub get
flutter run
```

El proyecto ya incluye la configuración de Firebase (`google-services.json` y `lib/firebase_options.dart`), que es pública por diseño; el acceso a los datos lo controlan las reglas de Firestore.

## Pruebas

Pruebas de la app (18 pruebas):

```bash
flutter analyze
flutter test
```

Pruebas de las reglas de seguridad (22 pruebas; requieren Node.js, Java y Firebase CLI):

```bash
cd pruebas_reglas
npm install
npm test
```