-- [[ MOTION CORE HDRX V3 — FULL EDITION + KEY VIP EXACT MATCH + HANGUS & KICK + RILIS & MAPS-VIP ]] --
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
if not player then
	repeat task.wait() until Players.LocalPlayer
	player = Players.LocalPlayer
end

local SCRIPT_TIER = "VIP"
local ONE_DAY_SECONDS = 86400
local WIB_OFFSET_SECONDS = 7 * 3600
local FOLDER_NAME = "MotionCoreHDRX"
local BIND_STORE_FILE = "MotionCoreHDRX_" .. SCRIPT_TIER .. "_KeyBind.json"

-- Koneksi ke repository GitHub yang sudah ada (tanpa membuat file JSON baru)
local REPO_CONFIG = {
	owner = "meliahdadang-blip",
	repo = "Skrip proyek",
	branch = "utama",
	v3ScriptFile = "Motion-v3.lua",
	configJsonFile = "config.json",
	mapsVipJsonFile = "maps-vip.json",
	fallbackReleaseTag = "", -- Isi tag rilis jika ingin download langsung tanpa API GitHub
	cacheBypass = true,
}

-- Harus sama persis dengan TIER_SECRETS["VIP"] di Key Generator
local VIP_TIER_SPEC = {
	id = "VIP",
	prefix = "HDRX-V",
	tierCode = "V09",
	secret = "HDRX_SECRET_VIP_7741_Z",
}

local function getGuiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end
	local cgOk = pcall(function()
		local _ = CoreGui:FindFirstChild("RobloxGui")
	end)
	if cgOk then
		return CoreGui
	end
	return player:WaitForChild("PlayerGui")
end

local function makeDraggable(frame, handle)
	local dragging = false
	local dragInput = nil
	local dragStart = nil
	local startPos = nil

	local function update(input)
		local delta = input.Position - dragStart
		frame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	handle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			update(input)
		end
	end)
end

------------------------------------------------------------------------
-- HELPER KONEKSI GITHUB (CONFIG.JSON, MAPS-VIP.JSON & RILIS)
------------------------------------------------------------------------
local function withCacheBuster(url)
	if not REPO_CONFIG.cacheBypass then return url end
	local sep = url:find("?") and "&" or "?"
	return url .. sep .. "t=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
end

local function fetchRemoteText(url)
	local targetUrl = withCacheBuster(url)
	local okGet, body = pcall(function()
		return game:HttpGet(targetUrl, true)
	end)
	if okGet and type(body) == "string" and #body > 0 then
		return true, body
	end

	local req = (syn and syn.request) or (http and http.request) or http_request or request
	if type(req) == "function" then
		local okReq, res = pcall(req, { Url = targetUrl, Method = "GET" })
		if okReq and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
			return true, res.Body
		end
	end

	return false, nil
end

local function fetchRepoJson(fileName)
	local encodedRepo = HttpService:UrlEncode(REPO_CONFIG.repo)
	local url = string.format(
		"https://raw.githubusercontent.com/%s/%s/%s/%s",
		REPO_CONFIG.owner,
		encodedRepo,
		REPO_CONFIG.branch,
		fileName
	)
	local ok, raw = fetchRemoteText(url)
	if not ok or type(raw) ~= "string" then return nil end

	local decOk, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	return decOk and decoded or nil
end

local function fetchReleaseAssetMap()
	local assetMap = {} -- [fileName] = browser_download_url
	local encodedRepo = HttpService:UrlEncode(REPO_CONFIG.repo)
	local apiUrl = string.format(
		"https://api.github.com/repos/%s/%s/releases",
		REPO_CONFIG.owner,
		encodedRepo
	)
	local ok, rawApi = fetchRemoteText(apiUrl)
	if ok and type(rawApi) == "string" then
		local decOk, releases = pcall(function()
			return HttpService:JSONDecode(rawApi)
		end)
		if decOk and type(releases) == "table" then
			for _, rel in ipairs(releases) do
				if type(rel) == "table" and type(rel.assets) == "table" then
					for _, asset in ipairs(rel.assets) do
						if type(asset) == "table" and type(asset.name) == "string" and type(asset.browser_download_url) == "string" then
							assetMap[asset.name] = asset.browser_download_url
						end
					end
				end
			end
		end
	end
	return assetMap
end

local function resolveVipAssetDownloadUrl(fileName, assetMap)
	if type(assetMap) == "table" and type(assetMap[fileName]) == "string" then
		return assetMap[fileName]
	end
	if REPO_CONFIG.fallbackReleaseTag ~= "" then
		local encodedRepo = HttpService:UrlEncode(REPO_CONFIG.repo)
		local encodedFile = HttpService:UrlEncode(fileName)
		return string.format(
			"https://github.com/%s/%s/releases/download/%s/%s",
			REPO_CONFIG.owner,
			encodedRepo,
			REPO_CONFIG.fallbackReleaseTag,
			encodedFile
		)
	end
	return nil
end

local function downloadVipReleaseJson(fileName, assetMap, saveLocal)
	local dlUrl = resolveVipAssetDownloadUrl(fileName, assetMap)
	if not dlUrl then
		return nil, "Link rilis untuk [" .. tostring(fileName) .. "] belum ditemukan."
	end

	local ok, rawJson = fetchRemoteText(dlUrl)
	if not ok or type(rawJson) ~= "string" then
		return nil, "Gagal mengunduh [" .. tostring(fileName) .. "] dari rilis."
	end

	local decOk, decoded = pcall(function()
		return HttpService:JSONDecode(rawJson)
	end)
	if not decOk or type(decoded) ~= "table" then
		return nil, "Format JSON tidak valid pada [" .. tostring(fileName) .. "]."
	end

	if saveLocal and type(writefile) == "function" then
		if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder(FOLDER_NAME) then
			pcall(makefolder, FOLDER_NAME)
		end
		pcall(writefile, FOLDER_NAME .. "/" .. fileName, rawJson)
	end

	return decoded, nil
end

------------------------------------------------------------------------
-- 0. WAKTU, EXACT KEY MATCH VIP, AUTO-BIND USERID, HANGUS & KICK
------------------------------------------------------------------------
local function parseHttpDateToEpoch(dateHeader)
	if type(dateHeader) ~= "string" then return nil end
	local months = {
		Jan = 1, Feb = 2, Mar = 3, Apr = 4, May = 5, Jun = 6,
		Jul = 7, Aug = 8, Sep = 9, Oct = 10, Nov = 11, Dec = 12
	}
	local day, monStr, year, hour, min, sec =
		dateHeader:match("^%a+,%s+(%d+)%s+(%a+)%s+(%d+)%s+(%d+):(%d+):(%d+)%s+GMT")
	local mon = months[monStr]
	if day and mon and year and hour and min and sec then
		return os.time({
			year = tonumber(year),
			month = mon,
			day = tonumber(day),
			hour = tonumber(hour),
			min = tonumber(min),
			sec = tonumber(sec),
		})
	end
	return nil
end

local function getTrustedUnixTime()
	local req = (syn and syn.request) or (http and http.request) or http_request or request
	if type(req) == "function" then
		local ok, res = pcall(req, {
			Url = "https://www.google.com",
			Method = "HEAD",
		})
		if ok and type(res) == "table" and type(res.Headers) == "table" then
			local dateVal = res.Headers.Date or res.Headers.date
			local parsed = parseHttpDateToEpoch(dateVal)
			if parsed then
				return parsed
			end
		end
	end

	local wtOk, wtRes = pcall(function()
		return HttpService:JSONDecode(HttpService:GetAsync("https://worldtimeapi.org/api/timezone/Etc/UTC"))
	end)
	if wtOk and type(wtRes) == "table" and type(wtRes.unixtime) == "number" then
		return wtRes.unixtime
	end

	return os.time()
end

local function formatHMS(sec)
	local clamped = math.max(0, math.floor(sec or 0))
	local h = math.floor(clamped / 3600)
	local m = math.floor((clamped % 3600) / 60)
	local s = clamped % 60
	return string.format("%02d:%02d:%02d", h, m, s)
end

local function formatWIB(unixSec)
	local wibEpoch = math.floor(unixSec or 0) + WIB_OFFSET_SECONDS
	local ok, formatted = pcall(function()
		return os.date("!%Y-%m-%d %H:%M:%S WIB", wibEpoch)
	end)
	if ok and type(formatted) == "string" then
		return formatted
	end
	return tostring(unixSec)
end

