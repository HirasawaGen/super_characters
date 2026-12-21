-- ============================================================================
-- src/super_cain/teleport_cards.lua —— 超级该隐：传送类卡牌替换效果
--
--   * 星星卡：宝箱房/星象房 → 额外宝箱房（60% 额外星象房）
--   * 隐士卡：→ 额外商店房（后缀加权）
--   * 月亮卡：隐藏房家族 → 额外隐藏房家族（按房间类型加权）
--   * 皇帝卡：boss 房 → 额外 boss 房（复用当前层 boss 布局）
--   * 愚者卡：初始房间 → 随机卧室/图书馆/宝库/骰子房
--   * 鬼牌：恶魔↔天使互换；额外房间只播动画
--   * 传送后补「出现」动画；月亮卡传送后打开隐藏房门
--
-- 共享 goto 工具与传送状态（见 src/common.lua 的 SC.GotoRandomSpecialRoom /
-- SC.cainStarTeleporting / SC.cainMoonTeleporting）。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

local STAR_CARD = Card.CARD_STARS
local HERMIT_CARD = Card.CARD_HERMIT
local MOON_CARD = Card.CARD_MOON
local EMPEROR_CARD = Card.CARD_EMPEROR
local FOOL_CARD = Card.CARD_FOOL
local JOKER_CARD = Card.CARD_JOKER

-- ============================================================================
-- 星星卡
-- ============================================================================
function MOD:onPreUseCardStars(cardID, player, useFlag)
  if cardID ~= STAR_CARD then return nil end
  if not player or player:GetPlayerType() ~= SC.SUPER_CAIN_TYPE then return nil end
  local roomType = Game():GetRoom():GetType()
  if roomType ~= RoomType.ROOM_TREASURE and roomType ~= RoomType.ROOM_PLANETARIUM then
    return nil
  end

  player:AnimateTeleport(true)
  SC.cainStarTeleporting = true

  if math.random() < 0.6 then
    SC.GotoRandomSpecialRoom(RoomType.ROOM_PLANETARIUM)
  else
    SC.GotoRandomSpecialRoom(RoomType.ROOM_TREASURE)
  end
  return true
end

-- ============================================================================
-- 隐士卡
-- ============================================================================
local SHOP_SUFFIX_WEIGHTS = {
  [3] = 2, [4] = 2, [5] = 1, [6] = 1, [10] = 2,
  [11] = 2, [12] = 1, [13] = 1, [16] = 2, [17] = 2,
}

