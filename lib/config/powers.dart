import 'deck.dart';

enum Power { peek, spy, blindSwap, lookAndSwap }
Power? powerFor(GameCard card) {
  if (card.kind != CardKind.numeral) return null;
  return switch (card.value) { 7 || 8 => Power.peek, 9 || 10 => Power.spy, 11 || 12 => Power.blindSwap, 13 => Power.lookAndSwap, _ => null };
}
