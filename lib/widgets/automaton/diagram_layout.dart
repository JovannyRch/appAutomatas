import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../../calculadora/conversion_automatas.dart';

/// One arrow of the diagram: every transition between the same pair of
/// states, merged into a single edge labeled e.g. `a, b`.
class DiagramEdge {
  DiagramEdge({
    required this.from,
    required this.to,
    required this.label,
    required this.start,
    required this.control,
    required this.end,
    required this.labelPosition,
  });

  final String from;
  final String to;
  final String label;

  /// Quadratic Bézier from [start] (on the source circle) through [control]
  /// to [end] (on the target circle). For a self-loop, [start]/[end] sit on
  /// top of the node and [control] is the loop's apex.
  final Offset start;
  final Offset control;
  final Offset end;
  final Offset labelPosition;

  bool get isLoop => from == to;

  DiagramEdge translate(Offset by) => DiagramEdge(
        from: from,
        to: to,
        label: label,
        start: start + by,
        control: control + by,
        end: end + by,
        labelPosition: labelPosition + by,
      );
}

/// Pure geometry for drawing an [Automata]: where each state goes and how
/// each edge is routed. Kept free of Flutter widgets so it can be unit
/// tested and reused (e.g. by an export-to-image feature).
class DiagramLayout {
  DiagramLayout._(this.positions, this.edges, this.size, this.initialState);

  static const double nodeRadius = 24.0;
  static const double _columnSpacing = 130.0;
  static const double _rowSpacing = 100.0;
  static const double _padding = 50.0;
  static const double _loopHeight = 50.0;

  final Map<String, Offset> positions;
  final List<DiagramEdge> edges;
  final Size size;
  final String initialState;

  factory DiagramLayout.of(Automata a) {
    final layers = _layers(a);
    final positions = _positions(layers);
    final edges = _edges(a, positions, _layerIndex(layers));

    // Shift everything so the drawing's real extent starts at [_margin].
    final bounds = _bounds(positions, edges, a.initialState);
    final shift = const Offset(_margin, _margin) - bounds.topLeft;
    return DiagramLayout._(
      {for (final e in positions.entries) e.key: e.value + shift},
      [for (final e in edges) e.translate(shift)],
      Size(bounds.width + 2 * _margin, bounds.height + 2 * _margin),
      a.initialState,
    );
  }

  static const double _margin = 12.0;

  /// States grouped into columns by BFS distance from the initial state;
  /// unreachable states go in a final extra column.
  static List<List<String>> _layers(Automata a) {
    final successors = <String, List<String>>{
      for (final q in a.states) q: <String>[],
    };
    for (final t in a.transitions) {
      for (final target in t.qouput) {
        final list = successors.putIfAbsent(t.qinput, () => []);
        if (!list.contains(target)) list.add(target);
      }
    }

    final depth = <String, int>{a.initialState: 0};
    final queue = [a.initialState];
    for (var i = 0; i < queue.length; i++) {
      final q = queue[i];
      for (final next in successors[q] ?? const <String>[]) {
        if (!depth.containsKey(next)) {
          depth[next] = depth[q]! + 1;
          queue.add(next);
        }
      }
    }

    final maxDepth = depth.values.fold(0, math.max);
    final layers = List.generate(maxDepth + 1, (_) => <String>[]);
    for (final q in queue) {
      layers[depth[q]!].add(q);
    }
    final unreachable = [
      for (final q in a.states)
        if (!depth.containsKey(q)) q,
    ];
    if (unreachable.isNotEmpty) layers.add(unreachable);

    // Barycenter ordering: sort each column by the mean row of its
    // predecessors in earlier columns, which removes most edge crossings
    // for the small automata this app produces.
    final predecessors = <String, List<String>>{};
    successors.forEach((from, targets) {
      for (final to in targets) {
        predecessors.putIfAbsent(to, () => []).add(from);
      }
    });
    final row = <String, double>{};
    for (var i = 0; i < layers.first.length; i++) {
      row[layers.first[i]] = i.toDouble();
    }
    for (var l = 1; l < layers.length; l++) {
      final column = layers[l];
      final keys = <String, double>{};
      for (var i = 0; i < column.length; i++) {
        final placed = [
          for (final p in predecessors[column[i]] ?? const <String>[])
            if (row.containsKey(p)) row[p]!,
        ];
        keys[column[i]] = placed.isEmpty
            ? i.toDouble()
            : placed.reduce((x, y) => x + y) / placed.length;
      }
      // Stable sort by barycenter, keeping BFS order on ties.
      final indexed = [for (var i = 0; i < column.length; i++) i];
      indexed.sort((x, y) {
        final c = keys[column[x]]!.compareTo(keys[column[y]]!);
        return c != 0 ? c : x.compareTo(y);
      });
      layers[l] = [for (final i in indexed) column[i]];
      for (var i = 0; i < layers[l].length; i++) {
        row[layers[l][i]] = i.toDouble();
      }
    }
    return layers;
  }

  static Map<String, int> _layerIndex(List<List<String>> layers) => {
        for (var l = 0; l < layers.length; l++)
          for (final q in layers[l]) q: l,
      };

  static int _tallest(List<List<String>> layers) =>
      layers.map((l) => l.length).fold(1, math.max);

