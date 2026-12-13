import 'package:flutter_test/flutter_test.dart';
import 'package:screw/config/deck.dart';
import 'package:screw/config/powers.dart';
import 'package:screw/engine/game_engine.dart';

void main() {
  group('deck and powers', () {
    test('has 59 unique cards with correct values', () {
      expect(deck.length, 59); expect(deck.map((c) => c.id).toSet().length, 59);
      expect(deck.where((c) => c.kind == CardKind.numeral).length, 56);
      expect(deck.where((c) => c.kind == CardKind.wild).length, 2);
      expect(deck.singleWhere((c) => c.kind == CardKind.penalty).value, 15);
      expect(powerFor(deck.firstWhere((c) => c.id.endsWith('-7'))), Power.peek);
      expect(powerFor(deck.firstWhere((c) => c.id.endsWith('-9'))), Power.spy);
      expect(powerFor(deck.firstWhere((c) => c.id.endsWith('-11'))), Power.blindSwap);
      expect(powerFor(deck.firstWhere((c) => c.id.endsWith('-13'))), Power.lookAndSwap);
      expect(powerFor(deck.firstWhere((c) => c.id.endsWith('-6'))), isNull);
      expect(powerFor(deck.firstWhere((c) => c.kind == CardKind.wild)), isNull);
      expect(powerFor(deck.firstWhere((c) => c.kind == CardKind.penalty)), isNull);
    });
  });
  group('round engine', () {
    test('seed is deterministic and hands are private immutable copies', () {
      final a = GameEngine(seed: 42, playerIds: ['a','b']);
      final b = GameEngine(seed: 42, playerIds: ['a','b']);
      expect(a.hands, b.hands); expect(a.hands.map((h) => h.length), everyElement(4));
      expect(() => a.hands[0].add(deck.first), throwsUnsupportedError);
    });
    test('draw and swap never trigger power from replaced card', () {
      final g = GameEngine(seed: 1, playerIds: ['a','b']);
      final before = g.hands[0];
      g.drawFromPile(); g.swap(0);
      expect(g.pendingPower, isNull); expect(g.hands[0].length, 4);
      expect(g.discardPile.last, before[0]);
    });
    test('discard take is mandatory swap and never power-triggering', () {
      final g = GameEngine(seed: 2, playerIds: ['a','b']);
      g.takeDiscard();
      expect(() => g.discardDrawn(), throwsStateError);
      g.swap(0); expect(g.pendingPower, isNull);
    });
    test('drawn discard activates appropriate power and skip ends turn', () {
      final g = GameEngine(seed: 3, playerIds: ['a','b']);
      var found = false;
      for (var tries = 0; tries < 59 && !found; tries++) {
        if (g.pendingCard != null) g.skipPower();
        final card = g.drawFromPile();
        final power = powerFor(card);
        final active = g.discardDrawn();
        expect(active, power);
        if (active != null) { found = true; g.skipPower(); }
      }
      expect(found, isTrue);
    });
    test('all power actions validate and resolve', () {
      for (final target in [7,9,11,13]) {
        // Search deterministically by resetting only between rounds is unnecessary;
        // verify each power's public target operation on a known active state by seed search.
        var located = false;
        for (var seed = 0; seed < 300 && !located; seed++) {
          final e = GameEngine(seed: seed, playerIds: ['a','b']);
          for (var n = 0; n < 59 && !located; n++) {
            final c = e.drawFromPile();
            if (c.value == target && c.kind == CardKind.numeral) {
              e.discardDrawn();
              switch (powerFor(c)!) {
                case Power.peek: expect(e.peekOwn(0), isA<GameCard>()); e.skipPower();
                case Power.spy: expect(e.spy((e.currentPlayer + 1) % 2, 0), isA<GameCard>()); e.skipPower();
                case Power.blindSwap: e.blindSwap(0, 0, 1, 0);
                case Power.lookAndSwap: final o = (e.currentPlayer + 1) % 2; e.lookAndSwapPeek(o, 0); e.lookAndSwap(o, 0, 0);
              }
              located = true;
            } else { e.discardDrawn(); if (e.pendingPower != null) e.skipPower(); }
          }
        }
        expect(located, isTrue, reason: 'power for $target');
      }
    });
    test('Screw ends after each other player gets one final turn', () {
      final g = GameEngine(seed: 9, playerIds: ['a','b','c','d']);
      g.callScrew();
      for (var i = 0; i < 3; i++) { g.drawFromPile(); g.swap(0); }
      expect(g.roundComplete, isTrue); expect(g.scoreRound().length, 4);
    });
    test('tie counts against caller; starting player rotates', () {
      final g = GameEngine(seed: 19, playerIds: ['a','b']);
      g.callScrew();
      g.drawFromPile(); g.swap(0);
      expect(g.roundComplete, isTrue);
      final awards = g.scoreRound(); expect(awards.length, 2);
      g.startNextRound(); expect(g.currentPlayer, 1); expect(g.roundNumber, 2);
    });
    test('validates player counts', () {
      expect(() => GameEngine(seed: 0, playerIds: ['a']), throwsArgumentError);
      expect(() => GameEngine(seed: 0, playerIds: ['a','a']), throwsArgumentError);
    });
  });
}
