part of 'main.dart';

class Home extends StatelessWidget {
  final VoidCallback rooms;
  const Home(this.rooms, {super.key});
  @override
  Widget build(BuildContext c) {
    final picks = db.ranked(),
        history = db.list('history').where((i) => !db.has('done', i));
    final b = history.isEmpty ? picks.first : db.books[history.first];
    return flow([
      Row(
        children: [
          const Icon(Icons.auto_stories, color: gold),
          gap(10),
          heading('UMP Library', 20),
          const Spacer(),
          IconButton(
            tooltip: 'Apparence',
            onPressed: () => db.save({'light': db.p['light'] != true}),
            icon: Icon(
              db.p['light'] == true
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
            ),
          ),
        ],
      ),
      gap(20),
      heading('Bonjour, ${db.p['name']}', 28),
      gap(6),
      Text('Votre parenthèse du jour', style: TextStyle(color: accent(c))),
      gap(17),
      InkWell(
        onTap: () => go(c, Reader(b)),
        child: Night(
          title: b.title,
          subtitle: history.isEmpty
              ? 'Commencer la lecture  →'
              : 'Reprendre  ·  ${(db.progress(b) * 100).round()} %  →',
        ),
      ),
      gap(14),
      Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: () => go(c, const FocusPage()),
              icon: const Icon(Icons.timelapse),
              label: const Text('Focus'),
            ),
          ),
          gap(9),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: () => go(c, const Blind()),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Surprise'),
            ),
          ),
        ],
      ),
      section('Pour vous'),
      rail(c, picks.take(6)),
      section('Salons sur ce réseau'),
      ListenableBuilder(
        listenable: lobby,
        builder: (_, x) => tile(
          Icons.forum,
          'Rejoindre un salon',
          '${lobby.found.length} salon(s) public(s) détecté(s)',
          rooms,
        ),
      ),
      section('Objectif du jour'),
      goals(c),
      section('Découverte du jour'),
      rowBook(
        c,
        db.books[DateTime.now().difference(DateTime(2024)).inDays %
            db.books.length],
      ),
      section('Pour vos études'),
      rail(c, picks.where((b) => b.study).take(6)),
      section('Derniers ajouts'),
      rail(c, db.books.reversed.take(5)),
    ]);
  }
}

class FinderPage extends StatefulWidget {
  const FinderPage({super.key});
  @override
  State<FinderPage> createState() => _FinderPage();
}

class _FinderPage extends State<FinderPage> {
  String goal = 'Les deux', level = 'Tous';
  final wants = <String>[];
  double minutes = 5;
  bool results = false;
  @override
  Widget build(BuildContext c) {
    final pool = db.books.where(
      (b) => goal == 'Les deux' || b.study == (goal == 'Étudier'),
    );
    final matches = db
        .ranked(wants)
        .where(
          (b) =>
              pool.contains(b) &&
              b.minutes <= minutes &&
              (level == 'Tous' || level == b.level),
        );
    return page(
      'Trouver ma lecture',
      results
          ? [
              OutlinedButton(
                onPressed: () => setState(() => results = false),
                child: const Text('Ajuster mes réponses'),
              ),
              section('Votre sélection'),
              if (matches.isEmpty)
                const Text('Essayez un autre niveau ou une durée plus longue.'),
              for (final b in matches.take(6))
                rowBook(
                  c,
                  b,
                  sub: [
                    ...db.reasons(b, wants),
                    b.level,
                    '${b.minutes} min',
                  ].join(' · '),
                ),
            ]
          : [
              heading('Quelle envie aujourd’hui ?'),
              choices(
                ['Étudier', 'Se divertir', 'Les deux'],
                [goal],
                (s) => setState(() {
                  goal = s;
                  wants.clear();
                }),
              ),
              section('Temps disponible · ${minutes.round()} min'),
              Slider(
                value: minutes,
                min: 1,
                max: 5,
                divisions: 4,
                onChanged: (v) => setState(() => minutes = v),
              ),
              section('Quel niveau ?'),
              choices(
                ['Tous', 'Accessible', 'Intermédiaire'],
                [level],
                (s) => setState(() => level = s),
              ),
              for (final group in [
                ('Ambiance', pool.map((b) => b.mood)),
                ('Matières et genres', pool.map((b) => b.genre)),
                ('Thèmes', pool.expand((b) => b.tags)),
              ])
                if (group.$2.isNotEmpty) ...[
                  section(group.$1),
                  choices(
                    group.$2,
                    wants,
                    (s) => setState(() {
                      if (!wants.remove(s)) wants.add(s);
                    }),
                  ),
                ],
              FilledButton(
                onPressed: () => setState(() => results = true),
                child: const Text('Voir mes recommandations'),
              ),
            ],
    );
  }
}

