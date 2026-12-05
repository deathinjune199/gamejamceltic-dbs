local Map = {
    tileSize = 16,
    startX = 12,
    startY = 19,
    targetX = 12,
    targetY = 2,
    cluePositions = {
        drakah_spear = { 10, 8 },
        claw_marks = { 6, 13 },
        bloody_knife = { 3, 9 },
        blood_stain = { 18, 7 },
        marked_stone = { 20, 13 },
        torn_necklace = { 21, 17 },
        severed_finger = { 17, 3 },
        bear_tracks = { 2, 16 },
        bloody_handprint = { 12, 9 },
        goat_horn = { 5, 12 },
    },
    data = {
        { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
        { 0, 0, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
        { 0, 1, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 0, 0, 0, 2, 2, 0, 0, 0, 0, 0, 0 },
        { 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 2, 2, 0, 0, 0, 0, 0, 0 },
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
