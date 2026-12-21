-- ============================================================================
-- super_characters：负八面骰（Negative D8）
-- 六充能主动道具（口袋主动）。使用后：
--   丢弃「最后获得的若干个被动道具」（默认 8 个；若角色拥有长子名分
--   Birthright 则为 12 个），重复道具按数量逐个丢，不够则能丢几个丢几个。
--   不丢弃任何主动道具，也不丢弃负八面骰自身。
-- 丢弃用 REPENTOGON 的 EntityPlayer:DropCollectible，其底层即 Tainted Isaac
-- 掉道具所用的函数，因此属性移除/恢复行为与原版一致。
--
-- 超级以撒特性：
--   * 使用任何卡牌/药丸/符文后触发一次 D6 效果（排除骰子碎片、签筒符文、
--     伊甸的魂石、以撒的魂石）。
--   * 进入新层后，在当前房间生成 1 个骰子碎片。
--   * 拾取早餐且当前房间道具池已过空时，将当前房间道具池刷新到原始状态。
--
-- 依赖：REPENTOGON。
-- ============================================================================

if REPENTOGON == nil then
  error("super_characters requires REPENTOGON.")
end

local MOD = RegisterMod("super_characters", 1)
local NEGATIVE_D8 = Isaac.GetItemIdByName("NEGATIVE_D8")
local SUPER_ISAAC_TYPE = Isaac.GetPlayerTypeByName("super_isaac")
local SUPER_CAIN_TYPE = Isaac.GetPlayerTypeByName("super_cain")

-- EID 描述（道具/角色/条件说明，中英文）
include('eid_desc.zh_cn')
include('eid_desc.en_us')

local DEFAULT_MAX_DROP = 8
local BIRTHRIGHT_MAX_DROP = 12
local itemConfig = Isaac.GetItemConfig()

--- 判断某个道具 ID 是否可被负八面骰丢弃（也决定是否显示在格子里）。
--- 排除：任务/剧情道具（TAG_QUEST）；以及「超级以撒自己持有的长子女权（Birthright）」。
local function CanBeDropped(player, id)
  local cfg = itemConfig:GetCollectible(id)
  if not cfg then return false end
  -- 任务道具不可移除
  if cfg:HasTags(ItemConfig.TAG_QUEST) then
    return false
  end
  -- 超级以撒自己的长子女权不可移除（其他角色的可以）
  if id == CollectibleType.COLLECTIBLE_BIRTHRIGHT and player:GetPlayerType() == SUPER_ISAAC_TYPE then
    return false
  end
  return true
end

--- 取「最后获得的 n 个被动道具」ID 列表（最早→最近排序，不含饰品）。
--- 返回的仍是持有中的被动道具，按获得顺序排列；排除不可移除道具。
local function GetRecentPassiveItems(player, n)
  local result = {}
  local history = player:GetHistory():GetCollectiblesHistory()
  for i = #history, 1, -1 do
    local item = history[i]
    if not item:IsTrinket() then
      local id = item:GetItemID()
      local cfg = itemConfig:GetCollectible(id)
      if cfg and cfg.Type ~= ItemType.ITEM_ACTIVE
        and player:GetCollectibleNum(id, true) > 0
        and CanBeDropped(player, id) then
        -- 插入到头部，保持「最早→最近」顺序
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
  local maxDrop = DEFAULT_MAX_DROP
  if player:HasCollectible(CollectibleType.COLLECTIBLE_BIRTHRIGHT) then
    maxDrop = BIRTHRIGHT_MAX_DROP
  end

  -- 每丢一个都重读（DropCollectible 会更新历史，避免索引错位）。
  for _ = 1, maxDrop do
    local target = nil
    local history = player:GetHistory():GetCollectiblesHistory()
    for i = #history, 1, -1 do
      local item = history[i]
      if not item:IsTrinket() then
        local id = item:GetItemID()
        local cfg = itemConfig:GetCollectible(id)
        if cfg and cfg.Type ~= ItemType.ITEM_ACTIVE
          and player:GetCollectibleNum(id, true) > 0
          and CanBeDropped(player, id) then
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

