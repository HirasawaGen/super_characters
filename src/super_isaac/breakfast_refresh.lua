-- ============================================================================
-- src/super_isaac/breakfast_refresh.lua —— 超级以撒：拾取早餐刷新当前房间道具池
--
-- 当超级以撒拾取早餐（COLLECTIBLE_BREAKFAST），且当前房间道具池已经过空
--（即该池中已无任何可抽取的 collectible）时，把该池所涉及的 collectible
-- 全部恢复（ResetCollectible 清除 removed 标记并把 weight 恢复为 initialWeight）。
-- 仅恢复「当前房间池里的道具」，其它池不受影响。
-- 若当前房间池并没有过空，则拾取早餐没有任何额外效果。
--
-- 依赖 REPENTOGON 的 ItemPool API（GetCollectiblesFromPool / GetRemovedCollectibles
-- / ResetCollectible）与 Room:GetItemPool()。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

local BREAKFAST = CollectibleType.COLLECTIBLE_BREAKFAST

--- 判断某个 collectible 是否已被全局移除（removed 标记）。
--- removedTable 由调用方在循环外取一次（GetRemovedCollectibles 每次重建整表）。
local function IsCollectibleRemoved(removedTable, id)
  return removedTable[id] == true
end

--- 判断当前房间的池是否「已过空」：池中仍可抽取的道具数为 0。
local function IsRoomPoolExhausted(itemPool, poolType)
  if poolType == nil or poolType == ItemPoolType.POOL_NULL then
    return false
  end
  local items = itemPool:GetCollectiblesFromPool(poolType)
  if #items == 0 then
    return true  -- 池里没有任何道具定义，视为已过空
  end
  local removed = itemPool:GetRemovedCollectibles()
  for _, it in ipairs(items) do
    -- 只要存在一个既未被移除、weight 又还是正数的道具，池就还没空
    if not IsCollectibleRemoved(removed, it.itemID) and (it.weight or 0) > 0 then
      return false
    end
  end
  return true
end

--- 刷新当前房间池：把该池涉及的 collectible 全部恢复到原始可用状态。
--- ResetCollectible 是全局的，故先用 GetCollectiblesFromPool 取「当前池的
--- 道具 ID 列表」做过滤，只 reset 属于当前池的道具，实现「只刷新当前房间池」。
local function RefreshRoomPool(itemPool, poolType)
  if poolType == nil or poolType == ItemPoolType.POOL_NULL then
    return
  end
  local items = itemPool:GetCollectiblesFromPool(poolType)
  for _, it in ipairs(items) do
    local id = it.itemID
    if id ~= nil and id ~= CollectibleType.COLLECTIBLE_NULL then
      itemPool:ResetCollectible(id)
    end
  end
end

--- 玩家碰撞拾取回调：超级以撒拾取早餐 + 当前房间池已过空 → 刷新池。
--- 同一碰撞会以 low=true / low=false 各触发一次，只在 low==true 处理一次。
function MOD:onPrePickupCollision(pickup, collider, low)
  if not low then
    return nil
  end
  if pickup.Variant ~= PickupVariant.PICKUP_COLLECTIBLE then
    return nil
  end
  if pickup.SubType ~= BREAKFAST then
    return nil
  end
  if not collider or collider.Type ~= EntityType.ENTITY_PLAYER then
    return nil
  end
  local player = collider:ToPlayer()
  if not player or player:GetPlayerType() ~= SC.SUPER_ISAAC_TYPE then
    return nil
  end

  local itemPool = Game():GetItemPool()
  local poolType = Game():GetRoom():GetItemPool()
  if not IsRoomPoolExhausted(itemPool, poolType) then
    return nil  -- 池没过空，无额外效果
  end

  RefreshRoomPool(itemPool, poolType)
  return nil  -- 不拦截拾取，早餐照常被吃掉
end

MOD:AddCallback(ModCallbacks.MC_PRE_PICKUP_COLLISION, MOD.onPrePickupCollision)
