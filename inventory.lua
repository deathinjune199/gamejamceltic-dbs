local TorchDisplay = require("torch_display")

---@enum ObjectsType
local ObjectsType = {
    NOTE = "note",
    OBJECT = "object",
    PAINTING = "painting",
    TRACE = "trace",
}

---@class Object
---@field id string
---@field type ObjectsType
---@field name string
---@field description string
---@field image string

local FALLBACK_COLORS = {
    [ObjectsType.NOTE] = { 0.8, 0.3, 0.3 },
    [ObjectsType.OBJECT] = { 0.3, 0.7, 0.3 },
    [ObjectsType.PAINTING] = { 0.3, 0.5, 0.9 },
    [ObjectsType.TRACE] = { 0.8, 0.6, 0.2 },
}

local Inventory = {
    ObjectsType = ObjectsType,
    items = {},
    counts = {},
    isOpen = false,
    selected = nil,
    lightLevel = 100,

    x = 16,
    y = 16,
    cols = 6,
    rows = 2,
    slotSize = 24,
    slotGap = 2,
    itemSize = 16,

    torchMargin = 8,

    panelMargin = 8,
    panelWidth = 288,
    panelPadding = 4,
}

local images = {}

---@param path string
local function getImage(path)
    if images[path] == nil then
        if path and love.filesystem.getInfo(path) then
            local image = love.graphics.newImage(path)
            image:setFilter("nearest", "nearest")
            images[path] = image
        else
            images[path] = false
        end
    end
    return images[path] or nil
end

local function gridWidth()
    return Inventory.cols * Inventory.slotSize + (Inventory.cols - 1) * Inventory.slotGap
end

local function gridHeight()
    return Inventory.rows * Inventory.slotSize + (Inventory.rows - 1) * Inventory.slotGap
end

---@param index number
---@return number, number position du coin haut-gauche de la case
local function slotPosition(index)
    local col = (index - 1) % Inventory.cols
    local row = math.floor((index - 1) / Inventory.cols)
    return Inventory.x + col * (Inventory.slotSize + Inventory.slotGap),
        Inventory.y + row * (Inventory.slotSize + Inventory.slotGap)
end

---@return number
function Inventory.capacity()
    return Inventory.cols * Inventory.rows
end

function Inventory.load()
    TorchDisplay.load()
end

---@param dt number
function Inventory.update(dt)
    TorchDisplay.update(dt, Inventory.lightLevel)
end

---@param level number entre 0 et 100
function Inventory.setLightLevel(level)
    Inventory.lightLevel = math.max(0, math.min(100, level))
end

---@param item Object
---@return boolean
function Inventory.hasItem(item)
    for _, v in ipairs(Inventory.items) do
        if v == item then
            return true
        end
    end
    return false
end

---@param item Object
---@return boolean
function Inventory.addItem(item)
    if Inventory.hasItem(item) then
        if item.stackable then
            Inventory.counts[item.id] = (Inventory.counts[item.id] or 1) + 1
        end
        return true
    end
    if #Inventory.items >= Inventory.capacity() then
        return false
    end
    table.insert(Inventory.items, item)
    Inventory.counts[item.id] = 1
    return true
end

---@param item Object
---@return integer
function Inventory.count(item)
    return Inventory.counts[item.id] or 0
end

---@param item Object
function Inventory.removeItem(item)
    if item.stackable and Inventory.count(item) > 1 then
        Inventory.counts[item.id] = Inventory.counts[item.id] - 1
        return
    end
    Inventory.counts[item.id] = nil
    for i, v in ipairs(Inventory.items) do
        if v == item then
            table.remove(Inventory.items, i)
            if Inventory.selected == i then
                Inventory.selected = nil
            elseif Inventory.selected and Inventory.selected > i then
                Inventory.selected = Inventory.selected - 1
            end
            break
        end
    end
end

