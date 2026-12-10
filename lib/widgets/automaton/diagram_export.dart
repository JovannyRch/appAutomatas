import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../calculadora/conversion_automatas.dart';
import '../../models/automaton_text_export.dart';
import '../../theme/app_colors.dart';
import 'automaton_diagram.dart';
import 'diagram_layout.dart';

/// Renders the full diagram (independent of any on-screen zoom) to a PNG
/// with the app's background and an optional [titulo] header.
Future<Uint8List> renderDiagramPng(
  Automata automata, {
  String? titulo,
  double pixelRatio = 3.0,
}) async {
  final layout = DiagramLayout.of(automata);
  const margen = 24.0;

  TextPainter? cabecera;
  if (titulo != null) {
    cabecera = TextPainter(
      text: TextSpan(
        text: titulo,
        style: const TextStyle(
          fontFamily: 'Source Sans Pro',
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: layout.size.width < 320 ? 320 : layout.size.width);
  }
  final altoCabecera = cabecera == null ? 0.0 : cabecera.height + 12;
  final contenido = cabecera == null || cabecera.width < layout.size.width
      ? layout.size.width
      : cabecera.width;
  final ancho = contenido + 2 * margen;
  final alto = layout.size.height + 2 * margen + altoCabecera;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixelRatio);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, ancho, alto),
    Paint()..color = AppColors.navyDark,
  );
  cabecera?.paint(canvas, const Offset(margen, margen));
  // Center the diagram under a wider header.
  canvas.translate(
      margen + (contenido - layout.size.width) / 2, margen + altoCabecera);
  AutomatonDiagramPainter(
    layout: layout,
    finalStates: automata.finalStates.toSet(),
  ).paint(canvas, layout.size);

  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (ancho * pixelRatio).ceil(),
    (alto * pixelRatio).ceil(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  return bytes!.buffer.asUint8List();
}

/// Opens the system share sheet with the diagram as a PNG and the
/// transition table as text. [origin] anchors the popover on iPad/Mac.
Future<void> shareDiagram(
  BuildContext context,
  Automata automata, {
  String? titulo,
}) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin =
      box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  final png = await renderDiagramPng(automata, titulo: titulo);
  await SharePlus.instance.share(ShareParams(
    files: [XFile.fromData(png, mimeType: 'image/png', name: 'automata.png')],
    fileNameOverrides: const ['automata.png'],
    subject: titulo ?? 'Autómata',
    text: transitionTableText(automata, titulo: titulo),
    sharePositionOrigin: origin,
  ));
}

/// Copies the transition table as aligned plain text and confirms it.
Future<void> copyTransitionTable(
  BuildContext context,
  Automata automata, {
  String? titulo,
}) async {
  await Clipboard.setData(
      ClipboardData(text: transitionTableText(automata, titulo: titulo)));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Tabla de transiciones copiada')),
  );
}
