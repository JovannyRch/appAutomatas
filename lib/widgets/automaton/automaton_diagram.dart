import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../theme/app_colors.dart';
import 'diagram_layout.dart';

/// State-transition diagram of an [Automata], drawn at its natural size
/// (see [DiagramLayout.size]). Wrap it in [ZoomableAutomatonDiagram] to fit
/// it in a box with pinch-zoom and pan.
class AutomatonDiagram extends StatelessWidget {
  AutomatonDiagram({super.key, required this.automata, this.highlightedState})
      : layout = DiagramLayout.of(automata);

  final Automata automata;
  final DiagramLayout layout;

  /// A state to draw emphasized (e.g. the current state while simulating).
  final String? highlightedState;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Diagrama del autómata con ${automata.states.length} estados',
      child: CustomPaint(
        size: layout.size,
        painter: _DiagramPainter(
          layout: layout,
          finalStates: automata.finalStates.toSet(),
          highlightedState: highlightedState,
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

class _DiagramPainter extends CustomPainter {
  _DiagramPainter({
    required this.layout,
    required this.finalStates,
    this.highlightedState,
  });

  final DiagramLayout layout;
  final Set<String> finalStates;
  final String? highlightedState;

  static const _edgeColor = Color(0xCCFFFFFF);
  static const _fontFamily = 'Source Sans Pro';

  @override
  void paint(Canvas canvas, Size size) {
    final edgePaint = Paint()
      ..color = _edgeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    final arrowPaint = Paint()..color = _edgeColor;

    for (final edge in layout.edges) {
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
      _label(canvas, edge.label, edge.labelPosition);
    }

    _initialArrow(canvas, edgePaint, arrowPaint);

    layout.positions.forEach((state, center) {
      _node(canvas, state, center);
    });
  }

  void _initialArrow(Canvas canvas, Paint line, Paint head) {
    final c = layout.positions[layout.initialState];
    if (c == null) return;
    final tip = c - const Offset(DiagramLayout.nodeRadius, 0);
    final tail = tip - const Offset(DiagramLayout.initialArrowLength, 0);
    final paint = Paint()
      ..color = AppColors.orange
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(tail, tip, paint);
    _arrowHead(canvas, Paint()..color = AppColors.orange, tip, tip - tail);
  }

  void _node(Canvas canvas, String state, Offset center) {
    const r = DiagramLayout.nodeRadius;
    final highlighted = state == highlightedState;
    canvas.drawCircle(
      center,
      r,
      Paint()..color = highlighted ? AppColors.orange : AppColors.navy,
    );
    final ring = Paint()
      ..color = highlighted ? Colors.white : AppColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, r, ring);
    if (finalStates.contains(state)) {
      canvas.drawCircle(center, r - 5, ring);
    }

    final text = _text(state, 15, FontWeight.bold, Colors.white,
        maxWidth: 2 * (r - 6));
    text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
  }

  void _label(Canvas canvas, String label, Offset at) {
    final text = _text(label, 14, FontWeight.w600, Colors.white);
    final box = Rect.fromCenter(
      center: at,
      width: text.width + 10,
      height: text.height + 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(6)),
      Paint()..color = AppColors.navyDark.withValues(alpha: 0.85),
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
          fontFamily: _fontFamily,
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
  bool shouldRepaint(_DiagramPainter old) =>
      old.layout != layout ||
      old.highlightedState != highlightedState ||
      old.finalStates != finalStates;
}