--- 给 super_isaac 在口袋槽塞入负八面骰。
function MOD:onPlayerInit(player)
  if player:GetPlayerType() == SUPER_ISAAC_TYPE then
    player:SetPocketActiveItem(NEGATIVE_D8, ActiveSlot.SLOT_POCKET, false)
  end
end

--- 超级以撒：使用卡牌/符文/魂石后触发一次 D6 效果（排除骰子碎片、签筒符文、伊甸的魂石、以撒的魂石）。
function MOD:onUseCard(card, player, flags)
  if player:GetPlayerType() ~= SUPER_ISAAC_TYPE then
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
  -- 触发一次 D6 效果（保留使用动画，UseFlags=0）。
  player:UseActiveItem(CollectibleType.COLLECTIBLE_D6, 0, ActiveSlot.SLOT_PRIMARY)
  return nil
end

--- 超级以撒：使用药丸后触发一次 D6 效果。
function MOD:onUsePill(pillEffect, player, flags)
  if player:GetPlayerType() ~= SUPER_ISAAC_TYPE then
    return nil
  end
  player:UseActiveItem(CollectibleType.COLLECTIBLE_D6, 0, ActiveSlot.SLOT_PRIMARY)
  return nil
end

--- 超级以撒：进入新层后，在当前房间生成 1 个骰子碎片。
function MOD:onNewLevel()
  local player = Isaac.GetPlayer(0)
  if not player or player:GetPlayerType() ~= SUPER_ISAAC_TYPE then
    return
  end
  local room = Game():GetRoom()
  local pos = room:FindFreePickupSpawnPosition(player.Position, 60, true)
  local seed = Random()
  if seed == 0 then seed = 1 end
  Game():Spawn(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_TAROTCARD, pos, Vector.Zero, nil, Card.CARD_DICE_SHARD, seed)
end

-- ============================================================================
-- 超级以撒：拾取早餐刷新当前房间道具池
-- 当超级以撒拾取早餐（COLLECTIBLE_BREAKFAST），且当前房间道具池已经过空
--（即该池中已无任何可抽取的 collectible）时，把该池所涉及的 collectible
-- 全部恢复（ResetCollectible 清除 removed 标记并把 weight 恢复为 initialWeight）。
-- 仅恢复「当前房间池里的道具」，其它池不受影响。
-- 若当前房间池并没有过空，则拾取早餐没有任何额外效果。
-- ============================================================================

local BREAKFAST = CollectibleType.COLLECTIBLE_BREAKFAST

--- 判断某个 collectible 是否已被全局移除（removed 标记）。
--- 注意：GetRemovedCollectibles 每次调用都会重新构建整张表，故由调用方
--- 在循环外取一次 removed 表后传入，避免 O(n^2) 的重复构建。
local function IsCollectibleRemoved(removedTable, id)
  return removedTable[id] == true
end

--- 判断当前房间的池是否「已过空」：池中仍可抽取的道具数为 0。
--- 依据：原版 GetCollectible 在池耗尽时返回早餐，而「耗尽」意味着该池里
--- 所有道具要么已被全局移除、要么 weight 已降到 removeOn 以下。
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
  -- 池里一个可抽的道具都没有 → 视为已过空
  return true
end

--- 刷新当前房间池：把该池涉及的 collectible 全部恢复到原始可用状态。
---
-- 注意 ResetCollectible 是「全局」的（把道具恢复到所有池的 initialWeight 并
-- 清除 removed 标记），所以这里先用 GetCollectiblesFromPool 取出「当前池
-- 的道具 ID 列表」做过滤，只对属于当前池的那些道具调用 ResetCollectible，
-- 从而实现「只刷新当前房间池」。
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
--- 同一碰撞会以 low=true / low=false 各触发一次，这里只在 low==true（首次碰撞）
--- 时处理一次，避免重复遍历（RefreshRoomPool 本身幂等，重复也无害）。
function MOD:onPrePickupCollision(pickup, collider, low)
  if not low then
    return nil
  end
  -- 只关心底座道具（collectible）
  if pickup.Variant ~= PickupVariant.PICKUP_COLLECTIBLE then
    return nil
  end
  if pickup.SubType ~= BREAKFAST then
    return nil
  end
  -- 碰撞者必须是超级以撒玩家
  if not collider or collider.Type ~= EntityType.ENTITY_PLAYER then
    return nil
  end
  local player = collider:ToPlayer()
  if not player or player:GetPlayerType() ~= SUPER_ISAAC_TYPE then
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

