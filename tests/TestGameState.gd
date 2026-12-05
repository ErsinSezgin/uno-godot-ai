extends Node

func _ready() -> void:
	run_tests()
	print("All GameState tests passed successfully!")

func _create_players(count: int = 4) -> Array[Player]:
	var list: Array[Player] = []
	for i in range(count):
		list.append(Player.new(i + 1, "Player %d" % (i + 1)))
	return list

func run_tests() -> void:
	# Test 1: Minimum player validation
	var gs = GameState.new()
	var single_player = _create_players(1)
	var success_1p = gs.setup_round(single_player)
	assert(success_1p == false, "setup_round with 1 player should fail")
	assert(gs.is_round_active == false, "Round should not be active with 1 player")

	# Test 2: Standard 4-player round setup with normal number card
	var players = _create_players(4)
	var red_5 = Card.create_number(Constants.CardColor.RED, 5)
	var rng = RandomNumberGenerator.new()
	rng.seed = 42

	var success = gs.setup_round(players, rng, null, red_5, 7)
	assert(success == true, "setup_round should succeed")
	assert(gs.is_round_active == true, "Round should be active")
	assert(gs.round_number == 1, "Round number should be 1")
	assert(gs.get_player_count() == 4, "Should have 4 players")

	# Each player should have exactly 7 cards
	for p in players:
		assert(p.hand_size() == 7, "Player %s should have 7 cards (has %d)" % [p.name, p.hand_size()])
		assert(p.has_declared_uno == false, "Player %s UNO state should be false" % p.name)

	# Deck remaining card count when custom_starting_card is passed: 108 total - 4*7 dealt = 80
	assert(gs.deck.card_count() == 108 - 28, "Deck should have 80 cards remaining (got %d)" % gs.deck.card_count())

	# Discard pile state
	assert(gs.get_top_card() == red_5, "Top card should be red_5")
	assert(gs.get_active_color() == Constants.CardColor.RED, "Active color should be RED")

	# Current player should be player 0 (first player)
	assert(gs.current_player == 0, "Starting player should be index 0")
	assert(gs.get_current_player() == players[0], "get_current_player should return first player")

	# Test 2b: Round setup with natural deck draw (custom_starting_card == null)
	var gs_natural = GameState.new()
	var natural_players = _create_players(4)
	var nat_success = gs_natural.setup_round(natural_players, rng, null, null, 7)
	assert(nat_success == true, "Natural setup should succeed")
	assert(gs_natural.deck.card_count() == 108 - 28 - 1, "Deck should have 79 cards remaining (got %d)" % gs_natural.deck.card_count())
	assert(gs_natural.get_top_card() != null, "Top card should not be null")
	assert(gs_natural.get_top_card().card_type != Constants.CardType.WILD_DRAW_FOUR, "Opening card must not be Wild Draw Four")

	# Test 3: Opening card - Skip card skips player 0
	var gs_skip = GameState.new()
	var skip_players = _create_players(4)
	var blue_skip = Card.create_action(Constants.CardColor.BLUE, Constants.CardType.SKIP)
	gs_skip.setup_round(skip_players, null, null, blue_skip, 7)
	assert(gs_skip.get_top_card() == blue_skip, "Opening card is Blue Skip")
	assert(gs_skip.current_player == 1, "Player 0 should be skipped, current player should be 1")
	assert(gs_skip.get_current_player() == skip_players[1], "Current player should be player 2")

	# Test 4: Opening card - Reverse card reverses direction
	var gs_rev = GameState.new()
	var rev_players = _create_players(4)
	var yellow_rev = Card.create_action(Constants.CardColor.YELLOW, Constants.CardType.REVERSE)
	gs_rev.setup_round(rev_players, null, null, yellow_rev, 7)
	assert(gs_rev.get_top_card() == yellow_rev, "Opening card is Yellow Reverse")
	assert(!gs_rev.turn_order.is_clockwise(), "Direction should be reversed")
	assert(gs_rev.current_player == 3, "In 4-player game with opening Reverse, turn goes to player 3")

	# Test 5: Opening card - Reverse in 2-player acts as skip
	var gs_rev2 = GameState.new()
	var rev2_players = _create_players(2)
	gs_rev2.setup_round(rev2_players, null, null, yellow_rev, 7)
	assert(gs_rev2.current_player == 1, "In 2-player game, Reverse skips player 0 so player 1 starts")

	# Test 6: Opening card - Draw Two forces player 0 to draw 2 and skip
	var gs_draw2 = GameState.new()
	var draw2_players = _create_players(4)
	var green_draw2 = Card.create_action(Constants.CardColor.GREEN, Constants.CardType.DRAW_TWO)
	gs_draw2.setup_round(draw2_players, null, null, green_draw2, 7)
	assert(gs_draw2.get_top_card() == green_draw2, "Opening card is Green Draw Two")
	assert(draw2_players[0].hand_size() == 9, "Player 0 should have drawn 2 cards (total 9, got %d)" % draw2_players[0].hand_size())
	assert(gs_draw2.current_player == 1, "Player 0 should be skipped, current is 1")

	# Test 7: Opening card - Wild allows choosing active color
	var gs_wild = GameState.new()
	var wild_players = _create_players(4)
	var wild_card = Card.create_wild()
	gs_wild.setup_round(wild_players, null, null, wild_card, 7)
	assert(gs_wild.get_top_card() == wild_card, "Opening card is Wild")
	assert(gs_wild.get_active_color() == Constants.CardColor.WILD, "Active color is initially WILD")
	assert(gs_wild.current_player == 0, "Player 0 starts on Wild")

	# Test 8: Custom hand size (e.g. 5 cards)
	var gs_custom = GameState.new()
	var custom_players = _create_players(2)
	gs_custom.setup_round(custom_players, null, null, red_5, 5)
	assert(custom_players[0].hand_size() == 5, "Player 1 should have 5 cards")
	assert(custom_players[1].hand_size() == 5, "Player 2 should have 5 cards")

	# Test 9: Snapshot serialization with hand hiding
	var p1_id = players[0].id
	var snapshot = gs.to_dict(p1_id)
	assert(snapshot["is_round_active"] == true, "Snapshot reports round active")
	assert(snapshot["round_number"] == 1, "Snapshot reports round 1")
	assert(snapshot["players"].size() == 4, "Snapshot has 4 players")
	# p1's hand should be visible
	assert(snapshot["players"][0]["hand"].size() == 7, "p1 hand visible")
	# p2, p3, p4 hands should be empty (hidden) but card_count == 7
	for i in range(1, 4):
		assert(snapshot["players"][i]["hand"].is_empty(), "Opponent hand hidden")
		assert(snapshot["players"][i]["card_count"] == 7, "Opponent card count preserved")

	# Test 10: reset_round cleans state
	gs.reset_round()
	assert(gs.is_round_active == false, "Round should no longer be active")
	assert(gs.current_player == -1, "current_player should be -1")
	assert(players[0].hand_size() == 0, "p1 hand cleared")
	# Test 10: reset_round cleans state
	gs.reset_round()
	assert(gs.is_round_active == false, "Round should no longer be active")
	assert(gs.current_player == -1, "current_player should be -1")
	assert(players[0].hand_size() == 0, "p1 hand cleared")


