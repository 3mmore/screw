enum CardKind { numeral, wild, penalty }
enum Emblem { sunBurst, crescentMoon, laurelLeaf, crownDiamond, none }

class GameCard {
  const GameCard({required this.id, required this.kind, required this.value, required this.emblem});
  final String id;
  final CardKind kind;
  final int value;
  final Emblem emblem;
  bool get hasPower => kind == CardKind.numeral && value >= 7;
  @override
  bool operator ==(Object other) => other is GameCard && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

const List<Emblem> emblems = [Emblem.sunBurst, Emblem.crescentMoon, Emblem.laurelLeaf, Emblem.crownDiamond];
final List<GameCard> deck = [
  for (final emblem in emblems)
    for (var value = 0; value <= 13; value++)
      GameCard(id: '${emblem.name}-$value', kind: CardKind.numeral, value: value, emblem: emblem),
  const GameCard(id: 'wild-1', kind: CardKind.wild, value: 0, emblem: Emblem.none),
  const GameCard(id: 'wild-2', kind: CardKind.wild, value: 0, emblem: Emblem.none),
  const GameCard(id: 'penalty-1', kind: CardKind.penalty, value: 15, emblem: Emblem.none),
];
