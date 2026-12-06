local Menu = {}

local options = {"Jouer", "Comment jouer", "Credits", "Quitter"}
local selected = 1
local titleFont
local optionFont
local optionSpacing = 50
local background
local marginLeft = 250
local blurShader
local logo
local logoMarginX = 80
local logoMarginY = 30
local screen = "main"
local creditsFont
local creditsText = [[
Tous les assets du jeu ont été faits main par l'équipe.

Le fond d'écran du menu vient d'Unsplash (unsplash.com), un site d'images libres de droit.
Les musiques et sound effects viennent de PixaBay (pixabay.com), un site de musiques et de sons libres de droit.
Utilisation de la font Cabin Sketch (Google Fronts) et celle par défaut de LÖVE.

Créateurs du jeu :
- Marion Mousset
- Gabriel Pironin
- Noa Drécourt
- Alice Duvillier
]]
local hoveredOption
local torchImage
local torchFrames = {}
local torchFrame = 1
local torchTimer = 0
local torchFrameDuration = 0.12
local controlsText = [[
But : retrouver Drakah dans la grotte avant que votre torche ne s'éteigne.

Espace ou R : lancer le dé (donne le nombre de déplacements)
Flèches : se déplacer
I ou Tab : ouvrir / fermer l'inventaire
Clic gauche : sélectionner un objet dans l'inventaire
E : utiliser l'objet sélectionné
F11 : plein écran / fenêtré
Échap : quitter le jeu

Chaque lancer de dé use un peu la torche. La graisse permet de la raviver.
]]
local lastMouseX
local lastMouseY
local studioImage
local transitionTime = 0
local fadeDuration = 0.6
local studioDuration = 2.5
local gameStarted = false

function Menu.load()
    titleFont = love.graphics.newFont("Cabin_Sketch/cs.ttf", 80)
    optionFont = love.graphics.newFont("Cabin_Sketch/cs.ttf", 48)
    creditsFont = love.graphics.newFont(24)
    background = love.graphics.newImage("cave.jpg")
    logo = love.graphics.newImage("dbswithnobackground.png")

    blurShader = love.graphics.newShader([[
        extern vec2 imageSize;
        extern float blurSize;

        vec4 effect(vec4 color, Image tex, vec2 uv, vec2 screenPos)
        {
            float strength = smoothstep(0.5, 1.0, uv.y);
            vec2 stepSize = strength * blurSize / imageSize;
            vec4 sum = vec4(0.0);
            for (int x = -4; x <= 4; x++) {
                for (int y = -4; y <= 4; y++) {
                    sum += Texel(tex, uv + vec2(x, y) * stepSize);
                }
            }
            return sum / 81.0 * color;
        }
    ]])
    blurShader:send("imageSize", {background:getWidth(), background:getHeight()})
    blurShader:send("blurSize", 3)

    torchImage = love.graphics.newImage("assets/torch_aflame.png")
    torchImage:setFilter("nearest", "nearest")
    local frameSize = torchImage:getHeight()
    for i = 0, torchImage:getWidth() / frameSize - 1 do
        torchFrames[i + 1] = love.graphics.newQuad(i * frameSize, 0, frameSize, frameSize, torchImage:getDimensions())
    end
    studioImage = love.graphics.newImage("studiobackground.png")
    studioImage:setFilter("nearest", "nearest")
end

local function getOptionBox(i)
    local w = optionFont:getWidth(options[i])
    local h = optionFont:getHeight()
    local x = marginLeft
    local y = love.graphics.getHeight() * 0.45 + (i - 1) * optionSpacing
    return x, y, w, h
end

local function getHoveredOption(mx, my)
    for i = 1, #options do
        local x, y, w, h = getOptionBox(i)
        if mx >= x and mx <= x + w and my >= y and my <= y + h then
            return i
        end
    end
    return nil
end

function Menu.update(dt)
    if screen == "transition" then
        transitionTime = transitionTime + dt
        if transitionTime >= fadeDuration * 3 + studioDuration then
            screen = "main"
            gameStarted = true
            Menu.onPlay()
        end
        return
    end

    if screen ~= "main" then
        return
    end

    local mouseX, mouseY = love.mouse.getPosition()
    if mouseX ~= lastMouseX or mouseY ~= lastMouseY then
        lastMouseX = mouseX
        lastMouseY = mouseY
        local hovered = getHoveredOption(mouseX, mouseY)
        if hovered then
            selected = hovered
        end
    end

    torchTimer = torchTimer + dt
    if torchTimer >= torchFrameDuration then
        torchTimer = torchTimer - torchFrameDuration
        torchFrame = torchFrame % #torchFrames + 1
    end
