-- SpiritRoot.lua — 灵根系统核心脚本（v2.0 品级系统）
-- 功能：
--   1. 天然灵根品级系统：7元素×4品级（下品/中品/上品/极品），Feature→令牌→功法瓶颈
--   2. 旧存档迁移：旧版灵根 Feature 自动迁移为极品(_4)
--   3. 伪灵根系统：丹药→标记Modifier→Lua检测→发放伪灵根Feature+令牌
--   4. 灵兽清理：灵兽误服伪灵根丹药时自动清理标记
-- 令牌发放策略：OnStep 定期扫描（每60帧约1秒检查一次），确保不漏发

local tbMod = GameMain:NewMod("SpiritRoot")

-- ============================================================
-- 天然灵根 — 特性 → 令牌映射
-- ============================================================

-- 灵根特性 → 对应令牌的映射表
local SPIRIT_ROOT_TOKENS = {
    ["SpiritRoot_Jin"]    = "Item_SpiritRootToken_Jin",
    ["SpiritRoot_Mu"]     = "Item_SpiritRootToken_Mu",
    ["SpiritRoot_Shui"]   = "Item_SpiritRootToken_Shui",
    ["SpiritRoot_Huo"]    = "Item_SpiritRootToken_Huo",
    ["SpiritRoot_Tu"]     = "Item_SpiritRootToken_Tu",
    ["SpiritRoot_Kong"]   = "Item_SpiritRootToken_Kong",
    ["SpiritRoot_HunDun"] = "Item_SpiritRootToken_HunDun",
}

-- 所有天然灵根特性名列表（用于遍历）
local ALL_SPIRIT_ROOTS = {
    "SpiritRoot_Jin", "SpiritRoot_Mu", "SpiritRoot_Shui",
    "SpiritRoot_Huo", "SpiritRoot_Tu", "SpiritRoot_Kong",
    "SpiritRoot_HunDun",
    -- 神修基Feature（v3.0）
    "SpiritRoot_YuanLi", "SpiritRoot_YinGuo", "SpiritRoot_LunHui",
    "SpiritRoot_QiRang", "SpiritRoot_ZhanYan",
    "SpiritRoot_ShaLu", "SpiritRoot_CiBei", "SpiritRoot_ChuangZao",
    "SpiritRoot_HuiMie", "SpiritRoot_PingHeng",
    "SpiritRoot_TongLing", "SpiritRoot_TongYou", "SpiritRoot_TongTian",
    "SpiritRoot_TongDi", "SpiritRoot_TongXuan",
    -- 体修基Feature（v3.0）
    "SpiritRoot_Zhan", "SpiritRoot_Man", "SpiritRoot_Huang",
    "SpiritRoot_Di", "SpiritRoot_Gu", "SpiritRoot_Jue",
    "SpiritRoot_Tun", "SpiritRoot_Huan", "SpiritRoot_Ba",
    "SpiritRoot_QingLong", "SpiritRoot_BaiHu", "SpiritRoot_ZhuQue",
    "SpiritRoot_XuanWu", "SpiritRoot_QiLin", "SpiritRoot_FengHuang",
    "SpiritRoot_QingLuan",
    "SpiritRoot_ShaSheng", "SpiritRoot_GongDe", "SpiritRoot_MoShen",
    "SpiritRoot_XianRen",
}

-- 通用令牌（体修/神修用，伪灵根也使用）
local UNIVERSAL_TOKEN = "Item_SpiritRootToken"

-- ============================================================
-- 伪灵根 — 标记Modifier → Feature + 令牌映射
-- ============================================================

-- 伪灵根标记Modifier → Feature + Token 映射
local PSEUDO_ROOT_MARKERS = {
    ["PseudoRoot_Marker_Jin"]    = { feature = "PseudoRoot_Jin",    token = "Item_SpiritRootToken_Jin",    stat = "PseudoRoot_Stat_Jin" },
    ["PseudoRoot_Marker_Mu"]     = { feature = "PseudoRoot_Mu",     token = "Item_SpiritRootToken_Mu",     stat = "PseudoRoot_Stat_Mu" },
    ["PseudoRoot_Marker_Shui"]   = { feature = "PseudoRoot_Shui",   token = "Item_SpiritRootToken_Shui",   stat = "PseudoRoot_Stat_Shui" },
    ["PseudoRoot_Marker_Huo"]    = { feature = "PseudoRoot_Huo",    token = "Item_SpiritRootToken_Huo",    stat = "PseudoRoot_Stat_Huo" },
    ["PseudoRoot_Marker_Tu"]     = { feature = "PseudoRoot_Tu",     token = "Item_SpiritRootToken_Tu",     stat = "PseudoRoot_Stat_Tu" },
    ["PseudoRoot_Marker_Kong"]   = { feature = "PseudoRoot_Kong",   token = "Item_SpiritRootToken_Kong",   stat = "PseudoRoot_Stat_Kong" },
    ["PseudoRoot_Marker_HunDun"] = { feature = "PseudoRoot_HunDun", token = "Item_SpiritRootToken_HunDun", stat = "PseudoRoot_Stat_HunDun" },
}

-- 天然灵根列表（用于伪灵根冲突检测，含仙修+神修）
local NATURAL_SPIRIT_ROOTS = {
    -- 仙修（7种）
    "SpiritRoot_Jin", "SpiritRoot_Mu", "SpiritRoot_Shui",
    "SpiritRoot_Huo", "SpiritRoot_Tu", "SpiritRoot_Kong",
    "SpiritRoot_HunDun",
    -- 神修（15种基Feature）
    "SpiritRoot_YuanLi", "SpiritRoot_YinGuo", "SpiritRoot_LunHui",
    "SpiritRoot_QiRang", "SpiritRoot_ZhanYan",
    "SpiritRoot_ShaLu", "SpiritRoot_CiBei", "SpiritRoot_ChuangZao",
    "SpiritRoot_HuiMie", "SpiritRoot_PingHeng",
    "SpiritRoot_TongLing", "SpiritRoot_TongYou", "SpiritRoot_TongTian",
    "SpiritRoot_TongDi", "SpiritRoot_TongXuan",
    -- 体修（15种基Feature v3.0）
    "SpiritRoot_Zhan", "SpiritRoot_Man", "SpiritRoot_Huang",
    "SpiritRoot_Di", "SpiritRoot_Gu", "SpiritRoot_Jue",
    "SpiritRoot_Tun", "SpiritRoot_Huan", "SpiritRoot_Ba",
    "SpiritRoot_QingLong", "SpiritRoot_BaiHu", "SpiritRoot_ZhuQue",
    "SpiritRoot_XuanWu", "SpiritRoot_QiLin", "SpiritRoot_FengHuang",
    "SpiritRoot_QingLuan",
    "SpiritRoot_ShaSheng", "SpiritRoot_GongDe", "SpiritRoot_MoShen",
    "SpiritRoot_XianRen",
}

-- 所有伪灵根列表（用于冲突检测）
local PSEUDO_SPIRIT_ROOTS = {
    "PseudoRoot_Jin", "PseudoRoot_Mu", "PseudoRoot_Shui",
    "PseudoRoot_Huo", "PseudoRoot_Tu", "PseudoRoot_Kong",
    "PseudoRoot_HunDun",
}

-- 全部7种专属令牌（用于混沌灵根发放）
local ALL_EXCLUSIVE_TOKENS = {
    "Item_SpiritRootToken_Jin", "Item_SpiritRootToken_Mu",
    "Item_SpiritRootToken_Shui", "Item_SpiritRootToken_Huo",
    "Item_SpiritRootToken_Tu", "Item_SpiritRootToken_Kong",
    "Item_SpiritRootToken_HunDun",
}

-- ============================================================
-- 品级系统 — 灵根品级管理（v2.0）
-- ============================================================

-- 元素 → 品级范围（仙修）
local ROOT_GRADES = {
    Jin = {1, 2, 3, 4}, Mu = {1, 2, 3, 4},
    Shui = {1, 2, 3, 4}, Huo = {1, 2, 3, 4},
    Tu = {1, 2, 3, 4}, Kong = {1, 2, 3, 4},
    HunDun = {1, 2, 3, 4},
}

