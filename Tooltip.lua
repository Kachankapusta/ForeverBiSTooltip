local _, ns = ...

local markers = {}
local separateTooltips = {}
local widthReady, matchingWidths = {}, {}
local initialized = false
local specIcons = {
    ["balance-druid"] = "Spell_Nature_StarFall",
    ["feral-tank-druid"] = "Ability_Racial_BearForm",
    ["feral-dps-druid"] = "Ability_Druid_CatForm",
    ["restoration-druid"] = "Spell_Nature_HealingTouch",
    ["beast-mastery-hunter"] = "Ability_Hunter_BeastTaming",
    ["marksmanship-hunter"] = "Ability_Marksmanship",
    ["survival-hunter"] = "Ability_Hunter_SwiftStrike",
    ["survival-melee-hunter"] = "ability_hunter_pet_tallstrider",
    ["arcane-mage"] = "Spell_Holy_MagicalSentry",
    ["fire-mage"] = "Spell_Fire_FireBolt02",
    ["frost-mage"] = "Spell_Frost_FrostBolt02",
    ["holy-paladin"] = "Spell_Holy_HolyBolt",
    ["protection-paladin"] = "Spell_Holy_DevotionAura",
    ["retribution-paladin"] = "Spell_Holy_AuraOfLight",
    ["shockadin-paladin"] = "Spell_Holy_SearingLight",
    ["discipline-priest"] = "Spell_Holy_WordFortitude",
    ["holy-priest"] = "Spell_Holy_Renew",
    ["shadow-priest"] = "Spell_Shadow_ShadowWordPain",
    ["assassination-rogue"] = "Ability_Rogue_Eviscerate",
    ["combat-rogue"] = "Ability_BackStab",
    ["subtlety-rogue"] = "Ability_Stealth",
    ["elemental-shaman"] = "Spell_Nature_Lightning",
    ["enhancement-shaman"] = "Spell_Nature_LightningShield",
    ["restoration-shaman"] = "Spell_Nature_MagicImmunity",
    ["affliction-warlock"] = "Spell_Shadow_DeathCoil",
    ["demonology-warlock"] = "Spell_Shadow_Metamorphosis",
    ["destruction-warlock"] = "Spell_Shadow_RainOfFire",
    ["arms-warrior"] = "Ability_Warrior_SavageBlow",
    ["fury-warrior"] = "Ability_Warrior_InnerRage",
    ["protection-warrior"] = "INV_Shield_06",
}

local function Icon(texture)
    if not texture then return "" end
    return "|TInterface\\Icons\\" .. texture .. ":14:14|t "
end

local function ClassIcon(classToken)
    local atlas = "classicon-" .. classToken:lower()
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        return "|A:" .. atlas .. ":14:14|a "
    end
    return Icon("ClassIcon_" .. classToken:sub(1, 1) .. classToken:sub(2):lower())
end

local function Secret(value)
    return issecretvalue and issecretvalue(value)
end

local function Number(value)
    return not Secret(value) and type(value) == "number"
end

local function Spacer(width)
    width = math.floor(width + 0.5)
    if width < 1 then return "" end
    return "|TInterface\\Common\\Spacer:1:" .. width .. "|t"
end

local specIndent = Spacer(18)

local function LineFont(tooltip, side, lineNumber)
    local name = tooltip:GetName()
    if Secret(name) or type(name) ~= "string" then return end
    return _G[name .. "Text" .. side .. lineNumber]
end

local function TextWidth(font, text)
    if font and font.GetUnboundedStringWidthForText then
        local width = font:GetUnboundedStringWidthForText(text)
        if not Secret(width) and type(width) == "number" then return math.floor(width + 0.5) end
    end
    return #text * 6
end

local function ColumnLabel(stage)
    local base = stage.id:match("^(.+)%-realistic$")
    local id = base or stage.id
    local phase = id:lower():match("^phase[-_ ]?(%d+)$")
    local label = ns.GetStageLabel(id)
    if id == "pre-raid" then
        label = "PR"
    elseif phase then
        label = "P" .. phase
    end
    return base and label .. "-R" or label
end

