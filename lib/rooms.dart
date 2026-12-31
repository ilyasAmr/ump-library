part of 'main.dart';

class Rooms extends StatefulWidget {
  const Rooms({super.key});
  @override
  State<Rooms> createState() => _Rooms();
}

class _Rooms extends State<Rooms> {
  String query = '', filter = 'Tous';
  bool busy = false;
  @override
  void initState() {
    super.initState();
    lobby.start();
  }

  @override
  void dispose() {
    lobby.stop();
    super.dispose();
  }

  Future<void> enter(String code) async {
    if (busy) return;
    setState(() => busy = true);
    final online = code.trim().startsWith('UMP-');
    if (online && !db.onlineAccount) {
      setState(() => busy = false);
      notice(
        context,
        'Connectez-vous avec un compte en ligne pour cette invitation.',
      );
      return;
    }
    final room = online ? CloudRoom(db.p['name']) : Room(db.p['name']);
    try {
      await room.join(code);
      if (mounted) {
        await go(context, Session(room));
      }
    } catch (_) {
      if (mounted) {
        notice(context, 'Code invalide, salon complet ou hôte inaccessible.');
      }
    } finally {
      room.close();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: lobby,
    builder: (c, _) {
      final matches = lobby.found.entries.where(
        (e) =>
            (filter == 'Tous' || filter == e.value['type']) &&
            '${e.value['name']} ${e.value['topic']}'.toLowerCase().contains(
              query,
            ),
      );
      return flow([
        heading('Salons', 30),
        gap(16),
        Night(
          title: 'Lire ensemble',
          subtitle: db.onlineAccount
              ? 'Invitez vos amis par Internet ou retrouvez les salons publics du Wi-Fi.'
              : 'Échangez en direct sur le même Wi-Fi. Gardez le salon ouvert sur l’appareil hôte.',
        ),
        gap(16),
        FilledButton.icon(
          onPressed: busy ? null : () => go(c, const NewRoom()),
          icon: const Icon(Icons.add),
          label: const Text('Créer un salon'),
        ),
        gap(8),
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () async {
                  final s = await ask(c, 'Code d’invitation');
                  if (s != null && mounted) enter(s);
                },
          icon: const Icon(Icons.vpn_key_outlined),
          label: const Text('Rejoindre avec un code'),
        ),
        if (busy) const LinearProgressIndicator(),
        section('À proximité'),
        TextField(
          decoration: field('Nom ou sujet'),
          onChanged: (s) => setState(() => query = s.toLowerCase()),
        ),
        DropdownButton(
          isExpanded: true,
          value: filter,
          items: [
            for (final v in ['Tous', ...types])
              DropdownMenuItem(value: v, child: Text(v)),
          ],
          onChanged: (v) => setState(() => filter = v!),
        ),
        if (matches.isEmpty)
          Text(
            lobby.error ?? 'Aucun salon public détecté. Si le réseau bloque la découverte, demandez un code à l’hôte.',
          ),
        for (final e in matches)
          tile(
            Icons.groups,
            e.value['name'],
            '${e.value['type']} • ${e.value['topic']}',
            () => enter(e.key),
          ),
      ]);
    },
  );
}

class NewRoom extends StatefulWidget {
  const NewRoom({super.key});
  @override
  State<NewRoom> createState() => _NewRoom();
}

