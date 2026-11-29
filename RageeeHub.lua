--[[
    ╔══════════════════════════════════════════╗
    ║              RAGEEE HUB  v4.5 BETA TEST            ║
    ║   Tema premium vermelho e preto          ║
    ╚══════════════════════════════════════════╝

    Abas:
      • Rage Hub     -> Device, Executor, versão e changelog
      • LocalPlayer  -> Infinite Jump, Noclip, Velocity, Jump Power, Fly, ShiftLock, Anti Crash
      • TrollPlayer  -> Spectate Window / Teleport / Spectate
      • Teleports    -> Slots personalizados com keybind
      • Config       -> Potato Mode (ON/OFF)
      • Music        -> Bloqueada nesta versão beta

    Como usar:
      - Coloque como LocalScript (StarterPlayerScripts) ou execute no seu executor.
      - RightCtrl  = mostrar/ocultar o hub
      - Shift esquerdo = ligar/desligar o ShiftLock (ativo: o mouse some e aparece o ícone do shiftlock no centro;
        desligado destrava o mouse para clicar no hub)
      - Mobile: botão movível com o ícone do shiftlock (toque = liga/desliga, arraste = move)
      - Fly: W A S D + Espaço (sobe) + Ctrl/Q (desce)
      - Ctrl + A = selecionar tudo; Ctrl + C = copiar; Ctrl + V = colar
      - Home / End = início / fim do campo; Backspace / Delete = apagar
      - Shift + setas = selecionar trecho de texto (atalhos nativos do TextBox)
]]

--------------------------------------------------------------------
-- SERVIÇOS
--------------------------------------------------------------------
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local CoreGui          = game:GetService("CoreGui")
local Workspace        = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer

--------------------------------------------------------------------
-- CONFIGURAÇÃO
--------------------------------------------------------------------
-- Imagem da bolinha (painel minimizado).
-- Opção 1 (permanente): suba a imagem no Roblox e cole o ID aqui, ex: "rbxassetid://123456789"
-- Opção 2 (automática): deixe MINI_IMAGE_ASSET vazio; o hub baixa o link abaixo e guarda no PC
--                       (precisa de executor com request/writefile/getcustomasset).
-- Links do Discord expiram, mas depois do primeiro download a imagem fica salva em arquivo.
local MINI_IMAGE_ASSET = ""
local MINI_IMAGE_URL   = "https://cdn.discordapp.com/attachments/1575016389796700292/1575309913897304114/live_wallpaper_Sonic_looping.jpg?ex=6b08d12f&is=6b077faf&hm=7b872e0ee34601599ca4526307031ee31e2938625208ae174b6943bfbac26e22&"
local MINI_IMAGE_FILE  = "RageeeHub_mini.jpg"

-- Ícones do ShiftLock (os mesmos do Roblox)
local SHIFTLOCK_CURSOR = "rbxasset://textures/MouseLockedCursor.png"
local SHIFTLOCK_ON     = "rbxasset://textures/ui/mouseLock_on@2x.png"
local SHIFTLOCK_OFF    = "rbxasset://textures/ui/mouseLock_off@2x.png"

-- Remove instâncias antigas do hub (evita duplicar)
for _, container in ipairs({ CoreGui, LocalPlayer:FindFirstChild("PlayerGui") }) do
	pcall(function()
		local old = container:FindFirstChild("RageeeHub")
		if old then old:Destroy() end
	end)
end

--------------------------------------------------------------------
-- TEMA
--------------------------------------------------------------------
local Theme = {
	Background  = Color3.fromRGB(10, 10, 12),
	Panel       = Color3.fromRGB(17, 17, 21),
	Element     = Color3.fromRGB(24, 24, 29),
	Input       = Color3.fromRGB(14, 14, 18),
	Hover       = Color3.fromRGB(38, 38, 46),
	Off         = Color3.fromRGB(46, 46, 54),
	Border      = Color3.fromRGB(44, 44, 52),
	Accent      = Color3.fromRGB(225, 30, 45),
	AccentHover = Color3.fromRGB(255, 62, 78),
	AccentDark  = Color3.fromRGB(140, 14, 26),
	Text        = Color3.fromRGB(240, 240, 244),
	SubText     = Color3.fromRGB(150, 150, 162),
	Muted       = Color3.fromRGB(100, 100, 112),
	White       = Color3.fromRGB(255, 255, 255),
}

--------------------------------------------------------------------
-- UTILITÁRIOS
--------------------------------------------------------------------
local connections = {}

local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(connections, c)
	return c
end

local function create(class, props, children)
	local inst = Instance.new(class)
	local parent = nil
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			inst[k] = v
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	if parent then inst.Parent = parent end
	return inst
end

local function tween(inst, duration, props, style, direction)
	local t = TweenService:Create(
		inst,
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		props
	)
	t:Play()
	return t
end

local ROUNDNESS = 1.35 -- multiplica todos os raios: quanto maior, mais arredondado

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, math.floor(radius * ROUNDNESS + 0.5)) })
end

local function stroke(color, thickness, transparency)
	return create("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function formatNumber(n)
	if n == math.floor(n) then return tostring(n) end
	return string.format("%.2f", n)
end

local function getHumanoid()
	local char = LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getRoot()
	local char = LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

--------------------------------------------------------------------
-- ESTADO
--------------------------------------------------------------------
do
	-- Garante que o personagem exista para ler os valores padrão
	local char = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
	char:WaitForChild("Humanoid")
end

local initialHumanoid = getHumanoid()

local State = {
	defaultWalkSpeed   = initialHumanoid and initialHumanoid.WalkSpeed or 16,
	defaultJumpPower   = initialHumanoid and initialHumanoid.JumpPower or 50,
	defaultUseJumpPower = initialHumanoid and initialHumanoid.UseJumpPower or true,
	defaultFlySpeed    = 50,

	walkSpeed  = nil, -- nil = usando o padrão do jogo
	jumpPower  = nil,
	flySpeed   = 50,
	flying     = false,
	flyKey     = Enum.KeyCode.F,
	listeningKey = false,
	shiftLock  = false,
	infiniteJump = false,
	noclip = false,
	potato     = false,
}

local Troll = {
	target   = nil,
	spectate = false,
	mode     = nil, -- nil | "back" | "sit"
}

local Toggles = {} -- registro dos toggles (fly, teleport, spectate, back, sit)
local notify = function() end -- definido depois (toast)

--------------------------------------------------------------------
-- LÓGICA: VELOCITY / JUMP (mantidos mesmo se o jogo tentar resetar)
--------------------------------------------------------------------
connect(RunService.Heartbeat, function()
	local hum = getHumanoid()
	if not hum then return end

	if State.walkSpeed and hum.WalkSpeed ~= State.walkSpeed then
		hum.WalkSpeed = State.walkSpeed
	end

	if State.jumpPower then
		if not hum.UseJumpPower then hum.UseJumpPower = true end
		if hum.JumpPower ~= State.jumpPower then hum.JumpPower = State.jumpPower end
	end
end)

local function applyWalkSpeed(value)
	State.walkSpeed = value
	local hum = getHumanoid()
	if hum then hum.WalkSpeed = value end
end

local function resetWalkSpeed()
	State.walkSpeed = nil
	local hum = getHumanoid()
	if hum then hum.WalkSpeed = State.defaultWalkSpeed end
end

local function applyJumpPower(value)
	State.jumpPower = value
	local hum = getHumanoid()
	if hum then
		hum.UseJumpPower = true
		hum.JumpPower = value
	end
end

local function resetJumpPower()
	State.jumpPower = nil
	local hum = getHumanoid()
	if hum then
		hum.UseJumpPower = State.defaultUseJumpPower
		hum.JumpPower = State.defaultJumpPower
	end
end

--------------------------------------------------------------------
-- LÓGICA: FLY
--------------------------------------------------------------------
local flyConn, flyBV, flyBG

local function stopFly()
	State.flying = false

	if flyConn then flyConn:Disconnect() flyConn = nil end
	if flyBV then flyBV:Destroy() flyBV = nil end
	if flyBG then flyBG:Destroy() flyBG = nil end

	local hum = getHumanoid()
	if hum then hum.PlatformStand = false end

	if Toggles.fly then Toggles.fly.Set(false) end
end

local setTrollMode -- definido na seção do TrollPlayer

local function startFly()
	local root, hum = getRoot(), getHumanoid()
	if not root or not hum then
		notify("Personagem não encontrado", true)
		if Toggles.fly then Toggles.fly.Set(false) end
		return
	end

	-- Fly e modos de seguir não funcionam juntos
	if Troll.mode and setTrollMode then setTrollMode(nil) end

	if flyConn then flyConn:Disconnect() end
	if flyBV then flyBV:Destroy() end
	if flyBG then flyBG:Destroy() end

	State.flying = true

	flyBV = Instance.new("BodyVelocity")
	flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
	flyBV.Velocity = Vector3.zero
	flyBV.Parent = root

	flyBG = Instance.new("BodyGyro")
	flyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
	flyBG.P = 9e4
	flyBG.CFrame = root.CFrame
	flyBG.Parent = root

	hum.PlatformStand = true

	flyConn = RunService.RenderStepped:Connect(function()
		local r = getRoot()
		local cam = Workspace.CurrentCamera
		if not r or not flyBV or not flyBV.Parent or not cam then
			stopFly()
			return
		end

		local dir = Vector3.zero
		if not UserInputService:GetFocusedTextBox() then
			local cf = cam.CFrame
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cf.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cf.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cf.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cf.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then
				dir += Vector3.yAxis
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then
				dir -= Vector3.yAxis
			end
		end

		if dir.Magnitude > 0 then dir = dir.Unit end
		flyBV.Velocity = dir * State.flySpeed
		flyBG.CFrame = CFrame.new(r.Position, r.Position + cam.CFrame.LookVector)
	end)
end

local function setFly(enabled)
	if enabled then
		startFly()
	else
		stopFly()
	end
	if Toggles.fly then Toggles.fly.Set(State.flying) end
end

--------------------------------------------------------------------
-- LÓGICA: INFINITE JUMP / NOCLIP (LOCAL)
--------------------------------------------------------------------
connect(UserInputService.JumpRequest, function()
	if not State.infiniteJump then return end
	local hum = getHumanoid()
	if hum and hum.Health > 0 then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

local noclipParts = setmetatable({}, { __mode = "k" })

local function setNoclip(enabled)
	State.noclip = enabled
	if not enabled then
		for part, original in pairs(noclipParts) do
			if part and part.Parent then
				pcall(function() part.CanCollide = original end)
			end
		end
		table.clear(noclipParts)
	else
		local character = LocalPlayer.Character
		if character then
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") then
					noclipParts[part] = part.CanCollide
					part.CanCollide = false
				end
			end
		end
	end
	if Toggles.noclip then Toggles.noclip.Set(enabled) end
end

connect(RunService.Stepped, function()
	if not State.noclip then return end
	local character = LocalPlayer.Character
	if not character then return end
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			if noclipParts[part] == nil then noclipParts[part] = part.CanCollide end
			if part.CanCollide then part.CanCollide = false end
		end
	end
end)

connect(LocalPlayer.CharacterAdded, function(character)
	if State.noclip then
		task.defer(function()
			for _, part in ipairs(character:GetDescendants()) do
				if part:IsA("BasePart") then
					noclipParts[part] = part.CanCollide
					part.CanCollide = false
				end
			end
		end)
	end
end)

-- Respawn: desliga o fly para evitar estado quebrado
connect(LocalPlayer.CharacterAdded, function()
	stopFly()
end)

--------------------------------------------------------------------
-- LÓGICA: TROLL PLAYER
--------------------------------------------------------------------
local function targetIsValid()
	return Troll.target ~= nil and Troll.target.Parent == Players
end

local function getTargetParts()
	if not targetIsValid() then return nil end
	local char = Troll.target.Character
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Head"), char:FindFirstChildOfClass("Humanoid")
end

local function requireTarget()
	if targetIsValid() then return true end
	notify("Selecione um jogador primeiro", true)
	return false
end

setTrollMode = function(mode)
	Troll.mode = mode
	if Toggles.back then Toggles.back.Set(mode == "back") end
	if Toggles.sit then Toggles.sit.Set(mode == "sit") end

	if mode then
		if State.flying then stopFly() end
	else
		local hum = getHumanoid()
		if hum then hum.Sit = false end
	end
end

local function setSpectate(enabled)
	Troll.spectate = enabled
	if Toggles.spectate then Toggles.spectate.Set(enabled) end

	local cam = Workspace.CurrentCamera
	if not enabled and cam then
		local hum = getHumanoid()
		if hum then cam.CameraSubject = hum end
	end
end

-- Seguir: Troll Backs / Sit
connect(RunService.Heartbeat, function()
	if not Troll.mode then return end

	local tRoot, tHead = getTargetParts()
	local myRoot, myHum = getRoot(), getHumanoid()
	if not (tRoot and myRoot and myHum) then return end

	if Troll.mode == "back" then
		myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 1.6)
	else
		local head = tHead or tRoot
		myRoot.CFrame = head.CFrame * CFrame.new(0, 1.5, 0)
	end

	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.AssemblyAngularVelocity = Vector3.zero
	myHum.Sit = true
end)

-- Spectate: câmera livre acompanhando o alvo, sem mover o personagem
connect(RunService.RenderStepped, function()
	if not Troll.spectate then return end
	local _, _, tHum = getTargetParts()
	local cam = Workspace.CurrentCamera
	if tHum and cam and cam.CameraSubject ~= tHum then
		cam.CameraSubject = tHum
	end
end)

--------------------------------------------------------------------
-- LÓGICA: SHIFTLOCK
--------------------------------------------------------------------
local crosshair -- ícone do shiftlock no centro da tela (criado junto com a GUI)
local shiftBtn  -- botão do mobile (criado junto com a GUI)

local function setShiftLock(enabled)
	State.shiftLock = enabled
	if Toggles.shiftlock then Toggles.shiftlock.Set(enabled) end
	if crosshair then crosshair.Visible = enabled and UserInputService.MouseEnabled end
	if shiftBtn then shiftBtn.Image = enabled and SHIFTLOCK_ON or SHIFTLOCK_OFF end

	local hum = getHumanoid()
	if enabled then
		if UserInputService.MouseEnabled then
			UserInputService.MouseIconEnabled = false
		end
		if hum then
			hum.AutoRotate = false
			hum.CameraOffset = Vector3.new(1.75, 0, 0)
		end
	else
		UserInputService.MouseIconEnabled = true
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		if hum then
			hum.AutoRotate = true
			hum.CameraOffset = Vector3.zero
		end
	end
end

connect(RunService.RenderStepped, function()
	if not State.shiftLock then return end

	local hum, root, cam = getHumanoid(), getRoot(), Workspace.CurrentCamera
	if not (hum and root and cam) then return end

	-- Mouse travado no centro (solta enquanto digita em algum textbox)
	-- (só mexe nas propriedades quando elas realmente mudam, pra não gastar à toa)
	if UserInputService.MouseEnabled then
		local typing = UserInputService:GetFocusedTextBox() ~= nil
		local wantBehavior = typing and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter

		if UserInputService.MouseBehavior ~= wantBehavior then
			UserInputService.MouseBehavior = wantBehavior
		end
		if UserInputService.MouseIconEnabled ~= typing then
			UserInputService.MouseIconEnabled = typing
		end
		if crosshair and crosshair.Visible == typing then
			crosshair.Visible = not typing
		end
	end

	-- Reaplica após respawn
	if hum.AutoRotate then hum.AutoRotate = false end
	if hum.CameraOffset.X ~= 1.75 then hum.CameraOffset = Vector3.new(1.75, 0, 0) end

	-- Fly e modos de seguir controlam a rotação por conta própria
	if State.flying or Troll.mode or hum.Sit then return end

	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 0.001 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + flat)
	end
end)

