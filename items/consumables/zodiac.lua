--- Zodiac Consumable Type, 12 Zodiac Cards, Scoring Hooks, and Astral Booster Packs
--- Permanent, stackable Suit upgrades ("Planets for Suits"), found in Astral Booster Packs.

-- =============================================================================
-- 1. ZODIAC CONSUMABLE TYPE
-- =============================================================================
SMODS.ConsumableType {
    key = "Zodiac",
    primary_colour = HEX("D4A238"),   -- Gilded Gold
    secondary_colour = HEX("2B2E42"), -- Deep Obsidian Slate
    collection_rows = { 6, 6 },       -- 12 Zodiac cards across 2 rows
    shop_rate = 0,                    -- Booster Pack exclusive (like Spectrals)
    default = "c_vmw_aries",
    loc_txt = {
        name = "Zodiac",
        collection = "Zodiac Cards",
        undiscovered = {
            name = "Not Discovered",
            text = {
                "Purchase or use",
                "this card in an",
                "unseeded run to",
                "learn what it does"
            }
        }
    }
}

-- Register {C:zodiac} colour tag for tooltips & Astral Packs
if G.ARGS and G.ARGS.LOC_COLOURS then
    G.ARGS.LOC_COLOURS.zodiac = HEX("D4A238")
end

-- =============================================================================
-- 2. LEVEL TRACKING & SCORING HELPERS
-- =============================================================================
local function get_zodiac_level(key)
    if G.GAME and G.GAME.vmw_zodiacs then
        return G.GAME.vmw_zodiacs[key] or 0
    end
    return 0
end

local function level_up_zodiac(sign_key, card)
    G.GAME.vmw_zodiacs = G.GAME.vmw_zodiacs or {}
    G.GAME.vmw_zodiacs[sign_key] = (G.GAME.vmw_zodiacs[sign_key] or 0) + 1
    local new_lvl = G.GAME.vmw_zodiacs[sign_key]

    G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = 0.25,
        func = function()
            play_sound('tarot1')
            if card then card:juice_up(0.3, 0.5) end
            return true
        end
    }))

    G.E_MANAGER:add_event(Event({
        trigger = 'after',
        delay = 0.3,
        func = function()
            if card then
                card_eval_status_text(card, 'extra', nil, nil, nil, {
                    message = localize('k_level_up_ex') .. " (" .. new_lvl .. ")",
                    colour = G.C.GOLD
                })
            end
            return true
        end
    }))
end

