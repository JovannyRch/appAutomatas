class Automata {
  List<String> states;
  List<String> alphabet;
  List<String> finalStates;
  String initialState;
  static int contadorAutomatas = 0;
  static int nextState() {
    contadorAutomatas++;
    return contadorAutomatas;
  }

  bool validarCadena(String cadena, Automata a) {
    String qActual = a.initialState;
    int i = 0;
    while (i < cadena.length) {
      String letraActual = cadena[i];
      if (!a.alphabet.contains(letraActual)) return false;
      bool isNext = false;
      for (Transicion t in a.transitions) {
        if (letraActual == t.leter && t.qinput == qActual) {
          qActual = t.qouput[0];
          isNext = true;
          break;
        }
      }
      if (!isNext) return false;
      i++;
    }
    return a.finalStates.contains(qActual);
  }

  List<Transicion> transitions = [];

  static Automata convertirDFA(Automata a) {
    List<List<String>> nuevosEstados = [
      [a.initialState]
    ];

    List<String> nuevosEstadosAux = [
      [a.initialState].toString()
    ];
    List<List<String>> finales = [];
    List<String> finalesAux = [];
    if (a.finalStates.contains(a.initialState)) {
      finales.add([a.initialState]);
      finalesAux.add([a.initialState].toString());
    }
    String inicial = [a.initialState].toString();
    List<Transicion> nuevasTransiciones = [];

    int i = 0;
    while (i < nuevosEstados.length) {
      List<String> q = nuevosEstados[i];
      for (String letra in a.alphabet) {
        List<String> qOutput = a.busqueda(q, letra);
        qOutput.sort();
        if (!nuevosEstadosAux.contains(qOutput.toString())) {
          nuevosEstados.add(qOutput);
          nuevosEstadosAux.add(qOutput.toString());
        }
        for (var j = 0; j < qOutput.length; j++) {
          if (!finalesAux.contains(qOutput.toString()) &&
              a.finalStates.contains(qOutput[j])) {
            finales.add(qOutput);
            finalesAux.add(qOutput.toString());
            break;
          }
        }
        Transicion t =
            Transicion(qinput: q.toString(), leter: letra, qouput: qOutput);

        nuevasTransiciones.add(t);
      }
      i++;
    }

    return Automata(
        states: nuevosEstados.map((f) => f.toString()).toList(),
        finalStates: finales.map((f) => f.toString()).toList(),
        alphabet: a.alphabet,
        initialState: inicial,
        transitions: nuevasTransiciones);
  }

  /// Independent deep copy (lists and transitions are not shared).
  Automata copia() => Automata(
        states: [...states],
        alphabet: [...alphabet],
        finalStates: [...finalStates],
        initialState: initialState,
        transitions: [
          for (final t in transitions)
            Transicion(qinput: t.qinput, leter: t.leter, qouput: [...t.qouput]),
        ],
      );

  /// Returns a copy of [original] without its dead (trap) state. Works on a
  /// copy so the caller keeps the minimized DFA intact for the step view.
  static Automata eliminarEstadoVacio(Automata original) {
    final Automata a = original.copia();
    for (String q in a.states) {
      if (!a.finalStates.contains(q)) {
        int coincidencias = 0;
        for (String letra in a.alphabet) {
          Transicion? t = a.getTrasiciones(q, letra);
          if (t != null && t.qouput.length == 1 && t.qouput[0] == q) {
            coincidencias++;
          }
        }
        //Eliminar el estado vacio
        if (coincidencias == a.alphabet.length) {
          a.states.remove(q);
          for (var i = 0; i < a.transitions.length; i++) {
            Transicion taux = a.transitions[i];
            if (taux.qinput == q) {
              a.transitions.removeAt(i);
              i--;
            } else if (taux.qouput.length == 1 && taux.qouput[0] == q) {
              a.transitions.removeAt(i);
              i--;
            }
          }

          return a;
        }
      }
    }
    return a;
  }

  static Automata renombrarChidoLosEstados(Automata a) {
    List<String> qs = [];
    List<String> qFinales = [];
    for (int i = 0; i < a.states.length; i++) {
      String q = a.states[i];
      qs.add('q$i');
      if (a.finalStates.contains(q)) {
        qFinales.add('q$i');
      }
    }

    List<Transicion> ts = [];
    for (Transicion t in a.transitions) {
      List<String> qOutput = [];
      for (String qO in t.qouput) {
        qOutput.add("q${a.states.indexOf(qO)}");
      }
      ts.add(Transicion(
          qinput: "q${a.states.indexOf(t.qinput)}",
          leter: t.leter,
          qouput: qOutput));
    }
    return Automata(
        initialState: 'q0',
        alphabet: a.alphabet,
        finalStates: qFinales,
        states: qs,
        transitions: ts);
  }

  Transicion? getTrasiciones(String q, String letra) {
    for (Transicion t in transitions) {
      if (t.qinput == q && t.leter == letra) {
        return t;
      }
    }
    return null;
  }

  //Clausura Epsilon
  List<String> epsilonClosure(String q, List<Transicion> ts) {
    final List<String> qs = [q];
    final List<String> pendientes = [q];
    while (pendientes.isNotEmpty) {
      final String qBuscando = pendientes.removeLast();
      for (Transicion t in ts) {
        if (t.qinput == qBuscando && t.leter == "") {
          for (final String siguiente in t.qouput) {
            if (!qs.contains(siguiente)) {
              qs.add(siguiente);
              pendientes.add(siguiente);
            }
          }
        }
      }
    }
    qs.sort();
    return qs;
  }

  /// ε-removal: δ'(q, a) = δ(ε-closure(q), a), and q is final when its
  /// ε-closure contains a final state. Targets are *not* closed again (the
  /// next step's closure covers that), which keeps the NFA small: only the
  /// initial state and targets of symbol transitions stay reachable, and
  /// states reachable only through ε are dropped.
  static Automata thompsonToNFA(Automata thompson) {
    final List<String> finales = [];
    final List<Transicion> ts = [];
    final List<String> alcanzados = [thompson.initialState];
    for (var i = 0; i < alcanzados.length; i++) {
      final String q = alcanzados[i];
      final List<String> cerradura =
          thompson.epsilonClosure(q, thompson.transitions);
      // Final if the closure reaches *any* final state (a hand-built ε-NFA
      // may have several, not just Thompson's single one).
      if (cerradura.any(thompson.finalStates.contains)) finales.add(q);
      for (final String letra in thompson.alphabet) {
        final List<String> destinos = thompson
            .alcanzables(cerradura, thompson.transitions, letra)
            .toSet()
            .toList();
        if (destinos.isEmpty) continue;
        ts.add(Transicion(qinput: q, leter: letra, qouput: destinos));
        for (final String d in destinos) {
          if (!alcanzados.contains(d)) alcanzados.add(d);
        }
      }
    }

    return Automata(
        // Discovery order: the initial state first, then as reached.
        states: alcanzados,
        alphabet: [...thompson.alphabet],
        finalStates: finales,
        initialState: thompson.initialState,
        transitions: ts);
  }

  //Alcanzables con una letra
  List<String> alcanzables(
      List<String> lista, List<Transicion> ts, String letra) {
    List<String> qs = [];
    for (String q in lista) {
      for (Transicion t in ts) {
        if (t.qinput == q && t.leter == letra) {
          qs.addAll(t.qouput);
        }
      }
    }
    qs.sort();
    return qs;
  }

  @override
  String toString() {
    String ts = "( ";
    for (var t in transitions) {
      ts = "$ts$t, ";
    }
    ts = "$ts )";
    return "Q = $states"
        "QF = $finalStates"
        "QS = $initialState"
        "A = $alphabet"
        "TS =>  $ts";
  }

  Automata(
      {required this.states,
      required this.alphabet,
      required this.finalStates,
      required this.initialState,
      required this.transitions});

  /// Minimizes a complete DFA (as produced by [convertirDFA]) with Moore's
  /// partition refinement: start from {final, non-final} and split blocks
  /// until every state in a block goes to the same blocks on every letter.
  /// Unreachable states are dropped first by [renombrar]. The result names
  /// its states `q0, q1, ...` in breadth-first order, `q0` being initial.
  ///
  /// This replaces the old `eliminarEstadosRepetidos`, which only merged
  /// states whose outgoing transitions were literally identical and so
  /// missed equivalent states that point at each other (e.g. two final
  /// states looping on `a` between themselves).
  static Automata minimizar(Automata a) {
    final Automata dfa = Automata.renombrar(a);

    String? destino(String q, String letra) =>
        dfa.getTrasiciones(q, letra)?.qouput.first;

    Map<String, int> bloque = {
      for (final q in dfa.states) q: dfa.finalStates.contains(q) ? 1 : 0,
    };
    int numBloques = bloque.values.toSet().length;
    while (true) {
      final Map<String, int> firmas = {};
      final Map<String, int> nuevoBloque = {};
      for (final q in dfa.states) {
        final firma = [
          bloque[q],
          for (final letra in dfa.alphabet)
            destino(q, letra) == null ? -1 : bloque[destino(q, letra)],
        ].join(',');
        nuevoBloque[q] = firmas.putIfAbsent(firma, () => firmas.length);
      }
      bloque = nuevoBloque;
      if (firmas.length == numBloques) break;
      numBloques = firmas.length;
    }

    // One representative per block, in BFS order of the renamed DFA, so the
    // initial state's block becomes q0.
    final List<int> orden = [];
    for (final q in dfa.states) {
      if (!orden.contains(bloque[q])) orden.add(bloque[q]!);
    }
    String nombre(String q) => 'q${orden.indexOf(bloque[q]!)}';

    final List<String> estados = [for (var i = 0; i < orden.length; i++) 'q$i'];
    final List<String> finales = [];
    final List<Transicion> ts = [];
    final Set<int> vistos = {};
    for (final q in dfa.states) {
      if (!vistos.add(bloque[q]!)) continue;
      if (dfa.finalStates.contains(q)) finales.add(nombre(q));
      for (final letra in dfa.alphabet) {
        final d = destino(q, letra);
        if (d != null) {
          ts.add(Transicion(qinput: nombre(q), leter: letra, qouput: [nombre(d)]));
        }
      }
    }

    return Automata(
      states: estados,
      alphabet: dfa.alphabet,
      finalStates: finales,
      initialState: nombre(dfa.initialState),
      transitions: ts,
    );
  }

  static Automata renombrar(Automata a) {
    //Renombrar estados

    //Buscar transiciones del estado inicial
    String estadoActual = a.initialState;
    List<String> porRecorrer = [estadoActual];
    List<String> estados = [estadoActual];
    int i = 0;
    List<Transicion> tsRenombradas = [];
    while (i < porRecorrer.length) {
      String q = porRecorrer[i];

      List<Transicion> ts = a.buscarTransiciones(q, a.transitions);

      List<List<String>> siguientes = ts.map((f) => f.qouput).toList();

      for (List<String> s in siguientes) {
        if (!estados.contains(s.toString())) {
          estados.add(s.toString());
        }
        if (!porRecorrer.contains(s.toString())) {
          porRecorrer.add(s.toString());
        }
      }
      for (Transicion t in ts) {
        Transicion newT = Transicion(
            qinput: "q${estados.indexOf(t.qinput)}",
            leter: t.leter,
            qouput: ["q${estados.indexOf(t.qouput.toString())}"]);
        tsRenombradas.add(newT);
      }

      i++;
    }
    List<String> estadosRenombrados = [];
    List<String> finalesRenombrados = [];
    for (var i = 0; i < estados.length; i++) {
      estadosRenombrados.add('q$i');
      if (a.finalStates.contains(estados[i])) {
        finalesRenombrados.add('q$i');
      }
    }

    Automata resultado = Automata(
        transitions: tsRenombradas,
        states: estadosRenombrados,
        finalStates: finalesRenombrados,
        alphabet: a.alphabet,
        initialState: 'q0');
    return resultado;
  }

  //Busca las transiciones de un estado
  List<Transicion> buscarTransiciones(String q, List<Transicion> ts) {
    List<Transicion> resultado = [];
    for (Transicion t in ts) {
      if (t.qinput == q) {
        resultado.add(t);
      }
    }
    return resultado;
  }

  List<String> busqueda(List<String> estados, String leter) {
    List<String> resultado = [];
    for (String q in estados) {
      for (Transicion t in transitions) {
        if (t.qinput == q && t.leter == leter) {
          resultado.addAll(t.qouput);
        }
      }
    }

    if (resultado.isNotEmpty) {
      resultado = resultado.toSet().toList();
      resultado.sort();
    }
    return resultado;
  }

  static String formatBin(int size, int bin) {
    String binString = bin.toString();
    while (binString.length < size) {
      binString = '0$binString';
    }

    return binString;
  }

  static int toBin(int decimal) {
    int bin = 0, i = 1;
    while (decimal > 0) {
      bin = bin + (decimal % 2) * i;
      decimal = (decimal / 2).floor();
      i = i * 10;
    }
    return bin;
  }

  //RE
  void or(Automata a) {
    String e0 = Automata.nextState().toString();
    String e01 = initialState;
    String e02 = a.initialState;
    List<String> ef1 = finalStates;
    List<String> ef2 = a.finalStates;
    String ef0 = Automata.nextState().toString();

    states.add(e0);
    states.add(ef0);
    joinElementos(a);

    transitions.add(Transicion(qinput: e0, leter: "", qouput: [e01]));
    transitions.add(Transicion(qinput: e0, leter: "", qouput: [e02]));
    transitions.add(Transicion(qinput: ef1[0], leter: "", qouput: [ef0]));
    transitions.add(Transicion(qinput: ef2[0], leter: "", qouput: [ef0]));
    initialState = e0;
    finalStates = [ef0];
  }

  void and(Automata a) {
    String e01 = initialState;
    String e02 = a.initialState;
    List<String> ef1 = finalStates;
    List<String> ef2 = a.finalStates;

    transitions.add(Transicion(qinput: ef1[0], leter: "", qouput: [e02]));
    joinElementos(a);
    finalStates = ef2;
    initialState = e01;
  }

  void kleen() {
    String e01 = initialState;
    List<String> ef1 = finalStates;
    String e0 = Automata.nextState().toString();
    String ef0 = Automata.nextState().toString();

    states.add(e0);
    states.add(ef0);

    transitions.add(Transicion(qinput: e0, leter: "", qouput: [e01]));
    transitions.add(Transicion(qinput: e0, leter: "", qouput: [ef0]));
    transitions.add(Transicion(qinput: ef1[0], leter: "", qouput: [e01]));
    transitions.add(Transicion(qinput: ef1[0], leter: "", qouput: [ef0]));

    finalStates = [ef0];
    initialState = e0;
  }

  void joinEstados(Automata a) {
    for (String e in a.states) {
      if (!states.contains(e)) {
        states.add(e);
      }
    }
  }

  void joinAlfabeto(Automata a) {
    for (String c in a.alphabet) {
      if (!alphabet.contains(c)) {
        alphabet.add(c);
      }
    }
    alphabet.sort();
  }

  void joinTransiciones(Automata a) {
    for (Transicion t in a.transitions) {
      if (!transitions.contains(t)) {
        transitions.add(t);
      }
    }
  }

  void joinElementos(Automata a) {
    joinTransiciones(a);
    joinAlfabeto(a);
    joinEstados(a);
  }
}

class Transicion {
  String qinput;
  List<String> qouput;
  String leter;

  Transicion({required this.qinput, required this.leter, required this.qouput});

  @override
  String toString() {
    return "($qinput, $leter) = $qouput";
  }
}