--------------------------------------------------------------------
-- LÓGICA: ANTI CRASH
--------------------------------------------------------------------
-- Proteção do lado do cliente contra os crashes mais comuns:
--   • spam de sons (limita quantos tocam ao mesmo tempo)
--   • spam de efeitos (partículas, trails, beams, fogo, fumaça, luzes...)
--   • picos de partes novas (reduz a qualidade gráfica por alguns segundos)
-- Obs.: não impede crash causado por executor, memória do PC ou outro script.
--------------------------------------------------------------------
local AntiCrash = {
	enabled      = false,
	protecting   = false,
	protectEnds  = 0,
	startedAt    = 0,
	windowStart  = 0,
	effectCount  = 0,
	partCount    = 0,
	savedQuality = nil,
	conns        = {},
	preDisabled  = {},
	sounds       = setmetatable({}, { __mode = "k" }),
	addedAt      = setmetatable({}, { __mode = "k" }),

	EFFECT_SPIKE = 60,   -- efeitos/sons/luzes novos por segundo
	PART_SPIKE   = 800,  -- partes novas por segundo
	MAX_SOUNDS   = 40,   -- sons tocando ao mesmo tempo
	PROTECT_TIME = 4,    -- segundos de proteção após um pico
	GRACE_TIME   = 8,    -- ignora picos logo após ligar (carregamento do mapa)
}

local EFFECT_CLASSES = {
	ParticleEmitter = true, Trail = true, Beam = true, Fire = true,
	Smoke = true, Sparkles = true, Explosion = true,
	PointLight = true, SpotLight = true, SurfaceLight = true,
}

local function isOwn(inst)
	local char = LocalPlayer.Character
	return char ~= nil and inst:IsDescendantOf(char)
end

local function neutralize(inst)
	pcall(function() inst:Destroy() end)
end

-- Desativa efeitos que já existiam (restaurados quando a proteção termina).
-- O que foi criado há poucos segundos é considerado spam e removido.
local function sweepExisting()
	task.spawn(function()
		local n = 0
		for _, inst in ipairs(Workspace:GetDescendants()) do
			if not AntiCrash.protecting then return end
			n += 1
			if n % 1500 == 0 then task.wait() end

			if EFFECT_CLASSES[inst.ClassName] and not isOwn(inst) then
				local added = AntiCrash.addedAt[inst]
				if added and os.clock() - added < 5 then
					neutralize(inst)
				else
					local ok, enabled = pcall(function() return inst.Enabled end)
					if ok and enabled then
						pcall(function() inst.Enabled = false end)
						AntiCrash.preDisabled[inst] = true
					end
				end
			end
		end
	end)
end

local function enterProtection(reason)
	AntiCrash.protectEnds = os.clock() + AntiCrash.PROTECT_TIME
	if AntiCrash.protecting then return end
	AntiCrash.protecting = true

	pcall(function()
		AntiCrash.savedQuality = settings().Rendering.QualityLevel
		settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
	end)

	sweepExisting()
	notify("Anti Crash: " .. reason .. " - proteção ativada", true)
end

local function exitProtection()
	AntiCrash.protecting = false

	pcall(function()
		if AntiCrash.savedQuality then
			settings().Rendering.QualityLevel = AntiCrash.savedQuality
		end
	end)
	AntiCrash.savedQuality = nil

	for inst in pairs(AntiCrash.preDisabled) do
		if inst.Parent and not State.potato then
			pcall(function() inst.Enabled = true end)
		end
	end
	table.clear(AntiCrash.preDisabled)

	notify("Anti Crash: proteção desativada")
end

local function limitSounds()
	local playing = {}
	for sound, addedTime in pairs(AntiCrash.sounds) do
		if sound.Parent == nil then
			AntiCrash.sounds[sound] = nil
		elseif sound.Playing then
			table.insert(playing, { sound, addedTime })
		end
	end

	local excess = #playing - AntiCrash.MAX_SOUNDS
	if excess <= 0 then return end

	-- Remove os mais novos (os mais velhos costumam ser música/ambiente legítimos)
	table.sort(playing, function(a, b) return a[2] > b[2] end)
	for i = 1, excess do
		local s = playing[i][1]
		pcall(function()
			s:Stop()
			s:Destroy()
		end)
	end
end

local function onDescendantAdded(inst)
	local class = inst.ClassName

	if class == "Sound" then
		if isOwn(inst) then return end
		AntiCrash.sounds[inst] = os.clock()
		AntiCrash.effectCount += 1
		if AntiCrash.protecting then neutralize(inst) end

	elseif EFFECT_CLASSES[class] then
		if isOwn(inst) then return end
		AntiCrash.effectCount += 1
		AntiCrash.addedAt[inst] = os.clock()
		if AntiCrash.protecting then neutralize(inst) end

	elseif inst:IsA("BasePart") then
		AntiCrash.partCount += 1
	end
end

local function monitor()
	local now = os.clock()
	if now - AntiCrash.windowStart < 1 then return end

	local effects, parts = AntiCrash.effectCount, AntiCrash.partCount
	AntiCrash.windowStart = now
	AntiCrash.effectCount = 0
	AntiCrash.partCount = 0

	if now - AntiCrash.startedAt > AntiCrash.GRACE_TIME then
		if effects > AntiCrash.EFFECT_SPIKE then
			enterProtection("spam de efeitos/sons")
		elseif parts > AntiCrash.PART_SPIKE then
			enterProtection("spam de partes")
		end
	end

	limitSounds()

	if AntiCrash.protecting and now >= AntiCrash.protectEnds then
		exitProtection()
	end
end

local function startAntiCrash()
	if AntiCrash.enabled then return end
	AntiCrash.enabled = true
	AntiCrash.startedAt = os.clock()
	AntiCrash.windowStart = os.clock()
	AntiCrash.effectCount = 0
	AntiCrash.partCount = 0

	-- Mapeia os sons que já existem
	task.spawn(function()
		pcall(function()
			local n = 0
			for _, inst in ipairs(game:GetDescendants()) do
				n += 1
				if n % 2000 == 0 then task.wait() end
				if inst.ClassName == "Sound" and not isOwn(inst) then
					AntiCrash.sounds[inst] = 0
				end
			end
		end)
	end)

	AntiCrash.conns = {
		game.DescendantAdded:Connect(onDescendantAdded),
		RunService.Heartbeat:Connect(monitor),
	}

	if Toggles.anticrash then Toggles.anticrash.Set(true) end
end

local function stopAntiCrash()
	if not AntiCrash.enabled then return end
	AntiCrash.enabled = false

	for _, c in ipairs(AntiCrash.conns) do c:Disconnect() end
	AntiCrash.conns = {}

	if AntiCrash.protecting then exitProtection() end
	table.clear(AntiCrash.sounds)

	if Toggles.anticrash then Toggles.anticrash.Set(false) end
end

--------------------------------------------------------------------
-- LÓGICA: POTATO MODE
--------------------------------------------------------------------
-- Reduz gráficos para PC fraco e restaura tudo ao desligar:
--   • qualidade gráfica no mínimo, sem sombras
--   • materiais lisos, sem reflexo e sem sombra nas partes
--   • texturas/decals invisíveis, água e atmosfera simplificadas
--   • partículas, trails, beams, fogo, fumaça, luzes e efeitos de pós-processamento desligados
--------------------------------------------------------------------
local Lighting = game:GetService("Lighting")

