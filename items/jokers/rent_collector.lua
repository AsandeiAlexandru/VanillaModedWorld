--- Rent Collector Joker
--- Rare Joker
--- Gives +2 Joker slots, but deducts -$10 at end of round.

SMODS.Atlas {
    key = "j_rent_collector",
    path = "j_rent_collector.png",
    px = 71,
    py = 95
}

SMODS.Joker {
    name = "Rent Collector",
    key = "rent_collector",
    atlas = "j_rent_collector",
    pos = { x = 0, y = 0 },
    rarity = 3, -- Rare
    cost = 8,
    unlocked = true,
    discovered = true,
    blueprint_compat = false,
    eternal_compat = true,
    perishable_compat = true,
    config = { extra = { slots = 2, dollars = 10 } },
    loc_txt = {
        name = "Rent Collector",
        text = {
            "{C:dark_edition}+#1#{} Joker slots,",
            "{C:red}-$#2#{} at end of round"
        }
    },
    loc_vars = function(self, info_queue, card)
        local slots = (card and card.ability and card.ability.extra and card.ability.extra.slots) or self.config.extra.slots
        local dollars = (card and card.ability and card.ability.extra and card.ability.extra.dollars) or self.config.extra.dollars
        return { vars = { slots, dollars } }
    end,
    add_to_deck = function(self, card, from_debuff)
        if G.jokers and G.jokers.config then
            G.jokers.config.card_limit = G.jokers.config.card_limit + card.ability.extra.slots
        end
    end,
    remove_from_deck = function(self, card, from_debuff)
        if G.jokers and G.jokers.config then
            G.jokers.config.card_limit = G.jokers.config.card_limit - card.ability.extra.slots
        end
    end,
    calculate = function(self, card, context)
        if context.end_of_round and not context.blueprint and not context.individual and not context.repetition then
            ease_dollars(-card.ability.extra.dollars)
            return {
                message = "-$" .. card.ability.extra.dollars,
                colour = G.C.RED
            }
        end
    end
}