-- Hook mod-level individual card calculation for Zodiac suit bonuses
local prev_mod_calculate = SMODS.current_mod.calculate
SMODS.current_mod.calculate = function(self, context)
    local prev_ret = prev_mod_calculate and prev_mod_calculate(self, context)

    if not G.GAME or not G.GAME.vmw_zodiacs then
        return prev_ret
    end

    local z = G.GAME.vmw_zodiacs

    -- A. Scored playing cards (G.play)
    if context.individual and context.cardarea == G.play and context.other_card and not context.other_card.debuff then
        local c = context.other_card
        local chips = 0
        local mult = 0
        local x_mult = 1
        local dollars = 0

        -- Hearts (Fire): Aries (+4 Mult), Leo (+5 Chips), Sagittarius (X1.1 + 0.05/lvl)
        if c:is_suit("Hearts") then
            local aries = z.aries or 0
            local leo = z.leo or 0
            local sag = z.sagittarius or 0
            if aries > 0 then mult = mult + 4 * aries end
            if leo > 0 then chips = chips + 5 * leo end
            if sag > 0 then x_mult = x_mult * (1.1 + 0.05 * (sag - 1)) end
        end

        -- Clubs (Water): Scorpio (+3 Mult), Cancer (+10 Chips), Pisces (+5 Chips & +1 Mult)
        if c:is_suit("Clubs") then
            local scorpio = z.scorpio or 0
            local cancer = z.cancer or 0
            local pisces = z.pisces or 0
            if scorpio > 0 then mult = mult + 3 * scorpio end
            if cancer > 0 then chips = chips + 10 * cancer end
            if pisces > 0 then
                chips = chips + 5 * pisces
                mult = mult + 1 * pisces
            end
        end

        -- Diamonds (Air): Libra (+2 Mult), Gemini (+15 Chips), Aquarius (Last scored Diamond: +$1/lvl)
        if c:is_suit("Diamonds") then
            local libra = z.libra or 0
            local gemini = z.gemini or 0
            local aquarius = z.aquarius or 0
            if libra > 0 then mult = mult + 2 * libra end
            if gemini > 0 then chips = chips + 15 * gemini end
            if aquarius > 0 and context.scoring_hand then
                local last_diamond = nil
                for i = #context.scoring_hand, 1, -1 do
                    local sc = context.scoring_hand[i]
                    if sc and not sc.debuff and sc:is_suit("Diamonds") then
                        last_diamond = sc
                        break
                    end
                end
                if c == last_diamond then
                    dollars = dollars + aquarius
                end
            end
        end

        -- Spades (Earth): Virgo (+1 Mult), Taurus (+20 Chips)
        if c:is_suit("Spades") then
            local virgo = z.virgo or 0
            local taurus = z.taurus or 0
            if virgo > 0 then mult = mult + 1 * virgo end
            if taurus > 0 then chips = chips + 20 * taurus end
        end

        if chips > 0 or mult > 0 or x_mult > 1 or dollars > 0 then
            local ret = { card = c }
            if chips > 0 then ret.chips = chips end
            if mult > 0 then ret.mult = mult end
            if x_mult > 1 then ret.x_mult = x_mult end
            if dollars > 0 then ret.dollars = dollars end
            return ret
        end
    end

    -- B. Cards held in hand (G.hand): Capricorn (Spades held in hand give +10 Chips & +1 Mult/lvl)
    if context.individual and context.cardarea == G.hand and not context.end_of_round and context.other_card and not context.other_card.debuff then
        local c = context.other_card
        local capricorn = z.capricorn or 0
        if capricorn > 0 and c:is_suit("Spades") then
            return {
                chips = 10 * capricorn,
                mult = 1 * capricorn,
                card = c
            }
        end
    end

    return prev_ret
end