local Potato = {
	enabled      = false,
	restoring    = false,
	token        = 0,
	conns        = {},
	savedQuality = nil,
	saved        = setmetatable({}, { __mode = "k" }), -- [instância] = { propriedade = valor original }
}

local POTATO_EFFECTS = {
	ParticleEmitter = true, Trail = true, Beam = true, Fire = true,
	Smoke = true, Sparkles = true,
	PointLight = true, SpotLight = true, SurfaceLight = true,
	BlurEffect = true, BloomEffect = true, SunRaysEffect = true,
	ColorCorrectionEffect = true, DepthOfFieldEffect = true,
}

local function potatoSet(inst, prop, value)
	local ok, current = pcall(function() return inst[prop] end)
	if not ok or current == value then return end

	local entry = Potato.saved[inst]
	if not entry then
		entry = {}
		Potato.saved[inst] = entry
	end
	if entry[prop] == nil then entry[prop] = current end

	pcall(function() inst[prop] = value end)
end

local function potatoApply(inst)
	local class = inst.ClassName

	if class == "Terrain" then
		potatoSet(inst, "WaterWaveSize", 0)
		potatoSet(inst, "WaterWaveSpeed", 0)
		potatoSet(inst, "WaterReflectance", 0)
		potatoSet(inst, "Decoration", false)

	elseif inst:IsA("BasePart") then
		potatoSet(inst, "Material", Enum.Material.SmoothPlastic)
		potatoSet(inst, "Reflectance", 0)
		potatoSet(inst, "CastShadow", false)
		if class == "MeshPart" then
			potatoSet(inst, "RenderFidelity", Enum.RenderFidelity.Performance)
		end

	elseif class == "Decal" or class == "Texture" then
		potatoSet(inst, "Transparency", 1)

	elseif class == "Atmosphere" then
		potatoSet(inst, "Density", 0)
		potatoSet(inst, "Haze", 0)

	elseif POTATO_EFFECTS[class] then
		if not isOwn(inst) then potatoSet(inst, "Enabled", false) end
	end
end

local function potatoScan(token)
	task.spawn(function()
		local n = 0
		for _, inst in ipairs(Workspace:GetDescendants()) do
			if Potato.token ~= token then return end
			potatoApply(inst)
			n += 1
			if n % 800 == 0 then task.wait() end
		end
		for _, inst in ipairs(Lighting:GetDescendants()) do
			potatoApply(inst)
		end
		if Potato.token == token and Potato.enabled then
			pcall(notify, "Potato Mode aplicado")
		end
	end)
end

local function potatoRestore()
	Potato.restoring = true

	-- Copia o que foi salvo e limpa a tabela antes de restaurar
	local list = {}
	for inst, props in pairs(Potato.saved) do
		table.insert(list, { inst, props })
	end
	table.clear(Potato.saved)

	task.spawn(function()
		local n = 0
		for _, item in ipairs(list) do
			local inst, props = item[1], item[2]
			if inst.Parent then
				for prop, value in pairs(props) do
					pcall(function() inst[prop] = value end)
				end
			end
			n += 1
			if n % 800 == 0 then task.wait() end
		end

		pcall(function()
			if Potato.savedQuality then
				settings().Rendering.QualityLevel = Potato.savedQuality
			end
		end)
		Potato.savedQuality = nil

		-- Evita que o Anti Crash "restaure" para o nível do Potato
		if AntiCrash.protecting then AntiCrash.savedQuality = nil end

		Potato.restoring = false
		pcall(notify, "Potato Mode desativado")
	end)
end

local function setPotato(enabled)
	if enabled == Potato.enabled then return end

	if Potato.restoring then
		pcall(notify, "Aguarde o Potato Mode terminar de restaurar", true)
		if Toggles.potato then Toggles.potato.Set(Potato.enabled) end
		return
	end

	Potato.enabled = enabled
	State.potato = enabled
	Potato.token += 1
	local token = Potato.token

	if enabled then
		pcall(notify, "Potato Mode: aplicando...")

		pcall(function()
			Potato.savedQuality = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)

		potatoSet(Lighting, "GlobalShadows", false)
		potatoSet(Lighting, "ShadowSoftness", 0)

		-- Tudo que aparecer enquanto estiver ligado também é otimizado
		Potato.conns = {
			Workspace.DescendantAdded:Connect(potatoApply),
			Lighting.DescendantAdded:Connect(potatoApply),
		}

		potatoScan(token)
	else
		for _, c in ipairs(Potato.conns) do c:Disconnect() end
		Potato.conns = {}
		potatoRestore()
	end

	if Toggles.potato then Toggles.potato.Set(enabled) end
end

--------------------------------------------------------------------
-- LÓGICA: MÚSICA NO SKATE
--------------------------------------------------------------------
-- Toca uma música (ID do Roblox) no veículo em que você está sentado (ex: skate do Brookhaven).
-- O som é criado no seu cliente: só VOCÊ escuta. Para todo mundo ouvir seria preciso
-- usar o remote do próprio jogo (precisa do nome dele pelo Dex / Remote Spy).
-- Obs.: o Roblox bloqueia muitos IDs de áudio; se o ID não tocar, o hub avisa.
--------------------------------------------------------------------
local Music = {
	sound  = nil,
	seat   = nil,
	volume = 1,
	token  = 0,
}

local MUSIC_PRESETS = {
	{ "Believer", "1845016505" },
	{ "Crab Rave", "5410086218" },
	{ "Esketit", "1212786666" },
	{ "Nightcore (Titanium)", "398159550" },
	{ "Night Run", "9044545570" },
	{ "Get Hyper", "138855854" },
	{ "Harlem Shake", "131154740" },
	{ "Happy Song", "1843404009" },
	{ "Paradise Falls", "1837879082" },
	{ "Meltdown", "1845092181" },
	{ "Hallelujah", "1846627271" },
	{ "Ambient Cave", "273398061" },
	{ "Elevator music", "130768299" },
	{ "Raining Tacos", "142376088" },
}

local function stopMusic()
	Music.token += 1

	-- Para e destrói o som atual
	if Music.sound then
		pcall(function()
			Music.sound:Stop()
			Music.sound:Destroy()
		end)
	end
	Music.sound = nil
	Music.seat = nil

	-- Stop All: limpa qualquer Sound "RageeeMusic" restante no Workspace/Character
	pcall(function()
		local character = LocalPlayer.Character
		if character then
			for _, obj in ipairs(character:GetDescendants()) do
				if obj:IsA("Sound") and obj.Name == "RageeeMusic" then
					obj:Stop()
					obj:Destroy()
				end
			end
		end
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj:IsA("Sound") and obj.Name == "RageeeMusic" then
				obj:Stop()
				obj:Destroy()
			end
		end
	end)
end

local function playMusicOnSeat(rawId)
	-- Sanitiza: aceita só números (remove tudo que não for dígito)
	local id = (tostring(rawId or ""):gsub("%D", ""))
	if id == "" or #id < 3 then
		notify("Digite um ID de música válido", true)
		return
	end

	local hum = getHumanoid()
	local seat = hum and hum.SeatPart
	if not seat or not seat.Parent then
		notify("Sente no skate primeiro", true)
		return
	end

	-- Para qualquer música anterior (comportamento tipo Stop All antes de tocar nova)
	stopMusic()

	local sound = Instance.new("Sound")
	sound.Name = "RageeeMusic"
	sound.SoundId = "rbxassetid://" .. id
	sound.Looped = true
	sound.Volume = Music.volume
	sound.RollOffMaxDistance = 150
	sound.Playing = false
	sound.Parent = seat

	Music.sound = sound
	Music.seat = seat
	local token = Music.token

	local ok, err = pcall(function()
		sound:Play()
	end)
	if not ok then
		stopMusic()
		notify("Erro ao tocar: " .. tostring(err), true)
		return
	end

	notify("Carregando música " .. id .. "...")

	-- Verifica se o ID realmente carregou (IDs inválidos/bloqueados não carregam)
	task.spawn(function()
		local waited = 0
		while waited < 6 do
			if Music.token ~= token then return end
			if not sound or not sound.Parent then return end
			if sound.IsLoaded and sound.TimeLength > 0 then
				notify("Tocando no skate")
				return
			end
			task.wait(0.25)
			waited += 0.25
		end
		if Music.token == token then
			stopMusic()
			notify("Esse ID não tocou (bloqueado ou inexistente)", true)
		end
	end)
end

-- Para a música quando você sai do veículo
connect(RunService.Heartbeat, function()
	if not Music.sound then return end
	local hum = getHumanoid()
	if not hum or hum.SeatPart ~= Music.seat or not Music.seat.Parent then
		stopMusic()
		notify("Música parada (você saiu do skate)")
	end
end)

--------------------------------------------------------------------
-- GUI BASE
--------------------------------------------------------------------
local gui = create("ScreenGui", {
	Name = "RageeeHub",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 999,
	IgnoreGuiInset = true,
})

do
	local ok = pcall(function()
		gui.Parent = (gethui and gethui()) or CoreGui
	end)
	if not ok or not gui.Parent then
		gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
	end
end

-- Ícone do ShiftLock no centro da tela (aparece no lugar do mouse normal)
crosshair = create("ImageLabel", {
	Name = "ShiftLockCursor",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 32, 0, 32),
	BackgroundTransparency = 1,
	Image = SHIFTLOCK_CURSOR,
	Visible = false,
	Parent = gui,
})

-- Botão do ShiftLock para mobile (movível: toque alterna, arrastar move)
do
	local BTN_SIZE, DRAG_THRESHOLD = 56, 8

	shiftBtn = create("ImageButton", {
		Name = "ShiftLockButton",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -90, 0.5, 0),
		Size = UDim2.new(0, BTN_SIZE, 0, BTN_SIZE),
		BackgroundTransparency = 1,
		Image = SHIFTLOCK_OFF,
		AutoButtonColor = false,
		Visible = UserInputService.TouchEnabled,
		ZIndex = 4,
		Parent = gui,
	})

	local dragInput, dragStart, startCenter, moved = nil, Vector2.zero, Vector2.zero, false

	connect(shiftBtn.InputBegan, function(input)
		if input.UserInputType ~= Enum.UserInputType.Touch
			and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end

		dragInput = input
		dragStart = Vector2.new(input.Position.X, input.Position.Y)
		startCenter = shiftBtn.AbsolutePosition + shiftBtn.AbsoluteSize / 2
		moved = false

		local c
		c = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				c:Disconnect()
				if dragInput == input then
					dragInput = nil
					if not moved then
						setShiftLock(not State.shiftLock)
					end
				end
			end
		end)
	end)

	connect(UserInputService.InputChanged, function(input)
		if input ~= dragInput then return end

		local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
		if not moved and delta.Magnitude >= DRAG_THRESHOLD then moved = true end

		if moved then
			local screen = gui.AbsoluteSize
			local half = BTN_SIZE / 2
			local target = startCenter + delta
			shiftBtn.Position = UDim2.fromOffset(
				math.clamp(target.X, half, screen.X - half),
				math.clamp(target.Y, half, screen.Y - half)
			)
		end
	end)
end

-- Toast (notificações)
local toastHolder = create("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -22),
	Size = UDim2.new(0, 320, 0, 40),
	BackgroundTransparency = 1,
	Parent = gui,
})

