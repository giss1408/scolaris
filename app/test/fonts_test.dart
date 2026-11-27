import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scolaris/core/session.dart';
import 'package:scolaris/core/theme.dart';
import 'package:scolaris/features/auth/login_page.dart';

import 'helpers.dart';

/// The characters a TrueType font can draw, read from its `cmap` table (formats 4 and 12).
Set<int> glyphs(String path) {
  final d = ByteData.sublistView(File(path).readAsBytesSync());
  var cmap = 0;
  for (var i = 0; i < d.getUint16(4); i++) {
    final entry = 12 + 16 * i;
    if (d.getUint32(entry) == 0x636D6170) cmap = d.getUint32(entry + 8);
  }
  final have = <int>{};
  for (var i = 0; i < d.getUint16(cmap + 2); i++) {
    final sub = cmap + d.getUint32(cmap + 8 + 8 * i);
    final format = d.getUint16(sub);
    if (format == 4) {
      final count = d.getUint16(sub + 6) ~/ 2;
      for (var s = 0; s < count; s++) {
        final end = d.getUint16(sub + 14 + 2 * s), start = d.getUint16(sub + 16 + 2 * count + 2 * s);
        for (var c = start; c <= end; c++) {
          have.add(c);
        }
      }
    } else if (format == 12) {
      for (var g = 0; g < d.getUint32(sub + 12); g++) {
        final entry = sub + 16 + 12 * g;
        for (var c = d.getUint32(entry); c <= d.getUint32(entry + 4); c++) {
          have.add(c);
        }
      }
    }
  }
  return have;
}

void main() {
  // In a browser a character no bundled font has would be fetched from Google's servers, which the site forbids: it shows as an empty box.
  test('every character the app writes is in the bundled font', () {
    final have = glyphs('assets/fonts/Roboto-Regular.ttf');
    final escape = RegExp(r'\\u\{?([0-9a-fA-F]{4,5})\}?');
    final missing = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      var number = 0;
      for (final line in file.readAsLinesSync()) {
        number++;
        final code = line.replaceFirst(RegExp(r'(^|\s)//.*$'), '').replaceAllMapped(escape, (m) => String.fromCharCode(int.parse(m[1]!, radix: 16)));
        for (final c in code.runes) {
          if (c > 127 && c != 0xFEFF && !have.contains(c)) missing.add('${file.path}:$number U+${c.toRadixString(16).toUpperCase()}');
        }
      }
    }
    expect(missing, isEmpty);
  });

  // The browser build asks Google's servers for any text whose style names no bundled font (on a Mac, Material asks for Apple's).
  testWidgets('in the browser every piece of text names the bundled font', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await tester.pumpWidget(ProviderScope(
      overrides: [sessionProvider.overrideWith(() => FakeSession(null))],
      child: MaterialApp(theme: buildTheme(fontFamily: 'Roboto'), home: const LoginPage()),
    ));
    await tester.tap(find.text('Je suis parent'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'secret');
    await tester.pump();
    final other = <String>[];
    void look(RenderObject node) {
      final span = switch (node) { RenderParagraph p => p.text, RenderEditable e => e.text, _ => null };
      if (span != null) {
        final family = span.style?.fontFamily;
        final words = span.toPlainText();
        // Icons are drawn with the icon font, which is bundled too.
        if (words.isNotEmpty && family != 'Roboto' && family != 'MaterialIcons') other.add('$family: $words');
      }
      node.visitChildren(look);
    }

    look(tester.binding.renderViews.single);
    debugDefaultTargetPlatformOverride = null;
    expect(other, isEmpty);
  });
}