-- 神修灵根定义（v3.0 新增）
-- key → {grades, display_zh}
local GOD_ROOTS = {
    -- 香火十道（3品级）
    YuanLi = {grades = {1, 2, 3}, display = "愿力灵根"},
    YinGuo = {grades = {1, 2, 3}, display = "因果灵根"},
    LunHui = {grades = {1, 2, 3}, display = "轮回灵根"},
    QiRang = {grades = {1, 2, 3}, display = "祈禳灵根"},
    ZhanYan = {grades = {1, 2, 3}, display = "占验灵根"},
    -- 天道五感（2品级）
    ShaLu = {grades = {1, 2}, display = "杀戮道"},
    CiBei = {grades = {1, 2}, display = "慈悲道"},
    ChuangZao = {grades = {1, 2}, display = "创造道"},
    HuiMie = {grades = {1, 2}, display = "毁灭道"},
    PingHeng = {grades = {1, 2}, display = "平衡道"},
    -- 灵媒五通（1品级）
    TongLing = {grades = {1}, display = "通灵"},
    TongYou = {grades = {1}, display = "通幽"},
    TongTian = {grades = {1}, display = "通天"},
    TongDi = {grades = {1}, display = "通地"},
    TongXuan = {grades = {1}, display = "通玄"},
}

-- 体修灵根定义（v3.0 新增）
local BODY_ROOTS = {
    -- 先天武道（2品级）
    Zhan = {grades = {1, 2}, display = "战灵根"},
    Man = {grades = {1, 2}, display = "蛮灵根"},
    Huang = {grades = {1, 2}, display = "荒灵根"},
    Di = {grades = {1, 2}, display = "狄灵根"},
    Gu = {grades = {1, 2}, display = "古灵根"},
    Jue = {grades = {1, 2}, display = "绝灵根"},
    Tun = {grades = {1, 2}, display = "吞灵根"},
    Huan = {grades = {1, 2}, display = "幻灵根"},
    Ba = {grades = {1, 2}, display = "霸灵根"},
    -- 血脉觉醒（1品级）
    QingLong = {grades = {1}, display = "青龙血脉"},
    BaiHu = {grades = {1}, display = "白虎血脉"},
    ZhuQue = {grades = {1}, display = "朱雀血脉"},
    XuanWu = {grades = {1}, display = "玄武血脉"},
    QiLin = {grades = {1}, display = "麒麟血脉"},
    FengHuang = {grades = {1}, display = "凤凰血脉"},
    QingLuan = {grades = {1}, display = "青鸾血脉"},
    -- 天谴淬体（1品级）
    ShaSheng = {grades = {1}, display = "杀生体"},
    GongDe = {grades = {1}, display = "功德体"},
    MoShen = {grades = {1}, display = "魔神体"},
    XianRen = {grades = {1}, display = "仙人体"},
    -- 凡人体已移除（2026-06-29：C# Harmony/反射方案不可行）
}

-- 品级数字 → 中文名
local GRADE_NAMES = {[1] = "下品", [2] = "中品", [3] = "上品", [4] = "极品"}

-- 元素缩写 → 中文（仙修用）
local ELEMENT_CN = {
    Jin = "金", Mu = "木", Shui = "水", Huo = "火",
    Tu = "土", Kong = "空", HunDun = "混沌",
}

-- 旧版 Feature → 新版极品 Feature 映射（存档迁移用，仅仙修）
local OLD_TO_NEW_FEATURE = {
    ["SpiritRoot_Jin"]    = "SpiritRoot_Jin_4",
    ["SpiritRoot_Mu"]     = "SpiritRoot_Mu_4",
    ["SpiritRoot_Shui"]   = "SpiritRoot_Shui_4",
    ["SpiritRoot_Huo"]    = "SpiritRoot_Huo_4",
    ["SpiritRoot_Tu"]     = "SpiritRoot_Tu_4",
    ["SpiritRoot_Kong"]   = "SpiritRoot_Kong_4",
    ["SpiritRoot_HunDun"] = "SpiritRoot_HunDun_4",
}


-- 构建新版品级 Feature 的全量列表（仙修28 + 神修30 + 体修30 = 88）
local ALL_GRADE_FEATURES = {}
for element, _ in pairs(ROOT_GRADES) do
    for grade = 1, 4 do
        local name = "SpiritRoot_" .. element .. "_" .. grade
        table.insert(ALL_GRADE_FEATURES, name)
        SPIRIT_ROOT_TOKENS[name] = "Item_SpiritRootToken_" .. element
        table.insert(ALL_SPIRIT_ROOTS, name)
        table.insert(NATURAL_SPIRIT_ROOTS, name)
    end
end
-- 神修品级 Feature
for rootKey, rootData in pairs(GOD_ROOTS) do
    for _, grade in ipairs(rootData.grades) do
        local name = "SpiritRoot_" .. rootKey .. "_" .. grade
        table.insert(ALL_GRADE_FEATURES, name)
        SPIRIT_ROOT_TOKENS[name] = UNIVERSAL_TOKEN
        table.insert(ALL_SPIRIT_ROOTS, name)
        table.insert(NATURAL_SPIRIT_ROOTS, name)
    end
end
-- 体修品级 Feature（v3.0，使用通用令牌）
for rootKey, rootData in pairs(BODY_ROOTS) do
    for _, grade in ipairs(rootData.grades) do
        local name = "SpiritRoot_" .. rootKey .. "_" .. grade
        table.insert(ALL_GRADE_FEATURES, name)
        SPIRIT_ROOT_TOKENS[name] = UNIVERSAL_TOKEN
        table.insert(ALL_SPIRIT_ROOTS, name)
        table.insert(NATURAL_SPIRIT_ROOTS, name)
    end
end

-- ============================================================
-- 通用工具函数
-- ============================================================

local SCAN_INTERVAL = 60
local scanTimer = 0
local processedNpcIds = {}
local _v30MigrationDone = false  -- v3.0 旧存档属性刷新标记

local function SafeAddItem(bag, itemId)
    local ok, err = pcall(function()
        if bag:GetItemCount(itemId) <= 0 then
            bag:AddItem(itemId, 1)
        end
    end)
    if not ok then
        print("[SpiritRoot] 添加物品失败: " .. itemId .. " - " .. tostring(err))
    end
end

local function SafeAddToken(bag, itemId)
    local ok, result = pcall(function()
        if bag:GetItemCount(itemId) <= 0 then
            return bag:AddItem(itemId, 1)
        end
        return true
    end)
    if not ok then
        print("[SpiritRoot] 添加令牌失败: " .. itemId .. " - " .. tostring(result))
        return false
    end
    return true
end

local function SafeCheckFeature(pm, featureName)
    local result = false
    local ok, err = pcall(function()
        result = pm:CheckFeature(featureName)
    end)
    if not ok then
        print("[SpiritRoot] CheckFeature 异常: " .. featureName .. " - " .. tostring(err))
    end
    return result
end

local function SafeAddFeature(pm, featureName)
    local ok, err = pcall(function()
        pm:AddFeature(featureName)
    end)
    if not ok then
        print("[SpiritRoot] AddFeature 失败: " .. featureName .. " - " .. tostring(err))
        return false
    end
    return true
end

local function SafeRemoveFeature(pm, featureName)
    local ok, err = pcall(function()
        pm:RemoveFeature(featureName)
    end)
    if not ok then
        print("[SpiritRoot] RemoveFeature 失败: " .. featureName .. " - " .. tostring(err))
    end
end

-- ============================================================
-- 品级系统 — 工具函数
-- ============================================================

local function GetGradeFeatureName(element, grade)
    return "SpiritRoot_" .. element .. "_" .. grade
end