local function resolveUsernameByUid(uid)
	if not uid or uid <= 0 then return "Unknown" end
	if uid == player.UserId then
		return "@" .. player.Name
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(uid)
	end)
	if ok and type(name) == "string" and name ~= "" then
		return "@" .. name
	end
	return "UID:" .. tostring(uid)
end

local function computeTierSignature(secret, tierCode, uidPart, durLabel, nonce, expiresAt, length)
	local payload = table.concat({
		tostring(secret),
		tostring(tierCode),
		tostring(uidPart),
		tostring(durLabel),
		tostring(nonce),
		tostring(expiresAt),
	}, "|")

	local h1 = 2166136261
	local h2 = 1442695041
	for i = 1, #payload do
		local b = string.byte(payload, i)
		h1 = (h1 * 16777619 + b + i * 13) % 4294967296
		h2 = (h2 * 1103515245 + b * 31 + i * 29) % 2147483647
	end

	local alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	local sig = {}
	for idx = 1, (length or 8) do
		local mix = (h1 + h2 * idx + idx * 97) % #alphabet + 1
		sig[idx] = alphabet:sub(mix, mix)
		h1 = (h1 * 131 + idx * 17) % 4294967296
		h2 = (h2 * 137 + idx * 23) % 2147483647
	end
	return table.concat(sig)
end

local function parseAndVerifyExactVipKey(rawInput)
	if type(rawInput) ~= "string" then
		return nil, "Masukkan Key VIP terlebih dahulu."
	end

	local cleaned = rawInput:gsub("%s+", ""):upper()
	if cleaned == "" then
		return nil, "Key VIP tidak boleh kosong."
	end

	-- Format: PREFIX-TIERCODE-UID-DUR-NONCE-SIG-EXP<UNIX>
	local p1, p2, tierCode, uidPart, durLabel, nonce, sig, expStr =
		cleaned:match("^([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-EXP(%d+)$")

	if not p1 then
		return nil, "Format key VIP tidak valid atau ada karakter yang diubah."
	end

	local fullPrefix = p1 .. "-" .. p2
	if fullPrefix ~= VIP_TIER_SPEC.prefix or tierCode ~= VIP_TIER_SPEC.tierCode then
		return nil, "Key ini bukan Key VIP! Key FREE tidak dapat digunakan di menu VIP."
	end

	local expNum = tonumber(expStr)
	if not expNum or expNum <= 0 then
		return nil, "Timestamp EXP pada Key VIP tidak valid."
	end

	local expectedSig = computeTierSignature(
		VIP_TIER_SPEC.secret,
		tierCode,
		uidPart,
		durLabel,
		nonce,
		expNum,
		8
	)

	if sig ~= expectedSig then
		return nil, "Key VIP tidak cocok (ada perubahan 1 huruf/angka)! Menu ditolak."
	end

	local canonical = string.format(
		"%s-%s-%s-%s-%s-%s-EXP%d",
		VIP_TIER_SPEC.prefix,
		VIP_TIER_SPEC.tierCode,
		uidPart,
		durLabel,
		nonce,
		expectedSig,
		expNum
	)

	if cleaned ~= canonical then
		return nil, "Key VIP tidak persis dengan hasil generator! Menu ditolak."
	end

	return {
		key = canonical,
		uidPart = uidPart,
		durLabel = durLabel,
		expiresAt = expNum,
	}, nil
end

local sessionStore = {}
local activeKey = nil
local activeExpiresAt = nil
local activeBoundUid = nil
local trialExpired = false

local function loadKeyStore()
	if type(isfile) == "function" and type(readfile) == "function" and isfile(BIND_STORE_FILE) then
		local ok, raw = pcall(readfile, BIND_STORE_FILE)
		if ok and type(raw) == "string" then
			local decOk, data = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if decOk and type(data) == "table" then
				return data
			end
		end
	end
	return {}
end

local function saveKeyStore(tbl)
	if type(writefile) == "function" then
		local encOk, encoded = pcall(function()
			return HttpService:JSONEncode(tbl)
		end)
		if encOk and encoded then
			pcall(writefile, BIND_STORE_FILE, encoded)
		end
	end
end

local function markKeyBurned(key, expAt, uid)
	if type(key) ~= "string" or key == "" then return end
	local persisted = loadKeyStore()
	local prev = type(persisted[key]) == "table" and persisted[key] or {}
	local record = {
		user_id = uid or prev.user_id or player.UserId,
		expires_at = expAt or prev.expires_at or os.time(),
		burned = true,
	}
	persisted[key] = record
	sessionStore[key] = record
	saveKeyStore(persisted)
end

local function kickPlayer(message)
	pcall(function()
		player:Kick(message or "\n[HDRX VIP Security]\nWaktu trial habis. Key hangus, silakan ambil key baru.")
	end)
end

-- Mengembalikan: (isValid, key, expiresAt, boundUid, reasonText)
local function activateAndValidateKey(rawInput)
	local parsed, errMsg = parseAndVerifyExactVipKey(rawInput)
	if not parsed then
		return false, nil, nil, nil, errMsg
	end

	local key = parsed.key
	local persisted = loadKeyStore()
	local rec = sessionStore[key] or persisted[key]
	if type(rec) == "number" then
		rec = { user_id = rec }
	end

	if type(rec) == "table" and rec.burned == true then
		return false, key, rec.expires_at, rec.user_id, "Key VIP ini sudah HANGUS/TERPAKAI. Ambil key baru."
	end

	local now = getTrustedUnixTime()
	local expiresAt = parsed.expiresAt
	local remaining = expiresAt - now

	if remaining <= 0 then
		markKeyBurned(key, expiresAt, type(rec) == "table" and rec.user_id or nil)
		return false, key, expiresAt, type(rec) == "table" and rec.user_id or nil, "Waktu key VIP habis! Key HANGUS, ambil key baru."
	end

	local currentUid = player.UserId
	if parsed.uidPart ~= "ANY" then
		local targetUid = tonumber(parsed.uidPart)
		if targetUid and targetUid ~= currentUid then
			return false, key, expiresAt, targetUid, "Key VIP khusus UID " .. tostring(targetUid) .. " (" .. resolveUsernameByUid(targetUid) .. ")."
		end
	end

	local boundUid = type(rec) == "table" and tonumber(rec.user_id) or nil
	if boundUid then
		if boundUid ~= currentUid then
			return false, key, expiresAt, boundUid, "Key VIP terkunci ke UID " .. tostring(boundUid) .. " (" .. resolveUsernameByUid(boundUid) .. ")."
		end
	else
		boundUid = currentUid
	end

	local updatedRec = {
		user_id = boundUid,
		expires_at = expiresAt,
		burned = false,
	}
	sessionStore[key] = updatedRec
	persisted[key] = updatedRec
	saveKeyStore(persisted)

	getgenv().HDRX_SESSION_AUTH = {
		key = key,
		expiresAt = expiresAt,
		boundUid = boundUid,
		tier = SCRIPT_TIER,
	}

	return true, key, expiresAt, boundUid, "[VIP] Aktif @" .. player.Name .. " (" .. tostring(currentUid) .. ") | Sisa: " .. formatHMS(remaining)
end

