--- Cocoa Bean Joker
--- Uncommon Joker (Food archetype)
--- Gives +4 Discards, loses -1 Discard every round played, self-destructs when Discards reach 0.

SMODS.Atlas {
    key = "j_cocoa_bean",
    path = "j_cocoa_bean.png",
    px = 71,
    py = 95
}

SMODS.Joker {
    name = "Cocoa Bean",
    key = "cocoa_bean",
    atlas = "j_cocoa_bean",
    pos = { x = 0, y = 0 },
    rarity = 2, -- Uncommon
    cost = 6,
    unlocked = true,
    discovered = true,
    blueprint_compat = false,
    eternal_compat = false,
    perishable_compat = true,
    config = { extra = { discards = 4, discard_mod = 1 } },
    loc_txt = {
        name = "Cocoa Bean",
        text = {
            "{C:chips}+#1#{} Discards,",
            "{C:red}-#2#{} Discard every round played"
        }
    },
    loc_vars = function(self, info_queue, card)
        local discards = (card and card.ability and card.ability.extra and card.ability.extra.discards) or self.config.extra.discards
        local discard_mod = (card and card.ability and card.ability.extra and card.ability.extra.discard_mod) or self.config.extra.discard_mod
        return { vars = { discards, discard_mod } }
    end,
    add_to_deck = function(self, card, from_debuff)
        G.GAME.round_resets.discards = G.GAME.round_resets.discards + card.ability.extra.discards
        ease_discard(card.ability.extra.discards)
    end,
    remove_from_deck = function(self, card, from_debuff)
        G.GAME.round_resets.discards = G.GAME.round_resets.discards - card.ability.extra.discards
    end,
    calculate = function(self, card, context)
        -- Reduces by -1 Discard every round played, dissolves when reaching 0
        if context.end_of_round and not context.blueprint and not context.repetition and not context.individual then
            if card.ability.extra.discards - card.ability.extra.discard_mod <= 0 then
                G.GAME.round_resets.discards = G.GAME.round_resets.discards - card.ability.extra.discard_mod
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
                card.ability.extra.discards = card.ability.extra.discards - card.ability.extra.discard_mod
                G.GAME.round_resets.discards = G.GAME.round_resets.discards - card.ability.extra.discard_mod
                return {
                    message = "-" .. card.ability.extra.discard_mod .. " Discard",
                    colour = G.C.RED
                }
            end
        end
    end
}
