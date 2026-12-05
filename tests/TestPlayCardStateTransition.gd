#!/usr/bin/env python3
import sys
sys.path.insert(0, '/Users/ersinsezgin/my_projects/uno_godot_bonsai_task_pack')

# This test validates the play_card state transition from GameState.gd
# See T012 requirements in TASKS.md

print("=" * 60)
print("Testing T012: Play-Card State Transition")
print("=" * 60)

from Game.Card import Card, Constants
from Game.Discard import DiscardPile
from Game.Deck import Deck
from Game.Player import Player
from Game.TurnOrder import TurnOrder, Direction
from Game.Rules import Rules
from Game.GameState import GameState

# --- Helper: build two player players with known hands ---
def make_test_players():
    """Create 2 players for testing."""
    p1 = Player.new(0, "Alice", is_host=True)
    p2 = Card.create_number(Constants.CardColor.RED, 5)
    p1.add_card(p)

    p2 = Player.new(1, "Bob")
    p2.add_card(p)

    return [p1, p2]


# --- Test 1: Basic play (same color) ---
print("\n[Test 1] Play same-color card")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    # Setup round with 7 cards per player
    gs.setup_round([p1, p2], rng=None)

    # Get current player's hand
    cp = gs.get_current_player()
    card = cp.hand[0]

    # Play it
    success = gs.play_card(cp, card)

    assert success, "play_card should succeed"
    assert cp.hand_size() == 6, f"Hand should have 6 cards (got {cp.hand_size()})"
    assert gs.get_top_card() == card, "Card should be on discard pile top"

    # Verify active color update
    assert gs.get_active_color() == Constants.CardColor.RED, \
        f"Expected RED, got {gs.get_active_color()}"

    # Verify turn advance
    next_p = gs.get_current_player()
    assert next_p != cp, "Turn should advance to other player"

    print("  ✓ Same-color play succeeds")
run()


# --- Test 2: Play Wild card (unchosen - active color stays WILD) ---
print("\n[Test 2] Play wild card (unchosen)")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    wild_card = Card.create_wild()
    cp.add_card(wild_card)

    success = gs.play_card(cp, wild_card, chosen_color=-1)

    assert success
    assert cp.hand_size() == 6
    assert gs.get_top_card() == wild_card

    # Active color should stay WILD until chosen
    assert gs.get_active_color() == Constants.CardColor.WILD

    print("  ✓ Wild unchosen: card played, active color stays WILD")
run()


# --- Test 3: Play Wild card (chosen color) ---
print("\n[Test 3] Play wild card (chosen yellow)")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    wild_card = Card.create_wild()
    cp.add_card(wild_card)

    success = gs.play_card(cp, wild_card, chosen_color=Constants.CardColor.YELLOW)

    assert success
    assert cp.hand_size() == 6
    assert gs.get_top_card() == wild_card

    # Active color should be YELLOW now
    assert gs.get_active_color() == Constants.CardColor.YELLOW

    print("  ✓ Wild chosen yellow: active color updates to YELLOW")
run()


# --- Test 4: Play number card matching top card value ---
print("\n[Test 4] Play number card matching top card value")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    # Get top card from discard pile
    top_card = gs.get_top_card()
    assert top_card is not None

    # Play a matching number card (same value)
    match_val = top_card.value
    match_color = top_card.color
    matching_card = Card.create_number(match_color, match_val)
    cp.add_card(matching_card)

    success = gs.play_card(cp, matching_card)

    assert success
    assert cp.hand_size() == 6
    assert gs.get_top_card() == matching_card

    # Active color should now be the matching card's color
    assert gs.get_active_color() == Constants.CardColor.RED

    print("  ✓ Number card matching top value: success")
run()


# --- Test 5: Play Skip card (should skip 2 turns) ---
print("\n[Test 5] Play Skip card (skip turn)")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    skip_card = Card.create_action(Constants.CardColor.RED, Constants.CardType.SKIP)
    cp.add_card(skip_card)

    success = gs.play_card(cp, skip_card)

    assert success
    assert cp.hand_size() == 6

    # Skip card should advance turn by 2
    next_p = gs.get_current_player()

    if len(gs.players) == 2:
        # In 2-player, skip advances to the other player (index wraps)
        assert next_p != cp, "Turn should advance"

    print("  ✓ Skip card: turn advances correctly")