local function GetNpcSpiritGrade(npc)
    local pm = npc.PropertyMgr
    if not pm then return nil end

    -- 检查仙修灵根
    for element, grades in pairs(ROOT_GRADES) do
        for g = 4, 1, -1 do
            local name = GetGradeFeatureName(element, g)
            if SafeCheckFeature(pm, name) then
                return {element = element, grade = g, category = "immortal"}
            end
        end
    end

    -- 检查神修灵根（v3.0 新增）
    for rootKey, rootData in pairs(GOD_ROOTS) do
        for g = #rootData.grades, 1, -1 do
            local name = GetGradeFeatureName(rootKey, g)
            if SafeCheckFeature(pm, name) then
                return {element = rootKey, grade = g, category = "god", display = rootData.display}
            end
        end
    end

    -- 检查体修灵根（v3.0 新增）
    for rootKey, rootData in pairs(BODY_ROOTS) do
        for g = #rootData.grades, 1, -1 do
            local name = GetGradeFeatureName(rootKey, g)
            if SafeCheckFeature(pm, name) then
                return {element = rootKey, grade = g, category = "body", display = rootData.display}
            end
        end
    end

    return nil
end

--- 获取灵根显示名
local function GetSpiritDisplayName(gradeInfo)
    if not gradeInfo then return "无灵根" end
    if gradeInfo.category == "god" then
        return (gradeInfo.display or gradeInfo.element) .. "·" .. GRADE_NAMES[gradeInfo.grade]
    else
        return (ELEMENT_CN[gradeInfo.element] or gradeInfo.element) .. "灵根·" .. GRADE_NAMES[gradeInfo.grade]
    end
end

local function FindNaturalSpiritFeature(npc)
    local pm = npc.PropertyMgr
    if not pm then return nil end
    for _, name in ipairs(ALL_GRADE_FEATURES) do
        if SafeCheckFeature(pm, name) then return name end
    end
    for oldName, _ in pairs(OLD_TO_NEW_FEATURE) do
        if SafeCheckFeature(pm, oldName) then return oldName end
    end
    return nil
end

-- ============================================================
-- 天然灵根 — 令牌发放
-- ============================================================

local function ClearAllSpiritTokens(bag)
    for _, tokenId in ipairs(ALL_EXCLUSIVE_TOKENS) do
        pcall(function()
            local count = bag:GetItemCount(tokenId)
            if count > 0 then
                for i = 1, count do bag:CostItem(tokenId, 1) end
            end
        end)
    end
    pcall(function()
        local count = bag:GetItemCount(UNIVERSAL_TOKEN)
        if count > 0 then
            for i = 1, count do bag:CostItem(UNIVERSAL_TOKEN, 1) end
        end
    end)
end

local function ClearAllTokensFromAllNpcs()
    Map.Things:GetNpcsLua(function(npc)
        if npc and npc.Bag then
            ClearAllSpiritTokens(npc.Bag)
        end
    end)
    print("[SpiritRoot] 已清除所有NPC的灵根令牌")
end

local function GrantTokensToNpc(npc)
    if not npc or not npc.PropertyMgr or not npc.Bag then return end

    local pm = npc.PropertyMgr
    local bag = npc.Bag

    local hasAnyToken = false
    pcall(function()
        if bag:GetItemCount(UNIVERSAL_TOKEN) > 0 then hasAnyToken = true end
    end)
    for _, tokenId in ipairs(ALL_EXCLUSIVE_TOKENS) do
        if not hasAnyToken then
            pcall(function()
                if bag:GetItemCount(tokenId) > 0 then hasAnyToken = true end
            end)
        end
    end
    if hasAnyToken then return end

    local foundFeature = FindNaturalSpiritFeature(npc)
    if not foundFeature then return end  -- 无灵根，静默跳过（v3.0：令牌仅作标识，不发日志）

    local tokenId = SPIRIT_ROOT_TOKENS[foundFeature]
    if not tokenId then return end

    local isHunDun = (foundFeature == "SpiritRoot_HunDun") or
        string.find(foundFeature, "SpiritRoot_HunDun_", 1, true)

    if isHunDun then
        for _, tId in pairs(ALL_EXCLUSIVE_TOKENS) do SafeAddItem(bag, tId) end
        SafeAddItem(bag, UNIVERSAL_TOKEN)
    else
        SafeAddItem(bag, tokenId)
        SafeAddItem(bag, UNIVERSAL_TOKEN)
    end
end

-- ============================================================
-- 伪灵根 — 丹药检测 + Feature + 令牌发放
-- ============================================================

local function HasAnySpiritRoot(npc)
    local pm = npc.PropertyMgr
    if not pm then return true end
    for _, name in ipairs(NATURAL_SPIRIT_ROOTS) do
        if SafeCheckFeature(pm, name) then return true end
    end
    for _, name in ipairs(PSEUDO_SPIRIT_ROOTS) do
        if SafeCheckFeature(pm, name) then return true end
    end
    return false
end

local function GrantPseudoRootTokens(npc, featureName, baseToken)
    local bag = npc.Bag
    if not bag then return false end
    if featureName == "PseudoRoot_HunDun" then
        for _, token in ipairs(ALL_EXCLUSIVE_TOKENS) do
            if not SafeAddToken(bag, token) then return false end
        end
    else
        if not SafeAddToken(bag, baseToken) then return false end
    end
    if not SafeAddToken(bag, UNIVERSAL_TOKEN) then return false end
    return true
end

local function ProcessPseudoRoot(npc)
    local pm = npc.PropertyMgr
    local bag = npc.Bag
    if not pm or not bag then return end

    for markerName, config in pairs(PSEUDO_ROOT_MARKERS) do
        local hasMarker = false
        pcall(function() hasMarker = pm:HasModifier(markerName) end)
        if not hasMarker then goto continue_marker end

        if HasAnySpiritRoot(npc) then
            pcall(function() pm:RemoveModifier(markerName) end)
            local existingRoot = "未知"
            for _, name in ipairs(NATURAL_SPIRIT_ROOTS) do
                if SafeCheckFeature(pm, name) then existingRoot = name; break end
            end
            if existingRoot == "未知" then
                for _, name in ipairs(PSEUDO_SPIRIT_ROOTS) do
                    if SafeCheckFeature(pm, name) then existingRoot = name; break end
                end
            end
            print("[SpiritRoot] *** " .. npc:GetName() .. " 已有灵根(" .. existingRoot .. "), " .. markerName .. " 失效! ***")
        else
            if GrantPseudoRootTokens(npc, config.feature, config.token) then
                local ok = false
                pcall(function() pm:AddFeature(config.feature); ok = true end)
                if ok then
                    pcall(function() pm:RemoveModifier(markerName) end)
                    -- v3.0: 伪灵根属性加成
                    if config.stat then
                        pcall(function() pm:AddModifier(config.stat) end)
                        pcall(function() pm:AddModifier("SpiritRoot_Base") end)
                    end
                    print("[SpiritRoot] " .. npc:GetName() .. " 获得伪灵根: " .. config.feature)
                else
                    print("[SpiritRoot] ERROR: " .. npc:GetName() .. " AddFeature失败 " .. config.feature)
                end
            else
                print("[SpiritRoot] ERROR: " .. npc:GetName() .. " 令牌发放失败(背包满?), 标记保留待重试")
            end
        end
        ::continue_marker::
    end

    for _, config in pairs(PSEUDO_ROOT_MARKERS) do
        if SafeCheckFeature(pm, config.feature) then
            local hasToken = false
            pcall(function()
                if bag:GetItemCount(config.token) > 0 then hasToken = true end
            end)
            if not hasToken then
                print("[SpiritRoot] 补发令牌: " .. npc:GetName() .. " " .. config.token)
                GrantPseudoRootTokens(npc, config.feature, config.token)
            end
            -- v3.0: 补发伪灵根属性 Modifier
            if config.stat then
                local hasStat = false
                pcall(function() hasStat = pm:HasModifier(config.stat) end)
                if not hasStat then
                    pcall(function() pm:AddModifier(config.stat) end)
                    pcall(function() pm:AddModifier("SpiritRoot_Base") end)
                end
            end
        end
    end
end

-- ============================================================
-- 伪灵根 → 天然灵根进化（先天造化丹）
-- ============================================================