local function PickShopSuffix()
  local list = {}
  for suffix, weight in pairs(SHOP_SUFFIX_WEIGHTS) do
    list[#list+1] = { item = suffix, weight = weight }
  end
  return SC.PickWeighted(list)
end

function MOD:onPreUseCardHermit(cardID, player, useFlag)
  if cardID ~= HERMIT_CARD then return nil end
  if not player or player:GetPlayerType() ~= SC.SUPER_CAIN_TYPE then return nil end

  player:AnimateTeleport(true)
  SC.cainStarTeleporting = true
  Isaac.ExecuteCommand("goto s.shop." .. PickShopSuffix())
  return true
end

-- ============================================================================
-- 月亮卡
-- ============================================================================
--- 按权重选隐藏房家族类型（w1 secret / w2 supersecret / w3 ultrasecret）
local function PickSecretRoomType(w1, w2, w3)
  local r = math.random() * (w1 + w2 + w3)
  if r < w1 then
    return RoomType.ROOM_SECRET
  elseif r < w1 + w2 then
    return RoomType.ROOM_SUPERSECRET
  else
    return RoomType.ROOM_ULTRASECRET
  end
end

function MOD:onPreUseCardMoon(cardID, player, useFlag)
  if cardID ~= MOON_CARD then return nil end
  if not player or player:GetPlayerType() ~= SC.SUPER_CAIN_TYPE then return nil end

  local roomType = Game():GetRoom():GetType()
  local targetType
  if roomType == RoomType.ROOM_SECRET or roomType == RoomType.ROOM_SUPERSECRET then
    targetType = PickSecretRoomType(45, 45, 10)
  elseif roomType == RoomType.ROOM_ULTRASECRET then
    targetType = PickSecretRoomType(5, 5, 90)
  else
    return nil
  end

  player:AnimateTeleport(true)
  SC.cainStarTeleporting = true
  SC.cainMoonTeleporting = true
  SC.GotoRandomSpecialRoom(targetType)
  return true
end

-- ============================================================================
-- 皇帝卡
-- ============================================================================
local function GetBossRoomVariants()
  local variants = {}
  local level = Game():GetLevel()
  local rooms = level:GetRooms()
  for i = 0, rooms.Size - 1 do
    local desc = rooms:Get(i)
    if desc and desc.Data and desc.Data.Type == RoomType.ROOM_BOSS then
      variants[#variants + 1] = desc.Data.Variant
    end
  end
  return variants
end

function MOD:onPreUseCardEmperor(cardID, player, useFlag)
  if cardID ~= EMPEROR_CARD then return nil end
  if not player or player:GetPlayerType() ~= SC.SUPER_CAIN_TYPE then return nil end
  if Game():GetRoom():GetType() ~= RoomType.ROOM_BOSS then return nil end

  local variants = GetBossRoomVariants()
  if #variants == 0 then return nil end
  local variant = variants[math.random(#variants)]

  player:AnimateTeleport(true)
  SC.cainStarTeleporting = true
  Isaac.ExecuteCommand("goto s.boss." .. variant)
  return true
end

-- ============================================================================
-- 愚者卡
-- ============================================================================
function MOD:onPreUseCardFool(cardID, player, useFlag)
  if cardID ~= FOOL_CARD then return nil end
  if not player or player:GetPlayerType() ~= SC.SUPER_CAIN_TYPE then return nil end

  local level = Game():GetLevel()
  local currentGrid = level:GetCurrentRoomDesc().GridIndex
  if currentGrid ~= level:GetStartingRoomIndex() then
    return nil
  end

  local r = math.random()
  local targetType
  if r < 0.25 then
    if math.random() < 0.4 then
      targetType = RoomType.ROOM_BARREN
    else
      targetType = RoomType.ROOM_ISAACS
    end
  elseif r < 0.5 then
    targetType = RoomType.ROOM_LIBRARY
  elseif r < 0.75 then
    targetType = RoomType.ROOM_CHEST
  else
    targetType = RoomType.ROOM_DICE
  end

  player:AnimateTeleport(true)
  SC.cainStarTeleporting = true
  SC.GotoRandomSpecialRoom(targetType)
  return true
end

-- ============================================================================
-- 鬼牌
-- ============================================================================
function MOD:onPreUseCardJoker(cardID, player, useFlag)
  if cardID ~= JOKER_CARD then return nil end
  if not player or player:GetPlayerType() ~= SC.SUPER_CAIN_TYPE then return nil end

  local roomType = Game():GetRoom():GetType()
  local gridIndex = Game():GetLevel():GetCurrentRoomDesc().GridIndex

  if roomType == RoomType.ROOM_DEVIL then
    player:AnimateTeleport(true)
    SC.cainStarTeleporting = true
    SC.GotoRandomSpecialRoom(RoomType.ROOM_ANGEL, true)
    return true
  elseif roomType == RoomType.ROOM_ANGEL then
    player:AnimateTeleport(true)
    SC.cainStarTeleporting = true
    SC.GotoRandomSpecialRoom(RoomType.ROOM_DEVIL, true)
    return true
  elseif gridIndex < 0 then
    player:AnimateTeleport(true)
    return true
  end
  return nil
end

-- ============================================================================
-- 传送后：补「出现」动画；月亮卡传送后打开隐藏房门
-- ============================================================================
function MOD:onNewRoomStarTeleport()
  if not SC.cainStarTeleporting then
    return
  end
  SC.cainStarTeleporting = false
  local player = Isaac.GetPlayer(0)
  if player then
    player:AnimateTeleport(false)
  end

  if SC.cainMoonTeleporting then
    SC.cainMoonTeleporting = false
    local room = Game():GetRoom()
    local gridSize = room:GetGridSize()
    for i = 0, gridSize - 1 do
      local ge = room:GetGridEntity(i)
      if ge and ge:GetType() == GridEntityType.GRID_DOOR then
        local door = ge:ToDoor()
        if not door:IsOpen() then
          door:TryBlowOpen(true, nil)
        end
      end
    end
  end
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardStars)
MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardHermit)
MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardMoon)
MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardEmperor)
MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardFool)
MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardJoker)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, MOD.onNewRoomStarTeleport)
