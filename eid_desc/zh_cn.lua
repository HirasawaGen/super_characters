local LANGUAGE = 'zh_cn'

if not EID then return end

local NEGATIVE_D8 = Isaac.GetItemIdByName("NEGATIVE_D8")
local SUPER_ISAAC = Isaac.GetPlayerTypeByName("super_isaac")

-- ============================================================================
-- 负八面骰（道具描述）
-- ============================================================================
EID:addCollectible(
  NEGATIVE_D8,
  table.concat({
    '丢弃最后获得的8个被动道具',
  }, '#'),
  '负八面骰',
  LANGUAGE
)

-- ============================================================================
-- 超级以撒（角色描述）
-- ============================================================================
EID:addCharacterInfo(
  SUPER_ISAAC,
  table.concat({
    '{{Collectible105}}使用任何卡牌、药丸、符文后，触发一次六面骰效果',
    '骰子碎片、签筒符文、伊甸的魂石、以撒的魂石除外',
    '进入新一层后，在当前房间生成1个骰子碎片',
    '初始持有负八面骰（口袋主动）',
    '{{Collectible25}}拾取早餐且当前房间道具池已过空时，可将当前房间道具池刷新至原始状态',
  }, '#'),
  '超级以撒',
  LANGUAGE
)

-- ============================================================================
-- 超级以撒：长子名分描述
-- ============================================================================
EID:addBirthright(
  SUPER_ISAAC,
  table.concat({
    '负八面骰的丢弃上限从8个提升至12个',
  }, '#'),
  '超级以撒',
  LANGUAGE
)

-- ============================================================================
-- 卡牌/符文/魂石：只有超级以撒时，追加「触发六面骰」说明
-- 排除的 4 个卡牌（骰子碎片/签筒符文/伊甸魂石/以撒魂石）追加「不触发」说明
-- ============================================================================
local CARD_EXCLUDE = {
  [Card.CARD_DICE_SHARD] = true,  -- 49 骰子碎片
  [Card.RUNE_BLANK] = true,       -- 40 签筒符文
  [Card.CARD_SOUL_EDEN] = true,   -- 90 伊甸魂石
  [Card.CARD_SOUL_ISAAC] = true,  -- 81 以撒魂石
}

-- 触发 D6 的卡牌
local cardConditionText = '{{Collectible105}}{{Player0}}超级以撒：额外触发一次六面骰'
-- 不触发的卡牌
local cardExcludeText = '{{Collectible105}}{{Player0}}超级以撒：不触发六面骰'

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
-- 药丸：只有超级以撒时，追加「触发六面骰」说明
-- ============================================================================
local pillConditionText = '{{Collectible105}}{{Player0}}超级以撒：额外触发一次六面骰'
for id = 0, 50 do
  EID:addPlayerCondition(
    '5.70.' .. id,
    SUPER_ISAAC,
    pillConditionText,
    nil,
    LANGUAGE
  )
end
