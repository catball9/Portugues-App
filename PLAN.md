# Plan de implementación — Português.app

## Decisiones confirmadas (Fase 0)

| # | Decisión | Valor confirmado |
|---|----------|------------------|
| 1 | Variante | **100% Portugués de Portugal (PT-PT)** — Acordo Ortográfico de 1990, *tu*, *estar a + infinitivo*, énclisis por defecto. Campo opcional `variant` (`"pt"` / `"both"`) en el esquema para futura compatibilidad. |
| 2 | Objetivo y alcance | **Uso cotidiano (fluidez con amigos, familia y día a día)**, niveles **A1–B2** etiquetados en cada tema. Implementación por partes: esqueleto + validador + código adaptado + contenido por oleadas (P1: 80 temas / 100 hojas; después P2: 39 temas y P3: 13 temas; total 14 categorías, 132 temas, 152 hojas). |
| 3 | Categorías para hispanohablantes | **Sí, ambas incluidas**: `falsos-amigos` (Falsos amigos e contrastes) y `ortografia` (Ortografia, acentos e pronúncia). |
| 4 | Textos de interfaz | **Idénticos a la app alemana** (navegación y títulos en inglés, botones/mensajes/tutor en español), cambiando `Deutsch`/`German` por `Português`/`Portuguese`. |
| 5 | Tutor IA y estética | **Profesora Inês**; se mantiene el color **ámbar (`#F59E0B`)** y la maquetación exacta de la app alemana. |
| 6 | Puerto y almacenamiento local | Puerto **3001** (`http://localhost:3001/`). Claves propias: `portuguesapp_progress`, `pt_custom_prompt`, `pt_ignore_accents`. |
| 7 | Firebase | Mismo proyecto (`deutch-app-cdc6b`), pero campos propios en `users/{uid}`: `progressPt` y `customPromptPt`. |

---

## Estado de las fases

- [x] **Fase 0.** Decisiones confirmadas y registradas en `PLAN.md`
- [x] **Fase 1.** Esqueleto idéntico (`index.html`, `css/style.css`, `js/app.js`, `server.ps1`, `iniciar_web.bat`) en puerto 3001
- [x] **Fase 2.** Currículo (`tools/curriculum.json`), validador (`tools/validate.ps1`) y constructor (`tools/build.ps1`)
- [x] **Fase 3.** Adaptación del código (`CATEGORY_META` 14 categorías, `normalizePt`, aviso de acentos con `levenshtein`, teclado portugués, campo `note`, mensajes en portugués, constantes `AI_MODELS`)
- [x] **Fase 4.** Contenido completo por oleadas en `data/src/*.json`:
  - [x] Muestra inicial verificada (categorías iniciales para probar flujo completo)
  - [x] Oleada A — P1 de `tempos` y `verbos` (25 temas)
  - [x] Oleada B — P1 de `pronomes-pessoais`, `substantivos`, `adjetivos`, `numeros`, `pronomes` (31 temas)
  - [x] Oleada C — P1 de `adverbios`, `preposicoes`, `conjuncoes`, `frases`, `passiva` (17 temas)
  - [x] Oleada D — P1 de `falsos-amigos` y `ortografia` (7 temas)
  - [x] Oleada E — Todos los P2 (39 temas)
  - [x] Oleada F — Todos los P3 (13 temas)
- [x] **Fase 5.** Funciones de IA adaptadas (prompts de Profesora Inês, `reviewWithAI`, `generateNewExercises`, `FUNCTION_WORDS` portugués) — pendiente pruebas reales con API key del usuario
- [x] **Fase 6.** Pruebas de calidad finales sobre `exercises.json` completo y muestreo del 10%
- [ ] **Fase 7.** Entrega final (`Portugues.zip` y `LEEME.txt`)