  static Map<String, Offset> _positions(List<List<String>> layers) {
    final tallest = _tallest(layers);
    final positions = <String, Offset>{};
    for (var l = 0; l < layers.length; l++) {
      final column = layers[l];
      // Center each column vertically against the tallest one.
      final offset = (tallest - column.length) * _rowSpacing / 2;
      for (var i = 0; i < column.length; i++) {
        positions[column[i]] = Offset(
          _padding + nodeRadius + l * _columnSpacing,
          _padding + _loopHeight + nodeRadius + offset + i * _rowSpacing,
        );
      }
    }
    return positions;
  }

  static List<DiagramEdge> _edges(
    Automata a,
    Map<String, Offset> positions,
    Map<String, int> layerOf,
  ) {
    // Merge parallel transitions, keeping alphabet order in the label.
    final labels = <String, List<String>>{};
    for (final t in a.transitions) {
      for (final to in t.qouput) {
        final letter = t.leter.isEmpty ? 'ε' : t.leter;
        final list = labels.putIfAbsent('${t.qinput}\u0000$to', () => []);
        if (!list.contains(letter)) list.add(letter);
      }
    }
    int letterRank(String l) {
      final i = a.alphabet.indexOf(l == 'ε' ? '' : l);
      return i == -1 ? a.alphabet.length : i;
    }

    final edges = <DiagramEdge>[];
    labels.forEach((key, letters) {
      final parts = key.split('\u0000');
      final from = parts[0], to = parts[1];
      final p = positions[from], q = positions[to];
      if (p == null || q == null) return;
      letters.sort((x, y) => letterRank(x).compareTo(letterRank(y)));
      final label = letters.join(', ');

      if (from == to) {
        edges.add(_loop(from, label, p));
        return;
      }

      final layerGap = layerOf[to]! - layerOf[from]!;
      // Straight only for an edge to the next column; anything else is
      // bent so it doesn't overlap its reverse twin or cut through nodes.
      // The bend grows with the number of columns spanned so several long
      // back-edges from one state fan out instead of stacking.
      final bend = layerGap == 1 ? 0.0 : 26.0 + 22.0 * layerGap.abs();
      edges.add(_edge(from, to, label, p, q, bend));
    });
    return edges;
  }

  /// Bounding box of everything drawn, so long curves and loop labels are
  /// never clipped. Samples each Bézier instead of using its control point,
  /// which lies twice as far out as the curve itself.
  static Rect _bounds(Map<String, Offset> positions, List<DiagramEdge> edges,
      String initialState) {
    const r = nodeRadius;
    const labelMargin = 16.0;
    var bounds = Rect.zero;
    var first = true;
    void include(Rect rect) {
      bounds = first ? rect : bounds.expandToInclude(rect);
      first = false;
    }

    for (final p in positions.values) {
      include(Rect.fromCircle(center: p, radius: r));
    }
    final initial = positions[initialState];
    if (initial != null) {
      include(Rect.fromLTWH(initial.dx - r - initialArrowLength, initial.dy, 1, 1));
    }
    for (final e in edges) {
      for (var i = 0; i <= 10; i++) {
        final t = i / 10;
        final point = e.start * ((1 - t) * (1 - t)) +
            e.control * (2 * t * (1 - t)) +
            e.end * (t * t);
        include(Rect.fromCircle(center: point, radius: 2));
      }
      include(Rect.fromCircle(center: e.labelPosition, radius: labelMargin));
    }
    return bounds;
  }

  static const double initialArrowLength = 34.0;

  static DiagramEdge _loop(String state, String label, Offset c) {
    const r = nodeRadius;
    final start = c + Offset(-r * math.sin(math.pi / 5), -r * math.cos(math.pi / 5));
    final end = c + Offset(r * math.sin(math.pi / 5), -r * math.cos(math.pi / 5));
    final apex = c + const Offset(0, -r - _loopHeight);
    return DiagramEdge(
      from: state,
      to: state,
      label: label,
      start: start,
      control: apex,
      end: end,
      labelPosition: apex + const Offset(0, -2),
    );
  }

  static DiagramEdge _edge(
    String from,
    String to,
    String label,
    Offset p,
    Offset q,
    double bend,
  ) {
    final curved = bend > 0;
    final delta = q - p;
    final distance = delta.distance;
    final direction = delta / distance;
    // Left-hand normal of the travel direction: two opposite edges between
    // the same pair bend to opposite sides automatically.
    final normal = Offset(direction.dy, -direction.dx);
    // A quadratic Bézier's midpoint sits halfway to its control point, so
    // double the offset to make the curve bulge by `bend`.
    final control = (p + q) / 2 + normal * bend * 2;

    Offset towards(Offset from, Offset target) {
      final v = target - from;
      return from + v / v.distance * nodeRadius;
    }

    final start = towards(p, control);
    final end = towards(q, control);
    final mid = start * 0.25 + control * 0.5 + end * 0.25;
    return DiagramEdge(
      from: from,
      to: to,
      label: label,
      start: start,
      control: control,
      end: end,
      // Straight edges: lift the label just off the line.
      labelPosition: curved ? mid : mid + normal * 12,
    );
  }
}