-- TODO: UI 格子（左上角显示最后获得的 8/12 个被动道具图标，两行四列；长子名分两行六列）

--- UI 渲染：左上角显示最后获得的 8/12 个被动道具图标格子。
--- 用 EID 的 renderString + markup 画图标；两行四列，长子名分两行六列。
--- 六颗血差不多140
--- 3颗血差不多105
--- 图标 X 随血量变化：心数(整颗, 最多6)由「红心容器+魂心(含黑心)+骨心」求和得到，
--- 线性标定：3心→105，6心→140，即 X = 70 + 心数 * (35/3)。
local UI_RENDER_X_BASE = 70          -- 0 心时的 X
local UI_RENDER_X_PER_HEART = 35/3  -- 每颗心增加的像素（(140-105)/(6-3)）
local UI_RENDER_Y = 23
local UI_ROW_SPACING = 10   -- 行高

--- 把道具 ID 列表拼成 EID markup 字符串（如 {{Collectible105}}）
local function BuildMarkupString(ids)
  local parts = {}
  for _, id in ipairs(ids) do
    parts[#parts+1] = "{{Collectible" .. id .. "}}"
  end
  return table.concat(parts, "")
end

function MOD:onRender()
  local player = Isaac.GetPlayer(0)
  if not player or player:GetPlayerType() ~= SUPER_ISAAC_TYPE then
    return
  end
  if not EID then return end

  local maxDrop = DEFAULT_MAX_DROP
  local cols = 4
  if player:HasCollectible(CollectibleType.COLLECTIBLE_BIRTHRIGHT) then
    maxDrop = BIRTHRIGHT_MAX_DROP
    cols = 6
  end

  local ids = GetRecentPassiveItems(player, maxDrop)
  if #ids == 0 then return end

  -- 分成两行渲染（第一行 cols 个，剩下的在第二行）
  local row1 = {}
  local row2 = {}
  for i, id in ipairs(ids) do
    if i <= cols then
      row1[#row1+1] = id
    else
      row2[#row2+1] = id
    end
  end

  local color = EID:getNameColor()

  -- 计算当前心数（整颗，最多 6）：红心容器 + 魂心(含黑心) 都是半颗单位，除以 2；骨心是整颗。
  local hearts = (player:GetMaxHearts() + player:GetSoulHearts()) / 2 + player:GetBoneHearts()
  local heartCount = math.min(math.floor(hearts), 6)
  local x = UI_RENDER_X_BASE + heartCount * UI_RENDER_X_PER_HEART

  if #row1 > 0 then
    EID:renderString(BuildMarkupString(row1), Vector(x, UI_RENDER_Y), Vector(1, 1), color)
  end
  if #row2 > 0 then
    EID:renderString(BuildMarkupString(row2), Vector(x, UI_RENDER_Y + UI_ROW_SPACING), Vector(1, 1), color)
  end
end

MOD:AddCallback(ModCallbacks.MC_POST_PLAYER_INIT, MOD.onPlayerInit)
MOD:AddCallback(ModCallbacks.MC_USE_ITEM, MOD.onUseItem, NEGATIVE_D8)
MOD:AddCallback(ModCallbacks.MC_USE_CARD, MOD.onUseCard)
MOD:AddCallback(ModCallbacks.MC_USE_PILL, MOD.onUsePill)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_LEVEL, MOD.onNewLevel)
MOD:AddCallback(ModCallbacks.MC_POST_RENDER, MOD.onRender)

-- ============================================================================
-- 神该隐：单房间临时道具效果（实验/维形）
-- 卡牌「Dr Fetus Card」：使用后当前房间泪弹替换为胎儿博士炸弹（FireBomb），换房间失效。
-- 离开房间时若玩家没有真胎儿博士，则移除临时装扮。
-- ============================================================================
local DR_FETUS_CARD = Isaac.GetCardIdByName("Dr Fetus Card")
local TEMP_DR_FETUS = CollectibleType.COLLECTIBLE_DR_FETUS
local tempDrFetusActive = false

--- 使用卡牌：Dr Fetus Card 触发单房间胎儿博士炸弹泪弹
function MOD:onUseCardTempDrFetus(card, player, flags)
  if not player or type(player) ~= "userdata" then
    return nil
  end
  tempDrFetusActive = true
  local cfg = Isaac.GetItemConfig():GetCollectible(TEMP_DR_FETUS)
  if cfg then
    player:AddCostume(cfg, false)
  end
  return nil
end

--- 发射泪弹时：若临时激活，将「角色直接发射的泪弹」替换为炸弹（胎儿博士泪弹行为）
--- 通过泪弹初始位置与玩家距离判断是否角色发射：
---   角色发射 ≈ 10~17 px，跟班/悲伤炸弹分裂 ≈ 300+ px，阈值 25 可稳区分。
function MOD:onPostFireTearTempDrFetus(tear)
  if not tempDrFetusActive then
    return
  end
  local player = Isaac.GetPlayer(0)
  if not player then
    tear:Remove()
    return
  end
  -- 距离判定：只替换靠近角色的泪弹（角色直接发射），跳过跟班/炸弹分裂的泪弹
  local pos = tear.Position
  local ppos = player.Position
  local dx = pos.X - ppos.X
  local dy = pos.Y - ppos.Y
  local dist = math.sqrt(dx*dx + dy*dy)
  if dist >= 25 then
    return  -- 跟班/悲伤炸弹分裂的泪弹，不替换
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
    -- 若玩家没有真胎儿博士，移除装扮
    if player:GetCollectibleNum(TEMP_DR_FETUS, true) == 0 then
      local cfg = Isaac.GetItemConfig():GetCollectible(TEMP_DR_FETUS)
      player:RemoveCostume(cfg)
    end
  end
  tempDrFetusActive = false
end

MOD:AddCallback(ModCallbacks.MC_USE_CARD, MOD.onUseCardTempDrFetus, DR_FETUS_CARD)
MOD:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, MOD.onPostFireTearTempDrFetus)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, MOD.onNewRoomTempDrFetus)