------------------------------------------------------------------------
-- 1. MENU INPUT KEY VIP (EXACT MATCH / AUTO-BIND USERID PERTAMA)
------------------------------------------------------------------------
local function showKeyInputGate(onSuccess)
	local auth = getgenv().HDRX_SESSION_AUTH
	if type(auth) == "table" and type(auth.expiresAt) == "number" and type(auth.key) == "string" then
		local okExisting, key, exp, boundUid = activateAndValidateKey(auth.key)
		if okExisting then
			activeKey = key
			activeExpiresAt = exp
			activeBoundUid = boundUid
			onSuccess()
			return
		end
	end

	local guiParent = getGuiParent()
	local existing = guiParent:FindFirstChild("HDRX_KeyInputGui")
	if existing then existing:Destroy() end

	local keyGui = Instance.new("ScreenGui")
	keyGui.Name = "HDRX_KeyInputGui"
	keyGui.ResetOnSpawn = false
	keyGui.IgnoreGuiInset = true
	keyGui.DisplayOrder = 999999
	keyGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	keyGui.Parent = guiParent

	local boxFrame = Instance.new("Frame")
	boxFrame.Size = UDim2.new(0, 268, 0, 158)
	boxFrame.Position = UDim2.new(0.5, -134, 0.34, 0)
	boxFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
	boxFrame.BorderSizePixel = 0
	boxFrame.Active = true
	boxFrame.Parent = keyGui
	Instance.new("UICorner", boxFrame).CornerRadius = UDim.new(0, 10)
	makeDraggable(boxFrame, boxFrame)

	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(114, 9, 183)
	stroke.Parent = boxFrame

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -20, 0, 24)
	header.Position = UDim2.new(0, 10, 0, 6)
	header.BackgroundTransparency = 1
	header.Text = "INPUT KEY VIP (EXACT MATCH / 1 UID)"
	header.TextColor3 = Color3.fromRGB(255, 255, 255)
	header.Font = Enum.Font.GothamBold
	header.TextSize = 10
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = boxFrame

	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -20, 0, 30)
	input.Position = UDim2.new(0, 10, 0, 34)
	input.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	input.PlaceholderText = "Paste Key VIP persis di sini..."
	input.Text = ""
	input.TextColor3 = Color3.fromRGB(255, 255, 255)
	input.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
	input.Font = Enum.Font.Gotham
	input.TextSize = 9
	input.ClearTextOnFocus = false
	input.Parent = boxFrame
	Instance.new("UICorner", input).CornerRadius = UDim.new(0, 6)

	local btnSubmit = Instance.new("TextButton")
	btnSubmit.Size = UDim2.new(1, -20, 0, 30)
	btnSubmit.Position = UDim2.new(0, 10, 0, 72)
	btnSubmit.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
	btnSubmit.Text = "AKTIFKAN & BUKA SCRIPT VIP"
	btnSubmit.TextColor3 = Color3.fromRGB(15, 15, 20)
	btnSubmit.Font = Enum.Font.GothamBold
	btnSubmit.TextSize = 9
	btnSubmit.BorderSizePixel = 0
	btnSubmit.Parent = boxFrame
	Instance.new("UICorner", btnSubmit).CornerRadius = UDim.new(0, 6)

	local msgLbl = Instance.new("TextLabel")
	msgLbl.Size = UDim2.new(1, -20, 0, 40)
	msgLbl.Position = UDim2.new(0, 10, 0, 108)
	msgLbl.BackgroundTransparency = 1
	msgLbl.Text = "@" .. player.Name .. " | UID: " .. tostring(player.UserId) .. " [VIP]"
	msgLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
	msgLbl.Font = Enum.Font.Gotham
	msgLbl.TextSize = 8
	msgLbl.TextWrapped = true
	msgLbl.Parent = boxFrame

	btnSubmit.MouseButton1Click:Connect(function()
		local valid, key, exp, boundUid, reason = activateAndValidateKey(input.Text)
		if valid then
			activeKey = key
			activeExpiresAt = exp
			activeBoundUid = boundUid
			keyGui:Destroy()
			onSuccess()
		else
			msgLbl.Text = reason
			msgLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
			if reason:find("HANGUS") or reason:find("habis") then
				task.wait(0.8)
				keyGui:Destroy()
				kickPlayer("\n[HDRX VIP Security]\n" .. reason)
			end
		end
	end)
end

