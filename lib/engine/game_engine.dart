import '../config/deck.dart';
import '../config/powers.dart';
import 'player_view.dart';

/// A deterministic, UI/network-independent round engine. Callers own presentation,
/// persistence, and transport; hidden hands must not be serialized to opponents.
class GameEngine {
  GameEngine({required int seed, required List<String> playerIds})
      : _random = _SeededRandom(seed), playerIds = List.unmodifiable(playerIds) {
    if (playerIds.length < 2 || playerIds.length > 4) throw ArgumentError('SCREW requires 2–4 players');
    if (playerIds.toSet().length != playerIds.length) throw ArgumentError('Player ids must be unique');
    _startRound();
  }

  final List<String> playerIds;
  final _SeededRandom _random;
  late List<GameCard> _draw;
  final List<GameCard> _discard = [];
  late List<List<GameCard>> _hands;
  int _roundStarter = 0;
  int currentPlayerIndex = 0;
  int roundNumber = 1;
  int _turnsAfterScrew = 0;
  int? screwCaller;
  bool roundComplete = false;
  GameCard? pendingCard;
  bool pendingFromDraw = false;
  Power? pendingPower;

  List<List<GameCard>> get hands => _hands.map((h) => List<GameCard>.unmodifiable(h)).toList(growable: false);
  List<GameCard> get drawPile => List.unmodifiable(_draw);
  List<GameCard> get discardPile => List.unmodifiable(_discard);
  GameCard get topDiscard => _discard.last;
  int get currentPlayer => currentPlayerIndex;
  bool get mustSwap => pendingCard != null && !pendingFromDraw;

  /// Makes a visibility-safe snapshot for one player. Unknown own cards are null;
  /// opponents expose only four positional backs, never card identities or values.
  PlayerView playerView(int viewerIndex, {List<GameCard?>? ownKnownCards, List<int>? cumulativeScores}) {
    _checkPlayer(viewerIndex);
    final known = ownKnownCards ?? List<GameCard?>.filled(4, null);
    if (known.length != 4) throw ArgumentError('Exactly four own knowledge slots required');
    final opponents = <OpponentView>[];
    for (var i = 0; i < playerIds.length; i++) {
      if (i != viewerIndex) opponents.add(OpponentView(playerId: playerIds[i], cardCount: 4, positions: const [0, 1, 2, 3]));
    }
    return PlayerView(
      playerId: playerIds[viewerIndex], ownKnownCards: List.unmodifiable(known),
      discardTop: _discard.isEmpty ? null : _discard.last, deckCount: _draw.length,
      opponents: List.unmodifiable(opponents), scores: List.unmodifiable(cumulativeScores ?? List<int>.filled(playerIds.length, 0)),
      currentPlayerId: playerIds[currentPlayerIndex], roundNumber: roundNumber,
    );
  }

  void _startRound() {
    final cards = List<GameCard>.of(deck);
    _random.shuffle(cards);
    _hands = List.generate(playerIds.length, (_) => <GameCard>[]);
    for (var n = 0; n < 4; n++) {
      for (var p = 0; p < playerIds.length; p++) _hands[p].add(cards.removeLast());
    }
    _draw = cards;
    _discard.add(_draw.removeLast());
    currentPlayerIndex = _roundStarter;
    roundComplete = false;
    pendingCard = null;
    pendingPower = null;
    _turnsAfterScrew = 0;
    screwCaller = null;
  }

  GameCard drawFromPile() {
    _requireTurn();
    if (pendingCard != null) throw StateError('A card is already drawn');
    if (_draw.isEmpty) _recycleDiscard();
    pendingCard = _draw.removeLast();
    pendingFromDraw = true;
    return pendingCard!;
  }

  GameCard takeDiscard() {
    _requireTurn();
    if (pendingCard != null) throw StateError('A card is already drawn');
    if (_discard.isEmpty) throw StateError('Discard pile is empty');
    pendingCard = _discard.removeLast();
    pendingFromDraw = false;
    return pendingCard!;
  }

  /// Swap the drawn card with a hand position. Replaced card is discarded and
  /// never activates a power, including when the incoming card came from discard.
  GameCard swap(int handIndex) {
    final incoming = pendingCard;
    if (incoming == null) throw StateError('Draw a card first');
    _checkSlot(handIndex);
    final replaced = _hands[currentPlayerIndex][handIndex];
    _hands[currentPlayerIndex][handIndex] = incoming;
    _discard.add(replaced);
    pendingCard = null;
    pendingPower = null;
    _finishTurn();
    return replaced;
  }

  /// Only a card from the draw pile may be discarded without swapping.
  Power? discardDrawn() {
    final card = pendingCard;
    if (card == null) throw StateError('Draw a card first');
    if (!pendingFromDraw) throw StateError('A discard-pile card must be swapped in');
    _discard.add(card);
    pendingCard = null;
    pendingPower = powerFor(card);
    return pendingPower;
  }

  void resolvePower() {
    if (pendingPower == null) throw StateError('No power to resolve');
    pendingPower = null;
    _finishTurn();
  }
  void skipPower() => resolvePower();