-- ============================================================================
-- 超级该隐：星星卡（The Stars，Card 18）在宝箱房/星象房中的替换效果
-- 在宝箱房或星象房中拍星星卡 → 进入额外的宝箱房（60% 概率是额外星象房）。
-- 其他房间拍星星卡 → 原效果不变。
-- 直接复用控制台 goto 进入地图外（off-grid）房间的机制。
-- ============================================================================

-- goto 关键字映射（RoomType → 关键字，来自 REPENTOGON ConsoleMega.h）
local GOTO_KEYWORDS = {
  [RoomType.ROOM_TREASURE] = "treasure",
  [RoomType.ROOM_PLANETARIUM] = "planetarium",
  [RoomType.ROOM_SECRET] = "secret",
  [RoomType.ROOM_SUPERSECRET] = "supersecret",
  [RoomType.ROOM_ULTRASECRET] = "ultrasecret",
  [RoomType.ROOM_ANGEL] = "angel",
  [RoomType.ROOM_DEVIL] = "devil",
  [RoomType.ROOM_ISAACS] = "isaacs",
  [RoomType.ROOM_BARREN] = "barren",
  [RoomType.ROOM_LIBRARY] = "library",
  [RoomType.ROOM_CHEST] = "chest",
  [RoomType.ROOM_DICE] = "dice",
}

--- 按权重随机抽一个特殊房间，并 goto 到它（含随机 variant）
--- roomType: RoomType；不限定形状（Shape 默认任意）。
--- excludeVariant100: 是否排除 100 号特殊房间（100 号是游戏未通关时的特殊天使/恶魔房，不应随机抽到）
local function GotoRandomSpecialRoom(roomType, excludeVariant100)
  local keyword = GOTO_KEYWORDS[roomType]
  if not keyword then
    return
  end
  local maxVariant = -1
  if excludeVariant100 then
    maxVariant = 99
  end
  local room = RoomConfig.GetRandomRoom(Random(), true, StbType.SPECIAL_ROOMS, roomType, RoomShape.NUM_ROOMSHAPES, 0, maxVariant)
  if room then
    Isaac.ExecuteCommand("goto s." .. keyword .. "." .. room.Variant)
  end
end

