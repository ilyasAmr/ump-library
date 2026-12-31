import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ump_library/main.dart';
import 'package:ump_library/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({'session': 'reader@example.org'});
    await db.init();
  });
  testWidgets('Long press saves a reader highlight and removal can be undone', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(theme: palette(false), home: Reader(db.books.first)),
    );
    await t.pumpAndSettle();
    final start = t.getTopLeft(find.byType(SelectableText));
    await t.longPressAt(start + const Offset(15, 16));
    await t.pumpAndSettle();
    await t.tap(find.text('Surligner'));
    await t.pumpAndSettle();
    expect(db.highlights, hasLength(1));
    await t.pumpWidget(
      MaterialApp(key: const ValueKey('notes'), home: const Notes()),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Retirer le surlignage'));
    await t.pumpAndSettle();
    expect(db.highlights, isEmpty);
    await t.tap(find.text('Annuler'));
    await t.pumpAndSettle();
    expect(db.highlights, hasLength(1));
  });
  test(
    'Overlapping marks merge and reload without changing chapter text',
    () async {
      final book = db.books.first;
      final text = book.chapters.first.last;
      db.highlight(book, 0, 4, 16);
      db.highlight(book, 0, 0, 8);
      db.highlight(book, 0, 0, 0);
      db.highlight(book, 0, 25, 29);
      expect(db.highlights, hasLength(2));
      expect(markedText(book, 0).toPlainText(), text);
      final restored = Library();
      await restored.init();
      expect(restored.highlights.last['text'], text.substring(0, 16));
      await db.logout();
      expect(db.highlights, isEmpty);
    },
  );
  testWidgets(
    'Create a card from a passage, reveal, retry and persist progress',
    (t) async {
      db.highlight(db.books.first, 0, 0, 21);
      await t.pumpWidget(
        MaterialApp(theme: palette(false), home: const Notes()),
      );
      Future<void> tap(String title) async {
        await t.tap(find.text(title));
        await t.pumpAndSettle();
      }

      await tap('Créer une fiche');
      await t.enterText(find.byType(EditableText), 'Que se passe-t-il ?');
      await tap('Valider');
      final answer = db.highlights.single['text'];
      await t.pumpWidget(
        MaterialApp(
          key: const ValueKey('study'),
          theme: palette(false),
          home: const Cards(),
        ),
      );
      await t.pumpAndSettle();
      await tap('Tout réviser');
      expect(find.text(answer), findsNothing);
      await tap('Voir la réponse');
      expect(find.text(answer), findsOneWidget);
      await tap('À retravailler');
      await tap('Reprendre les erreurs');
      await tap('Voir la réponse');
      await tap('Je savais');
      await tap('Retour aux fiches');
      expect(find.text('1 / 1 acquises'), findsOneWidget);
      final restored = Library();
      await t.runAsync(restored.init);
      expect(restored.has('learned', 0), true);
      expect(restored.list('cards').single[2], answer);
    },
  );
}
