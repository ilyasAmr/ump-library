part of 'main.dart';

String durationText(int t) =>
    '${(t ~/ 60).toString().padLeft(2, '0')}:${(t % 60).toString().padLeft(2, '0')}';
int studied([bool daily = false]) =>
    db
        .list('sessions')
        .where((v) => !daily || v[0] == today())
        .fold<int>(0, (sum, v) => sum + (v[1] as int)) ~/
    60;
Widget goals(BuildContext c) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    for (final a in [
      ('Lecture', (db.p['read:${today()}'] ?? 0) ~/ 60, 'readGoal', 10),
      ('Étude', studied(true), 'studyGoal', 25),
    ]) ...[
      Row(
        children: [
          Expanded(
            child: Text('${a.$1} · ${a.$2} / ${db.p[a.$3] ?? a.$4} min'),
          ),
          IconButton(
            tooltip: 'Modifier',
            onPressed: () async {
              final v = int.tryParse(await ask(c, 'Objectif en minutes') ?? '');
              if (v != null && v > 0 && v <= 1440) {
                db.save({a.$3: v});
              } else if (c.mounted) {
                notice(c, 'Choisissez entre 1 et 1 440 minutes.');
              }
            },
            icon: const Icon(Icons.edit_outlined, size: 17),
          ),
        ],
      ),
      meter(min(1.0, a.$2 / (db.p[a.$3] ?? a.$4))),
    ],
  ],
);

class FocusPage extends StatelessWidget {
  const FocusPage({super.key});
  @override
  Widget build(BuildContext c) => StreamBuilder(
    stream: Stream.periodic(const Duration(seconds: 1), (i) => i),
    builder: (c, s) => ListenableBuilder(
      listenable: db,
      builder: (c, _) {
        final duration = db.p['duration'] ?? 1500;
        final running = db.p['end'] != null;
        void reset(int seconds, bool rest) => db.save({
          'duration': seconds,
          'left': seconds,
          'end': null,
          'break': rest,
        });
        return page('Focus', [
          Center(
            child: Text(db.p['break'] == true ? 'PAUSE' : 'CONCENTRATION'),
          ),
          gap(20),
          Center(
            child: SizedBox.square(
              dimension: 212,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CircularProgressIndicator(
                      value: db.remaining / duration,
                      backgroundColor: Theme.of(c)
                          .colorScheme
                          .surfaceContainerHighest,
                      strokeWidth: 9,
                    ),
                  ),
                  heading(durationText(db.remaining), 45),
                ],
              ),
            ),
          ),
          gap(26),
          FilledButton(
            onPressed: () => db.save(
              running
                  ? {'left': db.remaining, 'end': null}
                  : {
                      'end':
                          DateTime.now().millisecondsSinceEpoch +
                          1000 * db.remaining,
                    },
            ),
            child: Text(
              running
                  ? 'Pause'
                  : db.remaining == duration
                  ? 'Démarrer'
                  : 'Reprendre',
            ),
          ),
          TextButton(
            onPressed: () => reset(duration, db.p['break'] == true),
            child: const Text('Réinitialiser'),
          ),
          if (!running) ...[
            choices(
              ['Focus 25', 'Pause 5', 'Pause 15'],
              [],
              (s) => reset(
                int.parse(s.split(' ').last) * 60,
                s.startsWith('Pause'),
              ),
            ),
            OutlinedButton(
              onPressed: () async {
                final n = int.tryParse(
                  await ask(c, 'Focus · 1 à 180 minutes') ?? '',
                );
                if (n != null && n > 0 && n <= 180) {
                  reset(n * 60, false);
                } else if (c.mounted) {
                  notice(c, 'Durée invalide');
                }
              },
              child: const Text('Durée personnalisée'),
            ),
          ],
          section('Sessions terminées'),
          if (db.list('sessions').isEmpty)
            const Text('Votre première séance apparaîtra ici.'),
          for (final t in db.list('sessions').reversed)
            ListTile(title: Text(t[0]), trailing: Text('${t[1] ~/ 60} min')),
        ]);
      },
    ),
  );
}

int streak() {
  int n = 0;
  var day = DateTime.now();
  while (db.has('days', day.toIso8601String().substring(0, 10))) {
    n++;
    day = day.subtract(const Duration(days: 1));
  }
  return n;
}