local STAR_CARD = Card.CARD_STARS
local TREASURE_ROOM = RoomType.ROOM_TREASURE
local PLANETARIUM_ROOM = RoomType.ROOM_PLANETARIUM
local cainStarTeleporting = false  -- 标记刚从星星卡/隐士卡/月亮卡/鬼牌/愚者卡传送，需要在进入新房间后补出现动画
local cainMoonTeleporting = false  -- 标记刚从月亮卡传送，需要在新房间打开隐藏房门

--- 使用卡牌回调（MC_PRE_USE_CARD，签名 (mod, cardID, player, useFlag)，冒号方法 self=mod）
function MOD:onPreUseCardStars(cardID, player, useFlag)
  -- 只处理星星卡
  if cardID ~= STAR_CARD then
    return nil
  end
  -- 只对超级该隐生效
  if not player or player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return nil
  end
  -- 只在宝箱房或星象房中替换
  local roomType = Game():GetRoom():GetType()
  if roomType ~= TREASURE_ROOM and roomType ~= PLANETARIUM_ROOM then
    return nil  -- 其他房间，保留原效果
  end

  -- 播放消失动画
  player:AnimateTeleport(true)
  cainStarTeleporting = true

  -- 60% 概率进入额外星象房，否则进额外宝箱房
  local isPlanetarium = math.random() < 0.6
  if isPlanetarium then
    GotoRandomSpecialRoom(PLANETARIUM_ROOM)
  else
    GotoRandomSpecialRoom(TREASURE_ROOM)
  end

  -- 返回 true 取消星星卡原效果（避免再触发原版传送）
  return true
end

--- 进入新房间：若刚从星星卡传送，补播放出现动画；若刚从月亮卡传送，额外打开隐藏房堵住的门。
function MOD:onNewRoomStarTeleport()
  if not cainStarTeleporting then
    return
  end
  cainStarTeleporting = false
  local player = Isaac.GetPlayer(0)
  if player then
    player:AnimateTeleport(false)
  end

  -- 月亮卡传送后：打开隐藏房堵住的门（goto 传入的隐藏房门默认关闭，没炸弹会卡死）
  if cainMoonTeleporting then
    cainMoonTeleporting = false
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
MOD:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, MOD.onNewRoomStarTeleport)

-- ============================================================================
-- 超级该隐：隐士卡（The Hermit，Card 10）替换效果
-- 拍隐士卡 → 进入额外商店房（goto s.shop.<后缀>），后缀加权随机选取。
-- 后缀：3,4,10,11,16,17 正常权重；5,6,12,13 低权重。
-- ============================================================================
local HERMIT_CARD = Card.CARD_HERMIT
-- 后缀权重表
local SHOP_SUFFIX_WEIGHTS = {
  [3] = 2,
  [4] = 2,
  [5] = 1,
  [6] = 1,
  [10] = 2,
  [11] = 2,
  [12] = 1,
  [13] = 1,
  [16] = 2,
  [17] = 2,
}

