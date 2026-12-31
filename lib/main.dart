import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import 'store.dart';
import 'cloud.dart';
import 'cloud_room.dart';
import 'network.dart';
part 'design.dart';
part 'library.dart';
part 'reader.dart';
part 'rooms.dart';
part 'tools.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LibraryCloud.initialize();
  runApp(const LibraryApp());
}

class LibraryApp extends StatefulWidget {
  const LibraryApp({super.key});
  @override
  State<LibraryApp> createState() => _App();
}

class _App extends State<LibraryApp> {
  late Future<void> load = db.init();
  late final Timer clock;
  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(seconds: 1), (_) => db.tick());
  }

  @override
  void dispose() {
    clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: db,
    builder: (context, _) => MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'UMP Library',
      theme: palette(db.p['light'] == true),
      locale: const Locale('fr'),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('fr')],
      home: FutureBuilder(
        future: load,
        builder: (c, s) {
          if (s.hasError) {
            return Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () => setState(() => load = db.init()),
                  child: const Text('Chargement impossible · Réessayer'),
                ),
              ),
            );
          }
          if (s.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: Icon(Icons.auto_stories, size: 72)),
            );
          }
          if (db.user == null) return const Login();
          if (db.p['new'] == true) return const Preferences();
          return const Shell();
        },
      ),
    ),
  );
}

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _Login();
}

