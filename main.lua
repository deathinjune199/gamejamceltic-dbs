local Inputs = require("inputs")
local Logical = require("logical")
local Map = require("map")
local Light = require("light")
local Inventory = require("inventory")
local TorchDisplay = require("torch_display")
local Clues = require("clues")
local WorldClues = require("world_clues")
local Items = require("items")
local Menu = require("menu")
local state = "menu"

local GAME_WIDTH = 320
local GAME_HEIGHT = 180
local WINDOW_SCALE = 4

local TORCH_MAX = 20

local HUD_HEIGHT = 16

local DIRECTIONS = {
    left = "left",
    right = "right",
    up = "up",
    down = "down",
}

local FACING_ANGLES = {
    left = 0,
    up = math.pi / 2,
    right = math.pi,
    down = -math.pi / 2,
}

local canvas
local playerImage
local diceImages = {}
local hornSound
local ambientSound

local AMBIENT_VOLUME = 0.4
local slashSound
local screamSound

local TRAP_DEATH_TEXT = "Après quelques mètres dans l'étroit couloir, vous vous arrêtez net. "
    .. "Votre respiration est courte, sifflante. Vous baissez les yeux pour mener l'enquête : "
    .. "une lance est plantée dans votre sternum.\n\n"
    .. "Étrange. Vous ne vous souveniez pas qu'elle était là.\n\n"
    .. "Votre dernier souvenir : un homme nu, accroupi à vos pieds, qui les grignote tranquillement "
    .. "pendant que vous sombrez dans les abysses…\n\n"
    .. "Game over."
local SCREAM_DELAY = 0.4
local screamTimer = 0
local deathText = nil

local INTRO_TEXT = "Ce matin, à l'aube, Drakah est parti chasser.\n\n"
    .. "Il n'est jamais revenu.\n\n"
    .. "Drakah, c'est le meilleur tailleur de lances du clan. Un peu fier, un peu têtu, "
    .. "mais on l'aime bien quand même. Ses traces mènent à la grotte de la colline, "
    .. "celle où personne ne va. Celle d'où, parfois, les gens ne reviennent pas.\n\n"
    .. "Le chef vous tend une torche et un peu de graisse. « Pas de quoi y passer la nuit », "
    .. "grogne-t-il. « Économise-la. »\n\n"
    .. "Et, détail inquiétant : la corne du clan a disparu, elle aussi. Sans elle, "
    .. "impossible d'appeler Drakah. Et s'il se cache, il ne sortira pour personne d'autre.\n\n"
    .. "Vous allumez la torche. Vous entrez."
local introActive = true
local endDelay = 0

local FOUND_LIGHT_THRESHOLD = 25
local WIN_DELAY = 2

local FOUND_TOO_LATE_TEXT = "Vous avez trouvé Drakah !\n\n"
    .. "Fou de joie, vous sautillez sur place et enchaînez le dernier pas de danse à la mode chez les Cro-Magnon.\n\n"
    .. "La fête est de courte durée. Votre torche crépite, faiblit… Il ne vous reste plus assez de graisse "
    .. "pour refaire le chemin en sens inverse.\n\n"
    .. "Vous voilà coincés tous les deux, dans le noir, au fond de la grotte.\n\n"
    .. "Espérons que les prochains secours seront plus malins.\n\n"
    .. "Fin."

local WIN_TEXT = "Vous avez trouvé Drakah !\n\n"
    .. "Il est sain et sauf, à un pouce près.\n\n"
    .. "Main dans la main (enfin, quatre doigts dans la main), vous quittez cette terrible grotte. "
    .. "Si petite, et pourtant remplie de babioles étonnamment riches en informations contextuelles.\n\n"
    .. "Fin."
local deathFonts = {}
local rollingImage
local rollingQuads = {}

local ROLL_DURATION = 0.7
local ROLL_FRAME_TIME = 0.08
local rollTimer = 0
local rollFrameTimer = 0
local rollFrame = 1
local mapX, mapY = 0, 0

local player = { x = Map.startX, y = Map.startY, angle = FACING_ANGLES.up, facing = "up" }

local DIRECTION_OFFSETS = {
    up = { 0, -1 },
    down = { 0, 1 },
    left = { -1, 0 },
    right = { 1, 0 },
}

local drakah = nil
local drakahImage
local torch = TORCH_MAX
local lastRoll = nil
local gameOver = false

local MESSAGE_DURATION = 2.5
local message = nil
local messageTimer = 0