--- 按权重随机选一个商店后缀
local function PickShopSuffix()
  local total = 0
  local list = {}
  for suffix, weight in pairs(SHOP_SUFFIX_WEIGHTS) do
    total = total + weight
    list[#list+1] = { suffix = suffix, weight = weight }
  end
  local r = math.random() * total
  local acc = 0
  for _, entry in ipairs(list) do
    acc = acc + entry.weight
    if r <= acc then
      return entry.suffix
    end
  end
  return list[#list].suffix
end

--- 使用卡牌回调：隐士卡 → 额外商店房
function MOD:onPreUseCardHermit(cardID, player, useFlag)
  if cardID ~= HERMIT_CARD then
    return nil
  end
  if not player or player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return nil
  end

  -- 播放消失动画
  player:AnimateTeleport(true)
  cainStarTeleporting = true

  -- 加权随机选后缀，进额外商店房
  local suffix = PickShopSuffix()
  Isaac.ExecuteCommand("goto s.shop." .. suffix)

  return true  -- 取消隐士卡原效果
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardHermit)

-- ============================================================================
-- 超级该隐：月亮卡（The Moon，Card 19）替换效果
-- 在隐藏房/超级隐藏房中使用 → 45% 额外隐藏房、45% 额外超隐房、10% 额外究极隐藏房。
-- 在究极隐藏房中使用 → 90% 额外究极隐藏房、5% 隐藏房、5% 超隐房。
-- 其他房间使用 → 原效果不变。
-- ============================================================================
local MOON_CARD = Card.CARD_MOON
local SECRET_ROOM = RoomType.ROOM_SECRET
local SUPERSECRET_ROOM = RoomType.ROOM_SUPERSECRET
local ULTRASECRET_ROOM = RoomType.ROOM_ULTRASECRET

--- 按权重随机选择隐藏房家族类型（返回 RoomType）
local function PickSecretRoomType(w1, w2, w3)
  local total = w1 + w2 + w3
  local r = math.random() * total
  if r < w1 then
    return RoomType.ROOM_SECRET
  elseif r < w1 + w2 then
    return RoomType.ROOM_SUPERSECRET
  else
    return RoomType.ROOM_ULTRASECRET
  end
end

--- 使用卡牌回调：月亮卡 → 额外隐藏房家族
function MOD:onPreUseCardMoon(cardID, player, useFlag)
  if cardID ~= MOON_CARD then
    return nil
  end
  if not player or player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return nil
  end

  local roomType = Game():GetRoom():GetType()
  local targetType = nil

  if roomType == SECRET_ROOM or roomType == SUPERSECRET_ROOM then
    -- 隐藏房/超隐房：45% secret, 45% supersecret, 10% ultrasecret
    targetType = PickSecretRoomType(45, 45, 10)
  elseif roomType == ULTRASECRET_ROOM then
    -- 究极隐藏房：5% secret, 5% supersecret, 90% ultrasecret
    targetType = PickSecretRoomType(5, 5, 90)
  else
    return nil  -- 其他房间，保留原效果
  end

  player:AnimateTeleport(true)
  cainStarTeleporting = true
  cainMoonTeleporting = true
  GotoRandomSpecialRoom(targetType)

  return true  -- 取消月亮卡原效果
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardMoon)

-- ============================================================================
-- 超级该隐：皇帝卡（The Emperor，Card 5）替换效果
-- 在 boss 房中使用 → 进入额外 boss 房，布局复用当前层的 boss 房（多个 boss 房随机选一个）。
-- 其他房间使用 → 原效果不变。
-- ============================================================================
local EMPEROR_CARD = Card.CARD_EMPEROR
local BOSS_ROOM = RoomType.ROOM_BOSS

