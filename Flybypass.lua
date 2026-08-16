-- Script para Delta Executor (Móvil/PC) - ULTRALIGERO CON FÍSICA OPTIMIZADA
-- CON SALTO INFINITO CONTINUO AL MANTENER PRESIONADO Y ANIMACIÓN DE CAMINAR

local player = game:GetService("Players").LocalPlayer
local runService = game:GetService("RunService")
local userInput = game:GetService("UserInputService")

local active = false
local bodyVelocity = nil
local bodyGyro = nil
local connection = nil
local currentWalkAnim = nil
local jumpPower = 50
local lastJumpTime = 0
local jumpCooldown = 0.12 -- Frecuencia entre saltos continuos

-- Variables para optimización
local frameSkip = 0
local updateRate = 3 -- Actualizar cada 3 frames (reduce carga)
local lastMoveDir = Vector3.new()
local moveThreshold = 0.01

---------------------------------------------------------
-- 1. INTERFAZ SIMPLE
---------------------------------------------------------
local guiParent = pcall(function() return game:GetService("CoreGui") end) and game:GetService("CoreGui") or player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MobileSlideGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = guiParent

local mainPanel = Instance.new("Frame")
mainPanel.Size = UDim2.new(0, 140, 0, 45)
mainPanel.Position = UDim2.new(0.5, -70, 0.15, 0)
mainPanel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
mainPanel.BackgroundTransparency = 0.15
mainPanel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 10)
panelCorner.Parent = mainPanel

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0, 130, 0, 35)
toggleBtn.Position = UDim2.new(0.5, -65, 0, 5)
toggleBtn.Text = "SLIDE: OFF"
toggleBtn.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 14
toggleBtn.Parent = mainPanel

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 6)
btnCorner.Parent = toggleBtn

-- Arrastre de GUI
local dragging, dragInput, dragStart, startPos

mainPanel.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = mainPanel.Position
    end
end)

mainPanel.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

userInput.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        mainPanel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

mainPanel.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)

---------------------------------------------------------
-- 2. MOVIMIENTO CON FÍSICA OPTIMIZADA
---------------------------------------------------------
local function startSlide(char)
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    local rootPart = char:FindFirstChild("HumanoidRootPart")
    if not humanoid or not rootPart then return end
    
    -- Detener animaciones
    local animator = humanoid:FindFirstChild("Animator")
    if animator then
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            track:Stop()
        end
    end
    
    -- Cargar animación de caminar
    if animator and not currentWalkAnim then
        local animId = "rbxassetid://6161601462"
        local anim = Instance.new("Animation")
        anim.AnimationId = animId
        currentWalkAnim = animator:LoadAnimation(anim)
        if currentWalkAnim then
            currentWalkAnim:Play()
            currentWalkAnim:AdjustSpeed(1.0)
        end
    end
    
    humanoid.PlatformStand = true
    
    -- BodyVelocity
    bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = Vector3.new(500000, 0, 500000)
    bodyVelocity.P = 800
    bodyVelocity.Velocity = Vector3.new()
    bodyVelocity.Parent = rootPart
    
    -- BodyGyro
    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.MaxTorque = Vector3.new(200000, 200000, 200000)
    bodyGyro.P = 1500
    bodyGyro.D = 200
    bodyGyro.CFrame = rootPart.CFrame
    bodyGyro.Parent = rootPart
    
    frameSkip = 0
    lastMoveDir = Vector3.new()
    
    connection = runService.Heartbeat:Connect(function()
        if not char.Parent or humanoid.Health <= 0 then
            stopSlide()
            return
        end
        
        frameSkip = frameSkip + 1
        if frameSkip % updateRate ~= 0 then
            return
        end
        
        local moveDir = humanoid.MoveDirection
        local isMoving = moveDir.Magnitude > moveThreshold
        
        if isMoving then
            if (moveDir - lastMoveDir).Magnitude > 0.1 then
                bodyGyro.CFrame = CFrame.lookAt(rootPart.Position, rootPart.Position + moveDir.Unit * 10)
                lastMoveDir = moveDir
            end
            
            bodyVelocity.Velocity = moveDir.Unit * 50
            
            if currentWalkAnim then
                currentWalkAnim:AdjustSpeed(1.2)
            end
        else
            bodyVelocity.Velocity = Vector3.new(0, 0, 0)
            if currentWalkAnim then
                currentWalkAnim:AdjustSpeed(0.05)
            end
        end
    end)
