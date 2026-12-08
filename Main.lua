-- [[ MOTION CORE HDRX VIP - EXACT MATCH + AUTO-BIND 1ST USERID + CEK WAKTU & UID + FIX RUN NON-CAM ]] --
local _0xPlayers = game:GetService("Players")
local _0xRunService = game:GetService("RunService")
local _0xHttpService = game:GetService("HttpService")

local _0xPlayer = _0xPlayers.LocalPlayer
if not _0xPlayer then
	repeat task.wait() until _0xPlayers.LocalPlayer
	_0xPlayer = _0xPlayers.LocalPlayer
end

local SCRIPT_TIER = "VIP"
local ONE_DAY_SECONDS = 86400
local WIB_OFFSET_SECONDS = 7 * 3600
local BIND_STORE_FILE = "MotionCoreHDRX_" .. SCRIPT_TIER .. "_KeyBind.json"

-- Harus sama persis dengan TIER_SECRETS["VIP"] di Key Generator
local VIP_TIER_SPEC = {
	id = "VIP",
	prefix = "HDRX-V",
	tierCode = "V09",
	secret = "HDRX_SECRET_VIP_7741_Z",
}

------------------------------------------------------------------------
-- 0. WAKTU, EXACT KEY MATCH VIP, AUTO-BIND USERID PERTAMA & VALIDASI
------------------------------------------------------------------------
local function _0xParseHttpDateToEpoch(_0xDateHeader)
	if type(_0xDateHeader) ~= "string" then return nil end
	local _0xMonths = {
		Jan = 1, Feb = 2, Mar = 3, Apr = 4, May = 5, Jun = 6,
		Jul = 7, Aug = 8, Sep = 9, Oct = 10, Nov = 11, Dec = 12
	}
	local _0xDay, _0xMonStr, _0xYear, _0xHour, _0xMin, _0xSec =
		_0xDateHeader:match("^%a+,%s+(%d+)%s+(%a+)%s+(%d+)%s+(%d+):(%d+):(%d+)%s+GMT")
	local _0xMon = _0xMonths[_0xMonStr]
	if _0xDay and _0xMon and _0xYear and _0xHour and _0xMin and _0xSec then
		return os.time({
			year = tonumber(_0xYear),
			month = _0xMon,
			day = tonumber(_0xDay),
			hour = tonumber(_0xHour),
			min = tonumber(_0xMin),
			sec = tonumber(_0xSec),
		})
	end
	return nil
end

local function _0xGetTrustedUnixTime()
	local _0xReq = (syn and syn.request) or (http and http.request) or http_request or request
	if type(_0xReq) == "function" then
		local _0xOk, _0xRes = pcall(_0xReq, {
			Url = "https://www.google.com",
			Method = "HEAD",
		})
		if _0xOk and type(_0xRes) == "table" and type(_0xRes.Headers) == "table" then
			local _0xDateVal = _0xRes.Headers.Date or _0xRes.Headers.date
			local _0xParsed = _0xParseHttpDateToEpoch(_0xDateVal)
			if _0xParsed then
				return _0xParsed
			end
		end
	end
	return os.time()
end

local function _0xFormatHMS(_0xSec)
	local _0xClamped = math.max(0, math.floor(_0xSec or 0))
	local _0xH = math.floor(_0xClamped / 3600)
	local _0xM = math.floor((_0xClamped % 3600) / 60)
	local _0xS = _0xClamped % 60
	return string.format("%02d:%02d:%02d", _0xH, _0xM, _0xS)
end

local function _0xFormatWIB(_0xUnixSec)
	local _0xWibEpoch = math.floor(_0xUnixSec or 0) + WIB_OFFSET_SECONDS
	local _0xOk, _0xFormatted = pcall(function()
		return os.date("!%Y-%m-%d %H:%M:%S WIB", _0xWibEpoch)
	end)
	if _0xOk and type(_0xFormatted) == "string" then
		return _0xFormatted
	end
	return tostring(_0xUnixSec)
end

local function _0xResolveUsernameByUid(_0xUid)
	if not _0xUid or _0xUid <= 0 then return "Unknown" end
	if _0xUid == _0xPlayer.UserId then
		return "@" .. _0xPlayer.Name
	end
	local _0xOk, _0xName = pcall(function()
		return _0xPlayers:GetNameFromUserIdAsync(_0xUid)
	end)
	if _0xOk and type(_0xName) == "string" and _0xName ~= "" then
		return "@" .. _0xName
	end
	return "UID:" .. tostring(_0xUid)
end

local function _0xComputeTierSignature(secret, tierCode, uidPart, durLabel, nonce, expiresAt, length)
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

local function _0xParseAndVerifyExactVipKey(_0xRawInput)
	if type(_0xRawInput) ~= "string" then
		return nil, "Masukkan Key VIP terlebih dahulu."
	end

	local _0xCleaned = _0xRawInput:gsub("%s+", ""):upper()
	if _0xCleaned == "" then
		return nil, "Key VIP tidak boleh kosong."
	end

	-- Format: PREFIX-TIERCODE-UID-DUR-NONCE-SIG-EXP<UNIX>
	local _0xP1, _0xP2, _0xTierCode, _0xUidPart, _0xDurLabel, _0xNonce, _0xSig, _0xExpStr =
		_0xCleaned:match("^([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-([A-Z0-9]+)%-EXP(%d+)$")

	if not _0xP1 then
		return nil, "Format key VIP tidak valid atau ada karakter yang diubah."
	end

	local _0xFullPrefix = _0xP1 .. "-" .. _0xP2
	if _0xFullPrefix ~= VIP_TIER_SPEC.prefix or _0xTierCode ~= VIP_TIER_SPEC.tierCode then
		return nil, "Key ini bukan Key VIP! Key FREE tidak dapat digunakan di menu VIP."
	end

	local _0xExpNum = tonumber(_0xExpStr)
	if not _0xExpNum or _0xExpNum <= 0 then
		return nil, "Timestamp EXP pada Key VIP tidak valid."
	end

	local _0xExpectedSig = _0xComputeTierSignature(
		VIP_TIER_SPEC.secret,
		_0xTierCode,
		_0xUidPart,
		_0xDurLabel,
		_0xNonce,
		_0xExpNum,
		8
	)

	if _0xSig ~= _0xExpectedSig then
		return nil, "Key VIP tidak cocok (ada perubahan 1 huruf/angka)! Menu ditolak."
	end

	local _0xCanonical = string.format(
		"%s-%s-%s-%s-%s-%s-EXP%d",
		VIP_TIER_SPEC.prefix,
		VIP_TIER_SPEC.tierCode,
		_0xUidPart,
		_0xDurLabel,
		_0xNonce,
		_0xExpectedSig,
		_0xExpNum
	)

	if _0xCleaned ~= _0xCanonical then
		return nil, "Key VIP tidak persis dengan hasil generator! Menu ditolak."
	end

	return {
		key = _0xCanonical,
		uidPart = _0xUidPart,
		durLabel = _0xDurLabel,
		expiresAt = _0xExpNum,
	}, nil
end

local _0xSessionBinds = {}
local _0xSessionKeyExpiry = {}
local _0xActiveBoundUid = nil

local function _0xLoadBindTable()
	if type(isfile) == "function" and type(readfile) == "function" and isfile(BIND_STORE_FILE) then
		local _0xOk, _0xRaw = pcall(readfile, BIND_STORE_FILE)
		if _0xOk and type(_0xRaw) == "string" then
			local _0xDecOk, _0xData = pcall(function()
				return _0xHttpService:JSONDecode(_0xRaw)
			end)
			if _0xDecOk and type(_0xData) == "table" then
				return _0xData
			end
		end
	end
	return {}
end

local function _0xSaveBindTable(_0xTbl)
	if type(writefile) == "function" then
		local _0xEncOk, _0xEncoded = pcall(function()
			return _0xHttpService:JSONEncode(_0xTbl)
		end)
		if _0xEncOk and _0xEncoded then
			pcall(writefile, BIND_STORE_FILE, _0xEncoded)
		end
	end
end

local function _0xKickPlayer(_0xMessage)
	pcall(function()
		_0xPlayer:Kick(_0xMessage or "Waktu trial VIP telah habis. Script dihentikan.")
	end)
end