# ===========================================================================
# T012: Play Card State Transition Tests
# ===========================================================================

	# Test 11: Play same-color card
	var gs_play = GameState.new()
	var play_players = _create_players(2)
	var red_5 = Card.create_number(Constants.CardColor.RED, 5)
	gs_play.setup_round(play_players, null, null, red_5, 7)
	assert(gs_play.is_round_active == true)

	var cp = gs_play.get_current_player()
	var card_to_play = cp.hand[0]
	var success = gs_play.play_card(cp, card_to_play)

	assert(success == true, "Play card should succeed for same-color")
	assert(cp.hand_size() == 6, "Hand should have 6 cards after play")
	assert(gs_play.get_top_card() == card_to_play, "Card should be on discard pile")
	assert(gs_play.get_active_color() == card_to_play.color, "Active color should update")

	# Turn should advance to next player
	var next_player = gs_play.get_current_player()
	assert(next_player != cp, "Turn should advance to next player")


	# Test 12: Play non-current player should fail
	var gs_auth = GameState.new()
	var auth_players = _create_players(2)
	gs_auth.setup_round(auth_players, null, null, red_5, 7)

	var non_current = auth_players[1] if gs_auth.get_current_player() == auth_players[0] else auth_players[0]
	var auth_card = Card.create_number(Constants.CardColor.RED, 5)
	non_current.add_card(auth_card)

	var fail_success = gs_auth.play_card(non_current, auth_card)
	assert(fail_success == false, "Play card should fail for non-current player")
	assert(non_current.hand_size() == 7, "Hand should be unchanged")


	# Test 13: Play card not in hand should fail
	var gs_card_not_found = GameState.new()
	var not_found_players = _create_players(2)
	gs_card_not_found.setup_round(not_found_players, null, null, red_5, 7)

	var cp_not_found = gs_card_not_found.get_current_player()
	var fake_card = Card.create_number(Constants.CardColor.RED, 9)
	# Don't add to hand

	var wild_unchosen_success = gs_wild_unchosen.play_card(cp_wild2, wild_card2, -1)
	assert(wild_unchosen_success == true)
	assert(cp_wild2.hand_size() == 6)
	assert(gs_wild_unchosen.get_active_color() == Constants.CardColor.WILD, "Active color should stay WILD")


	# Test 16: Play SKIP card (should advance turn by 2 steps)
	var gs_skip = GameState.new()
	var skip_players = _create_players(3)
	var orange_top = Card.create_number(Constants.CardColor.YELLOW, 5)
	gs_skip.setup_round(skip_players, null, null, orange_top, 7)

	var cp_skip = gs_skip.get_current_player()
	var skip_card = Card.create_action(Constants.CardColor.RED, Constants.CardType.SKIP)
	cp_skip.add_card(skip_card)

	var skip_success = gs_skip.play_card(cp_skip, skip_card)
	assert(skip_success == true)

	# SKIP advances turn by 2 steps
	var original_idx = gs_skip.current_player
	var advanced_idx = gs_skip.turn_order.get_next_index(2)
	assert(gs_skip.current_player == advanced_idx, "Turn should advance by 2 for SKIP")


	# Test 17: Play DRAW_TWO card (should advance turn by 2 steps)
	var gs_draw2 = GameState.new()
	var draw2_players = _create_players(3)
	var purple_top = Card.create_number(Constants.CardColor.GREEN, 5)
	gs_draw2.setup_round(draw2_players, null, null, purple_top, 7)

	var cp_draw2 = gs_draw2.get_current_player()
	var draw2_card = Card.create_action(Constants.CardColor.RED, Constants.CardType.DRAW_TWO)
	cp_draw2.add_card(draw2_card)

	var draw2_success = gs_draw2.play_card(cp_draw2, draw2_card)
	assert(draw2_success == true)

	# DRAW_TWO advances turn by 2 steps
	var original_draw2_idx = gs_draw2.current_player
	var advanced_draw2_idx = gs_draw2.turn_order.get_next_index(2)
	assert(gs_draw2.current_player == advanced_draw2_idx, "Turn should advance by 2 for DRAW_TWO")


	# Test 18: Play REVERSE card (should reverse direction and advance 1 step)
	var gs_reverse = GameState.new()
	var reverse_players = _create_players(4)
	var pink_top = Card.create_number(Constants.CardColor.BLUE, 5)
	gs_reverse.setup_round(reverse_players, null, null, pink_top, 7)

	var cp_reverse = gs_reverse.get_current_player()
	var reverse_card = Card.create_action(Constants.CardColor.RED, Constants.CardType.REVERSE)
	cp_reverse.add_card(reverse_card)

	var reverse_success = gs_reverse.play_card(cp_reverse, reverse_card)
	assert(reverse_success == true)

	# REVERSE reverses direction
	var original_dir = gs_reverse.turn_order.direction
	assert(gs_reverse.play_card(cp_reverse, reverse_card))
	assert(gs_reverse.turn_order.direction != original_dir, "Direction should be reversed after playing REVERSE")


