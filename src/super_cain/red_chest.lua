-- ============================================================================
-- src/super_cain/red_chest.lua —— 超级该隐：额外房间中红箱子处理
--
-- 超级该隐在「额外房间」（地图外，GridIndex < 0）中生成红箱子时，直接替换为
-- 普通箱子（避免红箱子传送到恶魔房后在额外房间之间陷入死循环）。
-- 在 MC_POST_PICKUP_INIT 中拦截。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

function MOD:onPostPickupInit(pickup)
  -- 注意：MC_POST_PICKUP_INIT 阶段 GetVariant() 方法不可用，直接用 .Variant 字段
  if pickup.Variant ~= PickupVariant.PICKUP_REDCHEST then
    return
  end
  local player = Isaac.GetPlayer(0)
  if not player or player:GetPlayerType() ~= SC.SUPER_CAIN_TYPE then
    return
  end
  local gridIndex = Game():GetLevel():GetCurrentRoomDesc().GridIndex
  if gridIndex >= 0 then
    return
  end
  pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_CHEST, 0, true, true, false)
end

MOD:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT, MOD.onPostPickupInit, PickupVariant.PICKUP_REDCHEST)
