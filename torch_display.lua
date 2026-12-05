---@enum TorchState
local TorchState = {
    LIT = "lit",
    FLICKERING = "flickering",
    OUT = "out",
}

local PATHS = {
    [TorchState.LIT] = "assets/torch_aflame.png",
    [TorchState.FLICKERING] = "assets/torche_vacillante.png",
    [TorchState.OUT] = "assets/torche_eteinte.png",
}

local LIT_DELAY = 0.15
local FLICKER_MIN_DELAY = 0.05
local FLICKER_MAX_DELAY = 0.30

local TorchDisplay = {
    State = TorchState,
}

local sheets = {}
local frame = 1
local timer = 0
local delay = LIT_DELAY
local alpha = 1

---@param path string
local function loadSheet(path)
    if not love.filesystem.getInfo(path) then
        return nil
    end
    local image = love.graphics.newImage(path)
    image:setFilter("nearest", "nearest")
    local width, height = image:getDimensions()
    local quads = {}
    for i = 0, math.max(1, math.floor(width / height)) - 1 do
        quads[#quads + 1] = love.graphics.newQuad(i * height, 0, height, height, width, height)
    end
    return { image = image, quads = quads, size = height }
end

---@param level number
---@return TorchState
function TorchDisplay.getState(level)
    if level <= 0 then
        return TorchState.OUT
    elseif level <= 50 then
        return TorchState.FLICKERING
    end
    return TorchState.LIT
end

function TorchDisplay.load()
    for state, path in pairs(PATHS) do
        sheets[state] = loadSheet(path)
    end
end

---@param dt number
---@param level number
function TorchDisplay.update(dt, level)
    local state = TorchDisplay.getState(level)
    timer = timer + dt
    if timer < delay then
        return
    end
    timer = 0
    frame = frame + 1
    if state == TorchState.FLICKERING then
        delay = FLICKER_MIN_DELAY + math.random() * (FLICKER_MAX_DELAY - FLICKER_MIN_DELAY)
        local sheet = sheets[TorchState.FLICKERING]
        alpha = (sheet and #sheet.quads > 1) and 1 or (0.5 + math.random() * 0.5)
    else
        delay = LIT_DELAY
        alpha = 1
    end
end

---@param x number
---@param y number
---@param level number
---@param scale? number
function TorchDisplay.draw(x, y, level, scale)
    scale = scale or 1
    local state = TorchDisplay.getState(level)
    local sheet = sheets[state]

    if not sheet and state == TorchState.FLICKERING then
        sheet = sheets[TorchState.LIT]
    end

    if not sheet then
        love.graphics.setColor(0.3, 0.3, 0.3, 1)
        love.graphics.rectangle("fill", x, y, 16 * scale, 16 * scale)
        love.graphics.setColor(1, 1, 1, 1)
        return
    end

    local quad = sheet.quads[(frame - 1) % #sheet.quads + 1]
    love.graphics.setColor(1, 1, 1, alpha)
    love.graphics.draw(sheet.image, quad, x, y, 0, scale, scale)
    love.graphics.setColor(1, 1, 1, 1)
end

---@return number taille
function TorchDisplay.getSize()
    local sheet = sheets[TorchState.LIT]
    return sheet and sheet.size or 16
end

return TorchDisplay