------------------------------------------------------------------------
-- 2. SCRIPT UTAMA MOTION CORE HDRX V3 (LOAD KLIK + COUNTDOWN + KICK)
------------------------------------------------------------------------
local function startMotionCoreV3()
	if makefolder and isfolder and not isfolder(FOLDER_NAME) then
		pcall(makefolder, FOLDER_NAME)
	end

	local repoConfig = fetchRepoJson(REPO_CONFIG.configJsonFile)
	local releaseAssetMap = {}

	local character = player.Character or player.CharacterAdded:Wait()
	local rootPart = character:WaitForChild("HumanoidRootPart")
	local humanoid = character:WaitForChild("Humanoid")

	local recordingSlots = {}
	local activeSlotIndex = 1
	local recordedData = {}
	local visualParts = {}

	local isRecording = false
	local isPlaying = false
	local isPaused = false
	local isRollingBack = false
	local isLoopActive = false
	local isFixRunActive = false
	local currentReplayIndex = 1
	local currentReplaySource = {}
	local floatIndex = 1

	local isPatching = false
	local patchStartIndex = 1
	local patcholdData = {}

	local MOVEMENT_THRESHOLD = 0.8
	local MIN_RECORD_DISTANCE = 0.15
	local OBSTACLE_COLOR = Color3.fromRGB(255, 38, 38)
	local averageHorizontalSpeed = 16

	local HABEG_REPLAY_SPEED = (type(repoConfig) == "table" and tonumber(repoConfig.habeg_speed)) or 1.15
	local showRoute = true

	local screenGui
	local trialLabel
	local infoLabel
	local heartbeatConn
	local renderConn
	local recordLoopConn

	local function getRemainingSeconds()
		if type(activeExpiresAt) ~= "number" then return 0 end
		return activeExpiresAt - getTrustedUnixTime()
	end

	local function clearVisualRoute()
		for _, part in ipairs(visualParts) do
			if part and part.Parent then part:Destroy() end
		end
		visualParts = {}
	end

	local function enforceTrialOrKick()
		if trialExpired then return true end
		local rem = getRemainingSeconds()
		if trialLabel then
			trialLabel.Text = "[VIP] Sisa: " .. formatHMS(rem)
		end
		if rem <= 0 then
			trialExpired = true
			isRecording = false
			isPlaying = false
			isPaused = false
			isRollingBack = false
			isPatching = false
			isLoopActive = false
			isFixRunActive = false
			clearVisualRoute()
			pcall(function()
				if humanoid then humanoid.WalkSpeed = 16 end
			end)
			markKeyBurned(activeKey, activeExpiresAt, activeBoundUid)
			if recordLoopConn then recordLoopConn:Disconnect() end
			if heartbeatConn then heartbeatConn:Disconnect() end
			if renderConn then renderConn:Disconnect() end
			if screenGui and screenGui.Parent then screenGui:Destroy() end
			kickPlayer("\n[HDRX VIP Security]\nWaktu key VIP telah habis.\nKey sudah HANGUS dan tidak bisa dipakai lagi, silakan ambil key baru.")
			return true
		end
		return false
	end

	if enforceTrialOrKick() then return end

	local function serializeSlots(slots)
		local exportPackage = {}
		for _, sData in ipairs(slots) do
			local slotData = {}
			for _, frameData in ipairs(sData) do
				table.insert(slotData, {
					CFrame = {frameData.CFrame:GetComponents()},
					Position = {frameData.Position.X, frameData.Position.Y, frameData.Position.Z},
					RawVelocity = {frameData.RawVelocity.X, frameData.RawVelocity.Y, frameData.RawVelocity.Z},
					CurrentState = frameData.CurrentState.Value
				})
			end
			table.insert(exportPackage, slotData)
		end
		return HttpService:JSONEncode(exportPackage)
	end

	local function triggerBasecampReset()
		local playerGui = player:FindFirstChild("PlayerGui")
		if not playerGui then return end

		local function simulateClick(btn)
			pcall(function()
				if firesignal then
					pcall(function() firesignal(btn.Activated) end)
					pcall(function() firesignal(btn.MouseButton1Click) end)
				end
				btn.Activated:Fire()
				btn.MouseButton1Click:Fire()

				local pos = btn.AbsolutePosition
				local size = btn.AbsoluteSize
				if size.X > 0 and size.Y > 0 then
					local x = pos.X + (size.X / 2)
					local y = pos.Y + (size.Y / 2)
					pcall(function()
						VirtualInputManager:SendMouseButtonEvent(x, y, 0, true, game, 1)
						task.wait(0.05)
						VirtualInputManager:SendMouseButtonEvent(x, y, 0, false, game, 1)
					end)
				end
			end)
		end

		for _, guiObj in ipairs(playerGui:GetDescendants()) do
			if (guiObj:IsA("TextButton") or guiObj:IsA("ImageButton")) and guiObj.Visible then
				local name = string.lower(guiObj.Name)
				local text = guiObj:IsA("TextButton") and string.lower(guiObj.Text) or ""
				local parent = guiObj.Parent and string.lower(guiObj.Parent.Name) or ""

				if string.find(name, "reset") or string.find(name, "checkpoint") or string.find(name, "cp") or string.find(name, "bc") or string.find(name, "spawn") or string.find(name, "home") or string.find(text, "reset") or string.find(parent, "reset") or string.find(parent, "checkpoint") then
					simulateClick(guiObj)
				end
			end
		end

		task.wait(0.3)

		for _, guiObj in ipairs(playerGui:GetDescendants()) do
			if guiObj:IsA("TextButton") and guiObj.Visible then
				local text = string.lower(guiObj.Text)
				if string.find(text, "reset") or string.find(text, "ya") or string.find(text, "yes") or string.find(text, "ok") or string.find(text, "confirm") or string.find(text, "konfirmasi") then
					simulateClick(guiObj)
				end
			end
		end
	end

	local function getSpeedColor(speed)
		if speed < 8 then
			return Color3.fromRGB(0, 180, 216)
		elseif speed < 18 then
			return Color3.fromRGB(0, 255, 127)
		elseif speed < 28 then
			return Color3.fromRGB(255, 214, 10)
		else
			return Color3.fromRGB(255, 0, 110)
		end
	end

	local function drawRouteSegment(posA, posB, speed, isObstacle)
		local distance = (posA - posB).Magnitude
		if distance < 0.05 then return end

		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.Size = Vector3.new(0.25, 0.25, distance)
		p.CFrame = CFrame.lookAt(posA:Lerp(posB, 0.5), posB)
		p.Color = isObstacle and OBSTACLE_COLOR or getSpeedColor(speed)
		p.Material = Enum.Material.Neon
		p.Transparency = showRoute and 0.25 or 1
		p.Parent = workspace
		table.insert(visualParts, p)
		return p
	end

	local function filterAndSmoothData(targetData)
		if #targetData < 2 then return end
		for i = 2, #targetData - 1 do
			local prev = targetData[i-1]
			local curr = targetData[i]
			local nextFrame = targetData[i+1]
			curr.RawVelocity = (prev.RawVelocity + curr.RawVelocity + nextFrame.RawVelocity) / 3
		end
	end

	local function runRouteAndSpeedAnalysis(targetData)
		local data = targetData or recordedData
		if #data < 2 then return end
		clearVisualRoute()
		filterAndSmoothData(data)

		local totalHorizontalSpeed = 0
		local speedSampleCount = 0

		for i = 1, #data - 1 do
			local currentFrame = data[i]
			local nextFrame = data[i+1]

			local hVelocity = Vector3.new(currentFrame.RawVelocity.X, 0, currentFrame.RawVelocity.Z)
			local currentSpeed = hVelocity.Magnitude

			if currentSpeed > MOVEMENT_THRESHOLD then
				totalHorizontalSpeed = totalHorizontalSpeed + currentSpeed
				speedSampleCount = speedSampleCount + 1
			end

			local part = drawRouteSegment(currentFrame.Position, nextFrame.Position, currentSpeed, false)
			currentFrame.VisualPart = part
		end

		if speedSampleCount > 0 then
			averageHorizontalSpeed = totalHorizontalSpeed / speedSampleCount
		else
			averageHorizontalSpeed = 16
		end
	end

	local function findNearestFrameIndex(sourceData)
		if not rootPart or #sourceData == 0 then return 1 end

		local currentPos = rootPart.Position
		local nearestIdx = 1
		local minDistance = math.huge

		for i, frameData in ipairs(sourceData) do
			local dist = (frameData.Position - currentPos).Magnitude
			if dist < minDistance then
				minDistance = dist
				nearestIdx = i
			end
		end

		return nearestIdx
	end

	local guiParent = getGuiParent()
	local existingMain = guiParent:FindFirstChild("MotionCoreHDRX_SmartV3")
	if existingMain then existingMain:Destroy() end

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "MotionCoreHDRX_SmartV3"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 999999
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = guiParent

	local mainFrame = Instance.new("Frame")
	mainFrame.Size = UDim2.new(0, 420, 0, 310)
	mainFrame.Position = UDim2.new(0.5, -210, 0.25, 0)
	mainFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	mainFrame.BorderSizePixel = 0
	mainFrame.Active = true
	mainFrame.Parent = screenGui
	Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

	local neonStroke = Instance.new("UIStroke")
	neonStroke.Thickness = 3
	neonStroke.Transparency = 0.15
	neonStroke.Parent = mainFrame

	local topBar = Instance.new("Frame")
	topBar.Size = UDim2.new(1, 0, 0, 32)
	topBar.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
	topBar.BorderSizePixel = 0
	topBar.Active = true
	topBar.Parent = mainFrame
	Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 10)
	makeDraggable(mainFrame, topBar)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.65, 0, 1, 0)
	title.Position = UDim2.new(0, 12, 0, 0)
	title.Text = "MOTION CORE HDRX V3 — VIP EDITION"
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 10
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.BackgroundTransparency = 1
	title.Parent = topBar

	local btnHide = Instance.new("TextButton")
	btnHide.Size = UDim2.new(0, 28, 0, 22)
	btnHide.Position = UDim2.new(1, -62, 0, 5)
	btnHide.BackgroundColor3 = Color3.fromRGB(74, 78, 105)
	btnHide.Text = "—"
	btnHide.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnHide.Font = Enum.Font.GothamBold
	btnHide.TextSize = 11
	btnHide.BorderSizePixel = 0
	btnHide.Parent = topBar
	Instance.new("UICorner", btnHide).CornerRadius = UDim.new(0, 4)

	local btnClose = Instance.new("TextButton")
	btnClose.Size = UDim2.new(0, 28, 0, 22)
	btnClose.Position = UDim2.new(1, -31, 0, 5)
	btnClose.BackgroundColor3 = Color3.fromRGB(217, 4, 41)
	btnClose.Text = "✕"
	btnClose.TextColor3 = Color3.fromRGB(255, 255, 255)
	btnClose.Font = Enum.Font.GothamBold
	btnClose.TextSize = 10
	btnClose.BorderSizePixel = 0
	btnClose.Parent = topBar
	Instance.new("UICorner", btnClose).CornerRadius = UDim.new(0, 4)

	local restoreBtn = Instance.new("TextButton")
	restoreBtn.Size = UDim2.new(0, 126, 0, 30)
	restoreBtn.Position = UDim2.new(0, 10, 0.1, 0)
	restoreBtn.BackgroundColor3 = Color3.fromRGB(114, 9, 183)
	restoreBtn.Text = "HDRX VIP MENU"
	restoreBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	restoreBtn.Font = Enum.Font.GothamBold
	restoreBtn.TextSize = 10
	restoreBtn.BorderSizePixel = 0
	restoreBtn.Visible = false
	restoreBtn.Parent = screenGui
	Instance.new("UICorner", restoreBtn).CornerRadius = UDim.new(0, 8)
	makeDraggable(restoreBtn, restoreBtn)

	local sidebar = Instance.new("Frame")
	sidebar.Size = UDim2.new(0, 110, 1, -38)
	sidebar.Position = UDim2.new(0, 5, 0, 35)
	sidebar.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
	sidebar.BorderSizePixel = 0
	sidebar.Parent = mainFrame
	Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 8)

	local function createTabBtn(text, yPos)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, 100, 0, 28)
		btn.Position = UDim2.new(0, 5, 0, yPos)
		btn.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
		btn.Text = text
		btn.TextColor3 = Color3.fromRGB(200, 200, 200)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 9
		btn.BorderSizePixel = 0
		btn.Parent = sidebar
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
		return btn
	end

	local tabBtnRecord = createTabBtn("REKAMAN", 6)
	local tabBtnFiles  = createTabBtn("SAVE & LOAD", 38)
	local tabBtnConfig = createTabBtn("PENGATURAN", 70)

	trialLabel = Instance.new("TextLabel")
	trialLabel.Size = UDim2.new(0, 100, 0, 24)
	trialLabel.Position = UDim2.new(0, 5, 1, -30)
	trialLabel.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
	trialLabel.Text = "[VIP] Sisa: " .. formatHMS(getRemainingSeconds())
	trialLabel.TextColor3 = Color3.fromRGB(255, 183, 3)
	trialLabel.Font = Enum.Font.GothamBold
	trialLabel.TextSize = 8
	trialLabel.Parent = sidebar
	Instance.new("UICorner", trialLabel).CornerRadius = UDim.new(0, 6)

	local contentContainer = Instance.new("Frame")
	contentContainer.Size = UDim2.new(1, -125, 1, -38)
	contentContainer.Position = UDim2.new(0, 120, 0, 35)
	contentContainer.BackgroundTransparency = 1
	contentContainer.Parent = mainFrame

	local function createScrollTab(canvasHeight)
		local scroll = Instance.new("ScrollingFrame")
		scroll.Size = UDim2.new(1, 0, 1, 0)
		scroll.BackgroundTransparency = 1
		scroll.BorderSizePixel = 0
		scroll.ScrollBarThickness = 5
		scroll.CanvasSize = UDim2.new(1, 0, 0, canvasHeight or 460)
		scroll.ScrollingDirection = Enum.ScrollingDirection.Y
		scroll.ScrollBarImageColor3 = Color3.fromRGB(114, 9, 183)
		scroll.Visible = false
		scroll.Parent = contentContainer
		return scroll
	end

	local tabRecordPage = createScrollTab(270)
	local tabFilesPage  = createScrollTab(365)
	local tabConfigPage = createScrollTab(210)

	tabRecordPage.Visible = true
	tabBtnRecord.BackgroundColor3 = Color3.fromRGB(114, 9, 183)
	tabBtnRecord.TextColor3 = Color3.fromRGB(255, 255, 255)

	local function switchTab(activeBtn, activePage)
		for _, btn in ipairs({tabBtnRecord, tabBtnFiles, tabBtnConfig}) do
			btn.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
			btn.TextColor3 = Color3.fromRGB(200, 200, 200)
		end
		for _, page in ipairs({tabRecordPage, tabFilesPage, tabConfigPage}) do page.Visible = false end
		activeBtn.BackgroundColor3 = Color3.fromRGB(114, 9, 183)
		activeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		activePage.Visible = true
	end

	tabBtnRecord.MouseButton1Click:Connect(function() switchTab(tabBtnRecord, tabRecordPage) end)
	tabBtnFiles.MouseButton1Click:Connect(function() switchTab(tabBtnFiles, tabFilesPage) end)
	tabBtnConfig.MouseButton1Click:Connect(function() switchTab(tabBtnConfig, tabConfigPage) end)

	local function createContentBtn(parent, text, color, yPos, xPos, width, height)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(0, width or 135, 0, height or 26)
		btn.Position = UDim2.new(0, xPos or 5, 0, yPos)
		btn.BackgroundColor3 = color
		btn.Text = text
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 9
		btn.BorderSizePixel = 0
		btn.Parent = parent
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
		return btn
	end

	-- TAB 1: REKAMAN
	local btnRecord        = createContentBtn(tabRecordPage, "RECORD GERAKAN", Color3.fromRGB(239, 71, 111), 5, 5, 250)
	local btnStop          = createContentBtn(tabRecordPage, "STOP & STABILKAN", Color3.fromRGB(244, 162, 97), 36, 5, 250)
	local btnPlay          = createContentBtn(tabRecordPage, "PUTAR SEAMLESS", Color3.fromRGB(6, 214, 160), 67, 5, 120)
	local btnPause         = createContentBtn(tabRecordPage, "PAUSE / RESUME", Color3.fromRGB(255, 183, 3), 67, 130, 125)
	local btnStepBack      = createContentBtn(tabRecordPage, "INSTANT STEP-BACK", Color3.fromRGB(0, 180, 216), 98, 5, 250)
	local btnPatch         = createContentBtn(tabRecordPage, "PATCH RUTE (TIMPA SEBAGIAN)", Color3.fromRGB(247, 127, 0), 129, 5, 250)
	local btnMirage        = createContentBtn(tabRecordPage, "MIRAGE: GABUNG ALL & PUTAR", Color3.fromRGB(114, 9, 183), 160, 5, 250, 30)
	local btnFixRun        = createContentBtn(tabRecordPage, "FIX RUN: [OFF]", Color3.fromRGB(60, 60, 75), 194, 5, 120)
	local btnLoop          = createContentBtn(tabRecordPage, "LOOP: [OFF]", Color3.fromRGB(60, 60, 75), 194, 130, 125)
	local btnTeleportStart = createContentBtn(tabRecordPage, "TELEPORT TITIK AWAL", Color3.fromRGB(67, 137, 238), 225, 5, 250)

	-- TAB 2: SAVE & LOAD + MAPS-VIP.JSON & RILIS
	local slotLabel = Instance.new("TextLabel")
	slotLabel.Size = UDim2.new(0, 250, 0, 18)
	slotLabel.Position = UDim2.new(0, 5, 0, 5)
	slotLabel.Text = "SLOT AKTIF: 1 / 1 TOTAL"
	slotLabel.TextColor3 = Color3.fromRGB(0, 255, 127)
	slotLabel.Font = Enum.Font.GothamBold
	slotLabel.TextSize = 9
	slotLabel.BackgroundTransparency = 1
	slotLabel.TextXAlignment = Enum.TextXAlignment.Left
	slotLabel.Parent = tabFilesPage

	local btnAddSlot  = createContentBtn(tabFilesPage, "TAMBAH SLOT", Color3.fromRGB(67, 97, 238), 26, 5, 120)
	local btnNextSlot = createContentBtn(tabFilesPage, "GANTI SLOT", Color3.fromRGB(72, 149, 239), 26, 130, 125)
	local btnDelSlot  = createContentBtn(tabFilesPage, "HAPUS SLOT", Color3.fromRGB(217, 4, 41), 57, 5, 250)

	local fileListFrame = Instance.new("ScrollingFrame")
	fileListFrame.Size = UDim2.new(0, 250, 0, 76)
	fileListFrame.Position = UDim2.new(0, 5, 0, 88)
	fileListFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
	fileListFrame.BorderSizePixel = 0
	fileListFrame.CanvasSize = UDim2.new(1, 0, 0, 0)
	fileListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	fileListFrame.ScrollBarThickness = 4
	fileListFrame.ScrollingDirection = Enum.ScrollingDirection.Y
	fileListFrame.Parent = tabFilesPage
	Instance.new("UICorner", fileListFrame).CornerRadius = UDim.new(0, 5)

	local fileListLayout = Instance.new("UIListLayout")
	fileListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	fileListLayout.Padding = UDim.new(0, 3)
	fileListLayout.Parent = fileListFrame

	local fileListPad = Instance.new("UIPadding")
	fileListPad.PaddingTop = UDim.new(0, 3)
	fileListPad.PaddingBottom = UDim.new(0, 3)
	fileListPad.PaddingLeft = UDim.new(0, 3)
	fileListPad.PaddingRight = UDim.new(0, 3)
	fileListPad.Parent = fileListFrame

	local btnRefreshFiles = createContentBtn(tabFilesPage, "REFRESH FILE LIST", Color3.fromRGB(58, 12, 163), 167, 5, 250, 20)

	local inputBox = Instance.new("TextBox")
	inputBox.Size = UDim2.new(0, 250, 0, 26)
	inputBox.Position = UDim2.new(0, 5, 0, 191)
	inputBox.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
	inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	inputBox.PlaceholderText = "Nama File (Save/Manual) / Kode Share..."
	inputBox.Text = ""
	inputBox.Font = Enum.Font.Gotham
	inputBox.TextSize = 9
	inputBox.ClearTextOnFocus = false
	inputBox.Parent = tabFilesPage
	Instance.new("UICorner", inputBox).CornerRadius = UDim.new(0, 5)

	local btnSaveFile = createContentBtn(tabFilesPage, "SIMPAN FILE JSON", Color3.fromRGB(56, 102, 65), 222, 5, 120)
	local btnLoadFile = createContentBtn(tabFilesPage, "MUAT FILE JSON", Color3.fromRGB(112, 224, 0), 222, 130, 125)
	local btnShare    = createContentBtn(tabFilesPage, "SALIN SHARE CODE", Color3.fromRGB(247, 127, 0), 253, 5, 120)
	local btnImport   = createContentBtn(tabFilesPage, "IMPORT DARI KODE", Color3.fromRGB(157, 78, 221), 253, 130, 125)

	infoLabel = Instance.new("TextLabel")
	infoLabel.Size = UDim2.new(0, 250, 0, 38)
	infoLabel.Position = UDim2.new(0, 5, 0, 284)
	infoLabel.BackgroundTransparency = 1
	infoLabel.Text = "Klik file lokal atau peta VIP Rilis untuk load"
	infoLabel.TextColor3 = Color3.fromRGB(0, 255, 127)
	infoLabel.Font = Enum.Font.Gotham
	infoLabel.TextSize = 8
	infoLabel.TextWrapped = true
	infoLabel.TextXAlignment = Enum.TextXAlignment.Left
	infoLabel.Parent = tabFilesPage

	-- TAB 3: PENGATURAN + CEK WAKTU & UID
	local btnVisual = createContentBtn(tabConfigPage, "SEMBUNYIKAN RUTE", Color3.fromRGB(74, 78, 105), 5, 5, 250)

	local habegInputBox = Instance.new("TextBox")
	habegInputBox.Size = UDim2.new(0, 250, 0, 26)
	habegInputBox.Position = UDim2.new(0, 5, 0, 36)
	habegInputBox.BackgroundColor3 = Color3.fromRGB(32, 32, 42)
	habegInputBox.TextColor3 = Color3.fromRGB(0, 255, 127)
	habegInputBox.PlaceholderText = "Habeg Replay Speed (ex: 1.15)"
	habegInputBox.Text = tostring(HABEG_REPLAY_SPEED)
	habegInputBox.Font = Enum.Font.GothamBold
	habegInputBox.TextSize = 9
	habegInputBox.ClearTextOnFocus = false
	habegInputBox.Parent = tabConfigPage
	Instance.new("UICorner", habegInputBox).CornerRadius = UDim.new(0, 5)

	local btnClear   = createContentBtn(tabConfigPage, "RESET TOTAL DATA", Color3.fromRGB(108, 117, 125), 67, 5, 250)
	local btnCekInfo = createContentBtn(tabConfigPage, "CEK WAKTU & UID", Color3.fromRGB(255, 183, 3), 98, 5, 250, 24)
	btnCekInfo.TextColor3 = Color3.fromRGB(15, 15, 20)

	local configInfoLbl = Instance.new("TextLabel")
	configInfoLbl.Size = UDim2.new(0, 250, 0, 42)
	configInfoLbl.Position = UDim2.new(0, 5, 0, 126)
	configInfoLbl.BackgroundTransparency = 1
	configInfoLbl.Text = "@" .. player.Name .. " | UID: " .. tostring(player.UserId) .. " [VIP]"
	configInfoLbl.TextColor3 = Color3.fromRGB(0, 212, 255)
	configInfoLbl.Font = Enum.Font.Gotham
	configInfoLbl.TextSize = 8
	configInfoLbl.TextWrapped = true
	configInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
	configInfoLbl.Parent = tabConfigPage

	btnCekInfo.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		local rem = getRemainingSeconds()
		local uid = activeBoundUid or player.UserId
		configInfoLbl.Text = "[VIP] Sisa: " .. formatHMS(rem)
			.. " | Exp: " .. formatWIB(activeExpiresAt)
			.. "\nAkun: @" .. player.Name .. " | UID: " .. tostring(uid)
	end)

	local function updateSlotUI()
		slotLabel.Text = "SLOT AKTIF: " .. activeSlotIndex .. " / " .. #recordingSlots .. " TOTAL"
	end

	local function loadDecodedSlotsIntoSession(decoded, statusText)
		if type(decoded) ~= "table" then return false end
		recordingSlots = {}
		clearVisualRoute()
		for _, sData in ipairs(decoded) do
			if type(sData) == "table" then
				local newSlot = {}
				for _, item in ipairs(sData) do
					if type(item) == "table" and item.CFrame and item.Position and item.RawVelocity then
						table.insert(newSlot, {
							CFrame = CFrame.new(unpack(item.CFrame)),
							Position = Vector3.new(item.Position[1], item.Position[2], item.Position[3]),
							RawVelocity = Vector3.new(item.RawVelocity[1], item.RawVelocity[2], item.RawVelocity[3]),
							CurrentState = Enum.HumanoidStateType:FromValue(item.CurrentState)
						})
					end
				end
				table.insert(recordingSlots, newSlot)
			end
		end
		if #recordingSlots == 0 then
			table.insert(recordingSlots, {})
		end
		activeSlotIndex = 1
		recordedData = recordingSlots[1] or {}
		if #recordedData > 0 then
			runRouteAndSpeedAnalysis(recordedData)
		end
		updateSlotUI()
		if infoLabel and statusText then
			infoLabel.Text = statusText
			infoLabel.TextColor3 = Color3.fromRGB(0, 255, 127)
		end
		return true
	end

	local function loadFileByPath(filePath, dispName)
		if enforceTrialOrKick() then return end
		if not (isfile and readfile and isfile(filePath)) then
			if infoLabel then
				infoLabel.Text = "File tidak ditemukan!"
				infoLabel.TextColor3 = Color3.fromRGB(255, 75, 75)
			end
			return
		end
		local okRead, content = pcall(readfile, filePath)
		if not okRead or type(content) ~= "string" then
			if infoLabel then
				infoLabel.Text = "Gagal membaca file!"
				infoLabel.TextColor3 = Color3.fromRGB(255, 75, 75)
			end
			return
		end
		local okDec, decoded = pcall(function()
			return HttpService:JSONDecode(content)
		end)
		if okDec and loadDecodedSlotsIntoSession(decoded, "Loaded: [" .. tostring(dispName) .. "]") then
			inputBox.Text = tostring(dispName)
		else
			if infoLabel then
				infoLabel.Text = "Format JSON tidak valid!"
				infoLabel.TextColor3 = Color3.fromRGB(255, 75, 75)
			end
		end
	end

	local function loadVipReleaseFile(fileName, dispName)
		if enforceTrialOrKick() then return end
		if infoLabel then
			infoLabel.Text = "Mengunduh rilis [" .. tostring(dispName) .. "]..."
			infoLabel.TextColor3 = Color3.fromRGB(255, 183, 3)
		end

		local decoded, err = downloadVipReleaseJson(fileName, releaseAssetMap, true)
		if decoded and loadDecodedSlotsIntoSession(decoded, "Loaded VIP Rilis: [" .. tostring(dispName) .. "]") then
			inputBox.Text = tostring(dispName)
		elseif infoLabel then
			infoLabel.Text = err or "Gagal memuat JSON rilis!"
			infoLabel.TextColor3 = Color3.fromRGB(255, 75, 75)
		end
	end

	local function refreshFileListUI()
		for _, child in ipairs(fileListFrame:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end

		local cnt = 0
		local seenNames = {}

		-- 1. File lokal di folder MotionCoreHDRX
		if listfiles and isfolder and isfolder(FOLDER_NAME) then
			local files = listfiles(FOLDER_NAME)
			for _, path in ipairs(files) do
				local fileName = path:match("[^/\\]+$") or path
				if fileName:match("%.json$") then
					cnt = cnt + 1
					seenNames[fileName] = true
					local disp = fileName:sub(1, -6)

					local fb = Instance.new("TextButton")
					fb.Size = UDim2.new(1, 0, 0, 22)
					fb.BackgroundColor3 = Color3.fromRGB(38, 38, 50)
					fb.Text = "📄 [LOKAL] " .. disp
					fb.TextColor3 = Color3.fromRGB(220, 220, 220)
					fb.Font = Enum.Font.Gotham
					fb.TextSize = 8
					fb.TextXAlignment = Enum.TextXAlignment.Left
					fb.Parent = fileListFrame
					Instance.new("UICorner", fb).CornerRadius = UDim.new(0, 4)

					fb.MouseButton1Click:Connect(function()
						loadFileByPath(path, disp)
					end)
				end
			end
		end

		-- 2. Daftar dari maps-vip.json + Rilis GitHub (tanpa buat JSON baru)
		releaseAssetMap = fetchReleaseAssetMap()
		local vipMaps = fetchRepoJson(REPO_CONFIG.mapsVipJsonFile)
		if type(vipMaps) == "table" then
			for _, mapFile in ipairs(vipMaps) do
				if type(mapFile) == "string" and mapFile:match("%.json$") and not seenNames[mapFile] then
					cnt = cnt + 1
					seenNames[mapFile] = true
					local disp = mapFile:sub(1, -6)

					local fb = Instance.new("TextButton")
					fb.Size = UDim2.new(1, 0, 0, 22)
					fb.BackgroundColor3 = Color3.fromRGB(45, 32, 62)
					fb.Text = "⭐ [VIP] " .. disp
					fb.TextColor3 = Color3.fromRGB(255, 214, 10)
					fb.Font = Enum.Font.GothamBold
					fb.TextSize = 8
					fb.TextXAlignment = Enum.TextXAlignment.Left
					fb.Parent = fileListFrame
					Instance.new("UICorner", fb).CornerRadius = UDim.new(0, 4)

					fb.MouseButton1Click:Connect(function()
						loadVipReleaseFile(mapFile, disp)
					end)
				end
			end
		end

		if cnt == 0 then
			local emp = Instance.new("TextLabel")
			emp.Size = UDim2.new(1, 0, 0, 22)
			emp.BackgroundTransparency = 1
			emp.Text = "Belum ada file .json lokal atau maps-vip.json"
			emp.TextColor3 = Color3.fromRGB(150, 150, 150)
			emp.Font = Enum.Font.Gotham
			emp.TextSize = 8
			emp.Parent = fileListFrame
		end
	end

	local function setupCharacter(newChar)
		character = newChar
		rootPart = character:WaitForChild("HumanoidRootPart")
		humanoid = character:WaitForChild("Humanoid")

		humanoid.Died:Connect(function()
			isRecording = false
			isPlaying = false
			isPaused = false
			isRollingBack = false
			isPatching = false
			isFixRunActive = false
			btnRecord.Text = "RECORD GERAKAN"
			btnPause.Text = "PAUSE / RESUME"
			btnFixRun.Text = "FIX RUN: [OFF]"
			btnFixRun.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
		end)
	end

	player.CharacterAdded:Connect(setupCharacter)

	recordLoopConn = RunService.Heartbeat:Connect(function()
		if trialExpired or not isRecording or not rootPart or not humanoid or isRollingBack then return end

		local currentVelocity = rootPart.AssemblyLinearVelocity
		local speed = Vector3.new(currentVelocity.X, 0, currentVelocity.Z).Magnitude
		local currentState = humanoid:GetState()
		local currentPos = rootPart.Position

		local lastFrame = recordedData[#recordedData]
		local distFromLast = lastFrame and (currentPos - lastFrame.Position).Magnitude or math.huge

		if (speed > MOVEMENT_THRESHOLD and distFromLast >= MIN_RECORD_DISTANCE) or
			currentState == Enum.HumanoidStateType.Jumping or
			currentState == Enum.HumanoidStateType.Freefall then

			table.insert(recordedData, {
				CFrame = rootPart.CFrame,
				Position = currentPos,
				RawVelocity = currentVelocity,
				CurrentState = currentState,
				VisualPart = nil
			})
		end
	end)

	btnHide.MouseButton1Click:Connect(function() mainFrame.Visible = false; restoreBtn.Visible = true end)
	restoreBtn.MouseButton1Click:Connect(function() mainFrame.Visible = true; restoreBtn.Visible = false end)
	btnClose.MouseButton1Click:Connect(function()
		isRecording = false
		isPlaying = false
		isFixRunActive = false
		clearVisualRoute()
		if humanoid then humanoid.WalkSpeed = 16 end
		if recordLoopConn then recordLoopConn:Disconnect() end
		if heartbeatConn then heartbeatConn:Disconnect() end
		if renderConn then renderConn:Disconnect() end
		screenGui:Destroy()
	end)

	btnTeleportStart.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or isRollingBack or #recordedData == 0 then return end
		pcall(function()
			rootPart.CFrame = recordedData[1].CFrame
		end)
	end)

	btnRecord.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isPlaying or isRollingBack or isPatching then return end
		isRecording = true
		btnRecord.Text = "● PEREKAMAN JALAN..."
	end)

	local function startReplayLoop(sourceData, startIndex)
		if enforceTrialOrKick() then return end
		currentReplaySource = sourceData
		floatIndex = startIndex or 1
		currentReplayIndex = math.floor(floatIndex + 0.5)
		isPlaying = true
		isPaused = false
		btnPause.Text = "PAUSE"

		task.spawn(function()
			local TARGET_FPS = 60
			local FRAME_TIME = 1 / TARGET_FPS
			local accumulatedTime = 0

			while isPlaying and not trialExpired do
				while isPlaying and not trialExpired and floatIndex <= #currentReplaySource do
					local deltaTime = RunService.Heartbeat:Wait()

					if isPaused then
						task.wait(0.1)
					else
						accumulatedTime = accumulatedTime + deltaTime

						while accumulatedTime >= FRAME_TIME and isPlaying and not isPaused and not trialExpired and floatIndex <= #currentReplaySource do
							accumulatedTime = accumulatedTime - FRAME_TIME

							local dataIndex = math.clamp(math.floor(floatIndex + 0.5), 1, #currentReplaySource)
							local data = currentReplaySource[dataIndex]
							if not rootPart or not humanoid then break end

							pcall(function()
								local rawHVelocity = Vector3.new(data.RawVelocity.X, 0, data.RawVelocity.Z)
								local stableHorizontalVelocity = Vector3.new(0, 0, 0)
								if rawHVelocity.Magnitude > 0.1 then
									stableHorizontalVelocity = rawHVelocity.Unit * math.clamp(rawHVelocity.Magnitude, 12, 50)
								end

								rootPart.AssemblyLinearVelocity = Vector3.new(stableHorizontalVelocity.X, math.clamp(data.RawVelocity.Y, -35, 50), stableHorizontalVelocity.Z)
								rootPart.CFrame = rootPart.CFrame:Lerp(data.CFrame, 0.5)

								if data.CurrentState == Enum.HumanoidStateType.Jumping then
									humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
								elseif data.CurrentState == Enum.HumanoidStateType.Freefall then
									humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
								elseif data.CurrentState == Enum.HumanoidStateType.Running then
									humanoid:ChangeState(Enum.HumanoidStateType.Running)
								end
							end)

							local isAerialTrick = (data.CurrentState == Enum.HumanoidStateType.Jumping or data.CurrentState == Enum.HumanoidStateType.Freefall)
							local speedStep = (isAerialTrick and HABEG_REPLAY_SPEED > 1.0) and HABEG_REPLAY_SPEED or 1.0

							floatIndex = floatIndex + speedStep
							currentReplayIndex = math.floor(floatIndex + 0.5)
						end
					end
				end

				if not isPlaying or trialExpired then break end

				if isLoopActive then
					if rootPart and #currentReplaySource > 0 then
						rootPart.CFrame = currentReplaySource[#currentReplaySource].CFrame
					end
					task.wait(0.1)

					triggerBasecampReset()
					task.wait(0.4)

					floatIndex = 1
					if rootPart and #currentReplaySource > 0 then
						rootPart.CFrame = currentReplaySource[1].CFrame
					end
					task.wait(0.1)
				else
					break
				end
			end

			if not isPaused and not trialExpired then
				pcall(function()
					if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Running) end
				end)
				isPlaying = false
				btnPause.Text = "PAUSE / RESUME"
			end
		end)
	end

	btnStop.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if not isRecording then return end
		isRecording = false
		btnRecord.Text = "RECORD GERAKAN"

		local patchResumeIndex = 1
		if isPatching then
			isPatching = false
			local newPart = recordedData
			local finalMerged = {}

			for i = 1, patchStartIndex - 1 do
				table.insert(finalMerged, patcholdData[i])
			end

			for _, f in ipairs(newPart) do
				table.insert(finalMerged, f)
			end

			patchResumeIndex = patchStartIndex + #newPart

			local lastNewPos = (#newPart > 0) and newPart[#newPart].Position or rootPart.Position
			local bestOldSuffixStart = math.min(patchStartIndex + 15, #patcholdData)
			local minDst = math.huge

			for i = patchStartIndex + 5, #patcholdData do
				local dst = (patcholdData[i].Position - lastNewPos).Magnitude
				if dst < minDst then
					minDst = dst
					bestOldSuffixStart = i
				end
			end

			for i = bestOldSuffixStart, #patcholdData do
				table.insert(finalMerged, patcholdData[i])
			end

			recordedData = finalMerged
		end

		recordingSlots[activeSlotIndex] = recordedData
		runRouteAndSpeedAnalysis(recordedData)
		updateSlotUI()

		if isPatching == false and patchResumeIndex > 1 and #recordedData > 0 then
			if isPlaying then isPlaying = false; task.wait(0.1) end
			local startIdx = math.clamp(patchResumeIndex, 1, #recordedData)
			pcall(function()
				rootPart.CFrame = recordedData[startIdx].CFrame
			end)
			task.wait(0.05)
			startReplayLoop(recordedData, startIdx)
		end
	end)

	btnPlay.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isRollingBack or #recordedData == 0 then return end
		if isPlaying then isPlaying = false; task.wait(0.1) end

		local nearestIdx = findNearestFrameIndex(recordedData)
		pcall(function()
			rootPart.CFrame = recordedData[nearestIdx].CFrame
		end)
		task.wait(0.1)
		startReplayLoop(recordedData, nearestIdx)
	end)

	btnPause.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if not isPlaying or #currentReplaySource == 0 then return end

		isPaused = not isPaused
		if isPaused then
			btnPause.Text = "RESUME (NEAREST)"
		else
			btnPause.Text = "PAUSE"
			local nearestIdx = findNearestFrameIndex(currentReplaySource)
			floatIndex = nearestIdx
			currentReplayIndex = nearestIdx
			if recordedData[nearestIdx] then
				pcall(function()
					rootPart.CFrame = recordedData[nearestIdx].CFrame
				end)
			end
		end
	end)

	btnPatch.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isRollingBack or #recordedData == 0 then return end

		patchStartIndex = findNearestFrameIndex(recordedData)

		patcholdData = {}
		for _, f in ipairs(recordedData) do table.insert(patcholdData, f) end

		isPlaying = false
		isPaused = false
		btnPause.Text = "PAUSE / RESUME"

		if recordedData[patchStartIndex] then
			pcall(function()
				rootPart.CFrame = recordedData[patchStartIndex].CFrame
			end)
		end

		isPatching = true
		recordedData = {}
		isRecording = true
		btnRecord.Text = "● MEREKAM PATCH BARU..."
	end)

	btnMirage.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isRollingBack or #recordingSlots == 0 then return end

		local mergedData = {}
		local totalFrames = 0

		for _, slotContent in ipairs(recordingSlots) do
			for _, frameData in ipairs(slotContent) do
				table.insert(mergedData, {
					CFrame = frameData.CFrame,
					Position = frameData.Position,
					RawVelocity = frameData.RawVelocity,
					CurrentState = frameData.CurrentState,
					VisualPart = nil
				})
				totalFrames = totalFrames + 1
			end
		end

		if totalFrames == 0 then return end

		table.insert(recordingSlots, mergedData)
		activeSlotIndex = #recordingSlots
		recordedData = recordingSlots[activeSlotIndex]

		runRouteAndSpeedAnalysis(recordedData)
		updateSlotUI()

		if isPlaying then isPlaying = false; task.wait(0.1) end

		local nearestIdx = findNearestFrameIndex(recordedData)
		startReplayLoop(recordedData, nearestIdx)
	end)

	btnStepBack.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or isRollingBack or #recordedData == 0 then return end
		isRollingBack = true
		local stepCount = math.min(45, #recordedData)
		for _ = 1, stepCount do
			local lastIndex = #recordedData
			if lastIndex > 0 then
				local data = recordedData[lastIndex]
				if data.VisualPart and data.VisualPart.Parent then
					data.VisualPart:Destroy()
					local idx = table.find(visualParts, data.VisualPart)
					if idx then table.remove(visualParts, idx) end
				end
				table.remove(recordedData, lastIndex)
			end
		end
		recordingSlots[activeSlotIndex] = recordedData
		if #recordedData > 0 then
			pcall(function()
				rootPart.CFrame = recordedData[#recordedData].CFrame
			end)
		end
		isRollingBack = false
	end)

	btnFixRun.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		isFixRunActive = not isFixRunActive
		if isFixRunActive then
			btnFixRun.Text = "FIX RUN: [ON]"
			btnFixRun.BackgroundColor3 = Color3.fromRGB(46, 196, 182)
			if humanoid then humanoid.WalkSpeed = 22 end
		else
			btnFixRun.Text = "FIX RUN: [OFF]"
			btnFixRun.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
			if humanoid then humanoid.WalkSpeed = 16 end
		end
	end)

	btnLoop.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		isLoopActive = not isLoopActive
		if isLoopActive then
			btnLoop.Text = "LOOP: [ON]"
			btnLoop.BackgroundColor3 = Color3.fromRGB(114, 9, 183)
		else
			btnLoop.Text = "LOOP: [OFF]"
			btnLoop.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
		end
	end)

	btnAddSlot.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying then return end
		table.insert(recordingSlots, {})
		activeSlotIndex = #recordingSlots
		recordedData = recordingSlots[activeSlotIndex]
		clearVisualRoute()
		updateSlotUI()
	end)

	btnNextSlot.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or #recordingSlots == 0 then return end
		activeSlotIndex = activeSlotIndex + 1
		if activeSlotIndex > #recordingSlots then activeSlotIndex = 1 end
		recordedData = recordingSlots[activeSlotIndex] or {}
		clearVisualRoute()
		runRouteAndSpeedAnalysis(recordedData)
		updateSlotUI()
	end)

	btnDelSlot.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying or #recordingSlots == 0 then return end
		table.remove(recordingSlots, activeSlotIndex)
		if #recordingSlots == 0 then
			table.insert(recordingSlots, {})
		end
		if activeSlotIndex > #recordingSlots then activeSlotIndex = math.max(1, #recordingSlots) end
		recordedData = recordingSlots[activeSlotIndex] or {}
		clearVisualRoute()
		if #recordedData > 0 then runRouteAndSpeedAnalysis(recordedData) end
		updateSlotUI()
	end)

	btnRefreshFiles.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		refreshFileListUI()
		if infoLabel then
			infoLabel.Text = "Daftar file lokal & VIP diperbarui."
			infoLabel.TextColor3 = Color3.fromRGB(112, 224, 0)
		end
	end)

	btnSaveFile.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if #recordingSlots == 0 then return end
		local name = inputBox.Text ~= "" and inputBox.Text or ("MiragePackage_" .. os.date("%H-%M-%S"))
		local encoded = serializeSlots(recordingSlots)
		if writefile then
			pcall(writefile, FOLDER_NAME .. "/" .. name .. ".json", encoded)
			refreshFileListUI()
			if infoLabel then
				infoLabel.Text = "Tersimpan: [" .. name .. ".json]"
				infoLabel.TextColor3 = Color3.fromRGB(0, 255, 127)
			end
		end
	end)

	btnLoadFile.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		local name = inputBox.Text
		if name == "" then return end
		local filePath = FOLDER_NAME .. "/" .. name .. ".json"
		loadFileByPath(filePath, name)
	end)

	btnShare.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if #recordingSlots == 0 then return end
		local encoded = serializeSlots(recordingSlots)
		if setclipboard then
			pcall(setclipboard, encoded)
			if infoLabel then
				infoLabel.Text = "Share code disalin ke clipboard!"
				infoLabel.TextColor3 = Color3.fromRGB(255, 183, 3)
			end
		end
	end)

	btnImport.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		local encoded = inputBox.Text
		local success, decoded = pcall(function() return HttpService:JSONDecode(encoded) end)
		if success and loadDecodedSlotsIntoSession(decoded, "Import kode berhasil!") then
			-- Berhasil di-import
		elseif infoLabel then
			infoLabel.Text = "Kode share JSON tidak valid!"
			infoLabel.TextColor3 = Color3.fromRGB(255, 75, 75)
		end
	end)

	habegInputBox.FocusLost:Connect(function()
		local val = tonumber(habegInputBox.Text)
		if val then
			HABEG_REPLAY_SPEED = val
			habegInputBox.Text = tostring(val)
		else
			habegInputBox.Text = tostring(HABEG_REPLAY_SPEED)
		end
	end)

	btnVisual.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		showRoute = not showRoute
		for _, part in ipairs(visualParts) do
			if part and part.Parent then part.Transparency = showRoute and 0.25 or 1 end
		end
		btnVisual.Text = showRoute and "SEMBUNYIKAN RUTE" or "TAMPILKAN RUTE"
	end)

	btnClear.MouseButton1Click:Connect(function()
		if enforceTrialOrKick() then return end
		if isRecording or isPlaying then return end
		recordingSlots = { {} }
		recordedData = recordingSlots[1]
		activeSlotIndex = 1
		clearVisualRoute()
		updateSlotUI()
		if infoLabel then
			infoLabel.Text = "Semua data slot di-reset."
			infoLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
		end
	end)

	local countdownAcc = 0
	heartbeatConn = RunService.Heartbeat:Connect(function(dt)
		countdownAcc = countdownAcc + (dt or 0)
		if countdownAcc >= 1 then
			countdownAcc = 0
			if enforceTrialOrKick() then
				return
			end
		end

		local hue = (tick() % 6) / 6
		neonStroke.Color = Color3.fromHSV(hue, 1, 1)
	end)

	renderConn = RunService.RenderStepped:Connect(function()
		if trialExpired then return end
		if isFixRunActive and humanoid and rootPart and humanoid.Health > 0 then
			local camera = workspace.CurrentCamera
			if camera then
				local lookVector = camera.CFrame.LookVector
				local moveDirection = Vector3.new(lookVector.X, 0, lookVector.Z).Unit
				humanoid:Move(moveDirection, true)
			end
		end
	end)

	table.insert(recordingSlots, {})
	updateSlotUI()
	refreshFileListUI()
end

showKeyInputGate(startMotionCoreV3)
