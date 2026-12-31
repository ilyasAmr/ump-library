part of 'main.dart';

class Reader extends StatefulWidget {
  final Book book;
  final int? start;
  const Reader(this.book, {super.key, this.start});
  @override
  State<Reader> createState() => _Reader();
}

class _Reader extends State<Reader> {
  Book get b => widget.book;
  late int n;
  late Timer timer;
  final scroll = ScrollController();
  bool full = false, active = true;
  late AppLifecycleListener life;
  @override
  void initState() {
    super.initState();
    n = widget.start ?? db.chapter(b);
    final fraction = widget.start == null
        ? (db.p['offset${b.id}'] ?? 0).toDouble()
        : 0.0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        db.open(b, n, offset: fraction);
        scroll.jumpTo(scroll.position.maxScrollExtent * fraction);
      }
    });
    life = AppLifecycleListener(
      onStateChange: (s) => active = s == AppLifecycleState.resumed,
    );
    timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (active && ModalRoute.of(context)!.isCurrent) {
        db.save({
          'read': (db.p['read'] ?? 0) + 5,
          'read:${today()}': (db.p['read:${today()}'] ?? 0) + 5,
          'days': {...db.list('days'), today()}.toList(),
        });
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    life.dispose();
    scroll.dispose();
    super.dispose();
  }

  void move(int i) {
    scroll.jumpTo(0);
    n = i;
    db.open(b, i);
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: db,
    builder: (c, _) {
      final mode = db.p['paper'] ?? 0;
      final bg = [
        const Color(0xff1a1925),
        Colors.white,
        const Color(0xfff3e5ca),
      ][mode];
      final fg = mode == 0 ? const Color(0xffeee6da) : ink;
      final size = (db.p['size'] ?? 20).toDouble();
      final mark = 'marks${b.id}';
      final note = 'note${b.id}:$n';
      final last = n == b.chapters.length - 1;
      return Theme(
        data: palette(mode != 0),
        child: Scaffold(
          backgroundColor: bg,
          appBar: full
              ? null
              : AppBar(
                  backgroundColor: bg,
                  title: Text(b.title, style: const TextStyle(fontSize: 16)),
                  actions: [
                    IconButton(
                      tooltip: 'Signet',
                      onPressed: () => db.toggle(mark, n),
                      icon: Icon(
                        db.has(mark, n)
                            ? Icons.bookmark
                            : Icons.bookmark_outline,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Note',
                      onPressed: () => editNote(c, note),
                      icon: const Icon(Icons.edit_note),
                    ),
                    IconButton(
                      tooltip: 'Plein écran',
                      onPressed: () => setState(() => full = true),
                      icon: const Icon(Icons.fullscreen),
                    ),
                  ],
                ),
          body: SafeArea(
            child: Column(
              children: [
                if (!full)
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PopupMenuButton<int>(
                        tooltip: 'Sommaire',
                        icon: const Icon(Icons.toc),
                        onSelected: move,
                        itemBuilder: (_) => [
                          for (final (i, ch) in b.chapters.indexed)
                            PopupMenuItem(value: i, child: Text(ch.first)),
                        ],
                      ),
                      IconButton(
                        onPressed: size > 15
                            ? () => db.save({'size': size - 1})
                            : null,
                        icon: const Icon(Icons.text_decrease),
                      ),
                      IconButton(
                        onPressed: size < 34
                            ? () => db.save({'size': size + 1})
                            : null,
                        icon: const Icon(Icons.text_increase),
                      ),
                      TextButton(
                        onPressed: () => db.save({'paper': (mode + 1) % 3}),
                        child: Text(['Nuit', 'Jour', 'Sépia'][mode]),
                      ),
                      Text('${(100 * db.progress(b)).floor()} %'),
                    ],
                  )
                else
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      icon: const Icon(Icons.fullscreen_exit),
                      onPressed: () => setState(() => full = false),
                    ),
                  ),
                meter(db.progress(b)),
                Expanded(
                  child: NotificationListener<ScrollEndNotification>(
                    onNotification: (s) {
                      if (s.metrics.maxScrollExtent > 0) {
                        db.open(
                          b,
                          n,
                          offset: (s.metrics.pixels / s.metrics.maxScrollExtent)
                              .clamp(0.0, .99),
                        );
                      }
                      return false;
                    },
                    child: SingleChildScrollView(
                      controller: scroll,
                      padding: const EdgeInsets.all(25),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CHAPITRE  ${n + 1}   /   ${b.chapters.length}',
                              style: TextStyle(
                                color: fg,
                                letterSpacing: 2,
                                fontSize: 12,
                              ),
                            ),
                            gap(12),
                            heading(b.chapters[n].first, 30),
                            gap(24),
                            SelectableText.rich(
                              markedText(b, n),
                              key: ValueKey(n),
                              contextMenuBuilder: (context, editor) {
                                final selection =
                                    editor.textEditingValue.selection;
                                return AdaptiveTextSelectionToolbar.buttonItems(
                                  anchors: editor.contextMenuAnchors,
                                  buttonItems: [
                                    if (selection.isValid &&
                                        !selection.isCollapsed)
                                      ContextMenuButtonItem(
                                        label: 'Surligner',
                                        onPressed: () {
                                          editor.hideToolbar();
                                          editor.userUpdateTextEditingValue(
                                            editor.textEditingValue.copyWith(
                                              selection:
                                                  TextSelection.collapsed(
                                                    offset: selection.end,
                                                  ),
                                            ),
                                            SelectionChangedCause.toolbar,
                                          );
                                          db.highlight(
                                            b,
                                            n,
                                            selection.start,
                                            selection.end,
                                          );
                                        },
                                      ),
                                    ...editor.contextMenuButtonItems,
                                  ],
                                );
                              },
                              style: TextStyle(
                                fontFamily: 'serif',
                                height: 1.74,
                                fontSize: size,
                                color: fg,
                              ),
                            ),
                            gap(22),
                            Text(
                              'Sélectionnez un passage puis choisissez « Surligner » pour le retrouver dans votre carnet.',
                              style: TextStyle(
                                color: fg.withValues(alpha: .74),
                                fontSize: 13,
                              ),
                            ),
                            gap(12),
                            if (db.p[note] != null) Text('✎  ${db.p[note]}'),
                            if (full)
                              TextButton(
                                onPressed: () => setState(() => full = false),
                                child: const Text('Afficher les commandes'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (!full)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: n > 0 ? () => move(n - 1) : null,
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const Spacer(),
                        FilledButton(
                          onPressed: () {
                            if (last) {
                              if (!db.has('done', b.id)) {
                                db.toggle('done', b.id);
                              }
                              Navigator.pop(c);
                              notice(c, 'Lecture terminée !');
                            } else {
                              move(n + 1);
                            }
                          },
                          child: Text(last ? 'Terminer' : 'Chapitre suivant'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

TextSpan markedText(Book b, int chapter) {
  final text = b.chapters[chapter].last;
  final marks =
      db.highlights
          .where((h) => h['book'] == b.id && h['chapter'] == chapter)
          .toList()
        ..sort((a, b) => (a['start'] as int).compareTo(b['start']));
  int offset = 0;
  final spans = <TextSpan>[];
  for (final h in marks) {
    final int start = h['start'], end = h['end'];
    if (start < offset ||
        end > text.length ||
        text.substring(start, end) != h['text']) {
      continue;
    }
    spans.add(TextSpan(text: text.substring(offset, start)));
    spans.add(
      TextSpan(
        text: h['text'],
        style: const TextStyle(backgroundColor: gold, color: ink),
      ),
    );
    offset = end;
  }
  spans.add(TextSpan(text: text.substring(offset)));
  return TextSpan(children: spans);
}

Future<void> editNote(BuildContext c, String k) async {
  final text = await ask(c, 'Note personnelle', db.p[k] ?? '');
  if (text != null) db.save({k: text});
}

class Passage extends StatelessWidget {
  const Passage(this.mark, {super.key});
  final Data mark;
  @override
  Widget build(BuildContext c) {
    final b = db.books[mark['book']];
    final int chapter = mark['chapter'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${b.title} · Chapitre ${chapter + 1}',
              style: TextStyle(color: accent(c)),
            ),
            gap(8),
            Text(
              mark['text'],
              style: const TextStyle(
                fontFamily: 'serif',
                fontSize: 17,
                height: 1.5,
              ),
            ),
            Wrap(
              children: [
                TextButton(
                  onPressed: () => go(c, Reader(b, start: chapter)),
                  child: const Text('Relire'),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.style_outlined),
                  label: const Text('Créer une fiche'),
                  onPressed: () async {
                    final question = await ask(c, 'Question sur ce passage');
                    if (question == null || !c.mounted) return;
                    db.addCard(b.title, question, mark['text']);
                    notice(c, 'Fiche ajoutée au paquet « ${b.title} »');
                  },
                ),
                IconButton(
                  tooltip: 'Retirer le surlignage',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () {
                    final owner = db.user;
                    db.save({
                      'highlights': db.highlights
                          .where((h) => h != mark)
                          .toList(),
                    });
                    ScaffoldMessenger.of(c).showSnackBar(
                      SnackBar(
                        content: const Text('Surlignage retiré'),
                        action: SnackBarAction(
                          label: 'Annuler',
                          onPressed: () {
                            if (owner != null && db.user == owner) {
                              db.highlight(
                                b,
                                chapter,
                                mark['start'],
                                mark['end'],
                              );
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class Notes extends StatelessWidget {
  const Notes({super.key});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: db,
    builder: (c, _) {
      final keys = db.p.keys.where(
        (k) => k.startsWith('note') && db.p[k] != null,
      );
      return page('Mon carnet', [
        FilledButton.icon(
          onPressed: () =>
              editNote(c, 'note:${DateTime.now().millisecondsSinceEpoch}'),
          icon: const Icon(Icons.add),
          label: const Text('Nouvelle note'),
        ),
        gap(20),
        if (db.highlights.isNotEmpty) ...[
          section('Passages surlignés'),
          for (final mark in db.highlights) Passage(mark),
          section('Mes notes'),
        ],
        if (keys.isEmpty) const Text('Vos notes de lecture apparaîtront ici.'),
        for (final k in keys)
          Card(
            child: ListTile(
              title: Text(db.p[k]),
              subtitle: k.startsWith('note:')
                  ? null
                  : Text(
                      '${db.books[int.parse(k.substring(4).split(':').first)].title} · Chapitre ${int.parse(k.split(':').last) + 1}',
                    ),
              onTap: () => editNote(c, k),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () {
                  final owner = db.user;
                  final old = db.p[k];
                  db.save({k: null});
                  ScaffoldMessenger.of(c).showSnackBar(
                    SnackBar(
                      content: const Text('Note supprimée'),
                      action: SnackBarAction(
                        label: 'Annuler',
                        onPressed: () {
                          if (owner != null &&
                              db.user == owner &&
                              db.p[k] == null) {
                            db.save({k: old});
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ]);
    },
  );
}