local PSEUDO_TO_ELEMENT = {
    ["PseudoRoot_Jin"]="Jin", ["PseudoRoot_Mu"]="Mu", ["PseudoRoot_Shui"]="Shui",
    ["PseudoRoot_Huo"]="Huo", ["PseudoRoot_Tu"]="Tu", ["PseudoRoot_Kong"]="Kong",
    ["PseudoRoot_HunDun"]="HunDun",
}

local EVOLUTION_MARKER = "XianTianZaoHua_Marker"

local function ProcessXianTianZaoHua(npc)
    local pm = npc.PropertyMgr
    if not pm then return end
    local hasMarker = false
    pcall(function() hasMarker = pm:HasModifier(EVOLUTION_MARKER) end)
    if not hasMarker then return end

    local pseudoFeature = nil
    for name, _ in pairs(PSEUDO_TO_ELEMENT) do
        if SafeCheckFeature(pm, name) then pseudoFeature = name; break end
    end
    if not pseudoFeature then
        pcall(function() pm:RemoveModifier(EVOLUTION_MARKER) end)
        print("[SpiritRoot] " .. npc:GetName() .. " 无伪灵根，先天造化丹无效！")
        return
    end

    local gradeInfo = GetNpcSpiritGrade(npc)
    if gradeInfo then
        pcall(function() pm:RemoveModifier(EVOLUTION_MARKER) end)
        print("[SpiritRoot] " .. npc:GetName() .. " 已有天然灵根，先天造化丹无效！")
        return
    end

    local element = PSEUDO_TO_ELEMENT[pseudoFeature]
    local grade = (math.random() < 0.7) and 1 or 2
    local newFeature = GetGradeFeatureName(element, grade)

    SafeRemoveFeature(pm, pseudoFeature)
    if SafeCheckFeature(pm, pseudoFeature) then
        print("[SpiritRoot] ERROR: " .. npc:GetName() .. " 移除伪灵根失败，进化中止")
        return
    end

    if not SafeAddFeature(pm, newFeature) then
        print("[SpiritRoot] ERROR: " .. npc:GetName() .. " 添加天然灵根失败，尝试恢复")
        SafeAddFeature(pm, pseudoFeature)
        return
    end

    pcall(function() pm:RemoveModifier(EVOLUTION_MARKER) end)
    pcall(function() ClearAllSpiritTokens(npc.Bag) end)
    print("[SpiritRoot] 进化! " .. npc:GetName() .. " " .. pseudoFeature .. " → " .. newFeature .. " (" .. (ELEMENT_CN[element] or element) .. "灵根·" .. GRADE_NAMES[grade] .. ")")
end

local function CleanupBeastMarkers(npc)
    local pm = npc.PropertyMgr
    if not pm then return end
    for markerName, _ in pairs(PSEUDO_ROOT_MARKERS) do
        local hasMarker = false
        pcall(function() hasMarker = pm:HasModifier(markerName) end)
        if hasMarker then
            pcall(function() pm:RemoveModifier(markerName) end)
            print("[SpiritRoot] 灵兽 " .. npc:GetName() .. " 的 " .. markerName .. " 已清理")
        end
    end
end

-- ============================================================
-- 综合扫描
-- ============================================================


local function ScanAllNpcs()
    Map.Things:GetNpcsLua(function(npc)
        if not npc.PropertyMgr then return end

        local isHuman = false
        pcall(function()
            if npc.Race and npc.Race.Name == "Human" then isHuman = true end
        end)

        local isBeast = false
        pcall(function()
            if npc.IsLingShou then isBeast = true end
        end)

        if isHuman then
            GrantTokensToNpc(npc)
            ProcessPseudoRoot(npc)
            ProcessXianTianZaoHua(npc)
            SyncSpiritRootModifier(npc)
        else
            CleanupBeastMarkers(npc)
        end
    end)
    _v30MigrationDone = true  -- v3.0 首次属性迁移完成
end

-- ============================================================
-- 技能上限突破已迁移至 Modifier XML 的 <Skills> 元素
-- 使用原版 LevelOver 机制（参考修罗之体三阶），无需 Lua 实现
-- ============================================================

-- ============================================================
-- 旧存档迁移 — 旧版灵根 Feature → 新版品级 Feature
-- ============================================================

-- ============================================================
-- §3.6 天谴/道行联动 — Link Modifier 管理（定义必须在 SyncSpiritRootModifier 之前）
-- ============================================================

-- 天谴联动资格灵根（慈悲道）
local PENALTY_LINK_ROOTS = {
    "SpiritRoot_CiBei_1", "SpiritRoot_CiBei_2",
}

-- 道行联动资格灵根（空灵根/通玄/混沌/通灵/愿力）
local DAOHANG_LINK_ROOTS = {
    "SpiritRoot_Kong_1", "SpiritRoot_Kong_2", "SpiritRoot_Kong_3", "SpiritRoot_Kong_4",
    "SpiritRoot_HunDun_1", "SpiritRoot_HunDun_2", "SpiritRoot_HunDun_3", "SpiritRoot_HunDun_4",
    "SpiritRoot_TongXuan_1", "SpiritRoot_TongLing_1",
    "SpiritRoot_YuanLi_1", "SpiritRoot_YuanLi_2", "SpiritRoot_YuanLi_3",
}

local function SyncLinkModifiers(npc, gradeInfo)
    -- 天谴/道行联动不再通过父 Modifier Step 回调驱动
    -- 改为直接在 tbMod:OnStep 中处理（见 OnStepLinkUpdate）
    -- 此函数仅用于灵根变更时清理旧的子 Modifier 层数
    local pm = npc.PropertyMgr
    if not pm then return end

    local needPenaltyLink = false
    for _, feat in ipairs(PENALTY_LINK_ROOTS) do
        if SafeCheckFeature(pm, feat) then needPenaltyLink = true; break end
    end
    if not needPenaltyLink then
        pcall(function() pm:RemoveModifier("SpiritRoot_PenaltyLink_Bonus") end)
        pcall(function() pm:RemoveModifier("SpiritRoot_PenaltyLink_Penalty") end)
    end

    local needDaoHangLink = false
    for _, feat in ipairs(DAOHANG_LINK_ROOTS) do
        if SafeCheckFeature(pm, feat) then needDaoHangLink = true; break end
    end
    if not needDaoHangLink then
        pcall(function() pm:RemoveModifier("SpiritRoot_DaoHang_SpeedBonus") end)
        pcall(function() pm:RemoveModifier("SpiritRoot_DaoHang_SpeedPenalty") end)
    end
end

-- ============================================================
-- v3.0 迁移 — 旧存档克/生属性追加（Modifier XML 更新对序列化存档无效）
-- ============================================================

-- 五行元素克/生值表（ModifierProperty 的 AddV 单位是 XML 的 100 倍）
local KE_SHENG_VALUES = {
    Jin   = {ke="ToHuo",  weak="ToShui", strong="ToTu",   v= {[1]={15,10,15},[2]={30,20,30},[3]={50,35,50},[4]={75,50,75}}},
    Mu    = {ke="ToJin",  weak="ToHuo",  strong="ToShui", v= {[1]={15,10,15},[2]={30,20,30},[3]={50,35,50},[4]={75,50,75}}},
    Shui  = {ke="ToTu",   weak="ToMu",   strong="ToJin",  v= {[1]={15,10,15},[2]={30,20,30},[3]={50,35,50},[4]={75,50,75}}},
    Huo   = {ke="ToShui", weak="ToTu",   strong="ToMu",   v= {[1]={15,10,15},[2]={30,20,30},[3]={50,35,50},[4]={75,50,75}}},
    Tu    = {ke="ToMu",   weak="ToJin",  strong="ToHuo",  v= {[1]={15,10,15},[2]={30,20,30},[3]={50,35,50},[4]={75,50,75}}},
    Kong  = {ke_all=true, v={[1]=5,[2]=10,[3]=15,[4]=20}},
    HunDun= {ke_all=true, v={[1]=10,[2]=20,[3]=30,[4]=40}},
}
-- 伪灵根克/生值（单级，较小）
local PSEUDO_KE_SHENG = {
    Jin   = {ke="ToHuo",  weak="ToShui", strong="ToTu",   v={8,5,8}},
    Mu    = {ke="ToJin",  weak="ToHuo",  strong="ToShui", v={8,5,8}},
    Shui  = {ke="ToTu",   weak="ToMu",   strong="ToJin",  v={8,5,8}},
    Huo   = {ke="ToShui", weak="ToTu",   strong="ToMu",   v={8,5,8}},
    Tu    = {ke="ToMu",   weak="ToJin",  strong="ToHuo",  v={8,5,8}},
    Kong  = {ke_all=true, v=3},
    HunDun= {ke_all=true, v=5},
}

