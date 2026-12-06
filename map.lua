local Map = {
    tileSize = 16,
    startX = 12,
    startY = 19,
    targetX = 12,
    targetY = 2,
    drakahRoom = { 3, 2, 13, 3 },
    trapRoom = { 17, 2, 21, 4 },
    cluePositions = {
        marked_stone = { 13, 7 },
        drakah_spear = { 10, 9 },
        bloody_knife = { 11, 9 },
        blood_stain = { 6, 8 },
        severed_finger = { 12, 16 },
        bloody_handprint = { 2, 5 },
        torn_necklace = { 20, 13 },
        claw_marks = { 19, 7 },
        bear_tracks = { 3, 17 },
        goat_horn = { 21, 18 },
        grease = { { 20, 18 }, { 2, 16 }, { 17, 7 } },
    },
    data = {
        { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
        { 0, 0, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 0, 0, 0, 2, 2, 2, 2, 2, 0, 0, 0 },
        { 0, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 0, 0, 0, 2, 2, 2, 2, 2, 0, 0, 0 },
        { 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 2, 2, 2, 0, 0, 0 },
        { 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0 },
        { 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 2, 2, 2, 2, 2, 2, 0, 0, 0 },
        { 0, 1, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 2, 0, 0, 2, 2, 2, 2, 2, 2, 0, 0, 0 },
        { 0, 2, 2, 2, 1, 1, 1, 2, 2, 2, 2, 2, 2, 1, 1, 2, 2, 2, 2, 2, 2, 0, 0, 0 },
        { 0, 2, 2, 2, 0, 0, 0, 2, 2, 2, 2, 2, 2, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0 },
        { 0, 2, 2, 2, 0, 0, 0, 2, 2, 2, 2, 2, 2, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0 },
        { 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0 },
        { 0, 0, 0, 0, 2, 2, 2, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 0, 0 },
        { 0, 0, 0, 0, 2, 2, 2, 0, 0, 0, 0, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 0, 0 },
        { 0, 0, 0, 0, 2, 2, 2, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 0, 0 },
        { 0, 0, 1, 1, 1, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0 },
        { 0, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0 },
        { 0, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 0 },
        { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 2, 2, 2, 2, 2, 0 },
        { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
    },
}

local tileImage

function Map.load()
    if love.filesystem.getInfo("assets/case.png") then
        tileImage = love.graphics.newImage("assets/case.png")
        tileImage:setFilter("nearest", "nearest")
    end
end

---@return number, number taille de la carte en pixels
function Map.getPixelSize()
    local rows = #Map.data
    local cols = rows > 0 and #Map.data[1] or 0
    return cols * Map.tileSize, rows * Map.tileSize
end

---@return number, number
function Map.tileToScreen(x, y, originX, originY)
    return originX + (x - 1) * Map.tileSize, originY + (y - 1) * Map.tileSize
end

---@param originX number
---@param originY number
function Map.draw(originX, originY)
    local size = Map.tileSize
    for y, row in ipairs(Map.data) do
        for x, value in ipairs(row) do
            if value ~= 0 then
                local sx, sy = Map.tileToScreen(x, y, originX, originY)
                if value == 2 then
                    love.graphics.setColor(1, 0.8, 0.55, 1)
                else
                    love.graphics.setColor(1, 1, 1, 1)
                end
                if tileImage then
                    love.graphics.draw(tileImage, sx, sy, 0, size / tileImage:getWidth(), size / tileImage:getHeight())
                else
                    love.graphics.rectangle("fill", sx, sy, size, size)
                end
            end
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return Map
