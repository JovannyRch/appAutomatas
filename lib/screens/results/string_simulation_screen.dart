import 'dart:async';

import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/string_simulation.dart';
import '../../theme/app_colors.dart';
import '../../widgets/automaton/automaton_diagram.dart';
import '../../widgets/automaton/diagram_layout.dart';

/// Animated run of a string through the automaton: a tape showing the read
/// position, the diagram with the current state and the transition just
/// taken highlighted, and step / play controls.
class StringSimulationScreen extends StatefulWidget {
  const StringSimulationScreen({
    super.key,
    required this.automata,
    required this.cadena,
  });

  final Automata automata;
  final String cadena;

  @override
  State<StringSimulationScreen> createState() => _StringSimulationScreenState();
}

class _StringSimulationScreenState extends State<StringSimulationScreen> {
  static const _intervalo = Duration(milliseconds: 900);

  late final Simulacion _sim = Simulacion.de(widget.automata, widget.cadena);
  late final DiagramLayout _layout = DiagramLayout.of(widget.automata);
  int _paso = 0;
  Timer? _timer;

  bool get _reproduciendo => _timer != null;
  bool get _alFinal => _paso == _sim.ultimoPaso;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _irA(int paso) {
    setState(() => _paso = paso.clamp(0, _sim.ultimoPaso));
  }

  void _alternarReproduccion() {
    if (_reproduciendo) {
      _detener();
      return;
    }
    if (_alFinal) _paso = 0;
    setState(() {
      _timer = Timer.periodic(_intervalo, (_) {
        if (_alFinal) {
          _detener();
        } else {
          _irA(_paso + 1);
        }
      });
    });
  }

  void _detener() {
    _timer?.cancel();
    setState(() => _timer = null);
  }

  void _manual(int paso) {
    _timer?.cancel();
    _timer = null;
    _irA(paso);
  }

  @override
  Widget build(BuildContext context) {
    final t = _sim.transicionEn(_paso);
    return Scaffold(
      appBar: AppBar(title: const Text('Simulación')),
      bottomNavigationBar: _Controles(
        paso: _paso,
        ultimo: _sim.ultimoPaso,
        reproduciendo: _reproduciendo,
        onInicio: () => _manual(0),
        onAnterior: () => _manual(_paso - 1),
        onReproducir: _alternarReproduccion,
        onSiguiente: () => _manual(_paso + 1),
        onFinal: () => _manual(_sim.ultimoPaso),
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          _Cinta(sim: _sim, paso: _paso),
          const SizedBox(height: 14),
          _Estado(sim: _sim, paso: _paso),
          const SizedBox(height: 14),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              decoration: BoxDecoration(
                color: AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.hairline),
              ),
              clipBehavior: Clip.antiAlias,
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 5.0,
                boundaryMargin: const EdgeInsets.all(80),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: AutomatonDiagram(
                        automata: widget.automata,
                        layout: _layout,
                        highlightedState: _sim.estadoEn(_paso),
                        highlightedEdge:
                            t == null ? null : (t.desde, t.hacia),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The input string as a tape: read symbols dimmed, the next one outlined
/// in blue, and the symbol that couldn't be read in red.
class _Cinta extends StatelessWidget {
  const _Cinta({required this.sim, required this.paso});

  final Simulacion sim;
  final int paso;

  @override
  Widget build(BuildContext context) {
    if (sim.cadena.isEmpty) {
      return Text('ε  (cadena vacía)',
          style: Theme.of(context).textTheme.titleMedium);
    }
    final fallo = paso == sim.ultimoPaso ? sim.posicionFallo : null;
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: sim.cadena.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final leido = i < paso;
          final siguiente = i == paso && fallo == null;
          final error = i == fallo;
          return Semantics(
            label: 'Símbolo ${i + 1}: ${sim.cadena[i]}'
                '${leido ? ', leído' : ''}${error ? ', no se pudo leer' : ''}',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: error
                    ? AppColors.errorSoft
                    : siguiente
                        ? AppColors.accentSoft
                        : leido
                            ? AppColors.surfaceCard
                            : AppColors.canvas,
                border: Border.all(
                  color: error
                      ? AppColors.error
                      : siguiente
                          ? AppColors.accent
                          : AppColors.hairline,
                  width: siguiente || error ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                sim.cadena[i],
                style: TextStyle(
                  color: error
                      ? AppColors.error
                      : leido
                          ? AppColors.mutedSoft
                          : AppColors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// What happened in this frame, plus the verdict on the last one.
class _Estado extends StatelessWidget {
  const _Estado({required this.sim, required this.paso});

  final Simulacion sim;
  final int paso;

  @override
  Widget build(BuildContext context) {
    final alFinal = paso == sim.ultimoPaso;
    final (fondo, borde, titulo) = !alFinal
        ? (AppColors.surfaceCard, AppColors.surfaceCard, AppColors.ink)
        : sim.aceptada
            ? (AppColors.successSoft, AppColors.success, AppColors.successDeep)
            : (AppColors.errorSoft, AppColors.error, AppColors.errorDeep);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: fondo,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: borde),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (alFinal)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      sim.aceptada
                          ? Icons.check_circle_rounded
                          : Icons.cancel_rounded,
                      color: borde,
                      size: 20,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      sim.aceptada ? 'ACEPTADA' : 'RECHAZADA',
                      style: TextStyle(
                        color: titulo,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
            Text(
              sim.descripcion(paso),
              style: const TextStyle(
                  color: AppColors.body, fontSize: 15.5, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _Controles extends StatelessWidget {
  const _Controles({
    required this.paso,
    required this.ultimo,
    required this.reproduciendo,
    required this.onInicio,
    required this.onAnterior,
    required this.onReproducir,
    required this.onSiguiente,
    required this.onFinal,
  });

  final int paso;
  final int ultimo;
  final bool reproduciendo;
  final VoidCallback onInicio;
  final VoidCallback onAnterior;
  final VoidCallback onReproducir;
  final VoidCallback onSiguiente;
  final VoidCallback onFinal;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: 'Inicio',
                onPressed: paso > 0 ? onInicio : null,
                icon: const Icon(Icons.first_page_rounded),
              ),
              IconButton(
                tooltip: 'Paso anterior',
                onPressed: paso > 0 ? onAnterior : null,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(72, 52),
                ),
                onPressed: ultimo > 0 ? onReproducir : null,
                child: Icon(
                  reproduciendo ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  semanticLabel: reproduciendo ? 'Pausar' : 'Reproducir',
                ),
              ),
              IconButton(
                tooltip: 'Paso siguiente',
                onPressed: paso < ultimo ? onSiguiente : null,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              IconButton(
                tooltip: 'Final',
                onPressed: paso < ultimo ? onFinal : null,
                icon: const Icon(Icons.last_page_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