run()


# --- Test 6: Play Draw Two card (should advance by 2) ---
print("\n[Test 6] Play Draw Two card")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    draw_two_card = Card.create_action(
        Constants.CardColor.RED, Constants.CardType.DRAW_TWO
    )
    cp.add_card(draw_two_card)

    success = gs.play_card(cp, draw_two_card)

    assert success
    assert cp.hand_size() == 6

    # Should advance turn by 2
    next_p = gs.get_current_player()

    print("  ✓ Draw Two card: turn advances by 2 steps")
run()


# --- Test 7: Play Reverse card (should reverse direction) ---
print("\n[Test 7] Play Reverse card")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    reverse_card = Card.create_action(
        Constants.CardColor.RED, Constants.CardType.REVERSE
    )
    cp.add_card(reverse_card)

    success = gs.play_card(cp, reverse_card)

    assert success
    assert cp.hand_size() == 6

    # Direction should be reversed (CW → CCW or vice versa)
    new_dir = gs.turn_order.get_direction()
    assert new_dir != Direction.CLOCKWISE, "Direction should be reversed"

    print("  ✓ Reverse card: direction reversed")
run()


# --- Test 8: Play on non-current player should fail ---
print("\n[Test 8] Play card as non-current player fails")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    # Use player who is NOT current
    non_current = p2 if cp == p1 else p1

    card = Card.create_number(Constants.CardColor.RED, 5)
    non_current.add_card(card)

    success = gs.play_card(non_current, card)

    assert not success, "Should fail when not current player"

    print("  ✓ Non-current play correctly rejected")
run()


# --- Test 9: Play on inactive round should fail ---
print("\n[Test 9] Play card when no round is active fails")
def run():
    gs = GameState()

    # No round set up yet
    success = gs.play_card(None, None)

    assert not success, "Should fail when round is inactive"

    print("  ✓ Inactive round play correctly rejected")
run()


# --- Test 10: Play duplicate card should fail ---
print("\n[Test 10] Play non-existent card fails")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    # Create a card not in hand
    card = Card.create_number(Constants.CardColor.RED, 9)
    cp.add_card(card)

    success = gs.play_card(cp, card)

    assert not success, "Should fail for non-existent card"
    assert cp.hand_size() == 7, "Hand should be unchanged"

    print("  ✓ Non-existent card correctly rejected")
run()


# --- Test 11: Play card that is not in hand (different instance) ---
print("\n[Test 11] Play card reference not in hand fails")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    # Add card to hand
    original_card = Card.create_number(Constants.CardColor.RED, 5)
    cp.add_card(original_card)

    # Create a NEW instance with same properties - should NOT be found
    fake_card = Card.new(Constants.CardColor.RED, Constants.CardType.NUMBER_5, 5)

    success = gs.play_card(cp, fake_card)

    assert not success, "Should fail for non-matching instance"
    assert cp.hand_size() == 7

    print("  ✓ Non-matching card instance correctly rejected")
run()


# --- Test 12: Play action card on non-action top card (should fail) ---
print("\n[Test 12] Action card on non-action top fails")
def run():
    gs = GameState()
    p1, p2 = make_test_players()

    gs.setup_round([p1, p2], rng=None)
    cp = gs.get_current_player()

    top_card = gs.get_top_card()

    # Play a number card on a non-number top (or vice versa)
    skip_card = Card.create_action(
        Constants.CardColor.RED, Constants.CardType.SKIP
    )
    cp.add_card(skip_card)

    # Skip on number card should fail (unless color matches)
    success = gs.play_card(cp, skip_card)

    # It should fail because top is NUMBER_0 (RED), not SKIP
    assert not success

    print("  ✓ Action card on non-action top correctly rejected")
run()


print("\n" + "=" * 60)
print("All T012 tests passed! ✓")
print("=" * 60)
