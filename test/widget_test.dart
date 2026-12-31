import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ump_library/main.dart';
import 'package:ump_library/network.dart';
import 'package:ump_library/store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });
  test('Local authentication, restart and account separation', () async {
    await db.init();
    expect(db.books.length, 26);
    for (final b in db.books) {
      expect(b.chapters.length, greaterThan(1));
      expect(
        b.chapters.every((c) => c.length == 2 && c.last.length > 60),
        true,
      );
    }
    final password = randomKey();
    expect(await db.login('test@example.org', password, 'Test'), isNull);
    db.open(db.books.first, 1, offset: .4);
    db.toggle('fav', 0);
    db.save({
      'likes': ['UML'],
    });
    final restore = Library();
    await restore.init();
    expect(restore.chapter(db.books.first), 1);
    expect(restore.has('fav', 0), true);
    expect(restore.ranked().first.genre, 'UML');
    await db.logout();
    expect(db.user, isNull);
    expect(await db.login('test@example.org', randomKey(), null), isNotNull);
    expect(await db.login('test@example.org', password, null), isNull);
    expect(db.progress(db.books.first), closeTo(1.4 / 3, .001));
    await db.logout();
    expect(await db.login('other@example.org', password, 'Autre'), isNull);
    expect(db.list('fav'), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 3)));
  testWidgets('Accueil, navigation, recherche, fiche, lecture et thème', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    const capture = bool.fromEnvironment('SHOTS');
    if (capture) {
      await t.runAsync(() async {
        for (final f in [
          ('Roboto', "${Platform.environment['WINDIR']}/Fonts/arial.ttf"),
          ('serif', "${Platform.environment['WINDIR']}/Fonts/georgia.ttf"),
          ('MaterialIcons', 'materialicons-regular.otf'),
        ]) {
          final path = f.$2.contains(':')
              ? f.$2
              : "${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/${f.$2}";
          final loader = FontLoader(f.$1)
            ..addFont(
              File(path).readAsBytes().then((v) => ByteData.sublistView(v)),
            );
          await loader.load();
        }
      });
    }
    Future<void> shot(String name) async {
      if (!capture) return;
      await t.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()
                as RenderRepaintBoundary;
        final image = await render.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await Directory('docs').create();
        await File('docs/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await t.runAsync(db.init);
    await t.pumpWidget(
      RepaintBoundary(key: boundary, child: const LibraryApp()),
    );
    await t.pumpAndSettle();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pumpAndSettle();
    await shot('connexion');
    expect(find.text('Créer mon compte'), findsOneWidget);
    db.user = 'demo@example.org';
    db.save({
      'name': 'Nour',
      'handle': 'nour',
      'goal': 'Les deux',
      'likes': ['Fantasy', 'Mystère', 'Romance'],
    });
    await t.pumpAndSettle();
    expect(find.text('Bonjour, Nour'), findsOneWidget);
    await shot('accueil');
    Future<void> tap(Finder f) async {
      await t.tap(f.first);
      await t.pumpAndSettle();
    }

    await tap(find.byIcon(Icons.travel_explore));
    await shot('explorer');
    await t.enterText(find.byType(TextField).first, 'royaume');
    await t.pumpAndSettle();
    await tap(find.byIcon(Icons.favorite_border));
    expect(db.has('fav', 0), true);
    await tap(find.text('Le royaume des oubliés'));
    await tap(find.text('Lire maintenant'));
    await shot('lecture');
    await tap(find.text('Chapitre suivant'));
    expect(db.chapter(db.books.first), 1);
    await tap(find.byIcon(Icons.bookmark_outline));
    expect(db.has('marks0', 1), true);
    await tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await tap(find.byIcon(Icons.forum_outlined));
    await shot('salons');
    await tap(find.text('Créer un salon'));
    expect(find.text('Nom du salon'), findsOneWidget);
    await tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await tap(find.byIcon(Icons.bookmarks_outlined));
    expect(find.text('Ma bibliothèque'), findsWidgets);
    await tap(find.byIcon(Icons.person_outline));
    await tap(find.byType(Switch));
    expect(db.p['light'], true);
    await tap(find.byIcon(Icons.home_outlined));
    await tap(find.text('Focus'));
    await tap(find.text('Démarrer'));
    expect(db.p['end'], isNotNull);
    await tap(find.text('Pause'));
    expect(db.p['end'], isNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    final room = Room('Nour');
    await t.runAsync(
      () => room.create({
        'name': 'Atelier',
        'topic': 'Géométrie',
        'type': 'Études',
        'desc': '',
        'public': false,
        'cap': 4,
      }, address: '127.0.0.1'),
    );
    await t.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: MaterialApp(theme: palette(false), home: Session(room)),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Bonjour !');
    await tap(find.byIcon(Icons.send));
    expect(room.messages.single['text'], 'Bonjour !');
    await tap(find.text('Tableau'));
    final canvas = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is Sketch,
    );
    await t.drag(canvas, const Offset(0, 100));
    await t.pumpAndSettle();
    expect(room.strokes.length, 1);
    await tap(find.byIcon(Icons.undo));
    expect(room.strokes, isEmpty);
    await tap(find.byIcon(Icons.redo));
    expect(room.strokes.length, 1);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
  });
}
