-- ============================================================================
-- super_characters 入口
--
-- 本项目包含多个角色特性，按「角色」拆分为独立模块，见 src/ 目录：
--   src/common.lua         —— 共享工具（随机、goto 特殊房、传送状态）
--   src/super_isaac/*      —— 超级以撒（负八面骰、D6、骰子碎片、早餐刷池、UI）
--   src/super_cain/*       —— 超级该隐（各类卡牌替换、泪弹替换、红箱子处理）
--   eid_desc/*             —— EID 描述（zh_cn / en_us）
--
-- 共享方式说明：
--   include() 会把目标文件当作一个独立 chunk 执行（不缓存、不共享调用者的
--   local upvalue，见官方教程「Using Additional .lua Files」），因此跨文件的
--   共享状态不能靠 include 内联 local，而必须用「全局变量」承载。
--   这里用一个全局表 SUPERCHARS 承载共享上下文/常量/公共函数，
--   各 src/* 模块通过 SUPERCHARS.xxx 访问。各模块都在末尾自行注册回调。
--
-- 依赖：REPENTOGON。
-- ============================================================================

if REPENTOGON == nil then
  error("super_characters requires REPENTOGON.")
end

-- 全局共享上下文。注意：必须是全局变量（不能 local），否则 include 进来的
-- src/* 模块会拿不到。
SUPERCHARS = SUPERCHARS or {}

SUPERCHARS.MOD = SUPERCHARS.MOD or RegisterMod("super_characters", 1)

-- 共享常量
SUPERCHARS.SUPER_ISAAC_TYPE = Isaac.GetPlayerTypeByName("super_isaac")
SUPERCHARS.SUPER_CAIN_TYPE = Isaac.GetPlayerTypeByName("super_cain")
SUPERCHARS.NEGATIVE_D8 = Isaac.GetItemIdByName("NEGATIVE_D8")
SUPERCHARS.itemConfig = Isaac.GetItemConfig()

-- EID 描述（道具/角色/条件说明，中英文）
include('eid_desc.zh_cn')
include('eid_desc.en_us')

-- 共享工具
include('src.common')

-- 角色模块
include('src.super_isaac.init')
include('src.super_cain.init')
