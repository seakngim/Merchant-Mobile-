import 'dart:convert';
import 'dart:typed_data';

import '../widgets/red_ant_mark_data.dart';

/// Minimal one-page PDF writer — no packages, no server.
///
/// Uses the PDF base-14 fonts (Helvetica, Helvetica-Bold, Courier), which
/// every PDF reader has built in, so nothing is embedded. Those fonts only
/// cover Latin text (WinAnsi), so documents are written in English; other
/// characters are replaced (see [winAnsi]).
///
/// Coordinates are in points from the TOP-left (the writer flips them).
class PdfPage {
  PdfPage({this.width = 420, this.height = 595}); // A5 portrait
  final double width, height;
  final _ops = StringBuffer();

  static const helvetica = 'F1', bold = 'F2', courier = 'F3';

  void rect(double x, double top, double w, double h, int rgb) {
    _ops.writeln('${_rgb(rgb)} rg ${_n(x)} ${_n(height - top - h)} ${_n(w)} ${_n(h)} re f');
  }

  /// Filled rounded rectangle (corner radius [r]).
  void roundRect(double x, double top, double w, double h, double r, int rgb) {
    const k = 0.5523; // bezier circle constant
    final b = height - top - h; // bottom-left in PDF space
    final c = r * k;
    _ops.writeln('${_rgb(rgb)} rg '
        '${_n(x + r)} ${_n(b)} m '
        '${_n(x + w - r)} ${_n(b)} l ${_n(x + w - r + c)} ${_n(b)} ${_n(x + w)} ${_n(b + r - c)} ${_n(x + w)} ${_n(b + r)} c '
        '${_n(x + w)} ${_n(b + h - r)} l ${_n(x + w)} ${_n(b + h - r + c)} ${_n(x + w - r + c)} ${_n(b + h)} ${_n(x + w - r)} ${_n(b + h)} c '
        '${_n(x + r)} ${_n(b + h)} l ${_n(x + r - c)} ${_n(b + h)} ${_n(x)} ${_n(b + h - r + c)} ${_n(x)} ${_n(b + h - r)} c '
        '${_n(x)} ${_n(b + r)} l ${_n(x)} ${_n(b + r - c)} ${_n(x + r - c)} ${_n(b)} ${_n(x + r)} ${_n(b)} c h f');
  }

  /// The Red Ant ant mark (vector, same path as the app logo), [h] points
  /// tall with its top-left at ([x], [top]).
  void antMark(double x, double top, double h, int rgb) {
    final s = h / redAntMarkHeight;
    // Map the y-down artboard into PDF space: scale, flip y, move to (x, top).
    final b = StringBuffer('q ${_n(s)} 0 0 ${_n(-s)} ${_n(x)} ${_n(height - top)} cm ${_rgb(rgb)} rg ');
    for (final c in redAntMarkPath) {
      switch (c[0]) {
        case 0:
          b.write('${_p(c[1])} ${_p(c[2])} m ');
        case 1:
          b.write('${_p(c[1])} ${_p(c[2])} l ');
        case 2:
          b.write('${_p(c[1])} ${_p(c[2])} ${_p(c[3])} ${_p(c[4])} ${_p(c[5])} ${_p(c[6])} c ');
        default:
          b.write('h ');
      }
    }
    b.write('f Q');
    _ops.writeln(b);
  }

  /// White-on-red logo tile like the app header ([RedAntLogoTile]).
  void logoTile(double x, double top, double size, {int tile = 0xB91C1C, int mark = 0xFFFFFF}) {
    roundRect(x, top, size, size, size * 0.25, tile);
    final mh = size * 0.62;
    antMark(x + (size - mh * redAntMarkWidth / redAntMarkHeight) / 2, top + (size - mh) / 2, mh, mark);
  }

  void line(double x1, double top1, double x2, double top2, int rgb, {double width = 0.75, bool dashed = false}) {
    _ops.writeln('${_rgb(rgb)} RG ${_n(width)} w ${dashed ? '[3 2] 0 d' : '[] 0 d'} '
        '${_n(x1)} ${_n(height - top1)} m ${_n(x2)} ${_n(height - top2)} l S');
  }

  /// Text with its baseline at [top].
  void text(double x, double top, String s, {String font = helvetica, double size = 10, int rgb = 0x0F172A}) {
    _ops.writeln('BT /$font ${_n(size)} Tf ${_rgb(rgb)} rg ${_n(x)} ${_n(height - top)} Td (${_escape(winAnsi(s))}) Tj ET');
  }

  /// Right-aligned text ending at [right]. Exact for digits, "$", ".", ",",
  /// "-", "+", space and Courier; other Helvetica glyphs use an average width.
  void textRight(double right, double top, String s, {String font = helvetica, double size = 10, int rgb = 0x0F172A}) {
    text(right - textWidth(s, font: font, size: size), top, s, font: font, size: size, rgb: rgb);
  }

  void textCenter(double cx, double top, String s, {String font = helvetica, double size = 10, int rgb = 0x0F172A}) {
    text(cx - textWidth(s, font: font, size: size) / 2, top, s, font: font, size: size, rgb: rgb);
  }

