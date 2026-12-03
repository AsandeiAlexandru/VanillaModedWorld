--- Observatory Joker
--- Uncommon Joker
--- Once per round, creates a Zodiac card if played hand contains a scoring Stone Card, Heart, Club, Diamond, and Spade.

local function is_stone(c)
    return c and ((SMODS.has_enhancement and SMODS.has_enhancement(c, 'm_stone'))
        or (c.ability and (c.ability.name == 'Stone Card' or c.ability.effect == 'Stone Card'))
        or (c.config and c.config.center == G.P_CENTERS.m_stone))
end

local function has_all_suits_and_stone(scoring_hand)
    if not scoring_hand then return false end

    local has_stone = false
    local suits = {
        Hearts = 0,
        Diamonds = 0,
        Spades = 0,
        Clubs = 0
    }

    -- First pass: Stone Cards + regular suited cards
    for i = 1, #scoring_hand do
        local c = scoring_hand[i]
        if c and not c.debuff then
            if is_stone(c) then
                has_stone = true
            elseif not SMODS.has_any_suit(c) then
                if c:is_suit('Hearts', true) and suits.Hearts == 0 then suits.Hearts = suits.Hearts + 1
                elseif c:is_suit('Diamonds', true) and suits.Diamonds == 0 then suits.Diamonds = suits.Diamonds + 1
                elseif c:is_suit('Spades', true) and suits.Spades == 0 then suits.Spades = suits.Spades + 1
                elseif c:is_suit('Clubs', true) and suits.Clubs == 0 then suits.Clubs = suits.Clubs + 1
                end
            end
        end
    end

    -- Second pass: Wild / any-suit cards fill remaining missing suits (matches Flower Pot)
    for i = 1, #scoring_hand do
        local c = scoring_hand[i]
        if c and not c.debuff and not is_stone(c) and SMODS.has_any_suit(c) then
            if c:is_suit('Hearts') and suits.Hearts == 0 then suits.Hearts = suits.Hearts + 1
            elseif c:is_suit('Diamonds') and suits.Diamonds == 0 then suits.Diamonds = suits.Diamonds + 1
            elseif c:is_suit('Spades') and suits.Spades == 0 then suits.Spades = suits.Spades + 1
            elseif c:is_suit('Clubs') and suits.Clubs == 0 then suits.Clubs = suits.Clubs + 1
            end
        end
    end

    return has_stone and suits.Hearts > 0 and suits.Diamonds > 0 and suits.Spades > 0 and suits.Clubs > 0
end

SMODS.Atlas {
    key = "j_observatory",
    path = "j_observatory.png",
    px = 71,
    py = 95
}

SMODS.Joker {
    name = "Observatory",
    key = "observatory",
    atlas = "j_observatory",
    pos = { x = 0, y = 0 },
    rarity = 2, -- Uncommon
    cost = 6,
    unlocked = true,
    discovered = true,
    blueprint_compat = true,
    config = { extra = { triggered = false } },
    loc_txt = {
        name = "Observatory",
        text = {
            "Once per round, creates a",
            "{C:zodiac}Zodiac{} card if played hand",
            "contains a scoring {C:attention}Stone Card{},",
            "{C:hearts}Heart{}, {C:clubs}Club{}, {C:diamonds}Diamond{}, and {C:spades}Spade{}",
            "{C:inactive}(#1#){}"
        }
    },
    loc_vars = function(self, info_queue, card)
        info_queue[#info_queue + 1] = G.P_CENTERS.m_stone
        local status = (card.ability and card.ability.extra and card.ability.extra.triggered) and "Used this round" or "Available"
        return { vars = { status } }
    end,
    calculate = function(self, card, context)
        if (context.setting_blind or context.end_of_round) and not context.blueprint and not context.repetition and not context.individual then
            card.ability.extra.triggered = false
        end

        if context.joker_main and context.scoring_hand and not card.ability.extra.triggered then
            if has_all_suits_and_stone(context.scoring_hand) then
                if G.consumeables and G.consumeables.cards and G.consumeables.config
                    and (#G.consumeables.cards + (G.GAME.consumeable_buffer or 0) < G.consumeables.config.card_limit) then
                    card.ability.extra.triggered = true
                    G.GAME.consumeable_buffer = (G.GAME.consumeable_buffer or 0) + 1
                    G.E_MANAGER:add_event(Event({
                        trigger = 'before',
                        delay = 0.0,
                        func = function()
                            local zcard = create_card('Zodiac', G.consumeables, nil, nil, nil, nil, nil, 'obs')
                            zcard:add_to_deck()
                            G.consumeables:emplace(zcard)
                            G.GAME.consumeable_buffer = math.max(0, (G.GAME.consumeable_buffer or 1) - 1)
                            return true
                        end
                    }))
                    return {
                        message = "+1 Zodiac!",
                        colour = HEX("D4A238"),
                        card = card
                    }
                end
            end
        end
    end
}
