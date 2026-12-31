import 'package:flutter_test/flutter_test.dart';
import 'package:ump_library/network.dart';
import 'package:ump_library/store.dart';

Future<void> until(bool Function() predicate) async {
  for (int i = 0; i < 150; i++) {
    if (predicate()) return;
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
  fail('Aucun événement reçu');
}

void main() {
  test('Private invitation, capacity, two-way chat, simultaneous strokes and moderation', () async {
    final host = Room('A'), guest = Room('B'), other = Room('C');
    addTearDown(() {
      host.close();
      guest.close();
      other.close();
    });
    await host.create({
      'name': 'Test',
      'cap': 2,
      'public': false,
    }, address: '127.0.0.1');
    await expectLater(
      Room('X').join(host.code.replaceFirst(host.secret, randomKey())),
      throwsFormatException,
    );
    await guest.join(host.code);
    expect(guest.people.length, 2);
    expect(guest.meeting, host.meeting);
    await expectLater(other.join(host.code), throwsFormatException);
    guest.send({'kind': 'chat', 'text': 'Bonjour'});
    await until(() => host.messages.length == 1);
    host.send({'kind': 'chat', 'text': 'Salut'});
    await until(() => guest.messages.length == 2);
    expect(guest.messages.first['author'], 'B');
    final stroke = {
      'kind': 'draw',
      'points': [0.1, 0.4, 0.3, 0.5],
      'color': 1,
      'width': 4,
    };
    guest.send(stroke);
    host.send(stroke);
    await until(() => guest.strokes.length == 2);
    guest.send({'kind': 'clear'});
    guest.send({'kind': 'undo'});
    await until(() => guest.strokes.length == 1);
    expect(guest.strokes.first['uid'], 'host');
    guest.send({'kind': 'redo'});
    await until(() => guest.strokes.length == 2);
    host.send({'kind': 'timer', 'end': 12345});
    await until(() => guest.end == 12345);
    host.kick(guest.id);
    await until(() => guest.closed);
    await until(() => host.people.length == 1);
    host.send({'kind': 'undo'});
    final lateGuest = Room('D');
    addTearDown(lateGuest.close);
    await lateGuest.join(host.code);
    expect(lateGuest.strokes.length, 1);
    host.send({'kind': 'redo'});
    await until(() => lateGuest.strokes.length == 2);
    expect(lateGuest.strokes, host.strokes);
  });
}