local currentToast
notify = function(text, isError)
	if currentToast then currentToast:Destroy() end

	local st = stroke(isError and Theme.Accent or Theme.Border, 1.2, 1)
	local toast = create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		Position = UDim2.new(0, 0, 0, 14),
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Theme.Text,
		TextTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		Parent = toastHolder,
	}, { corner(10), st })
	currentToast = toast

	tween(toast, 0.25, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.05, TextTransparency = 0 })
	tween(st, 0.25, { Transparency = 0.2 })

	task.delay(2.4, function()
		if toast and toast.Parent then
			tween(toast, 0.25, { Position = UDim2.new(0, 0, 0, 14), BackgroundTransparency = 1, TextTransparency = 1 })
			tween(st, 0.25, { Transparency = 1 })
			task.delay(0.3, function()
				if toast then toast:Destroy() end
				if currentToast == toast then currentToast = nil end
			end)
		end
	end)
end

--------------------------------------------------------------------
-- JANELA PRINCIPAL
--------------------------------------------------------------------
local WINDOW_W, WINDOW_H, TITLE_H = 600, 430, 48

local main = create("Frame", {
	Name = "Main",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, WINDOW_W, 0, WINDOW_H),
	BackgroundColor3 = Theme.Background,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Parent = gui,
}, {
	corner(14),
})

-- Borda do hub: gradiente que gira (a cor é configurável na aba Config)
local mainStroke = stroke(Color3.new(1, 1, 1), 2, 0.05)
mainStroke.Parent = main

local borderGradient = create("UIGradient", { Parent = mainStroke })

local scale = create("UIScale", { Scale = 0.8, Parent = main })
tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)

-- Barra de título
local titleBar = create("Frame", {
	Size = UDim2.new(1, 0, 0, TITLE_H),
	BackgroundColor3 = Theme.Panel,
	BorderSizePixel = 0,
	Parent = main,
})

create("TextLabel", {
	Position = UDim2.new(0, 18, 0, 0),
	Size = UDim2.new(0, 220, 1, 0),
	BackgroundTransparency = 1,
	RichText = true,
	Text = '<font color="rgb(225,30,45)">RAGEEE</font> HUB',
	TextColor3 = Theme.Text,
	Font = Enum.Font.GothamBlack,
	TextSize = 20,
	TextXAlignment = Enum.TextXAlignment.Left,
	Parent = titleBar,
})

-- Linha de brilho abaixo do título (usa a cor da borda)
local titleLine = create("Frame", {
	AnchorPoint = Vector2.new(0, 1),
	Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 2),
	BackgroundColor3 = Theme.Accent,
	BorderSizePixel = 0,
	Parent = titleBar,
}, {
	create("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.6, 0.5),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}),
})

local function makeTitleButton(kind, xOffset, hoverColor)
	local btn = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, xOffset, 0.5, 0),
		Size = UDim2.new(0, 30, 0, 30),
		BackgroundColor3 = Theme.Element,
		Text = "",
		TextColor3 = Theme.SubText,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		AutoButtonColor = false,
		Parent = titleBar,
	}, { corner(8) })

	-- Ícones desenhados com linhas (não dependem da fonte nem de emoji)
	local icons = {}
	if kind == "close" then
		for _, rotation in ipairs({ 45, -45 }) do
			table.insert(icons, create("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				Size = UDim2.new(0, 14, 0, 2),
				Rotation = rotation,
				BackgroundColor3 = Theme.SubText,
				BorderSizePixel = 0,
				Parent = btn,
			}, { corner(1) }))
		end
	else
		table.insert(icons, create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Size = UDim2.new(0, 12, 0, 2),
			BackgroundColor3 = Theme.SubText,
			BorderSizePixel = 0,
			Parent = btn,
		}, { corner(1) }))
	end

	connect(btn.MouseEnter, function()
		tween(btn, 0.15, { BackgroundColor3 = hoverColor })
		for _, icon in ipairs(icons) do tween(icon, 0.15, { BackgroundColor3 = Theme.White }) end
	end)
	connect(btn.MouseLeave, function()
		tween(btn, 0.15, { BackgroundColor3 = Theme.Element })
		for _, icon in ipairs(icons) do tween(icon, 0.15, { BackgroundColor3 = Theme.SubText }) end
	end)
	return btn
end

local closeBtn = makeTitleButton("close", -12, Theme.Accent)
local minBtn   = makeTitleButton("min", -48, Theme.Hover)

-- Arrastar a janela
do
	local dragging, dragStart, startPos
	connect(titleBar.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			main.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

-- Minimizar: o painel some e fica só uma bolinha com a imagem
local BUBBLE_SIZE = 58

local bubble = create("ImageButton", {
	Name = "MiniBubble",
	Size = UDim2.new(0, BUBBLE_SIZE, 0, BUBBLE_SIZE),
	BackgroundColor3 = Theme.Panel,
	AutoButtonColor = false,
	Image = "",
	ScaleType = Enum.ScaleType.Crop,
	Visible = false,
	ZIndex = 5,
	Parent = gui,
}, {
	corner(BUBBLE_SIZE / 2),
})

local bubbleStroke = stroke(Theme.Accent, 2, 0.1)
bubbleStroke.Parent = bubble

local bubbleScale = create("UIScale", { Scale = 0, Parent = bubble })

-- Letra "R" mostrada enquanto a imagem não carrega (ou se não carregar)
local bubbleFallback = create("TextLabel", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	Text = "R",
	TextColor3 = Theme.Accent,
	Font = Enum.Font.GothamBlack,
	TextSize = 26,
	ZIndex = 6,
	Parent = bubble,
})

local function loadMiniImage()
	local function apply(asset)
		bubble.Image = asset
		bubbleFallback.Visible = false
	end

	if MINI_IMAGE_ASSET ~= "" then
		apply(MINI_IMAGE_ASSET)
		return
	end

	task.spawn(function()
		local getAsset = getcustomasset or getsynasset
		if not (getAsset and writefile) then return end

		local okFile, exists = pcall(function()
			return isfile and isfile(MINI_IMAGE_FILE)
		end)

		if not (okFile and exists) then
			local function validImage(body)
				return type(body) == "string" and #body > 100
					and (body:sub(1, 2) == "\255\216" or body:sub(2, 4) == "PNG")
			end

			local body
			local req = request or http_request or (syn and syn.request)
			if req then
				local ok, res = pcall(req, { Url = MINI_IMAGE_URL, Method = "GET" })
				if ok and res and res.StatusCode == 200 and validImage(res.Body) then
					body = res.Body
				end
			end
			if not body then
				local ok, res = pcall(function() return game:HttpGet(MINI_IMAGE_URL) end)
				if ok and validImage(res) then body = res end
			end
			if not body then return end

			pcall(writefile, MINI_IMAGE_FILE, body)
		end

		local ok, asset = pcall(getAsset, MINI_IMAGE_FILE)
		if ok and asset and asset ~= "" then apply(asset) end
	end)
end

loadMiniImage()

local function minimizeToBubble()
	local pos = main.AbsolutePosition
	bubble.Position = UDim2.fromOffset(pos.X, pos.Y)
	bubble.Visible = true
	bubbleScale.Scale = 0
	tween(bubbleScale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)

	tween(scale, 0.2, { Scale = 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.2, function()
		if bubble.Visible then main.Visible = false end
	end)
end

local function restoreFromBubble()
	main.Visible = true
	scale.Scale = 0.8
	tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)

	tween(bubbleScale, 0.2, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.2, function()
		if main.Visible then bubble.Visible = false end
	end)
end

connect(minBtn.MouseButton1Click, minimizeToBubble)

-- Bolinha: arrasta para mover, clique reabre o painel
do
	local dragging, moved, dragStart, startPos
	connect(bubble.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = input.Position
			startPos = bubble.Position
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 5 then moved = true end
			if moved then
				bubble.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + delta.X,
					startPos.Y.Scale, startPos.Y.Offset + delta.Y
				)
			end
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			if not moved then restoreFromBubble() end
		end
	end)
end

-- Corpo
local body = create("Frame", {
	Position = UDim2.new(0, 0, 0, TITLE_H),
	Size = UDim2.new(1, 0, 1, -TITLE_H),
	BackgroundTransparency = 1,
	Parent = main,
})

-- Sidebar
local sidebar = create("Frame", {
	Position = UDim2.new(0, 8, 0, 8),
	Size = UDim2.new(0, 140, 1, -16),
	BackgroundColor3 = Theme.Panel,
	BorderSizePixel = 0,
	Parent = body,
}, { corner(10) })

local sidebarList = create("Frame", {
	Position = UDim2.new(0, 0, 0, 10),
	Size = UDim2.new(1, 0, 1, -50),
	BackgroundTransparency = 1,
	Parent = sidebar,
}, {
	create("UIListLayout", {
		Padding = UDim.new(0, 6),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

create("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.new(1, -16, 0, 30),
	BackgroundTransparency = 1,
	Text = "v1.0  •  RightCtrl oculta",
	TextColor3 = Theme.Muted,
	Font = Enum.Font.Gotham,
	TextSize = 10,
	Parent = sidebar,
})

-- Área de conteúdo
local content = create("Frame", {
	Position = UDim2.new(0, 156, 0, 8),
	Size = UDim2.new(1, -164, 1, -16),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
	Parent = body,
})

--------------------------------------------------------------------
-- COMPONENTES DE UI
--------------------------------------------------------------------
local pages, tabs = {}, {}
local currentTab

local function createTab(name, order)
	local btn = create("TextButton", {
		Size = UDim2.new(1, -16, 0, 38),
		BackgroundColor3 = Theme.Element,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
		Parent = sidebarList,
	}, { corner(8) })

	local bar = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(0, 3, 0, 0),
		BackgroundColor3 = Theme.Accent,
		BorderSizePixel = 0,
		Parent = btn,
	}, { corner(2) })

	local label = create("TextLabel", {
		Position = UDim2.new(0, 16, 0, 0),
		Size = UDim2.new(1, -20, 1, 0),
		BackgroundTransparency = 1,
		Text = name,
		TextColor3 = Theme.SubText,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = btn,
	})

	local page = create("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = content,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		create("UIPadding", {
			PaddingTop = UDim.new(0, 2),
			PaddingBottom = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
			PaddingLeft = UDim.new(0, 2),
		}),
	})

	pages[name] = page
	tabs[name] = { button = btn, bar = bar, label = label }

	connect(btn.MouseEnter, function()
		if currentTab ~= name then tween(btn, 0.15, { BackgroundTransparency = 0.5 }) end
	end)
	connect(btn.MouseLeave, function()
		if currentTab ~= name then tween(btn, 0.15, { BackgroundTransparency = 1 }) end
	end)

	return page
end

local function selectTab(name)
	if currentTab == name then return end
	currentTab = name

	for tabName, tab in pairs(tabs) do
		local active = tabName == name
		tween(tab.button, 0.2, { BackgroundTransparency = active and 0 or 1 })
		tween(tab.bar, 0.25, { Size = UDim2.new(0, 3, 0, active and 20 or 0) })
		tween(tab.label, 0.2, { TextColor3 = active and Theme.Text or Theme.SubText })

		local page = pages[tabName]
		if active then
			page.Position = UDim2.new(0, 0, 0, 14)
			page.Visible = true
			tween(page, 0.3, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Quint)
		else
			page.Visible = false
		end
	end
end

local function makeSection(parent, text, order)
	return create("TextLabel", {
		Size = UDim2.new(1, 0, 0, 18),
		BackgroundTransparency = 1,
		Text = string.upper(text),
		TextColor3 = Theme.Accent,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
		Parent = parent,
	})
end

