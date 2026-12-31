import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import 'store.dart';

const types = [
  'Études',
  'Lecture',
  'Club de lecture',
  'Salon de minuit',
  'Écriture',
  'Création',
  'Contes',
  'Privé',
  'Concentration',
];
bool local(String ip) {
  final a = InternetAddress.tryParse(ip)?.rawAddress;
  return a != null &&
      a.length == 4 &&
      (a[0] == 10 ||
          a[0] == 127 ||
          a[0] == 192 && a[1] == 168 ||
          a[0] == 172 && a[1] >= 16 && a[1] <= 31);
}

final lobby = Lobby();

class Lobby extends ChangeNotifier {
  final found = <String, Data>{};
  RawDatagramSocket? udp;
  Timer? timer;
  String? error;
  Future<void> start() async {
    try {
      final s = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        43917,
        reuseAddress: true,
      );
      udp = s;
      s.listen(
        (event) {
          if (event != RawSocketEvent.read) return;
          final d = s.receive();
          if (d == null || d.data.length > 1600 || !local(d.address.address)) {
            return;
          }
          try {
            final info = jsonDecode(utf8.decode(d.data));
            if (info['app'] != 'UMP1' ||
                !types.contains(info['type']) ||
                info['name'] is! String ||
                info['topic'] is! String ||
                info['key'] is! String ||
                info['port'] is! int) {
              return;
            }
            final code = '${d.address.address}:${info['port']}:${info['key']}';
            if (found.length < 64 || found.containsKey(code)) {
              found[code] = {...info, 'seen': DateTime.now()};
              notifyListeners();
            }
          } catch (_) {}
        },
        onError: (_) {
          error = 'Découverte indisponible. Utilisez le code.';
          notifyListeners();
        },
      );
      timer = Timer.periodic(const Duration(seconds: 3), (_) {
        final n = found.length;
        found.removeWhere(
          (k, v) => DateTime.now().difference(v['seen']).inSeconds > 8,
        );
        if (n != found.length) notifyListeners();
      });
    } catch (_) {
      error = 'Découverte indisponible. Utilisez le code.';
      notifyListeners();
    }
  }

  void stop() {
    timer?.cancel();
    udp?.close();
    found.clear();
  }
}

// Frames are authenticated in order and bound to a fresh server challenge.
class Wire {
  Wire(this.socket, String secret) : key = SecretKey(base64Url.decode(secret)) {
    socket.setOption(SocketOption.tcpNoDelay, true);
  }
  final Socket socket;
  final SecretKey key;
  final aes = AesGcm.with256bits();
  late String challenge;
  int tx = 0, rx = 0;
  Future<void> queue = Future.value();
  Stream<String> lines() async* {
    final buf = <int>[];
    await for (final bytes in socket) {
      for (final b in bytes) {
        if (b == 10) {
          yield ascii.decode(buf);
          buf.clear();
        } else if (buf.length < 3000000) {
          buf.add(b);
        } else {
          throw const FormatException();
        }
      }
    }
  }

  void send(Data event, String direction) {
    final aad = utf8.encode('$challenge:$direction:${tx++}');
    final bytes = utf8.encode(jsonEncode(event));
    queue = queue
        .then((_) async {
          final box = await aes.encrypt(bytes, secretKey: key, aad: aad);
          socket.writeln(base64.encode(box.concatenation()));
          await socket.flush();
        })
        .catchError((Object e) {
          socket.destroy();
        });
  }

  Future<Data> read(String line, String direction) async {
    final box = SecretBox.fromConcatenation(
      base64.decode(line),
      nonceLength: 12,
      macLength: 16,
    );
    return jsonDecode(
      utf8.decode(
        await aes.decrypt(
          box,
          secretKey: key,
          aad: utf8.encode('$challenge:$direction:${rx++}'),
        ),
      ),
    );
  }
}

