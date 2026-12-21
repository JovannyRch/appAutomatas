import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../theme/app_colors.dart';
import 'diagram_layout.dart';

/// State-transition diagram of an [Automata], drawn at its natural size
/// (see [DiagramLayout.size]). Wrap it in [ZoomableAutomatonDiagram] to fit
/// it in a box with pinch-zoom and pan.
class AutomatonDiagram extends StatelessWidget {
  AutomatonDiagram({
    super.key,
    required this.automata,
    this.highlightedState,
    this.highlightedEdge,
    DiagramLayout? layout,
  }) : layout = layout ?? DiagramLayout.of(automata);

  final Automata automata;

  /// Pass a precomputed layout when redrawing often (e.g. while animating a
  /// simulation) to skip recomputing it on every frame.
  final DiagramLayout layout;

  /// A state to draw emphasized (e.g. the current state while simulating).
  final String? highlightedState;

  /// An edge `(from, to)` to draw emphasized (the transition just taken).
  final (String, String)? highlightedEdge;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Diagrama del autómata con ${automata.states.length} estados',
      child: CustomPaint(
        size: layout.size,
        painter: AutomatonDiagramPainter(
          layout: layout,
          finalStates: automata.finalStates.toSet(),
          highlightedState: highlightedState,
          highlightedEdge: highlightedEdge,
          fontFamily: DefaultTextStyle.of(context).style.fontFamily,
        ),
      ),
    );
  }
}

/// Fits [AutomatonDiagram] inside its parent (scaling down only) and lets
/// the user pinch-zoom and drag it.
class ZoomableAutomatonDiagram extends StatelessWidget {
  const ZoomableAutomatonDiagram({
    super.key,
    required this.automata,
    this.transformationController,
  });

  final Automata automata;
  final TransformationController? transformationController;

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: transformationController,
      minScale: 0.5,
      maxScale: 5.0,
      boundaryMargin: const EdgeInsets.all(80),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AutomatonDiagram(automata: automata),
        ),
      ),
    );
  }
}

/// Paints a [DiagramLayout]. Public so the diagram can also be drawn off
/// screen, e.g. into an image to share (see `diagram_export.dart`).
class AutomatonDiagramPainter extends CustomPainter {
  AutomatonDiagramPainter({
    required this.layout,
    required this.finalStates,
    this.highlightedState,
    this.highlightedEdge,
    this.fontFamily,
  });

  final DiagramLayout layout;
  final Set<String> finalStates;
  final String? highlightedState;
  final (String, String)? highlightedEdge;

  /// The app's text font, so labels match the rest of the UI.
  final String? fontFamily;

  static const _edgeColor = AppColors.line;

  @override
  void paint(Canvas canvas, Size size) {
    final baseEdgePaint = Paint()
      ..color = _edgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final baseArrowPaint = Paint()..color = _edgeColor;

    final highlightPaint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;
    final highlightArrow = Paint()..color = AppColors.accent;

    // Draw the highlighted edge last so it sits on top of the others.
    final edges = [...layout.edges]..sort((a, b) =>
        (_isHighlighted(a) ? 1 : 0).compareTo(_isHighlighted(b) ? 1 : 0));
    for (final edge in edges) {
      final highlighted = _isHighlighted(edge);
      final edgePaint = highlighted ? highlightPaint : baseEdgePaint;
      final arrowPaint = highlighted ? highlightArrow : baseArrowPaint;
      final path = Path()..moveTo(edge.start.dx, edge.start.dy);
      if (edge.isLoop) {
        // Two cubic halves through the apex give a rounder loop than one
        // quadratic would.
        final c = edge.control;
        const w = DiagramLayout.nodeRadius * 0.9;
        path
          ..cubicTo(edge.start.dx - w, edge.start.dy - 25, c.dx - w, c.dy,
              c.dx, c.dy)
          ..cubicTo(c.dx + w, c.dy, edge.end.dx + w, edge.end.dy - 25,
              edge.end.dx, edge.end.dy);
        canvas.drawPath(path, edgePaint);
        _arrowHead(canvas, arrowPaint, edge.end,
            edge.end - Offset(edge.end.dx + w, edge.end.dy - 25));
      } else {
        path.quadraticBezierTo(
            edge.control.dx, edge.control.dy, edge.end.dx, edge.end.dy);
        canvas.drawPath(path, edgePaint);
        _arrowHead(canvas, arrowPaint, edge.end, edge.end - edge.control);
      }
      _label(canvas, edge.label, edge.labelPosition, highlighted: highlighted);
    }

    _initialArrow(canvas);

    layout.positions.forEach((state, center) {
      _node(canvas, state, center);
    });
  }

  void _initialArrow(Canvas canvas) {
    final c = layout.positions[layout.initialState];
    if (c == null) return;
    final tip = c - const Offset(DiagramLayout.nodeRadius, 0);
    final tail = tip - const Offset(DiagramLayout.initialArrowLength, 0);
    final paint = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(tail, tip, paint);
    _arrowHead(canvas, Paint()..color = AppColors.ink, tip, tip - tail);
  }

  void _node(Canvas canvas, String state, Offset center) {
    const r = DiagramLayout.nodeRadius;
    final highlighted = state == highlightedState;
    canvas.drawCircle(
      center,
      r,
      Paint()..color = highlighted ? AppColors.accent : AppColors.canvas,
    );
    final ring = Paint()
      ..color = highlighted ? AppColors.accentDeep : AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, r, ring);
    if (finalStates.contains(state)) {
      canvas.drawCircle(center, r - 5, ring);
    }

    final text = _text(state, 15, FontWeight.w600,
        highlighted ? Colors.white : AppColors.ink,
        maxWidth: 2 * (r - 6));
    text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
  }

  bool _isHighlighted(DiagramEdge e) =>
      highlightedEdge != null &&
      e.from == highlightedEdge!.$1 &&
      e.to == highlightedEdge!.$2;

  void _label(Canvas canvas, String label, Offset at,
      {bool highlighted = false}) {
    final text = _text(label, 14, FontWeight.w600,
        highlighted ? Colors.white : AppColors.body);
    final box = Rect.fromCenter(
      center: at,
      width: text.width + 10,
      height: text.height + 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(6)),
      Paint()
        ..color = highlighted
            ? AppColors.accent
            : AppColors.canvas.withValues(alpha: 0.92),
    );
    text.paint(canvas, at - Offset(text.width / 2, text.height / 2));
  }

  void _arrowHead(Canvas canvas, Paint paint, Offset tip, Offset direction) {
    if (direction.distance == 0) return;
    final angle = math.atan2(direction.dy, direction.dx);
    const length = 11.0, spread = 0.42;
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(tip.dx - length * math.cos(angle - spread),
          tip.dy - length * math.sin(angle - spread))
      ..lineTo(tip.dx - length * math.cos(angle + spread),
          tip.dy - length * math.sin(angle + spread))
      ..close();
    canvas.drawPath(path, paint);
  }

  TextPainter _text(String s, double fontSize, FontWeight weight, Color color,
      {double? maxWidth}) {
    final painter = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: fontFamily,
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth ?? double.infinity);
    return painter;
  }

  @override
  bool shouldRepaint(AutomatonDiagramPainter old) =>
      old.layout != layout ||
      old.highlightedState != highlightedState ||
      old.highlightedEdge != highlightedEdge ||
      old.finalStates != finalStates;
}