local function newCard(parent, height, order)
	return create("Frame", {
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		LayoutOrder = order or 0,
		Parent = parent,
	}, {
		corner(10),
		stroke(Theme.Border, 1, 0.3),
		-- leve degradê vertical para dar profundidade
		create("UIGradient", {
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 205, 205)),
			Rotation = 90,
		}),
	})
end

local function makeLabel(parent, text, size, position, color, font, textSize, align)
	return create("TextLabel", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color or Theme.Text,
		Font = font or Enum.Font.GothamMedium,
		TextSize = textSize or 14,
		TextXAlignment = align or Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = parent,
	})
end

local function makeButton(parent, text, size, position, secondary)
	local base  = secondary and Theme.Hover or Theme.Accent
	local hover = secondary and Color3.fromRGB(56, 56, 66) or Theme.AccentHover
	local press = secondary and Theme.Off or Theme.AccentDark

	local btn = create("TextButton", {
		Size = size,
		Position = position,
		BackgroundColor3 = base,
		Text = text,
		TextColor3 = Theme.White,
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		AutoButtonColor = false,
		Parent = parent,
	}, { corner(8) })

	connect(btn.MouseEnter, function() tween(btn, 0.15, { BackgroundColor3 = hover }) end)
	connect(btn.MouseLeave, function() tween(btn, 0.15, { BackgroundColor3 = base }) end)
	connect(btn.MouseButton1Down, function() tween(btn, 0.08, { BackgroundColor3 = press }) end)
	connect(btn.MouseButton1Up, function() tween(btn, 0.12, { BackgroundColor3 = hover }) end)
	return btn
end

local function makeTextbox(parent, placeholder, size, position, text)
	local box = create("TextBox", {
		Size = size,
		Position = position,
		BackgroundColor3 = Theme.Input,
		Text = text or "",
		PlaceholderText = placeholder,
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = Theme.Text,
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		Parent = parent,
	}, {
		corner(8),
		create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
	})

	local st = stroke(Theme.Border, 1, 0)
	st.Parent = box

	connect(box.Focused, function() tween(st, 0.2, { Color = Theme.Accent }) end)
	connect(box.FocusLost, function() tween(st, 0.2, { Color = Theme.Border }) end)
	return box, st
end

local function flashError(st)
	st.Color = Theme.AccentHover
	task.delay(0.35, function()
		if st and st.Parent then tween(st, 0.3, { Color = Theme.Border }) end
	end)
end

