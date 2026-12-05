extends Node

## Test file for T013: Draw-Card State Transition
## Validates draw_card() method in GameState

var test_passed = 0
var test_failed = 0

func _ready():
	print("\n========================================")
	print("T013 Tests: Draw-Card State Transition")
	print("========================================\n")

	test_passed += test_draw_from_deck()
	test_passed += test_draw_updates_hand()
	test_passed += test_draw_no_turn_advancement()
	test_passed += test_inactive_round_returns_null()
	test_passed += test_multiple_draws()
	test_passed += test_draw_after_turn_advance()
	test_passed += test_deck_count_decreases()
	test_passed += test_replenish_preserves_top_card()
	test_passed += test_draw_exactly_one_card()
	test_passed += test_wild_card_draw()
	test_passed += test_three_player_draw()

	print("\n========================================")
	if test_passed == 12:
		print("✓ All T013 tests passed!")
	else:
		print("✗ Some tests failed")
	print("========================================\n")


# Test 1: Draw a card from deck
func test_draw_from_deck() -> int:
	var gs = GameState.new()
	var p1 = Player.new(0, "Alice", is_host = true)
	var p2 = Player.new(1, "Bob")
	
	gs.setup_round([p1, p2], rng = null)
	var cp = gs.get_current_player()
	var before = cp.hand_size()
	var drawn = gs.draw_card()
	
	var passed = 1
	if drawn == null:
		print("[FAIL] Test 1: draw_card() returned null")
		passed = 0
	elif cp.hand_size() != before + 1:
		print("[FAIL] Test 1: hand size did not increase by 1")
		passed = 0
	else:
		print("[PASS] Test 1: Draw a card from deck")
	return passed


# Test 2: Draw updates player hand
func test_draw_updates_hand() -> int:
	var gs = GameState.new()
	var p1 = Player.new(0, "Alice", is_host = true)
	var p2 = Player.new(1, "Bob")
	
	gs.setup_round([p1, p2], rng = null)
	var cp = gs.get_current_player()
	var drawn = gs.draw_card()
	
	var passed = 1
	var found = false
	for c in cp.hand:
		if c == drawn:
			found = true
			break
	if not found:
		print("[FAIL] Test 2: drawn card not found in hand")
		passed = 0
	else:
		print("[PASS] Test 2: Draw updates player hand")
	return passed


# Test 3: Draw does not advance turn
func test_draw_no_turn_advancement() -> int:
	var gs = GameState.new()
	var p1 = Player.new(0, "Alice", is_host = true)
	var p2 = Player.new(1, "Bob")
	
	gs.setup_round([p1, p2], rng = null)
	var cp_before = gs.get_current_player()
	gs.draw_card()
	var cp_after = gs.get_current_player()
	
	var passed = 1
	if cp_after != cp_before:
		print("[FAIL] Test 3: Turn advanced when drawing")
		passed = 0
	else:
		print("[PASS] Test 3: Draw does not advance turn")
	return passed


# Test 4: Inactive round returns null
func test_inactive_round_returns_null() -> int:
	var gs = GameState.new()
	var p1 = Player.new(0, "Alice", is_host = true)
	
	var result = gs.draw_card()
	var passed = 1
	if result != null:
		print("[FAIL] Test 4: draw_card() should return null when round inactive")
		passed = 0
	else:
		print("[PASS] Test 4: Inactive round returns null")
	return passed