class _NewRoom extends State<NewRoom> {
  String name = '', type = types.first, topic = '', desc = '';
  bool visible = false, busy = false, online = db.onlineAccount;
  double cap = 6;
  Future<void> create() async {
    if (name.trim().isEmpty) {
      notice(context, 'Choisissez un nom');
      return;
    }
    setState(() => busy = true);
    final room = online ? CloudRoom(db.p['name']) : Room(db.p['name']);
    try {
      await room.create({
        'name': name,
        'type': type,
        'topic': topic,
        'desc': desc,
        'public': visible,
        'cap': cap.round(),
      });
      db.save({'created': (db.p['created'] ?? 0) + 1});
      if (!mounted) {
        room.close();
        return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => Session(room)),
      );
    } catch (_) {
      room.close();
      if (mounted) {
        setState(() => busy = false);
        notice(
          context,
          'Impossible de démarrer le salon. Vérifiez la connexion.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext c) => page('Créer un salon', [
    if (db.onlineAccount) ...[
      SegmentedButton<bool>(
        segments: const [
          ButtonSegment(value: true, label: Text('Internet')),
          ButtonSegment(value: false, label: Text('Wi-Fi local')),
        ],
        selected: {online},
        onSelectionChanged: busy
            ? null
            : (v) => setState(() {
                online = v.first;
                visible = false;
              }),
      ),
      gap(16),
    ],
    TextField(
      maxLength: 42,
      decoration: field('Nom du salon'),
      onChanged: (s) => name = s,
    ),
    TextField(
      maxLength: 50,
      decoration: field('Sujet'),
      onChanged: (s) => topic = s,
    ),
    TextField(
      maxLength: 240,
      decoration: field('Description'),
      onChanged: (s) => desc = s,
    ),
    choices(
      types,
      [type],
      (s) => setState(() {
        type = s;
        if (s == 'Privé') visible = false;
      }),
    ),
    if (online)
      const Text(
        'Salon privé sur invitation. Partagez le code depuis Groupe et gardez votre salon ouvert.',
      )
    else
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Public sur ce réseau'),
        subtitle: Text(
          visible
              ? 'Accessible à tous sur le réseau local'
              : 'Accès avec le code uniquement',
        ),
        value: visible,
        onChanged: type == 'Privé' ? null : (v) => setState(() => visible = v),
      ),
    Text('${cap.round()} participants maximum'),
    Slider(
      value: cap,
      min: 2,
      max: 12,
      divisions: 10,
      onChanged: (v) => setState(() => cap = v),
    ),
    Text(
      online
          ? 'Salon temporaire hébergé sur Firebase. Le code donne accès au salon.'
          : 'Salon temporaire : discussions et tableau disparaissent à la fermeture. Utilisez un réseau de confiance.',
    ),
    gap(16),
    FilledButton(
      onPressed: busy ? null : create,
      child: const Text('Ouvrir le salon'),
    ),
  ]);
}

class Session extends StatefulWidget {
  final Room room;
  const Session(this.room, {super.key});
  @override
  State<Session> createState() => _Session();
}

class _Session extends State<Session> {
  Room get r => widget.room;
  final text = TextEditingController();
  @override
  void dispose() {
    text.dispose();
    r.close();
    super.dispose();
  }