-- 迁移辅助：避免 GetNpcsLua 内联 pcall 闭包陷阱
function _MigrationApplyAddV(pm, prop, val)
    pcall(function() pm:ModifierProperty(prop, 0, 0, 0, val) end)
end

function ApplyV30Migration()
    local state = {count = 0}
    Map.Things:GetNpcsLua(function(npc)
        local pm = npc.PropertyMgr
        if not pm then return end
        local gradeInfo = GetNpcSpiritGrade(npc)
        if not gradeInfo or gradeInfo.category ~= "immortal" then return end

        local elem = gradeInfo.element
        local g = gradeInfo.grade
        local config = KE_SHENG_VALUES[elem]
        if not config then return end

        -- 幂等检查：用弱项（最后可能缺失的）判断
        local checkProp = config.ke_all and "NpcFight_ShieldResistanceToJin"
                         or ("NpcFight_ShieldResistance"..config.weak)
        local checkVal = {v = 0}
        pcall(function() checkVal.v = pm:GetProperty(checkProp, false, false, false) end)
        if checkVal.v < -0.01 then return end

        if config.ke_all then
            for _, res in ipairs({"ToJin","ToMu","ToShui","ToHuo","ToTu"}) do
                _MigrationApplyAddV(pm, "NpcFight_ShieldResistance"..res, -config.v[g])
            end
        else
            local kv = config.v[g]
            _MigrationApplyAddV(pm, "NpcFight_ShieldResistance"..config.ke, -kv[1])
            _MigrationApplyAddV(pm, "NpcFight_ShieldResistance"..config.weak, -kv[2])
            _MigrationApplyAddV(pm, "NpcFight_ShieldResistance"..config.strong, kv[3])
        end
        state.count = state.count + 1
    end)
    -- 伪灵根克/生迁移
    print("[SpiritRoot] 伪灵根迁移开始...")
    local PSEUDO_KE_SHENG = {
        Jin   = {ke="ToHuo",  weak="ToShui", strong="ToTu",   v={8,5,8}},
        Mu    = {ke="ToJin",  weak="ToHuo",  strong="ToShui", v={8,5,8}},
        Shui  = {ke="ToTu",   weak="ToMu",   strong="ToJin",  v={8,5,8}},
        Huo   = {ke="ToShui", weak="ToTu",   strong="ToMu",   v={8,5,8}},
        Tu    = {ke="ToMu",   weak="ToJin",  strong="ToHuo",  v={8,5,8}},
        Kong  = {ke_all=true, v=3},
        HunDun= {ke_all=true, v=5},
    }
    Map.Things:GetNpcsLua(function(npc)
        local pm = npc.PropertyMgr
        if not pm then return end
        local pseudoElem = nil
        for elem, _ in pairs(PSEUDO_TO_ELEMENT) do
            if SafeCheckFeature(pm, elem) then pseudoElem = elem; break end
        end
        if not pseudoElem then return end

        local elem = pseudoElem:gsub("PseudoRoot_", "")
        local config = PSEUDO_KE_SHENG[elem]
        if not config then return end

        local checkProp = config.ke_all and "NpcFight_ShieldResistanceToJin"
                         or ("NpcFight_ShieldResistance"..config.weak)  -- 用弱项检查（最后加的可能缺失）
        local checkVal = {v = 0}
        pcall(function() checkVal.v = pm:GetProperty(checkProp, false, false, false) end)
        -- 弱项为负说明已迁移过
        if checkVal.v < -0.01 then return end

        if config.ke_all then
            for _, res in ipairs({"ToJin","ToMu","ToShui","ToHuo","ToTu"}) do
                _MigrationApplyAddV(pm, "NpcFight_ShieldResistance"..res, -config.v)
            end
        else
            _MigrationApplyAddV(pm, "NpcFight_ShieldResistance"..config.ke, -config.v[1])
            _MigrationApplyAddV(pm, "NpcFight_ShieldResistance"..config.weak, -config.v[2])
            _MigrationApplyAddV(pm, "NpcFight_ShieldResistance"..config.strong, config.v[3])
        end
        state.count = state.count + 1
    end)

    if state.count > 0 then
        print("[SpiritRoot] v3.0克/生属性迁移: " .. state.count .. "名NPC")
    end
end

-- ============================================================
-- §3.8 灵根-功法匹配 — 跨类修炼 -90% 修炼速度
-- ============================================================

local function GetExpectedGongKind(gradeInfo)
    if not gradeInfo then return nil end
    if gradeInfo.category == "god" then return 1 end
    if gradeInfo.category == "body" then return 2 end
    if gradeInfo.category == "immortal" then return 0 end
    return nil
end

local function CheckSpiritGongMatch(npc, gradeInfo)
    local pm = npc.PropertyMgr
    if not pm or not pm.Practice then return end

    local gong = pm.Practice.Gong
    local hasMismatch = false

    if gong then
        local gongKind = gong.GongKind
        local expectedKind = GetExpectedGongKind(gradeInfo)

        if expectedKind == 0 then
            hasMismatch = not (gongKind == CS.XiaWorld.g_emGongKind.Dao or
                              gongKind == CS.XiaWorld.g_emGongKind.Soul)
        elseif expectedKind == 1 then
            hasMismatch = not (gongKind == CS.XiaWorld.g_emGongKind.God)
        elseif expectedKind == 2 then
            hasMismatch = not (gongKind == CS.XiaWorld.g_emGongKind.Body)
        end
    end

    local hasDebuff = false
    pcall(function() hasDebuff = pm:HasModifier("SpiritRoot_MismatchDebuff") end)

    if hasMismatch and not hasDebuff then
        pcall(function() pm:AddModifier("SpiritRoot_MismatchDebuff") end)
    elseif not hasMismatch and hasDebuff then
        pcall(function() pm:RemoveModifier("SpiritRoot_MismatchDebuff") end)
    end
end

-- ============================================================
-- Feature → Modifier 属性同步（解决旧存档NPC属性不刷新问题）
-- ============================================================

--- 同步单个NPC：根据灵根Feature确保对应的属性Modifier存在
function SyncSpiritRootModifier(npc)
    local pm = npc.PropertyMgr
    if not pm then return end

    -- 查找当前灵根品级
    local gradeInfo = GetNpcSpiritGrade(npc)
    local expectedMod = gradeInfo and ("SpiritRoot_Stat_" .. gradeInfo.element .. "_" .. gradeInfo.grade) or nil

    -- 清理不匹配的旧Modifier（仙修）
    for element, _ in pairs(ROOT_GRADES) do
        for grade = 1, 4 do
            local modName = "SpiritRoot_Stat_" .. element .. "_" .. grade
            local has = false
            pcall(function() has = pm:HasModifier(modName) end)
            if has and modName ~= expectedMod then
                pcall(function() pm:RemoveModifier(modName) end)
            end
        end
    end

    -- 清理不匹配的旧Modifier（神修 v3.0）
    for rootKey, rootData in pairs(GOD_ROOTS) do
        for _, grade in ipairs(rootData.grades) do
            local modName = "SpiritRoot_Stat_" .. rootKey .. "_" .. grade
            local has = false
            pcall(function() has = pm:HasModifier(modName) end)
            if has and modName ~= expectedMod then
                pcall(function() pm:RemoveModifier(modName) end)
            end
        end
    end

    -- 清理不匹配的旧Modifier（体修 v3.0）
    for rootKey, rootData in pairs(BODY_ROOTS) do
        for _, grade in ipairs(rootData.grades) do
            local modName = "SpiritRoot_Stat_" .. rootKey .. "_" .. grade
            local has = false
            pcall(function() has = pm:HasModifier(modName) end)
            if has and modName ~= expectedMod then
                pcall(function() pm:RemoveModifier(modName) end)
            end
        end
    end

    -- 添加匹配的Modifier（MaxStack=1，重复 Add 不会叠加）
    if expectedMod then
        pcall(function() pm:AddModifier(expectedMod) end)
    end

    -- 确保 SpiritRoot_Base 存在（v3.0 共享基础属性）
    if expectedMod then
        local hasBase = false
        pcall(function() hasBase = pm:HasModifier("SpiritRoot_Base") end)
        if not hasBase then
            pcall(function() pm:AddModifier("SpiritRoot_Base") end)
        end
    end

    -- §3.6 天谴/道行联动 Modifier 同步
    SyncLinkModifiers(npc, gradeInfo)

    -- §3.8 灵根-功法匹配检测
    CheckSpiritGongMatch(npc, gradeInfo)