  /// Glyph widths (1/1000 em) from the Adobe AFM metrics; the same for
  /// Helvetica and Helvetica-Bold for these characters.
  static const _w = {
    '0': 556, '1': 556, '2': 556, '3': 556, '4': 556, '5': 556, '6': 556, '7': 556, '8': 556, '9': 556, //
    r'$': 556, '.': 278, ',': 278, '-': 333, '+': 584, ' ': 278, '(': 333, ')': 333,
  };

  /// Helvetica (regular) letter widths from its AFM, so right-aligned text
  /// like "20 of 23" or "19 Sep" lines up too.
  static const _wHelv = {
    'a': 556, 'b': 556, 'c': 500, 'd': 556, 'e': 556, 'f': 278, 'g': 556, 'h': 556, 'i': 222, 'j': 222, 'k': 500, 'l': 222, 'm': 833, //
    'n': 556, 'o': 556, 'p': 556, 'q': 556, 'r': 333, 's': 500, 't': 278, 'u': 556, 'v': 500, 'w': 722, 'x': 500, 'y': 500, 'z': 500,
    'A': 667, 'B': 667, 'C': 722, 'D': 722, 'E': 667, 'F': 611, 'G': 778, 'H': 722, 'I': 278, 'J': 500, 'K': 667, 'L': 556, 'M': 833,
    'N': 722, 'O': 778, 'P': 667, 'Q': 778, 'R': 722, 'S': 667, 'T': 611, 'U': 722, 'V': 667, 'W': 944, 'X': 667, 'Y': 667, 'Z': 611,
    '%': 889, ':': 278, '/': 278, '\xB7': 278,
  };

  static double textWidth(String s, {String font = helvetica, double size = 10}) {
    final t = winAnsi(s);
    if (font == courier) return t.length * 600 * size / 1000;
    var u = 0.0;
    for (final ch in t.split('')) {
      u += _w[ch] ?? (font == helvetica ? _wHelv[ch] : null) ?? (font == bold ? 611 : 556);
    }
    return u * size / 1000;
  }

  /// The finished PDF file (this one page).
  Uint8List bytes({String title = 'Document'}) => pdfDocument([this], title: title);

  static String _p(double v) => v.toStringAsFixed(3);
  static String _n(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
  static String _rgb(int c) =>
      [(c >> 16) & 0xFF, (c >> 8) & 0xFF, c & 0xFF].map((v) => (v / 255).toStringAsFixed(3)).join(' ');
  static String _escape(String s) => s.replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');
}

/// A PDF file with several pages (all the same size as the first).
Uint8List pdfDocument(List<PdfPage> pages, {String title = 'Document'}) {
  final n = pages.length;
  // Objects: 1 catalog · 2 pages · 3–5 fonts · 6 info · then page + content per page.
  final pageObj = [for (var i = 0; i < n; i++) 7 + i * 2];
  final first = pages.first;
  final objects = <List<int>>[
    latin1.encode('<< /Type /Catalog /Pages 2 0 R >>'),
    latin1.encode('<< /Type /Pages /Kids [${pageObj.map((o) => '$o 0 R').join(' ')}] /Count $n >>'),
    latin1.encode('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>'),
    latin1.encode('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >>'),
    latin1.encode('<< /Type /Font /Subtype /Type1 /BaseFont /Courier /Encoding /WinAnsiEncoding >>'),
    latin1.encode('<< /Title (${PdfPage._escape(winAnsi(title))}) /Producer (Red Ant Merchant) >>'),
  ];
  for (var i = 0; i < n; i++) {
    final p = pages[i];
    final content = latin1.encode(p._ops.toString());
    objects
      ..add(latin1.encode('<< /Type /Page /Parent 2 0 R /MediaBox [0 0 ${PdfPage._n(first.width)} ${PdfPage._n(first.height)}] '
          '/Resources << /Font << /F1 3 0 R /F2 4 0 R /F3 5 0 R >> >> /Contents ${pageObj[i] + 1} 0 R >>'))
      ..add([...latin1.encode('<< /Length ${content.length} >>\nstream\n'), ...content, ...latin1.encode('\nendstream')]);
  }
  final out = BytesBuilder()..add(latin1.encode('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n'));
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(out.length);
    out
      ..add(latin1.encode('${i + 1} 0 obj\n'))
      ..add(objects[i])
      ..add(latin1.encode('\nendobj\n'));
  }
  final xref = out.length;
  final x = StringBuffer('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final o in offsets) {
    x.write('${o.toString().padLeft(10, '0')} 00000 n \n');
  }
  x.write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R /Info 6 0 R >>\nstartxref\n$xref\n%%EOF\n');
  out.add(latin1.encode(x.toString()));
  return out.toBytes();
}

/// Maps text to the WinAnsi (Latin-1 + typographic) set of the base-14
/// fonts. Characters outside it become "?" rather than wrong glyphs.
String winAnsi(String s) {
  const map = {
    '−': '-', // minus sign used by money()
    '–': '\x96', '—': '\x97', '•': '\x95', '‘': '\x91', '’': '\x92',
    '“': '\x93', '”': '\x94', '…': '\x85', '€': '\x80', ' ': ' ',
  };
  final b = StringBuffer();
  for (final r in s.runes) {
    final ch = String.fromCharCode(r);
    if (map.containsKey(ch)) {
      b.write(map[ch]);
    } else if (r < 256) {
      b.write(ch);
    } else {
      b.write('?');
    }
  }
  return b.toString();
}