class Room extends ChangeNotifier {
  Room(this.nick);
  final String nick;
  ServerSocket? server;
  RawDatagramSocket? broadcast;
  Timer? timer;
  Wire? uplink;
  final peers = <String, Wire>{};
  final pending = <Socket>{};
  final people = <String, String>{};
  final messages = <Data>[], strokes = <Data>[];
  final redo = <Data>[];
  String id = 'host', code = '', secret = randomKey(), meeting = randomKey();
  Data info = {};
  int end = 0;
  bool closed = false;
  bool get host => server != null;
  Future<void> create(Data settings, {String? address}) async {
    info = settings;
    people[id] = nick;
    final ips = (await NetworkInterface.list(type: InternetAddressType.IPv4))
        .toList();
    // Prefer wireless LAN over cellular and tunnel interfaces.
    int priority(NetworkInterface i) => i.name.startsWith('wlan')
        ? 0
        : i.name.startsWith('eth')
        ? 1
        : 2;
    ips.sort((a, b) => priority(a).compareTo(priority(b)));
    final ip =
        address ??
        ips
            .expand((i) => i.addresses)
            .map((i) => i.address)
            .where(local)
            .firstOrNull ??
        '127.0.0.1';
    server = await ServerSocket.bind(ip, 0);
    code = '$ip:${server!.port}:$secret';
    server!.listen(accept, onError: (_) => close());
    if (info['public'] == true && ip != '127.0.0.1') {
      try {
        broadcast = await RawDatagramSocket.bind(ip, 0);
        broadcast!.broadcastEnabled = true;
        timer = Timer.periodic(const Duration(seconds: 2), (_) {
          try {
            broadcast!.send(
              utf8.encode(
                jsonEncode({
                  'app': 'UMP1',
                  'name': info['name'],
                  'type': info['type'],
                  'topic': info['topic'],
                  'port': server!.port,
                  'key': secret,
                }),
              ),
              InternetAddress('255.255.255.255'),
              43917,
            );
          } catch (_) {}
        });
      } catch (_) {
        broadcast?.close();
      }
    }
    notifyListeners();
  }

  Future<void> accept(Socket s) async {
    if (closed || pending.length >= 12 || !local(s.remoteAddress.address)) {
      s.destroy();
      return;
    }
    final uid = randomKey();
    final wire = Wire(s, secret)..challenge = randomKey();
    pending.add(s);
    final timeout = Timer(const Duration(seconds: 8), () => s.destroy());
    s.done.catchError((_) => s.destroy());
    try {
      s.writeln(wire.challenge);
      await for (final line in wire.lines()) {
        if (closed || line.length > 24000) break;
        final event = await wire.read(line, 'guest');
        if (!peers.containsKey(uid)) {
          if (event['name'] is! String ||
              event['name'].length > 48 ||
              people.length >= info['cap']) {
            break;
          }
          timeout.cancel();
          pending.remove(s);
          peers[uid] = wire;
          people[uid] = event['name'];
          wire.send({
            'kind': 'init',
            'info': info,
            'id': uid,
            'meeting': meeting,
            'messages': messages,
            'strokes': strokes,
            'end': end,
          }, 'host');
          roster();
        } else {
          process(event, uid);
        }
      }
    } catch (_) {
    } finally {
      timeout.cancel();
      pending.remove(s);
      s.destroy();
      peers.remove(uid);
      people.remove(uid);
      if (!closed) roster();
    }
  }

  Future<void> join(String invite) async {
    final a = invite.trim().split(':');
    if (a.length != 3 ||
        !local(a.first) ||
        base64Url.decode(a.last).length != 32) {
      throw const FormatException();
    }
    code = invite;
    final s = await Socket.connect(
      a.first,
      int.parse(a[1]),
      timeout: const Duration(seconds: 5),
    );
    s.done.catchError((_) => s.destroy());
    final w = Wire(s, a.last);
    uplink = w;
    final ready = Completer<void>();
    receive(w, ready);
    try {
      await ready.future.timeout(const Duration(seconds: 9));
    } catch (_) {
      close();
      rethrow;
    }
  }