end

function stopSlide()
    if connection then
        connection:Disconnect()
        connection = nil
    end
    if bodyVelocity then
        bodyVelocity:Destroy()
        bodyVelocity = nil
    end
    if bodyGyro then
        bodyGyro:Destroy()
        bodyGyro = nil
    end
    if currentWalkAnim then
        currentWalkAnim:Stop()
        currentWalkAnim = nil
    end
    
    local char = player.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.PlatformStand = false
        end
    end
    active = false
    toggleBtn.Text = "SLIDE: OFF"
    toggleBtn.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
end

local function toggleSlide()
    local char = player.Character
    if not char then return end
    
    if active then
        stopSlide()
    else
        stopSlide()
        startSlide(char)
        active = true
        toggleBtn.Text = "SLIDE: ON"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(70, 255, 70)
    end
end

toggleBtn.MouseButton1Click:Connect(function()
    toggleSlide()
end)

---------------------------------------------------------
-- 3. SALTO INFINITO CONTINUO MIENTRAS SE MANTIENE PRESIONADO
---------------------------------------------------------
local isJumping = false
local activeTouches = {}

local function universalJump()
    if not active then return end
    
    local currentTime = tick()
    if currentTime - lastJumpTime < jumpCooldown then
        return
    end
    lastJumpTime = currentTime
    
    local char = player.Character
    if not char then return end
    
    local rootPart = char:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end
    
    -- Impulso de salto conservando velocidad X/Z
    local currentVel = rootPart.AssemblyLinearVelocity
    rootPart.AssemblyLinearVelocity = Vector3.new(currentVel.X, jumpPower, currentVel.Z)
end

-- Evento nativo de Roblox al pulsar/mantener salto (Funciona con el botón oficial de Móvil y PC)
userInput.JumpRequest:Connect(function()
    universalJump()
end)

-- Mantenimiento de tecla Espacio (PC)
userInput.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.Space then
        isJumping = true
    end
end)

userInput.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.Space then
        isJumping = false
    end
end)

-- Mantenimiento de pantalla táctil (Zona derecha Móvil)
userInput.TouchStarted:Connect(function(touch, gameProcessed)
    if gameProcessed then return end
    if not active then return end
    
    local screenSize = workspace.CurrentCamera.ViewportSize
    local touchPos = touch.Position
    
    if touchPos.X > screenSize.X * 0.75 and touchPos.Y > screenSize.Y * 0.6 then
        activeTouches[touch] = true
        isJumping = true
    end
end)

userInput.TouchEnded:Connect(function(touch)
    if activeTouches[touch] then
        activeTouches[touch] = nil
        if next(activeTouches) == nil then
            isJumping = false
        end
    end
end)

-- Bucle de salto continuo mientras se mantenga presionado
runService.RenderStepped:Connect(function()
    if isJumping then
        universalJump()
    end
end)

---------------------------------------------------------
-- 4. CONFIGURACIÓN INICIAL
---------------------------------------------------------
local function setupHumanoid()
    local char = player.Character
    if not char then return end
    
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.JumpPower = jumpPower
    end
end

-- Respawn
player.CharacterAdded:Connect(function()
    stopSlide()
    task.wait(0.5)
    setupHumanoid()
end)

-- Tecla F para toggle (PC)
userInput.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.F then
        toggleSlide()
    end
end)

-- Inicializar
task.wait(0.5)
setupHumanoid()

print("✅ SLIDE ULTRALIGERO CON SALTO INFINITO CONTINUO CARGADO")