-- ============================================================================
-- src/super_cain/tear_cards.lua —— 新增卡牌：蓝火/红火/橡皮擦卡（单房间泪弹替换）
--
-- 蓝火卡：发射的泪弹变成蓝蜡烛火焰（ShootBlueCandle）。
-- 红火卡：发射的泪弹变成红蜡烛火焰（ShootRedCandle）。
-- 橡皮擦卡：发射的泪弹变成橡皮擦泪弹（TearVariant.ERASER）。
-- 三张卡单房间有效，换房间失效；无视泪弹来源（角色/跟班/分裂均替换）。
-- 这些是「新增卡牌」，对所有角色生效（不限定超级该隐）。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

local BLUE_FIRE_CARD = Isaac.GetCardIdByName("Blue Fire Card")
local RED_FIRE_CARD = Isaac.GetCardIdByName("Red Fire Card")
local ERASER_CARD = Isaac.GetCardIdByName("Eraser Card")

local activeTearEffect = nil  -- nil / "blue_fire" / "red_fire" / "eraser"

function MOD:onPreUseCardTearEffect(cardID, player, useFlag)
  if cardID == BLUE_FIRE_CARD then
    activeTearEffect = "blue_fire"
  elseif cardID == RED_FIRE_CARD then
    activeTearEffect = "red_fire"
  elseif cardID == ERASER_CARD then
    activeTearEffect = "eraser"
  else
    return nil
  end
  return true
end

function MOD:onPostFireTearEffect(tear)
  if not activeTearEffect then
    return
  end
  local player = Isaac.GetPlayer(0)
  if not player then
    return
  end
  if activeTearEffect == "blue_fire" then
    local dir = tear.Velocity:Normalized()
    tear:Remove()
    player:ShootBlueCandle(dir)
  elseif activeTearEffect == "red_fire" then
    local dir = tear.Velocity:Normalized()
    tear:Remove()
    player:ShootRedCandle(dir)
  elseif activeTearEffect == "eraser" then
    tear:ChangeVariant(TearVariant.ERASER)
  end
end

function MOD:onNewRoomTearEffect()
  activeTearEffect = nil
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardTearEffect)
MOD:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, MOD.onPostFireTearEffect)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, MOD.onNewRoomTearEffect)
