# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

"Autómatas" is a Flutter app (Spanish UI) implementing automata-theory algorithms:

- Convert a regular expression (operators `+` union, `.` concatenation, `*` Kleene star) into a Thompson ε-NFA, then an NFA, then a DFA, then a minimized DFA without the dead state.
- Convert a user-defined finite automaton (states/alphabet/transitions entered by hand, optionally with ε-transitions) through the same NFA → DFA → minimized-DFA pipeline.
- Validate whether an input string is accepted by the resulting automaton.

The project is being revived: modern design, cleaner/optimized code, and new user-facing features. The codebase was migrated to Dart 3 with sound null safety (`sdk: ">=3.3.0 <4.0.0"`), Android Gradle Kotlin DSL (`*.gradle.kts`), and a componentized UI.

## Commands

Run from the repo root (`flutter` must be on `PATH`):

- `flutter pub get` — install dependencies after touching `pubspec.yaml`.
- `flutter run` — run on a connected device/simulator.
- `flutter test` — run the test suite (`test/`).
- `flutter analyze` — static analysis (`flutter_lints`, see `analysis_options.yaml`). Keep it at zero issues.
- `flutter build apk` / `flutter build appbundle` / `flutter build ios` — platform builds. Release signing on Android reads `android/key.properties` (template: `android/key.properties.example`; the real file is not committed). `android/gradle.properties` needs the large Gradle heap from the Flutter template; with the old 1.5 GB setting the build died with `Java heap space`.
- Android package is `com.jovasoft.automatas` (since 2.0.0). The 2019 listing `com.jovannyrch.automatas` was signed with a 2019 key that is not available, so 2.0.0 ships as a new Play app signed with the shared JovaSoft upload key. iOS still uses `com.jovannyrch.automatas`.
- `cd android && fastlane internal` — builds the signed bundle and uploads it to Play's internal track as a draft; `fastlane production` promotes it (draft). Needs the Play service account JSON at `android/fastlane/play-service-account.json` or `PLAY_JSON_KEY` (ignored by git). The very first upload of a new app must be done by hand in Play Console.

## Architecture

