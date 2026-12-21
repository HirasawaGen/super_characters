-- ============================================================================
-- src/super_cain/dual_card.lua —— 超级该隐：双卡槽能力（无需多指症）
--
-- 超级该隐可以同时持有两张卡：第一张在槽0（PRIMARY），第二张在槽1（SECONDARY）。
-- 不依赖多指症（Polydactyly）道具，因此不会被 D4/D100 等重 roll 掉。
--
-- 原理：游戏底层 AddPocketItem 在拾取卡的默认行为是写入槽0并覆盖旧卡，且
-- 并不会检查多指症；而 REPENTOGON 的 SetCard(slot, card) 支持直接写 0~3 号槽
-- （无多指症检查）。因此拦截 MC_PRE_PLAYER_ADD_CARD，在「槽0已有卡」时把新卡
-- 改写到槽1，并取消默认的槽0覆盖。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

local PRIMARY = PillCardSlot.PRIMARY
local SECONDARY = PillCardSlot.SECONDARY

--- 卡牌添加回调：超级该隐拾取/获得第二张卡时，改存到槽1。
--- 签名 (Player, CardID, Slot)，返回 false 取消默认添加（改由本函数手动 SetCard）。
function MOD:onPrePlayerAddCard(player, cardID, slot)
  if not player or player:GetPlayerType() ~= SC.SUPER_CAIN_TYPE then
    return nil
  end
  if cardID == nil or cardID <= 0 then
    return nil
  end
  -- 只处理「默认要写入槽0」的情况
  if slot ~= PRIMARY then
    return nil
  end

  local card0 = player:GetCard(PRIMARY)
  local card1 = player:GetCard(SECONDARY)

  -- 槽0已有卡、且槽1为空 → 把新卡塞槽1，取消默认的槽0覆盖
  if card0 ~= 0 and card1 == 0 then
    player:SetCard(SECONDARY, cardID)
    return false
  end

  -- 其它情况（槽0空、或槽1也满）保持默认行为
  return nil
end

MOD:AddCallback(ModCallbacks.MC_PRE_PLAYER_ADD_CARD, MOD.onPrePlayerAddCard)
