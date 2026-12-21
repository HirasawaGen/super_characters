-- ============================================================================
-- src/super_isaac/passives.lua —— 超级以撒被动特性
--
--   * 使用任何卡牌/药丸/符文后触发一次 D6 效果（排除骰子碎片、签筒符文、
--     伊甸的魂石、以撒的魂石）。
--   * 进入新层后，在当前房间生成 1 个骰子碎片。
--   * 开局在口袋槽放入负八面骰。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

--- 给 super_isaac 在口袋槽塞入负八面骰。
function MOD:onPlayerInit(player)
  if player:GetPlayerType() == SC.SUPER_ISAAC_TYPE then
    player:SetPocketActiveItem(SC.NEGATIVE_D8, ActiveSlot.SLOT_POCKET, false)
  end
end

--- 使用卡牌：触发一次 D6 效果（排除骰子碎片、签筒符文、伊甸的魂石、以撒的魂石）。
function MOD:onUseCard(card, player, flags)
  if player:GetPlayerType() ~= SC.SUPER_ISAAC_TYPE then
    return nil
  end
  if card == Card.CARD_DICE_SHARD
    or card == Card.RUNE_BLANK
    or card == Card.CARD_SOUL_EDEN
    or card == Card.CARD_REVERSE_STARS
    or card == Card.CARD_REVERSE_LOVERS
    or card == Card.CARD_SOUL_ISAAC then
    return nil
  end
  player:UseActiveItem(CollectibleType.COLLECTIBLE_D6, 0, ActiveSlot.SLOT_PRIMARY)
  return nil
end

--- 使用药丸：触发一次 D6 效果。
function MOD:onUsePill(pillEffect, player, flags)
  if player:GetPlayerType() ~= SC.SUPER_ISAAC_TYPE then
    return nil
  end
  player:UseActiveItem(CollectibleType.COLLECTIBLE_D6, 0, ActiveSlot.SLOT_PRIMARY)
  return nil
end

--- 进入新层：在当前房间生成 1 个骰子碎片。
function MOD:onNewLevel()
  local player = Isaac.GetPlayer(0)
  if not player or player:GetPlayerType() ~= SC.SUPER_ISAAC_TYPE then
    return
  end
  local room = Game():GetRoom()
  local pos = room:FindFreePickupSpawnPosition(player.Position, 60, true)
  local seed = Random()
  if seed == 0 then seed = 1 end
  Game():Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_TAROTCARD, pos, Vector.Zero, nil, Card.CARD_DICE_SHARD, seed)
end

MOD:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT, MOD.onPlayerInit)
MOD:AddCallback(ModCallbacks.MC_USE_CARD, MOD.onUseCard)
MOD:AddCallback(ModCallbacks.MC_USE_PILL, MOD.onUsePill)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, MOD.onNewLevel)