class Explorer extends StatefulWidget {
  const Explorer({super.key});
  @override
  State<Explorer> createState() => _Explorer();
}

class _Explorer extends State<Explorer> {
  String query = '', mode = 'Tous', order = 'Pour vous';
  final selected = <String>[];
  void toggle(String s) => setState(() {
    if (!selected.remove(s)) selected.add(s);
  });
  @override
  Widget build(BuildContext c) {
    final results = db
        .ranked(selected)
        .where(
          (b) =>
              b.index.contains(query) &&
              (mode == 'Tous' || b.study == (mode == 'Étudier')) &&
              selected.every(
                [
                  b.genre,
                  b.level,
                  b.mood,
                  ...b.tags,
                  '${b.minutes} min',
                ].contains,
              ),
        )
        .toList();
    if (order == 'A – Z') results.sort((a, b) => a.title.compareTo(b.title));
    if (order == 'Durée') {
      results.sort((a, b) => a.minutes.compareTo(b.minutes));
    }
    return flow([
      Row(
        children: [
          Expanded(child: heading('Explorer', 30)),
          IconButton.filledTonal(
            tooltip: 'Trouver ma lecture',
            onPressed: () => go(c, const FinderPage()),
            icon: const Icon(Icons.auto_awesome),
          ),
        ],
      ),
      gap(14),
      TextField(
        decoration: field('Titre, auteur, sujet…')
            .copyWith(prefixIcon: const Icon(Icons.search)),
        onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
      ),
      choices(
        ['Tous', 'Étudier', 'Se divertir'],
        [mode],
        (s) => setState(() => mode = s),
      ),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        leading: const Icon(Icons.tune),
        title: Text('Mes critères (${selected.length})'),
        children: [
          for (final pair in [
            ('Une envie', db.books.map((b) => b.mood)),
            ('Genre ou matière', db.books.map((b) => b.genre)),
            ('Thèmes à combiner', db.books.expand((b) => b.tags)),
            (
              'Niveau et durée',
              db.books.expand((b) => [b.level, '${b.minutes} min']),
            ),
          ]) ...[heading(pair.$1, 18), choices(pair.$2, selected, toggle)],
        ],
      ),
      if (selected.isNotEmpty)
        TextButton(
          onPressed: () => setState(selected.clear),
          child: const Text('Effacer les filtres'),
        ),
      Row(
        children: [
          Expanded(child: Text('${results.length} lectures')),
          DropdownButton(
            value: order,
            items: [
              for (final v in ['Pour vous', 'A – Z', 'Durée'])
                DropdownMenuItem(value: v, child: Text(v)),
            ],
            onChanged: (v) => setState(() => order = v!),
          ),
        ],
      ),
      gap(10),
      if (results.isEmpty)
        const Text(
          'Aucun résultat. Retirez un critère ou modifiez la recherche.',
        ),
      for (final b in results) rowBook(c, b),
    ]);
  }
}