-- =============================================================================
-- 3. ALL 12 ZODIAC CARDS
-- =============================================================================
local ZODIAC_DEFS = {
    -- --- HEARTS (FIRE) ---
    {
        key = "aries",
        name = "Aries",
        suit_colour = "hearts",
        suit_name = "Heart",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:mult}+#3#{} Mult {C:inactive}(Next: +#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Heart", 4, 4 * (lvl + 1) } end
    },
    {
        key = "leo",
        name = "Leo",
        suit_colour = "hearts",
        suit_name = "Heart",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:chips}+#3#{} Chips {C:inactive}(Next: +#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Heart", 5, 5 * (lvl + 1) } end
    },
    {
        key = "sagittarius",
        name = "Sagittarius",
        suit_colour = "hearts",
        suit_name = "Heart",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{X:mult,C:white}X#3#{} Mult {C:inactive}(Next: X#4#){}"
        },
        vars_fn = function(lvl)
            local step = (lvl == 0) and 1.1 or 0.05
            local nxt = (lvl == 0) and 1.1 or (1.1 + 0.05 * lvl)
            return { lvl, "Heart", step, nxt }
        end
    },

    -- --- CLUBS (WATER) ---
    {
        key = "scorpio",
        name = "Scorpio",
        suit_colour = "clubs",
        suit_name = "Club",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:mult}+#3#{} Mult {C:inactive}(Next: +#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Club", 3, 3 * (lvl + 1) } end
    },
    {
        key = "cancer",
        name = "Cancer",
        suit_colour = "clubs",
        suit_name = "Club",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:chips}+#3#{} Chips {C:inactive}(Next: +#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Club", 10, 10 * (lvl + 1) } end
    },
    {
        key = "pisces",
        name = "Pisces",
        suit_colour = "clubs",
        suit_name = "Club",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:chips}+#3#{} Chips and {C:mult}+#4#{} Mult"
        },
        vars_fn = function(lvl) return { lvl, "Club", 5, 1 } end
    },

    -- --- DIAMONDS (AIR) ---
    {
        key = "libra",
        name = "Libra",
        suit_colour = "diamonds",
        suit_name = "Diamond",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:mult}+#3#{} Mult {C:inactive}(Next: +#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Diamond", 2, 2 * (lvl + 1) } end
    },
    {
        key = "gemini",
        name = "Gemini",
        suit_colour = "diamonds",
        suit_name = "Diamond",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:chips}+#3#{} Chips {C:inactive}(Next: +#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Diamond", 15, 15 * (lvl + 1) } end
    },
    {
        key = "aquarius",
        name = "Aquarius",
        suit_colour = "diamonds",
        suit_name = "Diamond",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "the {C:attention}last{} scored {V:2}#2#{} card",
            "each hand {C:money}+$#3#{} {C:inactive}(Next: +$#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Diamond", 1, lvl + 1 } end
    },

    -- --- SPADES (EARTH) ---
    {
        key = "virgo",
        name = "Virgo",
        suit_colour = "spades",
        suit_name = "Spade",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:mult}+#3#{} Mult {C:inactive}(Next: +#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Spade", 1, 1 * (lvl + 1) } end
    },
    {
        key = "taurus",
        name = "Taurus",
        suit_colour = "spades",
        suit_name = "Spade",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} Permanently grant",
            "each scored {V:2}#2#{} card",
            "{C:chips}+#3#{} Chips {C:inactive}(Next: +#4#){}"
        },
        vars_fn = function(lvl) return { lvl, "Spade", 20, 20 * (lvl + 1) } end
    },
    {
        key = "capricorn",
        name = "Capricorn",
        suit_colour = "spades",
        suit_name = "Spade",
        text = {
            "{S:0.8}({S:0.8,V:1}lvl.#1#{S:0.8}){} {V:2}#2#{} cards",
            "held in hand permanently give",
            "{C:chips}+#3#{} Chips and {C:mult}+#4#{} Mult"
        },
        vars_fn = function(lvl) return { lvl, "Spade", 10, 1 } end
    },
}

local function get_suit_ui_colour(suit_key)
    if G.C and G.C.SUITS then
        if suit_key == "hearts" then return G.C.SUITS.Hearts end
        if suit_key == "clubs" then return G.C.SUITS.Clubs end
        if suit_key == "diamonds" then return G.C.SUITS.Diamonds end
        if suit_key == "spades" then return G.C.SUITS.Spades end
    end
    return G.C.FILTER
end

for _, def in ipairs(ZODIAC_DEFS) do
    local atlas_key = "c_" .. def.key
    SMODS.Atlas {
        key = atlas_key,
        path = "c_" .. def.key .. ".png",
        px = 71,
        py = 95
    }

    SMODS.Consumable {
        set = "Zodiac",
        key = def.key,
        atlas = atlas_key,
        pos = { x = 0, y = 0 },
        cost = 4,
        unlocked = true,
        discovered = true,
        loc_txt = {
            name = def.name,
            text = def.text
        },
        loc_vars = function(self, info_queue, card)
            local lvl = get_zodiac_level(def.key)
            local lvl_colour = (lvl <= 0) and G.C.UI.TEXT_DARK
                or (G.C and G.C.HAND_LEVELS and G.C.HAND_LEVELS[math.min(lvl + 1, 7)])
                or G.C.GOLD
            local vars = def.vars_fn(lvl)
            vars.colours = { lvl_colour, get_suit_ui_colour(def.suit_colour) }
            return { vars = vars }
        end,
        can_use = function(self, card)
            return true
        end,
        use = function(self, card, area, copier)
            local used = copier or card
            level_up_zodiac(def.key, used)
        end
    }