class _Login extends State<Login> {
  bool register = true, busy = false, hidden = true, cloud = LibraryCloud.ready;
  String name = '', email = '', password = '', error = '';
  Future<void> submit() async {
    setState(() => busy = true);
    try {
      error =
          await (cloud ? db.loginCloud : db.login)(
            email,
            password,
            register ? name : null,
          ) ??
          '';
    } catch (_) {
      error = 'Enregistrement impossible. Vérifiez le stockage.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Night(
                  title: 'UMP Library',
                  subtitle: 'Une bibliothèque sans murs.',
                  height: 186,
                ),
                gap(24),
                heading(register ? 'Bienvenue' : 'Bon retour'),
                gap(6),
                if (LibraryCloud.ready)
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('En ligne')),
                      ButtonSegment(value: false, label: Text('Local')),
                    ],
                    selected: {cloud},
                    onSelectionChanged: busy
                        ? null
                        : (v) => setState(() {
                            cloud = v.first;
                            error = '';
                            password = '';
                          }),
                  ),
                gap(8),
                Text(
                  cloud ? 'Compte UMP Library • Sauvegarde depuis le profil' : 'Compte local sur cet appareil • Sans récupération par e-mail',
                ),
                gap(18),
                if (register) ...[
                  TextField(
                    key: const ValueKey('name'),
                    decoration: field('Prénom ou pseudonyme'),
                    onChanged: (v) => name = v,
                  ),
                  gap(12),
                ],
                TextField(
                  key: const ValueKey('email'),
                  keyboardType: TextInputType.emailAddress,
                  decoration: field('Adresse e-mail'),
                  onChanged: (v) => email = v,
                ),
                gap(12),
                TextField(
                  key: ValueKey('pass:$cloud'),
                  obscureText: hidden,
                  decoration: field('Mot de passe · 8 caractères').copyWith(
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => hidden = !hidden),
                      icon: Icon(
                        hidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  onChanged: (v) => password = v,
                ),
                if (cloud && !register)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            if (!email.contains('@')) {
                              notice(
                                context,
                                'Saisissez votre adresse e-mail.',
                              );
                              return;
                            }
                            setState(() => busy = true);
                            try {
                              await LibraryCloud.reset(email);
                              if (context.mounted) {
                                notice(
                                  context,
                                  'Si un compte existe, vérifiez votre boîte de réception.',
                                );
                              }
                            } catch (e) {
                              error = LibraryCloud.message(e);
                            }
                            if (mounted) setState(() => busy = false);
                          },
                    child: const Text('Mot de passe oublié ?'),
                  ),
                if (error.isNotEmpty)
                  Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                gap(18),
                FilledButton(
                  onPressed: busy ? null : submit,
                  child: Text(
                    busy
                        ? 'Vérification…'
                        : register
                        ? 'Créer mon compte'
                        : 'Se connecter',
                  ),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          register = !register;
                          error = '';
                        }),
                  child: Text(
                    register
                        ? 'Déjà inscrit ? Se connecter'
                        : cloud
                        ? 'Créer un compte en ligne'
                        : 'Créer un compte local',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

const avatars = [
  Icons.nightlight_round,
  Icons.local_florist,
  Icons.auto_stories,
  Icons.pets,
  Icons.sailing,
  Icons.rocket_launch,
];

class Preferences extends StatefulWidget {
  const Preferences({super.key});
  @override
  State<Preferences> createState() => _Preferences();
}

class _Preferences extends State<Preferences> {
  late String name = db.p['name'],
      handle = db.p['handle'],
      school = db.p['school'] ?? '',
      goal = db.p['goal'] ?? 'Les deux';
  late int avatar = db.p['avatar'] ?? 0;
  late final likes = [...db.list('likes')];
  @override
  Widget build(BuildContext context) => page('Mon univers', [
    heading('Choisissez votre emblème'),
    gap(12),
    Wrap(
      spacing: 6,
      children: [
        for (int i = 0; i < avatars.length; i++)
          IconButton.filledTonal(
            isSelected: i == avatar,
            onPressed: () => setState(() => avatar = i),
            icon: Icon(avatars[i]),
            selectedIcon: Icon(avatars[i], color: accent(context)),
          ),
      ],
    ),
    gap(14),
    for (final pair in [
      ('Nom', name),
      ('Identifiant', handle),
      ('Filière (facultatif)', school),
    ])
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          initialValue: pair.$2,
          maxLength: 36,
          decoration: field(pair.$1).copyWith(counterText: ''),
          onChanged: (s) {
            if (pair.$1 == 'Nom') {
              name = s;
            } else if (pair.$1 == 'Identifiant') {
              handle = s;
            } else {
              school = s;
            }
          },
        ),
      ),
    heading('Votre objectif'),
    choices(
      ['Étudier', 'Lire pour le plaisir', 'Les deux'],
      [goal],
      (s) => setState(() => goal = s),
    ),
    heading('Vos centres d’intérêt'),
    choices(
      db.books.map((b) => b.genre),
      likes,
      (s) => setState(() {
        if (!likes.remove(s)) likes.add(s);
      }),
    ),
    FilledButton(
      onPressed: () {
        if (name.trim().isEmpty || handle.trim().isEmpty) {
          notice(context, 'Nom et identifiant requis');
          return;
        }
        final first = db.p['new'] == true;
        db.save({
          'name': name.trim(),
          'handle': handle.trim(),
          'school': school,
          'new': false,
          'likes': likes,
          'avatar': avatar,
          'goal': goal,
        });
        if (first && db.onlineAccount) {
          final messenger = ScaffoldMessenger.of(context);
          db.syncProfile(download: false).catchError((Object error) {
            if (messenger.mounted) {
              messenger.showSnackBar(
                const SnackBar(
                  content: Text(
                    'Profil enregistré localement. Réessayez la sauvegarde depuis Profil.',
                  ),
                ),
              );
            }
          });
        }
        if (!first) Navigator.pop(context);
      },
      child: Text(
        db.p['new'] == true ? 'Entrer dans la bibliothèque' : 'Enregistrer',
      ),
    ),
  ]);
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _Shell();
}

class _Shell extends State<Shell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: db,
        builder: (_, child) => IndexedStack(
          index: tab,
          children: [
            Home(() => setState(() => tab = 2)),
            Explorer(),
            const Rooms(),
            Shelf(),
            Profile(),
          ],
        ),
      ),
    ),
    bottomNavigationBar: NavigationBar(
      height: 70,
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      labelBehavior: MediaQuery.sizeOf(context).width < 420
          ? NavigationDestinationLabelBehavior.onlyShowSelected
          : NavigationDestinationLabelBehavior.alwaysShow,
      destinations: [
        for (final item in [
          ('Accueil', Icons.home_outlined),
          ('Explorer', Icons.travel_explore),
          ('Salons', Icons.forum_outlined),
          ('Ma bibliothèque', Icons.bookmarks_outlined),
          ('Profil', Icons.person_outline),
        ])
          NavigationDestination(
            icon: item.$1 == 'Salons'
                ? CircleAvatar(
                    backgroundColor: gold,
                    foregroundColor: ink,
                    child: Icon(item.$2),
                  )
                : Icon(item.$2),
            label: item.$1,
          ),
      ],
    ),
  );
}