--- 收集当前层所有 boss 房的 variant（可能有多个，如 XL 层）
local function GetBossRoomVariants()
  local variants = {}
  local level = Game():GetLevel()
  local rooms = level:GetRooms()
  for i = 0, rooms.Size - 1 do
    local desc = rooms:Get(i)
    if desc and desc.Data and desc.Data.Type == BOSS_ROOM then
      variants[#variants + 1] = desc.Data.Variant
    end
  end
  return variants
end

--- 使用卡牌回调：皇帝卡 → 额外 boss 房（复用当前层 boss 布局）
function MOD:onPreUseCardEmperor(cardID, player, useFlag)
  if cardID ~= EMPEROR_CARD then
    return nil
  end
  if not player or player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return nil
  end

  -- 只在 boss 房触发
  local roomType = Game():GetRoom():GetType()
  if roomType ~= BOSS_ROOM then
    return nil
  end

  -- 收集当前层 boss 房 variant，随机多选一
  local variants = GetBossRoomVariants()
  if #variants == 0 then
    return nil  -- 没有 boss 房（异常），不处理
  end
  local variant = variants[math.random(#variants)]

  player:AnimateTeleport(true)
  cainStarTeleporting = true
  Isaac.ExecuteCommand("goto s.boss." .. variant)

  return true  -- 取消皇帝卡原效果
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardEmperor)

-- ============================================================================
-- 超级该隐：愚者卡（The Fool，Card 1）替换效果
-- 在初始房间中使用 → 随机进入卧室/图书馆/宝库/骰子房。
-- 卧室占 1/4，其中 60% 干净卧室（isaacs）、40% 肮脏卧室（barren）；
-- 图书馆/宝库/骰子房各 1/4。
-- 其他房间使用 → 原效果不变。
-- ============================================================================
local FOOL_CARD = Card.CARD_FOOL

--- 使用卡牌回调：愚者卡 → 随机卧室/图书馆/宝库/骰子房
function MOD:onPreUseCardFool(cardID, player, useFlag)
  if cardID ~= FOOL_CARD then
    return nil
  end
  if not player or player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return nil
  end

  -- 只在初始房间触发
  local level = Game():GetLevel()
  local currentGrid = level:GetCurrentRoomDesc().GridIndex
  if currentGrid ~= level:GetStartingRoomIndex() then
    return nil
  end

  -- 随机选目标房间（卧室 1/4，其中 40% 肮脏卧室；图书馆/宝库/骰子房各 1/4）
  local r = math.random()
  local targetType
  if r < 0.25 then
    -- 卧室：40% 肮脏，60% 干净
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
  cainStarTeleporting = true
  GotoRandomSpecialRoom(targetType)

  return true  -- 取消愚者卡原效果
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardFool)

-- ============================================================================
-- 超级该隐：额外房间中红箱子的处理
-- 超级该隐在「额外房间」（地图外，GridIndex 为负数）中生成红箱子时，
-- 直接替换为普通箱子（避免红箱子传送到恶魔房后在额外房间之间陷入死循环）。
-- 在箱子 spawn 回调（MC_POST_PICKUP_INIT）中拦截。
-- ============================================================================

--- 箱子生成回调：超级该隐在额外房间生成红箱子 → 替换为普通箱子
function MOD:onPostPickupInit(pickup)
  -- 注意：MC_POST_PICKUP_INIT 阶段 GetVariant() 方法不可用，直接用 .Variant 字段
  if pickup.Variant ~= PickupVariant.PICKUP_REDCHEST then
    return
  end
  local player = Isaac.GetPlayer(0)
  if not player or player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return
  end
  -- 只在额外房间（GridIndex < 0）处理
  local gridIndex = Game():GetLevel():GetCurrentRoomDesc().GridIndex
  if gridIndex >= 0 then
    return
  end
  -- 替换成普通箱子
  pickup:Morph(EntityType.ENTITY_PICKUP, PickupVariant.PICKUP_CHEST, 0, true, true, false)
end

MOD:AddCallback(ModCallbacks.MC_POST_PICKUP_INIT, MOD.onPostPickupInit, PickupVariant.PICKUP_REDCHEST)

-- ============================================================================
-- 超级该隐：鬼牌（The Joker，Card 31）替换效果
-- 在恶魔房中使用 → 进入额外天使房。
-- 在天库房中使用 → 进入额外恶魔房。
-- 在其他额外房间（非恶魔/非天使）中使用 → 只播放传送动画，不实际传送。
-- 正常房间中使用 → 原效果不变。
-- ============================================================================
local JOKER_CARD = Card.CARD_JOKER
local DEVIL_ROOM = RoomType.ROOM_DEVIL
local ANGEL_ROOM = RoomType.ROOM_ANGEL

--- 使用卡牌回调：鬼牌 → 恶魔↔天使互换 / 额外房间只播动画
function MOD:onPreUseCardJoker(cardID, player, useFlag)
  if cardID ~= JOKER_CARD then
    return nil
  end
  if not player or player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return nil
  end

  local roomType = Game():GetRoom():GetType()
  local gridIndex = Game():GetLevel():GetCurrentRoomDesc().GridIndex

  if roomType == DEVIL_ROOM then
    -- 恶魔房 → 额外天使房
    player:AnimateTeleport(true)
    cainStarTeleporting = true
    GotoRandomSpecialRoom(ANGEL_ROOM, true)
    return true
  elseif roomType == ANGEL_ROOM then
    -- 天库房 → 额外恶魔房
    player:AnimateTeleport(true)
    cainStarTeleporting = true
    GotoRandomSpecialRoom(DEVIL_ROOM, true)
    return true
  elseif gridIndex < 0 then
    -- 额外房间（非恶魔/非天使）：只播放传送动画，不实际传送
    player:AnimateTeleport(true)
    return true  -- 取消鬼牌原效果（不传送到恶魔房）
  end

  return nil  -- 正常房间，保留原效果
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardJoker)