-- Toggle ON/OFF (pill animado). callback(state)
local function makeToggle(parent, title, desc, order, callback)
	local card = newCard(parent, 56, order)
	makeLabel(card, title, UDim2.new(1, -110, 0, 20), UDim2.new(0, 14, 0, 9), Theme.Text, Enum.Font.GothamBold, 14)
	makeLabel(card, desc, UDim2.new(1, -110, 0, 16), UDim2.new(0, 14, 0, 29), Theme.SubText, Enum.Font.Gotham, 11)

	local pill = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.new(0, 70, 0, 28),
		BackgroundColor3 = Theme.Off,
		Text = "",
		AutoButtonColor = false,
		Parent = card,
	}, { corner(14) })

	local label = create("TextLabel", {
		Position = UDim2.new(0, 28, 0, 0),
		Size = UDim2.new(0, 38, 1, 0),
		BackgroundTransparency = 1,
		Text = "OFF",
		TextColor3 = Theme.SubText,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		Parent = pill,
	})

	local knob = create("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 3, 0.5, 0),
		Size = UDim2.new(0, 22, 0, 22),
		BackgroundColor3 = Theme.White,
		Parent = pill,
	}, { corner(11) })

	local state = false
	local obj = {}

	obj.Set = function(value)
		state = value and true or false
		tween(pill, 0.2, { BackgroundColor3 = state and Theme.Accent or Theme.Off })
		tween(knob, 0.2, { Position = state and UDim2.new(0, 45, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, Enum.EasingStyle.Back)
		tween(label, 0.2, { Position = state and UDim2.new(0, 4, 0, 0) or UDim2.new(0, 28, 0, 0) })
		label.Text = state and "ON" or "OFF"
		label.TextColor3 = state and Theme.White or Theme.SubText
	end

	obj.Get = function() return state end

	connect(pill.MouseButton1Click, function()
		obj.Set(not state)
		callback(state)
	end)

	return obj
end

-- Card de valor numérico (Velocity / Jump Power / Fly Velocity)
local function makeValueCard(parent, title, defaultValue, minV, maxV, order, onApply, onReset)
	local card = newCard(parent, 94, order)

	makeLabel(card, title, UDim2.new(1, -28, 0, 20), UDim2.new(0, 14, 0, 9), Theme.Text, Enum.Font.GothamBold, 14)
	local info = makeLabel(card, "", UDim2.new(1, -28, 0, 16), UDim2.new(0, 14, 0, 30), Theme.SubText, Enum.Font.Gotham, 11)

	local box, st = makeTextbox(card, "Digite um valor...", UDim2.new(1, -168, 0, 30), UDim2.new(0, 14, 0, 54))
	local resetBtn = makeButton(card, "Reset", UDim2.new(0, 124, 0, 30), UDim2.new(1, -138, 0, 54), true)

	local obj = {}
	local default = defaultValue

	obj.Refresh = function(current)
		info.Text = string.format("Valor padrão: %s   •   Atual: %s", formatNumber(default), formatNumber(current or default))
	end
	obj.SetDefault = function(v)
		default = v
		obj.Refresh(default)
	end
	obj.Refresh(default)

	connect(box.FocusLost, function()
		if box.Text == "" then return end
		local n = tonumber(box.Text)
		if not n then
			flashError(st)
			box.Text = ""
			notify("Valor inválido", true)
			return
		end
		n = math.clamp(n, minV, maxV)
		box.Text = formatNumber(n)
		onApply(n)
		obj.Refresh(n)
	end)

	connect(resetBtn.MouseButton1Click, function()
		box.Text = ""
		onReset()
		obj.Refresh(default)
		notify(title .. " resetado")
	end)

	return obj, card
end

-- Dropdown moderno
local function makeDropdown(parent, placeholder, order, onSelect)
	local HEADER, ITEM, GAP, MAXLIST = 42, 32, 4, 140
	local open = false
	local count = 0
	local items = {}

	local holder = create("Frame", {
		Size = UDim2.new(1, 0, 0, HEADER),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		LayoutOrder = order,
		Parent = parent,
	}, { corner(10), stroke(Theme.Border, 1, 0.3) })

	local header = create("TextButton", {
		Size = UDim2.new(1, 0, 0, HEADER),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Parent = holder,
	})

	local title = makeLabel(header, placeholder, UDim2.new(1, -50, 1, 0), UDim2.new(0, 14, 0, 0), Theme.SubText, Enum.Font.GothamMedium, 13)

	local arrow = create("TextLabel", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.new(0, 20, 0, 20),
		BackgroundTransparency = 1,
		Text = "▼",
		TextColor3 = Theme.Accent,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		Parent = header,
	})

	local list = create("ScrollingFrame", {
		Position = UDim2.new(0, 8, 0, HEADER + 2),
		Size = UDim2.new(1, -16, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = holder,
	}, {
		create("UIListLayout", { Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
	})

	local obj = { Selected = nil }

	local function applyHeight()
		local listH = math.min(math.max(count, 1) * (ITEM + GAP) - GAP, MAXLIST)
		tween(holder, 0.28, {
			Size = UDim2.new(1, 0, 0, open and (HEADER + 2 + listH + 8) or HEADER),
		}, Enum.EasingStyle.Quint)
		tween(list, 0.28, { Size = UDim2.new(1, -16, 0, open and listH or 0) }, Enum.EasingStyle.Quint)
		tween(arrow, 0.28, { Rotation = open and 180 or 0 }, Enum.EasingStyle.Quint)
	end

	local function highlight()
		for player, btn in pairs(items) do
			local selected = player == obj.Selected
			tween(btn, 0.2, {
				BackgroundColor3 = selected and Theme.Accent or Theme.Input,
				TextColor3 = selected and Theme.White or Theme.SubText,
			})
		end
	end

	obj.Select = function(player)
		obj.Selected = player
		if player then
			title.Text = player.DisplayName == player.Name
				and player.Name
				or string.format("%s (@%s)", player.DisplayName, player.Name)
			title.TextColor3 = Theme.Text
		else
			title.Text = placeholder
			title.TextColor3 = Theme.SubText
		end
		highlight()
	end

	obj.Refresh = function()
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		items = {}

		local players = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LocalPlayer then table.insert(players, p) end
		end
		table.sort(players, function(a, b) return a.Name:lower() < b.Name:lower() end)

		count = #players

		if count == 0 then
			makeLabel(list, "Nenhum outro jogador no servidor", UDim2.new(1, 0, 0, ITEM), UDim2.new(), Theme.Muted, Enum.Font.Gotham, 12, Enum.TextXAlignment.Center)
		end

		for i, player in ipairs(players) do
			local text = player.DisplayName == player.Name
				and player.Name
				or string.format("%s (@%s)", player.DisplayName, player.Name)

			local btn = create("TextButton", {
				Size = UDim2.new(1, -6, 0, ITEM),
				BackgroundColor3 = Theme.Input,
				Text = text,
				TextColor3 = Theme.SubText,
				Font = Enum.Font.GothamMedium,
				TextSize = 12,
				TextTruncate = Enum.TextTruncate.AtEnd,
				AutoButtonColor = false,
				LayoutOrder = i,
				Parent = list,
			}, { corner(7) })

			items[player] = btn

			connect(btn.MouseEnter, function()
				if obj.Selected ~= player then tween(btn, 0.12, { BackgroundColor3 = Theme.Hover }) end
			end)
			connect(btn.MouseLeave, function()
				if obj.Selected ~= player then tween(btn, 0.12, { BackgroundColor3 = Theme.Input }) end
			end)
			connect(btn.MouseButton1Click, function()
				obj.Select(player)
				open = false
				applyHeight()
				onSelect(player)
			end)
		end

		if obj.Selected and not items[obj.Selected] then
			obj.Select(nil)
		end
		highlight()
		if open then applyHeight() end
	end

	connect(header.MouseButton1Click, function()
		open = not open
		applyHeight()
	end)
	connect(header.MouseEnter, function() tween(holder, 0.15, { BackgroundColor3 = Color3.fromRGB(30, 30, 36) }) end)
	connect(header.MouseLeave, function() tween(holder, 0.15, { BackgroundColor3 = Theme.Element }) end)

	obj.Refresh()
	return obj
end

--------------------------------------------------------------------
-- ABA 1: LOCALPLAYER
--------------------------------------------------------------------
local ragePage = createTab("Rage Hub", 0)

makeSection(ragePage, "Informações", 1)

local function detectDevice()
	local ok, platform = pcall(function()
		return UserInputService:GetPlatform()
	end)
	if ok and platform then
		local name = tostring(platform):gsub("^Enum%.Platform%.", "")
		local known = {
			Windows = "Windows", OSX = "macOS", IOS = "iOS",
			Android = "Android", UWP = "Windows", XboxOne = "Xbox",
			PS4 = "PlayStation", PS5 = "PlayStation",
		}
		if known[name] then return known[name] end
		return name
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then return "Mobile" end
	if UserInputService.KeyboardEnabled then return "Desktop" end
	return "Desconhecido"
end

local function detectExecutor()
	local ok, name, version = pcall(function()
		if identifyexecutor then return identifyexecutor() end
		if getexecutorname then return getexecutorname() end
		return nil
	end)
	if ok and type(name) == "string" and name ~= "" then
		if version and tostring(version) ~= "" then
			return name .. " " .. tostring(version)
		end
		return name
	end
	return "Não identificado"
end

do
	local card = newCard(ragePage, 142, 2)
	makeLabel(card, "RAGEEE HUB", UDim2.new(1, -28, 0, 22), UDim2.new(0, 14, 0, 10), Theme.Text, Enum.Font.GothamBold, 16)
	makeLabel(card, "Version: v4.5 Beta Test", UDim2.new(1, -28, 0, 18), UDim2.new(0, 14, 0, 38), Theme.AccentHover, Enum.Font.GothamBold, 13)
	makeLabel(card, "Device: " .. detectDevice(), UDim2.new(1, -28, 0, 18), UDim2.new(0, 14, 0, 65), Theme.SubText, Enum.Font.Gotham, 12)
	makeLabel(card, "Executor: " .. detectExecutor(), UDim2.new(1, -28, 0, 18), UDim2.new(0, 14, 0, 88), Theme.SubText, Enum.Font.Gotham, 12)
end

makeSection(ragePage, "O que há de novo na v4.5", 3)
do
	local card = newCard(ragePage, 154, 4)
	local changelog = {
		"+ Infinite Jump e Noclip no LocalPlayer",
		"+ Spectate Window arrastável e redimensionável",
		"+ Câmera de preview com rotação e zoom",
		"+ Keybind individual para cada slot de Teleport",
		"+ Detecção automática de Device e Executor",
		"+ Aba Music bloqueada durante o beta",
	}
	for i, item in ipairs(changelog) do
		makeLabel(card, item, UDim2.new(1, -24, 0, 18), UDim2.new(0, 12, 0, 8 + (i - 1) * 22), Theme.SubText, Enum.Font.Gotham, 11)
	end
end

local localPage = createTab("LocalPlayer", 1)

makeSection(localPage, "Movimento", 1)

makeValueCard(localPage, "Velocity (WalkSpeed)", State.defaultWalkSpeed, 0, 1000, 2,
	function(v) applyWalkSpeed(v) end,
	function() resetWalkSpeed() end
)

makeValueCard(localPage, "Jump Power", State.defaultJumpPower, 0, 1000, 3,
	function(v) applyJumpPower(v) end,
	function() resetJumpPower() end
)

makeSection(localPage, "Fly", 4)

makeValueCard(localPage, "Fly Velocity", State.defaultFlySpeed, 1, 1000, 5,
	function(v) State.flySpeed = v end,
	function() State.flySpeed = State.defaultFlySpeed end
)

-- Toggle do Fly
Toggles.fly = makeToggle(localPage, "Fly", "Ligue/desligue o voo (W A S D, Espaço sobe, Ctrl desce)", 6, function(state)
	setFly(state)
end)

-- Keybind do Fly
do
	local card = newCard(localPage, 56, 7)
	makeLabel(card, "Fly Keybind", UDim2.new(1, -170, 0, 20), UDim2.new(0, 14, 0, 9), Theme.Text, Enum.Font.GothamBold, 14)
	makeLabel(card, "Clique e pressione uma tecla (Esc cancela)", UDim2.new(1, -170, 0, 16), UDim2.new(0, 14, 0, 29), Theme.SubText, Enum.Font.Gotham, 11)

	local keyBtn = makeButton(card, "[ " .. State.flyKey.Name .. " ]", UDim2.new(0, 130, 0, 30), UDim2.new(1, -144, 0.5, -15), true)

	connect(keyBtn.MouseButton1Click, function()
		if State.listeningKey then return end
		State.listeningKey = true
		keyBtn.Text = "Pressione..."
		tween(keyBtn, 0.2, { BackgroundColor3 = Theme.Accent })
	end)

	connect(UserInputService.InputBegan, function(input, processed)
		-- Capturando nova tecla
		if State.listeningKey then
			if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
			State.listeningKey = false
			if input.KeyCode ~= Enum.KeyCode.Escape then
				State.flyKey = input.KeyCode
				notify("Fly keybind: " .. input.KeyCode.Name)
			end
			keyBtn.Text = "[ " .. State.flyKey.Name .. " ]"
			tween(keyBtn, 0.2, { BackgroundColor3 = Theme.Hover })
			return
		end

		-- Ativar/desativar Fly pela tecla
		if processed or UserInputService:GetFocusedTextBox() then return end
		if input.KeyCode == State.flyKey then
			setFly(not State.flying)
		end
	end)
end

--------------------------------------------------------------------
-- ABA 1 (cont.): SHIFTLOCK
--------------------------------------------------------------------
-- ShiftLock não tem botão no hub: é ligado/desligado só pelo Shift esquerdo (ver "FECHAR / OCULTAR")
-- e, no mobile, pelo botão movível com o ícone do shiftlock (criado junto com a GUI base)

--------------------------------------------------------------------
-- ABA 1 (cont.): INFINITE JUMP / NOCLIP
--------------------------------------------------------------------
makeSection(localPage, "Movimento extra", 8)

Toggles.infiniteJump = makeToggle(localPage, "Infinite Jump", "Permite pular novamente enquanto estiver no ar", 9, function(state)
	State.infiniteJump = state
end)

Toggles.noclip = makeToggle(localPage, "Noclip", "Desativa colisão do seu personagem localmente", 10, function(state)
	setNoclip(state)
end)

--------------------------------------------------------------------
-- ABA 1 (cont.): ANTI CRASH
--------------------------------------------------------------------
makeSection(localPage, "Proteção", 12)

Toggles.anticrash = makeToggle(localPage, "Anti Crash", "Bloqueia spam de sons/efeitos e reduz gráficos em picos", 13, function(state)
	if state then
		startAntiCrash()
		notify("Anti Crash ativado")
	else
		stopAntiCrash()
		notify("Anti Crash desativado")
	end
end)

--------------------------------------------------------------------
-- ABA 2: TROLLPLAYER
--------------------------------------------------------------------
local trollPage = createTab("TrollPlayer", 2)

makeSection(trollPage, "Alvo", 1)

local spectateWindow
local rebuildSpectatePreview

local dropdown = makeDropdown(trollPage, "Selecionar jogador...", 2, function(player)
	Troll.target = player
	if spectateWindow then
		local label = spectateWindow:FindFirstChildWhichIsA("Frame")
		label = label and label:FindFirstChildWhichIsA("TextLabel")
		if label then label.Text = "SPECTATE • " .. player.DisplayName end
		rebuildSpectatePreview()
	end
	notify("Alvo: " .. player.DisplayName)
end)

makeSection(trollPage, "Ações", 3)

Toggles.teleport = makeToggle(trollPage, "Teleport Player", "Teleporta você até o jogador selecionado", 4, function(state)
	if not state then return end

	if not requireTarget() then
		Toggles.teleport.Set(false)
		return
	end

	local tRoot = getTargetParts()
	local myRoot = getRoot()
	if tRoot and myRoot then
		myRoot.CFrame = tRoot.CFrame * CFrame.new(0, 0, 3)
		notify("Teleportado para " .. Troll.target.DisplayName)
	else
		notify("Personagem do alvo não encontrado", true)
	end

	-- Ação instantânea: volta para OFF após a animação
	task.delay(0.6, function()
		Toggles.teleport.Set(false)
	end)
end)

Toggles.spectate = makeToggle(trollPage, "Spectate Player", "Câmera acompanha o jogador sem mover seu personagem", 5, function(state)
	if state then
		if not requireTarget() then
			Toggles.spectate.Set(false)
			return
		end
		setSpectate(true)
		notify("Espectando " .. Troll.target.DisplayName)
	else
		setSpectate(false)
	end
end)

--------------------------------------------------------------------
-- SPECTATE WINDOW: PREVIEW DO AVATAR + CÂMERA AJUSTÁVEL
--------------------------------------------------------------------
local spectateViewport, spectateWorld, spectateCamera
local spectateWindowConnections = {}
local spectateClone, spectateMap = nil, {}
local spectateYaw, spectatePitch, spectateZoom = math.rad(180), math.rad(-8), 7
local viewportDragging, windowDragging, windowResizing = false, false, false
local pointerStart, frameStart, sizeStart, lastPointer = nil, nil, nil, nil

local function clearSpectatePreview()
	if spectateWorld then spectateWorld:Destroy() spectateWorld = nil end
	spectateClone, spectateMap = nil, {}
end

rebuildSpectatePreview = function()
	clearSpectatePreview()
	if not spectateViewport or not targetIsValid() or not Troll.target.Character then return end
	local source = Troll.target.Character
	local oldArchivable = source.Archivable
	source.Archivable = true
	local ok, clone = pcall(function() return source:Clone() end)
	source.Archivable = oldArchivable
	if not ok or not clone then return end

	for _, obj in ipairs(clone:GetDescendants()) do
		if obj:IsA("Script") or obj:IsA("LocalScript") or obj:IsA("ModuleScript") then
			obj:Destroy()
		elseif obj:IsA("BasePart") then
			obj.Anchored = true
			obj.CanCollide = false
			obj.CastShadow = false
		end
	end
	local hum = clone:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end

	spectateWorld = Instance.new("WorldModel")
	spectateWorld.Parent = spectateViewport
	clone.Parent = spectateWorld
	local sourceRoot = source:FindFirstChild("HumanoidRootPart")
	if sourceRoot then clone:PivotTo(CFrame.new(0, 0, 0)) end

	local sourceParts, cloneParts = {}, {}
	for _, obj in ipairs(source:GetDescendants()) do
		if obj:IsA("BasePart") then table.insert(sourceParts, obj) end
	end
	for _, obj in ipairs(clone:GetDescendants()) do
		if obj:IsA("BasePart") then table.insert(cloneParts, obj) end
	end
	for i, sourcePart in ipairs(sourceParts) do
		local clonePart = cloneParts[i]
		if clonePart then spectateMap[sourcePart] = clonePart end
	end
	spectateClone = clone
end

local function updateSpectateCamera()
	if not spectateCamera then return end
	local target = Vector3.new(0, 2.2, 0)
	local horizontal = math.cos(spectatePitch) * spectateZoom
	local offset = Vector3.new(
		math.sin(spectateYaw) * horizontal,
		math.sin(spectatePitch) * spectateZoom,
		math.cos(spectateYaw) * horizontal
	)
	spectateCamera.CFrame = CFrame.lookAt(target + offset, target)
end

local function closeSpectateWindow()
	if spectateWindow then setSpectate(false) end
	for _, connection in ipairs(spectateWindowConnections) do
		pcall(function() connection:Disconnect() end)
	end
	table.clear(spectateWindowConnections)
	if spectateWindow then spectateWindow:Destroy() spectateWindow = nil end
	clearSpectatePreview()
end

local function openSpectateWindow()
	if not requireTarget() then return end
	setSpectate(true)
	if Toggles.spectate then Toggles.spectate.Set(true) end
	if spectateWindow then
		spectateWindow.Visible = true
		rebuildSpectatePreview()
		return
	end

	local function windowConnect(signal, callback)
		local connection = signal:Connect(callback)
		table.insert(spectateWindowConnections, connection)
		return connection
	end

	local window = create("Frame", {
		Name = "SpectateWindow",
		Size = UDim2.fromOffset(330, 250),
		Position = UDim2.new(0.5, -165, 0.5, -125),
		BackgroundColor3 = Theme.Panel,
		BorderSizePixel = 0,
		ZIndex = 20,
		Parent = gui,
	}, { corner(10), stroke(Theme.Accent, 1.4, 0.15) })
	spectateWindow = window

	local top = create("Frame", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ZIndex = 21,
		Parent = window,
	}, { corner(9) })
	local title = create("TextLabel", {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(1, -48, 1, 0),
		BackgroundTransparency = 1,
		Text = "SPECTATE • " .. Troll.target.DisplayName,
		TextColor3 = Theme.Text,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = top,
	})
	local close = create("TextButton", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -5, 0, 4),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = Theme.AccentDark,
		Text = "×",
		TextColor3 = Theme.White,
		Font = Enum.Font.GothamBold,
		TextSize = 17,
		ZIndex = 22,
		Parent = top,
	}, { corner(6) })
	local viewport = create("ViewportFrame", {
		Position = UDim2.fromOffset(8, 40),
		Size = UDim2.new(1, -16, 1, -66),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		Ambient = Color3.fromRGB(190, 190, 190),
		LightColor = Color3.fromRGB(255, 255, 255),
		ZIndex = 21,
		Parent = window,
	}, { corner(7) })
	spectateViewport = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 38
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	spectateCamera = camera
	local hint = create("TextLabel", {
		Position = UDim2.new(0, 8, 1, -23),
		Size = UDim2.new(1, -30, 0, 16),
		BackgroundTransparency = 1,
		Text = "Arraste para girar • Scroll para zoom • arraste o canto para redimensionar",
		TextColor3 = Theme.SubText,
		Font = Enum.Font.Gotham,
		TextSize = 9,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 22,
		Parent = window,
	})
	local grip = create("TextButton", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 1, -2),
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = Theme.Accent,
		Text = "◢",
		TextColor3 = Theme.White,
		TextSize = 10,
		ZIndex = 23,
		Parent = window,
	}, { corner(4) })

	windowConnect(close.MouseButton1Click, closeSpectateWindow)
	windowConnect(top.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			windowDragging = true
			pointerStart = input.Position
			frameStart = window.Position
		end
	end)
	windowConnect(grip.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			windowResizing = true
			pointerStart = input.Position
			sizeStart = window.Size
		end
	end)
	windowConnect(viewport.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			viewportDragging = true
			lastPointer = input.Position
		end
	end)
	windowConnect(UserInputService.InputChanged, function(input)
		if windowDragging and pointerStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - pointerStart
			window.Position = UDim2.new(frameStart.X.Scale, frameStart.X.Offset + delta.X, frameStart.Y.Scale, frameStart.Y.Offset + delta.Y)
		elseif windowResizing and pointerStart and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - pointerStart
			window.Size = UDim2.fromOffset(
				math.clamp(sizeStart.X.Offset + delta.X, 240, 620),
				math.clamp(sizeStart.Y.Offset + delta.Y, 180, 480)
			)
		elseif viewportDragging and lastPointer and input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = input.Position - lastPointer
			lastPointer = input.Position
			spectateYaw -= delta.X * 0.008
			spectatePitch = math.clamp(spectatePitch + delta.Y * 0.008, math.rad(-65), math.rad(65))
			updateSpectateCamera()
		end
	end)
	windowConnect(UserInputService.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			windowDragging, windowResizing, viewportDragging = false, false, false
			pointerStart, frameStart, sizeStart, lastPointer = nil, nil, nil, nil
		end
	end)
	windowConnect(viewport.InputChanged, function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			spectateZoom = math.clamp(spectateZoom - input.Position.Z * 0.6, 3.5, 14)
			updateSpectateCamera()
		end
	end)

	updateSpectateCamera()
	rebuildSpectatePreview()