---@param x number
---@param y number
function Inventory.mousepressed(x, y)
    if not Inventory.isOpen then
        return
    end
    for i = 1, #Inventory.items do
        local sx, sy = slotPosition(i)
        if x >= sx and x < sx + Inventory.slotSize and y >= sy and y < sy + Inventory.slotSize then
            Inventory.selected = (Inventory.selected ~= i) and i or nil
            return
        end
    end
    Inventory.selected = nil
end

---@param item Object
---@param x number
---@param y number
local function drawItem(item, x, y)
    local image = getImage(item.image)
    if image then
        local scale = Inventory.itemSize / image:getHeight()
        love.graphics.draw(image, x, y, 0, scale, scale)
    else
        local color = FALLBACK_COLORS[item.type] or { 1, 1, 1 }
        love.graphics.setColor(color[1], color[2], color[3], 1)
        love.graphics.rectangle("fill", x, y, Inventory.itemSize, Inventory.itemSize)
        love.graphics.setColor(1, 1, 1, 1)
    end
end

local function drawPanel(item)
    local font = love.graphics.getFont()
    local padding = Inventory.panelPadding
    local textWidth = Inventory.panelWidth - padding * 2
    local _, lines = font:getWrap(item.description, textWidth)
    local extraLines = item.usable and 1 or 0
    local height = padding * 3 + font:getHeight() * (1 + #lines + extraLines)
    local px = Inventory.x
    local py = Inventory.y + gridHeight() + Inventory.panelMargin

    love.graphics.setColor(0.1, 0.08, 0.06, 1)
    love.graphics.rectangle("fill", px, py, Inventory.panelWidth, height)
    love.graphics.setColor(0.6, 0.5, 0.35, 1)
    love.graphics.rectangle("line", px, py, Inventory.panelWidth, height)

    love.graphics.setColor(1, 0.85, 0.5, 1)
    love.graphics.print(item.name, px + padding, py + padding)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf(item.description, px + padding, py + padding * 2 + font:getHeight(), textWidth)
    if item.usable then
        love.graphics.setColor(1, 0.85, 0.5, 1)
        love.graphics.print("E : utiliser", px + padding, py + padding * 2 + font:getHeight() * (1 + #lines))
        love.graphics.setColor(1, 1, 1, 1)
    end
end

---@return Object|nil
function Inventory.getSelected()
    return Inventory.selected and Inventory.items[Inventory.selected] or nil
end

function Inventory.draw()
    if not Inventory.isOpen then
        return
    end

    for i = 1, Inventory.capacity() do
        local sx, sy = slotPosition(i)
        love.graphics.setColor(0.15, 0.12, 0.1, 1)
        love.graphics.rectangle("fill", sx, sy, Inventory.slotSize, Inventory.slotSize)
        if i == Inventory.selected then
            love.graphics.setColor(1, 0.85, 0.5, 1)
        else
            love.graphics.setColor(0.45, 0.38, 0.3, 1)
        end
        love.graphics.rectangle("line", sx + 0.5, sy + 0.5, Inventory.slotSize - 1, Inventory.slotSize - 1)
        love.graphics.setColor(1, 1, 1, 1)

        local item = Inventory.items[i]
        if item then
            local offset = (Inventory.slotSize - Inventory.itemSize) / 2
            drawItem(item, sx + offset, sy + offset)
            local count = Inventory.count(item)
            if count > 1 then
                love.graphics.print(count, sx + Inventory.slotSize - 8, sy + Inventory.slotSize - 13)
            end
        end
    end

    local torchX = Inventory.x + gridWidth() + Inventory.torchMargin
    local torchY = Inventory.y + (gridHeight() - TorchDisplay.getSize()) / 2
    TorchDisplay.draw(torchX, torchY, Inventory.lightLevel)

    local selectedItem = Inventory.selected and Inventory.items[Inventory.selected]
    if selectedItem then
        drawPanel(selectedItem)
    end
end

---@param inputAction string
function Inventory.openCloseInventory(inputAction)
    if inputAction == "inv" then
        Inventory.isOpen = not Inventory.isOpen
        Inventory.selected = nil
    end
end

return Inventory
