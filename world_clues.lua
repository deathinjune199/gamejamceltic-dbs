local WorldClues = {}

local placed = {}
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

---@param clues Object[] liste des indices (clues.lua)
---@param positions table<string, number[]> id -> {colonne, ligne} (map.lua)
function WorldClues.load(clues, positions)
    placed = {}
    for _, clue in ipairs(clues) do
        local pos = positions[clue.id]
        if pos then
            local list = type(pos[1]) == "table" and pos or { pos }
            for _, p in ipairs(list) do
                table.insert(placed, { clue = clue, x = p[1], y = p[2] })
            end
            getImage(clue.image)
        end
    end
end

---@return Object|nil, number|nil
function WorldClues.at(x, y)
    for i, entry in ipairs(placed) do
        if entry.x == x and entry.y == y then
            return entry.clue, i
        end
    end
    return nil, nil
end

function WorldClues.remove(x, y)
    local _, index = WorldClues.at(x, y)
    if index then
        table.remove(placed, index)
    end
end

---@param originX number coin haut-gauche de la carte à l'écran
---@param originY number
---@param tileSize number
function WorldClues.draw(originX, originY, tileSize)
    for _, entry in ipairs(placed) do
        local sx = originX + (entry.x - 1) * tileSize
        local sy = originY + (entry.y - 1) * tileSize
        local image = getImage(entry.clue.image)
        if image then
            love.graphics.draw(image, sx, sy, 0, tileSize / image:getWidth(), tileSize / image:getHeight())
        else
            love.graphics.setColor(1, 1, 0, 1)
            love.graphics.rectangle("fill", sx + 4, sy + 4, tileSize - 8, tileSize - 8)
            love.graphics.setColor(1, 1, 1, 1)
        end
    end
end

return WorldClues