end

-- =============================================================================
-- 4. ASTRAL BOOSTER PACKS (Astral Pack: 1 in 3, Mega Astral Pack: 2 in 5)
-- =============================================================================
SMODS.Atlas {
    key = "astral_pack",
    path = "p_astral_1.png",
    px = 71,
    py = 95
}

SMODS.Atlas {
    key = "astral_pack_mega",
    path = "p_astral_mega_1.png",
    px = 71,
    py = 95
}

local function astral_pack_bg()
    ease_colour(G.C.DYN_UI.MAIN, HEX("D4A238"))
    ease_background_colour({
        new_colour = HEX("2B2E42"),
        special_colour = HEX("14151C"),
        contrast = 2
    })
end

local function create_zodiac_pack_card(self, card, i)
    return {
        set = "Zodiac",
        area = G.pack_cards,
        skip_materialize = true,
        soulable = true,
        key_append = "zod"
    }
end

SMODS.Booster {
    key = "astral_normal",
    atlas = "astral_pack",
    pos = { x = 0, y = 0 },
    kind = "Zodiac",
    cost = 4,
    weight = 0.7,
    config = { extra = 3, choose = 1 },
    discovered = true,
    loc_txt = {
        name = "Astral Pack",
        group_name = "Astral Pack",
        text = {
            "Choose {C:attention}#1#{} of up to",
            "{C:attention}#2#{C:zodiac} Zodiac{} cards to",
            "be used immediately"
        }
    },
    create_card = create_zodiac_pack_card,
    ease_background_colour = astral_pack_bg
}

-- =============================================================================
-- 5. ASTRAL SKIP TAG (Gives a free Mega Astral Pack)
-- =============================================================================
SMODS.Atlas {
    key = "tag_astral",
    path = "tag_astral.png",
    px = 34,
    py = 34
}

SMODS.Tag {
    key = "astral",
    atlas = "tag_astral",
    pos = { x = 0, y = 0 },
    min_ante = 2,
    discovered = true,
    loc_txt = {
        name = "Astral Tag",
        text = {
            "Gives a free",
            "{C:zodiac}Mega Astral Pack{}"
        }
    },
    apply = function(self, tag, context)
        if context.type == 'new_blind_choice' then
            local lock = tag.ID
            G.CONTROLLER.locks[lock] = true
            tag:yep('+', HEX("D4A238"), function()
                local key = 'p_vmw_astral_mega'
                local card = Card(
                    G.play.T.x + G.play.T.w / 2 - G.CARD_W * 1.27 / 2,
                    G.play.T.y + G.play.T.h / 2 - G.CARD_H * 1.27 / 2,
                    G.CARD_W * 1.27,
                    G.CARD_H * 1.27,
                    G.P_CARDS.empty,
                    G.P_CENTERS[key],
                    { bypass_discovery_center = true, bypass_discovery_ui = true }
                )
                card.cost = 0
                card.from_tag = true
                G.FUNCS.use_card({ config = { ref_table = card } })
                card:start_materialize()
                G.CONTROLLER.locks[lock] = nil
                return true
            end)
            tag.triggered = true
            return true
        end
    end
}

