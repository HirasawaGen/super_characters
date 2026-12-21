-- ============================================================================
-- src/common.lua —— 跨角色共享工具
--
-- 提供：
--   * SC.PickWeighted(list) —— 按 {item, weight}[] 加权随机抽取
--   * SC.GotoRandomSpecialRoom(roomType, excludeVariant100) —— goto 到随机特殊房
--   * SC.cainStarTeleporting / SC.cainMoonTeleporting —— 超级该隐传送动画状态
--
-- 依赖：main.lua 已定义全局 SUPERCHARS（含共享常量）。
-- ============================================================================

local SC = SUPERCHARS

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

-- 超级该隐传送动画状态（跨卡牌共享）
SC.cainStarTeleporting = false  -- 刚从某卡传送，进入新房间后补「出现」动画
SC.cainMoonTeleporting = false  -- 刚从月亮卡传送，进入新房间后打开隐藏房门

--- 按 {item = x, weight = w} 列表加权随机抽取，返回 item。
--- 权重之和须 > 0。
function SC.PickWeighted(list)
  local total = 0
  for _, entry in ipairs(list) do
    total = total + entry.weight
  end
  local r = math.random() * total
  local acc = 0
  for _, entry in ipairs(list) do
    acc = acc + entry.weight
    if r <= acc then
      return entry.item
    end
  end
  return list[#list].item
end

--- 按权重随机抽一个特殊房间，并 goto 到它（含随机 variant）。
--- roomType: RoomType；不限定形状（Shape 默认任意）。
--- excludeVariant100: 是否排除 100 号特殊房间（100 号为未通关时的特殊天使/恶魔房）。
function SC.GotoRandomSpecialRoom(roomType, excludeVariant100)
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
