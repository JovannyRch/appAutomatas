import 'package:automatas/calculadora/conversion_automatas.dart';

/// Every string over [alphabet] of length 0..[maxLength].
List<String> allStrings(List<String> alphabet, int maxLength) {
  final result = <String>[''];
  var frontier = <String>[''];
  for (var len = 1; len <= maxLength; len++) {
    frontier = [
      for (final prefix in frontier)
        for (final c in alphabet) prefix + c,
    ];
    result.addAll(frontier);
  }
  return result;
}

/// Translates the app's regex syntax (`+` union, `.` concat, `*` star,
/// implicit concatenation allowed) into an anchored Dart [RegExp], used as
/// an independent oracle for the language the automaton should accept.
RegExp oracleFor(String appRegex) {
  final dart = appRegex
      .replaceAll('.', '')
      .replaceAll('+', '|')
      .replaceAll(RegExp(r'\*+'), '*'); // a** ≡ a*, but RegExp rejects **
  return RegExp('^(?:$dart)\$');
}

/// Reference simulation of an (ε-)NFA given in the app's [Automata]
/// representation (ε-transitions use the empty letter `''`). Written
/// independently of the production code so it can serve as an oracle.
bool simulateNfa(Automata a, String input) {
  Set<String> closure(Set<String> states) {
    final result = {...states};
    final stack = [...states];
    while (stack.isNotEmpty) {
      final q = stack.removeLast();
      for (final t in a.transitions) {
        if (t.qinput == q && t.leter == '') {
          for (final next in t.qouput) {
            if (result.add(next)) stack.add(next);
          }
        }
      }
    }
    return result;
  }

  var current = closure({a.initialState});
  for (final c in input.split('')) {
    final next = <String>{};
    for (final t in a.transitions) {
      if (t.leter == c && current.contains(t.qinput)) next.addAll(t.qouput);
    }
    current = closure(next);
  }
  return current.any(a.finalStates.contains);
}

/// Asserts the automaton is deterministic: at most one transition per
/// (state, letter), each with exactly one target state that exists.
List<String> determinismProblems(Automata a) {
  final problems = <String>[];
  final seen = <String>{};
  for (final t in a.transitions) {
    final key = '${t.qinput}/${t.leter}';
    if (!seen.add(key)) problems.add('duplicate transition $key');
    if (t.qouput.length != 1) problems.add('non-single target in $t');
    if (!a.states.contains(t.qinput)) problems.add('unknown source in $t');
    for (final q in t.qouput) {
      if (!a.states.contains(q)) problems.add('unknown target in $t');
    }
    if (t.leter.isEmpty) problems.add('epsilon transition in DFA: $t');
  }
  if (!a.states.contains(a.initialState)) {
    problems.add('initial state ${a.initialState} not in states');
  }
  return problems;
}

/// Number of states of the minimal *partial* DFA (no dead state) for the
/// language of the deterministic automaton [a], computed with Moore's
/// partition refinement after completing [a] with an explicit sink.
/// Unreachable states are discarded first.
int minimalPartialStateCount(Automata a) {
  const sink = '__sink__';
  String step(String q, String c) {
    if (q == sink) return sink;
    for (final t in a.transitions) {
      if (t.qinput == q && t.leter == c) return t.qouput.first;
    }
    return sink;
  }

  // Reachable states (including the sink if it is reachable).
  final reachable = <String>{a.initialState};
  final queue = [a.initialState];
  while (queue.isNotEmpty) {
    final q = queue.removeLast();
    for (final c in a.alphabet) {
      final n = step(q, c);
      if (reachable.add(n)) queue.add(n);
    }
  }
  final states = reachable.toList()..add(sink);
  final uniqueStates = states.toSet().toList();

  var block = {
    for (final q in uniqueStates) q: a.finalStates.contains(q) ? 1 : 0,
  };
  while (true) {
    final signatures = <String, int>{};
    final next = <String, int>{};
    for (final q in uniqueStates) {
      final sig = [block[q], for (final c in a.alphabet) block[step(q, c)]]
          .join(',');
      next[q] = signatures.putIfAbsent(sig, () => signatures.length);
    }
    final changed =
        next.values.toSet().length != block.values.toSet().length;
    block = next;
    if (!changed) break;
  }

  // Blocks that can never reach a final state are "dead"; a partial DFA
  // omits them, so count only live blocks.
  final liveBlocks = <int>{};
  var grew = true;
  for (final q in uniqueStates) {
    if (a.finalStates.contains(q)) liveBlocks.add(block[q]!);
  }
  while (grew) {
    grew = false;
    for (final q in uniqueStates) {
      if (liveBlocks.contains(block[q])) continue;
      if (a.alphabet.any((c) => liveBlocks.contains(block[step(q, c)]))) {
        liveBlocks.add(block[q]!);
        grew = true;
      }
    }
  }
  // The initial state's block is always kept, even if the language is ∅.
  liveBlocks.add(block[a.initialState]!);
  return liveBlocks.length;
}