-- ============================================================================
-- 超级该隐：蓝火卡/红火卡/橡皮擦卡（单房间泪弹替换）
-- 蓝火卡：发射的泪弹变成蓝蜡烛火焰（ShootBlueCandle）。
-- 红火卡：发射的泪弹变成红蜡烛火焰（ShootRedCandle）。
-- 橡皮擦卡：发射的泪弹变成橡皮擦泪弹（TearVariant.ERASER）。
-- 三张卡单房间有效，换房间失效；无视泪弹来源（角色/跟班/分裂均替换）。
-- ============================================================================
local BLUE_FIRE_CARD = Isaac.GetCardIdByName("Blue Fire Card")
local RED_FIRE_CARD = Isaac.GetCardIdByName("Red Fire Card")
local ERASER_CARD = Isaac.GetCardIdByName("Eraser Card")

-- 当前房间氦活的效果：nil / "blue_fire" / "red_fire" / "eraser"
local activeTearEffect = nil

--- 使用卡牌：蓝火/红火/橡皮擦卡设置单房间泪弹效果
function MOD:onPreUseCardTearEffect(cardID, player, useFlag)
  if player and player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return nil
  end
  if cardID == BLUE_FIRE_CARD then
    activeTearEffect = "blue_fire"
  elseif cardID == RED_FIRE_CARD then
    activeTearEffect = "red_fire"
  elseif cardID == ERASER_CARD then
    activeTearEffect = "eraser"
  else
    return nil
  end
  return true  -- 取消卡牌本身效果（这三张卡无原版效果，只是激活状态）
end

--- 发射泪弹：根据当前激活效果替换泪弹（无视来源）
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

--- 换房间：清除效果
function MOD:onNewRoomTearEffect()
  activeTearEffect = nil
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardTearEffect)
MOD:AddCallback(ModCallbacks.MC_POST_FIRE_TEAR, MOD.onPostFireTearEffect)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, MOD.onNewRoomTearEffect)

-- ============================================================================
-- 超级该隐：射速卡/八向射击卡（单房间属性修改）
-- 射速卡：当前房间内射速极快（FireDelay = 1）。
-- 八向射击卡：当前房间内向八个方向射击（MultiShotParams 8 tears + 360°散布）。
-- 两者单房间有效，换房间恢复。
-- ============================================================================
local RAPID_FIRE_CARD = Isaac.GetCardIdByName("Rapid Fire Card")
local EIGHT_WAY_CARD = Isaac.GetCardIdByName("Eight Way Card")
local rapidFireActive = false
local eightWayActive = false

--- 使用卡牌：射速卡/八向射击卡设置单房间状态
function MOD:onPreUseCardStat(cardID, player, useFlag)
  if player and player:GetPlayerType() ~= SUPER_CAIN_TYPE then
    return nil
  end
  if cardID == RAPID_FIRE_CARD then
    rapidFireActive = true
  elseif cardID == EIGHT_WAY_CARD then
    eightWayActive = true
  else
    return nil
  end
  return true
end

--- 缓存评估：射速卡——极快射速
function MOD:onEvalCacheStat(player, cacheFlag)
  if cacheFlag == CacheFlag.CACHE_FIREDELAY and rapidFireActive then
    player.FireDelay = 1
  end
end

--- 多向射击参数：八向射击卡——8 tears + 360°散布
function MOD:onEvalMultiShotParams(player, params, weaponType)
  if eightWayActive then
    params:SetNumTears(8)
    params:SetNumLanesPerEye(8)
    params:SetSpreadAngle(WeaponType.WEAPON_TEARS, 360)
  end
end

--- 换房间：清除状态
function MOD:onNewRoomStat()
  rapidFireActive = false
  eightWayActive = false
end

MOD:AddCallback(ModCallbacks.MC_PRE_USE_CARD, MOD.onPreUseCardStat)
MOD:AddCallback(ModCallbacks.MC_EVALUATE_CACHE, MOD.onEvalCacheStat)
MOD:AddCallback(ModCallbacks.MC_EVALUATE_MULTI_SHOT_PARAMS, MOD.onEvalMultiShotParams)
MOD:AddCallback(ModCallbacks.MC_POST_NEW_ROOM, MOD.onNewRoomStat)