class Profile extends StatelessWidget {
  const Profile({super.key});
  @override
  Widget build(BuildContext c) {
    final p = db.p;
    final finished = db.list('done').length;
    final badges = [
      if (finished > 0) 'Première lecture',
      if (finished >= 5) 'Bibliophile',
      if (db.list('history').length >= 3) 'Explorateur',
      if (studied() > 0) 'Étudiant assidu',
      if ((p['created'] ?? 0) > 0) 'Créateur de salon',
    ];
    return flow([
      heading('Profil', 28),
      gap(18),
      Center(
        child: CircleAvatar(
          radius: 40,
          backgroundColor: lavender,
          foregroundColor: ink,
          child: Icon(avatars[p['avatar'] ?? 0], size: 38),
        ),
      ),
      gap(12),
      Center(child: heading(p['name'])),
      Center(child: Text('@${p['handle']} · ${p['goal']}')),
      gap(12),
      tile(
        Icons.tune,
        'Personnaliser',
        db.list('likes').join(' • '),
        () => go(c, const Preferences()),
      ),
      SwitchListTile(
        title: const Text('Mode clair'),
        value: p['light'] == true,
        onChanged: (v) => db.save({'light': v}),
      ),
      if (db.onlineAccount) const CloudBackup(),
      section('Mon activité'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final a in [
            '$finished livres terminés',
            '${db.list('fav').length} favoris',
            '${(p['read'] ?? 0) ~/ 60} min de lecture',
            '${studied()} min de focus',
            '${streak()} j consécutifs',
            '${db.list('sessions').length} séances',
          ])
            Chip(label: Text(a)),
        ],
      ),
      if (badges.isNotEmpty) ...[
        section('Distinctions'),
        for (final b in badges)
          ListTile(
            leading: const Icon(Icons.workspace_premium),
            title: Text(b),
          ),
      ],
      section('Objectifs'),
      goals(c),
      section('Outils'),
      tile(
        Icons.timer_outlined,
        'Mode focus',
        'Minuteur et historique',
        () => go(c, const FocusPage()),
      ),
      tile(
        Icons.style_outlined,
        'Fiches mémoire',
        'Questions et réponses',
        () => go(c, const Cards()),
      ),
      tile(
        Icons.event_note,
        'Plan de révision',
        'Préparer un examen',
        () => go(c, const Exam()),
      ),
      OutlinedButton(onPressed: db.logout, child: const Text('Se déconnecter')),
    ]);
  }
}

class CloudBackup extends StatefulWidget {
  const CloudBackup({super.key});
  @override
  State<CloudBackup> createState() => _CloudBackup();
}

class _CloudBackup extends State<CloudBackup> {
  bool busy = false;
  Future<void> sync(bool download) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(
          download ? 'Restaurer la sauvegarde ?' : 'Sauvegarder en ligne ?',
        ),
        content: Text(
          download
              ? 'Remplace les données de ce profil sur cet appareil par la dernière copie en ligne.'
              : 'Votre profil, vos notes, lectures et révisions remplaceront la copie en ligne de ce compte.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Continuer'),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    setState(() => busy = true);
    try {
      await db.syncProfile(download: download);
      if (mounted) {
        notice(context, download ? 'Profil restauré' : 'Sauvegarde confirmée');
      }
    } catch (e) {
      if (mounted) notice(context, LibraryCloud.message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      section('Sauvegarde Firebase'),
      const Text(
        'Vos changements restent sur cet appareil jusqu’à la prochaine sauvegarde manuelle.',
      ),
      if (busy)
        const LinearProgressIndicator()
      else
        Wrap(
          children: [
            TextButton.icon(
              onPressed: () => sync(false),
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Sauvegarder'),
            ),
            TextButton.icon(
              onPressed: () => sync(true),
              icon: const Icon(Icons.cloud_download_outlined),
              label: const Text('Restaurer'),
            ),
          ],
        ),
    ],
  );
}

class Cards extends StatelessWidget {
  const Cards({super.key});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: db,
    builder: (c, _) => page('Fiches mémoire', [
      FilledButton(
        onPressed: () async {
          final deck = await ask(c, 'Nom du paquet');
          if (deck == null || !c.mounted) return;
          final q = await ask(c, 'Question');
          if (q == null || !c.mounted) return;
          final a = await ask(c, 'Réponse');
          if (a != null) {
            db.addCard(deck, q, a);
          }
        },
        child: const Text('Ajouter une fiche'),
      ),
      if (db.list('cards').isEmpty) ...[
        gap(22),
        const Text(
          'Ajoutez une question ou transformez un passage surligné en fiche depuis votre carnet.',
        ),
      ],
      for (final deck in db.list('cards').map((e) => e[0]).toSet()) ...[
        section(deck),
        DeckSummary(deck),
        for (final (i, card) in db.list('cards').indexed)
          if (card[0] == deck)
            ExpansionTile(
              title: Text(card[1]),
              children: [
                Text(card[2]),
                CheckboxListTile(
                  title: const Text('Acquise'),
                  value: db.has('learned', i),
                  onChanged: (_) => db.toggle('learned', i),
                ),
              ],
            ),
      ],
    ]),
  );
}

class DeckSummary extends StatelessWidget {
  const DeckSummary(this.deck, {super.key});
  final String deck;
  @override
  Widget build(BuildContext c) {
    final ids = [
      for (final (i, card) in db.list('cards').indexed)
        if (card[0] == deck) i,
    ];
    final due = ids.where((i) => !db.has('learned', i)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${ids.length - due.length} / ${ids.length} acquises'),
        gap(8),
        meter(1 - due.length / ids.length),
        gap(12),
        Wrap(
          spacing: 8,
          children: [
            FilledButton.tonal(
              onPressed: () => go(c, Review(deck, ids)),
              child: const Text('Tout réviser'),
            ),
            if (due.isNotEmpty && due.length != ids.length)
              TextButton(
                onPressed: () => go(c, Review(deck, due)),
                child: Text('À revoir (${due.length})'),
              ),
          ],
        ),
      ],
    );
  }
}