local function ColumnText(columns, font, ranks)
    local cells = {}
    for _, column in ipairs(columns) do
        local value = ranks and tostring(ranks[column.id] or "-") or column.label
        local padding = column.width - TextWidth(font, value)
        local left = math.floor(padding / 2)
        cells[#cells + 1] = Spacer(left) .. value .. Spacer(padding - left)
    end
    return table.concat(cells, " / ")
end

local function ItemID(tooltip, data)
    if not Secret(data) and type(data) == "table" then
        local id = data.id
        if not Secret(id) and type(id) == "number" and id > 0 then
            return id
        end
    end

    if not tooltip.GetItem then return end
    local _, link = tooltip:GetItem()
    if Secret(link) or type(link) ~= "string" then return end
    return tonumber(link:match("item:(%d+)"))
end

local function HasSection(tooltip, itemID)
    local marker = markers[tooltip]
    if not marker or marker.id ~= itemID then return false end

    local count = tooltip:NumLines()
    if Secret(count) or type(count) ~= "number" or count < marker.line then return false end

    local line = LineFont(tooltip, "Left", marker.line)
    if not line or not line.GetText then return false end
    local text = line:GetText()
    return not Secret(text) and text == marker.header
end

local function HideSeparate(source)
    local tooltip = separateTooltips[source]
    if tooltip then
        markers[tooltip] = nil
        widthReady[tooltip] = nil
        tooltip:Hide()
    end
end

local function PositionSeparate(source, tooltip)
    if source.IsForbidden and source:IsForbidden() then return end
    local sourcePoint = source:GetPoint(1)
    local left = not Secret(sourcePoint) and type(sourcePoint) == "string" and sourcePoint:find("LEFT", 1, true)
    local side = left and "LEFT" or "RIGHT"
    local point, relativePoint, x, y = "TOP" .. side, "BOTTOM" .. side, 0, -2

    if UIParent then
        local sourceScale, tooltipScale, screenScale = source:GetEffectiveScale(), tooltip:GetEffectiveScale(), UIParent:GetEffectiveScale()
        local bottom, top = source:GetBottom(), source:GetTop()
        local screenBottom, screenTop, height = UIParent:GetBottom(), UIParent:GetTop(), tooltip:GetHeight()
        if Number(sourceScale) and Number(tooltipScale) and Number(screenScale) and Number(bottom) and Number(top)
            and Number(screenBottom) and Number(screenTop) and Number(height) then
            local gap = 2 * tooltipScale
            local below = bottom * sourceScale - screenBottom * screenScale
            local above = screenTop * screenScale - top * sourceScale
            local needed = height * tooltipScale + gap
            if below < needed then
                if above > below then point, relativePoint, y = "BOTTOM" .. side, "TOP" .. side, 2 end
                if above < needed then
                    local sourceLeft, sourceRight = source:GetLeft(), source:GetRight()
                    local screenLeft, screenRight, width = UIParent:GetLeft(), UIParent:GetRight(), tooltip:GetWidth()
                    if Number(sourceLeft) and Number(sourceRight) and Number(screenLeft) and Number(screenRight) and Number(width) then
                        local leftSpace = sourceLeft * sourceScale - screenLeft * screenScale
                        local rightSpace = screenRight * screenScale - sourceRight * sourceScale
                        local neededWidth = width * tooltipScale + gap
                        if rightSpace >= neededWidth and rightSpace >= leftSpace then
                            point, relativePoint, x, y = "TOPLEFT", "TOPRIGHT", 2, 0
                        elseif leftSpace >= neededWidth then
                            point, relativePoint, x, y = "TOPRIGHT", "TOPLEFT", -2, 0
                        end
                    end
                end
            end
        end
    end

    local oldPoint, oldSource, oldRelativePoint = tooltip:GetPoint(1)
    if oldPoint ~= point or oldSource ~= source or oldRelativePoint ~= relativePoint then
        tooltip:ClearAllPoints()
        tooltip:SetPoint(point, source, relativePoint, x, y)
    end
end

local function MatchSeparateWidth(source, tooltip)
    if not widthReady[tooltip] or (source.IsForbidden and source:IsForbidden()) then return end
    local target = source:GetWidth()
    local width, scale = tooltip:GetWidth(), tooltip:GetScale()
    if not Number(target) or target <= 0 then return end
    if Number(width) and Number(scale) and math.abs(width * scale - target) < 0.5 then return end

    matchingWidths[tooltip] = true
    tooltip:SetScale(1)
    if tooltip.SetMinimumWidth then
        tooltip:SetMinimumWidth(0)
        tooltip:Show()
        width = tooltip:GetWidth()
        if Number(width) and width < target - 0.5 then
            tooltip:SetMinimumWidth(target)
            tooltip:Show()
            width = tooltip:GetWidth()
            if Number(width) and math.abs(width - target) > 0.5 then
                tooltip:SetMinimumWidth(math.max(0, target - (width - target)))
                tooltip:Show()
            end
        end
    end
    width = tooltip:GetWidth()
    if Number(width) and width > 0 and math.abs(width - target) > 0.5 then
        tooltip:SetScale(target / width)
    end
    matchingWidths[tooltip] = nil
end

local function UpdateSeparate(source, tooltip)
    if matchingWidths[tooltip] then return end
    MatchSeparateWidth(source, tooltip)
    PositionSeparate(source, tooltip)
end

local function PrepareSeparate(source)
    local tooltip = separateTooltips[source]
    if not tooltip then
        local name = source == GameTooltip and "ForeverBiSTooltipGameTooltip" or "ForeverBiSTooltipItemRefTooltip"
        tooltip = CreateFrame("GameTooltip", name, source, "GameTooltipTemplate")
        tooltip:EnableMouse(false)
        tooltip:SetClampedToScreen(true)
        tooltip:HookScript("OnShow", function(self) UpdateSeparate(source, self) end)
        tooltip:HookScript("OnSizeChanged", function(self)
            if self:IsShown() then UpdateSeparate(source, self) end
        end)
        local positionElapsed = 0
        tooltip:HookScript("OnUpdate", function(self, elapsed)
            positionElapsed = positionElapsed + elapsed
            if positionElapsed >= 0.1 then
                positionElapsed = 0
                PositionSeparate(source, self)
            end
        end)
        separateTooltips[source] = tooltip
    end

    tooltip:SetOwner(source, "ANCHOR_NONE")
    tooltip:SetScale(1)
    if tooltip.SetMinimumWidth then tooltip:SetMinimumWidth(0) end
    tooltip:ClearLines()
    tooltip:ClearAllPoints()
    PositionSeparate(source, tooltip)
    return tooltip
end

local function DrawSection(tooltip, itemID, matches, status, separate)
    local lineCount = tooltip:NumLines()
    if Secret(lineCount) or type(lineCount) ~= "number" then return end
    local header = ns.L["Specialization"]
    local markerLine = lineCount + (separate and 1 or 2)
    if not separate then tooltip:AddLine(" ") end
    if #matches == 0 then
        tooltip:AddLine(status, 0.3, 1, 0.4)
        markers[tooltip] = { id = itemID, line = markerLine, header = status }
        tooltip:Show()
        return true
    end

    local columns, labels = {}, {}
    for _, stage in ipairs(ns.GetAllStages()) do
        local label = ColumnLabel(stage)
        columns[#columns + 1] = { id = stage.id, label = label }
        labels[#labels + 1] = label
    end

    tooltip:AddDoubleLine(header, table.concat(labels, " / "), 0.98, 0.79, 0.36, 0.98, 0.79, 0.36)
    local phaseFont = LineFont(tooltip, "Right", markerLine)
    if separate and GameTooltipText then
        local leftFont = LineFont(tooltip, "Left", markerLine)
        if leftFont then
            leftFont:SetFontObject(GameTooltipText)
            leftFont:SetTextColor(0.98, 0.79, 0.36)
        end
        if phaseFont then
            phaseFont:SetFontObject(GameTooltipText)
            phaseFont:SetTextColor(0.98, 0.79, 0.36)
        end
    end
    local groups, byClass, bySpec = {}, {}, {}
    local font = phaseFont or LineFont(tooltip, "Right", lineCount + 1) or LineFont(tooltip, "Left", lineCount + 1)
    local rankWidth = TextWidth(font, "-")
    for _, match in ipairs(matches) do
        local spec = match.spec
        local class = spec.class
        local group = byClass[class]
        if not group then
            group = { class = class, specs = {} }
            groups[#groups + 1] = group
            byClass[class] = group
        end
        local specGroup = bySpec[spec.id]
        if not specGroup then
            specGroup = { spec = spec, ranks = {} }
            group.specs[#group.specs + 1] = specGroup
            bySpec[spec.id] = specGroup
        end
        specGroup.ranks[match.stage] = match.rank
        rankWidth = math.max(rankWidth, TextWidth(font, tostring(match.rank)))
    end

    for _, column in ipairs(columns) do
        column.width = math.max(rankWidth, TextWidth(font, column.label))
    end

    if phaseFont and phaseFont.SetText then phaseFont:SetText(ColumnText(columns, font)) end
    markers[tooltip] = { id = itemID, line = markerLine, header = header }

    for _, group in ipairs(groups) do
        local class = group.class
        local name = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
        tooltip:AddLine(ClassIcon(class) .. name, 0.98, 0.79, 0.36)
        for _, specGroup in ipairs(group.specs) do
            local spec = specGroup.spec
            local left = specIndent .. Icon(specIcons[spec.id]) .. ns.L[spec.label]
            local r, g, b = 0.96, 0.88, 0.68
            if spec.id == ns.char.spec then r, g, b = 0.3, 1, 0.4 end
            tooltip:AddDoubleLine(left, ColumnText(columns, font, specGroup.ranks), r, g, b, r, g, b)
        end
    end

    if status then tooltip:AddLine(status, 0.3, 1, 0.4) end
    tooltip:Show()
    return true
end

local function AddSection(source, data)
    if source ~= GameTooltip and source ~= ItemRefTooltip then return end
    if (source.IsForbidden and source:IsForbidden()) or not ns.db or not ns.char or not ns.db.tooltip
        or (ns.db.ctrlOnly and not IsControlKeyDown()) then
        HideSeparate(source)
        return
    end

    local itemID = ItemID(source, data)
    local separate = ns.db.separateTooltip == true
    local tooltip = source
    if separate then tooltip = separateTooltips[source] end
    if not separate then HideSeparate(source) end
    if itemID and tooltip and HasSection(tooltip, itemID) then return end
    if separate then HideSeparate(source) end
    if not itemID then return end

    local matches = ns.GetMatches(itemID)
    if not matches or #matches == 0 then return end

    local rankLimit = ns.db.tooltipMaxRank
    if rankLimit == 1 or rankLimit == 3 or rankLimit == 5 then
        local filtered = {}
        for _, match in ipairs(matches) do
            if match.rank <= rankLimit then filtered[#filtered + 1] = match end
        end
        matches = filtered
    end

    local state = ns.GetItemState(itemID)
    local status = state == "equipped" and ns.L["Equipped"] or state == "bags" and ns.L["In bags"]
    if #matches == 0 and not status then return end

    if separate then tooltip = PrepareSeparate(source) end
    if DrawSection(tooltip, itemID, matches, status, separate) and separate then
        widthReady[tooltip] = true
        UpdateSeparate(source, tooltip)
    end
end

function ns.RefreshTooltips()
    if not initialized then return end
    for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
        HideSeparate(tooltip)
        if not (tooltip.IsForbidden and tooltip:IsForbidden()) and tooltip:IsShown() and ItemID(tooltip) then
            markers[tooltip] = nil
            if tooltip.RebuildFromTooltipInfo then
                tooltip:RebuildFromTooltipInfo()
            else
                tooltip:Hide()
            end
        end
    end
end

function ns.InitTooltip()
    if initialized then return end
    if not TooltipDataProcessor or not TooltipDataProcessor.AddTooltipPostCall
        or not Enum or not Enum.TooltipDataType then return end

    initialized = true
    for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
        tooltip:HookScript("OnTooltipCleared", function(self)
            markers[self] = nil
            HideSeparate(self)
        end)
        tooltip:HookScript("OnHide", function(self)
            HideSeparate(self)
        end)
        tooltip:HookScript("OnSizeChanged", function(self)
            local separate = separateTooltips[self]
            if separate and separate:IsShown() then UpdateSeparate(self, separate) end
        end)
    end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, AddSection)
end
