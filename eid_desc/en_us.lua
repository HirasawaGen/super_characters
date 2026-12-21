local LANGUAGE = 'en_us'

if not EID then return end

local NEGATIVE_D8 = Isaac.GetItemIdByName("NEGATIVE_D8")
local SUPER_ISAAC = Isaac.GetPlayerTypeByName("super_isaac")

-- ============================================================================
-- Negative D8 (collectible description)
-- ============================================================================
EID:addCollectible(
  NEGATIVE_D8,
  table.concat({
    'Drops the last 8 passive items obtained',
  }, '#'),
  'Negative D8',
  LANGUAGE
)

-- ============================================================================
-- Super Isaac (character description)
-- ============================================================================
EID:addCharacterInfo(
  SUPER_ISAAC,
  table.concat({
    '{{Collectible105}}Using any card, pill, or rune triggers a D6 effect',
    'Except Dice Shard, Blank Rune, Soul of Eden, and Soul of Isaac',
    'Spawns 1 Dice Shard in the current room upon entering a new floor',
    'Starts with Negative D8 (pocket active)',
    '{{Collectible25}}Picking up Breakfast while the current room item pool is exhausted refreshes that pool to its original state',
  }, '#'),
  'Super Isaac',
  LANGUAGE
)

-- ============================================================================
-- Super Isaac: Birthright description
-- ============================================================================
EID:addBirthright(
  SUPER_ISAAC,
  table.concat({
    'Negative D8 drops 12 items instead of 8',
  }, '#'),
  'Super Isaac',
  LANGUAGE
)

-- ============================================================================
-- Cards/runes/souls: only Super Isaac gets "triggers D6" appended
-- Excluded 4 cards get "does not trigger D6" instead
-- ============================================================================
local CARD_EXCLUDE = {
  [Card.CARD_DICE_SHARD] = true,  -- 49 Dice Shard
  [Card.RUNE_BLANK] = true,       -- 40 Blank Rune
  [Card.CARD_SOUL_EDEN] = true,   -- 90 Soul of Eden
  [Card.CARD_SOUL_ISAAC] = true,  -- 81 Soul of Isaac
}

local cardConditionText = '{{Collectible105}}{{Player0}}Super Isaac: triggers an extra D6'
local cardExcludeText = '{{Collectible105}}{{Player0}}Super Isaac: does not trigger D6'

for id = 0, 98 do
  local text = CARD_EXCLUDE[id] and cardExcludeText or cardConditionText
  EID:addPlayerCondition(
    '5.300.' .. id,
    SUPER_ISAAC,
    text,
    nil,
    LANGUAGE
  )
end

-- ============================================================================
-- Pills: only Super Isaac gets "triggers D6" appended
-- ============================================================================
local pillConditionText = '{{Collectible105}}{{Player0}}Super Isaac: triggers an extra D6'
for id = 0, 50 do
  EID:addPlayerCondition(
    '5.70.' .. id,
    SUPER_ISAAC,
    pillConditionText,
    nil,
    LANGUAGE
  )
end