class Review extends StatefulWidget {
  const Review(this.deck, this.ids, {super.key});
  final String deck;
  final List<int> ids;
  @override
  State<Review> createState() => _Review();
}

class _Review extends State<Review> {
  late List<int> queue = [...widget.ids]..shuffle();
  int pos = 0;
  bool shown = false;
  final missed = <int>[];
  void grade(bool known) {
    final id = queue[pos];
    if (db.has('learned', id) != known) db.toggle('learned', id);
    setState(() {
      if (!known) missed.add(id);
      shown = false;
      pos++;
    });
  }

  @override
  Widget build(BuildContext c) {
    if (pos == queue.length) {
      return page(widget.deck, [
        const Icon(Icons.task_alt, size: 60),
        gap(20),
        heading('Tour terminé'),
        gap(12),
        Text(
          '${queue.length - missed.length} bonne(s) réponse(s) sur ${queue.length}',
        ),
        gap(20),
        if (missed.isNotEmpty)
          FilledButton(
            onPressed: () => setState(() {
              queue = [...missed]..shuffle();
              missed.clear();
              pos = 0;
            }),
            child: const Text('Reprendre les erreurs'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Retour aux fiches'),
        ),
      ]);
    }
    final card = db.list('cards')[queue[pos]];
    return page(widget.deck, [
      Text('Fiche ${pos + 1} sur ${queue.length}'),
      gap(10),
      meter(pos / queue.length),
      gap(28),
      heading(card[1], 26),
      gap(24),
      if (!shown)
        FilledButton(
          onPressed: () => setState(() => shown = true),
          child: const Text('Voir la réponse'),
        )
      else ...[
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              card[2],
              style: const TextStyle(fontSize: 18, height: 1.55),
            ),
          ),
        ),
        gap(16),
        FilledButton(
          onPressed: () => grade(true),
          child: const Text('Je savais'),
        ),
        TextButton(
          onPressed: () => grade(false),
          child: const Text('À retravailler'),
        ),
      ],
    ]);
  }
}

class Exam extends StatefulWidget {
  const Exam({super.key});
  @override
  State<Exam> createState() => _Exam();
}

class _Exam extends State<Exam> {
  String subject = '', topics = '', hours = '', level = 'Débutant';
  DateTime? date;
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: db,
    builder: (c, _) => page('Plan de révision', [
      for (final key in [
        'Matière',
        'Chapitres séparés par des virgules',
        'Heures disponibles par jour',
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            decoration: field(key),
            onChanged: (s) {
              if (key == 'Matière') {
                subject = s;
              } else if (key.startsWith('C')) {
                topics = s;
              } else {
                hours = s;
              }
            },
          ),
        ),
      choices(
        ['Débutant', 'Avancé'],
        [level],
        (s) => setState(() => level = s),
      ),
      OutlinedButton(
        onPressed: () async {
          final d = await showDatePicker(
            context: c,
            firstDate: DateTime.now().add(const Duration(days: 1)),
            lastDate: DateTime.now().add(const Duration(days: 366)),
          );
          if (mounted) setState(() => date = d);
        },
        child: Text(date?.toString().split(' ').first ?? 'Date de l’examen'),
      ),
      FilledButton(
        onPressed: () {
          final list = topics
              .split(',')
              .map((e) => e.trim())
              .where((s) => s.isNotEmpty)
              .toList();
          final h = int.tryParse(hours) ?? 0;
          if (date == null ||
              subject.trim().isEmpty ||
              list.isEmpty ||
              h < 1 ||
              h > 12) {
            notice(c, 'Complétez les champs avec 1 à 12 h par jour.');
            return;
          }
          final now = DateTime.parse(today()),
              days = date!.difference(DateTime.parse(today())).inDays;
          final count = min(days, list.length * 2);
          final slots = max(count, list.length);
          if (h * 60 * count < slots * 10) {
            notice(c, 'Réduisez le nombre de chapitres ou augmentez la durée.');
            return;
          }
          db.save({
            'subject': subject,
            'checked': [],
            'plan': [
              for (int i = 0; i < slots; i++)
                '${now.add(Duration(days: i * days ~/ slots)).toString().split(' ').first} · ${h * 60 ~/ (slots / count).ceil()} min\n${i >= list.length
                    ? 'Rappel actif'
                    : level == 'Débutant'
                    ? 'Cours et exemple'
                    : 'Exercice'} · ${list[i % list.length]}',
            ],
          });
        },
        child: const Text('Générer et remplacer le plan'),
      ),
      if (db.p['subject'] != null) ...[
        section(db.p['subject']),
        for (final (i, t) in db.list('plan').indexed)
          CheckboxListTile(
            title: Text(t),
            value: db.has('checked', i),
            onChanged: (_) => db.toggle('checked', i),
          ),
        for (final b in db.books.where(
          (b) =>
              b.study &&
              b.index.contains(db.p['subject'].toString().toLowerCase()),
        ))
          rowBook(c, b),
      ],
    ]),
  );
}
