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
- `flutter build apk` / `flutter build appbundle` / `flutter build ios` — platform builds. Release signing on Android reads `android/key.properties` (template: `android/key.properties.example`; the real file is not committed).

## Architecture

- `lib/main.dart` — `MyApp`: `MaterialApp` with `AppTheme.light`/`AppTheme.dark`, home is `HomePage`.
- `lib/calculadora/` — pure algorithm logic, no Flutter imports:
  - `conversion_automatas.dart` — `Automata` (states, alphabet, transitions, initial/final states) and `Transicion` (`qinput`, `leter`, `qouput` list). Pipeline methods: `thompsonToNFA` (ε-closure subset construction), `convertirDFA` (NFA→DFA subset construction), `minimizar` (Moore partition refinement on a complete DFA, after `renombrar` drops unreachable states), `eliminarEstadoVacio` (drop the dead/trap state), `renombrarChidoLosEstados` (relabel as `q0, q1, ...`), `validarCadena` (string acceptance). Thompson fragments are combined with `Automata.or`/`and`/`kleen`; state ids come from the static counter `contadorAutomatas`.
  - `rexpresion.dart` — `Expresion`: infix → postfix (shunting-yard, `getPostfix`), postfix → Thompson automaton, then eagerly runs the whole pipeline in its constructor; consumers read `dfaMinSinVacio`.
- `lib/models/automaton_view_model.dart` — `AutomatonViewModel`: the single entry point the UI uses to run the pipeline (`fromRegex`, `fromManualAutomaton`). Holds the regex operator/precedence table. Input screens build it *before* navigating; `fromRegex` throws on malformed input, which callers show inline.
- `lib/screens/`
  - `home/home_screen.dart` (`HomePage`, two entry points: "Expresiones regulares" and "Conversiones"), `home/about_screen.dart`.
  - `regex/regex_input_screen.dart` — regex input → `AutomatonResultsScreen`.
  - `automaton_builder/automaton_builder_screen.dart` (+ `state_options_sheet.dart`) — manual automaton editor → `AutomatonResultsScreen`.
  - `results/automaton_results_screen.dart` — shared results screen for both flows: diagram card (tap → `automaton_diagram_screen.dart`, full-screen pinch-zoom), summary, transition table, "Evaluar Cadena" sheet. Currently shows only the final reduced automaton.
- `lib/widgets/` — reusable UI: `automaton/` (`AutomatonSummary`, `TransitionTable`, `AutomatonDiagram`/`ZoomableAutomatonDiagram` — a `CustomPainter` over `DiagramLayout`, the pure-Dart geometry in `diagram_layout.dart`: BFS columns + barycenter ordering, parallel transitions merged into one labeled edge, straight edges only to the next column, others bent by span; supports `highlightedState`), `background/app_background.dart` (`AppBackground` with variants), `dialogs/` (`confirm_dialog`, `validate_string_sheet`), `layout/` (`SectionTitle`, `InfoCard`).
- `lib/theme/` — `AppColors`, `AppTheme`.

## Testing

- `test/widget_test.dart` — home screen and navigation to both flows.
- `test/calculadora/` — engine tests against independent oracles (Dart `RegExp` for regexes, a reference NFA simulation for hand-built automata) plus determinism and minimality (Moore refinement) checks. Add a case here when touching the engine.
- `test/widgets/` — diagram layout geometry and results-screen integration.
