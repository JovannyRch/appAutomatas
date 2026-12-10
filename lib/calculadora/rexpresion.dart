import 'conversion_automatas.dart';

class Expresion {
  String infija;
  late String postfija;
  List<String> operadores;
  Map precedencia;
  List<String> alfabeto = [];
  late Automata thompson;
  late Automata nfa;
  late Automata dfa;
  late Automata dfaMin;
  late Automata dfaMinSinVacio;
  Expresion({required this.infija, required this.operadores, required this.precedencia}) {
    postfija = getPostfix();
    alfabeto.sort();

    // Number this expression's Thompson states from 1 (the counter is
    // global and would otherwise keep growing across conversions).
    Automata.contadorAutomatas = 0;
    thompson = evaluar(postfija);

    nfa = Automata.thompsonToNFA(thompson);

    dfa = Automata.convertirDFA(nfa);
    dfaMin = Automata.minimizar(dfa);
    dfaMinSinVacio = Automata.eliminarEstadoVacio(dfaMin);
    dfaMinSinVacio =
        Automata.renombrarChidoLosEstados(dfaMinSinVacio);
  }

  Automata construirBase(String letra) {
    String q0 = Automata.nextState().toString();
    String qf = Automata.nextState().toString();
    List<Transicion> ts = [
      Transicion(qinput: q0, leter: letra, qouput: [qf])
    ];
    Automata resultado = Automata(
      transitions: ts,
      alphabet: [letra],
      states: [q0, qf],
      initialState: q0,
      finalStates: [qf],
    );
    return resultado;
  }

  Automata evaluar(String expresion) {
    List<Automata> pila = [];
    for (int i = 0; i < expresion.length; i++) {
      String car = expresion[i];
      if (operadores.contains(car)) {
        // Evaluar
        Automata a = pila.removeLast();
        if (["+", "."].contains(car)) {
          Automata b = pila.removeLast();
          switch (car) {
            case "+":
              b.or(a);
              pila.add(b);
              break;
            case ".":
              b.and(a);
              pila.add(b);
              break;
          }
        }
        if (car == "*") {
          a.kleen();
          pila.add(a);
        }
      } else {
        pila.add(construirBase(car));
      }
    }
    return pila.removeLast();
  }

  String getPostfix() {
    List<String> opStack = [];
    List<String> postfixList = [];
    String postfix = "";
    for (var i = 0; i < infija.length; i++) {
      String caracter = infija[i];
      if (!operadores.contains(caracter)) {
        postfixList.add(caracter);
        if (!alfabeto.contains(caracter)) {
          alfabeto.add(caracter);
        }
      } else if (caracter == "(") {
        opStack.add(caracter);
      } else if (caracter == ")") {
        String topToken = opStack.removeLast();
        while (topToken != "(") {
          postfixList.add(topToken);
          topToken = opStack.removeLast();
        }
      } else {
        while (opStack.isNotEmpty &&
            (precedencia[opStack.last] >= precedencia[caracter])) {
          postfixList.add(opStack.removeLast());
        }
        opStack.add(caracter);
      }
    }

    while (opStack.isNotEmpty) {
      postfixList.add(opStack.removeLast());
    }

    postfix = postfixList.join("");

    return postfix;
  }

  bool validarCadena(String cadena) {
    String qActual = dfaMinSinVacio.initialState;
    int i = 0;
    while (i < cadena.length) {
      String letraActual = cadena[i];
      if (!dfaMinSinVacio.alphabet.contains(letraActual)) return false;
      bool isNext = false;
      for (Transicion t in dfaMinSinVacio.transitions) {
        if (letraActual == t.leter && t.qinput == qActual) {
          qActual = t.qouput[0];
          isNext = true;
          break;
        }
      }
      if (!isNext) return false;
      i++;
    }
    return dfaMinSinVacio.finalStates.contains(qActual);
  }

  // (a)b => (a).b
  // a*b => a*.b
  // ()() => ().()
  // ab => a.b
  // a() => a.()
  // a*(b) => a*.(b)
  //
  // Rule: insert "." between c and cNext when c ends an operand (a symbol,
  // ")" or "*") and cNext starts one (a symbol or "(").
  static String formatExpresion(String infija, List<String> operadores) {
    if (infija.isEmpty) return infija;
    bool terminaOperando(String c) =>
        !operadores.contains(c) || c == ")" || c == "*";
    bool iniciaOperando(String c) => !operadores.contains(c) || c == "(";

    final StringBuffer res = StringBuffer();
    for (var i = 0; i < infija.length - 1; i++) {
      res.write(infija[i]);
      if (terminaOperando(infija[i]) && iniciaOperando(infija[i + 1])) {
        res.write(".");
      }
    }
    res.write(infija[infija.length - 1]);
    return res.toString();
  }
}
