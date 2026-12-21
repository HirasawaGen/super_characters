-- ============================================================================
-- src/super_cain/stat_cards.lua —— 新增卡牌：射速卡/八向射击卡（单房间属性修改）
--
-- 射速卡：当前房间内满射速 120 tears。
--   120 tears 的底层是 MaxFireDelay = -0.75（tears = 30 / (MaxFireDelay + 1)，
--   即 30 / 0.25 = 120）。-0.75 是游戏允许的最小 fire delay（对应射速修正的
--   硬上限 120），吃大量射速下降药丸让 fire delay 修正滚到负数后就会落到这个下限。
-- 八向射击卡：当前房间内严格正八向射击（每 45° 一个方向，共 8 发，前方单发）。
--   角色本来就会朝前方发射一颗泪（基础行为，保留），这里只额外补发其余
--   7 个方向（45°~315°），合计 8 个方向各一颗。
--   由于 REPENTOGON 的 MultiShotParams 对普通 tears 的多向角度步进是固定的
--   51.43°（=360/7），无法用它做出 45° 正八向，故改用 MC_POST_FIRE_TEAR 里
--   手动 FireTear 补发 7 个方向。
-- 两者单房间有效，换房间恢复。
-- 这些是「新增卡牌」，对所有角色生效（不限定超级该隐）。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

local RAPID_FIRE_CARD = Isaac.GetCardIdByName("Rapid Fire Card")
local EIGHT_WAY_CARD = Isaac.GetCardIdByName("Eight Way Card")
local rapidFireActive = false
local eightWayActive = false

-- 满射速 120 tears 对应的 MaxFireDelay（游戏允许的最小 fire delay）。
local MAX_FIRE_DELAY_120 = -0.75

function MOD:onPreUseCardStat(cardID, player, useFlag)
  if cardID == RAPID_FIRE_CARD then
    rapidFireActive = true
    -- 立即写入满射速，并触发一次重算让其余缓存逻辑一致。
    player.MaxFireDelay = MAX_FIRE_DELAY_120
    player:AddCacheFlags(CacheFlag.CACHE_FIREDELAY)
    player:EvaluateItems()
    return true
  elseif cardID == EIGHT_WAY_CARD then
    eightWayActive = true
    return true
  end
  return nil
end

--- 射速缓存重算（CACHE_FIREDELAY 阶段）：射速卡激活时把 MaxFireDelay 顶到下限 -0.75。
--- 只在 rapidFireActive 为 true 时固定；为 false 时不改，射速保持游戏正常值。
function MOD:onEvalCacheStat(player, cacheFlag)
  if rapidFireActive then
    player.MaxFireDelay = MAX_FIRE_DELAY_120
  end
end

-- 防止 MC_POST_FIRE_TEAR 对自己 FireTear 出的泪再次触发的重入标记。
local eightWayFiring = false

--- 八向射击：角色本来就会朝前方发射一颗泪（基础行为，保留不动），
--- 这里只额外补发其余 7 个方向（45°~315°，不含 0°），合计 8 个方向各一颗。
--- 只有「由角色自己、且非八向补发」的泪弹才处理，避免递归。
function MOD:onPostFireTearEightWay(tear)
  if not eightWayActive or eightWayFiring then
    return
  end
  -- 只处理角色直接发射的泪弹（跳过跟班/分裂/八向补发的泪）
  if tear.SpawnerType ~= EntityType.ENTITY_PLAYER then
    return
  end

  eightWayFiring = true

  local player = Isaac.GetPlayer(0)
  if player then
    local pos = tear.Position
    local speed = tear.Velocity:Length()
    if speed <= 0 then speed = 10 end
    local baseDir = tear.Velocity:Resized(1)  -- 归一化原方向

    -- 前方（0°）那颗是原本就有的，不用补；只补 45°~315° 这 7 个方向。
    for deg = 45, 315, 45 do
      local vel = baseDir:Rotated(deg) * speed
      player:FireTear(pos, vel, false, false, true, player)
    end
  end

  -- 不 remove 原本那颗（它就是正前方那颗，保留）。

  eightWayFiring = false
end

--- 换房间：清除临时状态，并主动触发一次射速重算，让 MaxFireDelay 恢复正常值。
function MOD:onNewRoomStat()
  rapidFireActive = false
  eightWayActive = false
  local player = Isaac.GetPlayer(0)
  if player then
    -- 重新触发射速重算：此时 rapidFireActive 已为 false，onEvalCacheStat
    -- 不再固定 -0.75，MaxFireDelay 由游戏自身的正常逻辑恢复。
    player:AddCacheFlags(CacheFlag.CACHE_FIREDELAY)
    player:EvaluateItems()
  end
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardStat)
MOD:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, MOD.onEvalCacheStat, CacheFlag.CACHE_FIREDELAY)
MOD:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, MOD.onPostFireTearEightWay)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, MOD.onNewRoomStat)