end

-- 注意：RefreshAllFeatures 经实测 RemoveFeature+AddFeature 不会刷新已创建NPC的属性。
-- 改用 Modifier 系统（上面 SyncSpiritRootModifier）来管理属性加成。

function MigrateOldSave()
    local state = { count = 0, checked = 0, skipped = 0 }
    print("[SpiritRoot] 开始旧存档迁移扫描...")

    Map.Things:GetNpcsLua(function(npc)
        local pm = npc.PropertyMgr
        if not pm then return end
        state.checked = state.checked + 1

        local hasNew = false
        for _, newName in ipairs(ALL_GRADE_FEATURES) do
            if SafeCheckFeature(pm, newName) then hasNew = true; break end
        end
        if hasNew then state.skipped = state.skipped + 1; return end

        local migrated = false
        for oldName, newName in pairs(OLD_TO_NEW_FEATURE) do
            if SafeCheckFeature(pm, oldName) then
                SafeRemoveFeature(pm, oldName)
                if SafeCheckFeature(pm, oldName) then
                    print("[SpiritRoot] WARNING: " .. npc:GetName() .. " 移除 " .. oldName .. " 失败，跳过迁移")
                else
                    if SafeAddFeature(pm, newName) then
                        migrated = true
                        state.count = state.count + 1
                        print("[SpiritRoot] 存档迁移: " .. npc:GetName() .. " " .. oldName .. " → " .. newName)
                    else
                        print("[SpiritRoot] ERROR: " .. npc:GetName() .. " 添加 " .. newName .. " 失败，尝试恢复 " .. oldName)
                        SafeAddFeature(pm, oldName)
                    end
                end
            end
        end

        if migrated then
            pcall(function() ClearAllSpiritTokens(npc.Bag) end)
        end
    end)

    print("[SpiritRoot] 迁移扫描完成: 检查=" .. state.checked .. " 迁移=" .. state.count .. " 跳过=" .. state.skipped)
    if state.count > 0 then
        print("[SpiritRoot] 旧存档迁移完成，共迁移 " .. state.count .. " 名NPC（旧灵根→极品）")
    else
        print("[SpiritRoot] 无需迁移（未发现旧版灵根Feature）")
    end
    return state.count
end

-- ============================================================
-- MOD 生命周期回调
-- ============================================================

function tbMod:OnInit()
    print("[SpiritRoot] 灵根系统 v3.0 已初始化（百灵根扩展 + 凡人体）")
end

function tbMod:OnAfterLoad()
    print("[SpiritRoot] 存档已加载，等待场景就绪...")
end

function tbMod:OnEnter()
    local migrated = 0
    if Map and Map.Things then migrated = MigrateOldSave() end
    if migrated > 0 then
        ClearAllTokensFromAllNpcs()
    end

    -- v3.0 迁移已移除，改用控制台命令 SpiritRoot_FixKeSheng()

    processedNpcIds = {}
    ScanAllNpcs()
    _v30MigrationDone = true
    if migrated > 0 then
        print("[SpiritRoot] 场景进入，旧存档已迁移（" .. migrated .. "名NPC→极品灵根）")
    else
        print("[SpiritRoot] 场景进入，已完成NPC扫描")
    end
end

-- §3.6 联动更新计时器
local linkUpdateTimer = 0
local LINK_UPDATE_INTERVAL = 5  -- 天谴联动每5秒

function tbMod:OnStep(dt)
    scanTimer = scanTimer + 1
    if scanTimer >= SCAN_INTERVAL then
        scanTimer = 0
        ScanAllNpcs()
    end

    -- §3.6 天谴/道行联动：每5秒更新一次
    linkUpdateTimer = linkUpdateTimer + dt
    if linkUpdateTimer >= LINK_UPDATE_INTERVAL then
        linkUpdateTimer = 0
        UpdateAllLinkModifiers()
    end
end

-- ============================================================
-- §3.6 天谴/道行联动 — 批量更新
-- ============================================================

function UpdateAllLinkModifiers()
    Map.Things:GetNpcsLua(function(npc)
        local pm = npc.PropertyMgr
        if not pm then return end

        -- 检查是否有联动资格的灵根
        local needPenalty = false
        for _, feat in ipairs(PENALTY_LINK_ROOTS) do
            if SafeCheckFeature(pm, feat) then needPenalty = true; break end
        end

        local needDaoHang = false
        for _, feat in ipairs(DAOHANG_LINK_ROOTS) do
            if SafeCheckFeature(pm, feat) then needDaoHang = true; break end
        end

        -- 天谴联动更新
        if needPenalty then
            UpdatePenaltyLink(pm, npc)
        end

        -- 道行联动更新
        if needDaoHang then
            UpdateDaoHangLink(pm, npc)
        end

        -- §3.5.3 天谴淬体动态堆叠
        UpdateBodyDynamicLinks(pm, npc)
    end)
end

-- 记录上次天谴联动值，用于重置（避免 ModifierProperty 累积）
local _lastPenaltyStacks = {}

function UpdatePenaltyLink(pm, npc)
    local penalty = 0
    pcall(function() penalty = pm.Practice:GetPenalty() end)

    local stacks = math.min(math.floor(math.abs(penalty)), 100)
    if penalty > 0 then stacks = -stacks end

    -- 用 tostring(npc) 作为唯一键（避免 pm.me 为空的问题）
    local npcKey = tostring(npc)

    -- 先回退上次的加成
    local prev = _lastPenaltyStacks[npcKey] or 0
    if prev ~= 0 then
        local resetV = -prev
        pcall(function() pm:ModifierProperty("NpcFight_FabaoPowerAddP", 0, 0, 0, resetV) end)
        pcall(function() pm:ModifierProperty("NpcFight_SpellPowerAddP", 0, 0, 0, resetV) end)
    end

    -- 应用新加成
    if stacks ~= 0 then
        pcall(function() pm:ModifierProperty("NpcFight_FabaoPowerAddP", 0, 0, 0, stacks) end)
        pcall(function() pm:ModifierProperty("NpcFight_SpellPowerAddP", 0, 0, 0, stacks) end)
    end

    _lastPenaltyStacks[npcKey] = stacks
end

local _lastDaoHangBAddV = {}

function UpdateDaoHangLink(pm, npc)
    -- 道行值 = 原始道行 + AbilityLvAddV（灵根修正的道行）
    local rawDh = 0
    pcall(function() rawDh = pm.Practice:GetDaoHang() end)
    local abilityMod = 0
    pcall(function() abilityMod = pm:GetProperty("AbilityLvAddV", false, false, false) end)
    local dh = rawDh + abilityMod

    local npcKey = tostring(npc)

    -- 回退上次的 BAddV
    local prev = _lastDaoHangBAddV[npcKey] or 0
    if prev ~= 0 then
        pcall(function() pm:ModifierProperty("DeepPracticeSpeedSpecialCoefficient", -prev, 0, 0, 0) end)
    end

    -- 计算新加成
    local newBonus = 0
    if dh < 0 then
        local stacks = math.min(math.ceil(math.sqrt(math.abs(dh)) * 1.0), 50)
        newBonus = stacks * 0.04  -- 每层 +0.04
    elseif dh > 0 then
        local penaltyStacks = math.min(math.ceil(math.sqrt(dh) * 0.5), 25)
        newBonus = -(penaltyStacks * 0.04)  -- 每层 -0.04
        -- 厚积薄发：参悟加速
        local expGain = dh * dh / 100
        pcall(function()
            pm.Practice:AddResource(CS.XiaWorld.g_emPracticeResourceType.Experience, expGain)
        end)
    end

    -- 应用新加成
    if newBonus ~= 0 then
        pcall(function() pm:ModifierProperty("DeepPracticeSpeedSpecialCoefficient", newBonus, 0, 0, 0) end)
    end

    _lastDaoHangBAddV[npcKey] = newBonus
