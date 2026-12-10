/// A problem in a regular expression typed by the user, with the index
/// (in the original text) of the character to point at.
class RegexError implements Exception {
  const RegexError(this.mensaje, this.posicion);

  final String mensaje;

  /// Index into the text as typed (spaces included), or `null` when the
  /// problem isn't tied to one character (e.g. an empty expression).
  final int? posicion;

  @override
  String toString() => 'RegexError($mensaje @ $posicion)';
}

/// Symbols are letters or digits; everything else must be an operator.
final _simbolo = RegExp(r'^[\p{L}\p{N}]$', unicode: true);

/// Removes the whitespace the validator ignores, giving the text the
/// conversion pipeline should receive.
String normalizarExpresion(String texto) =>
    texto.replaceAll(RegExp(r'\s'), '');

/// Checks [texto] in the app's syntax (`+` union, `.` concatenation, `*`
/// Kleene star, parentheses, implicit concatenation) and returns the first
/// problem, or `null` when the conversion pipeline can handle it.
///
/// Whitespace is ignored. The engine itself fails with a bare RangeError
/// on most of these inputs, and worse, silently treats spaces, `|` or `ε`
/// as alphabet symbols, so this must run before it.
RegexError? validarExpresion(String texto) {
  // What the last non-space character was.
  String? previo; // null = start of expression
  int? posPrevio;
  final abiertos = <int>[];

  for (var i = 0; i < texto.length; i++) {
    final c = texto[i];
    if (c.trim().isEmpty) continue;

    if (c == 'ε' || c == 'λ') {
      // Greek letters, so the symbol rule below would accept them as
      // ordinary symbols; students mean the empty string.
      return RegexError(_caracterInvalido(c), i);
    } else if (_simbolo.hasMatch(c)) {
      // Always fine: implicit concatenation covers "ab", ")a", "*a".
    } else if (c == '(') {
      abiertos.add(i);
    } else if (c == ')') {
      if (abiertos.isEmpty) {
        return RegexError(
            "Este ')' no tiene un '(' que lo abra.", i);
      }
      if (previo == '(') {
        return RegexError(
            "Paréntesis vacíos: escribe algo dentro de '()'.", i);
      }
      if (previo == '+' || previo == '.') {
        return RegexError(
            "Falta un operando después de '$previo'.", posPrevio);
      }
      abiertos.removeLast();
    } else if (c == '*') {
      if (previo == null || previo == '(' || previo == '+' || previo == '.') {
        return RegexError(
            "'*' necesita algo antes, por ejemplo a* o (ab)*.", i);
      }
    } else if (c == '+' || c == '.') {
      final nombre = c == '+' ? 'la unión' : 'la concatenación';
      if (previo == null || previo == '(') {
        return RegexError("Falta un operando antes de '$c' ($nombre).", i);
      }
      if (previo == '+' || previo == '.') {
        return RegexError(
            "Dos operadores seguidos: '$previo$c'. Falta un operando entre ellos.",
            i);
      }
    } else {
      return RegexError(_caracterInvalido(c), i);
    }
    previo = c;
    posPrevio = i;
  }

  if (previo == null) {
    return const RegexError('Escribe una expresión regular.', null);
  }
  if (previo == '+' || previo == '.') {
    return RegexError("Falta un operando después de '$previo'.", posPrevio);
  }
  if (abiertos.isNotEmpty) {
    return RegexError(
        "Falta cerrar este '(' con ')'.", abiertos.last);
  }
  return null;
}

String _caracterInvalido(String c) {
  switch (c) {
    case '|':
      return "Usa '+' para la unión en lugar de '|'.";
    case 'ε':
    case 'λ':
      return "'$c' no se escribe directamente; la cadena vacía se obtiene "
          'con *, por ejemplo a* ya la incluye.';
    case '?':
      return "'?' no está disponible. Solo se usan los operadores +, . y *.";
    case '[':
    case ']':
    case '{':
    case '}':
      return "'$c' no está disponible: usa ( ) para agrupar.";
    default:
      return "'$c' no es válido. Los símbolos deben ser letras o números.";
  }
}
