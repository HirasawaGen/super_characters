-- ============================================================================
-- src/super_cain/dr_fetus_card.lua —— 超级该隐：Dr Fetus Card 单房间胎儿博士
--
-- 使用后当前房间泪弹替换为胎儿博士炸弹（FireBomb），换房间失效。
-- 离开房间时若玩家没有真胎儿博士，则移除临时装扮。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

local DR_FETUS_CARD = Isaac.GetCardIdByName("Dr Fetus Card")
local TEMP_DR_FETUS = CollectibleType.COLLECTIBLE_DR_FETUS
local tempDrFetusActive = false

--- 使用卡牌：Dr Fetus Card 触发单房间胎儿博士炸弹泪弹
function MOD:onUseCardTempDrFetus(card, player, flags)
  if not player or type(player) ~= "userdata" then
    return nil
  end
  tempDrFetusActive = true
  local cfg = SC.itemConfig:GetCollectible(TEMP_DR_FETUS)
  if cfg then
    player:AddCostume(cfg, false)
  end
  return nil
end

--- 发射泪弹：若临时激活，将「角色直接发射的泪弹」替换为炸弹。
--- 通过泪弹初始位置与玩家距离判断是否角色发射（阈值 25 可稳区分）。
function MOD:onPostFireTearTempDrFetus(tear)
  if not tempDrFetusActive then
    return
  end
  local player = Isaac.GetPlayer(0)
  if not player then
    tear:Remove()
    return
  end
  local pos = tear.Position
  local ppos = player.Position
  local dx = pos.X - ppos.X
  local dy = pos.Y - ppos.Y
  local dist = math.sqrt(dx*dx + dy*dy)
  if dist >= 25 then
    return
  end
  local vel = tear.Velocity
  tear:Remove()
  player:FireBomb(pos, vel, player)
end

--- 换房间：移除临时效果
function MOD:onNewRoomTempDrFetus()
  if not tempDrFetusActive then
    return
  end
  local player = Isaac.GetPlayer(0)
  if player then
    if player:GetCollectibleNum(TEMP_DR_FETUS, true) == 0 then
      local cfg = SC.itemConfig:GetCollectible(TEMP_DR_FETUS)
      player:RemoveCostume(cfg)
    end
  end
  tempDrFetusActive = false
end

MOD:AddCallback(ModCallbacks.MC_USE_CARD, MOD.onUseCardTempDrFetus, DR_FETUS_CARD)
MOD:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, MOD.onPostFireTearTempDrFetus)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, MOD.onNewRoomTempDrFetus)