  /// Power target validation and the hidden-information-safe result are handled
  /// here; caller decides which authorized client is shown a peek.
  GameCard peekOwn(int slot) {
    if (pendingPower != Power.peek) throw StateError('PEEK is not active');
    _checkSlot(slot);
    return _hands[currentPlayerIndex][slot];
  }
  GameCard spy(int opponentIndex, int slot) {
    if (pendingPower != Power.spy) throw StateError('SPY is not active');
    _checkPlayer(opponentIndex);
    if (opponentIndex == currentPlayerIndex) throw ArgumentError('SPY requires an opponent');
    _checkSlot(slot);
    return _hands[opponentIndex][slot];
  }
  void blindSwap(int playerA, int slotA, int playerB, int slotB) {
    if (pendingPower != Power.blindSwap) throw StateError('BLIND SWAP is not active');
    _checkPlayer(playerA); _checkPlayer(playerB); _checkSlot(slotA); _checkSlot(slotB);
    final a = _hands[playerA][slotA];
    _hands[playerA][slotA] = _hands[playerB][slotB];
    _hands[playerB][slotB] = a;
    resolvePower();
  }
  GameCard lookAndSwapPeek(int opponentIndex, int slot) {
    if (pendingPower != Power.lookAndSwap) throw StateError('LOOK & SWAP is not active');
    _checkPlayer(opponentIndex); _checkSlot(slot);
    if (opponentIndex == currentPlayerIndex) throw ArgumentError('Target must be an opponent');
    return _hands[opponentIndex][slot];
  }
  void lookAndSwap(int opponentIndex, int opponentSlot, int ownSlot) {
    if (pendingPower != Power.lookAndSwap) throw StateError('LOOK & SWAP is not active');
    _checkPlayer(opponentIndex); _checkSlot(opponentSlot); _checkSlot(ownSlot);
    if (opponentIndex == currentPlayerIndex) throw ArgumentError('Target must be an opponent');
    final own = _hands[currentPlayerIndex][ownSlot];
    _hands[currentPlayerIndex][ownSlot] = _hands[opponentIndex][opponentSlot];
    _hands[opponentIndex][opponentSlot] = own;
    resolvePower();
  }
  void skipLookAndSwap() => skipPower();

  /// Deterministic timeout policy: draw the top card and discard it, skipping
  /// any resulting power. Returns the discarded card for animation/event reporting.
  GameCard autoPlayOnTimeout() {
    final card = drawFromPile();
    discardDrawn();
    pendingPower = null;
    _finishTurn();
    return card;
  }

  void callScrew() {
    _requireTurn();
    if (pendingCard != null || screwCaller != null) throw StateError('Screw cannot be called now');
    screwCaller = currentPlayerIndex;
    _turnsAfterScrew = playerIds.length - 1;
    // Calling Screw replaces the caller's turn; every other player then gets exactly one turn.
    currentPlayerIndex = (currentPlayerIndex + 1) % playerIds.length;
  }

  void _finishTurn() {
    if (pendingPower != null) return;
    if (screwCaller != null && currentPlayerIndex != screwCaller) {
      _turnsAfterScrew--;
      if (_turnsAfterScrew <= 0) { roundComplete = true; return; }
    }
    currentPlayerIndex = (currentPlayerIndex + 1) % playerIds.length;
  }

  List<int> get rawScores => _hands.map((hand) => hand.fold<int>(0, (sum, c) => sum + c.value)).toList(growable: false);
  /// Returns the round points awarded to players. Ties for lowest count against caller.
  List<int> scoreRound() {
    if (!roundComplete) throw StateError('Round is not complete');
    final totals = rawScores;
    final low = totals.reduce((a, b) => a < b ? a : b);
    final lowest = [for (var i = 0; i < totals.length; i++) if (totals[i] == low) i];
    final awards = List<int>.of(totals);
    for (final i in lowest) { awards[i] = 0; }
    final caller = screwCaller;
    if (caller != null && lowest.length != 1 || caller != null && lowest.single != caller) {
      awards[caller] = totals[caller] + 10;
    }
    return awards;
  }

  void startNextRound() {
    if (!roundComplete) throw StateError('Current round is not complete');
    roundNumber++;
    _roundStarter = (_roundStarter + 1) % playerIds.length;
    _discard.clear();
    _startRound();
  }

  void _recycleDiscard() {
    if (_discard.length <= 1) throw StateError('No cards remain in draw pile');
    final top = _discard.removeLast();
    _draw = List<GameCard>.of(_discard);
    _discard.clear(); _discard.add(top);
    _random.shuffle(_draw);
  }
  void _checkPlayer(int p) { if (p < 0 || p >= playerIds.length) throw RangeError.index(p, playerIds); }
  void _checkSlot(int i) { if (i < 0 || i >= 4) throw RangeError.range(i, 0, 3); }
  void _requireTurn() { if (roundComplete) throw StateError('Round is complete'); }
}

/// Small explicit PRNG: stable results across Dart platforms and SDK versions.
class _SeededRandom {
  _SeededRandom(int seed) : _state = seed & 0x7fffffff;
  int _state;
  int nextInt(int max) { _state = (1103515245 * _state + 12345) & 0x7fffffff; return _state % max; }
  void shuffle<T>(List<T> values) { for (var i = values.length - 1; i > 0; i--) { final j = nextInt(i + 1); final t = values[i]; values[i] = values[j]; values[j] = t; } }
}
