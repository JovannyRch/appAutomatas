import 'dart:async';

import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/string_simulation.dart';
import '../../theme/app_colors.dart';
import '../../widgets/automaton/automaton_diagram.dart';
import '../../widgets/automaton/diagram_layout.dart';
import '../../widgets/background/app_background.dart';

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
      appBar: AppBar(
        title: const Text('Simulación'),
        backgroundColor: AppColors.navy,
      ),
      body: Stack(
        children: [
          const AppBackground(variant: AppBackgroundVariant.flat),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 12),
                _Cinta(sim: _sim, paso: _paso),
                const SizedBox(height: 12),
                _Estado(sim: _sim, paso: _paso),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 5.0,
                      boundaryMargin: const EdgeInsets.all(80),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: AutomatonDiagram(
                            automata: widget.automata,
                            layout: _layout,
                            highlightedState: _sim.estadoEn(_paso),
                            highlightedEdge: t == null ? null : (t.desde, t.hacia),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _Controles(
                  paso: _paso,
                  ultimo: _sim.ultimoPaso,
                  reproduciendo: _reproduciendo,
                  onInicio: () => _manual(0),
                  onAnterior: () => _manual(_paso - 1),
                  onReproducir: _alternarReproduccion,
                  onSiguiente: () => _manual(_paso + 1),
                  onFinal: () => _manual(_sim.ultimoPaso),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The input string as a tape: read symbols dimmed, the next one outlined
/// in orange, and the symbol that couldn't be read in red.
class _Cinta extends StatelessWidget {
  const _Cinta({required this.sim, required this.paso});

  final Simulacion sim;
  final int paso;

  @override
  Widget build(BuildContext context) {
    if (sim.cadena.isEmpty) {
      return const Text('ε (cadena vacía)',
          style: TextStyle(color: Colors.white70, fontSize: 18));
    }
    final fallo = paso == sim.ultimoPaso ? sim.posicionFallo : null;
    return SizedBox(
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: sim.cadena.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, i) {
          final leido = i < paso;
          final siguiente = i == paso && fallo == null;
          final error = i == fallo;
          final Color borde = error
              ? Colors.redAccent
              : siguiente
                  ? AppColors.orange
                  : Colors.white24;
          return Semantics(
            label: 'Símbolo ${i + 1}: ${sim.cadena[i]}'
                '${leido ? ', leído' : ''}${error ? ', no se pudo leer' : ''}',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: error
                    ? Colors.redAccent.withValues(alpha: 0.25)
                    : leido
                        ? Colors.white.withValues(alpha: 0.05)
                        : Colors.white.withValues(alpha: 0.12),
                border: Border.all(color: borde, width: siguiente || error ? 2.5 : 1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                sim.cadena[i],
                style: TextStyle(
                  color: leido ? Colors.white38 : Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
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
    final Color color = !alFinal
        ? Colors.white.withValues(alpha: 0.08)
        : sim.aceptada
            ? Colors.green.withValues(alpha: 0.30)
            : Colors.redAccent.withValues(alpha: 0.30);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (alFinal)
              Text(
                sim.aceptada ? 'ACEPTADA' : 'RECHAZADA',
                style: TextStyle(
                  color: sim.aceptada ? Colors.greenAccent : Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  letterSpacing: 1.2,
                ),
              ),
            Text(
              sim.descripcion(paso),
              style: const TextStyle(color: Colors.white, fontSize: 16),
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
    return Material(
      color: AppColors.navy,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Inicio',
              color: Colors.white,
              onPressed: paso > 0 ? onInicio : null,
              icon: const Icon(Icons.first_page),
            ),
            IconButton(
              tooltip: 'Paso anterior',
              color: Colors.white,
              onPressed: paso > 0 ? onAnterior : null,
              icon: const Icon(Icons.chevron_left),
            ),
            FilledButton(
              onPressed: ultimo > 0 ? onReproducir : null,
              child: Icon(
                reproduciendo ? Icons.pause : Icons.play_arrow,
                semanticLabel: reproduciendo ? 'Pausar' : 'Reproducir',
              ),
            ),
            IconButton(
              tooltip: 'Paso siguiente',
              color: Colors.white,
              onPressed: paso < ultimo ? onSiguiente : null,
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton(
              tooltip: 'Final',
              color: Colors.white,
              onPressed: paso < ultimo ? onFinal : null,
              icon: const Icon(Icons.last_page),
            ),
          ],
        ),
      ),
    );
  }
}
