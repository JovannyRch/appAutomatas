import '../calculadora/conversion_automatas.dart';

/// Why a string was rejected.
enum MotivoRechazo {
  /// Read the whole string but stopped in a non-final state.
  estadoNoFinal,

  /// A symbol isn't in the automaton's alphabet.
  simboloFueraDelAlfabeto,

  /// No transition for the symbol: the run would fall into the (removed)
  /// dead state.
  sinTransicion,
}

/// A run of a DFA over [cadena], recorded symbol by symbol for the
/// animated simulation. Agrees with [Automata.validarCadena].
class Simulacion {
  Simulacion._(this.automata, this.cadena, this.estados, this.motivo);

  factory Simulacion.de(Automata automata, String cadena) {
    final estados = [automata.initialState];
    MotivoRechazo? motivo;
    for (var i = 0; i < cadena.length; i++) {
      final simbolo = cadena[i];
      if (!automata.alphabet.contains(simbolo)) {
        motivo = MotivoRechazo.simboloFueraDelAlfabeto;
        break;
      }
      final t = automata.getTrasiciones(estados.last, simbolo);
      if (t == null || t.qouput.isEmpty) {
        motivo = MotivoRechazo.sinTransicion;
        break;
      }
      estados.add(t.qouput.first);
    }
    if (motivo == null && !automata.finalStates.contains(estados.last)) {
      motivo = MotivoRechazo.estadoNoFinal;
    }
    return Simulacion._(automata, cadena, estados, motivo);
  }

  final Automata automata;
  final String cadena;

  /// `estados[k]` is the state after reading `k` symbols. Shorter than
  /// `cadena.length + 1` when the run got stuck.
  final List<String> estados;

  /// Null when accepted.
  final MotivoRechazo? motivo;

  bool get aceptada => motivo == null;

  /// Frames the user steps through: `0` (start) … `ultimoPaso` (verdict).
  int get ultimoPaso => estados.length - 1;

  /// Index of the symbol that couldn't be read, if the run got stuck.
  int? get posicionFallo => motivo == MotivoRechazo.simboloFueraDelAlfabeto ||
          motivo == MotivoRechazo.sinTransicion
      ? estados.length - 1
      : null;

  String estadoEn(int paso) => estados[paso];

  /// Transition taken to reach [paso] (`null` at the start).
  ({String desde, String simbolo, String hacia})? transicionEn(int paso) =>
      paso == 0
          ? null
          : (
              desde: estados[paso - 1],
              simbolo: cadena[paso - 1],
              hacia: estados[paso],
            );

  /// Student-facing description of frame [paso].
  String descripcion(int paso) {
    final t = transicionEn(paso);
    final accion = t == null
        ? 'Inicio en ${estadoEn(0)}, el estado inicial.'
        : "Lee '${t.simbolo}': ${t.desde} → ${t.hacia}.";
    if (paso < ultimoPaso) return accion;
    return '$accion ${veredicto()}';
  }

  /// The final explanation, e.g. why the string is rejected.
  String veredicto() {
    final q = estados.last;
    final etiqueta = cadena.isEmpty ? 'La cadena vacía' : 'La cadena';
    switch (motivo) {
      case null:
        return cadena.isEmpty
            ? '$etiqueta se acepta: el estado inicial $q es final.'
            : 'Se leyó toda la cadena y $q es final: se acepta.';
      case MotivoRechazo.estadoNoFinal:
        return cadena.isEmpty
            ? '$etiqueta se rechaza: el estado inicial $q no es final.'
            : 'Se leyó toda la cadena pero $q no es final: se rechaza.';
      case MotivoRechazo.simboloFueraDelAlfabeto:
        return "'${cadena[posicionFallo!]}' no pertenece al alfabeto: "
            'se rechaza.';
      case MotivoRechazo.sinTransicion:
        return "No hay transición desde $q con '${cadena[posicionFallo!]}' "
            '(caería al estado de error): se rechaza.';
    }
  }
}
