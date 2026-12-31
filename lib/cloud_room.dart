import 'dart:async';
import 'dart:convert';

import 'package:firebase_database/firebase_database.dart';

import 'cloud.dart';
import 'network.dart';
import 'store.dart';

/// Host validates guest commands through the same reducer as LAN rooms.
/// Requests never grant read access. Only the host publishes accepted events.
class CloudRoom extends Room {
  CloudRoom(super.nick);
  final uid = LibraryCloud.uid!;
  final streams = <StreamSubscription<DatabaseEvent>>[];
  final inbox = <String, StreamSubscription<DatabaseEvent>>{};
  final blocked = <String>{};
  final history = <String>[];
  DatabaseReference? root;
  bool hosting = false;

  int sequence = 0;
  @override
  bool get host => hosting;
  DatabaseReference get ref => root!;
  DatabaseReference bind(String key) => FirebaseDatabase.instanceFor(
    app: FirebaseDatabase.instance.app,
    databaseURL: LibraryCloud.databaseUrl,
  ).ref('rooms/$key');
  void watch(Stream<DatabaseEvent> stream, void Function(DatabaseEvent) fn) {
    streams.add(
      stream.listen((e) {
        if (!closed) fn(e);
      }, onError: (_) => close()),
    );
  }

  void write(Future<void> operation) {
    operation.catchError((Object e) {
      if (!closed) close();
    });
  }

  @override
  Future<void> create(Data settings, {String? address}) async {
    hosting = true;
    info = {...settings, 'public': false};
    people['host'] = nick;
    final key = randomKey().replaceAll('=', '');
    code = 'UMP-$key';
    root = bind(key);
    await ref
        .set({
          'owner': uid,
          'state': {
            'info': jsonEncode(info),
            'meeting': meeting,
            'people': jsonEncode(people),
          },
        })
        .timeout(const Duration(seconds: 12));

    await ref.onDisconnect().remove().timeout(const Duration(seconds: 12));
    watch(ref.child('requests').onChildAdded, (event) {
      final user = event.snapshot.key!;
      if (blocked.contains(user) ||
          people.length >= info['cap'] ||
          people.containsKey(user)) {
        write(ref.child('members/$user').set(false));
        return;
      }
      people[user] = event.snapshot.value as String;
      write(
        ref.update({'members/$user': true, 'state/people': jsonEncode(people)}),
      );
      notifyListeners();
      inbox[user] = ref.child('inbox/$user').onChildAdded.listen((e) {
        if (closed || !people.containsKey(user)) return;
        try {
          final command = jsonDecode(e.snapshot.value as String) as Data;
          process(command, user);
        } on FormatException {
          kick(user);
        } on TypeError {
          kick(user);
        }
        write(e.snapshot.ref.remove());
      }, onError: (_) => kick(user));
    });
    watch(ref.child('requests').onChildRemoved, (e) => remove(e.snapshot.key!));
    watch(ref.child('owner').onValue, (e) {
      if (e.snapshot.value != uid) close();
    });
  }

  void remove(String user) {
    if (closed || !host || user == 'host') return;
    inbox.remove(user)?.cancel();
    people.remove(user);
    write(
      ref.update({
        'members/$user': null,
        'state/people': jsonEncode(people),
        'inbox/$user': null,
      }),
    );
    notifyListeners();
  }

  @override
  void kick(String uid) {
    final user = uid;
    if (!host || closed || user == 'host') return;
    blocked.add(user);
    write(ref.update({'blocked/$user': true, 'requests/$user': null}));
    remove(user);
  }

  @override
  Future<void> join(String invite) async {
    code = invite.trim();
    if (!RegExp(r'^UMP-[A-Za-z0-9_-]{43}$').hasMatch(code)) {
      throw const FormatException();
    }
    id = uid;
    root = bind(code.substring(4));
    final request = ref.child('requests/$uid');
    final access = ref.child('members/$uid');
    await request.onDisconnect().remove().timeout(const Duration(seconds: 10));
    await request.set(nick).timeout(const Duration(seconds: 10));
    await access.onValue
        .firstWhere((e) => e.snapshot.exists)
        .then((e) {
          if (e.snapshot.value != true) throw StateError('Full');
        })
        .timeout(const Duration(seconds: 14));
    final state =
        (await ref.child('state').get().timeout(const Duration(seconds: 10)))
                .value
            as Map;
    info = jsonDecode(state['info']);
    meeting = state['meeting'];
    if (!RegExp(r'^[A-Za-z0-9_-]{43}=$').hasMatch(meeting)) {
      throw const FormatException();
    }

    watch(access.onValue, (e) {
      if (e.snapshot.value != true) close();
    });
    watch(ref.child('state/people').onValue, (e) {
      if (e.snapshot.value == null) {
        close();
        return;
      }
      apply({'kind': 'people', 'list': jsonDecode(e.snapshot.value as String)});
    });
    watch(ref.child('events').orderByKey().limitToLast(500).onChildAdded, (e) {
      try {
        apply(jsonDecode(e.snapshot.value as String));
      } catch (_) {
        close();
      }
    });
  }

  @override
  void send(Data e) {
    if (closed) return;
    if (host) {
      process(e, id);
    } else {
      write(ref.child('inbox/$uid').push().set(jsonEncode(e)));
    }
  }

  @override
  void publish(Data e) {
    if (!host || closed) return;
    apply(e);
    final key = 'e${(++sequence).toString().padLeft(10, '0')}';
    history.add(key);
    write(
      ref.update({
        'events/$key': jsonEncode(e),
        if (history.length > 500) 'events/${history.removeAt(0)}': null,
      }),
    );
  }

  @override
  void close() {
    if (closed) return;
    for (final s in [...streams, ...inbox.values]) {
      s.cancel();
    }
    if (root != null) {
      if (host) {
        ref.remove().ignore();
      } else {
        ref.child('requests/$uid').remove().ignore();
      }
    }
    super.close();
  }
}