end

local function drawMainMenu(width, height)
    love.graphics.setFont(titleFont)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Sauver Drakah", 150, height * 0.25)

    love.graphics.setFont(optionFont)
    for i, text in ipairs(options) do
        if i == selected then
            love.graphics.setColor(1, 0.8, 0)
        else
            love.graphics.setColor(1, 1, 1)
        end
        local x, y, w, h = getOptionBox(i)
        love.graphics.print(text, x, y)

        if i == selected then
            local torchScale = h / torchImage:getHeight()
            love.graphics.setColor(1, 1, 1)
            love.graphics.draw(torchImage, torchFrames[torchFrame], x + w + 20, y, 0, torchScale, torchScale)
        end
    end
end

local function drawCredits(width, height)
    love.graphics.setFont(titleFont)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Credits", marginLeft, height * 0.2)

    love.graphics.setFont(creditsFont)
    love.graphics.printf(creditsText, marginLeft, height * 0.35, width - marginLeft * 2, "left")

    love.graphics.setColor(0.7, 0.7, 0.7)
end

local function drawControls(width, height)
    love.graphics.setFont(titleFont)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Comment jouer", marginLeft, height * 0.2)

    love.graphics.setFont(creditsFont)
    love.graphics.printf(controlsText, marginLeft, height * 0.35, width - marginLeft * 2, "left")
end

local function getTransitionDarkness()
    local t = transitionTime
    if t < fadeDuration then
        return t / fadeDuration
    end
    t = t - fadeDuration
    if t < fadeDuration then
        return 1 - t / fadeDuration
    end
    t = t - fadeDuration
    if t < studioDuration then
        return 0
    end
    t = t - studioDuration
    return math.min(t / fadeDuration, 1)
end

local function drawStudio(width, height)
    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", 0, 0, width, height)

    local studioScale = math.min(width / studioImage:getWidth(), height / studioImage:getHeight())
    local x = (width - studioImage:getWidth() * studioScale) / 2
    local y = (height - studioImage:getHeight() * studioScale) / 2
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(studioImage, x, y, 0, studioScale, studioScale)
end

local function drawMenuScene(width, height)
    local scale = math.max(width / background:getWidth(), height / background:getHeight())
    local bgX = (width - background:getWidth() * scale) / 2
    local bgY = (height - background:getHeight() * scale) / 2
    love.graphics.setColor(1, 1, 1)
    love.graphics.setShader(blurShader)
    love.graphics.draw(background, bgX, bgY, 0, scale, scale)
    love.graphics.setShader()

    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", 0, 0, width, height)

    if screen == "credits" then
        drawCredits(width, height)
    elseif screen == "controls" then
        drawControls(width, height)
    else
        drawMainMenu(width, height)
    end

    local logoSize = height * 0.14
    local logoScale = logoSize / logo:getWidth()
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(logo, width - logoSize - logoMarginX, height - logoSize - logoMarginY, 0, logoScale, logoScale)
end

function Menu.draw()
    local previousFont = love.graphics.getFont()
    local width = love.graphics.getWidth()
    local height = love.graphics.getHeight()

    if screen == "transition" and transitionTime >= fadeDuration then
        drawStudio(width, height)
    else
        drawMenuScene(width, height)
    end

    if screen == "transition" then
        love.graphics.setColor(0, 0, 0, getTransitionDarkness())
        love.graphics.rectangle("fill", 0, 0, width, height)
    end

    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(previousFont)
end

local function activateOption(i)
    if options[i] == "Jouer" then
        if gameStarted then
            Menu.onPlay()
        else
            screen = "transition"
            transitionTime = 0
        end
    elseif options[i] == "Comment jouer" then
        screen = "controls"
    elseif options[i] == "Credits" then
        screen = "credits"
    elseif options[i] == "Quitter" then
        love.event.quit()
    end
end

function Menu.keypressed(key)
    if screen == "transition" then
        return
    end
    if key == "escape" then
        if screen ~= "main" then
            screen = "main"
        else
            love.event.quit()
        end
        return
    end

    if screen ~= "main" then
        return
    end

    if key == "up" then
        selected = (selected - 2) % #options + 1
    elseif key == "down" then
        selected = selected % #options + 1
    elseif key == "return" or key == "space" then
        activateOption(selected)
    end
end

function Menu.mousepressed(x, y, button)
    if button ~= 1 then
        return
    end

    if screen ~= "main" then
        screen = "main"
        return
    end

    activateOption(getHoveredOption(x, y))
end

return Menu