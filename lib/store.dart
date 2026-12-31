import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef Data = Map<String, dynamic>;

class Book {
  Book(Data d)
    : id = d['id'],
      title = d['title'],
      genre = d['genre'],
      study = d['study'],
      mood = d['mood'],
      tags = List<String>.from(d['tags']),
      summary = d['summary'],
      level = d['level'],
      chapters = [for (final c in d['chapters']) List<String>.from(c)];
  final int id;
  final String title, genre, mood, summary, level;
  final bool study;
  final List<String> tags;
  final List<List<String>> chapters;
  String get author => study ? 'Atelier UMP' : 'Plume UMP';
  int get minutes => (chapters.join().length / 850).ceil();
  String get index =>
      '$title $genre $summary $author $tags $chapters'.toLowerCase();
}

String today() => DateTime.now().toIso8601String().substring(0, 10);
String randomKey() =>
    base64Url.encode(List.generate(32, (_) => Random.secure().nextInt(256)));
Future<String> derive(List<String> v) async => base64.encode(
  await (await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: 600000,
        bits: 256,
      ).deriveKeyFromPassword(
        password: v.first,
        nonce: base64Url.decode(v.last),
      ))
      .extractBytes(),
);

final db = Library();

class Library extends ChangeNotifier {
  late SharedPreferences disk;
  late List<Book> books;
  String? user;
  Data p = {};
  Future<void> init() async {
    books = [
      for (final d in jsonDecode(
        await rootBundle.loadString('assets/books.json'),
      ))
        Book(d),
    ];
    disk = await SharedPreferences.getInstance();
    user = disk.getString('session');
    p = jsonDecode(disk.getString('data:$user') ?? '{}');
  }

  Future<String?> login(String email, String password, String? name) async {
    email = email.toLowerCase().trim();
    if (!RegExp(r'^[^ @]+@[^ @]+\.[^ @]+$').hasMatch(email) ||
        password.length < 8 ||
        name?.trim() == '') {
      return 'Nom requis, e-mail valide et au moins 8 caractères pour le mot de passe.';
    }
    final key = 'login:$email';
    final record = disk.getStringList(key);
    if (name != null && record != null) {
      return 'Ce compte existe déjà sur cet appareil.';
    }
    if (name == null && record == null) {
      return 'Compte introuvable sur cet appareil.';
    }
    final salt = record?.first ?? randomKey();
    final hash = await compute(derive, [password, salt]);
    if (record != null && record.last != hash) {
      return 'Identifiants incorrects.';
    }
    if (record == null) {
      await disk.setString(
        'data:$email',
        jsonEncode({
          'name': name!.trim(),
          'handle': email.split('@').first,
          'new': true,
        }),
      );
      await disk.setStringList(key, [salt, hash]);
    }
    await disk.setString('session', email);
    user = email;
    p = jsonDecode(disk.getString('data:$email')!);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    await disk.remove('session');
    user = null;
    p = {};
    notifyListeners();
  }

  void save([Data changes = const {}]) {
    p.addAll(changes);
    if (user != null) {
      disk.setString('data:$user', jsonEncode(p));
    }
    notifyListeners();
  }

  List list(String key) => p[key] ?? [];
  bool has(String key, Object id) => list(key).contains(id);
  void toggle(String key, Object id) {
    final a = list(key);
    if (!a.remove(id)) {
      a.add(id);
    }
    save({key: a});
  }

  List<Data> get highlights => list('highlights').cast<Data>();
  void highlight(Book book, int chapter, int start, int end) {
    final text = book.chapters[chapter].last;
    if (start < 0 ||
        end > text.length ||
        start >= end ||
        text.substring(start, end).trim().isEmpty) {
      return;
    }
    final others = <Data>[];
    for (final h in highlights) {
      if (h['book'] == book.id &&
          h['chapter'] == chapter &&
          h['start'] < end &&
          h['end'] > start) {
        start = min(start, h['start'] as int);
        end = max(end, h['end'] as int);
      } else {
        others.add(h);
      }
    }
    save({
      'highlights': [
        {
          'book': book.id,
          'chapter': chapter,
          'start': start,
          'end': end,
          'text': text.substring(start, end),
        },
        ...others,
      ],
    });
  }

  void addCard(String deck, String question, String answer) {
    save({
      'cards': [
        ...list('cards'),
        [deck, question, answer],
      ],
    });
  }

  int chapter(Book b) => p['ch${b.id}'] ?? 0;
  double progress(Book b) => has('done', b.id)
      ? 1
      : ((chapter(b) + (p['offset${b.id}'] ?? 0)) / b.chapters.length)
            .toDouble();
  void open(Book b, int n, {double offset = 0}) {
    final h = list('history')
      ..remove(b.id)
      ..insert(0, b.id);
    save({'history': h, 'ch${b.id}': n, 'offset${b.id}': offset});
  }

  List<String> reasons(Book b, [List<String> wanted = const []]) => [
    if (has('likes', b.genre) || wanted.contains(b.genre)) b.genre,
    for (final t in b.tags)
      if (wanted.contains(t)) t,
    if (wanted.contains(b.mood)) b.mood,
    if (p['goal'] == (b.study ? 'Étudier' : 'Lire pour le plaisir'))
      'Votre objectif',
    if (list('history').any((i) => books[i].mood == b.mood))
      'Selon vos lectures',
  ];
  int score(Book b, List<String> wanted) {
    final matches = reasons(b, wanted);
    return (matches.contains(b.genre) ? 30 : 0) +
        b.tags.where(wanted.contains).length * 25 +
        (wanted.contains(b.mood) ? 20 : 0) +
        (matches.contains('Votre objectif') ? 15 : 0) +
        (matches.contains('Selon vos lectures') ? 10 : 0) -
        (has('done', b.id) ? 50 : 0);
  }

  List<Book> ranked([List<String> wanted = const []]) =>
      books.toList()
        ..sort((a, b) => score(b, wanted).compareTo(score(a, wanted)));
  int get remaining => p['end'] == null
      ? p['left'] ?? 1500
      : max(
          0,
          ((p['end'] - DateTime.now().millisecondsSinceEpoch) / 1000).ceil()
              as int,
        );
  void tick() {
    if (user != null && p['end'] != null && remaining == 0) {
      save({
        'end': null,
        'left': p['duration'] ?? 1500,
        if (p['break'] != true)
          'sessions': [
            ...list('sessions'),
            [
              DateTime.fromMillisecondsSinceEpoch(p['end'])
                  .toIso8601String()
                  .substring(0, 10),
              p['duration'] ?? 1500,
            ],
          ],
      });
    }
  }
}