- `lib/main.dart` — `MyApp`: `MaterialApp` with `AppTheme.light` (light only), home is `HomePage`.
- Visual identity: JovaSoft, shared with BoolLab (`/Users/jova/Documents/apps/algebra_boleana`): white canvas, ink `#111111` primary buttons, blue accent `#3B82F6`, grey `#F5F5F5` cards (radius 12), hairline borders, system font. Tokens live in `AppColors`; don't hardcode colors in screens. No developer/contact screen: it was removed on purpose in 2.0.0.
- `lib/calculadora/` — pure algorithm logic, no Flutter imports:
  - `conversion_automatas.dart` — `Automata` (states, alphabet, transitions, initial/final states) and `Transicion` (`qinput`, `leter`, `qouput` list). Pipeline methods: `thompsonToNFA` (ε-removal: δ'(q,a) = δ(ε-closure(q), a), final if the closure has a final state; keeps only states reached by a symbol, plus the initial one), `convertirDFA` (NFA→DFA subset construction), `minimizar` (Moore partition refinement on a complete DFA, after `renombrar` drops unreachable states), `eliminarEstadoVacio` (returns a copy without the dead/trap state), `copia()` (deep copy), `renombrarChidoLosEstados` (relabel as `q0, q1, ...`), `validarCadena` (string acceptance). Thompson fragments are combined with `Automata.or`/`and`/`kleen`; state ids come from the static counter `contadorAutomatas`, which `Expresion` resets so each regex numbers its states from 1.
  - `rexpresion.dart` — `Expresion`: infix → postfix (shunting-yard, `getPostfix`), postfix → Thompson automaton, then eagerly runs the whole pipeline in its constructor; consumers read `dfaMinSinVacio`.
- `lib/models/automaton_view_model.dart` — `AutomatonViewModel`: the single entry point the UI uses to run the pipeline (`fromRegex`, `fromManualAutomaton`); also exposes `steps`. Holds the regex operator/precedence table. Input screens build it *before* navigating; `fromRegex` throws on malformed input, which callers show inline.
- `lib/models/conversion_step.dart` — `ConversionStep` (title, student-facing explanation, automaton, legend) and `buildConversionSteps`: AFN-ε/Entrada → AFN → AFD (subset states renamed `A, B…`, `∅` for the empty set, with a legend) → AFD mínimo (keeps the dead state) → Final. Pipeline stages must not mutate each other's automata, since every stage is displayed.
- `lib/models/string_simulation.dart` — `Simulacion.de(automata, cadena)`: records the DFA run symbol by symbol (`estados`, `transicionEn`, `descripcion`, `veredicto`) with a `MotivoRechazo` (non-final state, symbol outside the alphabet, missing transition into the removed dead state). Must agree with `Automata.validarCadena`.
- `lib/models/examples.dart` — `ejemplosRegex` and `ejemplosAutomata` (builder-style `q0…` names, `''` = ε). Every description is backed by a predicate in `test/calculadora/examples_test.dart`; adding an example without a claim there fails the suite.
- `lib/models/regex_validation.dart` — `validarExpresion` returns a `RegexError` (Spanish message + character index) for malformed input; `normalizarExpresion` drops whitespace. `AutomatonViewModel.fromRegex` runs it first and throws the `RegexError`. Needed because the engine throws bare `RangeError`s and silently accepts spaces, `|`, `ε` as alphabet symbols. Symbols are letters/digits, except `ε`/`λ`.
- `lib/models/automaton_text_export.dart` — `transitionTableText`: aligned plain-text table (`→` initial, `*` final, ε column/sets for NFAs) for copying.
- `lib/models/regex_history.dart` — `RegexHistory`: last 10 converted regexes in `shared_preferences` (newest first, no duplicates).
- `lib/screens/`
  - `home/home_screen.dart` — `HomePage` (BoolLab layout): AppBar with `AppMark`, headline, regex input card (operator chips insert at the cursor, "Convertir"), validation error in the field with the offending character selected and highlighted below, "Recientes" (fail-safe history), "Herramientas" (builder, syntax help sheet `showSyntaxHelp`) and "Ejemplos" (tap = fill + convert).
  - `automaton_builder/automaton_builder_screen.dart` (+ `state_options_sheet.dart`) — manual automaton editor → `AutomatonResultsScreen`; "Ejemplos" sheet loads an `EjemploAutomata` into the editor (asks before replacing input).
  - `results/automaton_results_screen.dart` — shared results screen for both flows: diagram card (tap → `automaton_diagram_screen.dart`, full-screen pinch-zoom), share menu (diagram image / copy table), "Ver paso a paso" → `conversion_steps_screen.dart` (one tab per `ConversionStep`, fixed prev/next bar), summary, transition table, "Evaluar Cadena" sheet ("Simular paso a paso" → `string_simulation_screen.dart`: tape, highlighted diagram, step/play controls; or "Solo validar" → quick alert).
- `lib/widgets/` — reusable UI: `automaton/` (`AutomatonSummary`, `TransitionTable` (adds an ε column and merges NFA targets when needed), `DiagramCard`, `diagram_export.dart` (`renderDiagramPng` draws `AutomatonDiagramPainter` off screen with a header; `shareDiagram` via `share_plus`; `copyTransitionTable` via the clipboard), `AutomatonDiagram`/`ZoomableAutomatonDiagram` — a `CustomPainter` over `DiagramLayout`, the pure-Dart geometry in `diagram_layout.dart`: BFS columns + barycenter ordering, parallel transitions merged into one labeled edge, straight edges only to the next column, others bent by span; supports `highlightedState`, `highlightedEdge` and a precomputed `layout`), `dialogs/` (`confirm_dialog`, `validate_string_sheet`), `layout/` (`SectionTitle`, `SurfaceCard`, `AppMark`).
- `lib/theme/` — `AppColors`, `AppTheme`.
- `tool/make_icon.py` — Pillow script that draws the launcher icon (white state diagram on the blue gradient): Android mipmaps, adaptive + monochrome icon, Play Store 512 px and `tool/icon/app_store_1024.png`, which `dart run flutter_launcher_icons` uses for iOS only.

## Testing

- `test/widget_test.dart` — home screen and navigation to both flows.
- `test/calculadora/` — engine tests against independent oracles (Dart `RegExp` for regexes, a reference NFA simulation for hand-built automata) plus determinism and minimality (Moore refinement) checks. Add a case here when touching the engine.
- `test/calculadora/conversion_steps_test.dart` — every displayed stage must accept the same language as the input.
- `test/calculadora/string_simulation_test.dart` — simulation agrees with `validarCadena` and explains rejections.
- `test/calculadora/regex_validation_test.dart` — message/position per error kind, plus 3000 seeded random expressions: anything accepted must convert to the `RegExp` oracle's language.
- `test/widgets/export_test.dart` — table text, PNG export and the share menu (clipboard mocked).
- `test/widgets/` — diagram layout geometry, results-screen integration, the step-by-step screen, the simulation screen, examples and history. Tests touching the home screen (regex input) should call `SharedPreferences.setMockInitialValues`.
