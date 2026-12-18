local addonName, ns = ...

ns.Classes = {
    { id = "DRUID", label = "Druid" },
    { id = "HUNTER", label = "Hunter" },
    { id = "MAGE", label = "Mage" },
    { id = "PALADIN", label = "Paladin" },
    { id = "PRIEST", label = "Priest" },
    { id = "ROGUE", label = "Rogue" },
    { id = "SHAMAN", label = "Shaman" },
    { id = "WARLOCK", label = "Warlock" },
    { id = "WARRIOR", label = "Warrior" },
}

ns.Slots = {
    { id = "head", label = "Head" }, { id = "neck", label = "Neck" },
    { id = "shoulder", label = "Shoulders" }, { id = "back", label = "Back" },
    { id = "chest", label = "Chest" }, { id = "wrist", label = "Wrists" },
    { id = "hands", label = "Hands" }, { id = "waist", label = "Waist" },
    { id = "legs", label = "Legs" }, { id = "feet", label = "Feet" },
    { id = "finger1", label = "Ring 1" }, { id = "finger2", label = "Ring 2" },
    { id = "trinket1", label = "Trinket 1" }, { id = "trinket2", label = "Trinket 2" },
    { id = "weapon", label = "Main hand" }, { id = "offhand", label = "Off hand" },
    { id = "ranged", label = "Ranged" },
}

local specByID, slotByID = {}, {}
local requested, owned = {}, {}
local itemIndex
local qualityIDs = { poor = 0, common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }

for _, spec in ipairs(ns.Specs) do specByID[spec.id] = spec end
for _, slot in ipairs(ns.Slots) do slotByID[slot.id] = slot end

local function Secret(value)
    return issecretvalue and issecretvalue(value)
end

function ns.GetSpec(id)
    return specByID[id]
end

local function StageInfo(id)
    if id == "pre-raid" then return -1, ns.L["Pre-Raid"] end

    local base = id:match("^(.+)%-realistic$")
    if base then
        local rank, label = StageInfo(base)
        return rank, label .. " (" .. ns.L["Realistic"] .. ")"
    end

    local key = id:lower()
    local tier = key:match("^t(%d+)$")
    if tier then return tonumber(tier), "T" .. tier end
    local phase = key:match("^phase[-_ ]?(%d+)$")
    if phase then return tonumber(phase), ns.L["Phase"] .. " " .. phase end
    if id:match("^%d+$") then return tonumber(id), id end

    if id:match("^[%l%d][%l%d_-]*$") then
        local label = id:gsub("[-_]+", " "):gsub("^%l", string.upper):gsub(" %l", string.upper)
        return math.huge, label
    end
    return math.huge, id
end

function ns.GetStageLabel(id)
    local _, label = StageInfo(id)
    return label
end

function ns.GetSlotLabel(id)
    return ns.L[slotByID[id] and slotByID[id].label or id]
end

