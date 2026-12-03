# Apuntes IA 2.0

Asistente de estudio con IA para iOS 17+ (SwiftUI + SwiftData, MVVM).

## Estado
- [x] Paso 1 · Estructura del proyecto y modelos SwiftData
- [x] Paso 2 · Sistema de diseño (Theme) y Home con datos de prueba
- [x] Paso 3 · Workspace de estudio (resumen, flashcards 3D, test, chat)
- [x] Paso 4 · Extracción de texto (PDF + OCR) y conexión con la IA

## Estructura
```
ApuntesIA/
├── App/            Punto de entrada (ApuntesIAApp, RootView)
├── Models/         Modelos SwiftData (Notebook, StudySet, Flashcard, QuizQuestion, QuizResult, SummarySection, StudyActivity)
├── DesignSystem/   Theme.swift (colores, tipografía, tarjetas, botones) y Components/
├── Features/
│   ├── Home/       HomeView + HomeViewModel + tarjetas
│   ├── Create/     Modal (+) de creación y "Nuevo cuaderno"
│   ├── Notebook/   Detalle de un cuaderno
│   ├── StudySet/   Workspace: resumen, flashcards 3D, test y chat
│   └── Settings/   Motor de IA y claves de API
├── Services/       IA (OpenAI, Gemini, Apple Intelligence, modo básico), PDF + OCR, Llavero
├── Utilities/      Haptics
└── MockData/       Datos de prueba (se cargan la primera vez)
```

## Compilar sin Mac
1. Sube todo el contenido de esta carpeta (incluida `.github`) a un repositorio de GitHub.
2. **Actions → Build IPA → Run workflow**.
3. Descarga el artefacto **ApuntesIA-ipa**, descomprímelo y instala `ApuntesIA.ipa` con Sideloadly.

El identificador es `com.rayane.apuntesia.v2`, así que convive con la versión anterior en el iPhone.

## IA
En **Ajustes** (toca tu inicial en la pantalla principal) eliges el motor:
- **En el iPhone (gratis)**: Apple Intelligence si está disponible; si no, modo básico sin conexión.
- **OpenAI** o **Gemini**: pega tu clave de API. Usan Structured Outputs (JSON Schema).
