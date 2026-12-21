-- ============================================================================
-- src/super_isaac/negative_d8.lua —— 负八面骰（Negative D8）
--
-- 六充能主动道具（口袋主动）。使用后丢弃「最后获得的若干个被动道具」
-- （默认 8；有长子名分 Birthright 则为 12），重复道具按数量逐个丢。
-- 丢弃用 REPENTOGON 的 EntityPlayer:DropCollectible（底层即 Tainted Isaac
-- 掉道具所用函数）。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

SC.DEFAULT_MAX_DROP = 8
SC.BIRTHRIGHT_MAX_DROP = 12

--- 判断某个道具 ID 是否可被负八面骰丢弃。
--- 排除：任务/剧情道具（TAG_QUEST）；以及超级以撒自己持有的长子女权。
function SC.CanBeDropped(player, id)
  local cfg = SC.itemConfig:GetCollectible(id)
  if not cfg then return false end
  if cfg:HasTags(ItemConfig.TAG_QUEST) then
    return false
  end
  if id == CollectibleType.COLLECTIBLE_BIRTHRIGHT and player:GetPlayerType() == SC.SUPER_ISAAC_TYPE then
    return false
  end
  return true
end

--- 取「最后获得的 n 个被动道具」ID 列表（最早→最近排序，不含饰品）。
--- 只保留仍持有、非主动、可丢弃的被动道具。
function SC.GetRecentPassiveItems(player, n)
  local result = {}
  local history = player:GetHistory():GetCollectiblesHistory()
  for i = #history, 1, -1 do
    local item = history[i]
    if not item:IsTrinket() then
      local id = item:GetItemID()
      local cfg = SC.itemConfig:GetCollectible(id)
      if cfg and cfg.Type ~= ItemType.ITEM_ACTIVE
        and player:GetCollectibleNum(id, true) > 0
        and SC.CanBeDropped(player, id) then
        table.insert(result, 1, id)
        if #result >= n then
          break
        end
      end
    end
  end
  return result
end

--- 使用回调：丢弃最后获得的 8/12 个被动道具，返回 true 显示使用动画。
function MOD:onUseItem(collectibleID, rng, player, useFlags, activeSlot, varData)
  local maxDrop = SC.DEFAULT_MAX_DROP
  if player:HasCollectible(CollectibleType.COLLECTIBLE_BIRTHRIGHT) then
    maxDrop = SC.BIRTHRIGHT_MAX_DROP
  end

  -- 每丢一个都重读历史（DropCollectible 会更新历史，避免索引错位）。
  for _ = 1, maxDrop do
    local target = nil
    local history = player:GetHistory():GetCollectiblesHistory()
    for i = #history, 1, -1 do
      local item = history[i]
      if not item:IsTrinket() then
        local id = item:GetItemID()
        local cfg = SC.itemConfig:GetCollectible(id)
        if cfg and cfg.Type ~= ItemType.ITEM_ACTIVE
          and player:GetCollectibleNum(id, true) > 0
          and SC.CanBeDropped(player, id) then
          target = id
          break
        end
      end
    end
    if not target then
      break
    end
    player:DropCollectible(target)
  end

  return true
end

MOD:AddCallback(ModCallbacks.MC_USE_ITEM, MOD.onUseItem, SC.NEGATIVE_D8)