  Future<void> receive(Wire wire, Completer<void> ready) async {
    try {
      bool first = true;
      await for (final line in wire.lines()) {
        if (first) {
          first = false;
          wire.challenge = line;
          wire.send({'name': nick}, 'guest');
          continue;
        }
        final event = await wire.read(line, 'host');
        if (event['kind'] == 'init') {
          if (ready.isCompleted ||
              event['info']['name'] is! String ||
              event['meeting'] is! String ||
              !RegExp(r'^[A-Za-z0-9_-]{43}=$').hasMatch(event['meeting'])) {
            throw const FormatException();
          }
          info = event['info'];
          id = event['id'];
          meeting = event['meeting'];
          end = event['end'];
          messages.addAll(List<Data>.from(event['messages']));
          strokes.addAll(List<Data>.from(event['strokes']));
        } else {
          apply(event);
          if (!ready.isCompleted && people.containsKey(id)) ready.complete();
        }
      }
    } catch (_) {
    } finally {
      if (!ready.isCompleted) ready.completeError(const FormatException());
      close();
    }
  }

  void roster() => publish({
    'kind': 'people',
    'list': {...people},
  });
  void kick(String uid) {
    if (host) peers[uid]?.socket.destroy();
  }

  void send(Data e) {
    if (closed) return;
    if (host) {
      process(e, id);
    } else {
      uplink?.send(e, 'guest');
    }
  }

  void process(Data e, String uid) {
    final kind = e['kind'];
    if (kind == 'chat') {
      final text = e['text'], book = e['book'];
      if (text is! String ||
          text.trim().isEmpty ||
          text.length > 600 ||
          book != null &&
              (book is! int || book < 0 || book >= db.books.length)) {
        return;
      }
      publish({
        'kind': 'chat',
        'text': text,
        'author': people[uid],
        'book': book,
        'uid': uid,
      });
    } else if (kind == 'draw') {
      final points = e['points'];
      if (points is! List ||
          points.length < 2 ||
          points.length > 600 ||
          points.length.isOdd ||
          !points.every((x) => x is num && x >= 0 && x <= 1) ||
          e['color'] is! int ||
          e['color'] < 0 ||
          e['color'] > 5 ||
          e['width'] is! num ||
          e['width'] < 1 ||
          e['width'] > 24) {
        return;
      }
      publish({
        'kind': 'draw',
        'uid': uid,
        'points': [for (final x in points) (x * 10000).round() / 10000],
        'color': e['color'],
        'width': e['width'],
      });
    } else if (kind == 'redo') {
      // Late arrivals never saw the undone stroke, so include its geometry.
      final i = redo.lastIndexWhere((x) => x['uid'] == uid);
      if (i >= 0) publish({'kind': 'redo', 'uid': uid, 'stroke': redo[i]});
    } else if (kind == 'undo') {
      publish({'kind': kind, 'uid': uid});
    } else if (uid == 'host' && (kind == 'clear' || kind == 'timer')) {
      publish(e);
    }
  }

  void publish(Data e) {
    apply(e);
    for (final peer in peers.values) {
      peer.send(e, 'host');
    }
  }

  void apply(Data e) {
    final uid = e['uid'];
    switch (e['kind']) {
      case 'people':
        people
          ..clear()
          ..addAll(Map<String, String>.from(e['list']));
      case 'chat':
        messages.add(e);
        if (messages.length > 100) messages.removeAt(0);
      case 'draw':
        redo.removeWhere((x) => x['uid'] == uid);
        strokes.add(e);
        if (strokes.length > 180) strokes.removeAt(0);
      case 'undo':
        final i = strokes.lastIndexWhere((x) => x['uid'] == uid);
        if (i >= 0) {
          redo.add(strokes.removeAt(i));
          if (redo.length > 180) redo.removeAt(0);
        }
      case 'redo':
        final i = redo.lastIndexWhere((x) => x['uid'] == uid);
        if (i >= 0) redo.removeAt(i);
        strokes.add(e['stroke']);
        if (strokes.length > 180) strokes.removeAt(0);
      case 'clear':
        strokes.clear();
        redo.clear();
      case 'timer':
        end = e['end'];
    }
    notifyListeners();
  }

  void close() {
    if (closed) return;
    closed = true;
    timer?.cancel();
    broadcast?.close();
    server?.close();
    uplink?.socket.destroy();
    // Closing a socket can synchronously remove it from its collection.
    for (final p in peers.values.toList()) {
      p.socket.destroy();
    }
    for (final s in pending.toList()) {
      s.destroy();
    }
    notifyListeners();
  }
}