-- =============================================================================
-- 6. RUN INFO "SUITS" TAB (Displays active Zodiac upgrades per Suit)
-- =============================================================================
local function make_zodiac_stat_pill(sign_name, lvl, value_text, active_col)
    local is_active = lvl > 0
    local lvl_col = is_active and active_col or G.C.UI.TEXT_INACTIVE
    local val_col = is_active and G.C.WHITE or G.C.UI.TEXT_INACTIVE
    local bg_col = is_active and adjust_alpha(active_col, 0.25) or G.C.UI.TRANSPARENT_DARK

    return {
        n = G.UIT.C,
        config = {
            align = "cm",
            padding = 0.05,
            minw = 1.95,
            r = 0.08,
            colour = bg_col,
            outline = 0.8,
            outline_colour = is_active and active_col or G.C.L_BLACK
        },
        nodes = {
            {
                n = G.UIT.R,
                config = { align = "cm" },
                nodes = {
                    { n = G.UIT.T, config = { text = sign_name .. " (lvl." .. lvl .. ")", scale = 0.30, colour = lvl_col, shadow = true } }
                }
            },
            {
                n = G.UIT.R,
                config = { align = "cm" },
                nodes = {
                    { n = G.UIT.T, config = { text = value_text, scale = 0.33, colour = val_col, shadow = true } }
                }
            }
        }
    }
end

