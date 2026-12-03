--- Crucible Spectral Card
--- Select up to 3 cards, remove their Editions and earn $6 for each.

SMODS.Atlas {
    key = "c_crucible",
    path = "c_crucible.png",
    px = 71,
    py = 95
}

SMODS.Consumable {
    set = "Spectral",
    key = "crucible",
    loc_txt = {
        name = "Crucible",
        text = {
            "Select up to {C:attention}#1#{} cards,",
            "remove their {C:dark_edition}Editions{}",
            "and earn {C:money}$#2#{} for each"
        }
    },
    config = { max_highlighted = 3, extra = { dollars = 6 } },
    loc_vars = function(self, info_queue, card)
        return { vars = { self.config.max_highlighted, self.config.extra.dollars } }
    end,
    atlas = "c_crucible",
    pos = { x = 0, y = 0 },
    cost = 4,
    can_use = function(self, card)
        if G.hand and G.hand.highlighted and #G.hand.highlighted >= 1 and #G.hand.highlighted <= self.config.max_highlighted then
            for _, c in ipairs(G.hand.highlighted) do
                if c.edition then return true end
            end
        end
        return false
    end,
    use = function(self, card, area, copier)
        local used_spectral = copier or card
        if not G.hand or not G.hand.highlighted then return end

        local targets = {}
        for _, c in ipairs(G.hand.highlighted) do
            if c.edition then
                targets[#targets + 1] = c
            end
        end

        if #targets == 0 then return end

        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.4,
            func = function()
                play_sound('tarot1')
                used_spectral:juice_up(0.3, 0.5)
                return true
            end
        }))

        local total_earned = #targets * self.config.extra.dollars

        for i = 1, #targets do
            local target_card = targets[i]
            G.E_MANAGER:add_event(Event({
                trigger = 'after',
                delay = 0.2,
                func = function()
                    if target_card then
                        play_sound('coin1')
                        target_card:juice_up(0.3, 0.3)
                        target_card:set_edition(nil, true)
                    end
                    return true
                end
            }))
        end

        G.E_MANAGER:add_event(Event({
            trigger = 'after',
            delay = 0.3,
            func = function()
                ease_dollars(total_earned)
                return true
            end
        }))
    end
}
