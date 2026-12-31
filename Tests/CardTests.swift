import Testing
@testable import Doubles

@Test func deckOrder() {
    #expect(Card.deck.prefix(10).map(\.shortName) == [
        "♠A", "♥A", "♣A", "♦A", "♠2", "♥2", "♣2", "♦2", "♠3", "♥3"
    ])
    #expect(Card.deck.last?.shortName == "♦K")
    #expect(Set(Card.deck.map(\.shortName)).count == 52)
    #expect(Card.deck.filter(\.isRed).count == 26)
}