end

-- ============================================================
-- §3.5.3 天谴淬体动态堆叠 — 杀生体/功德体/魔神体
-- ============================================================

local _lastBodyStacks = {}  -- key: npcKey_feat → prev stacks

local BODY_DYNAMIC_FEATURES = {
    "SpiritRoot_ShaSheng_1", "SpiritRoot_GongDe_1", "SpiritRoot_MoShen_1",
}

function UpdateBodyDynamicLinks(pm, npc)
    local npcKey = tostring(npc)

    -- 杀生体：天谴→攻击
    if SafeCheckFeature(pm, "SpiritRoot_ShaSheng_1") then
        local penalty = 0
        pcall(function() penalty = pm.Practice:GetPenalty() end)
        local stacks = 0
        if penalty > 0 then
            stacks = math.min(math.ceil(math.sqrt(penalty) * 1.0), 50)
        end
        local key = npcKey .. "_sha"
        local prev = _lastBodyStacks[key] or 0
        if prev ~= 0 then
            pcall(function() pm:ModifierProperty("BodyPractice_SuperPartAddv_AtkPower", -prev * 2, 0, 0, 0) end)
        end
        if stacks > 0 then
            pcall(function() pm:ModifierProperty("BodyPractice_SuperPartAddv_AtkPower", stacks * 2, 0, 0, 0) end)
        end
        _lastBodyStacks[key] = stacks
    end

    -- 功德体：功德→防御
    if SafeCheckFeature(pm, "SpiritRoot_GongDe_1") then
        local penalty = 0
        pcall(function() penalty = pm.Practice:GetPenalty() end)
        local virtue = -penalty
        local stacks = 0
        if virtue > 0 then
            stacks = math.min(math.ceil(math.sqrt(virtue) * 1.0), 50)
        end
        local key = npcKey .. "_gong"
        local prev = _lastBodyStacks[key] or 0
        if prev ~= 0 then
            pcall(function() pm:ModifierProperty("BodyPractice_SuperPartAddv_DefPower", -prev * 2, 0, 0, 0) end)
        end
        if stacks > 0 then
            pcall(function() pm:ModifierProperty("BodyPractice_SuperPartAddv_DefPower", stacks * 2, 0, 0, 0) end)
        end
        _lastBodyStacks[key] = stacks
    end

    -- 魔神体：执念→淬体速度
    if SafeCheckFeature(pm, "SpiritRoot_MoShen_1") then
        local obsession = 0
        pcall(function()
            local practice = pm.Practice
            local field = practice:GetType():GetField("GodPracticeData")
            if field then
                local godData = field:GetValue(practice)
                if godData then
                    local obsField = godData:GetType():GetField("Obsession")
                    if obsField then
                        obsession = tonumber(obsField:GetValue(godData)) or 0
                    end
                end
            end
        end)
        local stacks = math.min(math.ceil(obsession * 10), 30)
        local key = npcKey .. "_mo"
        local prev = _lastBodyStacks[key] or 0
        if prev ~= 0 then
            pcall(function() pm:ModifierProperty("BodyPratice_QuenchingSpeed", -(prev * 0.05), 0, 0, 0) end)
        end
        if stacks > 0 then
            pcall(function() pm:ModifierProperty("BodyPratice_QuenchingSpeed", stacks * 0.05, 0, 0, 0) end)
        end
        _lastBodyStacks[key] = stacks
    end
end

-- ============================================================
-- 调试命令（控制台可用）
-- ============================================================

SpiritRoot_Scan = function()
    ScanAllNpcs()
    print("[SpiritRoot] 手动扫描完成")
end

SpiritRoot_CheckNpc = function(name)
    local found = false
    Map.Things:GetNpcsLua(function(n)
        if n:GetName() == name then
            found = true
            local pm = n.PropertyMgr
            local bag = n.Bag
            print("=== " .. name .. " 灵根检测 ===")
            local gradeInfo = GetNpcSpiritGrade(n)
            if gradeInfo then
                print("  品级: " .. GetSpiritDisplayName(gradeInfo))
            else
                for oldName, _ in pairs(OLD_TO_NEW_FEATURE) do
                    if SafeCheckFeature(pm, oldName) then
                        print("  灵根: " .. oldName .. "（旧版格式，需迁移）")
                        break
                    end
                end
            end
            for _, root in ipairs(ALL_SPIRIT_ROOTS) do
                if SafeCheckFeature(pm, root) then
                    print("  Feature: " .. root)
                end
            end
            print("  通用令牌: " .. tostring(bag:GetItemCount(UNIVERSAL_TOKEN) > 0))
            for _, token in ipairs(ALL_EXCLUSIVE_TOKENS) do
                pcall(function()
                    if bag:GetItemCount(token) > 0 then
                        print("  " .. token .. ": 已持有")
                    end
                end)
            end
        end
    end)
    if not found then
        print("[SpiritRoot] 未找到NPC: " .. name)
    end
end

SpiritRoot_PseudoScan = function()
    local count = 0
    Map.Things:GetNpcsLua(function(npc)
        local isBeast = false
        pcall(function() if npc.IsLingShou then isBeast = true end end)
        if not isBeast then
            count = count + 1
            ProcessPseudoRoot(npc)
        end
    end)
    print("[SpiritRoot] 伪灵根扫描完成，处理了" .. count .. "名修炼者")
end

