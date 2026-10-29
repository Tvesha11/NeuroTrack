import 'dart:ui';

final _tokenizer = RegExp(r'[MmLlHhVvCcSsQqZz]|[-+]?(?:\d*\.\d+|\d+\.?)(?:[eE][-+]?\d+)?');
final _command = RegExp(r'^[A-Za-z]$');

/// Parses the subset of SVG path syntax used by our vector marks
/// (M, L, H, V, C, S, Q, Z in absolute and relative forms).
Path parseSvgPath(String data) {
  final tokens = _tokenizer.allMatches(data).map((m) => m.group(0)!).toList();
  final path = Path();
  var i = 0;
  var cmd = '';
  double cx = 0, cy = 0, sx = 0, sy = 0;
  double? lastCx, lastCy;

  double next() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (_command.hasMatch(tokens[i])) {
      cmd = tokens[i++];
    } else if (cmd.isEmpty) {
      throw FormatException('Path data must start with a command', data);
    }
    switch (cmd) {
      case 'M' || 'm':
        final rel = cmd == 'm';
        cx = (rel ? cx : 0) + next();
        cy = (rel ? cy : 0) + next();
        path.moveTo(cx, cy);
        sx = cx;
        sy = cy;
        lastCx = null;
        cmd = rel ? 'l' : 'L';
      case 'L' || 'l':
        final rel = cmd == 'l';
        cx = (rel ? cx : 0) + next();
        cy = (rel ? cy : 0) + next();
        path.lineTo(cx, cy);
        lastCx = null;
      case 'H' || 'h':
        cx = (cmd == 'h' ? cx : 0) + next();
        path.lineTo(cx, cy);
        lastCx = null;
      case 'V' || 'v':
        cy = (cmd == 'v' ? cy : 0) + next();
        path.lineTo(cx, cy);
        lastCx = null;
      case 'C' || 'c':
        final ox = cmd == 'c' ? cx : 0.0;
        final oy = cmd == 'c' ? cy : 0.0;
        final x1 = ox + next(), y1 = oy + next();
        final x2 = ox + next(), y2 = oy + next();
        final x = ox + next(), y = oy + next();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastCx = x2;
        lastCy = y2;
        cx = x;
        cy = y;
      case 'S' || 's':
        final ox = cmd == 's' ? cx : 0.0;
        final oy = cmd == 's' ? cy : 0.0;
        final x1 = lastCx == null ? cx : 2 * cx - lastCx;
        final y1 = lastCy == null || lastCx == null ? cy : 2 * cy - lastCy;
        final x2 = ox + next(), y2 = oy + next();
        final x = ox + next(), y = oy + next();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lastCx = x2;
        lastCy = y2;
        cx = x;
        cy = y;
      case 'Q' || 'q':
        final ox = cmd == 'q' ? cx : 0.0;
        final oy = cmd == 'q' ? cy : 0.0;
        final x1 = ox + next(), y1 = oy + next();
        final x = ox + next(), y = oy + next();
        path.quadraticBezierTo(x1, y1, x, y);
        lastCx = null;
        cx = x;
        cy = y;
      case 'Z' || 'z':
        path.close();
        cx = sx;
        cy = sy;
        lastCx = null;
        cmd = '';
      default:
        throw FormatException('Unsupported path command "$cmd"', data);
    }
  }
  return path;
}