local function create_UIBox_zodiac_suits()
    local z = (G.GAME and G.GAME.vmw_zodiacs) or {}

    local suit_rows_cfg = {
        {
            label = "Hearts",
            element = "Fire",
            colour = get_suit_ui_colour("hearts"),
            pills = {
                { "Leo",         z.leo or 0,         "+" .. (5 * (z.leo or 0)) .. " Chips", G.C.CHIPS },
                { "Aries",       z.aries or 0,       "+" .. (4 * (z.aries or 0)) .. " Mult", G.C.MULT },
                { "Sagittarius", z.sagittarius or 0, "X" .. ((z.sagittarius or 0) > 0 and (1.1 + 0.05 * ((z.sagittarius or 0) - 1)) or 1) .. " Mult", G.C.RED },
            }
        },
        {
            label = "Clubs",
            element = "Water",
            colour = get_suit_ui_colour("clubs"),
            pills = {
                { "Cancer",  z.cancer or 0,  "+" .. (10 * (z.cancer or 0)) .. " Chips", G.C.CHIPS },
                { "Scorpio", z.scorpio or 0, "+" .. (3 * (z.scorpio or 0)) .. " Mult",   G.C.MULT },
                { "Pisces",  z.pisces or 0,  "+" .. (5 * (z.pisces or 0)) .. "C / +" .. (1 * (z.pisces or 0)) .. "M", G.C.BLUE },
            }
        },
        {
            label = "Diamonds",
            element = "Air",
            colour = get_suit_ui_colour("diamonds"),
            pills = {
                { "Gemini",   z.gemini or 0,   "+" .. (15 * (z.gemini or 0)) .. " Chips", G.C.CHIPS },
                { "Libra",    z.libra or 0,    "+" .. (2 * (z.libra or 0)) .. " Mult",    G.C.MULT },
                { "Aquarius", z.aquarius or 0, "+$" .. (z.aquarius or 0) .. " Last",      G.C.MONEY },
            }
        },
        {
            label = "Spades",
            element = "Earth",
            colour = get_suit_ui_colour("spades"),
            pills = {
                { "Taurus",    z.taurus or 0,    "+" .. (20 * (z.taurus or 0)) .. " Chips", G.C.CHIPS },
                { "Virgo",     z.virgo or 0,     "+" .. (1 * (z.virgo or 0)) .. " Mult",    G.C.MULT },
                { "Capricorn", z.capricorn or 0, "+" .. (10 * (z.capricorn or 0)) .. "C / +" .. (1 * (z.capricorn or 0)) .. "M Held", G.C.GREEN },
            }
        }
    }

    local rows = {}
    for _, sr in ipairs(suit_rows_cfg) do
        local pill_nodes = {}
        for _, p in ipairs(sr.pills) do
            pill_nodes[#pill_nodes + 1] = make_zodiac_stat_pill(p[1], p[2], p[3], p[4])
        end

        rows[#rows + 1] = {
            n = G.UIT.R,
            config = { align = "cm", padding = 0.05, r = 0.1, colour = G.C.BLACK },
            nodes = {
                {
                    n = G.UIT.C,
                    config = { align = "cm", minw = 1.65, padding = 0.06, r = 0.08, colour = adjust_alpha(sr.colour, 0.22) },
                    nodes = {
                        {
                            n = G.UIT.R,
                            config = { align = "cm" },
                            nodes = {
                                { n = G.UIT.T, config = { text = sr.label, scale = 0.42, colour = sr.colour, shadow = true } }
                            }
                        },
                        {
                            n = G.UIT.R,
                            config = { align = "cm" },
                            nodes = {
                                { n = G.UIT.T, config = { text = sr.element, scale = 0.27, colour = G.C.UI.TEXT_LIGHT, shadow = true } }
                            }
                        }
                    }
                },
                {
                    n = G.UIT.C,
                    config = { align = "cm", padding = 0.04 },
                    nodes = {
                        { n = G.UIT.R, config = { align = "cm", padding = 0.04 }, nodes = pill_nodes }
                    }
                }
            }
        }
    end

    rows[#rows + 1] = {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.06 },
        nodes = {
            { n = G.UIT.T, config = { text = "Upgrade Suits with Zodiac cards from Astral Packs", scale = 0.32, colour = HEX("D4A238"), shadow = true } }
        }
    }

    return {
        n = G.UIT.ROOT,
        config = { align = "cm", colour = G.C.CLEAR },
        nodes = {
            {
                n = G.UIT.R,
                config = { align = "cm", padding = 0.08, r = 0.12, colour = G.C.UI.TRANSPARENT_DARK },
                nodes = {
                    { n = G.UIT.C, config = { align = "cm", padding = 0.05 }, nodes = rows }
                }
            }
        }
    }
end

if not VMW_ZODIAC_RUN_INFO_HOOKED then
    VMW_ZODIAC_RUN_INFO_HOOKED = true
    local in_vmw_run_info = false

    if G and G.UIDEF and G.UIDEF.run_info then
        local orig_run_info = G.UIDEF.run_info
        function G.UIDEF.run_info(...)
            in_vmw_run_info = true
            local res = orig_run_info(...)
            in_vmw_run_info = false
            return res
        end
    end

    if create_tabs then
        local orig_create_tabs = create_tabs
        function create_tabs(args)
            if args and args.tabs and in_vmw_run_info then
                table.insert(args.tabs, 2, {
                    label = "Suits",
                    tab_definition_function = create_UIBox_zodiac_suits
                })
            end
            return orig_create_tabs(args)
        end
    end
end

SMODS.Booster {
    key = "astral_mega",
    atlas = "astral_pack_mega",
    pos = { x = 0, y = 0 },
    kind = "Zodiac",
    cost = 8,
    weight = 0.25,
    config = { extra = 5, choose = 2 },
    discovered = true,
    loc_txt = {
        name = "Mega Astral Pack",
        group_name = "Astral Pack",
        text = {
            "Choose {C:attention}#1#{} of up to",
            "{C:attention}#2#{C:zodiac} Zodiac{} cards to",
            "be used immediately"
        }
    },
    create_card = create_zodiac_pack_card,
    ease_background_colour = astral_pack_bg
}

-- =============================================================================
-- 5. ASTRAL SKIP TAG (Gives a free Mega Astral Pack)
-- =============================================================================
SMODS.Atlas {
    key = "tag_astral",
    path = "tag_astral.png",
    px = 34,
    py = 34
}

SMODS.Tag {
    key = "astral",
    atlas = "tag_astral",
    pos = { x = 0, y = 0 },
    min_ante = 2,
    discovered = true,
    loc_txt = {
        name = "Astral Tag",
        text = {
            "Gives a free",
            "{C:zodiac}Mega Astral Pack{}"
        }
    },
    apply = function(self, tag, context)
        if context.type == 'new_blind_choice' then
            local lock = tag.ID
            G.CONTROLLER.locks[lock] = true
            tag:yep('+', HEX("D4A238"), function()
                local key = 'p_vmw_astral_mega'
                local card = Card(
                    G.play.T.x + G.play.T.w / 2 - G.CARD_W * 1.27 / 2,
                    G.play.T.y + G.play.T.h / 2 - G.CARD_H * 1.27 / 2,
                    G.CARD_W * 1.27,
                    G.CARD_H * 1.27,
                    G.P_CARDS.empty,
                    G.P_CENTERS[key],
                    { bypass_discovery_center = true, bypass_discovery_ui = true }
                )
                card.cost = 0
                card.from_tag = true
                G.FUNCS.use_card({ config = { ref_table = card } })
                card:start_materialize()
                G.CONTROLLER.locks[lock] = nil
                return true
            end)
            tag.triggered = true
            return true
        end
    end
}

-- =============================================================================
-- 6. RUN INFO "SUITS" TAB (Displays active Zodiac upgrades per Suit)
-- =============================================================================
local function make_zodiac_stat_pill(sign_name, lvl, value_text, active_col)
    local is_active = lvl > 0
    local lvl_col = is_active and active_col or G.C.UI.TEXT_INACTIVE
    local val_col = is_active and G.C.WHITE or G.C.UI.TEXT_INACTIVE
    local bg_col = is_active and adjust_alpha(active_col, 0.25) or G.C.UI.TRANSPARENT_DARK

    return {
        n = G.UIT.C,
        config = {
            align = "cm",
            padding = 0.05,
            minw = 1.95,
            r = 0.08,
            colour = bg_col,
            outline = 0.8,
            outline_colour = is_active and active_col or G.C.L_BLACK
        },
        nodes = {
            {
                n = G.UIT.R,
                config = { align = "cm" },
                nodes = {
                    { n = G.UIT.T, config = { text = sign_name .. " (lvl." .. lvl .. ")", scale = 0.30, colour = lvl_col, shadow = true } }
                }
            },
            {
                n = G.UIT.R,
                config = { align = "cm" },
                nodes = {
                    { n = G.UIT.T, config = { text = value_text, scale = 0.33, colour = val_col, shadow = true } }
                }
            }
        }
    }
end

local function create_UIBox_zodiac_suits()
    local z = (G.GAME and G.GAME.vmw_zodiacs) or {}

    local suit_rows_cfg = {
        {
            label = "Hearts",
            element = "Fire",
            colour = get_suit_ui_colour("hearts"),
            pills = {
                { "Leo",         z.leo or 0,         "+" .. (5 * (z.leo or 0)) .. " Chips", G.C.CHIPS },
                { "Aries",       z.aries or 0,       "+" .. (4 * (z.aries or 0)) .. " Mult", G.C.MULT },
                { "Sagittarius", z.sagittarius or 0, "X" .. ((z.sagittarius or 0) > 0 and (1.1 + 0.05 * ((z.sagittarius or 0) - 1)) or 1) .. " Mult", G.C.RED },
            }
        },
        {
            label = "Clubs",
            element = "Water",
            colour = get_suit_ui_colour("clubs"),
            pills = {
                { "Cancer",  z.cancer or 0,  "+" .. (10 * (z.cancer or 0)) .. " Chips", G.C.CHIPS },
                { "Scorpio", z.scorpio or 0, "+" .. (3 * (z.scorpio or 0)) .. " Mult",   G.C.MULT },
                { "Pisces",  z.pisces or 0,  "+" .. (5 * (z.pisces or 0)) .. "C / +" .. (1 * (z.pisces or 0)) .. "M", G.C.BLUE },
            }
        },
        {
            label = "Diamonds",
            element = "Air",
            colour = get_suit_ui_colour("diamonds"),
            pills = {
                { "Gemini",   z.gemini or 0,   "+" .. (15 * (z.gemini or 0)) .. " Chips", G.C.CHIPS },
                { "Libra",    z.libra or 0,    "+" .. (2 * (z.libra or 0)) .. " Mult",    G.C.MULT },
                { "Aquarius", z.aquarius or 0, "+$" .. (z.aquarius or 0) .. " Last",      G.C.MONEY },
            }
        },
        {
            label = "Spades",
            element = "Earth",
            colour = get_suit_ui_colour("spades"),
            pills = {
                { "Taurus",    z.taurus or 0,    "+" .. (20 * (z.taurus or 0)) .. " Chips", G.C.CHIPS },
                { "Virgo",     z.virgo or 0,     "+" .. (1 * (z.virgo or 0)) .. " Mult",    G.C.MULT },
                { "Capricorn", z.capricorn or 0, "+" .. (10 * (z.capricorn or 0)) .. "C / +" .. (1 * (z.capricorn or 0)) .. "M Held", G.C.GREEN },
            }
        }
    }

    local rows = {}
    for _, sr in ipairs(suit_rows_cfg) do
        local pill_nodes = {}
        for _, p in ipairs(sr.pills) do
            pill_nodes[#pill_nodes + 1] = make_zodiac_stat_pill(p[1], p[2], p[3], p[4])
        end

        rows[#rows + 1] = {
            n = G.UIT.R,
            config = { align = "cm", padding = 0.05, r = 0.1, colour = G.C.BLACK },
            nodes = {
                {
                    n = G.UIT.C,
                    config = { align = "cm", minw = 1.65, padding = 0.06, r = 0.08, colour = adjust_alpha(sr.colour, 0.22) },
                    nodes = {
                        {
                            n = G.UIT.R,
                            config = { align = "cm" },
                            nodes = {
                                { n = G.UIT.T, config = { text = sr.label, scale = 0.42, colour = sr.colour, shadow = true } }
                            }
                        },
                        {
                            n = G.UIT.R,
                            config = { align = "cm" },
                            nodes = {
                                { n = G.UIT.T, config = { text = sr.element, scale = 0.27, colour = G.C.UI.TEXT_LIGHT, shadow = true } }
                            }
                        }
                    }
                },
                {
                    n = G.UIT.C,
                    config = { align = "cm", padding = 0.04 },
                    nodes = {
                        { n = G.UIT.R, config = { align = "cm", padding = 0.04 }, nodes = pill_nodes }
                    }
                }
            }
        }
    end

    rows[#rows + 1] = {
        n = G.UIT.R,
        config = { align = "cm", padding = 0.06 },
        nodes = {
            { n = G.UIT.T, config = { text = "Upgrade Suits with Zodiac cards from Astral Packs", scale = 0.32, colour = HEX("D4A238"), shadow = true } }
        }
    }

    return {
        n = G.UIT.ROOT,
        config = { align = "cm", colour = G.C.CLEAR },
        nodes = {
            {
                n = G.UIT.R,
                config = { align = "cm", padding = 0.08, r = 0.12, colour = G.C.UI.TRANSPARENT_DARK },
                nodes = {
                    { n = G.UIT.C, config = { align = "cm", padding = 0.05 }, nodes = rows }
                }
            }
        }
    }
end

if not VMW_ZODIAC_RUN_INFO_HOOKED then
    VMW_ZODIAC_RUN_INFO_HOOKED = true
    local in_vmw_run_info = false

    if G and G.UIDEF and G.UIDEF.run_info then
        local orig_run_info = G.UIDEF.run_info
        function G.UIDEF.run_info(...)
            in_vmw_run_info = true
            local res = orig_run_info(...)
            in_vmw_run_info = false
            return res
        end
    end

    if create_tabs then
        local orig_create_tabs = create_tabs
        function create_tabs(args)
            if args and args.tabs and in_vmw_run_info then
                table.insert(args.tabs, 2, {
                    label = "Suits",
                    tab_definition_function = create_UIBox_zodiac_suits
                })
            end
            return orig_create_tabs(args)
        end
    end
end
