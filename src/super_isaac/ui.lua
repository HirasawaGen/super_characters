-- ============================================================================
-- src/super_isaac/ui.lua —— 超级以撒 UI：左上角显示最后获得的被动道具图标格子
--
-- 用 EID 的 renderString + markup 画图标；两行四列，长子名分两行六列。
-- 图标 X 随血量变化：心数（整颗，最多 6）= 红心容器 + 魂心（含黑心）+ 骨心，
-- 线性标定：3心→105、6心→140，即 X = 70 + 心数 * (35/3)。
-- ============================================================================

local SC = SUPERCHARS
local MOD = SUPERCHARS.MOD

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
  if not player or player:GetPlayerType() ~= SC.SUPER_ISAAC_TYPE then
    return
  end
  if not EID then return end

  local maxDrop = SC.DEFAULT_MAX_DROP
  local cols = 4
  if player:HasCollectible(CollectibleType.COLLECTIBLE_BIRTHRIGHT) then
    maxDrop = SC.BIRTHRIGHT_MAX_DROP
    cols = 6
  end

  local ids = SC.GetRecentPassiveItems(player, maxDrop)
  if #ids == 0 then return end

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

  -- 当前心数（整颗，最多 6）：红心容器 + 魂心(含黑心) 都是半颗单位，除以 2；骨心是整颗。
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

MOD:AddCallback(ModCallbacks.MC_POST_RENDER, MOD.onRender)