SpiritRoot_CheckSpiritRoot = function(name)
    local matches = {}
    Map.Things:GetNpcsLua(function(n)
        local npcName = n:GetName()
        if npcName == name then matches = { n }; return end
        if string.find(npcName, name, 1, true) then table.insert(matches, n) end
    end)
    if #matches == 0 then print("[SpiritRoot] 未找到NPC: " .. name); return end
    if #matches > 1 then
        print("[SpiritRoot] 找到" .. #matches .. "个匹配的NPC:")
        for _, n in ipairs(matches) do print("  - " .. n:GetName()) end
        return
    end

    local n = matches[1]
    local pm = n.PropertyMgr
    local bag = n.Bag
    print("=== " .. n:GetName() .. " 灵根状态 ===")
    print("[天然灵根]")
    local gradeInfo = GetNpcSpiritGrade(n)
    if gradeInfo then
        print("  " .. GetGradeFeatureName(gradeInfo.element, gradeInfo.grade) .. " (" .. GetSpiritDisplayName(gradeInfo) .. ") [OK]")
    else
        for oldName, _ in pairs(OLD_TO_NEW_FEATURE) do
            if SafeCheckFeature(pm, oldName) then print("  " .. oldName .. "（旧版，待迁移）[OK]") end
        end
    end
    for _, featName in ipairs(NATURAL_SPIRIT_ROOTS) do
        if SafeCheckFeature(pm, featName) then print("  " .. featName .. " ✓") end
    end
    print("[伪灵根]")
    for _, featName in ipairs(PSEUDO_SPIRIT_ROOTS) do
        if SafeCheckFeature(pm, featName) then print("  " .. featName .. " ✓") end
    end
    print("[标记Modifier]")
    for markerName, _ in pairs(PSEUDO_ROOT_MARKERS) do
        local has = false
        pcall(function() has = pm:HasModifier(markerName) end)
        if has then print("  " .. markerName .. " ✓ (待处理)") end
    end
    print("[令牌]")
    for _, token in ipairs(ALL_EXCLUSIVE_TOKENS) do
        local count = 0
        pcall(function() count = bag:GetItemCount(token) end)
        if count > 0 then print("  " .. token .. " x" .. count) end
    end
    local uniCount = 0
    pcall(function() uniCount = bag:GetItemCount(UNIVERSAL_TOKEN) end)
    if uniCount > 0 then print("  " .. UNIVERSAL_TOKEN .. " x" .. uniCount) end
end

SpiritRoot_ListAllRoots = function()
    local count = 0
    Map.Things:GetNpcsLua(function(n)
        pcall(function()
            local isBeast = false
            pcall(function() if n.IsLingShou then isBeast = true end end)
            if not isBeast then
                count = count + 1
                local pm = n.PropertyMgr
                local rootType = "无灵根"
                local gradeInfo = GetNpcSpiritGrade(n)
                if gradeInfo then
                    rootType = GetSpiritDisplayName(gradeInfo)
                else
                    for oldName, _ in pairs(OLD_TO_NEW_FEATURE) do
                        if SafeCheckFeature(pm, oldName) then rootType = oldName .. "（旧版）"; break end
                    end
                end
                if rootType == "无灵根" then
                    for _, featName in ipairs(PSEUDO_SPIRIT_ROOTS) do
                        if SafeCheckFeature(pm, featName) then rootType = featName; break end
                    end
                end
                print(n:GetName() .. " | " .. rootType)
            end
        end)
    end)
    print("[SpiritRoot] 共" .. count .. "名修炼者")
end

--- 手动给NPC添加灵根用于测试：SpiritRoot_AddRoot("陈浩", "SpiritRoot_Jin_3")
SpiritRoot_AddRoot = function(name, featureName)
    Map.Things:GetNpcsLua(function(n)
        if n:GetName() == name then
            local pm = n.PropertyMgr
            ClearAllSpiritTokens(n.Bag)
            for _, f in ipairs(NATURAL_SPIRIT_ROOTS) do SafeRemoveFeature(pm, f) end
            for _, f in ipairs(PSEUDO_SPIRIT_ROOTS) do SafeRemoveFeature(pm, f) end
            if SafeAddFeature(pm, featureName) then
                print("[SpiritRoot] " .. name .. " 已赋予 " .. featureName)
                GrantTokensToNpc(n)
                -- 立即同步 Modifier（不等 OnStep 定时器）
                SyncSpiritRootModifier(n)
                local gradeInfo = GetNpcSpiritGrade(n)
                if gradeInfo then
                    print("[SpiritRoot] 属性已同步: " .. GetSpiritDisplayName(gradeInfo))
                end
            else
                print("[SpiritRoot] 赋予失败: " .. featureName)
            end
        end
    end)
end

--- 读取 NPC 属性：使用 pm:GetProperty(name) — API 文档确认
-- 签名: public float GetProperty(string name, bool noow=false, bool noadd=false, bool real=false)
local function _ReadPropSafe(pm, propName)
    local ok, val = pcall(function()
        return pm:GetProperty(propName, false, false, false)
    end)
    if ok then
        print("  " .. propName .. " = " .. tostring(val))
    else
        print("  " .. propName .. " = (读取失败: " .. tostring(val) .. ")")
    end
end

--- 查看NPC属性：SpiritRoot_CheckProp("陈浩")
SpiritRoot_CheckProp = function(name)
    Map.Things:GetNpcsLua(function(n)
        if n:GetName() == name then
            local pm = n.PropertyMgr
            print("=== " .. name .. " 属性检查 ===")
            local props = {"NpcFight_FabaoPowerAddP","NpcFight_SpellPowerAddP","MaxAge","NpcLingMaxValue","DeepPracticeSpeedSpecialCoefficient","LingAbsorbSpeed","GodPenaltyAddV","BodyPratice_MaxZhenQi","BodyPratice_QuenchingSpeed","GodCity_GuardEffect","BodyPractice_SuperPartAddv_AtkPower","BodyPractice_SuperPartAddv_DefPower"}
            for _, prop in ipairs(props) do
                _ReadPropSafe(pm, prop)
            end
        end
    end)
end

--- 清理测试残留：重置 ModifierProperty 脏数据
SpiritRoot_Cleanup = function(name)
    Map.Things:GetNpcsLua(function(n)
        if n:GetName() == name then
            local pm = n.PropertyMgr
            -- 重置可能被测试污染的属性
            pcall(function() pm:ModifierProperty("NpcFight_FabaoPowerAddP", 0, 0, 0, -100) end)
            pcall(function() pm:ModifierProperty("NpcFight_SpellPowerAddP", 0, 0, 0, -100) end)
            pcall(function() pm:ModifierProperty("DeepPracticeSpeedSpecialCoefficient", -10, 0, 0, 0) end)
            print("[SpiritRoot] " .. name .. " 已清理测试残留")
        end
    end)
end

--- 一次性修复旧存档克/生属性（reload后执行一次即可，幂等）
SpiritRoot_FixKeSheng = function()
    local state = {n=0}
    Map.Things:GetNpcsLua(function(npc)
        local pm = npc.PropertyMgr
        if not pm then return end
        local gradeInfo = GetNpcSpiritGrade(npc)

        -- 天然灵根
        if gradeInfo and gradeInfo.category == "immortal" then
            local config = KE_SHENG_VALUES[gradeInfo.element]
            if config then
                local g = gradeInfo.grade
                -- 用弱值判断是否已修复
                local checkProp = config.ke_all and "NpcFight_ShieldResistanceToJin"
                                 or ("NpcFight_ShieldResistance"..config.weak)
                local cv = {v=0}
                pcall(function() cv.v = pm:GetProperty(checkProp, false, false, false) end)
                -- 已修复则跳过
                if cv.v >= -0.01 then
                    if config.ke_all then
                        for _, res in ipairs({"ToJin","ToMu","ToShui","ToHuo","ToTu"}) do
                            pcall(function() pm:ModifierProperty("NpcFight_ShieldResistance"..res, 0,0,0, -config.v[g]) end)
                        end
                    else
                        local kv = config.v[g]
                        pcall(function() pm:ModifierProperty("NpcFight_ShieldResistance"..config.ke, 0,0,0, -kv[1]) end)
                        pcall(function() pm:ModifierProperty("NpcFight_ShieldResistance"..config.weak, 0,0,0, -kv[2]) end)
                        pcall(function() pm:ModifierProperty("NpcFight_ShieldResistance"..config.strong, 0,0,0, kv[3]) end)
                    end
                    state.n = state.n + 1
                end
            end
        end

        -- 伪灵根
        for feat, elem in pairs(PSEUDO_TO_ELEMENT) do
            if SafeCheckFeature(pm, feat) then
                local config = PSEUDO_KE_SHENG[elem]
                if config then
                    local checkProp = config.ke_all and "NpcFight_ShieldResistanceToJin"
                                     or ("NpcFight_ShieldResistance"..config.weak)
                    local cv = {v=0}
                    pcall(function() cv.v = pm:GetProperty(checkProp, false, false, false) end)
                    if cv.v >= -0.01 then
                        if config.ke_all then
                            for _, res in ipairs({"ToJin","ToMu","ToShui","ToHuo","ToTu"}) do
                                pcall(function() pm:ModifierProperty("NpcFight_ShieldResistance"..res, 0,0,0, -config.v) end)
                            end
                        else
                            pcall(function() pm:ModifierProperty("NpcFight_ShieldResistance"..config.ke, 0,0,0, -config.v[1]) end)
                            pcall(function() pm:ModifierProperty("NpcFight_ShieldResistance"..config.weak, 0,0,0, -config.v[2]) end)
                            pcall(function() pm:ModifierProperty("NpcFight_ShieldResistance"..config.strong, 0,0,0, config.v[3]) end)
                        end
                        state.n = state.n + 1
                    end
                end
                break
            end
        end
    end)
    print("[SpiritRoot] 克/生属性修复完成: " .. state.n .. "名NPC")
end

print("[SpiritRoot] 脚本加载完成（灵根系统 v3.0 — 百灵根+联动）")