local function getScreenTransform()
    local windowWidth, windowHeight = love.graphics.getDimensions()
    local scale = math.max(1, math.floor(math.min(windowWidth / GAME_WIDTH, windowHeight / GAME_HEIGHT)))
    local offsetX = math.floor((windowWidth - GAME_WIDTH * scale) / 2)
    local offsetY = math.floor((windowHeight - GAME_HEIGHT * scale) / 2)
    return scale, offsetX, offsetY
end

local function setTorch(value)
    torch = value
    Inventory.setLightLevel(torch / TORCH_MAX * 100)
    if torch <= 0 and not gameOver then
        gameOver = true
        Light.extinguish()
    end
end

local function roll()
    local result = Logical.logical({ Inputs.ROLL })
    if result == -1 then
        setTorch(0)
        return
    end
    lastRoll = result
    setTorch(torch - 1)
    rollTimer = ROLL_DURATION
    rollFrameTimer = 0
end

local function showMessage(text)
    message = text
    messageTimer = MESSAGE_DURATION
end

local function isInRect(rect, x, y)
    return rect and x >= rect[1] and x <= rect[3] and y >= rect[2] and y <= rect[4]
end

local function endGame(text, delay)
    gameOver = true
    deathText = text
    endDelay = delay
    Inventory.isOpen = false
end

local function isWalkable(x, y)
    local row = Map.data[y]
    return row ~= nil and row[x] ~= nil and row[x] ~= 0
end

local function spawnDrakah()
    local order = { player.facing, "up", "right", "left", "down" }
    for _, direction in ipairs(order) do
        local offset = DIRECTION_OFFSETS[direction]
        local x, y = player.x + offset[1], player.y + offset[2]
        if isWalkable(x, y) then
            drakah = { x = x, y = y, angle = FACING_ANGLES[direction] + math.pi }
            return
        end
    end
end

local function findDrakah()
    spawnDrakah()
    if Inventory.lightLevel <= FOUND_LIGHT_THRESHOLD then
        endGame(FOUND_TOO_LATE_TEXT, Light.fadeOutDuration)
        Light.extinguish()
    else
        endGame(WIN_TEXT, WIN_DELAY)
    end
end

local function useItem(item)
    if not item or not item.usable then
        return
    end
    if item.id == "goat_horn" then
        hornSound:stop()
        hornSound:play()
        if isInRect(Map.drakahRoom, player.x, player.y) then
            findDrakah()
        else
            showMessage("Vous soufflez dans la corne...")
        end
    elseif item.id == "grease" then
        if Inventory.lightLevel >= 100 then
            showMessage("La torche brule deja au maximum")
            return
        end
        setTorch(Logical.logical({ Inputs.USE, "graisse" }))
        Inventory.removeItem(item)
        showMessage("La flamme se ravive")
    end
end

local function pickupClue()
    local clue = WorldClues.at(player.x, player.y)
    if not clue then
        return
    end
    if Inventory.addItem(clue) then
        WorldClues.remove(player.x, player.y)
        showMessage((clue.stackable and "Vous ramassez : " or "Indice trouve : ") .. clue.name)
    else
        showMessage("Inventaire plein")
    end
end

local function trapDeath()
    endGame(TRAP_DEATH_TEXT, Light.fadeOutDuration)
    slashSound:play()
    screamTimer = SCREAM_DELAY
    Light.extinguish()
end

---@param direction string
local function move(direction)
    player.angle = FACING_ANGLES[direction]
    player.facing = direction
    local result = Logical.logical({ Inputs.MOVE, direction })
    if type(result) == "table" and result[1] then
        player.x, player.y = result[1], result[2]
        setTorch(result[3])
        pickupClue()
        if isInRect(Map.trapRoom, player.x, player.y) then
            trapDeath()
        end
    end
end