-- Mengembalikan: (isValid, expiresAt, boundUid, reasonText)
local function _0xActivateAndValidateKey(_0xRawInput)
	local _0xParsed, _0xErr = _0xParseAndVerifyExactVipKey(_0xRawInput)
	if not _0xParsed then
		return false, nil, nil, _0xErr
	end

	local _0xKey = _0xParsed.key
	local _0xNow = _0xGetTrustedUnixTime()
	local _0xPersisted = _0xLoadBindTable()
	local _0xExpiresAt = _0xParsed.expiresAt
	local _0xRemaining = _0xExpiresAt - _0xNow

	if _0xRemaining <= 0 then
		return false, _0xExpiresAt, nil, "Key VIP sudah expired."
	end

	local _0xCurrentUid = _0xPlayer.UserId
	if _0xParsed.uidPart ~= "ANY" then
		local _0xTargetUid = tonumber(_0xParsed.uidPart)
		if _0xTargetUid and _0xTargetUid ~= _0xCurrentUid then
			return false, _0xExpiresAt, _0xTargetUid, "Key VIP khusus UID " .. tostring(_0xTargetUid) .. " (" .. _0xResolveUsernameByUid(_0xTargetUid) .. ")."
		end
	end

	local _0xSavedEntry = _0xPersisted[_0xKey]
	local _0xBoundUid = _0xSessionBinds[_0xKey]

	if not _0xBoundUid and type(_0xSavedEntry) == "table" then
		_0xBoundUid = tonumber(_0xSavedEntry.user_id)
	elseif not _0xBoundUid and type(_0xSavedEntry) == "number" then
		_0xBoundUid = _0xSavedEntry
	end

	if _0xBoundUid then
		if _0xBoundUid ~= _0xCurrentUid then
			return false, _0xExpiresAt, _0xBoundUid, "Key terikat ke UID " .. tostring(_0xBoundUid) .. " (" .. _0xResolveUsernameByUid(_0xBoundUid) .. ")."
		end
	else
		_0xSessionBinds[_0xKey] = _0xCurrentUid
		_0xPersisted[_0xKey] = {
			user_id = _0xCurrentUid,
			expires_at = _0xExpiresAt,
		}
		_0xSaveBindTable(_0xPersisted)
		_0xBoundUid = _0xCurrentUid
	end

	return true, _0xExpiresAt, _0xBoundUid, "[VIP] Aktif untuk @" .. _0xPlayer.Name .. " (" .. tostring(_0xCurrentUid) .. ") | Sisa: " .. _0xFormatHMS(_0xRemaining)
end

------------------------------------------------------------------------
-- 1. MENU INPUT KEY VIP (EXACT MATCH + AUTO-BIND USERID PERTAMA)
------------------------------------------------------------------------
local _0xActiveExpiresAt = nil
local _0xTrialExpired = false

local function _0xShowKeyInputGate(_0xOnSuccess)
	local _0xPlayerGui = _0xPlayer:WaitForChild("PlayerGui")
	local _0xKeyGui = Instance.new("ScreenGui")
	_0xKeyGui.Name = "HDRX_KeyInputGui"
	_0xKeyGui.ResetOnSpawn = false
	_0xKeyGui.Parent = _0xPlayerGui

	local _0xBoxFrame = Instance.new("Frame")
	_0xBoxFrame.Size = UDim2.new(0, 260, 0, 152)
	_0xBoxFrame.Position = UDim2.new(0.5, -130, 0.36, 0)
	_0xBoxFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
	_0xBoxFrame.BorderSizePixel = 0
	_0xBoxFrame.Active = true
	_0xBoxFrame.Draggable = true
	_0xBoxFrame.Parent = _0xKeyGui
	Instance.new("UICorner", _0xBoxFrame).CornerRadius = UDim.new(0, 10)

	local _0xStroke = Instance.new("UIStroke")
	_0xStroke.Thickness = 2
	_0xStroke.Color = Color3.fromRGB(114, 9, 183)
	_0xStroke.Parent = _0xBoxFrame

	local _0xHeader = Instance.new("TextLabel")
	_0xHeader.Size = UDim2.new(1, -20, 0, 26)
	_0xHeader.Position = UDim2.new(0, 10, 0, 6)
	_0xHeader.BackgroundTransparency = 1
	_0xHeader.Text = "INPUT KEY VIP (EXACT MATCH)"
	_0xHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xHeader.Font = Enum.Font.GothamBold
	_0xHeader.TextSize = 10
	_0xHeader.TextXAlignment = Enum.TextXAlignment.Left
	_0xHeader.Parent = _0xBoxFrame

	local _0xInput = Instance.new("TextBox")
	_0xInput.Size = UDim2.new(1, -20, 0, 30)
	_0xInput.Position = UDim2.new(0, 10, 0, 36)
	_0xInput.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	_0xInput.PlaceholderText = "Paste Key VIP persis dari generator..."
	_0xInput.Text = ""
	_0xInput.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xInput.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
	_0xInput.Font = Enum.Font.Gotham
	_0xInput.TextSize = 9
	_0xInput.ClearTextOnFocus = false
	_0xInput.Parent = _0xBoxFrame
	Instance.new("UICorner", _0xInput).CornerRadius = UDim.new(0, 6)

	local _0xBtnSubmit = Instance.new("TextButton")
	_0xBtnSubmit.Size = UDim2.new(1, -20, 0, 30)
	_0xBtnSubmit.Position = UDim2.new(0, 10, 0, 74)
	_0xBtnSubmit.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
	_0xBtnSubmit.Text = "AKTIFKAN & BUKA SCRIPT VIP"
	_0xBtnSubmit.TextColor3 = Color3.fromRGB(15, 15, 20)
	_0xBtnSubmit.Font = Enum.Font.GothamBold
	_0xBtnSubmit.TextSize = 9
	_0xBtnSubmit.BorderSizePixel = 0
	_0xBtnSubmit.Parent = _0xBoxFrame
	Instance.new("UICorner", _0xBtnSubmit).CornerRadius = UDim.new(0, 6)

	local _0xMsgLbl = Instance.new("TextLabel")
	_0xMsgLbl.Size = UDim2.new(1, -20, 0, 32)
	_0xMsgLbl.Position = UDim2.new(0, 10, 0, 110)
	_0xMsgLbl.BackgroundTransparency = 1
	_0xMsgLbl.Text = "Akun: @" .. _0xPlayer.Name .. " (" .. tostring(_0xPlayer.UserId) .. ") [VIP]"
	_0xMsgLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
	_0xMsgLbl.Font = Enum.Font.Gotham
	_0xMsgLbl.TextSize = 8
	_0xMsgLbl.TextWrapped = true
	_0xMsgLbl.Parent = _0xBoxFrame

	_0xBtnSubmit.MouseButton1Click:Connect(function()
		local _0xValid, _0xExp, _0xBoundUid, _0xReason = _0xActivateAndValidateKey(_0xInput.Text)
		if _0xValid then
			_0xActiveExpiresAt = _0xExp
			_0xActiveBoundUid = _0xBoundUid
			_0xKeyGui:Destroy()
			_0xOnSuccess()
		else
			_0xMsgLbl.Text = _0xReason
			_0xMsgLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
			if _0xReason:find("expired") then
				task.wait(0.8)
				_0xKeyGui:Destroy()
				_0xKickPlayer(_0xReason)
			end
		end
	end)
end