local function SortStages(stages, includeRealistic)
    local result = {}
    local order = {}
    for id in pairs(stages) do
        local base = id:match("^(.+)%-realistic$")
        if includeRealistic or not base or not stages[base] then
            local rank, label = StageInfo(id)
            order[id] = rank
            result[#result + 1] = { id = id, label = label }
        end
    end
    table.sort(result, function(left, right)
        if order[left.id] ~= order[right.id] then return order[left.id] < order[right.id] end
        return left.id < right.id
    end)
    return result
end

function ns.GetStages(specID, includeRealistic)
    local entry = ns.Lists[specID or ns.char.spec]
    return entry and SortStages(entry.stages, includeRealistic) or {}
end

local allStages

function ns.GetAllStages()
    if not allStages then
        local stages = {}
        for _, entry in pairs(ns.Lists) do
            for id in pairs(entry.stages) do stages[id] = true end
        end
        allStages = SortStages(stages, true)
    end
    return allStages
end

function ns.HasRealistic(specID)
    local entry = ns.Lists[specID or ns.char.spec]
    return entry ~= nil and entry.stages[ns.char.stage .. "-realistic"] ~= nil
end

function ns.GetList(specID, stageID, realistic)
    local entry = ns.Lists[specID or ns.char.spec]
    if not entry then return end
    local stage = stageID or ns.char.stage
    if realistic == nil then realistic = ns.char.realistic end
    if realistic and entry.stages[stage .. "-realistic"] then stage = stage .. "-realistic" end
    return entry.stages[stage]
end

local refreshQueued = false

local function Refresh()
    if refreshQueued then return end
    refreshQueued = true
    local function Update()
        refreshQueued = false
        if ns.UIRefresh then ns.UIRefresh() end
        if ns.RefreshTooltips then ns.RefreshTooltips() end
    end
    if C_Timer and C_Timer.After then C_Timer.After(0, Update) else Update() end
end

ns.Refresh = Refresh

function ns.SelectSpec(id)
    if not specByID[id] then return end
    ns.char.spec = id
    local available = ns.GetStages(id)
    if not ns.GetList(id, ns.char.stage, false) and available[1] then ns.char.stage = available[1].id end
    if not ns.HasRealistic(id) then ns.char.realistic = false end
    Refresh()
end

function ns.SelectStage(id)
    if not ns.GetList(ns.char.spec, id, false) then return end
    ns.char.stage = id
    if not ns.HasRealistic() then ns.char.realistic = false end
    Refresh()
end

function ns.SetRealistic(enabled)
    ns.char.realistic = enabled == true and ns.HasRealistic()
    Refresh()
end

function ns.GetSourceURL()
    return ns.Source.url .. ns.char.spec .. "/"
end

function ns.OrderedEntries(entries)
    for index, entry in ipairs(entries) do
        if entry.preferred then
            if index == 1 then return entries end
            local ordered = { entry }
            for i, other in ipairs(entries) do
                if i ~= index then ordered[#ordered + 1] = other end
            end
            return ordered
        end
    end
    return entries
end

local function Index()
    if itemIndex then return itemIndex end
    local index = {}
    for _, spec in ipairs(ns.Specs) do
        for _, stage in ipairs(ns.GetStages(spec.id, true)) do
            local list = ns.Lists[spec.id].stages[stage.id]
            local matches = {}
            for _, slot in ipairs(ns.Slots) do
                local entries = list.slots[slot.id]
                for rank, entry in ipairs(entries and ns.OrderedEntries(entries) or {}) do
                    local match = matches[entry.id]
                    if match then
                        match.rank = math.min(match.rank, rank)
                    else
                        match = { spec = spec, stage = stage.id, rank = rank }
                        matches[entry.id] = match
                        index[entry.id] = index[entry.id] or {}
                        index[entry.id][#index[entry.id] + 1] = match
                    end
                end
            end
        end
    end
    itemIndex = index
    return index
end

function ns.GetMatches(itemID)
    if Secret(itemID) or type(itemID) ~= "number" then return {} end
    local matches = Index()[itemID] or {}
    if ns.db.allSpecs then return matches end
    local result = {}
    for _, match in ipairs(matches) do
        if match.spec.id == ns.char.spec then result[#result + 1] = match end
    end
    return result
end

function ns.GetItemDisplay(itemID)
    local data = ns.Items[itemID] or {}
    local name, link, quality, icon, _
    if C_Item and C_Item.GetItemInfo then
        name, link, quality, _, _, _, _, _, _, icon = C_Item.GetItemInfo(itemID)
    end
    if Secret(name) then name = nil end
    if Secret(link) then link = nil end
    if Secret(quality) then quality = nil end
    if Secret(icon) then icon = nil end
    if not name and not requested[itemID] and C_Item and C_Item.RequestLoadItemDataByID then
        requested[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    quality = quality or qualityIDs[data.rarity] or 1
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality] or { r = 1, g = 1, b = 1 }
    return {
        name = name or data.name or ("#" .. itemID), link = link,
        icon = icon or ("Interface\\Icons\\" .. (data.icon or "INV_Misc_QuestionMark")),
        color = { r = color.r, g = color.g, b = color.b },
    }
end

function ns.GetItemState(itemID)
    return owned[itemID]
end

local function AddOwned(itemID, state)
    if not Secret(itemID) and type(itemID) == "number" then
        if state == "equipped" or not owned[itemID] then owned[itemID] = state end
    end
end

local function ScanOwned()
    owned = {}
    if C_Container then
        for bag = 0, NUM_BAG_SLOTS or 4 do
            for slot = 1, C_Container.GetContainerNumSlots(bag) do
                AddOwned(C_Container.GetContainerItemID(bag, slot), "bags")
            end
        end
    end
    for slot = 1, 19 do AddOwned(GetInventoryItemID("player", slot), "equipped") end
end

local function Initialize()
    if type(ForeverBiSTooltipDB) ~= "table" then ForeverBiSTooltipDB = {} end
    if type(ForeverBiSTooltipCharDB) ~= "table" then ForeverBiSTooltipCharDB = {} end
    ns.db, ns.char = ForeverBiSTooltipDB, ForeverBiSTooltipCharDB
    for key, value in pairs({
        tooltip = true, separateTooltip = true, allSpecs = false, ctrlOnly = false, minimap = true,
        shoppingAutoOpen = true, shoppingMissingOnly = false, shoppingCloseWithMain = true,
    }) do
        if type(ns.db[key]) ~= "boolean" then ns.db[key] = value end
    end
    local rankLimit = ns.db.tooltipMaxRank
    if rankLimit ~= 1 and rankLimit ~= 3 and rankLimit ~= 5 then ns.db.tooltipMaxRank = 0 end
    if not specByID[ns.char.spec] then
        local _, classID = UnitClass("player")
        for _, spec in ipairs(ns.Specs) do
            if spec.class == classID then ns.char.spec = spec.id; break end
        end
        ns.char.spec = ns.char.spec or ns.Specs[1].id
    end
    ns.char.stage = ns.char.stage or "pre-raid"
    if not ns.GetList(ns.char.spec, ns.char.stage, false) then ns.char.stage = "pre-raid" end
    ns.char.realistic = ns.char.realistic == true and ns.HasRealistic()
end

SLASH_FOREVERBISTOOLTIP1 = "/bistooltip"
SLASH_FOREVERBISTOOLTIP2 = "/fbt"
SlashCmdList.FOREVERBISTOOLTIP = function()
    if ns.db and ns.ToggleUI then ns.ToggleUI() end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:SetScript("OnEvent", function(_, event, value)
    if event == "ADDON_LOADED" then
        if value == addonName then Initialize() end
    elseif not ns.db then
        return
    elseif event == "PLAYER_LOGIN" then
        ScanOwned()
        ns.InitTooltip()
        ns.InitUI()
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if not Secret(value) and requested[value] == true then
            requested[value] = "done"
            Refresh()
        end
    else
        ScanOwned()
        Refresh()
    end
end)
