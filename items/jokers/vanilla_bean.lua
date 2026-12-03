--- Vanilla Bean Joker
--- Uncommon Joker (Food archetype)
--- Gives +3 Hands, loses -1 Hand every round played, self-destructs when Hands reach 0.

SMODS.Atlas {
    key = "j_vanilla_bean",
    path = "j_vanilla_bean.png",
    px = 71,
    py = 95
}

SMODS.Joker {
    name = "Vanilla Bean",
    key = "vanilla_bean",
    atlas = "j_vanilla_bean",
    pos = { x = 0, y = 0 },
    rarity = 2, -- Uncommon
    cost = 6,
    unlocked = true,
    discovered = true,
    blueprint_compat = false,
    eternal_compat = false,
    perishable_compat = true,
    config = { extra = { hands = 3, hand_mod = 1 } },
    loc_txt = {
        name = "Vanilla Bean",
        text = {
            "{C:blue}+#1#{} Hands,",
            "{C:red}-#2#{} Hand every round played"
        }
    },
    loc_vars = function(self, info_queue, card)
        local hands = (card and card.ability and card.ability.extra and card.ability.extra.hands) or self.config.extra.hands
        local hand_mod = (card and card.ability and card.ability.extra and card.ability.extra.hand_mod) or self.config.extra.hand_mod
        return { vars = { hands, hand_mod } }
    end,
    add_to_deck = function(self, card, from_debuff)
        G.GAME.round_resets.hands = G.GAME.round_resets.hands + card.ability.extra.hands
        ease_hands_played(card.ability.extra.hands)
    end,
    remove_from_deck = function(self, card, from_debuff)
        G.GAME.round_resets.hands = G.GAME.round_resets.hands - card.ability.extra.hands
    end,
    calculate = function(self, card, context)
        -- Reduces by -1 Hand every round played, dissolves when reaching 0
        if context.end_of_round and not context.blueprint and not context.repetition and not context.individual then
            if card.ability.extra.hands - card.ability.extra.hand_mod <= 0 then
                G.GAME.round_resets.hands = G.GAME.round_resets.hands - card.ability.extra.hand_mod
                G.E_MANAGER:add_event(Event({
                    func = function()
                        play_sound('tarot1')
                        card.T.r = -0.2
                        card:juice_up(0.3, 0.4)
                        card.states.drag.is = true
                        card.children.center.pinch.x = true
                        G.E_MANAGER:add_event(Event({
                            trigger = 'after',
                            delay = 0.3,
                            blockable = false,
                            func = function()
                                G.jokers:remove_card(card)
                                card:remove()
                                card = nil
                                return true
                            end
                        }))
                        return true
                    end
                }))
                return {
                    message = localize('k_eaten_ex'),
                    colour = G.C.FILTER
                }
            else
                card.ability.extra.hands = card.ability.extra.hands - card.ability.extra.hand_mod
                G.GAME.round_resets.hands = G.GAME.round_resets.hands - card.ability.extra.hand_mod
                return {
                    message = "-" .. card.ability.extra.hand_mod .. " Hand",
                    colour = G.C.RED
                }
            end
        end
    end
}