end

connect(RunService.RenderStepped, function()
	if not spectateWindow or not spectateWindow.Visible or not spectateClone then return end
	if not targetIsValid() or not Troll.target.Character then return end
	local source = Troll.target.Character
	local sourceRoot = source:FindFirstChild("HumanoidRootPart")
	if not sourceRoot then return end
	for sourcePart, clonePart in pairs(spectateMap) do
		if sourcePart.Parent and clonePart.Parent then
			clonePart.CFrame = sourceRoot.CFrame:ToObjectSpace(sourcePart.CFrame)
		end
	end
	local titleLabel = spectateWindow:FindFirstChildWhichIsA("Frame")
	if titleLabel then
		local label = titleLabel:FindFirstChildWhichIsA("TextLabel")
		if label then label.Text = "SPECTATE • " .. Troll.target.DisplayName end
	end
end)

local spectateWindowBtn = makeButton(trollPage, "Open Spectate Window", UDim2.new(1, -8, 0, 32), UDim2.new(), true)
spectateWindowBtn.LayoutOrder = 6
connect(spectateWindowBtn.MouseButton1Click, openSpectateWindow)

Toggles.back = makeToggle(trollPage, "Troll Backs", "Senta atrás do jogador e acompanha ele", 7, function(state)
	if state then
		if not requireTarget() then
			Toggles.back.Set(false)
			return
		end
		setTrollMode("back")
	else
		setTrollMode(nil)
	end
end)

Toggles.sit = makeToggle(trollPage, "Sit", "Senta na cabeça do jogador e acompanha ele", 8, function(state)
	if state then
		if not requireTarget() then
			Toggles.sit.Set(false)
			return
		end
		setTrollMode("sit")
	else
		setTrollMode(nil)
	end
end)

-- Lista de jogadores sempre atualizada
connect(Players.PlayerAdded, function()
	dropdown.Refresh()
end)

connect(Players.PlayerRemoving, function(player)
	if player == Troll.target then
		setTrollMode(nil)
		setSpectate(false)
		closeSpectateWindow()
		Troll.target = nil
		dropdown.Select(nil)
		notify("O jogador alvo saiu do servidor", true)
	end
	task.defer(dropdown.Refresh)
end)

--------------------------------------------------------------------
-- ABA 3: TELEPORTS
--------------------------------------------------------------------
local tpPage = createTab("Teleports", 3)

makeSection(tpPage, "Slots de teleporte", 1)

local slotCount = 0

local function createSlot()
	slotCount += 1
	local index = slotCount
	local savedCF = nil

	local card = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundColor3 = Theme.Element,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		LayoutOrder = 10 + index,
		Parent = tpPage,
	}, { corner(10), stroke(Theme.Border, 1, 0.3) })

	tween(card, 0.35, { Size = UDim2.new(1, 0, 0, 142) }, Enum.EasingStyle.Back)

	local defaultName = "Teleport " .. index

	local nameBox = makeTextbox(card, "Nome do teleport", UDim2.new(1, -66, 0, 30), UDim2.new(0, 12, 0, 10), defaultName)
	local delBtn = makeButton(card, "×", UDim2.new(0, 34, 0, 30), UDim2.new(1, -46, 0, 10), true)

	local setBtn = makeButton(card, "Set Teleport", UDim2.new(0.5, -18, 0, 30), UDim2.new(0, 12, 0, 48))
	local tpBtn  = makeButton(card, "Teleport", UDim2.new(0.5, -18, 0, 30), UDim2.new(0.5, 6, 0, 48), true)

	local info = makeLabel(card, "Nenhuma posição salva", UDim2.new(1, -24, 0, 16), UDim2.new(0, 12, 0, 84), Theme.Muted, Enum.Font.Gotham, 11)
	local slotKey = nil
	local listeningSlotKey = false
	local keyBtn = makeButton(card, "[ Key: None ]", UDim2.new(0, 116, 0, 28), UDim2.new(1, -128, 0, 104), true)

	local function slotName()
		local text = nameBox.Text
		if text:gsub("%s", "") == "" then return defaultName end
		return text
	end

	connect(nameBox.FocusLost, function()
		if nameBox.Text:gsub("%s", "") == "" then nameBox.Text = defaultName end
	end)

	connect(keyBtn.MouseButton1Click, function()
		listeningSlotKey = true
		keyBtn.Text = "[ Pressione ]"
		keyBtn.BackgroundColor3 = Theme.Accent
	end)

	local slotInputConnection
	slotInputConnection = connect(UserInputService.InputBegan, function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if listeningSlotKey then
			listeningSlotKey = false
			if input.KeyCode == Enum.KeyCode.Escape then
				keyBtn.Text = "[ Key: " .. (slotKey and slotKey.Name or "None") .. " ]"
			else
				slotKey = input.KeyCode
				keyBtn.Text = "[ Key: " .. slotKey.Name .. " ]"
				notify("Keybind do " .. slotName() .. ": " .. slotKey.Name)
			end
			keyBtn.BackgroundColor3 = Theme.Hover
			return
		end
		if processed or UserInputService:GetFocusedTextBox() then return end
		if slotKey and input.KeyCode == slotKey and savedCF then
			local root = getRoot()
			if root then
				root.CFrame = savedCF
				root.AssemblyLinearVelocity = Vector3.zero
				notify("Teleportado para \"" .. slotName() .. "\"")
			end
		end
	end)

	connect(setBtn.MouseButton1Click, function()
		local root = getRoot()
		if not root then
			notify("Personagem não encontrado", true)
			return
		end
		savedCF = root.CFrame
		local p = savedCF.Position
		info.Text = string.format("Salvo: %d, %d, %d", math.floor(p.X + 0.5), math.floor(p.Y + 0.5), math.floor(p.Z + 0.5))
		info.TextColor3 = Theme.SubText
		notify("Posição salva em \"" .. slotName() .. "\"")
	end)

	connect(tpBtn.MouseButton1Click, function()
		if not savedCF then
			notify("Esse slot ainda não tem posição salva", true)
			return
		end
		local root = getRoot()
		if not root then
			notify("Personagem não encontrado", true)
			return
		end
		root.CFrame = savedCF
		root.AssemblyLinearVelocity = Vector3.zero
		notify("Teleportado para \"" .. slotName() .. "\"")
	end)

	connect(delBtn.MouseButton1Click, function()
		if slotInputConnection then slotInputConnection:Disconnect() end
		tween(card, 0.25, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quint)
		task.delay(0.28, function()
			card:Destroy()
		end)
	end)
end

do
	local card = newCard(tpPage, 56, 2)
	makeLabel(card, "Novo teleport", UDim2.new(1, -170, 0, 20), UDim2.new(0, 14, 0, 9), Theme.Text, Enum.Font.GothamBold, 14)
	makeLabel(card, "Crie quantos slots quiser", UDim2.new(1, -170, 0, 16), UDim2.new(0, 14, 0, 29), Theme.SubText, Enum.Font.Gotham, 11)

	local createBtn = makeButton(card, "+ Create Teleport", UDim2.new(0, 140, 0, 32), UDim2.new(1, -154, 0.5, -16))
	connect(createBtn.MouseButton1Click, createSlot)
end

--------------------------------------------------------------------
-- ABA 4: CONFIG
--------------------------------------------------------------------
local configPage = createTab("Config", 4)

makeSection(configPage, "Desempenho", 1)

Toggles.potato = makeToggle(configPage, "Potato Mode", "Reduz gráficos para PC fraco (sombras, texturas, efeitos)", 2, function(state)
	setPotato(state)
end)

--------------------------------------------------------------------
-- CONFIG: APARÊNCIA (cor da borda)
--------------------------------------------------------------------
local BorderStyle = {
	default  = Theme.Accent,
	color    = Theme.Accent, -- cor exibida agora (muda durante a animação)
	target   = Theme.Accent, -- cor escolhida
	animated = true,
	rotation = 0,
}

local BORDER_PRESETS = {
	Color3.fromRGB(225, 30, 45),   -- vermelho
	Color3.fromRGB(138, 43, 226),  -- roxo
	Color3.fromRGB(30, 144, 255),  -- azul
	Color3.fromRGB(0, 229, 255),   -- ciano
	Color3.fromRGB(34, 221, 102),  -- verde
	Color3.fromRGB(255, 212, 0),   -- amarelo
	Color3.fromRGB(255, 122, 0),   -- laranja
	Color3.fromRGB(255, 61, 165),  -- rosa
	Color3.fromRGB(255, 255, 255), -- branco
}