  Future<void> call() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Ouvrir Jitsi Meet ?'),
        content: const Text(
          'Appel externe par Internet, hors du salon. L’hôte peut devoir se connecter. Le navigateur ou Jitsi gère caméra et micro. Le lien reste accessible à ceux qui le connaissent.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Ouvrir Jitsi'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (await launchUrl(
        Uri.https('meet.jit.si', '/UMP${r.meeting.replaceAll('=', '')}'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {}
    if (mounted) notice(context, 'Navigateur indisponible');
  }

  void send() {
    if (text.text.trim().isNotEmpty) {
      r.send({'kind': 'chat', 'text': text.text.trim()});
      text.clear();
    }
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: r,
    builder: (c, _) {
      if (r.closed) {
        return page('Salon fermé', [
          const Text('La connexion avec l’hôte est terminée.'),
        ]);
      }
      return DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text(r.info['name']),
            actions: [
              IconButton(
                onPressed: call,
                tooltip: 'Appel externe Jitsi',
                icon: const Icon(Icons.video_call_outlined),
              ),
            ],
            bottom: const TabBar(
              tabs: [
                Tab(text: 'Discussion'),
                Tab(text: 'Tableau'),
                Tab(text: 'Groupe'),
              ],
            ),
          ),
          body: SafeArea(
            child: TabBarView(
              physics: const NeverScrollableScrollPhysics(),
              children: [
                Column(
                  children: [
                    Expanded(
                      child: r.messages.isEmpty
                          ? const Center(child: Text('Lancez la discussion…'))
                          : ListView.builder(
                              reverse: true,
                              padding: const EdgeInsets.all(12),
                              itemCount: r.messages.length,
                              itemBuilder: (c, i) {
                                final m = r.messages.reversed.elementAt(i),
                                    mine = m['uid'] == r.id;
                                return Align(
                                  alignment: mine
                                      ? Alignment.centerRight
                                      : Alignment.centerLeft,
                                  child: Card(
                                    color: mine
                                        ? Theme.of(c)
                                              .colorScheme
                                              .secondaryContainer
                                        : null,
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            mine ? 'Vous' : m['author'],
                                            style: TextStyle(
                                              color: accent(c),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          if (m['book'] == null)
                                            Text(m['text'])
                                          else
                                            TextButton.icon(
                                              onPressed: () => go(
                                                c,
                                                Detail(db.books[m['book']]),
                                              ),
                                              icon: const Icon(Icons.menu_book),
                                              label: Text(m['text']),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Partager un livre',
                            onPressed: () => showModalBottomSheet(
                              context: c,
                              builder: (d) => ListView(
                                children: [
                                  for (final b in db.books)
                                    ListTile(
                                      title: Text(b.title),
                                      onTap: () {
                                        r.send({
                                          'kind': 'chat',
                                          'text': b.title,
                                          'book': b.id,
                                        });
                                        Navigator.pop(d);
                                      },
                                    ),
                                ],
                              ),
                            ),
                            icon: const Icon(Icons.menu_book),
                          ),
                          Expanded(
                            child: TextField(
                              controller: text,
                              maxLength: 600,
                              decoration: field('Message')
                                  .copyWith(counterText: ''),
                              onSubmitted: (_) => send(),
                            ),
                          ),
                          IconButton.filled(
                            onPressed: send,
                            icon: const Icon(Icons.send),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Board(r),
                flow([
                  heading(r.info['type']),
                  Text('${r.info['topic']}\n${r.info['desc']}'),
                  if (r.code.startsWith('127.'))
                    const Text(
                      'Mode solo • Recréez le salon sur un Wi-Fi pour inviter.',
                    )
                  else if (r.host || r.info['public'] == true)
                    tile(
                      Icons.copy,
                      'Copier le code',
                      'À partager avec les invités uniquement',
                      () {
                        Clipboard.setData(ClipboardData(text: r.code));
                        notice(c, 'Code copié');
                      },
                    ),
                  StreamBuilder(
                    stream: Stream.periodic(
                      const Duration(seconds: 1),
                      (i) => i,
                    ),
                    builder: (c, s) {
                      final left = max(
                        0,
                        (r.end - DateTime.now().millisecondsSinceEpoch) ~/ 1000,
                      );
                      return Text('Focus partagé  •  ${durationText(left)}');
                    },
                  ),
                  if (r.host)
                    TextButton(
                      onPressed: () => r.send({
                        'kind': 'timer',
                        'end': DateTime.now().millisecondsSinceEpoch + 1500000,
                      }),
                      child: const Text('Démarrer 25 min ensemble'),
                    ),
                  section('Membres · ${r.people.length}/${r.info['cap']}'),
                  for (final e in r.people.entries)
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: Text(e.value),
                      subtitle: Text(
                        e.key == 'host'
                            ? 'Hôte'
                            : e.key == r.id
                            ? 'Vous'
                            : 'Invité',
                      ),
                      trailing: r.host && e.key != r.id
                          ? IconButton(
                              tooltip: 'Exclure',
                              onPressed: () => r.kick(e.key),
                              icon: const Icon(Icons.person_remove_outlined),
                            )
                          : null,
                    ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(c),
                    child: Text(r.host ? 'Fermer le salon' : 'Quitter'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      );
    },
  );
}

const paints = [
  Color(0xff201b35),
  Color(0xffae3151),
  Color(0xff355bce),
  Color(0xff10796e),
  Color(0xffce7714),
  Colors.white,
];

class Board extends StatefulWidget {
  final Room room;
  const Board(this.room, {super.key});
  @override
  State<Board> createState() => _Board();
}

class _Board extends State<Board> {
  int color = 0;
  double width = 4;
  bool line = false;
  int? pointer;
  final points = <double>[];
  Room get r => widget.room;
  void add(Offset o, double side) {
    if (line && points.length >= 4) points.removeRange(2, points.length);
    if (points.length == 600) {
      final last = points.sublist(598);
      end();
      points.addAll(last);
    }
    if (points.length < 600) {
      setState(
        () => points.addAll([
          (o.dx / side).clamp(0.0, 1.0),
          (o.dy / side).clamp(0.0, 1.0),
        ]),
      );
    }
  }

  Data get current => {
    'kind': 'draw',
    'points': [...points],
    'color': color,
    'width': color == 5 ? 20 : width,
  };
  void end() {
    if (points.isNotEmpty) r.send(current);
    setState(points.clear);
  }

  @override
  Widget build(BuildContext c) => flow([
    AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (c, box) => RawGestureDetector(
          gestures: {
            EagerGestureRecognizer:
                GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                  () => EagerGestureRecognizer(),
                  (_) {},
                ),
          },
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (d) {
              if (pointer == null) {
                pointer = d.pointer;
                add(d.localPosition, box.maxWidth);
              }
            },
            onPointerMove: (d) {
              if (d.pointer == pointer) add(d.localPosition, box.maxWidth);
            },
            onPointerCancel: (d) {
              if (d.pointer == pointer) {
                pointer = null;
                setState(points.clear);
              }
            },
            onPointerUp: (d) {
              if (d.pointer == pointer) {
                pointer = null;
                end();
              }
            },
            child: ClipRect(
              child: CustomPaint(painter: Sketch([...r.strokes, current])),
            ),
          ),
        ),
      ),
    ),
    Wrap(
      children: [
        for (int i = 0; i < paints.length; i++)
          IconButton(
            tooltip: i == 5 ? 'Gomme' : 'Couleur ${i + 1}',
            onPressed: () => setState(() => color = i),
            icon: CircleAvatar(
              radius: 14,
              backgroundColor: paints[i],
              child: i == color
                  ? Icon(
                      Icons.check,
                      size: 17,
                      color: i == 5 ? ink : Colors.white,
                    )
                  : i == 5
                  ? const Icon(Icons.cleaning_services, size: 16, color: ink)
                  : null,
            ),
          ),
      ],
    ),
    Slider(
      value: width,
      min: 1,
      max: 15,
      onChanged: (v) => setState(() => width = v),
    ),
    Wrap(
      children: [
        IconButton(
          tooltip: 'Trait droit',
          isSelected: line,
          onPressed: () => setState(() => line = !line),
          icon: Icon(line ? Icons.straighten : Icons.gesture),
        ),
        for (final a in [
          ('undo', Icons.undo),
          ('redo', Icons.redo),
          if (r.host) ('clear', Icons.delete_outline),
        ])
          IconButton(icon: Icon(a.$2), onPressed: () => r.send({'kind': a.$1})),
      ],
    ),
    const Text(
      'Les traits sont partagés au lever du doigt. Le tableau conserve les 180 derniers traits.',
    ),
  ]);
}

class Sketch extends CustomPainter {
  final List<Data> strokes;
  Sketch(this.strokes);
  @override
  void paint(Canvas c, Size s) {
    c.drawColor(Colors.white, BlendMode.src);
    for (final a in strokes) {
      final List pts = a['points'];
      final p = Paint()
        ..color = paints[a['color']]
        ..strokeCap = StrokeCap.round
        ..strokeWidth = a['width'] * s.width / 330;
      for (int i = 0; i < pts.length; i += 2) {
        final j = max(0, i - 2);
        c.drawLine(
          Offset(pts[j] * s.width, pts[j + 1] * s.height),
          Offset(pts[i] * s.width, pts[i + 1] * s.height),
          p,
        );
      }
    }
  }

  @override
  bool shouldRepaint(Sketch old) => true;
}