func _print_summary():
	print("\n" + "=" * 60)
	print("T012 Play-Card State Transition Tests Complete!")
	print("=" * 60)
	print("✓ Card leaves player's hand")
	print("✓ Card enters discard pile")
	print("✓ Active color updates when needed")
	print("✓ Turn advances according to card type (DRAW_TWO, SKIP advance by 2)")
	print("=" * 60)


_print_summary()
	var wild_unchosen_success = gs_wild_unchosen.play_card(cp_wild2, wild_card2, -1)
	assert(wild_unchosen_success == true)
	assert(cp_wild2.hand_size() == 6)
	assert(gs_wild_unchosen.get_active_color() == Constants.CardColor.WILD, "Active color should stay WILD")


	# Test 16: Play SKIP card (should advance turn by 2 steps)
	var gs_skip = GameState.new()
	var skip_players = _create_players(3)
	var orange_top = Card.create_number(Constants.CardColor.YELLOW, 5)
	gs_skip.setup_round(skip_players, null, null, orange_top, 7)

	var cp_skip = gs_skip.get_current_player()
	var skip_card = Card.create_action(Constants.CardColor.RED, Constants.CardType.SKIP)
	cp_skip.add_card(skip_card)

	var skip_success = gs_skip.play_card(cp_skip, skip_card)
	assert(skip_success == true)

	# SKIP advances turn by 2 steps
	var original_idx = gs_skip.current_player
	var advanced_idx = gs_skip.turn_order.get_next_index(2)
	assert(gs_skip.current_player == advanced_idx, "Turn should advance by 2 for SKIP")


	# Test 17: Play DRAW_TWO card (should advance turn by 2 steps)
	var gs_draw2 = GameState.new()
	var draw2_players = _create_players(3)
	var purple_top = Card.create_number(Constants.CardColor.GREEN, 5)
	gs_draw2.setup_round(draw2_players, null, null, purple_top, 7)

	var cp_draw2 = gs_draw2.get_current_player()
	var draw2_card = Card.create_action(Constants.CardColor.RED, Constants.CardType.DRAW_TWO)
	cp_draw2.add_card(draw2_card)

	var draw2_success = gs_draw2.play_card(cp_draw2, draw2_card)
	assert(draw2_success == true)

	# DRAW_TWO advances turn by 2 steps
	var original_draw2_idx = gs_draw2.current_player
	var advanced_draw2_idx = gs_draw2.turn_order.get_next_index(2)
	assert(gs_draw2.current_player == advanced_draw2_idx, "Turn should advance by 2 for DRAW_TWO")


	# Test 18: Play REVERSE card (should reverse direction and advance 1 step)
	var gs_reverse = GameState.new()
	var reverse_players = _create_players(4)
	var pink_top = Card.create_number(Constants.CardColor.BLUE, 5)
	gs_reverse.setup_round(reverse_players, null, null, pink_top, 7)

	var cp_reverse = gs_reverse.get_current_player()
	var reverse_card = Card.create_action(Constants.CardColor.RED, Constants.CardType.REVERSE)
	cp_reverse.add_card(reverse_card)

	var reverse_success = gs_reverse.play_card(cp_reverse, reverse_card)
	assert(reverse_success == true)

	# REVERSE reverses direction
	var original_dir = gs_reverse.turn_order.direction
	assert(gs_reverse.play_card(cp_reverse, reverse_card))
	assert(gs_reverse.turn_order.direction != original_dir, "Direction should be reversed after playing REVERSE")