local function toHex(color)
	return string.format("#%02X%02X%02X",
		math.floor(color.R * 255 + 0.5),
		math.floor(color.G * 255 + 0.5),
		math.floor(color.B * 255 + 0.5))
end

-- Aceita "#FF1E2D", "FF1E2D", "#F00" ou "255,30,45"
local function parseColor(text)
	text = (text:gsub("%s", ""))

	local hex = text:match("^#?(%x%x%x%x%x%x)$")
	if hex then
		return Color3.fromRGB(
			tonumber(hex:sub(1, 2), 16),
			tonumber(hex:sub(3, 4), 16),
			tonumber(hex:sub(5, 6), 16)
		)
	end

	local short = text:match("^#?(%x%x%x)$")
	if short then
		return Color3.fromRGB(
			tonumber(short:sub(1, 1):rep(2), 16),
			tonumber(short:sub(2, 2):rep(2), 16),
			tonumber(short:sub(3, 3):rep(2), 16)
		)
	end

	local r, g, b = text:match("^(%d+),(%d+),(%d+)$")
	if r then
		return Color3.fromRGB(
			math.clamp(tonumber(r), 0, 255),
			math.clamp(tonumber(g), 0, 255),
			math.clamp(tonumber(b), 0, 255)
		)
	end

	return nil
end

local function applyBorder(color)
	BorderStyle.color = color

	if BorderStyle.animated then
		local dark = color:Lerp(Color3.new(0, 0, 0), 0.6)
		borderGradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, color),
			ColorSequenceKeypoint.new(0.5, dark),
			ColorSequenceKeypoint.new(1, color),
		})
	else
		borderGradient.Color = ColorSequence.new(color)
		borderGradient.Rotation = 0
	end

	bubbleStroke.Color = color
	titleLine.BackgroundColor3 = color
end

-- Transição suave entre cores
local colorTween = Instance.new("Color3Value")
colorTween.Value = BorderStyle.color
colorTween.Parent = gui
connect(colorTween.Changed, applyBorder)

local function setBorderColor(color)
	BorderStyle.target = color
	tween(colorTween, 0.4, { Value = color })
end

-- Gradiente girando na borda
-- (atualiza ~20x por segundo em vez de todo frame: mesma velocidade, bem menos lag)
local borderTimer = 0
connect(RunService.RenderStepped, function(dt)
	if not BorderStyle.animated or not main.Visible then return end
	borderTimer += dt
	if borderTimer < 1 / 20 then return end
	BorderStyle.rotation = (BorderStyle.rotation + borderTimer * 90) % 360
	borderTimer = 0
	borderGradient.Rotation = BorderStyle.rotation
end)

applyBorder(BorderStyle.color)

makeSection(configPage, "Aparência", 3)

do
	local card = newCard(configPage, 134, 4)
	makeLabel(card, "Cor da borda do hub", UDim2.new(1, -28, 0, 20), UDim2.new(0, 14, 0, 9), Theme.Text, Enum.Font.GothamBold, 14)
	local info = makeLabel(card, "", UDim2.new(1, -28, 0, 16), UDim2.new(0, 14, 0, 30), Theme.SubText, Enum.Font.Gotham, 11)

	local box, boxStroke = makeTextbox(card, "#FF1E2D  ou  255,30,45", UDim2.new(1, -204, 0, 30), UDim2.new(0, 14, 0, 54))
	local applyBtn = makeButton(card, "Aplicar", UDim2.new(0, 80, 0, 30), UDim2.new(1, -182, 0, 54))
	local resetBtn = makeButton(card, "Reset", UDim2.new(0, 80, 0, 30), UDim2.new(1, -94, 0, 54), true)

	local function refreshInfo()
		info.Text = "Cor atual: " .. toHex(BorderStyle.target) .. "   •   hex (#RRGGBB) ou R,G,B"
	end
	refreshInfo()

	local function applyText()
		if box.Text:gsub("%s", "") == "" then return end
		local color = parseColor(box.Text)
		if not color then
			flashError(boxStroke)
			notify("Código de cor inválido", true)
			return
		end
		setBorderColor(color)
		box.Text = toHex(color)
		refreshInfo()
		notify("Cor da borda alterada")
	end

	connect(applyBtn.MouseButton1Click, applyText)
	connect(box.FocusLost, function(enterPressed)
		if enterPressed then applyText() end
	end)

	connect(resetBtn.MouseButton1Click, function()
		box.Text = ""
		setBorderColor(BorderStyle.default)
		refreshInfo()
		notify("Cor da borda resetada")
	end)

	-- Cores prontas
	local row = create("Frame", {
		Position = UDim2.new(0, 14, 0, 94),
		Size = UDim2.new(1, -28, 0, 28),
		BackgroundTransparency = 1,
		Parent = card,
	}, {
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}),
	})

	for _, preset in ipairs(BORDER_PRESETS) do
		local swatch = create("TextButton", {
			Size = UDim2.new(0, 28, 0, 28),
			BackgroundColor3 = preset,
			Text = "",
			AutoButtonColor = false,
			Parent = row,
		}, { corner(14), stroke(Theme.Border, 1, 0.2) })

		local swatchScale = create("UIScale", { Parent = swatch })

		connect(swatch.MouseEnter, function() tween(swatchScale, 0.12, { Scale = 1.18 }) end)
		connect(swatch.MouseLeave, function() tween(swatchScale, 0.12, { Scale = 1 }) end)
		connect(swatch.MouseButton1Click, function()
			setBorderColor(preset)
			box.Text = toHex(preset)
			refreshInfo()
		end)
	end
end

Toggles.borderAnim = makeToggle(configPage, "Borda animada", "Brilho girando na borda do painel", 5, function(state)
	BorderStyle.animated = state
	applyBorder(BorderStyle.color)
end)
Toggles.borderAnim.Set(true)

--------------------------------------------------------------------
-- ABA 5: MUSIC
--------------------------------------------------------------------
local musicPage = createTab("Music", 5)

makeSection(musicPage, "Acesso restrito", 1)
do
	local card = newCard(musicPage, 112, 2)
	makeLabel(card, "MUSIC LOCKED", UDim2.new(1, -28, 0, 24), UDim2.new(0, 14, 0, 16), Theme.AccentHover, Enum.Font.GothamBold, 16)
	makeLabel(card, "Esta aba está interditada na v4.5 Beta Test.", UDim2.new(1, -28, 0, 20), UDim2.new(0, 14, 0, 47), Theme.Text, Enum.Font.Gotham, 12)
	makeLabel(card, "As funções de música estão temporariamente indisponíveis.", UDim2.new(1, -28, 0, 18), UDim2.new(0, 14, 0, 72), Theme.SubText, Enum.Font.Gotham, 10)
end

--------------------------------------------------------------------
-- FECHAR / OCULTAR
--------------------------------------------------------------------
local function destroyHub()
	stopFly()
	setNoclip(false)
	setTrollMode(nil)
	setSpectate(false)
	closeSpectateWindow()
	setShiftLock(false)
	stopMusic()
	stopAntiCrash()
	if Potato.enabled then setPotato(false) end
	resetWalkSpeed()
	resetJumpPower()

	for _, c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(connections)

	tween(scale, 0.25, { Scale = 0.8 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.delay(0.27, function()
		gui:Destroy()
	end)
end

connect(closeBtn.MouseButton1Click, destroyHub)

-- Atalhos de edição para teclados de mobilador/emulador.
-- Ctrl+X e Ctrl+Z ficam intencionalmente fora desta implementação.
local leftCtrlDown, rightCtrlDown = false, false
local function getFocusedBox()
	local box = UserInputService:GetFocusedTextBox()
	if box then return box end

	-- Algumas versões do chat deixam o TextBox focado dentro do CoreGui.
	local ok, found = pcall(function()
		for _, d in ipairs(CoreGui:GetDescendants()) do
			if d:IsA("TextBox") and d:IsFocused() then return d end
		end
	end)
	return ok and found or nil
end

local function getSelection(box)
	local cursor = box.CursorPosition
	local anchor = box.SelectionStart
	if cursor < 1 then cursor = #box.Text + 1 end
	if anchor < 1 then return cursor, cursor end
	return math.min(cursor, anchor), math.max(cursor, anchor)
end

local function setClipboardText(value)
	local setter = setclipboard or toclipboard
	if type(setter) ~= "function" then return false end
	return pcall(setter, value)
end

local function getClipboardText()
	if type(getclipboard) ~= "function" then return nil end
	local ok, value = pcall(getclipboard)
	if ok and type(value) == "string" then return value end
	return nil
end

connect(UserInputService.InputBegan, function(input)
	if input.KeyCode == Enum.KeyCode.LeftControl then
		leftCtrlDown = true
		return
	elseif input.KeyCode == Enum.KeyCode.RightControl then
		rightCtrlDown = true
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end

	local box = getFocusedBox()
	if not box then return end

	local ctrl = leftCtrlDown or rightCtrlDown
		or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)

	if ctrl then
		if input.KeyCode == Enum.KeyCode.A then
			pcall(function()
				box.SelectionStart = 1
				box.CursorPosition = #box.Text + 1
			end)
		elseif input.KeyCode == Enum.KeyCode.C then
			local first, last = getSelection(box)
			if last > first then
				local selected = box.Text:sub(first, last - 1)
				if not setClipboardText(selected) then
					notify("Este executor não oferece cópia para a área de transferência", true)
				end
			end
		elseif input.KeyCode == Enum.KeyCode.V then
			local pasted = getClipboardText()
			if pasted then
				local first, last = getSelection(box)
				local before = box.Text:sub(1, first - 1)
				local after = box.Text:sub(last)
				local updated = before .. pasted .. after
				pcall(function()
					box.Text = updated
					local caret = #before + #pasted + 1
					box.SelectionStart = -1
					box.CursorPosition = caret
				end)
			else
				notify("Este executor não oferece leitura da área de transferência", true)
			end
		end
		return
	end

	-- Home/End: posiciona o cursor no começo/fim do campo.
	if input.KeyCode == Enum.KeyCode.Home then
		pcall(function()
			box.SelectionStart = -1
			box.CursorPosition = 1
		end)
	elseif input.KeyCode == Enum.KeyCode.End then
		pcall(function()
			box.SelectionStart = -1
			box.CursorPosition = #box.Text + 1
		end)
	end
end)

connect(UserInputService.InputEnded, function(input)
	if input.KeyCode == Enum.KeyCode.LeftControl then
		leftCtrlDown = false
	elseif input.KeyCode == Enum.KeyCode.RightControl then
		rightCtrlDown = false
	end
end)

connect(UserInputService.InputBegan, function(input, processed)
	-- Prioriza o Shift esquerdo antes do filtro de inputs processados.
	if input.KeyCode == Enum.KeyCode.LeftShift then
		if not UserInputService:GetFocusedTextBox() then
			setShiftLock(not State.shiftLock)
		end
		return
	end

	if processed then return end

	if input.KeyCode == Enum.KeyCode.RightControl then
		if bubble.Visible then
			restoreFromBubble()
		else
			main.Visible = not main.Visible
		end
	end
end)

--------------------------------------------------------------------
-- INICIAR
--------------------------------------------------------------------
selectTab("Rage Hub")

for name, tab in pairs(tabs) do
	connect(tab.button.MouseButton1Click, function()
		selectTab(name)
	end)
end

-- Anti Crash já começa ligado
startAntiCrash()

notify("Rageee Hub carregado")