function love.load()
    Menu.load()
    Menu.onPlay = function()
        state = "game"
    end

    love.graphics.setDefaultFilter("nearest", "nearest")
    love.window.setTitle("Grotte")
    love.window.setMode(GAME_WIDTH * WINDOW_SCALE, GAME_HEIGHT * WINDOW_SCALE, { resizable = true })
    love.window.setFullscreen(true, "desktop")
    canvas = love.graphics.newCanvas(GAME_WIDTH, GAME_HEIGHT)
    math.randomseed(os.time())

    Map.load()
    playerImage = love.graphics.newImage("assets/player.png")
    drakahImage = love.graphics.newImage("assets/drakah.png")
    for i = 1, 6 do
        diceImages[i] = love.graphics.newImage("assets/" .. i .. ".png")
    end
    rollingImage = love.graphics.newImage("assets/rolling_dice.png")
    hornSound = love.audio.newSource("assets/horn.mp3", "static")
    slashSound = love.audio.newSource("assets/slash.mp3", "static")
    screamSound = love.audio.newSource("assets/scream.mp3", "static")
    ambientSound = love.audio.newSource("assets/dripping_water.mp3", "stream")
    ambientSound:setLooping(true)
    ambientSound:setVolume(AMBIENT_VOLUME)
    ambientSound:play()
    local rollWidth, rollHeight = rollingImage:getDimensions()
    for i = 0, math.floor(rollWidth / rollHeight) - 1 do
        rollingQuads[#rollingQuads + 1] = love.graphics.newQuad(i * rollHeight, 0, rollHeight, rollHeight, rollWidth, rollHeight)
    end
    Light.load()
    local worldObjects = {}
    for _, list in ipairs({ Clues, Items }) do
        for _, object in ipairs(list) do
            table.insert(worldObjects, object)
        end
    end
    WorldClues.load(worldObjects, Map.cluePositions)

    Logical.init(player.x, player.y, Map.data)
    Inventory.load()
    setTorch(TORCH_MAX)
end

function love.update(dt)
    if state == "menu" then
        Menu.update(dt)
        return
    end

    if endDelay > 0 then
        endDelay = endDelay - dt
    end
    if screamTimer > 0 then
        screamTimer = screamTimer - dt
        if screamTimer <= 0 then
            screamSound:play()
        end
    end
    if rollTimer > 0 then
        rollTimer = rollTimer - dt
        rollFrameTimer = rollFrameTimer - dt
        if rollFrameTimer <= 0 then
            rollFrameTimer = ROLL_FRAME_TIME
            rollFrame = rollFrame % #rollingQuads + 1
        end
    end
    Inventory.update(dt)
    Light.update(dt)
    if messageTimer > 0 then
        messageTimer = messageTimer - dt
        if messageTimer <= 0 then
            message = nil
        end
    end
end

function love.keypressed(key)
    if state == "menu" then
        Menu.keypressed(key)
        return
    end

    if key == "escape" then
        love.event.quit()
        return
    end

    if key == "f11" then
        love.window.setFullscreen(not love.window.getFullscreen(), "desktop")
        return
    end

    if introActive then
        if key == "space" then
            introActive = false
        end
        return
    end

    if key == "i" or key == "tab" then
        Inventory.openCloseInventory("inv")
        return
    end

    if key == "e" and Inventory.isOpen and not gameOver then
        useItem(Inventory.getSelected())
        return
    end

    local clue = Clues[tonumber(key)]
    if clue then
        Inventory.addItem(clue)
        return
    end

    if gameOver or Inventory.isOpen or rollTimer > 0 then
        return
    end

    if key == "space" or key == "r" then
        roll()
    elseif DIRECTIONS[key] then
        move(DIRECTIONS[key])
    end
end

function love.mousepressed(x, y, button)
    if state == "menu" then
        Menu.mousepressed(x, y, button)
        return
    end

    if button ~= 1 then
        return
    end
    local scale, offsetX, offsetY = getScreenTransform()
    Inventory.mousepressed((x - offsetX) / scale, (y - offsetY) / scale)
end

---@param screenSize number
---@param mapSize number
---@param target number position du joueur en pixels sur cet axe
---@param margin number marge à garder libre aux bords (pour ne pas passer sous l'interface)
local function cameraAxis(screenSize, mapSize, target, margin)
    if mapSize + margin * 2 <= screenSize then
        return math.floor((screenSize - mapSize) / 2)
    end
    local offset = screenSize / 2 - target
    return math.floor(math.max(screenSize - mapSize - margin, math.min(margin, offset)))
end

local function updateCamera()
    local mapWidth, mapHeight = Map.getPixelSize()
    local size = Map.tileSize
    mapX = cameraAxis(GAME_WIDTH, mapWidth, (player.x - 0.5) * size, 0)
    mapY = cameraAxis(GAME_HEIGHT, mapHeight, (player.y - 0.5) * size, HUD_HEIGHT)
end

local function drawDrakah()
    if not drakah then
        return
    end
    local sx, sy = Map.tileToScreen(drakah.x, drakah.y, mapX, mapY)
    local size = Map.tileSize
    local width, height = drakahImage:getDimensions()
    love.graphics.draw(drakahImage, sx + size / 2, sy + size / 2, drakah.angle,
        size / width, size / height, width / 2, height / 2)
end

local function drawPlayer()
    local sx, sy = Map.tileToScreen(player.x, player.y, mapX, mapY)
    local size = Map.tileSize
    local width, height = playerImage:getDimensions()
    love.graphics.draw(playerImage, sx + size / 2, sy + size / 2, player.angle,
        size / width, size / height, width / 2, height / 2)
end

local function drawHud()
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, GAME_WIDTH, HUD_HEIGHT)
    love.graphics.rectangle("fill", 0, GAME_HEIGHT - HUD_HEIGHT, GAME_WIDTH, HUD_HEIGHT)
    love.graphics.setColor(1, 1, 1, 1)

    TorchDisplay.draw(2, 0, Inventory.lightLevel)
    love.graphics.print(math.floor(Inventory.lightLevel + 0.5) .. "%", 20, 2)

    local rolling = rollTimer > 0
    local movesText = "Déplacements : " .. (rolling and "?" or Logical.getRoll())
    local movesX = GAME_WIDTH - 4 - love.graphics.getFont():getWidth(movesText)
    love.graphics.print(movesText, movesX, 2)
    if rolling then
        local x, y = movesX - 22 + love.math.random(-1, 1), love.math.random(-1, 1)
        love.graphics.draw(rollingImage, rollingQuads[rollFrame], x, y, 0, HUD_HEIGHT / rollingImage:getHeight())
    elseif lastRoll and diceImages[lastRoll] then
        local dieImage = diceImages[lastRoll]
        love.graphics.draw(dieImage, movesX - 22, 0, 0, HUD_HEIGHT / dieImage:getWidth(), HUD_HEIGHT / dieImage:getHeight())
    end
    if message then
        love.graphics.setColor(1, 0.85, 0.5, 1)
        love.graphics.print(message, 4, GAME_HEIGHT - 16)
        love.graphics.setColor(1, 1, 1, 1)
    else
        love.graphics.print("Espace: lancer   Fleches: bouger   I: inventaire", 4, GAME_HEIGHT - 16)
    end
end

local function getDeathFont(size)
    if not deathFonts[size] then
        deathFonts[size] = love.graphics.newFont(size)
    end
    return deathFonts[size]
end

local function drawStoryText(text, scale, footer)
    local windowWidth, windowHeight = love.graphics.getDimensions()
    local textWidth = math.floor(math.min(windowWidth * 0.8, GAME_WIDTH * scale * 0.85))
    local size = math.max(10, math.floor(6 * scale))
    local font, lines
    local footerLines = footer and 2 or 0
    repeat
        font = getDeathFont(size)
        _, lines = font:getWrap(text, textWidth)
        size = size - 1
    until (#lines + footerLines) * font:getHeight() <= windowHeight * 0.85 or size < 10

    local textHeight = (#lines + footerLines) * font:getHeight()
    local textX = math.floor((windowWidth - textWidth) / 2)
    local textY = math.floor((windowHeight - textHeight) / 2)
    local previousFont = love.graphics.getFont()
    love.graphics.setFont(font)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, windowWidth, windowHeight)
    love.graphics.setColor(0.85, 0.8, 0.7, 1)
    love.graphics.printf(text, textX, textY, textWidth, "left")
    if footer then
        love.graphics.setColor(1, 0.85, 0.5, 1)
        love.graphics.printf(footer, textX, textY + (#lines + 1) * font:getHeight(), textWidth, "center")
    end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setFont(previousFont)
end

function love.draw()
    if state == "menu" then
        Menu.draw()
        return
    end

    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 1)

    updateCamera()
    Map.draw(mapX, mapY)
    WorldClues.draw(mapX, mapY, Map.tileSize)
    drawDrakah()
    drawPlayer()

    local px, py = Map.tileToScreen(player.x, player.y, mapX, mapY)
    Light.draw(px + Map.tileSize / 2, py + Map.tileSize / 2, Map.tileSize, GAME_WIDTH, GAME_HEIGHT)

    drawHud()

    if Inventory.isOpen then
        love.graphics.setColor(0, 0, 0, 0.75)
        love.graphics.rectangle("fill", 0, 0, GAME_WIDTH, GAME_HEIGHT)
        love.graphics.setColor(1, 1, 1, 1)
        Inventory.draw()
    end

    if gameOver and Light.isOut() and not deathText then
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.rectangle("fill", 0, 0, GAME_WIDTH, GAME_HEIGHT)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf("La torche s'est eteinte, vous vous êtes perdus...", 0, GAME_HEIGHT / 2 - 6, GAME_WIDTH, "center")
    end

    love.graphics.setCanvas()

    local scale, offsetX, offsetY = getScreenTransform()

    love.graphics.clear(0, 0, 0, 1)
    love.graphics.draw(canvas, offsetX, offsetY, 0, scale, scale)

    if introActive then
        drawStoryText(INTRO_TEXT, scale, "Appuyez sur Espace pour commencer")
    elseif deathText and endDelay <= 0 then
        drawStoryText(deathText, scale)
    end
end