------------------------------------------------------------------------
-- 2. MENU UTAMA VIP (DENGAN TOMBOL CEK WAKTU & UID + COUNTDOWN TRIAL)
------------------------------------------------------------------------
local function _0xStartMainMenu()
	local _0xChar = _0xPlayer.Character or _0xPlayer.CharacterAdded:Wait()
	local _0xRoot = _0xChar:WaitForChild("HumanoidRootPart")
	local _0xHumanoid = _0xChar:WaitForChild("Humanoid")
	local _0xCamera = workspace.CurrentCamera

	local _0xFolderName = "MotionCoreHDRX"
	if makefolder and isfolder and not isfolder(_0xFolderName) then
		pcall(makefolder, _0xFolderName)
	end

	-- Sumber aset map VIP dari GitHub Releases (tag V1.0-peta pada repo Skrip proyek)
	local _0xReleaseTag = "V1.0-peta"
	local _0xReleaseApiUrl = "https://api.github.com/repos/meliahdadang-blip/Skrip%20proyek/releases/tags/" .. _0xReleaseTag
	local _0xReleaseBaseUrl = "https://github.com/meliahdadang-blip/Skrip%20proyek/releases/download/" .. _0xReleaseTag .. "/"

	-- Cadangan jika API GitHub sedang terkena limit
	local _0xFallbackMaps = {
		{ label = "Zoreni Obstacle", file = "ZORENI.OBSTACLE.json" },
		{ label = "Abysalv2", file = "abysalv2.json" },
		{ label = "Amarta", file = "amarta.json" },
		{ label = "Archadium", file = "archadium.json" },
		{ label = "Archernar Obstacle", file = "ARCHERNAR.OBSTACLE.json" },
		{ label = "Asbung", file = "asbung.json" },
		{ label = "Asco", file = "asco.json" },
		{ label = "Astrael", file = "astrael.json" },
		{ label = "Astronex", file = "astronex.json" },
		{ label = "Atreus", file = "atreus.json" },
		{ label = "Bloodblue", file = "bloodblue.json" },
	}

	local _0xRawJsonCache = {}
	local _0xIsFetchingMap = false
	local _0xIsRefreshingList = false

	local _0xRecordedData = {}
	local _0xVisualParts = {}
	local _0xShowRoute = true
	local _0xIsPlaying = false
	local _0xIsPaused = false
	local _0xIsLoopActive = false
	local _0xReplayIdx = 1
	local _0xReplaySrc = {}
	local _0xSpeedMult = 1.0
	local _0xIs10xActive = false
	local _0xIs1_2xActive = false
	local _0xMoveThresh = 0.8
	local _0xAvgSpeed = 16
	local _0xIsFixRunActive = false
	local _0xLockedMoveDir = nil

	-- Pengaturan kamera: bisa ON/OFF & dibatasi maksimal +-180 derajat agar tidak pusing
	local _0xCamFollowReplay = true
	local _0xCamAnchorYaw = nil
	local _0xSmoothCamYaw = nil
	local _0xSmoothCamPitch = -0.12
	local MAX_CAM_TURN_RAD = math.pi -- +-180 derajat

	local function _0xWrapAngleRad(_0xAngle)
		return math.atan2(math.sin(_0xAngle), math.cos(_0xAngle))
	end

	local function _0xComputeFlatCharForward()
		if not _0xRoot then return Vector3.zAxis * -1 end
		local _0xLook = _0xRoot.CFrame.LookVector
		local _0xFlat = Vector3.new(_0xLook.X, 0, _0xLook.Z)
		if _0xFlat.Magnitude > 1e-4 then
			return _0xFlat.Unit
		end
		return Vector3.new(0, 0, -1)
	end

	local function _0xResetCamTracking(_0xSeedDir)
		local _0xDir = _0xSeedDir or _0xComputeFlatCharForward()
		local _0xYaw = math.atan2(-_0xDir.X, -_0xDir.Z)
		_0xCamAnchorYaw = _0xYaw
		_0xSmoothCamYaw = _0xYaw
		_0xSmoothCamPitch = -0.12
	end

	local function _0xAlignCameraNaturally(_0xFrameData, _0xNextFrameData, _0xDt)
		if not _0xCamFollowReplay or not _0xRoot then return end
		_0xCamera = _0xCamera or workspace.CurrentCamera
		if not _0xCamera or _0xCamera.CameraType == Enum.CameraType.Scriptable then return end

		local _0xDesiredDir = nil
		if _0xNextFrameData and _0xFrameData then
			local _0xDelta = _0xNextFrameData.Position - _0xFrameData.Position
			local _0xFlatDelta = Vector3.new(_0xDelta.X, 0, _0xDelta.Z)
			if _0xFlatDelta.Magnitude > 0.12 then
				_0xDesiredDir = _0xFlatDelta.Unit
			end
		end

		if not _0xDesiredDir and _0xFrameData and _0xFrameData.CFrame then
			local _0xLook = _0xFrameData.CFrame.LookVector
			local _0xFlatLook = Vector3.new(_0xLook.X, 0, _0xLook.Z)
			if _0xFlatLook.Magnitude > 1e-4 then
				_0xDesiredDir = _0xFlatLook.Unit
			end
		end

		if not _0xDesiredDir then
			_0xDesiredDir = _0xComputeFlatCharForward()
		end

		local _0xRawYaw = math.atan2(-_0xDesiredDir.X, -_0xDesiredDir.Z)
		if not _0xCamAnchorYaw then
			_0xCamAnchorYaw = _0xRawYaw
		end
		if not _0xSmoothCamYaw then
			_0xSmoothCamYaw = _0xRawYaw
		end

		-- Batasi putaran kamera maksimal +-180 derajat dari arah jangkar awal agar tidak muter 360° berlebihan
		local _0xRelToAnchor = _0xWrapAngleRad(_0xRawYaw - _0xCamAnchorYaw)
		local _0xClampedRel = math.clamp(_0xRelToAnchor, -MAX_CAM_TURN_RAD, MAX_CAM_TURN_RAD)
		local _0xTargetYaw = _0xWrapAngleRad(_0xCamAnchorYaw + _0xClampedRel)

		local _0xDtSafe = math.clamp(_0xDt or (1 / 60), 1 / 240, 0.1)
		local _0xYawDelta = _0xWrapAngleRad(_0xTargetYaw - _0xSmoothCamYaw)
		local _0xTurnAlpha = math.clamp(_0xDtSafe * 5.2, 0.02, 0.14)
		_0xSmoothCamYaw = _0xWrapAngleRad(_0xSmoothCamYaw + (_0xYawDelta * _0xTurnAlpha))

		local _0xTargetPitch = -0.12
		_0xSmoothCamPitch = _0xSmoothCamPitch + ((_0xTargetPitch - _0xSmoothCamPitch) * math.clamp(_0xDtSafe * 4.0, 0.02, 0.12))

		local _0xCosPitch = math.cos(_0xSmoothCamPitch)
		local _0xLookVec = Vector3.new(
			-math.sin(_0xSmoothCamYaw) * _0xCosPitch,
			math.sin(_0xSmoothCamPitch),
			-math.cos(_0xSmoothCamYaw) * _0xCosPitch
		).Unit

		local _0xCamPos = _0xCamera.CFrame.Position
		local _0xGoalCF = CFrame.lookAt(_0xCamPos, _0xCamPos + _0xLookVec)
		_0xCamera.CFrame = _0xCamera.CFrame:Lerp(_0xGoalCF, math.clamp(_0xDtSafe * 6.5, 0.03, 0.16))
	end

	local function _0xClearVisualRoute()
		for _, _0xPart in ipairs(_0xVisualParts) do
			if _0xPart and _0xPart.Parent then
				_0xPart:Destroy()
			end
		end
		_0xVisualParts = {}
	end

	local function _0xSetRouteVisibility(_0xVisible)
		_0xShowRoute = _0xVisible
		for _, _0xPart in ipairs(_0xVisualParts) do
			if _0xPart and _0xPart.Parent then
				_0xPart.Transparency = _0xShowRoute and 0.1 or 1
			end
		end
	end

	local function _0xDrawRouteSegment(_0xPosA, _0xPosB, _0xIndex)
		local _0xDistance = (_0xPosA - _0xPosB).Magnitude
		if _0xDistance < 0.05 then return nil end

		local _0xPart = Instance.new("Part")
		_0xPart.Name = "HDRX_RouteLine"
		_0xPart.Anchored = true
		_0xPart.CanCollide = false
		_0xPart.Size = Vector3.new(0.35, 0.35, _0xDistance)
		_0xPart.CFrame = CFrame.lookAt(_0xPosA:Lerp(_0xPosB, 0.5), _0xPosB)

		local _0xHue = ((_0xIndex or 1) * 0.035) % 1
		_0xPart.Color = Color3.fromHSV(_0xHue, 1, 1)
		_0xPart.Material = Enum.Material.Neon
		_0xPart.Transparency = _0xShowRoute and 0.1 or 1
		_0xPart.Parent = workspace

		table.insert(_0xVisualParts, _0xPart)
		return _0xPart
	end

	local function _0xFilterAndSmoothData(_0xTargetData)
		if #_0xTargetData < 2 then return end
		for _0xI = 2, #_0xTargetData - 1 do
			local _0xPrev = _0xTargetData[_0xI - 1]
			local _0xCurr = _0xTargetData[_0xI]
			local _0xNext = _0xTargetData[_0xI + 1]
			_0xCurr.RawVelocity = (_0xPrev.RawVelocity + _0xCurr.RawVelocity + _0xNext.RawVelocity) / 3
		end
	end

	local function _0xRunRouteAndSpeedAnalysis(_0xTargetData)
		local _0xData = _0xTargetData or _0xRecordedData
		if #_0xData < 2 then return end

		_0xClearVisualRoute()
		_0xFilterAndSmoothData(_0xData)

		local _0xTotalSpeed = 0
		local _0xCount = 0

		for _0xI = 1, #_0xData - 1 do
			local _0xCurr = _0xData[_0xI]
			local _0xNext = _0xData[_0xI + 1]

			local _0xHVel = Vector3.new(_0xCurr.RawVelocity.X, 0, _0xCurr.RawVelocity.Z)
			local _0xSpeed = _0xHVel.Magnitude
			if _0xSpeed > _0xMoveThresh then
				_0xTotalSpeed = _0xTotalSpeed + _0xSpeed
				_0xCount = _0xCount + 1
			end

			_0xCurr.VisualPart = _0xDrawRouteSegment(_0xCurr.Position, _0xNext.Position, _0xI)
		end

		if _0xCount > 0 then
			_0xAvgSpeed = _0xTotalSpeed / _0xCount
		else
			_0xAvgSpeed = 16
		end
	end

	local function _0xFindNearest(_0xSrc)
		if not _0xRoot or #_0xSrc == 0 then return 1 end
		local _0xCurPos = _0xRoot.Position
		local _0xBestIdx = 1
		local _0xMinDist = math.huge

		for _0xI, _0xFr in ipairs(_0xSrc) do
			local _0xDist = (_0xFr.Position - _0xCurPos).Magnitude
			if _0xDist < _0xMinDist then
				_0xMinDist = _0xDist
				_0xBestIdx = _0xI
			end
		end
		return _0xBestIdx
	end

	local _0xGui = Instance.new("ScreenGui")
	_0xGui.Name = "HDRX_ReplayPlayer"
	_0xGui.ResetOnSpawn = false
	_0xGui.Parent = _0xPlayer:WaitForChild("PlayerGui")

	local _0xHeartbeatConn
	local _0xRenderConn
	local _0xTrialLbl
	local _0xStatusLbl

	local function _0xGetRemainingTrialSeconds()
		if type(_0xActiveExpiresAt) ~= "number" then return 0 end
		return _0xActiveExpiresAt - _0xGetTrustedUnixTime()
	end

	local function _0xEnforceTrialOrKick()
		if _0xTrialExpired then return true end
		local _0xRem = _0xGetRemainingTrialSeconds()
		if _0xTrialLbl then
			_0xTrialLbl.Text = "[VIP] Trial Sisa: " .. _0xFormatHMS(_0xRem)
		end
		if _0xRem <= 0 then
			_0xTrialExpired = true
			_0xIsPlaying = false
			_0xIsFixRunActive = false
			_0xLockedMoveDir = nil
			_0xCamAnchorYaw = nil
			_0xSmoothCamYaw = nil
			_0xClearVisualRoute()
			if _0xHeartbeatConn then _0xHeartbeatConn:Disconnect() end
			if _0xRenderConn then _0xRenderConn:Disconnect() end
			_0xGui:Destroy()
			_0xKickPlayer("Waktu trial VIP telah habis.")
			return true
		end
		return false
	end

	if _0xEnforceTrialOrKick() then return end

	local _0xMain = Instance.new("Frame")
	_0xMain.Size = UDim2.new(0, 280, 0, 448)
	_0xMain.Position = UDim2.new(0.5, -140, 0.19, 0)
	_0xMain.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
	_0xMain.BorderSizePixel = 0
	_0xMain.Active = true
	_0xMain.Draggable = true
	_0xMain.Parent = _0xGui

	local _0xMainCorner = Instance.new("UICorner")
	_0xMainCorner.CornerRadius = UDim.new(0, 10)
	_0xMainCorner.Parent = _0xMain

	local _0xNeon = Instance.new("UIStroke")
	_0xNeon.Thickness = 2.5
	_0xNeon.Transparency = 0.15
	_0xNeon.Parent = _0xMain

	local _0xFloatBox = Instance.new("Frame")
	_0xFloatBox.Name = "HDRX_FloatingControls"
	_0xFloatBox.Size = UDim2.new(0, 56, 0, 146)
	_0xFloatBox.Position = UDim2.new(0.84, 0, 0.35, 0)
	_0xFloatBox.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
	_0xFloatBox.BackgroundTransparency = 0.08
	_0xFloatBox.BorderSizePixel = 0
	_0xFloatBox.Active = true
	_0xFloatBox.Draggable = true
	_0xFloatBox.Parent = _0xGui
	Instance.new("UICorner", _0xFloatBox).CornerRadius = UDim.new(0, 10)

	local _0xFloatStroke = Instance.new("UIStroke")
	_0xFloatStroke.Thickness = 2
	_0xFloatStroke.Transparency = 0.2
	_0xFloatStroke.Parent = _0xFloatBox

	local _0xFloatGrip = Instance.new("TextLabel")
	_0xFloatGrip.Size = UDim2.new(1, 0, 0, 14)
	_0xFloatGrip.Position = UDim2.new(0, 0, 0, 2)
	_0xFloatGrip.BackgroundTransparency = 1
	_0xFloatGrip.Text = "⋮⋮"
	_0xFloatGrip.TextColor3 = Color3.fromRGB(165, 165, 185)
	_0xFloatGrip.Font = Enum.Font.GothamBold
	_0xFloatGrip.TextSize = 10
	_0xFloatGrip.Parent = _0xFloatBox

	local _0xBtnPause = Instance.new("TextButton")
	_0xBtnPause.Size = UDim2.new(0, 44, 0, 38)
	_0xBtnPause.Position = UDim2.new(0.5, -22, 0, 18)
	_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
	_0xBtnPause.Text = "⏸\nPAUSE"
	_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)
	_0xBtnPause.Font = Enum.Font.GothamBold
	_0xBtnPause.TextSize = 8
	_0xBtnPause.BorderSizePixel = 0
	_0xBtnPause.Parent = _0xFloatBox
	Instance.new("UICorner", _0xBtnPause).CornerRadius = UDim.new(0, 7)

	local _0xBtn10x = Instance.new("TextButton")
	_0xBtn10x.Size = UDim2.new(0, 44, 0, 38)
	_0xBtn10x.Position = UDim2.new(0.5, -22, 0, 60)
	_0xBtn10x.BackgroundColor3 = Color3.fromRGB(55, 55, 72)
	_0xBtn10x.Text = "10X\nOFF"
	_0xBtn10x.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xBtn10x.Font = Enum.Font.GothamBold
	_0xBtn10x.TextSize = 8
	_0xBtn10x.BorderSizePixel = 0
	_0xBtn10x.Parent = _0xFloatBox
	Instance.new("UICorner", _0xBtn10x).CornerRadius = UDim.new(0, 7)

	local _0xBtn1_2x = Instance.new("TextButton")
	_0xBtn1_2x.Size = UDim2.new(0, 44, 0, 38)
	_0xBtn1_2x.Position = UDim2.new(0.5, -22, 0, 102)
	_0xBtn1_2x.BackgroundColor3 = Color3.fromRGB(55, 55, 72)
	_0xBtn1_2x.Text = "1.2X\nOFF"
	_0xBtn1_2x.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xBtn1_2x.Font = Enum.Font.GothamBold
	_0xBtn1_2x.TextSize = 8
	_0xBtn1_2x.BorderSizePixel = 0
	_0xBtn1_2x.Parent = _0xFloatBox
	Instance.new("UICorner", _0xBtn1_2x).CornerRadius = UDim.new(0, 7)

	local _0xTopBar = Instance.new("Frame")
	_0xTopBar.Size = UDim2.new(1, 0, 0, 32)
	_0xTopBar.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
	_0xTopBar.BorderSizePixel = 0
	_0xTopBar.Parent = _0xMain

	local _0xTopCorner = Instance.new("UICorner")
	_0xTopCorner.CornerRadius = UDim.new(0, 10)
	_0xTopCorner.Parent = _0xTopBar

	local _0xTitle = Instance.new("TextLabel")
	_0xTitle.Size = UDim2.new(0.7, 0, 1, 0)
	_0xTitle.Position = UDim2.new(0, 10, 0, 0)
	_0xTitle.Text = "HDRX VIP - REPLAY, LINE & FIX RUN"
	_0xTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xTitle.Font = Enum.Font.GothamBold
	_0xTitle.TextSize = 10
	_0xTitle.TextXAlignment = Enum.TextXAlignment.Left
	_0xTitle.BackgroundTransparency = 1
	_0xTitle.Parent = _0xTopBar

	local _0xBtnHide = Instance.new("TextButton")
	_0xBtnHide.Size = UDim2.new(0, 26, 0, 22)
	_0xBtnHide.Position = UDim2.new(1, -56, 0, 5)
	_0xBtnHide.BackgroundColor3 = Color3.fromRGB(74, 78, 105)
	_0xBtnHide.Text = "—"
	_0xBtnHide.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xBtnHide.Font = Enum.Font.GothamBold
	_0xBtnHide.TextSize = 11
	_0xBtnHide.BorderSizePixel = 0
	_0xBtnHide.Parent = _0xTopBar
	Instance.new("UICorner", _0xBtnHide).CornerRadius = UDim.new(0, 4)

	local _0xBtnClose = Instance.new("TextButton")
	_0xBtnClose.Size = UDim2.new(0, 26, 0, 22)
	_0xBtnClose.Position = UDim2.new(1, -28, 0, 5)
	_0xBtnClose.BackgroundColor3 = Color3.fromRGB(217, 4, 41)
	_0xBtnClose.Text = "✕"
	_0xBtnClose.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xBtnClose.Font = Enum.Font.GothamBold
	_0xBtnClose.TextSize = 10
	_0xBtnClose.BorderSizePixel = 0
	_0xBtnClose.Parent = _0xTopBar
	Instance.new("UICorner", _0xBtnClose).CornerRadius = UDim.new(0, 4)

	local _0xRestore = Instance.new("TextButton")
	_0xRestore.Size = UDim2.new(0, 140, 0, 30)
	_0xRestore.Position = UDim2.new(0, 10, 0.1, 0)
	_0xRestore.BackgroundColor3 = Color3.fromRGB(114, 9, 183)
	_0xRestore.Text = "📂 HDRX VIP MENU"
	_0xRestore.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xRestore.Font = Enum.Font.GothamBold
	_0xRestore.TextSize = 10
	_0xRestore.Visible = false
	_0xRestore.Parent = _0xGui
	Instance.new("UICorner", _0xRestore).CornerRadius = UDim.new(0, 8)

	_0xBtnHide.MouseButton1Click:Connect(function() _0xMain.Visible = false; _0xRestore.Visible = true end)
	_0xRestore.MouseButton1Click:Connect(function() _0xMain.Visible = true; _0xRestore.Visible = false end)

	local _0xContent = Instance.new("Frame")
	_0xContent.Size = UDim2.new(1, -20, 1, -42)
	_0xContent.Position = UDim2.new(0, 10, 0, 37)
	_0xContent.BackgroundTransparency = 1
	_0xContent.Parent = _0xMain

	local function _0xCreateBtn(_0xP, _0xT, _0xC, _0xY, _0xX, _0xW, _0xH)
		local _0xBtn = Instance.new("TextButton")
		_0xBtn.Size = UDim2.new(0, _0xW or 260, 0, _0xH or 28)
		_0xBtn.Position = UDim2.new(0, _0xX or 0, 0, _0xY)
		_0xBtn.BackgroundColor3 = _0xC
		_0xBtn.Text = _0xT
		_0xBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		_0xBtn.Font = Enum.Font.GothamBold
		_0xBtn.TextSize = 9
		_0xBtn.BorderSizePixel = 0
		_0xBtn.Parent = _0xP
		Instance.new("UICorner", _0xBtn).CornerRadius = UDim.new(0, 6)
		return _0xBtn
	end

	-- Fitur Search Map / File JSON VIP
	local _0xSearchBox = Instance.new("TextBox")
	_0xSearchBox.Size = UDim2.new(1, 0, 0, 22)
	_0xSearchBox.Position = UDim2.new(0, 0, 0, 0)
	_0xSearchBox.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	_0xSearchBox.PlaceholderText = "🔍 Cari nama map / file..."
	_0xSearchBox.Text = ""
	_0xSearchBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	_0xSearchBox.PlaceholderColor3 = Color3.fromRGB(140, 140, 160)
	_0xSearchBox.Font = Enum.Font.Gotham
	_0xSearchBox.TextSize = 9
	_0xSearchBox.ClearTextOnFocus = false
	_0xSearchBox.BorderSizePixel = 0
	_0xSearchBox.Parent = _0xContent
	Instance.new("UICorner", _0xSearchBox).CornerRadius = UDim.new(0, 6)

	local _0xSearchPad = Instance.new("UIPadding")
	_0xSearchPad.PaddingLeft = UDim.new(0, 8)
	_0xSearchPad.PaddingRight = UDim.new(0, 8)
	_0xSearchPad.Parent = _0xSearchBox

	local _0xFileList = Instance.new("ScrollingFrame")
	_0xFileList.Size = UDim2.new(1, 0, 0, 85)
	_0xFileList.Position = UDim2.new(0, 0, 0, 26)
	_0xFileList.BackgroundColor3 = Color3.fromRGB(24, 24, 32)
	_0xFileList.BorderSizePixel = 0
	_0xFileList.CanvasSize = UDim2.new(0, 0, 0, 0)
	_0xFileList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	_0xFileList.ScrollBarThickness = 4
	_0xFileList.Parent = _0xContent
	Instance.new("UICorner", _0xFileList).CornerRadius = UDim.new(0, 6)

	local _0xUIList = Instance.new("UIListLayout")
	_0xUIList.SortOrder = Enum.SortOrder.LayoutOrder
	_0xUIList.Padding = UDim.new(0, 4)
	_0xUIList.Parent = _0xFileList

	local _0xUIPad = Instance.new("UIPadding")
	_0xUIPad.PaddingTop = UDim.new(0, 4)
	_0xUIPad.PaddingBottom = UDim.new(0, 4)
	_0xUIPad.PaddingLeft = UDim.new(0, 4)
	_0xUIPad.PaddingRight = UDim.new(0, 4)
	_0xUIPad.Parent = _0xFileList

	local _0xFileEntries = {}
	local _0xNoMatchLbl = Instance.new("TextLabel")
	_0xNoMatchLbl.Size = UDim2.new(1, 0, 0, 24)
	_0xNoMatchLbl.BackgroundTransparency = 1
	_0xNoMatchLbl.Text = "Map / file tidak ditemukan."
	_0xNoMatchLbl.TextColor3 = Color3.fromRGB(165, 165, 175)
	_0xNoMatchLbl.Font = Enum.Font.Gotham
	_0xNoMatchLbl.TextSize = 8
	_0xNoMatchLbl.Visible = false
	_0xNoMatchLbl.Parent = _0xFileList

	local function _0xApplySearchFilter()
		local _0xQuery = string.lower(_0xSearchBox.Text or ""):match("^%s*(.-)%s*$") or ""
		local _0xVisibleCount = 0

		for _, _0xEntry in ipairs(_0xFileEntries) do
			if _0xEntry.button and _0xEntry.button.Parent then
				local _0xMatched = (_0xQuery == "") or (string.find(string.lower(_0xEntry.name), _0xQuery, 1, true) ~= nil)
				_0xEntry.button.Visible = _0xMatched
				if _0xMatched then
					_0xVisibleCount = _0xVisibleCount + 1
				end
			end
		end

		_0xNoMatchLbl.Visible = (#_0xFileEntries > 0 and _0xVisibleCount == 0)
	end

	_0xSearchBox:GetPropertyChangedSignal("Text"):Connect(_0xApplySearchFilter)

	local _0xBtnRefresh = _0xCreateBtn(_0xContent, "🔄 REFRESH FILE LIST", Color3.fromRGB(58, 12, 163), 116, 0, 260, 22)
	local _0xBtnPlay    = _0xCreateBtn(_0xContent, "▶️ PLAY REPLAY", Color3.fromRGB(6, 214, 160), 142, 0, 260, 26)
	local _0xBtnLine    = _0xCreateBtn(_0xContent, "🌈 ROUTE LINE: [ON]", Color3.fromRGB(0, 150, 199), 172, 0, 260, 26)
	local _0xBtnCam     = _0xCreateBtn(_0xContent, "📷 CAM 180°: [ON]", Color3.fromRGB(38, 132, 255), 202, 0, 260, 26)
	local _0xBtnFixRun  = _0xCreateBtn(_0xContent, "🏃 FIX RUN: [OFF]", Color3.fromRGB(60, 60, 75), 232, 0, 260, 26)
	local _0xBtnLoop    = _0xCreateBtn(_0xContent, "🔁 AUTO LOOP: [OFF]", Color3.fromRGB(60, 60, 75), 262, 0, 260, 26)
	local _0xBtnCekInfo = _0xCreateBtn(_0xContent, "⏱ CEK WAKTU & UID", Color3.fromRGB(255, 183, 3), 292, 0, 260, 24)
	_0xBtnCekInfo.TextColor3 = Color3.fromRGB(15, 15, 20)

	_0xTrialLbl = Instance.new("TextLabel")
	_0xTrialLbl.Size = UDim2.new(1, 0, 0, 18)
	_0xTrialLbl.Position = UDim2.new(0, 0, 0, 320)
	_0xTrialLbl.BackgroundTransparency = 1
	_0xTrialLbl.Text = "[VIP] Trial Sisa: " .. _0xFormatHMS(_0xGetRemainingTrialSeconds())
	_0xTrialLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
	_0xTrialLbl.Font = Enum.Font.GothamBold
	_0xTrialLbl.TextSize = 9
	_0xTrialLbl.TextXAlignment = Enum.TextXAlignment.Center
	_0xTrialLbl.Parent = _0xContent

	_0xStatusLbl = Instance.new("TextLabel")
	_0xStatusLbl.Size = UDim2.new(1, 0, 0, 52)
	_0xStatusLbl.Position = UDim2.new(0, 0, 0, 340)
	_0xStatusLbl.Text = "@" .. _0xPlayer.Name .. " | UID: " .. tostring(_0xPlayer.UserId) .. " [VIP]"
	_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 255, 127)
	_0xStatusLbl.Font = Enum.Font.Gotham
	_0xStatusLbl.TextSize = 8
	_0xStatusLbl.TextWrapped = true
	_0xStatusLbl.BackgroundTransparency = 1
	_0xStatusLbl.TextXAlignment = Enum.TextXAlignment.Center
	_0xStatusLbl.Parent = _0xContent

	_0xBtnCekInfo.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() then return end
		local _0xRem = _0xGetRemainingTrialSeconds()
		local _0xBoundUid = _0xActiveBoundUid or _0xPlayer.UserId
		_0xStatusLbl.Text = "[VIP] Sisa: " .. _0xFormatHMS(_0xRem)
			.. " | Exp: " .. _0xFormatWIB(_0xActiveExpiresAt)
			.. "\nAkun: @" .. _0xPlayer.Name .. " | UID: " .. tostring(_0xBoundUid)
		_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 212, 255)
	end)

	local _0xCountdownAcc = 0
	_0xHeartbeatConn = _0xRunService.Heartbeat:Connect(function(_0xDT)
		_0xCountdownAcc = _0xCountdownAcc + (_0xDT or 0)
		if _0xCountdownAcc >= 1 then
			_0xCountdownAcc = 0
			if _0xEnforceTrialOrKick() then
				return
			end
		end

		local _0xHue = (tick() % 6) / 6
		local _0xCol = Color3.fromHSV(_0xHue, 1, 1)
		_0xNeon.Color = _0xCol
		_0xFloatStroke.Color = _0xCol
	end)

	local function _0xRefreshSpeedState()
		if _0xIs1_2xActive then
			_0xSpeedMult = 1.2
		elseif _0xIs10xActive then
			_0xSpeedMult = 10.0
		else
			_0xSpeedMult = 1.0
		end

		if _0xIs10xActive then
			_0xBtn10x.Text = "10X\nON"
			_0xBtn10x.BackgroundColor3 = Color3.fromRGB(114, 9, 183)
		else
			_0xBtn10x.Text = "10X\nOFF"
			_0xBtn10x.BackgroundColor3 = Color3.fromRGB(55, 55, 72)
		end

		if _0xIs1_2xActive then
			_0xBtn1_2x.Text = "1.2X\nON"
			_0xBtn1_2x.BackgroundColor3 = Color3.fromRGB(239, 35, 60)
		else
			_0xBtn1_2x.Text = "1.2X\nOFF"
			_0xBtn1_2x.BackgroundColor3 = Color3.fromRGB(55, 55, 72)
		end
	end

	local function _0xSet10xState(_0xEnabled)
		_0xIs10xActive = _0xEnabled
		if _0xIs10xActive then _0xIs1_2xActive = false end
		_0xRefreshSpeedState()
	end

	local function _0xSet1_2xState(_0xEnabled)
		_0xIs1_2xActive = _0xEnabled
		if _0xIs1_2xActive then _0xIs10xActive = false end
		_0xRefreshSpeedState()
	end

	_0xBtn10x.MouseButton1Click:Connect(function() _0xSet10xState(not _0xIs10xActive) end)
	_0xBtn1_2x.MouseButton1Click:Connect(function() _0xSet1_2xState(not _0xIs1_2xActive) end)

	_0xBtnLine.MouseButton1Click:Connect(function()
		_0xSetRouteVisibility(not _0xShowRoute)
		if _0xShowRoute then
			_0xBtnLine.Text = "🌈 ROUTE LINE: [ON]"
			_0xBtnLine.BackgroundColor3 = Color3.fromRGB(0, 150, 199)
		else
			_0xBtnLine.Text = "🌈 ROUTE LINE: [OFF]"
			_0xBtnLine.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
		end
	end)

	_0xBtnCam.MouseButton1Click:Connect(function()
		_0xCamFollowReplay = not _0xCamFollowReplay
		if _0xCamFollowReplay then
			_0xResetCamTracking(_0xComputeFlatCharForward())
			_0xBtnCam.Text = "📷 CAM 180°: [ON]"
			_0xBtnCam.BackgroundColor3 = Color3.fromRGB(38, 132, 255)
			_0xStatusLbl.Text = "Status: Cam 180° Aktif"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(38, 132, 255)
		else
			_0xBtnCam.Text = "📷 CAM 180°: [OFF]"
			_0xBtnCam.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
			_0xStatusLbl.Text = "Status: Cam 180° Dimatikan"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(180, 180, 180)
		end
	end)

	local function _0xSetupChar(_0xNC)
		_0xChar = _0xNC
		_0xRoot = _0xChar:WaitForChild("HumanoidRootPart")
		_0xHumanoid = _0xChar:WaitForChild("Humanoid")
		_0xHumanoid.Died:Connect(function()
			_0xIsPlaying = false
			_0xIsPaused = false
			_0xCamAnchorYaw = nil
			_0xSmoothCamYaw = nil
			_0xBtnPause.Text = "⏸\nPAUSE"
			_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
			_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)
			_0xIsFixRunActive = false
			_0xLockedMoveDir = nil
			_0xBtnFixRun.Text = "🏃 FIX RUN: [OFF]"
			_0xBtnFixRun.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
		end)
	end

	_0xPlayer.CharacterAdded:Connect(_0xSetupChar)

	local function _0xSafeState(_0xVal)
		if type(_0xVal) == "number" then
			local _0xOk, _0xEnum = pcall(function() return Enum.HumanoidStateType:FromValue(_0xVal) end)
			if _0xOk and _0xEnum then return _0xEnum end
		end
		return Enum.HumanoidStateType.Running
	end

	local function _0xParseJSON(_0xStr)
		local _0xSucc, _0xRaw = pcall(function() return _0xHttpService:JSONDecode(_0xStr) end)
		if _0xSucc and type(_0xRaw) == "table" then
			local _0xParsed = {}
			local _0xSlot = _0xRaw
			if _0xRaw[1] and _0xRaw[1][1] and type(_0xRaw[1][1]) == "table" then
				_0xSlot = _0xRaw[1]
			end
			for _, _0xItem in ipairs(_0xSlot) do
				if type(_0xItem) == "table" and type(_0xItem.Position) == "table" and #_0xItem.Position >= 3 then
					local _0xPos = Vector3.new(_0xItem.Position[1], _0xItem.Position[2], _0xItem.Position[3])
					local _0xVel = (type(_0xItem.RawVelocity) == "table" and #_0xItem.RawVelocity >= 3)
						and Vector3.new(_0xItem.RawVelocity[1], _0xItem.RawVelocity[2], _0xItem.RawVelocity[3])
						or Vector3.zero
					local _0xCF = (type(_0xItem.CFrame) == "table" and #_0xItem.CFrame >= 12)
						and CFrame.new(table.unpack(_0xItem.CFrame))
						or CFrame.new(_0xPos)
					table.insert(_0xParsed, {
						CFrame = _0xCF,
						Position = _0xPos,
						RawVelocity = _0xVel,
						CurrentState = _0xSafeState(_0xItem.CurrentState)
					})
				end
			end
			if #_0xParsed > 0 then
				_0xRecordedData = _0xParsed
				_0xRunRouteAndSpeedAnalysis(_0xRecordedData)
				return true
			end
		end
		return false
	end

	local function _0xEncodeSpaces(_0xStr)
		return (_0xStr:gsub(" ", "%%20"))
	end

	local function _0xFormatLabelFromFile(_0xFileName)
		local _0xBase = _0xFileName:gsub("%.json$", "")
		_0xBase = _0xBase:gsub("[._-]+", " "):gsub("^%s*(.-)%s*$", "%1")
		local _0xFormatted = _0xBase:gsub("(%a)([%w']*)", function(_0xFirst, _0xRest)
			return string.upper(_0xFirst) .. string.lower(_0xRest)
		end)
		return (_0xFormatted ~= "" and _0xFormatted) or _0xFileName
	end

	local function _0xFetchReleaseAssetList()
		local _0xOk, _0xRawApi = pcall(function()
			return game:HttpGet(_0xReleaseApiUrl)
		end)

		if _0xOk and type(_0xRawApi) == "string" and #_0xRawApi > 0 then
			_0xRawApi = _0xRawApi:gsub("^\239\187\191", "")
			local _0xDecOk, _0xDecoded = pcall(function()
				return _0xHttpService:JSONDecode(_0xRawApi)
			end)

			if _0xDecOk and type(_0xDecoded) == "table" and type(_0xDecoded.assets) == "table" then
				local _0xFound = {}
				for _, _0xAsset in ipairs(_0xDecoded.assets) do
					if type(_0xAsset) == "table" and type(_0xAsset.name) == "string" then
						if _0xAsset.name:match("%.json$") then
							local _0xDownloadUrl = (type(_0xAsset.browser_download_url) == "string" and _0xAsset.browser_download_url ~= "")
								and _0xAsset.browser_download_url
								or (_0xReleaseBaseUrl .. _0xEncodeSpaces(_0xAsset.name))
							table.insert(_0xFound, {
								label = _0xFormatLabelFromFile(_0xAsset.name),
								file = _0xAsset.name,
								url = _0xDownloadUrl,
							})
						end
					end
				end

				table.sort(_0xFound, function(_0xA, _0xB)
					return string.lower(_0xA.label) < string.lower(_0xB.label)
				end)

				if #_0xFound > 0 then
					return _0xFound, true
				end
			end
		end

		local _0xFallbackCopy = {}
		for _, _0xItem in ipairs(_0xFallbackMaps) do
			table.insert(_0xFallbackCopy, {
				label = _0xItem.label,
				file = _0xItem.file,
				url = _0xReleaseBaseUrl .. _0xEncodeSpaces(_0xItem.file),
			})
		end
		return _0xFallbackCopy, false
	end

	local function _0xFetchReleaseJson(_0xMapInfo)
		local _0xCacheKey = _0xMapInfo.file
		if _0xRawJsonCache[_0xCacheKey] then
			return true, _0xRawJsonCache[_0xCacheKey]
		end

		local _0xUrl = _0xMapInfo.url or (_0xReleaseBaseUrl .. _0xEncodeSpaces(_0xMapInfo.file))
		local _0xOk, _0xBody = pcall(function()
			return game:HttpGet(_0xUrl)
		end)

		if not _0xOk or type(_0xBody) ~= "string" or #_0xBody == 0 then
			return false, "Gagal ambil JSON (" .. tostring(_0xBody) .. ")"
		end

		_0xBody = _0xBody:gsub("^\239\187\191", "")
		_0xRawJsonCache[_0xCacheKey] = _0xBody
		return true, _0xBody
	end

	local function _0xRenderMapButtons(_0xMapList)
		_0xFileEntries = {}
		_0xNoMatchLbl.Visible = false

		for _, _0xChild in ipairs(_0xFileList:GetChildren()) do
			if _0xChild:IsA("TextButton") or (_0xChild:IsA("TextLabel") and _0xChild ~= _0xNoMatchLbl) then
				_0xChild:Destroy()
			end
		end

		for _, _0xMapInfo in ipairs(_0xMapList) do
			local _0xDisp = _0xMapInfo.label
			local _0xFB = Instance.new("TextButton")
			_0xFB.Size = UDim2.new(1, 0, 0, 24)
			_0xFB.BackgroundColor3 = Color3.fromRGB(38, 38, 50)
			_0xFB.Text = "🌐 " .. _0xDisp
			_0xFB.TextColor3 = Color3.fromRGB(220, 220, 220)
			_0xFB.Font = Enum.Font.Gotham
			_0xFB.TextSize = 9
			_0xFB.TextXAlignment = Enum.TextXAlignment.Left
			_0xFB.Parent = _0xFileList
			Instance.new("UICorner", _0xFB).CornerRadius = UDim.new(0, 4)

			table.insert(_0xFileEntries, {
				name = _0xDisp,
				button = _0xFB,
			})

			_0xFB.MouseButton1Click:Connect(function()
				if _0xEnforceTrialOrKick() then return end
				if _0xIsFetchingMap then
					_0xStatusLbl.Text = "Status: Tunggu proses load map selesai..."
					_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
					return
				end

				_0xIsFetchingMap = true
				_0xStatusLbl.Text = "Status: Mengunduh [" .. _0xDisp .. "]..."
				_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 212, 255)

				task.spawn(function()
					local _0xOk, _0xContentOrErr = _0xFetchReleaseJson(_0xMapInfo)
					if _0xOk then
						_0xStatusLbl.Text = "Status: Memproses [" .. _0xDisp .. "]..."
						task.wait()
						if _0xParseJSON(_0xContentOrErr) then
							_0xStatusLbl.Text = "Status: Loaded [" .. _0xDisp .. "] (" .. #_0xRecordedData .. " Frame)"
							_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 255, 127)
						else
							_0xStatusLbl.Text = "Status: Format JSON tidak valid!"
							_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
						end
					else
						_0xStatusLbl.Text = "Status: " .. tostring(_0xContentOrErr)
						_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
					end
					_0xIsFetchingMap = false
				end)
			end)
		end

		_0xApplySearchFilter()
	end

	local function _0xLoadFiles(_0xShowFeedback)
		if _0xIsRefreshingList then return end
		_0xIsRefreshingList = true

		if _0xShowFeedback then
			_0xStatusLbl.Text = "Status: Mengambil daftar map dari GitHub..."
			_0xStatusLbl.TextColor3 = Color3.fromRGB(0, 212, 255)
		end

		task.spawn(function()
			local _0xMaps, _0xFromApi = _0xFetchReleaseAssetList()
			_0xRenderMapButtons(_0xMaps)
			if _0xShowFeedback then
				if _0xFromApi then
					_0xStatusLbl.Text = "Status: " .. tostring(#_0xMaps) .. " map otomatis dimuat dari rilis."
					_0xStatusLbl.TextColor3 = Color3.fromRGB(112, 224, 0)
				else
					_0xStatusLbl.Text = "Status: Memakai daftar cadangan (" .. tostring(#_0xMaps) .. " map)."
					_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
				end
			end
			_0xIsRefreshingList = false
		end)
	end

	_0xBtnRefresh.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() then return end
		_0xLoadFiles(true)
	end)

	local function _0xStartReplay(_0xSrcData, _0xStartIdx)
		if _0xEnforceTrialOrKick() then return end
		_0xReplaySrc = _0xSrcData
		_0xReplayIdx = _0xStartIdx or 1
		_0xIsPlaying = true
		_0xIsPaused = false
		_0xResetCamTracking(_0xReplaySrc[_0xReplayIdx] and _0xReplaySrc[_0xReplayIdx].CFrame.LookVector or nil)
		_0xBtnPause.Text = "⏸\nPAUSE"
		_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
		_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)

		task.spawn(function()
			local _0xTargetFPS = 60
			local _0xAccTime = 0
			while _0xIsPlaying and not _0xTrialExpired do
				while _0xIsPlaying and not _0xTrialExpired and _0xReplayIdx <= #_0xReplaySrc do
					local _0xDT = _0xRunService.Heartbeat:Wait()
					if not _0xIsPaused then
						_0xAccTime = _0xAccTime + (_0xDT * _0xSpeedMult)
						local _0xFrameTime = 1 / _0xTargetFPS
						while _0xAccTime >= _0xFrameTime and _0xIsPlaying and not _0xTrialExpired and _0xReplayIdx <= #_0xReplaySrc do
							_0xAccTime = _0xAccTime - _0xFrameTime
							local _0xData = _0xReplaySrc[_0xReplayIdx]
							if not _0xRoot or not _0xHumanoid then break end
							local _0xRawH = Vector3.new(_0xData.RawVelocity.X, 0, _0xData.RawVelocity.Z)
							local _0xStableH = Vector3.zero
							if _0xRawH.Magnitude > 0.1 then
								_0xStableH = _0xRawH.Unit * (_0xAvgSpeed * _0xSpeedMult)
							end
							_0xRoot.AssemblyLinearVelocity = Vector3.new(_0xStableH.X, _0xData.RawVelocity.Y * _0xSpeedMult, _0xStableH.Z)
							_0xRoot.CFrame = _0xRoot.CFrame:Lerp(_0xData.CFrame, 0.45)
							if _0xData.CurrentState == Enum.HumanoidStateType.Jumping
								or _0xData.CurrentState == Enum.HumanoidStateType.Freefall
								or _0xData.CurrentState == Enum.HumanoidStateType.Running then
								_0xHumanoid:ChangeState(_0xData.CurrentState)
							end
							_0xReplayIdx = _0xReplayIdx + 1
						end
					end
				end
				if not _0xIsPlaying or _0xTrialExpired then break end
				if _0xIsLoopActive and #_0xReplaySrc > 0 then
					_0xReplayIdx = 1
					_0xAccTime = 0
					_0xResetCamTracking(_0xReplaySrc[1] and _0xReplaySrc[1].CFrame.LookVector or nil)
					if _0xRoot then
						_0xRoot.AssemblyLinearVelocity = Vector3.zero
						_0xRoot.CFrame = _0xReplaySrc[1].CFrame
					end
					if _0xHumanoid then _0xHumanoid:ChangeState(Enum.HumanoidStateType.Running) end
					_0xStatusLbl.Text = "Status: Auto Loop Mengulang ke Awal..."
					_0xStatusLbl.TextColor3 = Color3.fromRGB(6, 214, 160)
					task.wait(0.05)
				else
					break
				end
			end
			if not _0xIsPaused and not _0xTrialExpired then
				if _0xHumanoid then _0xHumanoid:ChangeState(Enum.HumanoidStateType.Running) end
				_0xIsPlaying = false
				_0xCamAnchorYaw = nil
				_0xSmoothCamYaw = nil
				_0xBtnPause.Text = "⏸\nPAUSE"
				_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
				_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)
				_0xStatusLbl.Text = "Status: Replay Selesai"
				_0xStatusLbl.TextColor3 = Color3.fromRGB(180, 180, 180)
			end
		end)
	end

	_0xBtnPlay.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() then return end
		if #_0xRecordedData == 0 then
			_0xStatusLbl.Text = "Status: Pilih map terlebih dahulu!"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 75, 75)
			return
		end
		if _0xIsPlaying then _0xIsPlaying = false; task.wait(0.1) end
		local _0xStartIdx = _0xFindNearest(_0xRecordedData)
		if _0xRoot then _0xRoot.CFrame = _0xRecordedData[_0xStartIdx].CFrame end
		task.wait(0.1)
		_0xStatusLbl.Text = "Status: Memutar dari Rute Terdekat (Idx: " .. _0xStartIdx .. ")..."
		_0xStatusLbl.TextColor3 = Color3.fromRGB(6, 214, 160)
		_0xStartReplay(_0xRecordedData, _0xStartIdx)
	end)

	_0xBtnPause.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() then return end
		if not _0xIsPlaying or #_0xReplaySrc == 0 then return end
		_0xIsPaused = not _0xIsPaused
		if _0xIsPaused then
			_0xBtnPause.Text = "▶\nPLAY"
			_0xBtnPause.BackgroundColor3 = Color3.fromRGB(6, 214, 160)
			_0xBtnPause.TextColor3 = Color3.fromRGB(15, 15, 20)
			_0xStatusLbl.Text = "Status: Replay Di-Pause"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(255, 183, 3)
		else
			_0xBtnPause.Text = "⏸\nPAUSE"
			_0xBtnPause.BackgroundColor3 = Color3.fromRGB(255, 183, 3)
			_0xBtnPause.TextColor3 = Color3.fromRGB(20, 20, 25)
			_0xStatusLbl.Text = "Status: Memutar Replay..."
			_0xStatusLbl.TextColor3 = Color3.fromRGB(6, 214, 160)
			_0xReplayIdx = _0xFindNearest(_0xReplaySrc)
			_0xResetCamTracking(_0xReplaySrc[_0xReplayIdx] and _0xReplaySrc[_0xReplayIdx].CFrame.LookVector or nil)
		end
	end)

	_0xBtnLoop.MouseButton1Click:Connect(function()
		_0xIsLoopActive = not _0xIsLoopActive
		if _0xIsLoopActive then
			_0xBtnLoop.Text = "🔁 AUTO LOOP: [ON]"
			_0xBtnLoop.BackgroundColor3 = Color3.fromRGB(114, 9, 183)
			_0xStatusLbl.Text = "Status: Auto Loop Aktif"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(114, 9, 183)
		else
			_0xBtnLoop.Text = "🔁 AUTO LOOP: [OFF]"
			_0xBtnLoop.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
			_0xStatusLbl.Text = "Status: Auto Loop Dimatikan"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(180, 180, 180)
		end
	end)

	_0xBtnFixRun.MouseButton1Click:Connect(function()
		if _0xEnforceTrialOrKick() then return end
		_0xIsFixRunActive = not _0xIsFixRunActive
		if _0xIsFixRunActive then
			_0xLockedMoveDir = _0xComputeFlatCharForward()
			_0xBtnFixRun.Text = "🏃 FIX RUN: [ON]"
			_0xBtnFixRun.BackgroundColor3 = Color3.fromRGB(46, 196, 182)
			_0xStatusLbl.Text = "Status: Fix Run Aktif (Arah Karakter)"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(46, 196, 182)
			if _0xHumanoid then _0xHumanoid.WalkSpeed = 22 end
		else
			_0xLockedMoveDir = nil
			_0xBtnFixRun.Text = "🏃 FIX RUN: [OFF]"
			_0xBtnFixRun.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
			_0xStatusLbl.Text = "Status: Fix Run Dimatikan"
			_0xStatusLbl.TextColor3 = Color3.fromRGB(180, 180, 180)
			if _0xHumanoid then
				_0xHumanoid.WalkSpeed = 16
				_0xHumanoid:Move(Vector3.zero, false)
			end
		end
	end)

	_0xRenderConn = _0xRunService.RenderStepped:Connect(function(_0xRenderDT)
		if _0xTrialExpired then return end
		if _0xIsPlaying and not _0xIsPaused and #_0xReplaySrc > 0 then
			local _0xIdx = math.clamp(_0xReplayIdx, 1, #_0xReplaySrc)
			local _0xCurrFrame = _0xReplaySrc[_0xIdx]
			local _0xNextFrame = _0xReplaySrc[math.min(_0xIdx + 3, #_0xReplaySrc)]
			_0xAlignCameraNaturally(_0xCurrFrame, _0xNextFrame, _0xRenderDT)
		end
		if _0xIsFixRunActive and _0xHumanoid and _0xRoot and _0xHumanoid.Health > 0 then
			if not _0xLockedMoveDir or _0xLockedMoveDir.Magnitude < 1e-4 then
				_0xLockedMoveDir = _0xComputeFlatCharForward()
			end
			_0xHumanoid:Move(_0xLockedMoveDir, false)
		end
	end)

	_0xBtnClose.MouseButton1Click:Connect(function()
		_0xIsPlaying = false
		_0xIsFixRunActive = false
		_0xLockedMoveDir = nil
		_0xCamAnchorYaw = nil
		_0xSmoothCamYaw = nil
		if _0xHumanoid then
			_0xHumanoid.WalkSpeed = 16
			_0xHumanoid:Move(Vector3.zero, false)
		end
		_0xClearVisualRoute()
		if _0xHeartbeatConn then _0xHeartbeatConn:Disconnect() end
		if _0xRenderConn then _0xRenderConn:Disconnect() end
		_0xGui:Destroy()
	end)

	_0xLoadFiles(false)
end

_0xShowKeyInputGate(_0xStartMainMenu)
