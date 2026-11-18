/// Limpa HTML vindo das plataformas (descrições coladas de editores,
/// entidades como &#8211; e &nbsp;) para texto simples.
String htmlToText(String html) {
  var s = html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</(p|div|li|h\d)>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
      .replaceAll(RegExp(r'<[^>]+>'), '');
  s = decodeEntities(s);
  return s
      .split('\n')
      .map((l) => l.trim())
      .join('\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

const _named = {
  'amp': '&',
  'lt': '<',
  'gt': '>',
  'quot': '"',
  'apos': "'",
  'nbsp': ' ',
  'ldquo': '“',
  'rdquo': '”',
  'lsquo': '‘',
  'rsquo': '’',
  'ndash': '–',
  'mdash': '—',
  'hellip': '…',
  'deg': '°',
  'ordm': 'º',
  'ordf': 'ª',
};

String decodeEntities(String s) =>
    s.replaceAllMapped(RegExp(r'&(#x?[0-9a-fA-F]+|[a-zA-Z]+);'), (m) {
      final code = m[1]!;
      if (code.startsWith('#x') || code.startsWith('#X')) {
        final n = int.tryParse(code.substring(2), radix: 16);
        return n == null ? m[0]! : String.fromCharCode(n);
      }
      if (code.startsWith('#')) {
        final n = int.tryParse(code.substring(1));
        return n == null ? m[0]! : String.fromCharCode(n);
      }
      return _named[code.toLowerCase()] ?? m[0]!;
    });