func _print_summary():
	print("\n" + "=" * 60)
	print("T012 Play-Card State Transition Tests Complete!")
	print("=" * 60)
	print("✓ Card leaves player's hand")
	print("✓ Card enters discard pile")
	print("✓ Active color updates when needed")
	print("✓ Turn advances according to card type (DRAW_TWO, SKIP advance by 2)")
	print("=" * 60)


_print_summary()
	var fake_success = gs_card_not_found.play_card(cp_not_found, fake_card)
	assert(fake_success == false, "Play card should fail for card not in hand")
	assert(cp_not_found.hand_size() == 7, "Hand should be unchanged")


	# Test 14: Play Wild card with chosen color
	var gs_wild_play = GameState.new()
	var wild_players = _create_players(2)
	var green_top = Card.create_number(Constants.CardColor.GREEN, 5)
	gs_wild_play.setup_round(wild_players, null, null, green_top, 7)

	var cp_wild = gs_wild_play.get_current_player()
	var wild_card = Card.create_wild()
	cp_wild.add_card(wild_card)

	var wild_success = gs_wild_play.play_card(cp_wild, wild_card, Constants.CardColor.YELLOW)
	assert(wild_success == true)
	assert(cp_wild.hand_size() == 6)
	assert(gs_wild_play.get_active_color() == Constants.CardColor.YELLOW, "Active color should be YELLOW")
	assert(gs_wild_play.get_top_card() == wild_card)


	# Test 15: Play Wild card without chosen color (active color stays WILD)
	var gs_wild_unchosen = GameState.new()
	var unchosen_players = _create_players(2)
	var blue_top = Card.create_number(Constants.CardColor.BLUE, 5)
	gs_wild_unchosen.setup_round(unchosen_players, null, null, blue_top, 7)

	var cp_wild2 = gs_wild_unchosen.get_current_player()
	var wild_card2 = Card.create_wild()
	cp_wild2.add_card(wild_card2)

	var wild_unchosen_success = gs_wild_unchosen.play_card(cp_wild2, wild_card2, -1)
	assert(wild_unchosen_success == true)
	assert(cp_wild2.hand_size() == 6)
	assert(gs_wild_unchosen.get_active_color() == Constants.CardColor.WILD, "Active color should stay WILD")