class Detail extends StatelessWidget {
  final Book b;
  const Detail(this.b, {super.key});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: db,
    builder: (c, _) {
      final reasons = db.reasons(b);
      final done = db.has('done', b.id);
      return page('Lecture', [
        Center(child: cover(b, 167)),
        gap(20),
        heading(b.title, 27),
        gap(6),
        Text('${b.author}  ·  ${b.genre}  ·  ${b.minutes} min'),
        gap(12),
        Text(b.summary),
        gap(10),
        Text(
          [b.level, b.mood, ...b.tags].join('  •  '),
          style: TextStyle(color: accent(c)),
        ),
        if (reasons.isNotEmpty) Text('Pour vous : ${reasons.join(' · ')}'),
        gap(16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () {
                  if (done) {
                    db.toggle('done', b.id);
                    db.open(b, 0);
                  }
                  go(c, Reader(b));
                },
                icon: const Icon(Icons.menu_book),
                label: Text(
                  done
                      ? 'Relire'
                      : db.has('history', b.id)
                      ? 'Reprendre'
                      : 'Lire maintenant',
                ),
              ),
            ),
            fav(b),
          ],
        ),
        choices(
          ['À découvrir', 'À réviser'],
          [
            for (final k in ['À découvrir', 'À réviser'])
              if (db.has(k, b.id)) k,
          ],
          (k) => db.toggle(k, b.id),
        ),
        tile(
          Icons.create_new_folder_outlined,
          'Ajouter à une collection',
          'Saisir un nom existant ou nouveau',
          () async {
            final k = await ask(c, 'Collection');
            if (k != null) {
              db.save({
                'collections': {...db.list('collections'), k}.toList(),
              });
              if (!db.has('folder:$k', b.id)) db.toggle('folder:$k', b.id);
            }
          },
        ),
        section('Mon avis privé'),
        Wrap(
          children: [
            for (int star = 1; star <= 5; star++)
              IconButton(
                onPressed: () => db.save({'stars${b.id}': star}),
                icon: Icon(
                  (db.p['stars${b.id}'] ?? 0) >= star
                      ? Icons.star
                      : Icons.star_border,
                  color: accent(c),
                ),
              ),
          ],
        ),
        tile(
          Icons.rate_review_outlined,
          'Impressions',
          db.p['review${b.id}'] ?? 'Écrire sur cet appareil',
          () async {
            final value = await ask(c, 'Mon avis', db.p['review${b.id}'] ?? '');
            if (value != null) db.save({'review${b.id}': value});
          },
        ),
        section('Sommaire'),
        for (final (i, ch) in b.chapters.indexed)
          tile(
            db.has('marks${b.id}', i) ? Icons.bookmark : Icons.article_outlined,
            '${i + 1}. ${ch.first}',
            db.p['note${b.id}:$i'] ?? '',
            () => go(c, Reader(b, start: i)),
          ),
        section('Dans le même esprit'),
        rail(
          c,
          db
              .ranked([b.mood, ...b.tags])
              .where((x) => x.study == b.study && x != b)
              .take(4),
        ),
      ]);
    },
  );
}

class Blind extends StatefulWidget {
  const Blind({super.key});
  @override
  State<Blind> createState() => _Blind();
}

class _Blind extends State<Blind> {
  int index = Random().nextInt(db.books.length);
  bool revealed = false;
  @override
  Widget build(BuildContext c) {
    final b = db.books[index];
    return page('Rendez-vous mystère', [
      gap(20),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        transitionBuilder: (w, a) => ScaleTransition(scale: a, child: w),
        child: revealed
            ? Center(key: ValueKey(index), child: cover(b, 185))
            : const Night(
                title: 'Un livre vous attend…',
                subtitle: 'Suivez les indices avant de découvrir son nom.',
                height: 230,
              ),
      ),
      gap(24),
      heading(revealed ? b.title : b.genre),
      gap(12),
      Text(b.summary),
      gap(12),
      Text([b.mood, '${b.minutes} min', ...b.tags].join(' • ')),
      gap(20),
      if (!revealed)
        FilledButton(
          onPressed: () => setState(() => revealed = true),
          child: const Text('Déballer mon livre'),
        )
      else
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => go(c, Reader(b)),
                child: const Text('Lire'),
              ),
            ),
            fav(b),
          ],
        ),
      TextButton(
        onPressed: () => setState(() {
          index = (index + 1) % db.books.length;
          revealed = false;
        }),
        child: const Text('Une autre surprise'),
      ),
    ]);
  }
}

class Shelf extends StatefulWidget {
  const Shelf({super.key});
  @override
  State<Shelf> createState() => _Shelf();
}

class _Shelf extends State<Shelf> {
  String filter = 'Historique';
  @override
  Widget build(BuildContext c) {
    final keys = {
      'Historique': 'history',
      'En cours': 'history',
      'Favoris': 'fav',
      'Terminé': 'done',
      'À découvrir': 'À découvrir',
      'À réviser': 'À réviser',
      for (final k in db.list('collections')) '▸ $k': 'folder:$k',
    };
    final key = keys[filter]!;
    final ids = db
        .list(key)
        .where((i) => filter != 'En cours' || !db.has('done', i));
    return flow([
      heading('Ma bibliothèque', 28),
      choices(keys.keys, [filter], (s) => setState(() => filter = s)),
      tile(
        Icons.edit_note,
        'Carnet personnel',
        'Notes et passages surlignés',
        () => go(c, const Notes()),
      ),
      tile(
        Icons.style_outlined,
        'Fiches mémoire',
        'Réviser hors connexion',
        () => go(c, const Cards()),
      ),
      if (ids.isEmpty) ...[
        gap(22),
        const Text(
          'Aucune lecture ici pour le moment. Explorez le catalogue pour commencer.',
        ),
      ],
      for (final i in ids) ...[
        rowBook(c, db.books[i]),
        if (key.startsWith('folder:'))
          TextButton(
            onPressed: () => db.toggle(key, i),
            child: const Text('Retirer de la collection'),
          ),
      ],
    ]);
  }
}
