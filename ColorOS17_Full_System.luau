--!nonstrict
--=====================================================================
-- ColorOS 17 / OPPO Find X9 Ultra (Canyon Orange Edition)
-- One client-side script for a Roblox executor.
--
-- 1. Core: settings you can tune, springs, touch, files, saved state, fonts and icons
-- 2. Phone body: 3D tool, frame, side buttons, start-up, lock screen, raising it and putting it away
-- 3. Music pill, home screen, blur, quick settings
-- 4. Apps, camera and gallery
-- 5. Opening, closing, recent apps and swipes
--=====================================================================

local BUILD = "28 December, no. 30" -- also in Settings > About device > Version

local Environment = getgenv and getgenv() or _G

-- Running the script again stops the previous copy first (loops, connections, windows and the 3D phone)
if type(Environment.ColorOS17) == "table" and Environment.ColorOS17.Destroy then
	pcall(Environment.ColorOS17.Destroy)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local CaptureService = game:GetService("CaptureService")
local LocalPlayer = Players.LocalPlayer

-- Roblox cuts pixels to whole numbers (13.9 becomes 13). This rounds to the nearest whole pixel instead.
local RobloxUDim2 = UDim2
local UDim2 = {
	new = function(scaleX, x, scaleY, y)
		return RobloxUDim2.new(scaleX or 0, math.round(x or 0), scaleY or 0, math.round(y or 0))
	end,
}

--=====================================================================
-- MOTION: every speed, bounce and duration lives here
--=====================================================================

local Motion = {
	Speed = 1, -- multiplies every spring; Settings > Animation speed changes it

	-- Springs. Frequency: higher = faster. Damping: 1 = no bounce, lower = more bounce, above 1 = no bounce and a softer end.
	-- Precision: how close counts as "arrived" (pixels for things measured in pixels).
	-- Vertical: another spring for up and down.
	-- [ColorOS] = read from the ColorOS 17 home screen.
	AppOpen = { Frequency = 3.26, Damping = 1.12 }, -- [ColorOS] window grows to full screen
	AppClose = { Frequency = 2.01, Damping = 0.84 }, -- [ColorOS] back into its icon, by back or a button
	AppHome = { Frequency = 1.74, Damping = 0.82, Vertical = { Frequency = 1.67, Damping = 0.80 } }, -- [ColorOS] sent home by a finger
	AppAlert = { Frequency = 2.2, Damping = 1 }, -- [Video] into the live alert, for an app that has one
	ThrowSize = 2.6, -- an app you throw shrinks at most this fast (1 = the whole way from full screen to icon in a second)
	ThrowSpeed = 1700, -- and flies at most this many pixels per second
	AppToCard = { Frequency = 2.1, Damping = 0.80 }, -- to its card in recent apps
	CornersOpen = { Frequency = 3.18, Damping = 1 }, -- [ColorOS] round corners of the window
	CornersClose = { Frequency = 2.76, Damping = 1 }, -- [ColorOS]
	-- [Video] = measured frame by frame in a screen recording of ColorOS 16. Sizes: 0 = icon, 1 = full screen.
	IconGone = 0.53, -- [Video] above this size the window shows only the app
	IconWhole = 0.28, -- [Video] below this size it shows only the icon, in between they are mixed
	-- [Video] An app without an icon on this page shrinks towards a point and is always as see-through as it is small.
	AppAway = { Frequency = 2.5, Damping = 1 },
	AwaySize = 0.05, -- how wide it is at the end, as a part of the screen
	AwayY = 0.302, -- where that point is: 0 = top of the screen, 1 = bottom
	Away = { Frequency = 8, Damping = 1, Precision = 0.002 }, -- how fast an app you let go of becomes that see-through
	HomeSize = 0.91, -- [Video] how small the home screen gets behind an open app
	HomeBlur = { 0.15, 0.35, 0.6, 1 }, -- how far away the home screen is when each of its four blur levels is fully there
	Shape = { Frequency = 8, Damping = 1 }, -- a carried app has the shape of the screen; let go, it turns square on its way to the icon
	Lock = { Frequency = 3.4, Damping = 0.92, Precision = 0.2 },
	-- [Video] After unlocking, the home screen comes in from far outside and much bigger, around the middle of the screen.
	HomeIn = { Frequency = 2.8, Damping = 1 },
	HomeInSize = 3.2, -- how big it is at the start
	HomeInWait = 0.2, -- seconds with only the wallpaper
	HomeInLag = 0.07, -- how many seconds later the outermost icons start than the middle
	QuickSettings = { Frequency = 2.86, Damping = 1 }, -- [ColorOS]
	-- [Video] The rows of quick settings on the way down. Distances are in phone pixels.
	-- [Video] From notifications to quick settings: one panel comes in, the other fades and gets a bit smaller.
	PanelSwap = { Frequency = 2.6, Damping = 1, Precision = 0.002 },
	PanelLeaves = 0.94, -- how small the other one gets
	PanelTop = 44, -- a finger that comes down this close to the top edge pulls out the panel of that half
	Menu = { Frequency = 4.2, Damping = 0.9 }, -- the small menu of the three dots
	RowSize = 0.83, -- how wide a row is at the start
	RowRise = 24, -- how far above its place the first row starts
	RowSqueeze = 0.28, -- [Video] how much closer together the rows are at the start (0 = not at all, 1 = all in one place)
	RowLag = 0.3, -- how much later the last row starts, as a part of the pull
	RowOver = 60, -- how far the first row goes on when you pull once more past the end
	RowSpread = 140, -- how much further than that the last one goes
	-- Roblox cannot blur a GUI. So several faint copies of the screen lie on each other and move apart: together they look
	-- blurred, and more so the further you pull. More copies = smoother and heavier; 0 = off.
	MeltApp = 0.3, -- how far a panel is pulled when an app that still closes behind it is gone
	HazeCopies = 8,
	HazeSpread = 7, -- how far apart they get
	HazeEnds = { 0.25, 0.52 }, -- how far the panel is pulled when they start to give way to the softer pictures, and when they are gone
	HazeParts = 1600, -- all copies together have about this many parts at most: a full page gets fewer copies
	-- The real pixel blur (Settings > Real blur). Off = the faint copies above.
	PixelFull = 0.72, -- how far the panel is pulled when it is as soft as it gets
	PixelCheck = 0.5, -- seconds between two looks whether the screen has changed
	PixelRest = 4, -- a page that never rests gets a new picture after this many seconds
	StartWork = 0.012, -- seconds of work per frame while the pictures of the start are fetched
	PixelWork = 0.003, -- seconds of work per frame while the pictures are made
	PixelWorkMoving = 0.001, -- the same while something on the phone moves
	PixelLens = 24, -- how much the game is blurred behind the panel when the camera is open
	ShadeDark = 0.42, -- how dark the background gets, 0 to 1
	ShadeDarkest = 0.66, -- the same over a white app
	PanelCard = 0.86, -- [Video] how big the cards of the notification panel are when they start to appear
	TileSheet = { Frequency = 2.86, Damping = 1 }, -- "Tap a tile to add" coming up and going away
	MusicCard = { Frequency = 2.5, Damping = 0.745 }, -- [ColorOS] live alert: grows to 103% in 0.3 seconds, then settles
	PillAway = { Frequency = 2.2, Damping = 1, Precision = 0.004 }, -- [Video] the pill shrinks into the camera
	PillBack = { Frequency = 2.77, Damping = 0.69, Precision = 0.004 }, -- [Video] and grows out of it again, 5% too far at first
	PillInk = { Frequency = 3, Damping = 1 }, -- its picture and sound wave appear when a window has become the pill
	PillSqueeze = 0.67, -- [Video] how narrow the pill gets while it changes from one alert to the next
	PillSwipe = 40, -- finger travel that squeezes it that far; half of it is enough to change
	PillNext = -1, -- which way a finger goes to the next alert: -1 = left, 1 = right
	PillHold = 0.5, -- [Video] seconds to hold a live alert until its app opens
	PillReturnsAt = 0.1, -- the live alert comes back when a closing panel is down to this (1 = open)
	PillReturns = 0.03, -- and this many seconds later
	CardGone = { Frequency = 6, Damping = 1, Precision = 0.004 }, -- the other cards fade, when you open the app of one
	AlertFade = { Frequency = 14, Damping = 1, Precision = 0.004 }, -- what is on a card or in an app fades as soon as it goes back into the pill
	Pages = { Frequency = 2.52, Damping = 0.90 }, -- [ColorOS]
	SettingsPage = { Frequency = 2.6, Damping = 1, Precision = 0.0005 }, -- a page of the settings, My Files, Phone or Phone Manager coming in from the right
	AppTab = { Frequency = 4, Damping = 1, Precision = 0.002 }, -- the other first page of such an app, after a tap on its tab, fades in
	DialPad = { Frequency = 2.6, Damping = 0.95, Precision = 0.0005 }, -- the number keys of the Phone app coming up and going away
	CallScreen = { Frequency = 2.6, Damping = 1, Precision = 0.0005 }, -- the dark screen of a call coming up and going away
	CallRings = 4, -- seconds until a call is answered
	CallEnds = 1.2, -- seconds "Call ended" can be read
	Score = { Frequency = 0.9, Damping = 1, Precision = 0.05 }, -- the points of Phone Manager counting up or down
	ScoreLooks = 1.4, -- seconds Phone Manager looks through the phone
	ScoreEach = 0.35, -- seconds it takes for every app it closes
	ChromeTabs = { Frequency = 2.8, Damping = 0.95, Precision = 0.0005 }, -- the page shrinking into its card between all tabs, and back
	ChromeBar = { Frequency = 4, Damping = 1, Precision = 0.001 }, -- the address growing over the whole bar when you type
	ChromeProgress = { Frequency = 3, Damping = 1, Precision = 0.002 }, -- the blue line while a page loads
	WebGlide = { Frequency = 0.5, Damping = 1, Precision = 0.2 }, -- a page gliding on after you let go: less = further
	ChromeStays = 900, -- seconds a page stays ready after you leave Chrome
	WebWork = 0.006, -- seconds of work per frame for pages: more = faster pages, less fluent phone
	WebWorkLoading = 0.014, -- the same while the page you look at loads and nothing moves
	WebWorkMoving = 0.0015, -- the same while something on the phone moves
	RobloxStays = 120, -- seconds a game goes on after you leave the app: Chrome and the game need a lot of memory
	TikTokMenu = { Frequency = 3, Damping = 1, Precision = 0.001 }, -- the menu of TikTok sliding in from the left, and back
	WebLiving = 3, -- this many tabs stay ready. The others load their page again when you go back to them
	WebLive = 15, -- seconds until the page you read is asked whether something is new on it
	WebLiveSlow = 120, -- a page on which nothing changes is asked less and less often, at last this many seconds apart
	WebSharp = 1.6, -- pixels of a real website for each pixel of the phone on your screen: more = crisper letters, less = less work
	WebLoudness = 2, -- how much quieter websites get when you turn the volume down: at half volume 0.5 ^ 2 = a quarter as loud
	PhotoWait = 8, -- longest wait in seconds for a photo from the web helper
	VideoWait = 90, -- and for a video, which has to be cut first
	WebHelperWait = 5, -- seconds between two looks whether the web helper on the PC is there, while Chrome is open
	WebPatience = 25, -- seconds until a site that doesn't answer is given up
	WebAtOnce = 6, -- downloads at the same time
	WebKeeps = 24 * 1024 * 1024, -- bytes of files and pictures that are kept for the next page
	WebAhead = 1, -- so many screens above and below the one you see are drawn in advance
	WebBack = 6, -- so many pages before and after this one are kept whole, so going back takes no time
	SettingsWait = 0.25, -- seconds until the networks appear after Wi-Fi is switched on
	Calculator = { Frequency = 3.2, Damping = 0.9 }, -- its keys, menu and history page
	Press = { Frequency = 6.0, Damping = 0.72 },
	Switch = { Frequency = 2.5, Damping = 0.70 }, -- [ColorOS]
	Volume = { Frequency = 3.4, Damping = 0.90 },
	Tiles = { Frequency = 3.4, Damping = 0.80, Precision = 0.2 },
	PhoneSize = { Frequency = 5.0, Damping = 0.90 },
	PhoneMove = { Frequency = 2.6, Damping = 0.86, Precision = 0.2 }, -- the whole phone, after you let go of the bar under it
	Shake = { Frequency = 10.0, Damping = 0.70, Precision = 0.1 },
	Raise = { Frequency = 2.2, Damping = 0.84 }, -- phone coming up and going away
	Recents = { Frequency = 3.0, Damping = 0.92 }, -- recent apps fading in, cards moving sideways
	RecentsIn = { Frequency = 2.1, Damping = 0.80 }, -- [Video] cards coming in from the left when recent apps open on the home screen
	Card = { Frequency = 2.5, Damping = 0.99, Precision = 0.2 }, -- [ColorOS] a card thrown away
	Back = { Frequency = 4.5, Damping = 0.80 }, -- back arrow
	Zoom = { Frequency = 3.0, Damping = 1 }, -- camera zoom
	Dial = { Frequency = 4.0, Damping = 1, Precision = 0.004 }, -- the zoom dial fading in and out
	DialStays = 0.9, -- seconds it stays after you let go
	DialTurn = 25.5, -- [Video] degrees it turns for 2.7 times the zoom
	LensOpen = { Frequency = 3.4, Damping = 1 }, -- your view gliding into the camera and back
	LensHole = { Frequency = 6, Damping = 1, Precision = 0.004 }, -- the picture coming up when the camera was opened from recent apps
	LensHaze = { Frequency = 2.0, Damping = 1, Precision = 0.1 }, -- the blur when the camera starts or changes
	LensHazeSize = 22,
	LensTurn = 0.6, -- degrees the view turns for each pixel your finger moves on the picture, at 1x
	SelfieReach = 4.5, -- studs from your face to the front camera
	ShotLongest = 0.6, -- most seconds the picture stays black for a photo
	SharpPhotos = true, -- true = the view narrows for a moment, so photos use the whole screen and are sharper
	Blink = { Frequency = 4.0, Damping = 1, Precision = 0.004 }, -- the shutter opening again after a photo
	Record = { Frequency = 4.0, Damping = 0.85, Precision = 0.004 }, -- the red dot of the shutter turning into a stop button
	Flip = { Frequency = 2.6, Damping = 0.8, Precision = 0.1 }, -- the arrows on the button for the other camera
	Photo = { Frequency = 2.6, Damping = 0.86 }, -- photo growing out of the gallery
	PhotoZoom = { Frequency = 3.0, Damping = 1, Precision = 0.1 }, -- zooming and moving inside an open photo
	PhotoTapZoom = 2.5, -- how much two taps zoom in
	PhotoMostZoom = 8,
	WheelZoom = 1.3, -- how much one step of the mouse wheel zooms, in photos and in the camera
	-- [Video, system files] The volume and brightness bars
	Waves = { Frequency = 2.4, Damping = 1, Precision = 0.004 }, -- the waves of the speaker coming and going
	SunTurn = 135, -- degrees the sun turns from dark to bright
	SliderEnd = { Frequency = 3, Damping = 0.8, Precision = 0.004 }, -- a bar that was pulled past its end springs back
	VolumeStep = 1 / 16,
	VolumeAgain = { 0.5, 0.33 }, -- holding a volume key: seconds until the second step, and between the ones after it
	MirrorWait = 0.5, -- seconds you hold the brightness bar before the panel clears away
	Mirror = { Frequency = 3, Damping = 1, Precision = 0.004 },
	-- [Video] The round and wide controls in quick settings, and the windows that grow out of them
	TileLit = { Frequency = 3.5, Damping = 1, Precision = 0.004 }, -- a control changing colour
	TilePlay = { Frequency = 1.5, Damping = 1, Precision = 0.004 }, -- its picture turning or being drawn
	TilesGone = 0.25, -- how far a tile's window is open when the tiles behind it are gone
	TileWindow = { Frequency = 3, Damping = 1, Precision = 0.001 },
	Knob = { Frequency = 3.4, Damping = 0.9, Precision = 0.05 }, -- the blue circle of ring, vibrate, silent
	Note = { Frequency = 2.6, Damping = 1, Precision = 0.004 }, -- "Flashlight on" in place of the first lines
	NoteStays = 2, -- seconds
	-- [System files] The clock app
	ClockPage = { Frequency = 3, Damping = 1 }, -- a page coming in after a tap on a tab
	ClockSheet = { Frequency = 2.6, Damping = 0.95 }, -- "New alarm" and "Add city" coming up
	Wheel = { Frequency = 2.2, Damping = 1, Precision = 0.002 }, -- number wheels
	WheelRoll = 0.22, -- how far a pushed wheel rolls on: seconds at the speed of your finger
	Slider = { Frequency = 5.0, Damping = 1 }, -- volume and brightness bars when a button changes them
	Fade = { Frequency = 2.6, Damping = 1, Precision = 0.004 }, -- messages, screen on, camera flash

	-- Fingers. Distances are in phone pixels.
	PressedSize = 0.89, -- how small an icon gets while it is held
	FlickTime = 0.18, -- a flick counts as if it kept going for this many seconds
	TapTime = 0.2, -- something caught and let go within this time carries on at its old speed
	TapSlop = 6, -- a finger that moves less than this is a tap
	TouchSlop = 9, -- the same for a real finger, in screen pixels: on a small phone it still may shake this much
	DoubleTap = 0.32, -- most seconds between two taps that belong together
	PageSlop = 8, -- sideways movement before a page starts to turn
	EdgePull = 0.3, -- how far things follow past their end (0 = not at all, 1 = fully)
	AppDrag = 520, -- finger travel that takes an app from icon size to full screen
	CarryLeast = 0.45, -- a carried app hardly gets smaller than this
	QuickSettingsDrag = 380, -- also for the notification panel
	MusicCardDrag = 142,
	UnlockDistance = 120,
	FlickSpeed = 350, -- pixels per second that count as a flick on the home bar
	-- [Video] the same swipe on the home screen: from this height on the last app comes in from the left and follows the finger
	HomeLift = 30,
	HomeShrink = 0.77, -- how much smaller its card gets on the way from the bottom of the screen to the top
	HomeLeast = 0.605, -- the smallest it gets, as part of the screen
	HomeAside = 0.78, -- how far to the left of the finger's way it stays, as part of its own width
	HomeHand = { Frequency = 3.4, Damping = 1 }, -- how fast it catches up with the finger
	RecentsLift = 90, -- lift an app this far and pause to see recent apps
	-- [Video] The stack of recent apps. A card that is u places from the front lies Spread * (e ^ (Curve * u) - 1) to the right.
	StackSpread = 75.9,
	StackCurve = 1.22,
	StackStep = 181, -- finger travel from one card to the next
	StackShrink = 0.965, -- size of the card behind the front one
	StackGrow = 1.013, -- size of the card that was pushed aside
	CardThrow = 0.25, -- pull a card up this part of its height to close it; a flick needs less
	CardSteep = 0.6, -- a finger that goes up at least this much for each pixel sideways pulls a card up instead of moving the row
	FlatGap = 19, -- room between the cards when they are not stacked
	CardSize = 0.589, -- [Video] window size used for recent app cards (0 = icon, 1 = full screen)
	BackDistance = 44,
	ZoomDrag = 88, -- [Video] finger travel along the zoom numbers that zooms about 2.7 times

	VolumeStays = 2.8, -- seconds the volume bar stays after the last touch
	ToastStays = 1.6,
	PowerHold = 2.5, -- seconds to hold the power button to start the phone

	-- Start-up, in seconds. "Full" is the long original; Settings > Full start-up animation picks it.
	BootQuick = { LogoIn = 0.35, LogoHold = 0.8, LogoOut = 0.3, Pause = 0.1, WordHold = 0.2, Fps = 45, Loops = 0, FadeOut = 0.35, Reveal = 0.4 },
	BootFull = { LogoIn = 0.5, LogoHold = 3.0, LogoOut = 0.55, Pause = 0.25, WordHold = 10, Fps = 30, Loops = 3, FadeOut = 0.65, Reveal = 0.65 },
}

--=====================================================================
-- CLEAN-UP: everything given to Keep() is undone by Destroy()
--=====================================================================

local Running = true
local RootScope = {}
local Scope = RootScope -- an app that is being built uses its own list, emptied when the app closes

local function Keep(item)
	table.insert(Scope, item)
	return item
end

local function Undo(list)
	for index = #list, 1, -1 do
		local item = list[index]
		list[index] = nil
		pcall(function()
			if type(item) == "function" then
				item()
			elseif typeof(item) == "Instance" then
				item:Destroy()
			else
				item:Disconnect()
			end
		end)
	end
end

local Reported = {}
local function Guard(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and not Reported[err] then
		Reported[err] = true
		warn("[ColorOS17] " .. tostring(err))
	end
	return ok
end

--=====================================================================
-- EXECUTOR FILE FUNCTIONS (safe stand-ins when the executor lacks one)
--=====================================================================

local function ExecutorFunction(name, value)
	if type(value) == "function" then
		return value
	end
	warn("[ColorOS17] This executor has no '" .. name .. "'. Saving or custom images will not work.")
	return function() end
end

local makefolder = ExecutorFunction("makefolder", makefolder)
local isfolder = ExecutorFunction("isfolder", isfolder)
local writefile = ExecutorFunction("writefile", writefile)
local readfile = ExecutorFunction("readfile", readfile)
local isfile = ExecutorFunction("isfile", isfile)
local getcustomasset = ExecutorFunction("getcustomasset", getcustomasset)
local listfiles = ExecutorFunction("listfiles", listfiles)
local delfile = ExecutorFunction("delfile", delfile)

-- Image id for a file in ColorOS17/Assets, or "" when the file is missing
local Asset
local AssetEngine = {}
local MovingSprings = {} -- the springs that are not at rest
local AssetFiles = {} -- and the other way round: id -> its file
do
	-- Some executors, on phones for example, mix up pictures that have the same file name in different folders.
	-- These names exist more than once, so each of them is loaded through a copy with a name of its own.
	local TWINS = { ["camera.png"] = true, ["calculator.png"] = true, ["gear_c17.png"] = true, ["pencil_c17.png"] = true }
	local AssetCache, Loaded = {}, {} -- Loaded: the names, in the order in which they were needed
	function Asset(path, new) -- new: this file was only just written, so look again next time
		if new then
			AssetCache[path] = nil
			return
		end
		local short = path
		path = "ColorOS17/Assets/" .. path
		if AssetCache[path] == nil then
			local ok, id = pcall(function()
				if not isfile(path) then
					return ""
				end
				local folder, file = string.match(path, "([^/]+)/([^/]+)$")
				if TWINS[string.lower(file)] then
					local copy, data = "ColorOS17/Cache/" .. folder .. "_" .. file, readfile(path)
					if not isfile(copy) or #readfile(copy) ~= #data then
						writefile(copy, data)
					end
					if isfile(copy) then
						return getcustomasset(copy)
					end
				end
				return getcustomasset(path)
			end)
			AssetCache[path] = ok and id or ""
			AssetFiles[AssetCache[path]] = path
			table.insert(Loaded, short)
		end
		return AssetCache[path]
	end

	-- Getting a picture from the executor means copying a file, and a phone needs a while for that. The start needs about 200, so the
	-- game stood still. Now the names of last time are kept in a list, and they are fetched a few per frame, before anything is built.
	-- What was needed later (start-up picture, apps) follows while the phone rests.
	local LIST = "ColorOS17/Cache/pictures.txt"
	local start, later = {}, {}
	pcall(function()
		local list = start
		for name in string.gmatch(isfile(LIST) and readfile(LIST) or "", "[^\n]+") do
			if name == "--" then
				list = later
			else
				table.insert(list, name)
			end
		end
	end)
	local function Fetch(names, work, most)
		local since, count = os.clock(), 0
		for _, name in ipairs(names) do
			if count >= most or os.clock() - since > work then
				task.wait()
				since, count = os.clock(), 0
			end
			if not Running then
				return
			end
			while most == 1 and MovingSprings[1] and Running do
				task.wait(0.2)
			end
			Asset(name)
			count = count + 1
		end
	end
	if coroutine.isyieldable() and #start > 0 then
		Environment.ColorOS17 = { Destroy = function() Running = false end } -- if the script is run once more in this moment
		Fetch(start, Motion.StartWork, 24)
		task.wait() -- the fonts come next, not in the same frame as the last pictures
		if not Running then
			return
		end
	end
	function AssetEngine.Started() -- everything is built
		local first = #start > 0 and start or table.clone(Loaded)
		task.spawn(function()
			task.wait(1)
			Fetch(later, 0, 1)
			local known, written = {}, #start + #later
			while Running do
				if #Loaded > written and not MovingSprings[1] then
					written = #Loaded
					table.clear(known)
					local names = {}
					for _, name in ipairs(first) do
						known[name] = true
						table.insert(names, name)
					end
					table.insert(names, "--")
					for _, name in ipairs(Loaded) do
						if not known[name] then
							known[name] = true
							table.insert(names, name)
						end
					end
					pcall(writefile, LIST, table.concat(names, "\n"))
				end
				task.wait(5)
			end
		end)
	end
end

--=====================================================================
-- UI HELPERS
--=====================================================================

local RGB = Color3.fromRGB
local WHITE = RGB(255, 255, 255)
local FRAME = RGB(226, 160, 112) -- the metal of the phone, in 3D and on the screen
local ApplyFont -- defined with the fonts below

-- New("Frame", parent, { ... }). "Weight" picks the OPPO Sans weight. Parent is set last.
local function New(class, parent, props)
	local object = Instance.new(class)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0 -- Roblox puts a black line around everything otherwise
	end
	for key, value in pairs(props) do
		if key == "Weight" then
			ApplyFont(object, value)
		else
			object[key] = value
		end
	end
	if parent then
		object.Parent = parent
	end
	return object
end

-- Round(frame) = fully round, Round(frame, 12) = 12 px, or pass a UDim
local function Round(parent, radius)
	if radius == nil then
		radius = UDim.new(1, 0)
	elseif type(radius) == "number" then
		radius = UDim.new(0, radius)
	end
	return New("UICorner", parent, { CornerRadius = radius })
end

local function Stroke(parent, color, thickness, transparency)
	return New("UIStroke", parent, { Color = color, Thickness = thickness, Transparency = transparency })
end

local function Lerp(a, b, t)
	return a + (b - a) * t
end

local function Fade(object, seconds, goal)
	local tween = TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

local function TimeText()
	return os.date("%H:%M")
end

--=====================================================================
-- ONE FRAME LOOP for springs and everything else that runs per frame
--=====================================================================

local FrameJobs = {}
local SecondJobs = {}

Keep(RunService.RenderStepped:Connect(function(dt)
	for index = #MovingSprings, 1, -1 do
		local spring = MovingSprings[index]
		if not (spring.IsActive and Guard(spring.Step, spring, dt) and spring.IsActive) then
			spring.IsActive = false
			spring.Listed = false
			MovingSprings[index] = MovingSprings[#MovingSprings]
			MovingSprings[#MovingSprings] = nil
		end
	end
	for _, job in ipairs(table.clone(FrameJobs)) do
		Guard(job, dt)
	end
end))

local function AddJob(list, job)
	table.insert(list, job)
	Keep(function()
		local index = table.find(list, job)
		if index then
			table.remove(list, index)
		end
	end)
end

local function EveryFrame(job)
	AddJob(FrameJobs, job)
end

local function EverySecond(job)
	AddJob(SecondJobs, job)
	Guard(job)
end

task.spawn(function()
	while Running do
		task.wait(1)
		for _, job in ipairs(table.clone(SecondJobs)) do
			Guard(job)
		end
	end
end)

--=====================================================================
-- SPRING: exact solution of a damped spring, so it moves the same at any FPS.
-- Works with numbers and Vector2. SetTarget keeps the current speed, so any
-- movement can change its mind halfway.
--=====================================================================

local Spring = {}
Spring.__index = Spring

local function Size(value)
	return type(value) == "number" and math.abs(value) or value.Magnitude
end

function Spring.new(value, config, onUpdate, onComplete)
	return setmetatable({
		Value = value,
		Target = value,
		Velocity = value * 0,
		Config = config,
		OnUpdate = onUpdate,
		OnComplete = onComplete,
		IsActive = false, -- moving by itself
		Listed = false,
		CaughtSpeed = value * 0,
		CaughtAt = 0,
	}, Spring)
end

-- Exact movement over dt, so it is the same at any FPS. x = distance to the target, v = speed.
local function Glide(x, v, config, dt)
	local w, z = 2 * math.pi * config.Frequency * Motion.Speed, config.Damping
	local c, s = 1, dt -- damping exactly 1
	if z < 1 then
		local wd = w * math.sqrt(1 - z * z)
		c, s = math.cos(wd * dt), math.sin(wd * dt) / wd
	elseif z > 1 then
		local wd = w * math.sqrt(z * z - 1)
		c, s = math.cosh(wd * dt), math.sinh(wd * dt) / wd
	end
	local decay = math.exp(-z * w * dt)
	return (x * c + (v + x * (z * w)) * s) * decay, (v * c - (v * (z * w) + x * (w * w)) * s) * decay
end

function Spring:Step(dt)
	local config = self.Config
	local away = self.Value - self.Target
	local x, v = Glide(away, self.Velocity, config, dt)
	if config.Vertical and type(away) ~= "number" then -- a size has no up and down
		local y, vy = Glide(away, self.Velocity, config.Vertical, dt)
		x, v = Vector2.new(x.X, y.Y), Vector2.new(v.X, vy.Y)
	end
	self.Value, self.Velocity = self.Target + x, v

	local precision = self.Precision or config.Precision or 0.001
	if Size(self.Value - self.Target) < precision and Size(self.Velocity) < precision * 20 then
		self.Value = self.Target
		self.Velocity = self.Target * 0
		self.IsActive = false
	end
	if self.OnUpdate then
		self.OnUpdate(self.Value)
	end
	if not self.IsActive and self.OnComplete then
		self.OnComplete(self.Value)
	end
end

-- Move to target. Leave velocity out to keep the current speed.
function Spring:SetTarget(target, velocity)
	self.Target = target
	self.Velocity = velocity or self.Velocity
	self.IsActive = true
	if not self.Listed then
		self.Listed = true
		table.insert(MovingSprings, self)
	end
end

-- Jump to a value and stop there
function Spring:SnapTo(value)
	self.Value = value
	self.Target = value
	self.Velocity = value * 0
	self.IsActive = false
	if self.OnUpdate then
		self.OnUpdate(value)
	end
end

--=====================================================================
-- TOUCH: one gesture system for mouse and touch
--=====================================================================

-- Speed over the last 0.1 s only, so holding still before letting go counts as no speed
local VelocityTracker = {}
VelocityTracker.__index = VelocityTracker
VelocityTracker.Window = 0.1

function VelocityTracker.new()
	return setmetatable({ History = {} }, VelocityTracker)
end

function VelocityTracker:AddSample(position)
	table.insert(self.History, { Position = position, Time = os.clock() })
	if #self.History > 20 then
		table.remove(self.History, 1)
	end
end

function VelocityTracker:GetVelocity()
	local now, last = os.clock(), self.History[#self.History]
	for _, sample in ipairs(self.History) do
		if now - sample.Time <= VelocityTracker.Window and sample ~= last then
			return (last.Position - sample.Position) / math.max(now - sample.Time, 0.001)
		end
	end
	return last and last.Position * 0 or Vector2.new(0, 0)
end

-- A finger takes over a spring in three steps:
--   Catch()   stops it exactly where it is, even halfway through a movement
--   Hold(v)   puts it where the finger wants it
--   Release() lets it move on by itself with the speed it had in the finger
function Spring:Catch()
	self.CaughtSpeed = self.IsActive and self.Velocity or self.Value * 0
	self.CaughtAt = os.clock()
	self.IsActive = false
	self.Hand = VelocityTracker.new()
	self.Hand:AddSample(self.Value)
	return self.Value
end

function Spring:Hold(value)
	self:SnapTo(value)
	self.Hand:AddSample(value)
end

-- Speed to go on with. A quick tap (moved = false) keeps the speed from before the catch.
function Spring:HandSpeed(moved)
	if moved then
		return self.Hand:GetVelocity()
	end
	return os.clock() - self.CaughtAt < Motion.TapTime and self.CaughtSpeed or self.Value * 0
end

-- Where the finger's speed would carry it, used to choose a side
function Spring:Aim(moved)
	return self.Value + self:HandSpeed(moved) * Motion.FlickTime
end

function Spring:Release(target, moved)
	self:SetTarget(target, self:HandSpeed(moved))
end

-- Soft end stop: past low or high only part of the finger's movement counts. Harden is the reverse.
local function Soften(value, low, high)
	local inside = math.clamp(value, low, high)
	return inside + (value - inside) * Motion.EdgePull
end

local function Harden(value, low, high)
	local inside = math.clamp(value, low, high)
	return inside + (value - inside) / math.max(Motion.EdgePull, 0.01)
end

local PhoneScale = 1 -- on-screen size of the phone; set by the phone body

local DropAll, Drag, OnClick
do
local Dragged = {} -- button -> the last finger on it moved something, so it was not a tap
local HeldDrags = {} -- finish function of every drag that has a finger on it

-- Ends every drag as if the finger was lifted. Used when the screen goes off.
function DropAll()
	for finish in pairs(table.clone(HeldDrags)) do
		finish()
	end
end

-- Drag(target, { Begin = f(point), Move = f(delta, point), End = f(moved) })
-- Delta is in phone pixels, points are in screen pixels like AbsolutePosition.
-- With Pinch = f(step, ratio, middle) a second finger may join: how far both moved, how much further apart they are, and the
-- point between them. When one of the two is lifted, Move simply goes on with the other.
-- Begin may return false to ignore the touch. GetMouseLocation is never used here: it also counts
-- the Roblox top bar, which made drags jump.
-- Move also gets "moved": true once the finger went too far for a tap.
local Began = {} -- where every finger came down
Keep(UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		Began[input.UserInputType == Enum.UserInputType.Touch and input or "Mouse"] = Vector2.new(input.Position.X, input.Position.Y)
	end
end))
Keep(UserInputService.InputEnded:Connect(function(input)
	Began[input.UserInputType == Enum.UserInputType.MouseButton1 and "Mouse" or input] = nil
end))
function Drag(target, on)
	Keep(target.InputBegan:Connect(function(input)
		local isTouch = input.UserInputType == Enum.UserInputType.Touch
		if on.Held and on.Join and isTouch then
			on.Join(input)
		end
		if on.Held or not (isTouch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			return
		end
		local start = Vector2.new(input.Position.X, input.Position.Y)
		-- Roblox also reports a finger that only slides onto target. That one belongs to whatever it came down on.
		local slop = isTouch and math.max(Motion.TapSlop, Motion.TouchSlop / PhoneScale) or Motion.TapSlop
		local began = Began[isTouch and input or "Mouse"]
		if began and (start - began).Magnitude > Motion.TapSlop then
			return
		end
		if on.Begin and on.Begin(start) == false then
			return
		end
		on.Held = true
		Dragged[target] = nil
		local moved, links = false, {}
		local finger, delta, at = input, Vector2.new(0, 0), start -- the finger that drags
		local second, there

		local function Finish()
			if not on.Held then
				return
			end
			on.Held, on.Join = false, nil
			HeldDrags[Finish] = nil
			Undo(links)
			if on.End then
				on.End(moved)
			end
		end
		HeldDrags[Finish] = true
		if on.Pinch and isTouch then
			function on.Join(other)
				if not second then
					second, there, moved = other, Vector2.new(other.Position.X, other.Position.Y), true
				end
			end
		end

		links[1] = UserInputService.InputChanged:Connect(function(other)
			if second and (other == finger or other == second) then
				local point = Vector2.new(other.Position.X, other.Position.Y)
				local apart, middle = (at - there).Magnitude, (at + there) / 2
				if other == finger then
					at = point
				else
					there = point
				end
				on.Pinch(((at + there) / 2 - middle) / PhoneScale, math.max((at - there).Magnitude, 8) / math.max(apart, 8), (at + there) / 2)
			elseif (isTouch and other == finger) or (not isTouch and other.UserInputType == Enum.UserInputType.MouseMovement) then
				at = Vector2.new(other.Position.X, other.Position.Y)
				delta = (at - start) / PhoneScale
				moved = moved or delta.Magnitude > slop
				if on.Move then
					Dragged[target] = moved
					on.Move(delta, at, moved)
				end
			end
		end)
		links[2] = UserInputService.InputEnded:Connect(function(other)
			if second and (other == finger or other == second) then
				if other == finger then
					finger, at = second, there
				end
				second = nil
				start = at - delta * PhoneScale -- goes on from where it was
			elseif other == finger or (not isTouch and other.UserInputType == Enum.UserInputType.MouseButton1) then
				Finish()
			end
		end)
		links[3] = UserInputService.WindowFocusReleased:Connect(Finish)
	end))
end

function OnClick(button, action)
	Keep(button.MouseButton1Click:Connect(function()
		if not Dragged[button] then
			action()
		end
	end))
end
end

-- Calls action(direction, point) when the mouse wheel turns over target: 1 = away from you, -1 = towards you.
-- on() says whether it is listening. The game does not get that turn, so its own camera stays where it is.
local function OnWheel(target, on, action)
	local seen, done = { 0, 0 }, 0 -- Roblox may report one turn in two ways; it counts once
	local function Turn(way, input)
		local point = Vector2.new(input.Position.X, input.Position.Y)
		local corner, size = target.AbsolutePosition, target.AbsoluteSize
		if not on() or point.X < corner.X or point.Y < corner.Y or point.X > corner.X + size.X or point.Y > corner.Y + size.Y then
			return false
		end
		seen[way] = seen[way] + 1
		if seen[way] > done then
			done = seen[way]
			action(input.Position.Z > 0 and 1 or -1, point)
		end
		return true
	end
	Keep(target.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			Turn(1, input)
		end
	end))
	local service, name = game:GetService("ContextActionService"), "ColorOS17_Wheel_" .. target.Name
	service:BindActionAtPriority(name, function(_, _, input)
		return Turn(2, input) and Enum.ContextActionResult.Sink or Enum.ContextActionResult.Pass
	end, false, 3000, Enum.UserInputType.MouseWheel)
	Keep(function()
		service:UnbindAction(name)
	end)
end

-- Shrinks visual while button is held and springs back wherever the finger is lifted
local function Pressable(button, visual)
	local scale = New("UIScale", visual, { Scale = 1 })
	local spring = Spring.new(1, Motion.Press, function(value)
		scale.Scale = value
	end)
	Drag(button, {
		Begin = function() spring:SetTarget(Motion.PressedSize) end,
		End = function() spring:SetTarget(1) end,
	})
	return spring
end

--=====================================================================
-- FILES AND SAVED STATE
--=====================================================================

for _, folder in ipairs({ "", "/System", "/Assets", "/DCIM", "/DCIM/Photos", "/Cache" }) do
	pcall(function()
		if not isfolder("ColorOS17" .. folder) then
			makefolder("ColorOS17" .. folder)
		end
	end)
end

local State = {
	File = "ColorOS17/System/settings.json",
	Listeners = {},
	Data = {
		Power = { IsPoweredOn = false, ScreenAwake = false, IsBooting = false, BatteryLevel = 100 },
		Audio = { MediaVolume = 0.85, RingVolume = 0.7, NoticeVolume = 0.7, AlarmVolume = 0.8, SoundMode = 1 },
		Display = { Brightness = 0.85, FullBoot = false, AnimationSpeed = 1, StackedRecents = true, RealBlur = true },
		Session = { PhoneScale = 1, PhoneX = 0, PhoneY = 0, Route = "Boot", RaiseKey = "P", NoPhotoFiles = {}, VideoLengths = {}, PhoneButton = UserInputService.TouchEnabled == true },
		System = { WiFi = true, Bluetooth = true, Flashlight = false, FlashLevel = 0.5 },
		QuickSettings = { Toggles = {}, Tiles = {}, QuietUntil = 0 }, -- QuietUntil: when Do Not Disturb ends by itself, 0 = never
		Clock = { Alarms = { { Hour = 7, Minute = 30, On = false, Repeat = 1 } }, Cities = { "London", "Tokyo" } }, -- Repeat: 1 once, 2 daily, 3 Monday to Friday
		Chrome = { History = {}, Bookmarks = {}, Engine = "DuckDuckGo", Images = true, Live = true, Real = true },
		Phone = { Calls = {} }, -- newest first: { Number, At = time, Long = seconds }
		Prefs = { On = {} }, -- switches and choices of the settings that have no job in Roblox: name -> on, off or what was chosen
	},
}

do
	local ok, saved = pcall(function()
		return isfile(State.File) and HttpService:JSONDecode(readfile(State.File))
	end)
	if ok and type(saved) == "table" then
		for section, values in pairs(State.Data) do
			if type(saved[section]) == "table" then
				for key, default in pairs(values) do
					if type(saved[section][key]) == type(default) then
						values[key] = saved[section][key]
					end
				end
			end
		end
	end
	-- A start-up or flashlight that was interrupted last time must not stay "on" forever
	State.Data.Power.IsBooting = false
	State.Data.System.Flashlight = false
end

local function SplitPath(path)
	return string.match(path, "^(%w+)%.(%w+)$")
end

function State:Get(path)
	local section, key = SplitPath(path)
	return self.Data[section][key]
end

function State:Save()
	self.SavePending = false
	pcall(function()
		writefile(self.File, HttpService:JSONEncode(self.Data))
	end)
end

function State:Set(path, value)
	local section, key = SplitPath(path)
	local old = self.Data[section][key]
	self.Data[section][key] = value
	if old ~= value then
		for _, callback in ipairs(table.clone(self.Listeners[path] or {})) do
			Guard(callback, value, old)
		end
	end
	if not self.SavePending then
		self.SavePending = true
		task.delay(0.5, function()
			while MovingSprings[1] and Running do -- writing a file can take longer than a frame on a phone
				task.wait(0.1)
			end
			if self.SavePending then
				self:Save()
			end
		end)
	end
end

-- For settings that are tables: tells everyone that something in it has changed
function State:Tell(path)
	for _, callback in ipairs(table.clone(self.Listeners[path] or {})) do
		Guard(callback, self:Get(path))
	end
end

-- Calls callback(value) now and on every change
function State:Bind(path, callback)
	self.Listeners[path] = self.Listeners[path] or {}
	AddJob(self.Listeners[path], callback)
	Guard(callback, self:Get(path))
end

--=====================================================================
-- FONTS, WALLPAPER AND ICONS
--=====================================================================


local CachedFonts = {}
local FamilyCache = {}

-- Builds ColorOS17/Assets/Fonts/<name>_family.json from the TTF/OTF files that exist, then returns
-- getcustomasset(json). Roblox only accepts font FAMILY files (not raw .ttf) in Font.new.
local function BuildFamily(key, faceDefs)
	if FamilyCache[key] ~= nil then
		return FamilyCache[key]
	end
	FamilyCache[key] = false
	local dir = "ColorOS17/Assets/Fonts/"
	local ok, asset = pcall(function()
		local faces = {}
		for _, def in ipairs(faceDefs) do
			for _, file in ipairs(def.files) do
				if isfile(dir .. file) then
					faces[#faces + 1] = {
						name = def.name,
						weight = def.weight,
						style = "normal",
						assetId = getcustomasset(dir .. file),
					}
					break
				end
			end
		end
		if #faces == 0 then
			return nil
		end
		local json = HttpService:JSONEncode({ name = key, faces = faces })
		writefile(dir .. key .. "_family.json", json)
		return getcustomasset(dir .. key .. "_family.json")
	end)
	if ok and asset then
		FamilyCache[key] = asset
	else
		warn("[ColorOS17] OPPO Sans not found - put OPSans.ttf (or OPSans-Regular/Medium/SemiBold/Bold.ttf) in ColorOS17/Assets/Fonts. Using Gotham for now.")
	end
	return FamilyCache[key]
end

function AssetEngine.GetFont(weightOrStyle)
	weightOrStyle = weightOrStyle or "Regular"
	if CachedFonts[weightOrStyle] then
		return CachedFonts[weightOrStyle]
	end

	local lower = string.lower(weightOrStyle)
	local success, fontObj = pcall(function()
		if lower == "digits" then
			local fam = BuildFamily("OPSansDigits", {
				{ name = "Bold", weight = 700, files = { "OPSansDigits.ttf", "OPSansDigits.otf" } },
			})
			if fam then
				return Font.new(fam, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
			end
			return nil
		end
		-- Roblox shows a variable font only in its normal weight, so every weight has a file of its own
		local fam = BuildFamily("OPSansFixed", {
			{ name = "Light", weight = 300, files = { "OPSansFixed-Light.ttf", "OPSans-Light.ttf", "OPPOSans-L.ttf" } },
			{ name = "Regular", weight = 400, files = { "OPSansFixed-Regular.ttf", "OPSans-Regular.ttf", "OPSans.ttf", "OPPOSans-R.ttf", "OPSans.otf" } },
			{ name = "Medium", weight = 500, files = { "OPSansFixed-Medium.ttf", "OPSans-Medium.ttf", "OPPOSans-M.ttf" } },
			{ name = "SemiBold", weight = 600, files = { "OPSansFixed-SemiBold.ttf", "OPSans-SemiBold.ttf", "OPPOSans-SB.ttf" } },
			{ name = "Bold", weight = 700, files = { "OPSansFixed-Bold.ttf", "OPSans-Bold.ttf", "OPPOSans-B.ttf" } },
		})
		if not fam then
			return nil
		end
		local w = Enum.FontWeight.Regular
		if lower == "bold" then
			w = Enum.FontWeight.Bold
		elseif lower == "medium" then
			w = Enum.FontWeight.Medium
		elseif lower == "semibold" then
			w = Enum.FontWeight.SemiBold
		elseif lower == "light" then
			w = Enum.FontWeight.Light
		end
		return Font.new(fam, w, Enum.FontStyle.Normal)
	end)

	if success and fontObj then
		CachedFonts[weightOrStyle] = fontObj
		return fontObj
	end
	return nil
end

function ApplyFont(object, weight)
	local font = AssetEngine.GetFont(weight)
	if font then
		object.FontFace = font
	else
		object.Font = (weight == "Bold" or weight == "SemiBold") and Enum.Font.GothamBold or Enum.Font.GothamMedium
	end
end

-- corner: rounds the wallpaper itself, for places where nothing else cuts it off
function AssetEngine.CreateWallpaper(Parent, corner)
	local WallpaperFrame = New("Frame", nil, {
		Name = "OfficialWallpaperFrame", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(24, 20, 38),
		ClipsDescendants = true, ZIndex = 1,
	})

	-- Multi-stop ColorOS 17 Twilight Dusk to Sunset Amber Gradient
	New("UIGradient", WallpaperFrame, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.00, RGB(28, 22, 48)),
			ColorSequenceKeypoint.new(0.35, RGB(56, 34, 76)),
			ColorSequenceKeypoint.new(0.65, RGB(215, 105, 95)),
			ColorSequenceKeypoint.new(0.85, RGB(245, 155, 115)),
			ColorSequenceKeypoint.new(1.00, RGB(250, 185, 140)),
		}),
		Rotation = 65,
	})

	-- Top Ambient Orb (Soft Indigo Aura)
	New("ImageLabel", WallpaperFrame, {
		Name = "AmbientOrbTop", Size = UDim2.new(1.4, 0, 0.7, 0), Position = UDim2.new(-0.2, 0, -0.2, 0),
		BackgroundTransparency = 1, Image = "rbxassetid://6015897843", ImageColor3 = RGB(75, 45, 130),
		ImageTransparency = 0.50, ZIndex = 2,
	})

	-- Bottom Ambient Orb (Luminous Canyon Dune)
	New("ImageLabel", WallpaperFrame, {
		Name = "AmbientOrbBottom", Size = UDim2.new(1.8, 0, 0.9, 0), Position = UDim2.new(-0.4, 0, 0.45, 0),
		BackgroundTransparency = 1, Image = "rbxassetid://6015897843", ImageColor3 = RGB(255, 140, 80),
		ImageTransparency = 0.40, ZIndex = 2,
	})

	-- Your wallpaper image, when the file exists
	for _, file in ipairs({ "wallpaper_canyon_clean.png", "wallpaper_canyon.png", "Wallpapers/coloros17_default.png" }) do
		if Asset(file) ~= "" then
			local picture = New("ImageLabel", WallpaperFrame, {
				Name = "OfficialWallpaperImg", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Crop, Image = Asset(file), ZIndex = 3,
			})
			if corner then
				Round(picture, corner)
			end
			break
		end
	end

	if corner then
		Round(WallpaperFrame, corner)
	end
	WallpaperFrame.Parent = Parent
end

-- Other names an app may be asked for by. Everything else uses its own name without spaces.
local ICON_SIZE = 51.8 -- measured on a ColorOS 17 screen recording, like all the odd numbers below
local ICON_CORNER = 0.222 -- part of the icon's size
local ICON_ALIASES = { gameassistant = "Games" }
local ICON_FILES = {}
for _, name in ipairs({
	"AppMarket", "Calculator", "Calendar", "Camera", "Chrome", "Clock", "Compass", "Documents", "Games", "Messages",
	"Music", "MyFiles", "Notes", "Phone", "PhoneManager", "Photos", "Recorder", "Roblox", "Settings", "ThemeStore", "TikTok", "Videos", "Weather",
}) do
	ICON_FILES[string.lower(name)] = name
end

function AssetEngine.CreateIcon(appName, size, parent)
	local key = string.gsub(string.lower(appName), "%s+", "")
	local file = ICON_ALIASES[key] or ICON_FILES[key]
	local image = ""
	for _, folder in ipairs({ "Icons_v6", "Icons_v5", "Icons_v4", "Icons_v3", "Icons" }) do
		if file and image == "" then
			image = Asset(folder .. "/" .. file .. ".png")
		end
	end

	local icon = New("Frame", nil, {
		Name = "Icon_" .. appName, Size = UDim2.new(0, size, 0, size), BackgroundTransparency = 1,
	}) -- it must not clip: Roblox clips at whole pixels and would cut a thin slice off the picture
	Round(icon, UDim.new(ICON_CORNER, 0))

	if image ~= "" then
		Round(New("ImageLabel", icon, {
			Name = "OfficialAppIcon", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = image,
			ScaleType = Enum.ScaleType.Fit,
		}), UDim.new(ICON_CORNER, 0))
	else
		-- Missing file: plain light square with the first letter
		icon.BackgroundColor3 = RGB(244, 244, 248)
		icon.BackgroundTransparency = 0.12
		Stroke(icon, WHITE, 1.2, 0.4)
		New("TextLabel", icon, {
			Name = "PlaceholderMonogram", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			Text = string.upper(string.sub(appName, 1, 1)), TextColor3 = RGB(90, 95, 115),
			TextSize = math.floor(size * 0.42), Weight = "Bold",
		})
	end
	icon.Parent = parent
	return icon
end

--=====================================================================
-- SHARED PHONE PIECES
--=====================================================================

-- A glyph of the status bar and quick settings: the real ColorOS 17 drawing when the file is there
local function Glyph(name)
	local image = Asset("CC_v6/" .. name .. ".png")
	return image ~= "" and image or Asset("CC/" .. name .. ".png")
end

local SOFT = 0.2 -- the real status bar is not pure white either

-- Signal, Wi-Fi and battery, 63.5 wide. Returns a function that recolours them, and the frame they are in.
local function StatusIcons(parent, position)
	local right = New("Frame", parent, {
		Name = "StatusRight", Size = UDim2.new(0, 63.5, 0, 11.2), Position = position, BackgroundTransparency = 1,
	})
	local signal = {}
	for step, height in ipairs({ 5.3, 7.4, 9.3, 11.2 }) do
		signal[step] = New("Frame", right, {
			Name = "Signal" .. step, Size = UDim2.new(0, 2.4, 0, height),
			Position = UDim2.new(0, (step - 1) * 3.53, 1, -height), BackgroundColor3 = WHITE, BackgroundTransparency = SOFT,
		})
		Round(signal[step], 1)
	end
	local wifi = New("Frame", right, {
		Name = "Wifi", Size = UDim2.new(0, 21.7, 0, 21.7), Position = UDim2.new(0, 15.4, 0.5, -10.85), BackgroundTransparency = 1,
	})
	local wifiParts = {}
	for index, name in ipairs({ "status_wifi", "status_arrows" }) do
		local image = Asset("CC_v6/" .. name .. ".png")
		wifiParts[index] = New("ImageLabel", wifi, {
			Name = index == 1 and "WifiIndicator" or "WifiArrows", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			Image = (image == "" and index == 1) and Asset("CC/wifi.png") or image, ImageColor3 = WHITE, ImageTransparency = SOFT,
		})
	end
	State:Bind("System.WiFi", function(on)
		for _, part in ipairs(wifiParts) do
			part.Visible = on
		end
	end)

	-- Solid capsule with the number cut out; the empty part is fainter
	local battery = New("Frame", right, {
		Name = "BatteryCapsule", Size = UDim2.new(0, 21.8, 0, 11.2), Position = UDim2.new(0, 39.8, 0, 0),
		BackgroundColor3 = WHITE, BackgroundTransparency = SOFT,
	})
	Round(battery, 3.6)
	local fill = New("UIGradient", battery, {})
	local nub = New("Frame", right, {
		Name = "BatteryNub", Size = UDim2.new(0, 1.3, 0, 4.8), Position = UDim2.new(0, 62.2, 0.5, -2.4),
		BackgroundColor3 = WHITE, BackgroundTransparency = SOFT,
	})
	Round(nub, 1)
	local level = New("TextLabel", battery, {
		Name = "BatteryText", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, TextColor3 = RGB(12, 12, 20),
		TextSize = 10, Weight = "Bold",
	})
	State:Bind("Power.BatteryLevel", function(value)
		level.Text = tostring(value)
		local full = math.clamp(value / 100, 0.01, 0.98)
		fill.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(full, 0),
			NumberSequenceKeypoint.new(full + 0.01, value >= 100 and 0 or 0.5),
			NumberSequenceKeypoint.new(1, value >= 100 and 0 or 0.5),
		})
	end)

	return function(color)
		battery.BackgroundColor3 = color
		nub.BackgroundColor3 = color
		level.TextColor3 = color.R + color.G + color.B > 1.5 and RGB(12, 12, 20) or WHITE
		for _, part in ipairs(wifiParts) do
			part.ImageColor3 = color
		end
		for _, piece in ipairs(signal) do
			piece.BackgroundColor3 = color
		end
	end, right
end

-- The whole bar. Returns a function that recolours it for light or dark screens.
-- The small time of the home screen, then the one over apps. Signs: the signal, Wi-Fi and battery of every status bar.
local StatusClocks = { Signs = {} }
local function StatusBar(parent, zIndex, hideTime)
	local bar = New("Frame", parent, {
		Name = "StatusBar", Size = UDim2.new(1, 0, 0, 36), Position = UDim2.new(0, 0, 0, 7.8),
		BackgroundTransparency = 1, ZIndex = zIndex,
	})
	local clock = New("TextLabel", bar, {
		Name = "StatusTime", Size = UDim2.new(0, 70, 0, 20), Position = UDim2.new(0, 22.4, 0.5, -10),
		BackgroundTransparency = 1, Text = "", TextColor3 = WHITE, TextTransparency = SOFT, TextSize = 14, Weight = "SemiBold",
		TextXAlignment = Enum.TextXAlignment.Left, Visible = not hideTime,
	})
	EverySecond(function()
		clock.Text = TimeText()
	end)
	if not hideTime then
		StatusClocks[#StatusClocks + 1] = clock
	end
	local PaintIcons, signs = StatusIcons(bar, UDim2.new(0, 248.2, 0.5, -5.6))
	table.insert(StatusClocks.Signs, signs)
	return function(color)
		clock.TextColor3 = color
		PaintIcons(color)
	end
end

-- One digit of the tall ColorOS 17 clock. Its font stretches, which Roblox can't do, and Roblox stops at
-- text size 100, so each digit is a picture. set: "home" or "lock" (they are stretched differently).
-- Returns Show(character).
local CLOCK_SETS = {
	home = {
		Width = 59.8, Height = 170.5, NudgeOne = 3.2,
		-- like frosted glass: faint at the top, solid at the bottom
		Glass = { { 0, 0.62 }, { 0.32, 0.5 }, { 0.55, 0.35 }, { 0.78, 0.13 }, { 1, 0 } },
	},
	lock = { Width = 73.6, Height = 265.1, NudgeOne = 2.4,
		Glass = { { 0, 0.42 }, { 1, 0.42 } }, -- 0.62 on the recording, but its wallpaper is almost black
	},
}
local function ClockDigit(parent, set, name, x, y, isTens)
	local kind = CLOCK_SETS[set]
	local digit = New("ImageLabel", parent, {
		Name = name, Size = UDim2.new(0, kind.Width, 0, kind.Height), Position = UDim2.new(0, x, 0, y),
		BackgroundTransparency = 1, ImageColor3 = WHITE,
	})
	local keys = {}
	for _, key in ipairs(kind.Glass) do
		keys[#keys + 1] = NumberSequenceKeypoint.new(key[1], key[2])
	end
	New("UIGradient", digit, { Rotation = 90, Transparency = NumberSequence.new(keys) })
	local text = New("TextLabel", digit, { -- only seen when the picture is missing
		Name = "Fallback", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", TextColor3 = WHITE,
		TextTransparency = 0.1, TextSize = 100, Weight = "Digits",
	})
	return function(character)
		local image = Asset("Digits_v6/" .. set .. "_" .. character .. ".png")
		digit.Image = image
		text.Text = character
		text.Visible = image == ""
		digit.Position = UDim2.new(0, x + ((isTens and character == "1") and kind.NudgeOne or 0), 0, y)
	end
end

-- Upright bar filled from the bottom. Returns a function that only redraws it at a level.
-- options: Icon, FillTransparency, DarkIcon, OnChange(level), OnHold(isHeld)
-- The speaker of the volume bars: crossed out at nothing, then one, two and three waves. Shapes and places from ColorOS.
-- Returns its frame, and a function that shows a level in a colour.
local function Speaker(parent, z)
	local box = New("Frame", parent, {
		Name = "Speaker", Size = UDim2.new(0, 23, 0, 23), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.79, 0),
		BackgroundTransparency = 1, ZIndex = z,
	})
	local function Part(name, picture)
		return New("ImageLabel", box, {
			Name = name, Size = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Image = Glyph(picture), ZIndex = z,
		})
	end
	local whole, cut = Part("Whole", "vol_on"), Part("Cut", "vol_cut")
	local slash = New("Frame", box, {
		Name = "Slash", AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z,
	})
	Round(slash)
	local waves = { Part("Wave1", "vol_wave1"), Part("Wave2", "vol_wave2"), Part("Wave3", "vol_wave3") }
	local BODY = { 11, 10.04, 8.36, 6.6 } -- where the middle of the speaker is with 0 to 3 waves, in 24ths of the picture
	local FROM, TO = { 4.4, 8.37, 11.3 }, { 8.48, 11.43, 14.3 } -- where a wave starts and ends, from there
	local color, clear, shown = WHITE, 0, 0
	local function Draw(waveCount)
		shown = waveCount
		if whole.Image == "" then -- made before the pictures were unpacked
			whole.Image, cut.Image = Glyph("vol_on"), Glyph("vol_cut")
			for index, wave in ipairs(waves) do
				wave.Image = Glyph("vol_wave" .. index)
			end
		end
		local below = math.clamp(math.floor(waveCount), 0, 2)
		local x = Lerp(BODY[below + 1], BODY[below + 2], math.clamp(waveCount - below, 0, 1))
		local crossed = 1 - math.clamp(waveCount * 1.6, 0, 1)
		whole.Visible, cut.Visible, slash.Visible = crossed <= 0.5, crossed > 0.5, crossed > 0.02
		for _, part in ipairs({ whole, cut }) do
			part.Position = UDim2.new(x / 24, 0, 0.5, 0)
			part.ImageColor3, part.ImageTransparency = color, clear
		end
		-- the line gets shorter towards its upper left end. A turned frame turns around its middle.
		local long = 28.3 * crossed
		slash.AnchorPoint = Vector2.new(0.5, 0.5)
		slash.Size = UDim2.new((long + 1.8) / 24, 0, 1.8 / 24, 0)
		slash.Position = UDim2.new((x + 0.75 - 10 + long * 0.3536) / 24, 0, (2 + long * 0.3536) / 24, 0)
		slash.Rotation = 45
		slash.BackgroundColor3, slash.BackgroundTransparency = color, clear
		for index, wave in ipairs(waves) do
			local out = math.clamp(waveCount - index + 1, 0, 1)
			wave.Visible = out > 0
			wave.Position = UDim2.new((x + Lerp(FROM[index], TO[index], out)) / 24, 0, 0.5, 0)
			wave.Size = UDim2.new(Lerp(0.6, 1, out), 0, Lerp(0.6, 1, out), 0)
			wave.ImageColor3, wave.ImageTransparency = color, 1 - (1 - clear) * out
		end
	end
	local spring
	return function(level, newColor, newClear)
		color, clear = newColor, newClear
		local count = level < 0.005 and 0 or math.clamp(math.ceil(level * 3 - 0.001), 1, 3)
		spring = spring or Spring.new(count, Motion.Waves, Draw)
		if spring.Target ~= count then
			spring:SetTarget(count)
		end
		Draw(shown == 0 and not spring.IsActive and count or shown)
	end
end

-- The brightness and volume bars. The level moves as far as the finger does; touching a bar changes nothing yet.
-- options: Icon = "sun" or "speaker", OnChange(level), OnHold(held), Stretch = it gives way at its ends, Still = only shows
local function FillSlider(frame, radius, options)
	-- the CanvasGroup clips the fill to the bar's rounded shape at both ends
	local clip = New("CanvasGroup", frame, {
		Name = "FillClip", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = frame.ZIndex + 1,
	})
	Round(clip, radius)
	local fill = New("Frame", clip, {
		Name = "Fill", BackgroundColor3 = WHITE, BorderSizePixel = 0,
	})
	local speaker = options.Icon == "speaker" and Speaker(frame, frame.ZIndex + 2)
	local icon = not speaker and New("ImageLabel", frame, {
		Name = "SliderIcon", Size = UDim2.new(0, 22, 0, 22), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.79, 0), BackgroundTransparency = 1, Image = Glyph(options.Icon),
		ZIndex = frame.ZIndex + 2,
	})

	local function Draw(level)
		fill.Size = UDim2.new(1, 0, level, 0)
		fill.Position = UDim2.new(0, 0, 1 - level, 0)
		-- white on the empty bar, dark once the filling is behind it, and gone for a moment in between
		local dark = math.clamp((level - 0.14) / 0.08, 0, 1)
		local color, clear = dark < 0.5 and WHITE or RGB(20, 20, 25), 1 - math.abs(dark * 2 - 1) * (dark < 0.5 and 0.75 or 0.85)
		if speaker then
			speaker(level, color, clear)
		else
			icon.ImageColor3, icon.ImageTransparency = color, clear
			icon.Rotation = level * Motion.SunTurn
		end
	end
	local spring -- glides when something else changes the level, exact while a finger is on the bar
	local held, from, now = false, 0, 0

	local size, place = frame.Size, frame.Position
	local StretchSpring = options.Stretch and Spring.new(0, Motion.SliderEnd, function(over) -- above 0: past the top
		local much = math.abs(over)
		frame.Size = UDim2.new(size.X.Scale, size.X.Offset - 4 * much, size.Y.Scale, size.Y.Offset + 10 * much)
		frame.Position = UDim2.new(place.X.Scale, place.X.Offset + 2 * much, place.Y.Scale, place.Y.Offset - math.max(over, 0) * 10)
	end)
	if not options.Still then
		Drag(frame, {
			Begin = function()
				held, from = true, now
				if StretchSpring then
					StretchSpring:Catch()
				end
				if options.OnHold then options.OnHold(true) end
			end,
			Move = function(delta)
				local want = from - delta.Y * PhoneScale / math.max(frame.AbsoluteSize.Y, 1)
				options.OnChange(math.clamp(want, 0, 1))
				if StretchSpring then
					local over = want - math.clamp(want, 0, 1)
					StretchSpring:Hold(over / (math.abs(over) + 0.5))
				end
			end,
			End = function()
				held = false
				if StretchSpring then
					StretchSpring:Release(0, false)
				end
				if options.OnHold then options.OnHold(false) end
			end,
		})
	end

	return function(level)
		now = level
		spring = spring or Spring.new(level, Motion.Slider, Draw)
		if held or spring.Value == level then
			spring:SnapTo(level)
		else
			spring:SetTarget(level)
		end
	end
end

--=====================================================================
-- 3D PHONE: OPPO Find X9 Ultra (Canyon Orange), 1 stud = 100 mm
-- All numbers here are millimetres. Width, height and depth are the real ones, places and sizes on the
-- phone are measured from its official picture. That picture shows no side view, so how far the camera
-- stands out is a guess. x, y, z start in the middle: +y = top, +z = back.
--=====================================================================

local Hardware3D = {}
Hardware3D.Tool = nil

function Hardware3D.CreatePhoneTool()
	local WIDTH, HEIGHT, DEPTH = 76.97, 163.16, 8.65
	local CORNER = 8.45
	local CAMERA_Y = 42.16

	local ORANGE = RGB(240, 141, 90)
	local BLACK = RGB(8, 8, 10)

	local Tool = New("Tool", nil, { Name = "OPPO Find X9 Ultra", RequiresHandle = true, CanBeDropped = false })
	local Handle

	local function AddPart(name, size, cframe, color, props)
		local part = New("Part", Tool, {
			Name = name, Size = size / 100, Color = color, Material = Enum.Material.SmoothPlastic, CFrame = cframe,
			CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
			Massless = true, -- so holding the phone does not change how your character moves
		})
		for key, value in pairs(props or {}) do
			part[key] = value
		end
		if Handle then
			New("WeldConstraint", part, { Part0 = Handle, Part1 = part })
		end
		return part
	end

	-- A box from z1 to z2
	local function Block(name, x, y, width, height, z1, z2, color, props)
		return AddPart(name, Vector3.new(width, height, z2 - z1), CFrame.new(x / 100, y / 100, (z1 + z2) / 200), color, props)
	end

	-- A round disc lying flat on the phone. Roblox cylinders point sideways, so it has to be turned to face the back.
	local function Disc(name, x, y, radius, z1, z2, color)
		return AddPart(name, Vector3.new(z2 - z1, radius * 2, radius * 2),
			CFrame.new(x / 100, y / 100, (z1 + z2) / 200) * CFrame.Angles(0, math.rad(90), 0), color, {
				Shape = Enum.PartType.Cylinder,
			})
	end

	-- A plate with round corners: two crossed boxes and four discs. "inset" makes it smaller than the phone.
	local function Plate(name, inset, z1, z2, color)
		local width, height, corner = WIDTH - inset * 2, HEIGHT - inset * 2, CORNER - inset
		local tall = Block(name, 0, 0, width - corner * 2, height, z1, z2, color)
		Handle = Handle or tall
		Block(name .. "Wide", 0, 0, width, height - corner * 2, z1, z2, color)
		for _, side in ipairs({ -1, 1 }) do
			for _, up in ipairs({ -1, 1 }) do
				Disc(name .. "Corner", side * (width / 2 - corner), up * (height / 2 - corner), corner, z1, z2, color)
			end
		end
	end

	-- 1. Body: the metal frame, and a slightly smaller plate on each side, which makes its edges look soft
	local back = DEPTH / 2
	Plate("Handle", 0, -back + 0.7, back - 0.7, FRAME)
	Handle.CastShadow = true
	Plate("Back", 0.5, back - 0.8, back, ORANGE)
	Plate("Front", 1, -back, -back + 0.8, BLACK)

	-- 2. Buttons. Seen from the front: volume and power on the right (-x), the extra key on the left.
	Block("VolumeButton", -WIDTH / 2, 40.9, 1.1, 19.2, -1.3, 1.3, FRAME)
	Block("PowerButton", -WIDTH / 2, 19.7, 1.1, 9.2, -1.3, 1.3, FRAME)
	Block("SideKeyButton", WIDTH / 2, 40.9, 1.1, 8.4, -1.3, 1.3, FRAME)

	-- Pictures sit on invisible boxes just above the surface they belong to
	local function PictureBox(name, y, width, height, z)
		local gui = New("SurfaceGui", Block(name, 0, y, width, height, z, z + 0.1, WHITE, { Transparency = 1 }), {
			Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 1000,
			LightInfluence = 1,
		})
		New("ImageLabel", gui, {
			Name = "Picture", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
			Image = Asset("Phone3D/" .. (name == "BackPicture" and "back.png" or "camera.png")),
		})
		return gui
	end

	-- 3. Back: orange with fine curved lines and the oppo name
	local backGui = PictureBox("BackPicture", 0, WIDTH - 1, HEIGHT - 1, back + 0.02)

	-- 4. Flash in the top corner
	Disc("FlashRing", -28.5, 71.8, 4.1, back, back + 0.4, RGB(214, 132, 92))
	Disc("FlashGlass", -28.5, 71.8, 3.5, back, back + 0.5, RGB(233, 228, 224))
	Disc("FlashLight", -28.5, 71.8, 2.2, back, back + 0.55, RGB(255, 243, 214))

	-- 5. Camera: the orange ring and the dark glass with its four lenses
	-- Roblox draws discs with visible flat edges, so true circles lie on top and hide them
	Disc("CameraRing", 0, CAMERA_Y, 30.2, back, back + 2.8, RGB(250, 190, 144))
	local cameraGui = PictureBox("CameraPicture", CAMERA_Y, 62, 62, back + 2.82)
	cameraGui.Picture.Size = UDim2.new(0, 600, 0, 600)
	cameraGui.Picture.Position = UDim2.new(0, 10, 0, 10)
	cameraGui.Picture.ZIndex = 3
	for level, circle in ipairs({ { "Ring", 610, RGB(250, 190, 144) }, { "Glass", 574, BLACK } }) do
		Round(New("Frame", cameraGui, {
			Name = circle[1], Size = UDim2.new(0, circle[2], 0, circle[2]), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = circle[3], ZIndex = level,
		}))
	end

	-- Without the picture files: plain lenses and names
	if Asset("Phone3D/camera.png") == "" then
		for _, lens in ipairs({ { 0.5, 0.17 }, { 0.5, 0.83 }, { 0.18, 0.5 }, { 0.82, 0.5 } }) do
			local ring = New("Frame", cameraGui, {
				Name = "Lens", Size = UDim2.new(0.22, 0, 0.22, 0), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(lens[1], 0, lens[2], 0), BackgroundColor3 = RGB(28, 34, 52), ZIndex = 3,
			})
			Round(ring)
			Stroke(ring, RGB(95, 96, 102), 4, 0)
		end
		New("TextLabel", backGui, {
			Name = "Brand", Size = UDim2.new(1, 0, 0, 90), Position = UDim2.new(0, 0, 0, 1270), BackgroundTransparency = 1,
			Text = "oppo", TextColor3 = RGB(160, 168, 168), TextSize = 90, Weight = "Medium",
		})
	end

	-- 6. Screen: wallpaper and time (the real screen is the big one in front of you)
	local PIXELS = 400 -- per stud, so 4 for each mm
	local ScreenPart = Block("FrontAMOLEDDisplay", 0, 0, WIDTH - 5.1, HEIGHT - 5.1, -back - 0.12, -back - 0.02, BLACK, {
		Transparency = 1,
	})
	local ScreenGui = New("SurfaceGui", ScreenPart, {
		Name = "PhoneScreen", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = PIXELS, LightInfluence = 0, Enabled = false,
	})
	local corner = (CORNER - 2.55) * PIXELS / 100
	local Glass3D = New("Frame", ScreenGui, { Name = "Glass", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = BLACK })
	Round(Glass3D, corner)
	AssetEngine.CreateWallpaper(Glass3D, corner)
	Hardware3D.Screen = ScreenGui
	Hardware3D.Clock = New("TextLabel", Glass3D, {
		Name = "Time", Size = UDim2.new(1, 0, 0.2, 0), Position = UDim2.new(0, 0, 0.12, 0), BackgroundTransparency = 1,
		Text = TimeText(), TextColor3 = WHITE, TextSize = 92, Weight = "Bold", ZIndex = 5,
	})
	Round(New("Frame", Glass3D, {
		Name = "FrontCamera", Size = UDim2.new(0, 3.6 * PIXELS / 100, 0, 3.6 * PIXELS / 100), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 4.15 * PIXELS / 100), BackgroundColor3 = BLACK, ZIndex = 6,
	}))

	-- In the hand: upright, standing in the hand so the arm does not cover the screen, which looks at your face
	-- and leans back 25 degrees
	Tool.Grip = (CFrame.new(0, HEIGHT / 100 * 0.62, 0) * CFrame.Angles(math.rad(-25), 0, 0) * CFrame.Angles(0, math.pi, 0)):Inverse()

	Hardware3D.Tool = Tool
	return Tool
end

--=====================================================================
-- PHONE BODY: screen, frame, side buttons, start-up and lock screen
--=====================================================================

local SCREEN_W, SCREEN_H = 338, 738.7 -- size of the phone's screen in phone pixels

local Chassis2D = {}
local ControlCenter = { IsOpen = false, Panel = "Quick" } -- Panel: "Quick" settings or "Alerts" (notifications)
function ControlCenter.HasVolume() -- its volume bar can be seen
	return ControlCenter.IsOpen and ControlCenter.Panel == "Quick" and not ControlCenter.IsEditing()
end
local ApplicationsManager = {}

local function IsReady()
	return State:Get("Power.IsPoweredOn") and State:Get("Power.ScreenAwake") and not State:Get("Power.IsBooting")
end

local Display -- everything on the phone's screen goes in here
local Toast, Buzz

do
	local parent
	pcall(function()
		parent = gethui and gethui()
	end)
	parent = parent or game:GetService("CoreGui")
	for _, name in ipairs({ "ColorOS17_Chassis", "ColorOS17_PhoneButton" }) do
		local oldGui = parent:FindFirstChild(name)
		if oldGui then
			oldGui:Destroy()
		end
	end

	local Gui = Keep(New("ScreenGui", parent, {
		Name = "ColorOS17_Chassis", ResetOnSpawn = false, DisplayOrder = 100, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}))
	Chassis2D.ScreenGui = Gui

	local PhoneContainer = New("Frame", Gui, {
		Name = "PhoneContainer", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.new(0, 365, 0, 760), BackgroundTransparency = 1,
	})

	Display = New("CanvasGroup", PhoneContainer, {
		Name = "DisplayScreen", Position = UDim2.new(13.5 / 365, 0, 10.64 / 760, 0),
		BackgroundColor3 = RGB(10, 8, 14), ZIndex = 1,
	})
	Round(Display, 38)
	Chassis2D.DisplayScreen = Display

	-- Size: your chosen scale, shrunk further when the window is too small for the whole phone
	-- The screen always starts and ends on whole pixels: half pixels make Roblox blur small letters.
	local UIScale = New("UIScale", PhoneContainer, {})
	local Nudge = Vector2.new(0, 0)
	local PlacePhone
	-- Where you dragged the phone to: how far its middle is from the middle of the screen, in screen pixels
	local MoveSpring = Spring.new(Vector2.new(0, 0), Motion.PhoneMove, function()
		PlacePhone()
	end)
	local BAR_GAP, BAR_HEIGHT, BAR_LEAST = 12, 28, 0.7 -- the bar under the phone never gets smaller than 0.7 of its size
	local function KeepOnScreen(place) -- returns the nearest place where the whole phone and its bar can be seen
		local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
		local side = math.max(view.X / 2 - 365 / 2 * PhoneScale - 4, 0)
		local up = math.max(view.Y / 2 - 760 / 2 * PhoneScale - 4, 0)
		local down = math.max(up - BAR_GAP - BAR_HEIGHT * math.max(PhoneScale, BAR_LEAST), 0)
		return Vector2.new(math.clamp(place.X, -side, side), math.clamp(place.Y, -up, down)), view
	end
	local BarScale
	local function ApplySize(chosen)
		local camera = workspace.CurrentCamera
		local fit = camera and math.min(1, (camera.ViewportSize.Y - 84) / 760, (camera.ViewportSize.X - 80) / 365) or 1
		PhoneScale = math.max(chosen * fit, 0.25)
		UIScale.Scale = PhoneScale
		Display.Size = UDim2.new(
			math.round(SCREEN_W * PhoneScale) / PhoneScale / 365, 0, math.round(SCREEN_H * PhoneScale) / PhoneScale / 760, 0
		)
		if camera then
			local corner = camera.ViewportSize / 2 - Vector2.new(365 / 2 - 13.5, 760 / 2 - 10.64) * PhoneScale
			Nudge = Vector2.new(
				(math.round(corner.X) - corner.X) / camera.ViewportSize.X, (math.round(corner.Y) - corner.Y) / camera.ViewportSize.Y
			)
		end
		if BarScale then
			BarScale.Scale = math.max(1, BAR_LEAST / PhoneScale)
			BarScale.Parent.Position = UDim2.new(0.5, 0, 1, BAR_GAP / PhoneScale)
		end
		if PlacePhone then
			if camera and not MoveSpring.InHand then -- the place you chose, as far as this window has room for it
				MoveSpring:SnapTo(KeepOnScreen(Vector2.new(
					State:Get("Session.PhoneX") * camera.ViewportSize.X, State:Get("Session.PhoneY") * camera.ViewportSize.Y
				)))
			end
			PlacePhone()
		end
	end
	local SizeSpring = Spring.new(State:Get("Session.PhoneScale"), Motion.PhoneSize, ApplySize)
	ApplySize(SizeSpring.Value)
	if workspace.CurrentCamera then
		Keep(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			ApplySize(SizeSpring.Value)
		end))
	end

	-- The phone slides up from below the window (0 = away, 1 = up). The shake is added on top.
	local RaiseSpring, ShakeSpring
	function PlacePhone()
		local away, shake, place = 1 - RaiseSpring.Value, ShakeSpring.Value, MoveSpring.Value
		PhoneContainer.Position = UDim2.new(
			0.5 + Nudge.X, shake.X + place.X, 0.5 + 0.5 * away + Nudge.Y, shake.Y + place.Y * (1 - away) + away * (400 * PhoneScale + 60)
		)
		Gui.Enabled = RaiseSpring.Value > 0.002
	end
	RaiseSpring = Spring.new(0, Motion.Raise, PlacePhone)
	Chassis2D.RaiseSpring = RaiseSpring

	-- Short shake that stands in for the vibration motor
	ShakeSpring = Spring.new(Vector2.new(0, 0), Motion.Shake, PlacePhone)
	PlacePhone()
	function Chassis2D.ShowGui(on) -- ShowGui(false) hides the phone for a moment, ShowGui() puts it back
		if on == false then
			Gui.Enabled = false
		else
			PlacePhone()
		end
	end
	function Buzz()
		ShakeSpring:SetTarget(Vector2.new(0, 0), Vector2.new(260, -170))
	end

	-- Brightness tints the whole screen. The top quarter of the slider is full brightness.
	State:Bind("Display.Brightness", function(level)
		local shade = math.clamp(0.4 + level * 0.8, 0, 1)
		Display.GroupColor3 = Color3.new(shade, shade, shade)
	end)

	State:Bind("Display.AnimationSpeed", function(speed)
		Motion.Speed = math.clamp(speed, 0.2, 4)
	end)

	-- Opaque backing 4 px larger than the panel, so no see-through seam shows beside the frame image
	local ScreenBacking = New("Frame", PhoneContainer, {
		Name = "ScreenBacking", Size = UDim2.new(0.926, 8, 0.972, 8), Position = UDim2.new(0.037, -4, 0.014, -4),
		BackgroundColor3 = RGB(8, 6, 12), ZIndex = 0,
	})
	Round(ScreenBacking, 42)
	-- Makes a hole in the phone, so the game shows through wherever the app draws nothing
	-- window: the part of an app's window you look through while it still opens. The home screen stays visible around it.
	-- bottom: how far down the window goes, in pixels of the screen
	local around
	function Chassis2D.SetSeeThrough(on, window, bottom)
		Chassis2D.Hole = nil
		Display.BackgroundTransparency = on and 1 or 0
		ScreenBacking.BackgroundTransparency = on and 1 or 0
		local home = Chassis2D.HomeScreen
		home.Visible = not on or window ~= nil
		if not around then
			if not window then
				return
			end
			-- four strips with the wallpaper: above, below, left and right of the hole
			around = { Box = New("Frame", home, { Name = "HomeAround", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false }) }
			for index = 1, 4 do
				local strip = New("Frame", around.Box, { Name = "Strip" .. index, BackgroundTransparency = 1, ClipsDescendants = true })
				local all = New("Frame", strip, { Name = "All", Size = UDim2.new(0, SCREEN_W, 0, SCREEN_H), BackgroundTransparency = 1 })
				home.OfficialWallpaperFrame:Clone().Parent = all
				around[index] = { Strip = strip, All = all, Veils = {} }
				for number, veil in ipairs(Chassis2D.HomeVeils) do
					around[index].Veils[number] = veil:Clone()
					around[index].Veils[number].Parent = all
				end
			end
		end
		around.Box.Visible = window ~= nil
		home.OfficialWallpaperFrame.Visible = window == nil
		for number, veil in ipairs(Chassis2D.HomeVeils) do
			veil.Visible = window == nil and veil.ImageTransparency < 1
			for _, strip in ipairs(around) do
				strip.Veils[number].Image, strip.Veils[number].ImageTransparency = veil.Image, veil.ImageTransparency
				strip.Veils[number].Visible = veil.ImageTransparency < 1
			end
		end
		if not window then
			return
		end
		local scale = Display.AbsoluteSize.X / SCREEN_W
		local at, size = (window.AbsolutePosition - Display.AbsolutePosition) / scale, window.AbsoluteSize / scale
		-- a little into the window, where its black bars are; at its sides just to the edge
		local left, top = math.clamp(at.X + 0.5, 0, SCREEN_W), math.clamp(at.Y, 0, SCREEN_H)
		local right = math.clamp(at.X + size.X - 0.5, 0, SCREEN_W)
		bottom = math.clamp(math.min(at.Y + size.Y, (bottom - Display.AbsolutePosition.Y) / scale), top, SCREEN_H)
		Chassis2D.Hole = { left, top, right, bottom }
		for index, box in ipairs({
			{ 0, 0, SCREEN_W, top }, { 0, bottom, SCREEN_W, SCREEN_H }, { 0, top, left, bottom }, { right, top, SCREEN_W, bottom },
		}) do
			local strip = around[index]
			strip.Strip.Position = UDim2.new(0, box[1], 0, box[2])
			strip.Strip.Size = UDim2.new(0, box[3] - box[1], 0, box[4] - box[2])
			strip.All.Position = UDim2.new(0, -box[1], 0, -box[2])
			strip.Strip.Visible = box[3] > box[1] and box[4] > box[2]
		end
	end
	-- Fills the seam beside the frame image while the camera makes the screen see-through
	local Seam = New("Frame", PhoneContainer, {
		Name = "SeamRing", Size = UDim2.new(0.926, 0, 0.972, 0), Position = UDim2.new(0.037, 0, 0.014, 0),
		BackgroundTransparency = 1, ZIndex = 0,
	})
	Round(Seam, 38)
	Stroke(Seam, RGB(8, 6, 12), 5, 0)
	local frameImage = Asset("phone_frame_real.png")
	if frameImage ~= "" then
		New("ImageLabel", PhoneContainer, {
			Name = "OfficialFrameOverlay", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 100,
			Image = frameImage, ImageColor3 = RGB(255, 170, 117), -- turns the silver in the picture into FRAME
		})
	else
		Stroke(ScreenBacking, FRAME, 5, 0) -- simple metal rim when the frame image is missing
	end

	-- Small message at the bottom of the screen
	local ToastLabel = New("TextLabel", Display, {
		Name = "Toast", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110),
		Size = UDim2.new(0, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = RGB(32, 32, 38),
		BackgroundTransparency = 1, TextTransparency = 1, TextColor3 = WHITE, TextSize = 12, Weight = "Medium",
		Text = "", ZIndex = 119,
	})
	Round(ToastLabel)
	New("UIPadding", ToastLabel, { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) })
	local ToastSpring = Spring.new(0, Motion.Fade, function(shown)
		ToastLabel.BackgroundTransparency = 1 - 0.9 * shown
		ToastLabel.TextTransparency = 1 - shown
	end)
	local toastCount = 0
	function Toast(text)
		toastCount = toastCount + 1
		local mine = toastCount
		ToastLabel.Text = text
		ToastSpring:SetTarget(1)
		task.delay(Motion.ToastStays, function()
			if mine == toastCount then
				ToastSpring:SetTarget(0)
			end
		end)
	end

	-- Side buttons (measured on the frame image)
	local function SideButton(name, x, y, height)
		return New("TextButton", PhoneContainer, {
			Name = name, Size = UDim2.new(0, 36, height, 0), Position = UDim2.new(x, x == 1 and -6 or -30, y, 0),
			BackgroundTransparency = 1, Text = "", ZIndex = 110,
		})
	end
	local VolumeUp = SideButton("VolUpHitZone", 1, 0.180, 0.062)
	local VolumeDown = SideButton("VolDownHitZone", 1, 0.242, 0.063)
	local PowerButton = SideButton("PowerHitZone", 1, 0.351, 0.062)
	local AlertSlider = SideButton("AlertSliderHitZone", 0, 0.116, 0.062)

	local function Inside(object, point, extra)
		local corner, size = object.AbsolutePosition, object.AbsoluteSize
		extra = extra or 0
		return point.X >= corner.X - extra and point.Y >= corner.Y - extra
			and point.X <= corner.X + size.X + extra and point.Y <= corner.Y + size.Y + extra
	end
	-- Only a finger that comes down on the button and is lifted there counts. on.Down is optional; on.Up(pressed) always follows it.
	local function SidePress(button, on)
		local pressed
		Drag(button, {
			Begin = function()
				pressed = true
				if on.Down then
					on.Down()
				end
			end,
			Move = function(_, point)
				if pressed and not Inside(button, point, Motion.TapSlop * PhoneScale) then
					pressed = false
					on.Up(false)
				end
			end,
			End = function()
				if pressed then
					on.Up(true)
				end
			end,
		})
	end

	SidePress(AlertSlider, { Up = function(pressed)
		if pressed and IsReady() then
			local mode = State:Get("Audio.SoundMode") % 3 + 1
			State:Set("Audio.SoundMode", mode)
			Toast(({ "Ring", "Vibrate", "Silent" })[mode])
			if mode == 2 then
				Buzz()
			end
		end
	end })

	-- Power: hold to start the phone, tap to switch the screen on or off
	local holdCount, held = 0, 0
	SidePress(PowerButton, {
		Down = function()
			holdCount = holdCount + 1
			local mine = holdCount
			task.delay(Motion.PowerHold, function()
				if Running and mine == holdCount and not State:Get("Power.IsBooting") then
					holdCount = holdCount + 1
					Buzz()
					Chassis2D.TriggerColdBoot()
				end
			end)
			held = mine
		end,
		Up = function(pressed)
			if held == holdCount then
				holdCount = holdCount + 1
				if pressed and State:Get("Power.IsPoweredOn") and not State:Get("Power.IsBooting") then
					Chassis2D.SetScreenAwake(not State:Get("Power.ScreenAwake"))
				end
			end
		end,
	})

	-- A finger that misses the glass by a little still counts as being on the phone. Otherwise it would turn the game's camera.
	New("TextButton", PhoneContainer, {
		Name = "PhoneTouch", Size = UDim2.new(1, 28, 1, 20), Position = UDim2.new(0, -14, 0, -10), BackgroundTransparency = 1,
		Text = "", AutoButtonColor = false, ZIndex = -1,
	})

	-- The bar below the phone: drag it to move the phone, tap it twice to bring the phone back to the middle, - and + for the size
	local ScalePill = New("TextButton", PhoneContainer, {
		Name = "ScaleControlPill", Size = UDim2.new(0, 160, 0, BAR_HEIGHT), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, BAR_GAP / PhoneScale), BackgroundColor3 = RGB(18, 18, 22), BackgroundTransparency = 0.30,
		Text = "", AutoButtonColor = false, ZIndex = 106,
	})
	BarScale = New("UIScale", ScalePill, { Scale = math.max(1, BAR_LEAST / PhoneScale) })
	Round(New("Frame", ScalePill, {
		Name = "Handle", Size = UDim2.new(0, 26, 0, 3), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.45,
	}))
	do
		local from, start, lastTap = MoveSpring.Value, Vector2.new(0, 0), -1
		Drag(ScalePill, {
			Begin = function(point)
				if Chassis2D.Locked then
					Chassis2D.Locked()
					return false
				end
				from, start = MoveSpring:Catch(), point
				MoveSpring.InHand = true
			end,
			Move = function(_, point)
				local want = from + point - start
				local most = KeepOnScreen(want)
				MoveSpring:Hold(most + (want - most) * Motion.EdgePull)
			end,
			End = function(moved)
				MoveSpring.InHand = false
				local tapped = not moved and os.clock() - lastTap < Motion.DoubleTap
				lastTap = not moved and not tapped and os.clock() or -1
				local place, view = KeepOnScreen(tapped and Vector2.new(0, 0) or MoveSpring:Aim(moved))
				State:Set("Session.PhoneX", place.X / view.X)
				State:Set("Session.PhoneY", place.Y / view.Y)
				MoveSpring:Release(place, moved)
			end,
		})
	end
	Round(ScalePill)
	Stroke(ScalePill, RGB(60, 60, 70), 1, 0.5)
	local ScaleLabel = New("TextLabel", ScalePill, {
		Name = "ScaleLabel", Size = UDim2.new(1, -64, 1, -6), Position = UDim2.new(0, 32, 0, 6),
		BackgroundTransparency = 1, TextColor3 = RGB(200, 200, 200), TextSize = 11, Weight = "Bold",
	})
	-- Chassis2D.Locked: set while the camera records a video, tells why the phone can't be moved or resized
	function Chassis2D.ChangeSize(step)
		if Chassis2D.Locked then
			Chassis2D.Locked()
			return
		end
		State:Set("Session.PhoneScale", math.clamp(State:Get("Session.PhoneScale") + step, 0.60, 1.40))
	end
	State:Bind("Session.PhoneScale", function(scale)
		SizeSpring:SetTarget(scale)
		ScaleLabel.Text = string.format("Scale: %d%%", math.round(scale * 100))
	end)
	for _, side in ipairs({ { "MinusButton", "－", 0, 2, -0.05 }, { "PlusButton", "＋", 1, -32, 0.05 } }) do
		OnClick(New("TextButton", ScalePill, {
			Name = side[1], Size = UDim2.new(0, 30, 1, 0), Position = UDim2.new(side[3], side[4], 0, 0),
			BackgroundTransparency = 1, Text = side[2], TextColor3 = RGB(220, 220, 220), TextSize = 14, Weight = "Medium",
		}), function()
			Chassis2D.ChangeSize(side[5])
		end)
	end

	-- Volume bar: slides in beside the volume buttons, leaves when the screen is touched or after a moment
	local VolumeBar = New("TextButton", Display, {
		Name = "VolumeSliderPill", Size = UDim2.new(0, 46, 0, 176), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, 6, 0.30, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.84,
		ClipsDescendants = true, ZIndex = 120, Visible = false, Text = "", AutoButtonColor = false,
	})
	Round(VolumeBar, 23)
	Stroke(VolumeBar, WHITE, 1, 0.85)

	local volumeCount, volumeHeld = 0, false
	local VolumeSpring = Spring.new(0, Motion.Volume, function(shown)
		VolumeBar.Visible = shown > 0.01
		VolumeBar.Position = UDim2.new(1, Lerp(6, -58, shown), 0.30, 0)
	end)
	local function HideVolumeLater()
		volumeCount = volumeCount + 1
		local mine = volumeCount
		task.delay(Motion.VolumeStays, function()
			if mine == volumeCount and not volumeHeld then
				VolumeSpring:SetTarget(0)
			end
		end)
	end
	State:Bind("Audio.MediaVolume", FillSlider(VolumeBar, 23, {
		Icon = "speaker",
		OnChange = function(level) State:Set("Audio.MediaVolume", level) end,
		OnHold = function(held)
			volumeHeld = held
			VolumeSpring:SetTarget(1) -- touched while it was leaving: come back
			HideVolumeLater()
		end,
	}))
	local volumePress = 0
	for button, way in pairs({ [VolumeUp] = 1, [VolumeDown] = -1 }) do
		SidePress(button, {
			Down = function()
				volumePress = volumePress + 1
				local mine = volumePress
				local function StepOn(wait)
					if mine ~= volumePress or not Running or not State:Get("Power.IsPoweredOn") then
						return
					end
					local steps = State:Get("Audio.MediaVolume") / Motion.VolumeStep + way
					State:Set("Audio.MediaVolume", math.clamp((way > 0 and math.floor(steps + 0.01) or math.ceil(steps - 0.01)) * Motion.VolumeStep, 0, 1))
					if not ControlCenter.HasVolume() then -- quick settings have a bar of their own
						VolumeSpring:SetTarget(1)
						HideVolumeLater()
					end
					task.delay(wait, StepOn, Motion.VolumeAgain[2])
				end
				StepOn(Motion.VolumeAgain[1])
			end,
			Up = function()
				volumePress = volumePress + 1
			end,
		})
	end
	function Chassis2D.HideVolume()
		VolumeSpring:SetTarget(0)
	end
	Keep(UserInputService.InputBegan:Connect(function(input)
		local press = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		if press and VolumeSpring.Target == 1 and Inside(Display, input.Position) and not Inside(VolumeBar, input.Position) then
			VolumeSpring:SetTarget(0)
		end
	end))

	-- Black covers: screen off, and the fade between start-up and lock screen
	-- (Covers are buttons: in the real game a frame lets taps through to the buttons behind it, even with Active = true.)
	local Blackout = New("TextButton", Display, {
		Name = "UnpoweredBlackoutScreen", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(0, 0, 0), ZIndex = 48,
		Text = "", AutoButtonColor = false,
	})
	Chassis2D.BlackoutScreen = Blackout
	-- 1 = black, 0 = screen visible
	local BlackSpring = Spring.new(1, Motion.Fade, function(black)
		Blackout.BackgroundTransparency = 1 - black
		Blackout.Visible = black > 0
	end)
	Chassis2D.BlackSpring = BlackSpring

	-- Two quick taps on an empty place. setting: the switch in the settings that has to be on.
	function Chassis2D.OnDoubleTap(target, setting, act)
		local lastTap = -1
		OnClick(target, function()
			local now = os.clock()
			local twice = now - lastTap < Motion.DoubleTap
			lastTap = twice and -1 or now
			if twice and State:Get("Prefs.On")[setting] ~= false then
				act()
			end
		end)
	end
	Chassis2D.OnDoubleTap(Blackout, "Double-tap to turn on screen", function()
		if State:Get("Power.IsPoweredOn") and not State:Get("Power.IsBooting") and not State:Get("Power.ScreenAwake") then
			Chassis2D.SetScreenAwake(true)
		end
	end)

	-- Start-up screen. Its frames are loaded when it starts and removed afterwards.
	function Chassis2D.TriggerColdBoot()
		if State:Get("Power.IsBooting") then
			return
		end
		DropAll()
		State:Set("Power.IsBooting", true)
		State:Set("Power.IsPoweredOn", true)
		State:Set("Power.ScreenAwake", true)
		State:Set("Session.Route", "Boot")
		ControlCenter.Reset()
		ApplicationsManager.CloseNow()

		local timing = State:Get("Display.FullBoot") and Motion.BootFull or Motion.BootQuick
		local screen = New("Frame", Display, {
			Name = "BootScreen", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(0, 0, 0), ZIndex = 49,
		})
		local shield = New("TextButton", screen, {
			Name = "Shield", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 100,
		})
		BlackSpring:SnapTo(0) -- the start-up screen covers everything from here on
		-- The picture a real OPPO phone shows first: its name, and "Powered by Android" at the bottom
		local logo = New("ImageLabel", screen, {
			Name = "SwitchOnPicture", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ImageTransparency = 1,
			ScaleType = Enum.ScaleType.Stretch, Image = Asset("Boot/splash_oppo.png"), ZIndex = 2,
		})
		-- One label per frame: showing the next before hiding the last avoids flicker
		local function LoadFrames(prefix, count)
			local frames = {}
			for index = 0, count - 1 do
				local image = Asset(string.format("Boot/%s_%03d.png", prefix, index))
				if image ~= "" then
					table.insert(frames, New("ImageLabel", screen, {
						Name = prefix .. index, Size = UDim2.new(1, 0, 777 / 3168, 0), -- the real place, on a screen 3168 pixels tall
						Position = UDim2.new(0, 0, 688 / 3168, 0), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Stretch,
						Image = image, Visible = false,
					}))
				end
			end
			return frames
		end

		task.spawn(function()
			local intro = LoadFrames("fxa", 109)
			local loop = timing.Loops > 0 and LoadFrames("fxb", 44) or {}

			Fade(logo, timing.LogoIn, { ImageTransparency = 0 })
			task.wait(timing.LogoIn + timing.LogoHold)
			-- The first frame has the same OPPO word in the same place, so only the Android part fades
			local shown = intro[1]
			if shown then
				shown.Visible = true
			end
			Fade(logo, timing.LogoOut, { ImageTransparency = 1 })
			task.wait(timing.LogoOut + timing.Pause)
			if not Running then return end

			local function Play(frames, first)
				local started = os.clock()
				for index = first, #frames do
					local due = started + (index - first) / timing.Fps
					-- skip frames that are already late, so the start-up takes the same time at any FPS
					if due + 1 / timing.Fps > os.clock() or index == #frames then
						if due > os.clock() then
							task.wait(due - os.clock())
						end
						frames[index].Visible = true
						if shown and shown ~= frames[index] then
							shown.Visible = false
						end
						shown = frames[index]
					end
				end
			end
			task.wait(timing.WordHold)
			Play(intro, 2)
			for _ = 1, timing.Loops do
				Play(loop, 1)
			end

			if shown then
				Fade(shown, timing.FadeOut, { ImageTransparency = 1 })
			end
			task.wait(timing.FadeOut + timing.Pause)
			if not Running then return end

			State:Set("Power.IsBooting", false)
			Chassis2D.Lock()
			shield:Destroy() -- the lock screen can be swiped while this fades
			Fade(screen, timing.Reveal, { BackgroundTransparency = 1 })
			task.wait(timing.Reveal)
			screen:Destroy()
		end)
	end
end

--=====================================================================
-- LOCK SCREEN
--=====================================================================

do
	local Home = New("Frame", Display, {
		Name = "HomeScreen", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 10, Visible = false,
	})
	Chassis2D.HomeScreen = Home
	AssetEngine.CreateWallpaper(Home)

	local Lock = New("Frame", Display, {
		Name = "LockScreen", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 36, Visible = false,
	})
	Chassis2D.LockScreen = Lock
	AssetEngine.CreateWallpaper(Lock)

	local LockContent = New("Frame", Lock, {
		Name = "LockContent", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 5,
	})
	StatusBar(LockContent, 10, true) -- the real lock screen has no small time

	-- Tall clock, hours over minutes, with the date at the top right
	local lockDigits = {}
	for row, name in ipairs({ "HourLabel", "MinuteLabel" }) do
		local label = New("Frame", LockContent, {
			Name = name, Size = UDim2.new(0, 160, 0, 265.1), Position = UDim2.new(0, 0, 0, row == 1 and 84.2 or 359.5),
			BackgroundTransparency = 1,
		})
		lockDigits[row * 2 - 1] = ClockDigit(label, "lock", "Digit1", 16.4, 0, true)
		lockDigits[row * 2] = ClockDigit(label, "lock", "Digit2", 86.8, 0)
	end

	local DateLines = {}
	for row = 1, 2 do
		DateLines[row] = New("TextLabel", LockContent, {
			Name = "DateLine" .. row, Size = UDim2.new(0, 110, 0, 24), Position = UDim2.new(1, -133, 0, 58.6 + row * 23.1),
			BackgroundTransparency = 1, Text = "", TextColor3 = WHITE, TextTransparency = 0.4, TextSize = 19,
			TextXAlignment = Enum.TextXAlignment.Right, Weight = "Medium",
		})
	end
	EverySecond(function()
		local digits = os.date("%H%M")
		for index, Show in ipairs(lockDigits) do
			Show(string.sub(digits, index, index))
		end
		DateLines[1].Text = os.date("%d %b")
		DateLines[2].Text = os.date("%a")
	end)

	-- Torch and camera in the bottom corners
	local function Shortcut(name, glyphName, glyph, x)
		local button = New("TextButton", LockContent, {
			Name = name, Size = UDim2.new(0, 44.9, 0, 44.9), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, x, 1, -58.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.86, Text = "",
			AutoButtonColor = false,
		})
		Round(button)
		return button, New("ImageLabel", button, {
			Name = glyphName, Size = UDim2.new(0, 22.3, 0, 22.3), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Image = Glyph(glyph), ImageColor3 = WHITE,
		})
	end
	local FlashlightBtn, LockTorch = Shortcut("FlashlightButton", "LockTorch", "lock_torch", 47.4)
	local CameraShortcutBtn = Shortcut("CameraShortcutButton", "LockCamera", "lock_camera", SCREEN_W - 47.4)
	State:Bind("System.Flashlight", function(on)
		FlashlightBtn.BackgroundTransparency = on and 0 or 0.86
		LockTorch.ImageColor3 = on and RGB(30, 28, 38) or WHITE
	end)
	OnClick(FlashlightBtn, function()
		State:Set("System.Flashlight", not State:Get("System.Flashlight"))
	end)
	OnClick(CameraShortcutBtn, function()
		Chassis2D.UnlockToHomeScreen()
		ApplicationsManager.OpenApp("Camera")
	end)

	-- The lock screen follows the finger and leaves with the speed it was thrown at
	local LockSpring = Spring.new(0, Motion.Lock, function(offset)
		Lock.Position = UDim2.new(0, 0, 0, offset)
	end, function(offset)
		if offset < -SCREEN_H then
			Lock.Visible = false
		end
	end)
	Chassis2D.LockSpring = LockSpring

	local swipeFrom = 0
	local SwipeArea = New("TextButton", Lock, {
		Name = "SwipeGestureDetector", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 4,
	})
	local UNLOCKED = -SCREEN_H - 40
	Drag(SwipeArea, { -- also catches a lock screen that is already flying away
		Begin = function()
			swipeFrom = LockSpring:Catch()
		end,
		Move = function(delta)
			LockSpring:Hold(math.min(swipeFrom + delta.Y, 0))
		end,
		End = function(moved)
			-- from rest a short swipe unlocks; one that was already leaving comes back from the lower half
			local far = State:Get("Session.Route") == "Lock" and Motion.UnlockDistance or SCREEN_H / 2
			local unlock = LockSpring:Aim(moved) < -far
			if not unlock then
				State:Set("Session.Route", "Lock")
			elseif State:Get("Session.Route") == "Lock" then
				Chassis2D.UnlockToHomeScreen()
			end
			LockSpring:Release(unlock and UNLOCKED or 0, moved)
		end,
	})

	Chassis2D.OnDoubleTap(SwipeArea, "Double-tap to lock", function()
		if State:Get("Session.Route") == "Lock" then
			Chassis2D.SetScreenAwake(false)
		end
	end)

	function Chassis2D.Lock()
		State:Set("Session.Route", "Lock")
		Home.Visible = true -- it shows from below while the lock screen is swiped away
		Lock.Visible = true
		LockSpring:SnapTo(0)
	end

	function Chassis2D.UnlockToHomeScreen(speed)
		if State:Get("Session.Route") ~= "Lock" then
			return
		end
		State:Set("Session.Route", ApplicationsManager.Current and "App" or "Home")
		LockSpring:SetTarget(UNLOCKED, speed)
	end

	-- Switching the screen off also locks the phone
	function Chassis2D.SetScreenAwake(awake)
		DropAll()
		State:Set("Power.ScreenAwake", awake)
		ControlCenter.Reset()
		if awake then
			Chassis2D.BlackSpring:SetTarget(0)
		else
			Chassis2D.BlackSpring:SnapTo(1)
			Chassis2D.Lock()
		end
	end

	-- Real light on your character, only you can see it
	local torch
	local function UpdateTorch()
		if torch then
			torch:Destroy()
			torch = nil
		end
		local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if root and State:Get("System.Flashlight") then
			torch = New("SpotLight", root, {
				Name = "OPPO_Flashlight", Range = 40, Brightness = 6 * State:Get("System.FlashLevel"), Color = RGB(255, 250, 240), Angle = 75,
			})
		end
	end
	State:Bind("System.Flashlight", UpdateTorch)
	State:Bind("System.FlashLevel", function(level)
		if torch then
			torch.Brightness = 6 * level
		end
	end)
	Keep(function()
		if torch then torch:Destroy() end
	end)

	-- One 3D phone per life, held while the phone is up. Only you can see it: it is made on your PC.
	Chassis2D.IsUp = false
	local grip

	local function HoldTool(hold)
		local character, tool = LocalPlayer.Character, Hardware3D.Tool
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not tool or not humanoid then
			return
		end
		if not hold then
			if tool.Parent == character then
				humanoid:UnequipTools()
			end
			return
		end
		if tool.Parent ~= character then
			humanoid:EquipTool(tool)
		end
		-- Roblox normally joins the tool to the hand. If it did not, because the tool exists only here, do it.
		task.delay(0.3, function()
			local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm")
			if Running and hand and tool.Parent == character and not hand:FindFirstChild("RightGrip") then
				local spot = hand:FindFirstChild("RightGripAttachment")
				grip = New("Weld", hand, {
					Name = "RightGrip", Part0 = hand, Part1 = tool:FindFirstChild("Handle"), C1 = tool.Grip,
					C0 = spot and spot.CFrame or CFrame.new(0, -hand.Size.Y / 2, 0) * CFrame.Angles(math.rad(-90), 0, 0),
				})
			end
		end)
	end

	-- Raise the phone or put it away. It can turn around halfway.
	function Chassis2D.SetUp(up)
		if up == Chassis2D.IsUp then
			return
		end
		Chassis2D.IsUp = up
		if not up then
			DropAll()
		end
		Chassis2D.RaiseSpring:SetTarget(up and 1 or 0)
		Guard(HoldTool, up)
	end

	local function DropGrip()
		if grip then
			grip:Destroy()
			grip = nil
		end
	end
	local function RemoveTool()
		local tool = Hardware3D.Tool
		Hardware3D.Tool = nil -- first, so its Unequipped event is ignored
		DropGrip()
		if tool then tool:Destroy() end
	end

	local function GiveTool(character)
		RemoveTool()
		local tool = Hardware3D.CreatePhoneTool()
		tool.Equipped:Connect(function()
			Chassis2D.SetUp(true)
		end)
		tool.Unequipped:Connect(function()
			DropGrip()
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if tool == Hardware3D.Tool and humanoid and humanoid.Health > 0 then -- dying does not put it away
				Chassis2D.SetUp(false)
			end
		end)
		tool.Parent = LocalPlayer:WaitForChild("Backpack")
		character:WaitForChild("HumanoidRootPart", 10)
		if tool ~= Hardware3D.Tool then
			return -- another life started while this one was loading
		end
		UpdateTorch()
		Chassis2D.ShowScreen3D()
		if Chassis2D.IsUp then
			Guard(HoldTool, true)
		end
	end

	function Chassis2D.ShowScreen3D()
		if Hardware3D.Tool then
			Hardware3D.Screen.Enabled = IsReady() == true
			Hardware3D.Clock.Text = TimeText()
		end
	end
	State:Bind("Power.ScreenAwake", Chassis2D.ShowScreen3D)
	State:Bind("Power.IsBooting", Chassis2D.ShowScreen3D)
	EverySecond(Chassis2D.ShowScreen3D)

	Keep(LocalPlayer.CharacterAdded:Connect(GiveTool))
	Keep(RemoveTool)
	if LocalPlayer.Character then
		task.spawn(GiveTool, LocalPlayer.Character)
	end

	-- The key. Settings can ask for the next key press through Chassis2D.CatchKey.
	Keep(UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		local name, catch = input.KeyCode.Name, Chassis2D.CatchKey
		if catch then
			Chassis2D.CatchKey = nil
			catch(name)
		elseif not processed and not UserInputService:GetFocusedTextBox() and name == State:Get("Session.RaiseKey") then
			Chassis2D.SetUp(not Chassis2D.IsUp)
		end
	end))

	-- The button for touch screens. It has its own window, so it stays when the phone is away.
	local ButtonGui = Keep(New("ScreenGui", Chassis2D.ScreenGui.Parent, {
		Name = "ColorOS17_PhoneButton", ResetOnSpawn = false, DisplayOrder = 99, IgnoreGuiInset = true,
	}))
	local PhoneButton = New("TextButton", ButtonGui, {
		Name = "PhoneButton", Size = UDim2.new(0, 52, 0, 52), AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -16, 0.4, 0), BackgroundColor3 = RGB(18, 18, 22), BackgroundTransparency = 0.25,
		Text = "", AutoButtonColor = false,
	})
	Round(PhoneButton)
	Stroke(PhoneButton, WHITE, 1, 0.7)
	local Shape = New("Frame", PhoneButton, {
		Name = "Shape", Size = UDim2.new(0, 16, 0, 28), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = RGB(240, 100, 20),
	})
	Round(Shape, 4)
	Stroke(Shape, WHITE, 2, 0)
	Pressable(PhoneButton, PhoneButton)
	OnClick(PhoneButton, function()
		Chassis2D.SetUp(not Chassis2D.IsUp)
	end)
	State:Bind("Session.PhoneButton", function(on)
		ButtonGui.Enabled = on
	end)
end

-- Called once at the very end, when every part exists
function Chassis2D.Restore()
	local on = State:Get("Power.IsPoweredOn")
	Chassis2D.BlackSpring:SnapTo(on and State:Get("Power.ScreenAwake") and 0 or 1)
	if not on then
		State:Set("Session.Route", "Boot")
	elseif State:Get("Power.ScreenAwake") and State:Get("Session.Route") ~= "Lock" and State:Get("Session.Route") ~= "Boot" then
		State:Set("Session.Route", "Home")
		Chassis2D.HomeScreen.Visible = true
	else
		Chassis2D.Lock()
	end
end

--=====================================================================
-- MUSIC: pill around the camera that opens into a player card
--=====================================================================

local FluidCloud = {
	InApp = nil, -- the alert whose own app is open: it is not on the pill then
	Allowed = false, -- the pill shows on the home and lock screen and over apps
	ClockAlert = nil, -- set by the Clock app while a timer or stopwatch is busy
	TrackIndex = 1,
	IsPlaying = true,
	Liked = true,
	Tracks = {
		{
			Title = "Echoes",
			Artist = "Lumen Reed",
			Duration = 337,
			Elapsed = 140,
			Card = RGB(35, 49, 59),
		},
		{
			Title = "Quivorae",
			Artist = "Meyn Ilo",
			Duration = 150,
			Elapsed = 2,
			Card = RGB(42, 35, 59),
		},
	},
}

local BuildArtwork
do -- a block of its own: Roblox allows 200 variables per function

-- 1. Full-screen invisible dismissal shield for Fluid Cloud
local DismissZone = New("TextButton", Display, {
	-- the status bar stays free, so a panel can be pulled out over open cards
	Name = "FluidDismissZone", Size = UDim2.new(1, 0, 1, -32), Position = UDim2.new(0, 0, 0, 32), BackgroundTransparency = 1, Text = "", ZIndex = 44,
	Visible = false,
})

-- Every size here is in dp, the unit of the ColorOS files: the screen is 360 dp wide.
local DP = SCREEN_W / 360
local PILL_W, PILL_H = { Music = 100, Clock = 115 }, 30
local CARD_W, CARD_H, CLOCK_H, CARD_GAP = 328, 144, 88, 9 -- [ColorOS], the clock from its own card in the Clock app
local CAMERA_Y, CARD_Y = 26, 48 * DP -- phone pixels: middle of the camera, top of the first card
local function Within(width, height, x, y, w, h) -- place and size inside a box of width x height dp, as fractions
	return UDim2.new(x / width, 0, y / height, 0), UDim2.new(w / width, 0, h / height, 0)
end

-- 2. The pill: cover on the left, sound wave on the right. For the clock: its picture and the time.
local CompactPill = New("TextButton", Display, {
	Name = "FluidCloudCompactPill", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, CAMERA_Y / SCREEN_H, 0),
	Size = UDim2.new(PILL_W.Music * DP / SCREEN_W, 0, PILL_H * DP / SCREEN_H, 0), BackgroundColor3 = RGB(0, 0, 0), ZIndex = 47, -- above the cards, which fall out of it
	Text = "", AutoButtonColor = false, Visible = false,
})
Round(CompactPill)
Stroke(CompactPill, RGB(149, 149, 149), 1.3 * DP, 0.75)
-- Where a finger can bring back an alert that was swiped away
local AlertZone = New("TextButton", Display, {
	Name = "AlertZone", AnchorPoint = Vector2.new(0.5, 0.5), Position = CompactPill.Position, Size = CompactPill.Size,
	BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 42, Visible = false,
})

local PillContent = New("CanvasGroup", CompactPill, { Name = "PillContent", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 })
local PillPages = {}
for name in pairs(PILL_W) do
	PillPages[name] = New("Frame", PillContent, {
		Name = "Pill" .. name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false,
	})
end
local place, size = Within(PILL_W.Music, PILL_H, 5, 5, 20, 20)
local PillCover = New("Frame", PillPages.Music, { Name = "PillCover", Position = place, Size = size, ClipsDescendants = true })
place, size = Within(PILL_W.Music, PILL_H, 75, 5, 20, 20)
local Wave = New("Frame", PillPages.Music, { Name = "Wave", Position = place, Size = size, BackgroundTransparency = 1 })
-- [Clock app] The stopwatch, whose hand goes round once a second while it runs, or the hourglass of the timer
local function ClockPicture(parent, place, size, watch, timer)
	local box = New("Frame", parent, { Name = "ClockPicture", Position = place, Size = size, BackgroundTransparency = 1 })
	local function Picture(name, file, x, y, part)
		return New("ImageLabel", box, {
			Name = name, Size = UDim2.new(part, 0, part, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, y, 0),
			BackgroundTransparency = 1, Image = Asset("Media/" .. file .. ".png"), ScaleType = Enum.ScaleType.Fit,
		})
	end
	local hand = Picture("WatchHand", "alert_watch_hand", 0.5, 0.54, 68 / 144)
	local body, glass = Picture("WatchPicture", watch, 0.5, 0.5, 1), Picture("TimerPicture", timer, 0.5, 0.5, 1)
	hand.ZIndex = 2
	if body.Image == "" then -- no files: a plain blue watch
		Round(New("Frame", body, {
			Name = "Plain", Size = UDim2.new(0.74, 0, 0.74, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.54, 0),
			BackgroundColor3 = RGB(62, 155, 255),
		}))
		New("Frame", hand, { Name = "Plain", Size = UDim2.new(0.14, 0, 0.5, 0), Position = UDim2.new(0.43, 0, 0, 0), BackgroundColor3 = WHITE })
		Round(New("Frame", glass, {
			Name = "Plain", Size = UDim2.new(0.6, 0, 0.8, 0), Position = UDim2.new(0.2, 0, 0.1, 0), BackgroundColor3 = RGB(62, 155, 255),
		}), 3)
	end
	return function(alert, turn)
		body.Visible, hand.Visible, glass.Visible = alert.Turn ~= nil, alert.Turn ~= nil, alert.Turn == nil
		hand.Rotation = turn
	end
end
place, size = Within(PILL_W.Clock, PILL_H, 6, 4, 22, 22)
local ShowPillPicture = ClockPicture(PillPages.Clock, place, size, "alert_watch_small", "alert_timer_small")
place, size = Within(PILL_W.Clock, PILL_H, 45, 5, 60, 20)
local PillTime = New("TextLabel", PillPages.Clock, {
	Name = "PillTime", Position = place, Size = size, BackgroundTransparency = 1, TextColor3 = RGB(92, 157, 255), TextSize = 13, Text = "",
	TextXAlignment = Enum.TextXAlignment.Right, Weight = "Medium",
})

-- The small curve left of the pill that says there is another alert: a piece of a ring around the pill's round end
local MoreMark = New("Frame", CompactPill, {
	Name = "MoreMark", Size = UDim2.new(0, 4 * DP, 0, 17 * DP), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -6 * DP, 0.5, 0),
	BackgroundTransparency = 1, ClipsDescendants = true, Visible = false,
})
local MoreRing = New("Frame", MoreMark, {
	Name = "Ring", Size = UDim2.new(0, 40 * DP, 0, 40 * DP), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 1.5 * DP, 0.5, 0),
	BackgroundTransparency = 1,
})
Round(MoreRing)
local MoreLine = Stroke(MoreRing, WHITE, 1.5 * DP, 0.72)

-- The wave of ColorOS (voice_print_dark): six bars on a square of 72. Each has { frame, height, frame, height ... } at 30 frames
-- a second. Frame 71 is the same picture as frame 10, so it goes round between those two.
local WAVE_FROM, WAVE_TO, WAVE_FPS = 10, 71, 30
local WAVE = {
	{ X = 9.8, 10, 24, 16, 13, 24.9, 31, 36.8, 13, 43.2, 22, 49.7, 13, 63.6, 42, 71, 24 },
	{ X = 20, 10, 40.6, 22.4, 11.6, 30.8, 30.6, 44.2, 12.6, 51.2, 19.6, 56.6, 10.6, 71, 40.6 },
	{ X = 30.4, 10, 14, 18.5, 43, 27.9, 14, 36.8, 34, 43.7, 14, 49.7, 20, 56.6, 15, 63.6, 28, 71, 14 },
	{ X = 40.7, 10, 18, 15.5, 12, 22.9, 43, 35.3, 15, 43.2, 33, 56.6, 12, 63.1, 21, 71, 18 },
	{ X = 51.6, 10, 22, 22.9, 13, 29.3, 43, 41.7, 14, 49.2, 32, 64.1, 12, 71, 22 },
	{ X = 62, 10, 13, 17.4, 24, 29.3, 13, 38, 40, 48.2, 14, 56.1, 32, 71, 13 },
}
for _, bar in ipairs(WAVE) do
	bar.Part = New("Frame", Wave, {
		Name = "WaveBar", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(bar.X / 72, 0, 0.5, 0),
		Size = UDim2.new(6 / 72, 0, 6 / 72, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.2,
	})
	Round(bar.Part)
end
local function WaveHeight(bar, frame)
	for key = 3, #bar, 2 do
		if frame <= bar[key] then
			local part = math.clamp((frame - bar[key - 2]) / (bar[key] - bar[key - 2]), 0, 1)
			return Lerp(bar[key - 1], bar[key + 1], part * part * (3 - 2 * part))
		end
	end
	return bar[2]
end

local Cards = {
	Open = 0, -- how far they are open; the pill makes room for them
	Width = PILL_W.Music, -- of the alert that is on the pill
	Leaving = nil, -- the card whose app has just opened; the window took over from it
	Gone = 0, -- how far the other card has faded since
	Early = 0, -- 1 = on the way back into the pill: what is on the cards fades at once
	There = { Clock = 0, Music = 1 }, -- which cards there are; the clock's card pushes the one of the music down
	Aside = 0, Seen = 1, -- set by the notification panel while it changes into quick settings
}
-- 3. The cards. Each is a black drop that falls out of the camera and lights up as it grows.
local function Drop(name, height)
	local card = New("CanvasGroup", Display, {
		Name = name, AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = RGB(24, 24, 24), ZIndex = 46, Visible = false,
	})
	-- laid out at full size and never squeezed: a small card shows only the middle of it
	local content = New("Frame", card, {
		Name = "CardContent", Size = UDim2.new(0, CARD_W * DP, 0, height * DP), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, ZIndex = 2,
	})
	return {
		Card = card, Content = content, Height = height, Scale = New("UIScale", content, {}),
		Corner = Round(card, 20 * DP), Line = Stroke(card, WHITE, DP, 0.86),
		Dusk = New("Frame", card, { Name = "Dusk", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(0, 0, 0), ZIndex = 4 }),
		Grab = New("TextButton", card, {
			Name = "GrabZone", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		}),
	}
end
-- p: 0 = it is the pill, 1 = open. top: dp below the first card. [Video] Black until it is more than half open; on the way back
-- it is black almost at once.
local function ShowDrop(drop, p, top)
	drop.Card.Visible = p > 0.004
	if not drop.Card.Visible then
		if drop.Mark then
			drop.Mark:Destroy()
			drop.Mark, drop.Card.ZIndex = nil, 46
		end
		return
	end
	local width, height = Lerp(Cards.Width, CARD_W, p) * DP, Lerp(PILL_H, drop.Height, p) * DP
	local fallen = 1 - (1 - math.min(p, 1)) ^ 3
	drop.Card.Size = UDim2.new(width / SCREEN_W, 0, height / SCREEN_H, 0) -- fractions, so it glides between pixels
	drop.Card.Position = UDim2.new(0.5, 0, Lerp(CAMERA_Y - PILL_H * DP / 2, CARD_Y + top * DP, fallen) / SCREEN_H, 0)
	drop.Corner.CornerRadius = UDim.new(0, math.min(20 * DP, height / 2))
	drop.Scale.Scale = math.max(p, 1)
	local dark = Lerp(0.55, 0.85, Cards.Early)
	local light = math.clamp((p - dark) / (1 - dark), 0, 1) * (1 - Cards.Early)
	-- On the way back the card of the alert that is on the pill shows the pill's own picture at once. It lies on the pill until it is one.
	local mine = Cards.Early > 0 and FluidCloud.Front() == drop.Alert
	if mine and not drop.Mark then
		drop.Mark = FluidCloud.Mark(drop.Alert, drop.Dusk)
	elseif not mine and drop.Mark then
		drop.Mark:Destroy()
		drop.Mark = nil
	end
	drop.Card.ZIndex = mine and 48 or 46
	if mine then
		drop.Mark.GroupTransparency = 1 - Cards.Early
		drop.Mark.UIScale.Scale = width / drop.Mark.Size.X.Offset
	end
	drop.Dusk.BackgroundTransparency = light
	drop.Dusk.Visible = light < 0.999
	drop.Line.Transparency = 1 - 0.14 * light
	-- above the buttons while the card moves, below them once it is open
	drop.Grab.ZIndex = p < 0.98 and 5 or 1
end
-- The same card in the notification panel: it grows a little, slides down and fades in. top: dp from the top of the screen.
-- there: 0 = this alert is not shown now
local function ShowInPanel(drop, p, top, there)
	drop.Card.Visible = p * there > 0.004
	local scale = Lerp(Motion.PanelCard, 1, p) * Lerp(Motion.PanelLeaves, 1, Cards.Seen)
	drop.Card.Size = UDim2.new(CARD_W * scale * DP / SCREEN_W, 0, drop.Height * scale * DP / SCREEN_H, 0)
	drop.Card.Position = UDim2.new(0.5 + Cards.Aside / SCREEN_W, 0, Lerp(top - 30, top, p) * DP / SCREEN_H, 0)
	drop.Card.GroupTransparency = 1 - math.clamp(p * 1.5, 0, 1) * Cards.Seen * there * (1 - Cards.Gone)
	drop.Card.BackgroundTransparency = 0.15
	drop.Corner.CornerRadius = UDim.new(0, 20 * DP * scale)
	drop.Scale.Scale = scale
	drop.Dusk.Visible = false
	drop.Line.Transparency = 0.86
	drop.Grab.ZIndex = p < 0.98 and 5 or 1
end
-- The panel is pulled out over open cards: they glide from one place to the other. part: 0 = still open, 1 = in the panel.
local function ShowBetween(drop, part, open, inPanel)
	open()
	if not drop.Card.Visible then
		inPanel()
		return
	end
	local card = drop.Card
	local size, place, corner, scale, dusk = card.Size, card.Position, drop.Corner.CornerRadius.Offset, drop.Scale.Scale, drop.Dusk.BackgroundTransparency
	inPanel()
	card.Visible = true
	card.Size = UDim2.new(Lerp(size.X.Scale, card.Size.X.Scale, part), 0, Lerp(size.Y.Scale, card.Size.Y.Scale, part), 0)
	card.Position = UDim2.new(Lerp(place.X.Scale, card.Position.X.Scale, part), 0, Lerp(place.Y.Scale, card.Position.Y.Scale, part), 0)
	card.GroupTransparency, card.BackgroundTransparency = card.GroupTransparency * part, 0.15 * part
	drop.Corner.CornerRadius = UDim.new(0, Lerp(corner, drop.Corner.CornerRadius.Offset, part))
	drop.Scale.Scale = Lerp(scale, drop.Scale.Scale, part)
	drop.Dusk.BackgroundTransparency = Lerp(dusk, 1, part)
	drop.Dusk.Visible = drop.Dusk.BackgroundTransparency < 0.999
end
local MusicDrop, ClockDrop = Drop("FluidCloudExpandedCard", CARD_H), Drop("ClockCard", CLOCK_H)
MusicDrop.Alert, ClockDrop.Alert = "Music", "Clock"
local ExpandedCard, CardContent = MusicDrop.Card, MusicDrop.Content
local function OnCard(x, y, w, h)
	return Within(CARD_W, CARD_H, x, y, w, h)
end

place, size = OnCard(16, 16, 44, 44)
local AlbumArt = New("Frame", CardContent, { Name = "AlbumArt", Size = size, Position = place, ClipsDescendants = true })

-- Genuine & Procedural Artwork Renderer
function BuildArtwork(trackIndex, parentFrame, corner)
	parentFrame:ClearAllChildren()
	Round(parentFrame, corner)
	parentFrame.ClipsDescendants = true

	local art = Asset(trackIndex == 1 and "Media/album_echoes.png" or "Media/album_quivorae.png")
	if art ~= "" then
		-- The files are 114 x 114 with black corners painted in: leave out the rim and round the picture itself
		Round(New("ImageLabel", parentFrame, {
			Name = "GenuineAlbumArt", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = art,
			ImageRectOffset = Vector2.new(4, 4), ImageRectSize = Vector2.new(106, 106),
		}), corner)
		return
	end

	if trackIndex == 1 then
		-- Track 1: "Echoes" by Lumen Reed (Sunset landscape over twilight ocean)
		local Sky = New("Frame", parentFrame, {
			Size = UDim2.new(1, 0, 0.58, 0), BackgroundColor3 = RGB(246, 172, 105),
		})

		New("UIGradient", Sky, {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.0, RGB(235, 145, 95)),
				ColorSequenceKeypoint.new(0.5, RGB(248, 185, 115)),
				ColorSequenceKeypoint.new(1.0, RGB(252, 225, 155)),
			}),
		})

		local Figure = New("Frame", parentFrame, {
			Size = UDim2.new(0, 5, 0, 12), AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.48, 0, 0.58, 0), BackgroundColor3 = RGB(45, 55, 75),
		})
		Round(Figure, UDim.new(0.5, 0))

		local Water = New("Frame", parentFrame, {
			Size = UDim2.new(1, 0, 0.42, 0), Position = UDim2.new(0, 0, 0.58, 0),
			BackgroundColor3 = RGB(115, 150, 195),
		})

		New("UIGradient", Water, {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.0, RGB(135, 168, 208)),
				ColorSequenceKeypoint.new(1.0, RGB(38, 50, 72)),
			}),
		})

	elseif trackIndex == 2 then
		-- Track 2: "Quivorae" by Meyn Ilo (Deep space purple cosmic vortex)
		local Void = New("Frame", parentFrame, { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(16, 10, 32) })

		New("UIGradient", Void, {
			Rotation = 45,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.0, RGB(42, 20, 75)),
				ColorSequenceKeypoint.new(1.0, RGB(12, 8, 24)),
			}),
		})

		local Halo2 = New("Frame", parentFrame, {
			Size = UDim2.new(0, 42, 0, 42), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1,
		})
		Stroke(Halo2, RGB(135, 65, 225), 1.5, 0.55)
		Round(Halo2)

		local Halo1 = New("Frame", parentFrame, {
			Size = UDim2.new(0, 26, 0, 26), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1,
		})
		Stroke(Halo1, RGB(180, 120, 255), 2.2, 0.25)
		Round(Halo1)

		local Core = New("Frame", parentFrame, {
			Size = UDim2.new(0, 12, 0, 12), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = RGB(255, 248, 255),
		})
		Round(Core)
	end
end

-- Song title and artist
place, size = OnCard(66, 16, 210, 24)
local TitleLabel = New("TextLabel", CardContent, {
	Name = "TrackTitle", Size = size, Position = place, BackgroundTransparency = 1, TextColor3 = WHITE, TextSize = 15,
	TextXAlignment = Enum.TextXAlignment.Left, Weight = "Medium", TextTruncate = Enum.TextTruncate.AtEnd,
})
place, size = OnCard(66, 42, 210, 20)
local ArtistLabel = New("TextLabel", CardContent, {
	Name = "TrackArtist", Size = size, Position = place, BackgroundTransparency = 1, TextColor3 = WHITE, TextTransparency = 0.46,
	TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Weight = "Regular", TextTruncate = Enum.TextTruncate.AtEnd,
})

-- Red OPPO Music App Badge in Top Right
place, size = OnCard(288, 16, 24, 24)
local MusicBadge = New("Frame", CardContent, {
	Name = "MusicBadge", Size = size, Position = place, BackgroundColor3 = RGB(250, 42, 60),
})
Round(MusicBadge)

if Asset("Media/badge_music.png") ~= "" then
	New("ImageLabel", MusicBadge, {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = Asset("Media/badge_music.png"),
		ScaleType = Enum.ScaleType.Fit,
	})
else
	New("UIGradient", MusicBadge, { Rotation = 45, Color = ColorSequence.new(RGB(252, 75, 85), RGB(222, 40, 50)) })

	-- White Eighth Music Note Vector
	local NoteContainer = New("Frame", MusicBadge, {
		Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1,
	})

	New("Frame", NoteContainer, {
		Size = UDim2.new(0, 2.5, 0, 11), Position = UDim2.new(1, -3, 0, 1),
		BackgroundColor3 = WHITE,
	})

	local NHead = New("Frame", NoteContainer, {
		Size = UDim2.new(0, 7.5, 0, 5.5), Position = UDim2.new(0, 1, 1, -5.5), Rotation = -20,
		BackgroundColor3 = WHITE,
	})
	Round(NHead)

	local NFlag = New("Frame", NoteContainer, {
		Size = UDim2.new(0, 5, 0, 3), Position = UDim2.new(1, -6, 0, 1), Rotation = 25,
		BackgroundColor3 = WHITE,
	})
	Round(NFlag, UDim.new(0.5, 0))
end

-- Time, progress bar and length in one row
local function TimeLabel(name, x, align)
	local at, big = OnCard(x, 68, 30, 14)
	return New("TextLabel", CardContent, {
		Name = name, Size = big, Position = at, BackgroundTransparency = 1, TextColor3 = WHITE, TextTransparency = 0.46, TextSize = 10,
		TextXAlignment = align, Weight = "Digits",
	})
end
local ElapsedLabel = TimeLabel("ElapsedLabel", 16, Enum.TextXAlignment.Left)
local DurationLabel = TimeLabel("DurationLabel", 282, Enum.TextXAlignment.Right)
place, size = OnCard(48, 72, 232, 6)
local ProgressTrack = New("Frame", CardContent, {
	Name = "ProgressBarTrack", Size = size, Position = place, BackgroundColor3 = WHITE, BackgroundTransparency = 0.85, ZIndex = 3,
})
Round(ProgressTrack)
local ProgressFill = New("Frame", ProgressTrack, {
	Name = "ProgressFill", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(0.42, 0, 5 / 6, 0),
	BackgroundColor3 = WHITE,
})
Round(ProgressFill)

-- Five buttons of 42 dp; play and pause is a white circle
local function CardButton(name, x)
	local at, box = OnCard(x - 21, 88, 42, 42)
	local button = New("TextButton", CardContent, {
		Name = name, Size = box, Position = at, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
	})
	local function Picture(file, part, visible)
		return New("ImageLabel", button, {
			Name = "Picture", Size = UDim2.new(part, 0, part, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundTransparency = 1, Image = file, ScaleType = Enum.ScaleType.Fit, Visible = visible,
		})
	end
	return button, Picture
end
local CastBtn, picture = CardButton("CastButton", 37)
picture(Asset("Media/fc_cast.png"), 0.523, true)
local PrevBtn
PrevBtn, picture = CardButton("PrevButton", 101)
picture(Glyph("prev"), 0.574, true)
local PlayBtn
PlayBtn, picture = CardButton("PlayPauseButton", 164)
PlayBtn.BackgroundTransparency, PlayBtn.BackgroundColor3 = 0, WHITE
Round(PlayBtn)
local PauseIcon, PlayIcon = picture(Glyph("pause"), 0.58, true), picture(Glyph("play"), 0.58, false)
PauseIcon.Name, PlayIcon.Name = "PauseIcon", "PlayTriangle"
local NextBtn
NextBtn, picture = CardButton("NextButton", 227)
picture(Glyph("next"), 0.574, true)
local HeartBtn
HeartBtn, picture = CardButton("HeartButton", 291)
local HeartPicture = picture(Asset("Media/fc_heart.png"), 0.523, true)

-- 4. The card of a busy timer or stopwatch, as the Clock app describes it: picture, time, what it does, two round buttons
do
	local function OnClock(x, y, w, h)
		return Within(CARD_W, CLOCK_H, x, y, w, h)
	end
	place, size = OnClock(16, 20, 48, 48)
	ClockDrop.ShowPicture = ClockPicture(ClockDrop.Content, place, size, "alert_watch", "alert_timer")
	local function ClockLabel(name, y, height, textSize, weight, clear)
		local at, big = OnClock(74, y, 150, height)
		return New("TextLabel", ClockDrop.Content, {
			Name = name, Position = at, Size = big, BackgroundTransparency = 1, TextColor3 = WHITE, TextTransparency = clear, TextSize = textSize,
			Text = "", TextXAlignment = Enum.TextXAlignment.Left, Weight = weight,
		})
	end
	ClockDrop.Time = ClockLabel("CardTime", 19, 28, 20, "Medium", 0)
	ClockDrop.Note = ClockLabel("CardNote", 48, 20, 13, "Regular", 0.46)
	local function ClockButton(name, x, color, clear)
		local at, big = OnClock(x, 23, 42, 42)
		local button = New("TextButton", ClockDrop.Content, {
			Name = name, Position = at, Size = big, BackgroundColor3 = color, BackgroundTransparency = clear, Text = "", AutoButtonColor = false, ZIndex = 3,
		})
		Round(button)
		return button, function(picture, file, spare)
			local image = Asset("Media/" .. file .. ".png")
			return New("ImageLabel", button, {
				Name = picture, Size = image ~= "" and UDim2.new(1, 0, 1, 0) or UDim2.new(0.5, 0, 0.5, 0), AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Image = image ~= "" and image or Glyph(spare), ScaleType = Enum.ScaleType.Fit,
			})
		end
	end
	local OnLeft, OnMain
	ClockDrop.Left, OnLeft = ClockButton("ClockLeft", 216, WHITE, 0.84)
	ClockDrop.Lap, ClockDrop.Exit = OnLeft("LapPicture", "alert_lap", "next"), OnLeft("ExitPicture", "alert_exit", "pause")
	ClockDrop.Main, OnMain = ClockButton("ClockMain", 270, RGB(36, 124, 255), 0)
	ClockDrop.Pause, ClockDrop.Play = OnMain("PausePicture", "alert_pause", "pause"), OnMain("PlayPicture", "alert_start", "play")
end

-- THE PILL. With two alerts (clock and music) a sideways swipe to either side shows the other one. A single alert is hidden by it.
local sinceShade = 0 -- seconds since quick settings were gone
local cardOpen = false -- open, or on its way
local shownAlert = "Music" -- the alert on the pill, or nil when it was swiped away
local coming -- the alert it changes to as soon as it is narrow enough
local held = false -- a finger is on the pill
local function Alerts()
	local row = {}
	for _, name in ipairs({ "Clock", "Music" }) do
		if FluidCloud.InApp ~= name and (name == "Music" or FluidCloud.ClockAlert) then
			row[#row + 1] = name
		end
	end
	return row
end
local PillSpring
-- What is on the pill comes in softly after a window has become the pill
Cards.Ink = Spring.new(1, Motion.PillInk, function()
	PillSpring.OnUpdate(PillSpring.Value)
end)
local function ShowPill()
	if not FluidCloud.Allowed then
		if PillSpring.Value ~= 0 or PillSpring.Target ~= 0 then
			PillSpring:SnapTo(0)
		end
		AlertZone.Visible = false
		return
	elseif sinceShade < Motion.PillReturns then -- a panel is open
		if PillSpring.Target ~= 0 or PillSpring.Value ~= 0 and not PillSpring.IsActive then
			PillSpring.Config = Motion.PillAway
			PillSpring:SetTarget(0)
		end
		AlertZone.Visible = false
		return
	end
	if held then
		return
	end
	if coming and PillSpring.Value <= Motion.PillSqueeze + 0.02 then
		shownAlert, coming = coming, nil
	end
	AlertZone.Visible = not shownAlert and not coming and not cardOpen and not Cards.Landing
	local goal = Cards.Landing and 0 or coming and Motion.PillSqueeze or shownAlert and 1 or 0
	if PillSpring.Target ~= goal or PillSpring.Value ~= goal and not PillSpring.IsActive then
		PillSpring.Config = goal == 1 and Motion.PillBack or Motion.PillAway
		PillSpring:SetTarget(goal)
	end
end
PillSpring = Spring.new(0, Motion.PillBack, function(s)
	if coming then
		ShowPill()
	end
	local alert = shownAlert or "Music"
	Cards.Width = PILL_W[alert]
	-- [Video] It stays whole until the cards are more than half open. Then only the camera is left.
	local room = math.clamp((Cards.Open - 0.5) / 0.5, 0, 1)
	local width = Cards.Width * math.max(s, 0) * (1 - room * room * (3 - 2 * room)) * math.max(1 - Cards.Open, 1)
	CompactPill.Visible = width > 1.5
	if not CompactPill.Visible then
		return
	end
	CompactPill.Size = UDim2.new(width * DP / SCREEN_W, 0, math.min(PILL_H, width) * DP / SCREEN_H, 0)
	PillContent.GroupTransparency = 1 - (Cards.Marked and 1 or math.clamp(Cards.Ink.Value, 0, 1)) * math.clamp((s - Motion.PillSqueeze) / 0.28, 0, 1) * (1 - math.clamp(Cards.Open / 0.2, 0, 1))
	for name, page in pairs(PillPages) do
		page.Visible = name == alert
	end
	local mark = #Alerts() > 1 and Cards.Open < 0.1 and math.clamp((s - 0.85) / 0.15, 0, 1) * math.clamp(Cards.Ink.Value, 0, 1) or 0
	MoreMark.Visible = mark > 0
	MoreLine.Transparency = 1 - 0.28 * mark
end)

-- THE CARDS open and shut together and can turn around at any moment
local panel = 0 -- how far the notification panel is open; it shows the same cards
local panelOver = 0 -- how far it is pulled past its end, in dp
local FluidSpring = Spring.new(0, Motion.MusicCard, function(p)
	DismissZone.Visible = p > 0.004 and not Cards.Leaving
	Cards.Open = Cards.Leaving and 0 or p
	PillSpring.OnUpdate(PillSpring.Value)
	local there = Cards.There
	local below = there.Clock * (CLOCK_H + CARD_GAP)
	for name, drop in pairs({ Clock = ClockDrop, Music = MusicDrop }) do
		local function Open()
			ShowDrop(drop, p * there[name], name == "Music" and below or 0)
		end
		local function InPanel()
			ShowInPanel(drop, panel, 129 + panelOver + (name == "Music" and below + there.Clock * panelOver / 4 or 0), there[name])
		end
		if panel > 0 and p > 0 and not Cards.Leaving then
			ShowBetween(drop, panel / (panel + p), Open, InPanel)
		elseif panel > 0 then
			InPanel()
		else
			Open()
			drop.Card.GroupTransparency, drop.Card.BackgroundTransparency = Cards.Gone, 0
		end
	end
	if Cards.Leaving then
		Cards.Leaving.Card.Visible = false
	end
end)
FluidCloud.Spring = FluidSpring
Cards.Springs = {}
for name, there in pairs(Cards.There) do
	Cards.Springs[name] = Spring.new(there, Motion.MusicCard, function(value)
		Cards.There[name] = math.max(value, 0)
		FluidSpring.OnUpdate(FluidSpring.Value)
	end)
end
-- The alerts that have a card now. The one of the app you are in has none.
function Cards.Arrange()
	if Cards.Leaving then
		return -- that would move the card that fades
	end
	local row = Alerts()
	for name, spring in pairs(Cards.Springs) do
		local there = table.find(row, name) and 1 or 0
		if FluidSpring.Value > 0.004 or panel > 0 then
			spring:SetTarget(there)
		elseif spring.Value ~= there or spring.IsActive then
			spring:SnapTo(there)
		end
	end
end
function Cards.End()
	if Cards.Leaving and panel == 0 then
		Cards.Leaving, Cards.Gone = nil, 0
		FluidSpring:SnapTo(0)
		Cards.Arrange()
	end
end
Cards.Fade = Spring.new(0, Motion.CardGone, function(value)
	Cards.Gone = math.clamp(value, 0, 1)
	FluidSpring.OnUpdate(FluidSpring.Value)
end, Cards.End)
Cards.Dim = Spring.new(0, Motion.AlertFade, function(value)
	Cards.Early = math.clamp(value, 0, 1)
	FluidSpring.OnUpdate(FluidSpring.Value)
end)
function Cards.SetEarly(early)
	local goal = early and 1 or 0
	if Cards.Dim.Target ~= goal then
		Cards.Dim:SetTarget(goal)
	end
end
local function SetCardOpen(open)
	Cards.End()
	cardOpen = open
	if open and FluidSpring.Value < 0.1 then
		Cards.Dim:SnapTo(0) -- it falls out of the pill anew
	end
	Cards.SetEarly(not open)
	Cards.Arrange()
	ShowPill()
end
-- shift, seen: how far the panel is to the side and how much of it is seen, while it changes into quick settings
function FluidCloud.InPanel(p, over, shift, seen)
	Cards.Aside, Cards.Seen = shift or 0, seen or 1
	if (panel > 0) ~= (p > 0) then
		for _, drop in ipairs({ MusicDrop, ClockDrop }) do
			drop.Card.ZIndex = p > 0 and 54 or 46 -- above the panel
			if drop.Mark then
				drop.Mark:Destroy()
				drop.Mark = nil
			end
		end
	end
	local before = panel
	panel, panelOver = p, over or 0
	if Cards.Leaving and p == 0 then
		Cards.End()
	elseif Cards.Leaving and p > before then -- pulled down again
		Cards.Leaving = nil
		Cards.Arrange()
		Cards.Fade:SetTarget(0)
	end
	FluidSpring.OnUpdate(FluidSpring.Value)
end

-- [Video] While an app is open its own alert is not on the pill. name: that app, or nil when none is.
function FluidCloud.SetInApp(name)
	local before = FluidCloud.InApp
	FluidCloud.InApp = (name == "Clock" or name == "Music") and name or nil
	if before == FluidCloud.InApp then
		return
	end
	local row, front = Alerts(), coming or shownAlert
	if before and table.find(row, before) then
		if shownAlert then
			coming = before
		else
			shownAlert, coming = before, nil
		end
	elseif front and not table.find(row, front) then
		coming = row[1]
		if not coming then
			shownAlert = nil
		end
	end
	Cards.Arrange()
	ShowPill()
end
-- Where the pill of this app's alert is, for a window that closes into it: middle, width, height. Nothing if it has none.
function FluidCloud.PillPlace(name)
	if name == "Music" or name == "Clock" and FluidCloud.ClockAlert then
		return Vector2.new(SCREEN_W / 2, CAMERA_Y), PILL_W[name] * DP, PILL_H * DP
	end
end
function FluidCloud.Front() -- the alert that is on the pill, or will be in a moment
	return coming or shownAlert
end
-- What is on the pill of this app's alert, for a window that closes into it
function FluidCloud.Mark(name, parent)
	local mark = New("CanvasGroup", parent, {
		Name = "PillMark", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, PILL_W[name] * DP, 0, PILL_H * DP),
		BackgroundTransparency = 1, GroupTransparency = 1,
	})
	New("UIScale", mark, {})
	local page = PillPages[name]:Clone()
	page.Visible, page.Parent = true, mark
	return mark
end
-- An app is on its way into the pill: another alert that is on it goes into the camera first. nil = no app is.
function FluidCloud.MakeRoom(name)
	if Cards.Landing ~= name then
		Cards.Landing = name
		ShowPill()
	end
end
-- The app's window has just arrived there
function FluidCloud.Land(name, marked) -- marked: what is on the pill could be seen on the window already
	FluidCloud.InApp, coming, Cards.Landing = nil, nil, nil
	if FluidCloud.PillPlace(name) then
		shownAlert = name
		Cards.Marked = marked
		Cards.Ink:SnapTo(0)
		Cards.Ink:SetTarget(1)
		PillSpring:SnapTo(1) -- as wide as the window was
	end
	Cards.Arrange()
	ShowPill()
end
-- Opens the app of an alert out of its card or, when the cards are shut, out of the pill
function FluidCloud.OpenApp(name)
	local place, width, height = FluidCloud.PillPlace(name)
	local drop = name == "Clock" and ClockDrop or MusicDrop
	if drop.Card.Visible then
		local at, box = drop.Card.Position, drop.Card.Size
		width, height = box.X.Scale * SCREEN_W, box.Y.Scale * SCREEN_H
		place = Vector2.new(SCREEN_W / 2, at.Y.Scale * SCREEN_H + height / 2)
	end
	cardOpen = false
	if drop.Card.Visible then
		-- the window takes over from this card, another one fades away
		Cards.Leaving = drop
		if panel == 0 then
			PillSpring:SnapTo(0)
			FluidSpring:SnapTo(FluidSpring.Value)
		end
		Cards.Fade:SnapTo(0)
		Cards.Fade:SetTarget(1)
	end
	ApplicationsManager.OpenApp(name, nil, nil, place, width, height)
end

-- What a tap on an alert's card does, and holding the pill
function Cards.OpenApp(name)
	if panel > 0 then
		ControlCenter.SetOpen(false)
	end
	Chassis2D.UnlockToHomeScreen()
	if name == "Clock" and FluidCloud.ClockAlert then
		FluidCloud.ClockAlert.Open()
	else
		FluidCloud.OpenApp(name)
	end
end

-- Drag a card up to shut them, or catch them while they open or close. That works from the buttons on it too.
-- A tap on a moving card opens it, a tap on an open one opens its app.
for name, drop in pairs({ Music = MusicDrop, Clock = ClockDrop }) do
	local targets = name == "Music" and { drop.Grab, CastBtn, PrevBtn, PlayBtn, NextBtn, HeartBtn }
		or { drop.Grab, ClockDrop.Left, ClockDrop.Main }
	for _, target in ipairs(targets) do
		local wasOpen, inPanel, from = false, false, 0
		Drag(target, {
			Begin = function()
				if Cards.Leaving then
					return false
				end
				inPanel = panel > 0
				if inPanel then
					wasOpen = panel > 0.9
					return ControlCenter.Touch.Shut.Begin() -- the card belongs to the panel, which follows the finger
				end
				wasOpen = FluidSpring.Target == 1 and FluidSpring.Value > 0.9
				from = Harden(FluidSpring:Catch(), 0, 1)
				SetCardOpen(true)
			end,
			Move = function(delta, point, moved)
				if inPanel then
					ControlCenter.Touch.Shut.Move(delta, point, moved)
				else
					FluidSpring:Hold(Soften(from + delta.Y / Motion.MusicCardDrag, 0, 1))
					if moved then
						Cards.SetEarly(FluidSpring.Value < from)
					end
				end
			end,
			End = function(moved)
				if inPanel then
					ControlCenter.Touch.Shut.End(moved)
				else
					local open = not moved or FluidSpring:Aim(moved) > 0.5
					SetCardOpen(open)
					FluidSpring:Release(open and 1 or 0, moved)
				end
				if not moved and wasOpen and target == drop.Grab then
					Cards.OpenApp(name)
				end
			end,
		})
	end
end

-- A finger on the pill: sideways changes the alert, down pulls out the panel of that side, a tap opens the cards
local swiped = false
local since -- when the finger came down, as long as it has not moved
local opened = false -- it has opened the app
EveryFrame(function()
	if since and shownAlert and os.clock() - since >= Motion.PillHold then
		since, opened, swiped, held = nil, true, true, false
		if State:Get("Session.Route") == "Lock" then
			FluidCloud.SetExpanded(true)
		else
			Cards.OpenApp(shownAlert)
		end
	end
end)
for _, target in ipairs({ CompactPill, AlertZone }) do
	local from, travel, way = 0, 0, nil
	local pull -- the panel this finger pulls out
	Drag(target, {
		Begin = function(point)
			pull = ControlCenter.Touch[point.X < Display.AbsolutePosition.X + Display.AbsoluteSize.X / 2 and "Alerts" or "Quick"]
			from, travel, way, swiped, held = PillSpring:Catch(), 0, nil, false, true
			since, opened = os.clock(), false
		end,
		Move = function(delta, point, moved)
			if opened then
				return
			end
			if not way and moved then
				swiped, since = true, nil
				way = math.abs(delta.X) >= math.abs(delta.Y) and "Side" or "Down"
				if way == "Down" then
					held = false
					ShowPill()
					pull.Begin()
				end
			end
			if way == "Down" then
				pull.Move(delta, point, moved)
			elseif way == "Side" then
				travel = delta.X
				local pull = math.min(math.abs(travel) / Motion.PillSwipe, 1)
				PillSpring:Hold(shownAlert and Lerp(from, math.min(from, Motion.PillSqueeze), pull) or Lerp(from, 0.3, pull))
			end
		end,
		End = function(moved)
			held, since = false, nil
			if opened then
				return
			end
			if way == "Down" then
				pull.End(moved)
			elseif way == "Side" and math.abs(travel) >= Motion.PillSwipe / 2 then
				local row = Alerts()
				if not shownAlert then
					shownAlert = row[1] -- a swipe to either side brings the first one back
				else
					local step = travel * Motion.PillNext > 0 and 1 or -1
					if #row > 1 then
						coming = row[((table.find(row, shownAlert) or 1) - 1 + step) % #row + 1] -- after the last one comes the first
					elseif step < 0 then
						shownAlert = nil
					end
				end
			elseif not way and not shownAlert then
				pull.Begin() -- a tap where nothing is counts for the status bar behind it
				pull.End(false)
			end
			ShowPill()
		end,
	})
end

-- The Clock app tells what it is busy with, or nil: { Note, Time = f(), Turn = degrees of the watch's hand as f() or nil for the timer,
-- Running, Toggle = f, Left = f, Lap = the left button is for laps, Open = f }
local function ShowClockTime()
	local alert = FluidCloud.ClockAlert
	if alert then
		local text = alert.Time()
		if PillTime.Text ~= text then
			PillTime.Text, ClockDrop.Time.Text = text, text
		end
		if CompactPill.Visible or ClockDrop.Card.Visible then
			local turn = alert.Turn and alert.Turn() or 0
			ShowPillPicture(alert, turn)
			ClockDrop.ShowPicture(alert, turn)
		end
	end
end
function FluidCloud.SetClockAlert(alert)
	local before = FluidCloud.ClockAlert
	FluidCloud.ClockAlert = alert
	if alert then
		ClockDrop.Note.Text = alert.Note
		ClockDrop.Pause.Visible, ClockDrop.Play.Visible = alert.Running, not alert.Running
		ClockDrop.Lap.Visible, ClockDrop.Exit.Visible = alert.Lap == true, not alert.Lap
		ShowClockTime()
	end
	if (before == nil) == (alert == nil) then
		return
	end
	if FluidCloud.InApp == "Clock" then
		-- its app is open: the pill does not show it now
	elseif alert then
		coming = "Clock" -- a new alert comes to the front
	elseif shownAlert == "Clock" or coming == "Clock" then
		coming = "Music"
	end
	Cards.Arrange()
	PillSpring.OnUpdate(PillSpring.Value)
	ShowPill()
end
EveryFrame(ShowClockTime)
for button, action in pairs({ [ClockDrop.Main] = "Toggle", [ClockDrop.Left] = "Left" }) do
	OnClick(button, function()
		if FluidCloud.ClockAlert then
			FluidCloud.ClockAlert[action]()
		end
	end)
end

function FluidCloud.SetExpanded(expanded)
	SetCardOpen(expanded)
	FluidSpring:SetTarget(expanded and 1 or 0)
end

State:Bind("Session.Route", function(route)
	FluidCloud.Allowed = route == "Home" or route == "Lock" or route == "App"
	if route == "App" then
		FluidCloud.SetInApp(ApplicationsManager.Current)
	elseif route == "Lock" then
		FluidCloud.SetInApp(nil)
	end
	if not FluidCloud.Allowed then
		Cards.End()
		FluidSpring:SnapTo(0)
		cardOpen = false
	end
	ShowPill()
end)

-- One player for the pill, the card and quick settings. Views get told when the song or play state changes.
local MusicViews = {}
function FluidCloud.OnChange(view)
	table.insert(MusicViews, view)
	Keep(function() -- the view of an app goes away with the app
		table.remove(MusicViews, table.find(MusicViews, view))
	end)
	view(FluidCloud.Tracks[FluidCloud.TrackIndex], FluidCloud.IsPlaying)
end
local function MusicChanged()
	for _, view in ipairs(MusicViews) do
		Guard(view, FluidCloud.Tracks[FluidCloud.TrackIndex], FluidCloud.IsPlaying)
	end
end

local function ShowElapsed()
	local track = FluidCloud.Tracks[FluidCloud.TrackIndex]
	local progress = math.clamp(track.Elapsed / track.Duration, 0.02, 1)
	ElapsedLabel.Text = string.format("%02d:%02d", track.Elapsed // 60, track.Elapsed % 60)
	ProgressFill.Size = UDim2.new(progress, 0, 5 / 6, 0)
end

function FluidCloud.TogglePlay()
	FluidCloud.IsPlaying = not FluidCloud.IsPlaying
	MusicChanged()
end

function FluidCloud.Skip(step)
	FluidCloud.TrackIndex = (FluidCloud.TrackIndex - 1 + step) % #FluidCloud.Tracks + 1
	FluidCloud.Tracks[FluidCloud.TrackIndex].Elapsed = 0
	ShowElapsed()
	MusicChanged()
end

FluidCloud.OnChange(function(track, playing)
	TitleLabel.Text = track.Title
	ArtistLabel.Text = track.Artist
	DurationLabel.Text = string.format("%02d:%02d", track.Duration // 60, track.Duration % 60)
	BuildArtwork(FluidCloud.TrackIndex, AlbumArt, 10 * DP)
	BuildArtwork(FluidCloud.TrackIndex, PillCover, 10 * DP)
	ExpandedCard.BackgroundColor3 = track.Card
	PauseIcon.ImageColor3, PlayIcon.ImageColor3 = track.Card, track.Card
	PauseIcon.Visible = playing
	PlayIcon.Visible = not playing
end)

local function ShowLiked()
	HeartPicture.ImageColor3 = FluidCloud.Liked and RGB(250, 60, 75) or WHITE
end
ShowLiked()

OnClick(CompactPill, function()
	if not swiped then
		FluidCloud.SetExpanded(true)
	end
end)
OnClick(DismissZone, function() FluidCloud.SetExpanded(false) end)
OnClick(PlayBtn, FluidCloud.TogglePlay)
OnClick(NextBtn, function() FluidCloud.Skip(1) end)
OnClick(PrevBtn, function() FluidCloud.Skip(-1) end)
OnClick(CastBtn, function() Toast("No other devices nearby") end)
OnClick(HeartBtn, function()
	FluidCloud.Liked = not FluidCloud.Liked
	ShowLiked()
end)

EverySecond(function()
	local track = FluidCloud.Tracks[FluidCloud.TrackIndex]
	if FluidCloud.IsPlaying then
		track.Elapsed = track.Elapsed + 1
		if track.Elapsed >= track.Duration then
			FluidCloud.Skip(1)
		end
	end
	ShowElapsed()
end)

-- The panels send the pill into the camera and shut the cards; the pill comes back as soon as they have faded
EveryFrame(function(dt)
	local shade = ControlCenter.Spring
	if shade.Value > (shade.IsActive and shade.Target == 0 and Motion.PillReturnsAt or 0.002) then
		sinceShade = 0
		if cardOpen and not Cards.Leaving then
			FluidCloud.SetExpanded(false)
		end
		ShowPill()
	elseif sinceShade < Motion.PillReturns then
		sinceShade = sinceShade + dt
		ShowPill()
	end
end)

-- The wave on the pill
local waveFrame = 0
EveryFrame(function(dt)
	if CompactPill.Visible and FluidCloud.IsPlaying then
		waveFrame = (waveFrame + dt * WAVE_FPS) % (WAVE_TO - WAVE_FROM)
		for _, bar in ipairs(WAVE) do
			bar.Part.Size = UDim2.new(6 / 72, 0, WaveHeight(bar, WAVE_FROM + waveFrame) / 72, 0)
		end
	end
end)
FluidCloud.OnChange(function(_, playing)
	if not playing then
		for _, bar in ipairs(WAVE) do
			bar.Part.Size = UDim2.new(6 / 72, 0, 6 / 72, 0)
		end
	end
end)
end

--=====================================================================
-- PAGES THAT FOLLOW THE FINGER SIDEWAYS: home screen and quick settings
--=====================================================================

-- count() = how many pages there are, show(offset) puts them in place (0 = first page).
-- Give .Touch to Drag, for the background and for every button on the pages.
-- .Swiped tells a button that the finger turned the page, so it was not a tap.
local function Pager(count, show)
	local pager = { Page = 1, Swiped = false, Spring = Spring.new(0, Motion.Pages, show) }
	local from, slack = 0, 0 -- slack = finger movement used up before the page started to follow
	pager.Touch = {
		Begin = function()
			pager.Swiped = math.abs(pager.Spring.Value - pager.Spring.Target) > 0.02 -- a page that is still turning is caught
			slack = 0
			from = Harden(pager.Spring:Catch(), 0, count() - 1)
		end,
		Move = function(delta, _, moved)
			if not pager.Swiped and moved ~= false and math.abs(delta.X) > Motion.PageSlop then
				pager.Swiped = true
				slack = delta.X
			end
			if pager.Swiped then
				pager.Spring:Hold(Soften(from - (delta.X - slack) / SCREEN_W, 0, count() - 1))
			end
		end,
		End = function(moved)
			if pager.Swiped then
				local aim = math.clamp(math.round(pager.Spring:Aim(moved)), pager.Page - 2, pager.Page)
				pager.Page = math.clamp(aim, 0, count() - 1) + 1
			end
			pager.Spring:Release(pager.Page - 1, moved)
		end,
	}
	function pager.Go(page)
		pager.Page = page
		pager.Spring:SetTarget(page - 1)
	end
	return pager
end

--=====================================================================
-- HOME SCREEN: two swipeable pages of apps and a dock
--=====================================================================

local AppIcons = {} -- app name -> its icon, so windows can grow out of it and shrink back
do
	local Home = Chassis2D.HomeScreen
	StatusBar(Home, 25)

	-- Everything that shrinks together while an app is open
	local Content = New("CanvasGroup", Home, {
		Name = "HomeContent", Size = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, ZIndex = 15,
	})
	Chassis2D.HomeScale = New("UIScale", Content, {})
	Chassis2D.HomeContent = Content
	local Desktop = New("Frame", Content, {
		Name = "DesktopContainer", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 15,
	})

	local PAGES = {
		{
			"Phone Manager", "App Market", "My Files", "Documents",
			"Videos", "Game Assistant", "Photos", "Weather",
		},
		{ "Settings", "Clock", "Calculator", "Compass", "Theme Store", "TikTok", "Roblox" },
	}
	local DOCK = { "Phone", "Messages", "Chrome", "Camera" }
	local COLUMNS = { 53.7, 130.7, 207.8, 284.7 }
	local FIRST_ROW, ROW_STEP = 72.4, 84.8 -- the grid has 6 rows; page 1 uses the last two, under the clock
	-- ColorOS squeezes the letters of names that are too long; here they get a slightly smaller size
	local LABEL_SIZES = { ["Game Assistant"] = 11, ["Phone Manager"] = 11 }

	-- Coming in after unlocking. Each piece of the home screen has a spring: 1 = far outside, 0 = in its place.
	local pages, pieces, offsetNow = {}, {}, 0
	local hidden = { Unlock = 0, App = 0 } -- how far each reason has faded the home screen
	function Chassis2D.FadeHome(why, amount)
		hidden[why] = amount
		Content.GroupTransparency = 1 - (1 - hidden.Unlock) * (1 - hidden.App)
	end
	local lead -- the middle of the home screen, which is first
	local function ShowPages() -- the other pages would reach into this one while everything is so big
		for index, page in ipairs(pages) do
			page.Visible = lead.Value == 0 or math.abs(offsetNow - (index - 1)) < 0.999
		end
	end
	lead = Spring.new(0, Motion.HomeIn, function(out)
		Chassis2D.FadeHome("Unlock", 1 - math.clamp((0.9 - out) / 0.65, 0, 1))
		ShowPages()
	end)
	-- x, y: where the piece's Position point is on the screen. width, height: size of its parent. farX, farY: its middle.
	local function AddPiece(part, x, y, width, height, farX, farY)
		local middleX, middleY = SCREEN_W / 2, SCREEN_H / 2
		local rest, scale = part.Position, New("UIScale", part, { Name = "ComingIn" })
		pieces[#pieces + 1] = {
			Lag = math.min(Vector2.new(farX - middleX, farY - middleY).Magnitude / 1500, Motion.HomeInLag),
			Spring = Spring.new(0, Motion.HomeIn, function(out)
				local more = out * (Motion.HomeInSize - 1)
				scale.Scale = 1 + more
				part.Position = UDim2.new(rest.X.Scale + (x - middleX) * more / width, rest.X.Offset,
					rest.Y.Scale + (y - middleY) * more / height, rest.Y.Offset)
			end),
		}
	end
	local since -- seconds since unlocking, while some pieces still wait for their turn
	EveryFrame(function(dt)
		if not since then
			return
		end
		since = since + dt * Motion.Speed
		local waiting = false
		for _, piece in ipairs(pieces) do
			local late = since - Motion.HomeInWait - piece.Lag
			if piece.Waits and late >= 0 then
				piece.Waits = false
				piece.Spring:SetTarget(0)
				piece.Spring:Step(late / Motion.Speed) -- the same at any FPS
			end
			waiting = waiting or piece.Waits
		end
		if not waiting then
			since = nil
		end
	end)
	State:Bind("Session.Route", function(route, before)
		if route == "Lock" then
			since = nil
			for _, piece in ipairs(pieces) do
				piece.Spring:SetTarget(1)
			end
		elseif before == "Lock" then
			since = route == "Home" and 0 or nil
			for _, piece in ipairs(pieces) do
				piece.Waits = true
				if not since then
					piece.Spring:SnapTo(0) -- an app covers the home screen
				end
			end
		end
	end)

	local dots = {}
	local pager = Pager(function() return #PAGES end, function(offset)
		offsetNow = offset
		Desktop.Position = UDim2.new(-offset, 0, 0, 0)
		ShowPages()
		if Chassis2D.PageMoved then
			Chassis2D.PageMoved()
		end
		for index, dot in ipairs(dots) do
			local near = math.clamp(1 - math.abs(offset - (index - 1)), 0, 1)
			dot.BackgroundTransparency = Lerp(0.7, 0, near)
		end
	end)
	local PageArea = New("TextButton", Home, {
		Name = "PageSwipeArea", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 12,
	})
	Drag(PageArea, pager.Touch)
	Chassis2D.OnDoubleTap(PageArea, "Double-tap to lock", function()
		if State:Get("Session.Route") == "Home" and not pager.Swiped then
			Chassis2D.SetScreenAwake(false)
		end
	end)

	local slots = {} -- app name -> where its icon belongs, on which page (none = dock), and what a tap does
	-- top: where the parent starts on the screen. The slot takes the touches and never moves; what you see is its Face.
	local function AddApp(parent, name, x, y, page, top)
		local side = page and 72 or math.round(ICON_SIZE)
		x, y = math.round(x), math.round(y)
		local slot = New("TextButton", parent, {
			Name = "AppSlot_" .. name, Size = UDim2.new(0, side, 0, side),
			AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0, x, 0, y), BackgroundTransparency = 1, Text = "",
		})
		local face = New("Frame", slot, { Name = "Face", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 })
		local icon = AssetEngine.CreateIcon(name, ICON_SIZE, face)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0.5, 0, 0, ICON_SIZE / 2)
		AppIcons[name] = icon
		if page then
			New("TextLabel", face, {
				Name = "AppLabel", Size = UDim2.new(1, 6, 0, 16), Position = UDim2.new(0, -3, 0, 52.9),
				BackgroundTransparency = 1, Text = name, TextColor3 = WHITE, TextStrokeColor3 = RGB(0, 0, 0),
				TextStrokeTransparency = 0.82, TextSize = LABEL_SIZES[name] or 13, TextTruncate = Enum.TextTruncate.AtEnd, Weight = "Medium",
			})
		end
		y = y + top
		AddPiece(face, x - side / 2, y, side, side, x, y + ICON_SIZE / 2)
		local function Open()
			if State:Get("Session.Route") == "Home" then
				ApplicationsManager.OpenApp(name)
			end
		end
		slots[name] = { Page = page, X = x, Y = y, Side = side, Press = Pressable(slot, icon), Open = Open }
		Drag(slot, pager.Touch)
		OnClick(slot, function()
			if not pager.Swiped then
				Open()
			end
		end)
	end
	local function PageLeft(slot) -- how far the slot's page is from its place
		return slot.Page and (slot.Page - 1 - offsetNow) * SCREEN_W or 0
	end
	-- Where the middle of an app's icon belongs right now, also while the icon itself is flying about
	function Chassis2D.IconPlace(name)
		local slot = slots[name]
		return slot and Vector2.new(slot.X + PageLeft(slot), slot.Y + math.round(ICON_SIZE / 2))
	end
	-- For a finger on something that flies over the home screen: it counts for the icon or the page behind it.
	-- Begin takes a point in phone pixels.
	local touched
	Chassis2D.HomeTouch = {
		Begin = function(point)
			pager.Touch.Begin()
			touched = nil
			for _, slot in pairs(slots) do
				if not pager.Swiped and math.abs(point.X - slot.X - PageLeft(slot)) <= slot.Side / 2 and point.Y >= slot.Y and point.Y <= slot.Y + slot.Side then
					touched = slot
					slot.Press:SetTarget(Motion.PressedSize)
				end
			end
		end,
		Move = pager.Touch.Move,
		Turning = function() return pager.Swiped end,
		End = function(moved, tapped)
			local slot = touched
			touched = nil
			pager.Touch.End(moved)
			if slot then
				slot.Press:SetTarget(1)
				if tapped then
					slot.Open()
				end
			end
		end,
	}

	for index, apps in ipairs(PAGES) do
		local frame = New("Frame", Desktop, {
			Name = "Page" .. index, Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(index - 1, 0, 0, 0),
			BackgroundTransparency = 1,
		})
		pages[index] = frame
		for slot, app in ipairs(apps) do
			local row = math.floor((slot - 1) / 4) + (index == 1 and 4 or 0)
			AddApp(frame, app, COLUMNS[(slot - 1) % 4 + 1], FIRST_ROW + row * ROW_STEP, index, 0)
		end
	end

	-- The clock widget: date, four tall digits and two dots
	local DateLabel = New("TextLabel", Desktop.Page1, {
		Name = "CenteredDate", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, 89.7),
		BackgroundTransparency = 1, Text = "", TextColor3 = WHITE, TextTransparency = 0.4, TextSize = 19, Weight = "Medium",
	})
	local ClockWidget = New("Frame", Desktop.Page1, {
		Name = "CenteredClock", Size = UDim2.new(1, 0, 0, 170.5), Position = UDim2.new(0, 0, 0, 121.2),
		BackgroundTransparency = 1,
	})
	local homeDigits = {}
	for index, x in ipairs({ 43.4, 100.5, 176, 233.1 }) do
		homeDigits[index] = ClockDigit(ClockWidget, "home", "Digit" .. index, x, 0, index % 2 == 1)
	end
	for index, y in ipairs({ 47, 123.8 }) do
		Round(New("Frame", ClockWidget, {
			Name = "Colon" .. index, Size = UDim2.new(0, 11.3, 0, 11.3), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 169, 0, y), BackgroundColor3 = WHITE, BackgroundTransparency = index == 1 and 0.53 or 0.18,
		}))
	end
	EverySecond(function()
		local digits = os.date("%H%M")
		for index, Show in ipairs(homeDigits) do
			Show(string.sub(digits, index, index))
		end
		DateLabel.Text = os.date("%d %b %a")
	end)

	local DotRow = New("Frame", Content, {
		Name = "PageIndicatorDots", Size = UDim2.new(0, #PAGES * 11.3 - 6, 0, 5.3), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -130), BackgroundTransparency = 1, ZIndex = 15,
	})
	for index = 1, #PAGES do
		dots[index] = New("Frame", DotRow, {
			Name = "Dot" .. index, Size = UDim2.new(0, 5.3, 0, 5.3), Position = UDim2.new(0, (index - 1) * 11.3, 0, 0),
			BackgroundColor3 = WHITE,
		})
		Round(dots[index])
	end
	AddPiece(DateLabel, 0, DateLabel.Position.Y.Offset, SCREEN_W, SCREEN_H, SCREEN_W / 2, DateLabel.Position.Y.Offset)
	AddPiece(ClockWidget, 0, ClockWidget.Position.Y.Offset, SCREEN_W, SCREEN_H, SCREEN_W / 2, ClockWidget.Position.Y.Offset + 85)
	AddPiece(DotRow, SCREEN_W / 2, SCREEN_H - 130, SCREEN_W, SCREEN_H, SCREEN_W / 2, SCREEN_H - 130)
	pieces[#pieces + 1] = { Lag = 0, Spring = lead }
	pager.Spring:SnapTo(0)
	function Chassis2D.FirstPage()
		pager.Go(1)
	end

	local Dock = New("Frame", Content, {
		Name = "DockContainer", Size = UDim2.new(1, 0, 0, ICON_SIZE), Position = UDim2.new(0, 0, 1, -85.8),
		BackgroundTransparency = 1, ZIndex = 20,
	})
	for index, name in ipairs(DOCK) do
		AddApp(Dock, name, COLUMNS[index], 0, nil, SCREEN_H + Dock.Position.Y.Offset)
	end

	Round(New("Frame", Home, {
		Name = "NavigationPill", Size = UDim2.new(0, 111.9, 0, 3.5), AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -7.2), BackgroundColor3 = WHITE, BackgroundTransparency = 0.33, ZIndex = 25,
	}))
end

--=====================================================================
-- BLUR ENGINE + GLASS (ColorOS 17 "Liquid Acrylic" backdrop blur)
--
-- Roblox UI has no backdrop-blur API, so this builds one:
--  1. The wallpaper PNG is decoded in pure Luau (no EditableImage needed),
--     cropped to the screen aspect and reduced to a small texel grid.
--  2. Six Gaussian blur strengths are computed from it (3-pass box blur),
--     and saved as small PNGs in
--     ColorOS17/Cache/Blur (so this only runs once per wallpaper).
--  3. Quick settings cross-fades those levels with the finger and adds
--     progressive (edge) blur.
--=====================================================================

local BlurEngine, Glass = (function()
local BlurEngine = {}
BlurEngine.Version = 4
BlurEngine.Sigmas = { 4, 9, 15, 22, 30, 60 } -- blur sigma in screen px; level 6 is only used for progressive edges
BlurEngine.BaseLevels = 5
BlurEngine.TexW = 128
BlurEngine.CacheDir = "ColorOS17/Cache/Blur"
BlurEngine.GlassSaturation = 1.45
BlurEngine.BackdropSaturation = 1.15
BlurEngine.Candidates = {
	"ColorOS17/Assets/wallpaper_canyon_clean.png",
	"ColorOS17/Assets/wallpaper_canyon.png",
	"ColorOS17/Assets/Wallpapers/coloros17_default.png",
}
BlurEngine.Ready = false
BlurEngine.Failed = false
BlurEngine.Running = false
BlurEngine.Images = {}
BlurEngine.Listeners = {}

local PNG_SIG = "\137PNG\r\n\26\n"
local Pacer = { t0 = os.clock() }

-- Keeps the heavy one-time work from hitching frames (yields every ~6 ms)
local function Pace()
	local most = 0.006
	if Pacer.Quiet == coroutine.running() then
		most = MovingSprings[1] and Motion.PixelWorkMoving or Motion.PixelWork
	end
	if os.clock() - Pacer.t0 > most then
		task.wait()
		Pacer.t0 = os.clock()
	end
end

--=====================================================================
-- PNG ENCODE (stored deflate, no compression needed for tiny images)
--=====================================================================

local CRC_TABLE = {}
for i = 0, 255 do
	local c = i
	for _ = 1, 8 do
		if bit32.band(c, 1) == 1 then
			c = bit32.bxor(bit32.rshift(c, 1), 0xEDB88320)
		else
			c = bit32.rshift(c, 1)
		end
	end
	CRC_TABLE[i] = c
end

local function Crc32(str)
	local c = 0xFFFFFFFF
	for i = 1, #str do
		c = bit32.bxor(CRC_TABLE[bit32.band(bit32.bxor(c, string.byte(str, i)), 0xFF)], bit32.rshift(c, 8))
	end
	return bit32.bxor(c, 0xFFFFFFFF)
end

local function Adler32(str)
	local a, b = 1, 0
	for i = 1, #str do
		a = (a + string.byte(str, i)) % 65521
		b = (b + a) % 65521
	end
	return b * 65536 + a
end

local function U32BE(n)
	return string.char(
		bit32.band(bit32.rshift(n, 24), 255),
		bit32.band(bit32.rshift(n, 16), 255),
		bit32.band(bit32.rshift(n, 8), 255),
		bit32.band(n, 255)
	)
end

local function PngChunk(kind, data)
	return U32BE(#data) .. kind .. data .. U32BE(Crc32(kind .. data))
end

local function ZlibStore(raw)
	local out = { "\120\1" }
	local pos, n = 1, #raw
	while pos <= n do
		local len = math.min(65535, n - pos + 1)
		local final = (pos + len > n) and 1 or 0
		local nlen = bit32.bxor(len, 0xFFFF)
		out[#out + 1] = string.char(final, bit32.band(len, 255), bit32.rshift(len, 8), bit32.band(nlen, 255), bit32.rshift(nlen, 8))
		out[#out + 1] = string.sub(raw, pos, pos + len - 1)
		pos = pos + len
	end
	out[#out + 1] = U32BE(Adler32(raw))
	return table.concat(out)
end

local function EncodePng(R, G, B, w, h)
	local rows = table.create(h)
	local t = table.create(w * 4, 0)
	for y = 0, h - 1 do
		local o = y * w
		for x = 1, w do
			local i = o + x
			local j = (x - 1) * 4
			-- tiny dither so the smooth gradients do not band when upscaled
			t[j + 1] = math.clamp(math.floor(R[i] + 0.5 + (math.random() - 0.5)), 0, 255)
			t[j + 2] = math.clamp(math.floor(G[i] + 0.5 + (math.random() - 0.5)), 0, 255)
			t[j + 3] = math.clamp(math.floor(B[i] + 0.5 + (math.random() - 0.5)), 0, 255)
			t[j + 4] = 255
		end
		rows[y + 1] = "\0" .. string.char(table.unpack(t, 1, w * 4))
	end
	local raw = table.concat(rows)
	local ihdr = U32BE(w) .. U32BE(h) .. string.char(8, 6, 0, 0, 0)
	return PNG_SIG .. PngChunk("IHDR", ihdr) .. PngChunk("IDAT", ZlibStore(raw)) .. PngChunk("IEND", "")
end

-- Writes pixels (a buffer with 4 bytes each) to a PNG file, a bit in every frame so the game does not stutter
function BlurEngine.SavePng(path, pixels, width, height)
	Pacer.t0 = os.clock()
	local line = width * 3 + 1
	local length = line * height
	local blocks = math.ceil(length / 65535)
	local out = buffer.create(4 + 2 + blocks * 5 + length + 4)
	buffer.writestring(out, 0, "IDAT\120\1")
	local at, left = 6, 0 -- left: bytes that still fit in this block
	local todo, a, b = length, 1, 0
	local function Block()
		left = math.min(todo, 65535)
		todo = todo - left
		buffer.writeu8(out, at, todo == 0 and 1 or 0)
		buffer.writeu16(out, at + 1, left)
		buffer.writeu16(out, at + 3, 65535 - left)
		at = at + 5
	end
	for y = 0, height - 1 do
		local from = y * width * 4
		for x = 0, line - 1 do
			if left == 0 then
				Block()
			end
			local value = 0 -- every line starts with a 0
			if x > 0 then
				local part = x - 1
				value = buffer.readu8(pixels, from + part // 3 * 4 + part % 3)
			end
			buffer.writeu8(out, at, value)
			at, left = at + 1, left - 1
			a = a + value
			b = b + a
		end
		a, b = a % 65521, b % 65521
		Pace()
	end
	buffer.writestring(out, at, U32BE(b * 65536 + a))
	local c = 0xFFFFFFFF
	for index = 0, buffer.len(out) - 1 do
		c = bit32.bxor(CRC_TABLE[bit32.band(bit32.bxor(c, buffer.readu8(out, index)), 0xFF)], bit32.rshift(c, 8))
		if index % 8192 == 0 then
			Pace()
		end
	end
	writefile(path, PNG_SIG .. PngChunk("IHDR", U32BE(width) .. U32BE(height) .. string.char(8, 2, 0, 0, 0))
		.. U32BE(buffer.len(out) - 4) .. buffer.tostring(out) .. U32BE(bit32.bxor(c, 0xFFFFFFFF)) .. PngChunk("IEND", ""))
end

--=====================================================================
-- PNG DECODE (inflate + unfilter, streaming straight into a texel grid)
--=====================================================================

local LENBASE = { 3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258 }
local LENEXT = { 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0 }
local DISTBASE = { 1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577 }
local DISTEXT = { 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13 }
local CLORDER = { 16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15 }

-- lengths: 0-based table of code lengths. Returns a lookup table indexed by the next
-- `maxLen` bits (LSB first), entries are len * 65536 + symbol (0 = invalid).
local function BuildTable(lengths, n)
	local count = {}
	for i = 0, 15 do
		count[i] = 0
	end
	local maxLen = 0
	for s = 0, n - 1 do
		local l = lengths[s]
		count[l] += 1
		if l > maxLen then
			maxLen = l
		end
	end
	count[0] = 0
	if maxLen == 0 then
		return {}, 0
	end
	local nextCode = {}
	local code = 0
	for l = 1, 15 do
		code = (code + count[l - 1]) * 2
		nextCode[l] = code
	end
	local size = bit32.lshift(1, maxLen)
	local tbl = table.create(size, 0)
	for s = 0, n - 1 do
		local l = lengths[s]
		if l > 0 then
			local c = nextCode[l]
			nextCode[l] = c + 1
			local r = 0
			for _ = 1, l do
				r = bit32.bor(bit32.lshift(r, 1), bit32.band(c, 1))
				c = bit32.rshift(c, 1)
			end
			local step = bit32.lshift(1, l)
			local entry = l * 65536 + s
			for k = r, size - 1, step do
				tbl[k + 1] = entry
			end
		end
	end
	return tbl, maxLen
end

local FixedTables = nil
local function GetFixedTables()
	if FixedTables then
		return FixedTables
	end
	local ll = {}
	for s = 0, 143 do ll[s] = 8 end
	for s = 144, 255 do ll[s] = 9 end
	for s = 256, 279 do ll[s] = 7 end
	for s = 280, 287 do ll[s] = 8 end
	local dl = {}
	for s = 0, 29 do dl[s] = 5 end
	local lt, lm = BuildTable(ll, 288)
	local dt, dm = BuildTable(dl, 30)
	FixedTables = { lt, lm, dt, dm }
	return FixedTables
end

-- data: zlib stream as a string, startPos: 1-based index of the first deflate byte (3 skips the zlib header)
local function Inflate(data, startPos, outSize)
	local out = buffer.create(outSize)
	local op = 0
	local bitbuf, bitcnt = 0, 0
	local ip = startPos
	local symCount = 0

	local function fill(n)
		while bitcnt < n do
			bitbuf = bitbuf + bit32.lshift(string.byte(data, ip) or 0, bitcnt)
			ip += 1
			bitcnt += 8
		end
	end

	local function getBits(n)
		if n == 0 then
			return 0
		end
		fill(n)
		local v = bit32.band(bitbuf, bit32.lshift(1, n) - 1)
		bitbuf = bit32.rshift(bitbuf, n)
		bitcnt -= n
		return v
	end

	local function codes(ltbl, lmax, dtbl, dmax)
		local lmask = bit32.lshift(1, lmax) - 1
		local dmask = bit32.lshift(1, dmax) - 1
		while true do
			fill(15)
			local e = ltbl[bit32.band(bitbuf, lmask) + 1]
			if not e or e == 0 then
				error("bad literal/length code")
			end
			local l = bit32.rshift(e, 16)
			local sym = bit32.band(e, 0xFFFF)
			bitbuf = bit32.rshift(bitbuf, l)
			bitcnt -= l
			if sym < 256 then
				buffer.writeu8(out, op, sym)
				op += 1
			elseif sym == 256 then
				return
			else
				sym -= 256
				local length = LENBASE[sym] + getBits(LENEXT[sym])
				fill(15)
				local de = dtbl[bit32.band(bitbuf, dmask) + 1]
				if not de or de == 0 then
					error("bad distance code")
				end
				local dl = bit32.rshift(de, 16)
				local ds = bit32.band(de, 0xFFFF)
				bitbuf = bit32.rshift(bitbuf, dl)
				bitcnt -= dl
				local dist = DISTBASE[ds + 1] + getBits(DISTEXT[ds + 1])
				local from = op - dist
				for i = 0, length - 1 do
					buffer.writeu8(out, op + i, buffer.readu8(out, from + i))
				end
				op += length
			end
			symCount += 1
			if symCount % 4096 == 0 then
				Pace()
			end
		end
	end

	local final
	repeat
		final = getBits(1)
		local btype = getBits(2)
		if btype == 0 then
			local drop = bitcnt % 8
			bitbuf = bit32.rshift(bitbuf, drop)
			bitcnt -= drop
			ip -= bitcnt // 8 -- give back whole bytes that were prefetched
			bitbuf, bitcnt = 0, 0
			local len = string.byte(data, ip) + string.byte(data, ip + 1) * 256
			ip += 4
			buffer.writestring(out, op, string.sub(data, ip, ip + len - 1))
			op += len
			ip += len
		elseif btype == 1 then
			local ft = GetFixedTables()
			codes(ft[1], ft[2], ft[3], ft[4])
		elseif btype == 2 then
			local hlit = getBits(5) + 257
			local hdist = getBits(5) + 1
			local hclen = getBits(4) + 4
			local cl = {}
			for i = 0, 18 do
				cl[i] = 0
			end
			for i = 1, hclen do
				cl[CLORDER[i]] = getBits(3)
			end
			local ctbl, cmax = BuildTable(cl, 19)
			if cmax == 0 then
				error("bad code-length table")
			end
			local cmask = bit32.lshift(1, cmax) - 1
			local lens = {}
			local n = 0
			local total = hlit + hdist
			while n < total do
				fill(15)
				local e = ctbl[bit32.band(bitbuf, cmask) + 1]
				if not e or e == 0 then
					error("bad code-length code")
				end
				local l = bit32.rshift(e, 16)
				local sym = bit32.band(e, 0xFFFF)
				bitbuf = bit32.rshift(bitbuf, l)
				bitcnt -= l
				if sym < 16 then
					lens[n] = sym
					n += 1
				elseif sym == 16 then
					local prev = lens[n - 1]
					local rep = 3 + getBits(2)
					for _ = 1, rep do
						lens[n] = prev
						n += 1
					end
				elseif sym == 17 then
					local rep = 3 + getBits(3)
					for _ = 1, rep do
						lens[n] = 0
						n += 1
					end
				else
					local rep = 11 + getBits(7)
					for _ = 1, rep do
						lens[n] = 0
						n += 1
					end
				end
			end
			local ll, dl = {}, {}
			for s = 0, hlit - 1 do
				ll[s] = lens[s]
			end
			for s = 0, hdist - 1 do
				dl[s] = lens[hlit + s]
			end
			local lt, lm = BuildTable(ll, hlit)
			local dt, dm = BuildTable(dl, hdist)
			codes(lt, lm, dt, dm)
		else
			error("bad deflate block")
		end
	until final == 1

	return out
end

local function Be32(s, p)
	local a, b, c, d = string.byte(s, p, p + 3)
	return ((a * 256 + b) * 256 + c) * 256 + d
end

-- Decodes the PNG and returns R, G, B arrays (1-based, 0..255) and A (0..1) of a tw x th grid,
-- cropped to dispAspect exactly like ScaleType.Crop would.
local function DecodeToTexels(bytes, tw, th, dispAspect)
	if string.sub(bytes, 1, 8) ~= PNG_SIG then
		error("wallpaper is not a PNG (re-export it as PNG)")
	end
	local pos = 9
	local w, h, depth, ctype, interlace
	local idat, plte = {}, nil
	local total = #bytes
	while pos + 8 <= total do
		local len = Be32(bytes, pos)
		local kind = string.sub(bytes, pos + 4, pos + 7)
		local ds = pos + 8
		if kind == "IHDR" then
			w = Be32(bytes, ds)
			h = Be32(bytes, ds + 4)
			depth = string.byte(bytes, ds + 8)
			ctype = string.byte(bytes, ds + 9)
			interlace = string.byte(bytes, ds + 12)
		elseif kind == "PLTE" then
			plte = string.sub(bytes, ds, ds + len - 1)
		elseif kind == "IDAT" then
			idat[#idat + 1] = string.sub(bytes, ds, ds + len - 1)
		elseif kind == "IEND" then
			break
		end
		pos = ds + len + 4
	end
	if not w or not h then
		error("PNG header missing")
	end
	if interlace ~= 0 then
		error("interlaced PNG is not supported (re-export without interlacing)")
	end
	if depth ~= 8 and depth ~= 16 then
		error("unsupported PNG bit depth " .. tostring(depth))
	end
	local channelsByType = { [0] = 1, [2] = 3, [3] = 1, [4] = 2, [6] = 4 }
	local channels = channelsByType[ctype]
	if not channels then
		error("unsupported PNG color type " .. tostring(ctype))
	end
	if ctype == 3 and (depth ~= 8 or not plte) then
		error("unsupported palette PNG")
	end

	local bps = depth // 8
	local bpp = channels * bps
	local stride = w * bpp
	local raw = Inflate(table.concat(idat), 3, h * (stride + 1))

	-- crop window (center crop to the screen aspect)
	local x0, vw, y0, vh = 0, w, 0, h
	if w / h > dispAspect then
		vw = h * dispAspect
		x0 = (w - vw) / 2
	else
		vh = w / dispAspect
		y0 = (h - vh) / 2
	end

	local sx = math.max(1, w // (tw * 3))
	local xs, xb = {}, {}
	for x = 0, w - 1, sx do
		local u = (x + 0.5 - x0) / vw
		if u >= 0 and u < 1 then
			xs[#xs + 1] = x
			xb[#xb + 1] = math.floor(u * tw)
		end
	end

	local cells = tw * th
	local sumR, sumG, sumB, sumA, cnt = table.create(cells, 0), table.create(cells, 0), table.create(cells, 0), table.create(cells, 0), table.create(cells, 0)
	local alphaAt = ctype == 6 and 3 * bps or ctype == 4 and bps or nil

	local rd, wr = buffer.readu8, buffer.writeu8
	local prev = buffer.create(stride)
	local cur = buffer.create(stride)

	for y = 0, h - 1 do
		local rowBase = y * (stride + 1)
		local f = rd(raw, rowBase)
		local sb = rowBase + 1
		if f == 0 then
			buffer.copy(cur, 0, raw, sb, stride)
		elseif f == 1 then
			for i = 0, bpp - 1 do
				wr(cur, i, rd(raw, sb + i))
			end
			for i = bpp, stride - 1 do
				wr(cur, i, (rd(raw, sb + i) + rd(cur, i - bpp)) % 256)
			end
		elseif f == 2 then
			for i = 0, stride - 1 do
				wr(cur, i, (rd(raw, sb + i) + rd(prev, i)) % 256)
			end
		elseif f == 3 then
			for i = 0, bpp - 1 do
				wr(cur, i, (rd(raw, sb + i) + rd(prev, i) // 2) % 256)
			end
			for i = bpp, stride - 1 do
				wr(cur, i, (rd(raw, sb + i) + (rd(cur, i - bpp) + rd(prev, i)) // 2) % 256)
			end
		elseif f == 4 then
			for i = 0, stride - 1 do
				local a, c = 0, 0
				if i >= bpp then
					a = rd(cur, i - bpp)
					c = rd(prev, i - bpp)
				end
				local b = rd(prev, i)
				local p = a + b - c
				local pa, pb, pc = math.abs(p - a), math.abs(p - b), math.abs(p - c)
				local pr
				if pa <= pb and pa <= pc then
					pr = a
				elseif pb <= pc then
					pr = b
				else
					pr = c
				end
				wr(cur, i, (rd(raw, sb + i) + pr) % 256)
			end
		else
			error("bad PNG filter type " .. tostring(f))
		end

		local v = (y + 0.5 - y0) / vh
		if v >= 0 and v < 1 then
			local rowOff = math.floor(v * th) * tw
			for k = 1, #xs do
				local o = xs[k] * bpp
				local r, g, b
				if ctype == 2 or ctype == 6 then
					r = rd(cur, o)
					g = rd(cur, o + bps)
					b = rd(cur, o + 2 * bps)
				elseif ctype == 3 then
					local idx = rd(cur, o) * 3
					r, g, b = string.byte(plte, idx + 1, idx + 3)
					r, g, b = r or 0, g or 0, b or 0
				else
					r = rd(cur, o)
					g = r
					b = r
				end
				local bi = rowOff + xb[k] + 1
				local a = alphaAt and rd(cur, o + alphaAt) / 255 or 1
				sumR[bi] += r * a -- clear pixels must not make the others darker
				sumG[bi] += g * a
				sumB[bi] += b * a
				sumA[bi] += a
				cnt[bi] += 1
			end
		end

		prev, cur = cur, prev
		if y % 8 == 0 then
			Pace()
		end
	end

	local R, G, B, A = table.create(cells, 0), table.create(cells, 0), table.create(cells, 0), table.create(cells, 0)
	for i = 1, cells do
		local a = sumA[i]
		if a > 0 then
			R[i], G[i], B[i], A[i] = sumR[i] / a, sumG[i] / a, sumB[i] / a, a / cnt[i]
		elseif cnt[i] == 0 and i > 1 then
			R[i], G[i], B[i], A[i] = R[i - 1], G[i - 1], B[i - 1], A[i - 1]
		end
	end
	return R, G, B, A
end

-- Used when there is no wallpaper PNG: recreates the built-in gradient + orbs wallpaper
local function ProceduralTexels(tw, th)
	local stops = {
		{ 0.00, 28, 22, 48 },
		{ 0.35, 56, 34, 76 },
		{ 0.65, 215, 105, 95 },
		{ 0.85, 245, 155, 115 },
		{ 1.00, 250, 185, 140 },
	}
	local rot = math.rad(65)
	local ca, sa = math.cos(rot), math.sin(rot)
	local ext = math.abs(tw * ca) + math.abs(th * sa)
	local cells = tw * th
	local R, G, B = table.create(cells, 0), table.create(cells, 0), table.create(cells, 0)

	local function orb(r, g, b, px, py, cx, cy, rx, ry, a, cr, cg, cb)
		local dx, dy = (px - cx) / rx, (py - cy) / ry
		local d = math.sqrt(dx * dx + dy * dy)
		if d >= 1 then
			return r, g, b
		end
		local k = a * (1 - d) * (1 - d)
		return r + (cr - r) * k, g + (cg - g) * k, b + (cb - b) * k
	end

	for y = 0, th - 1 do
		for x = 0, tw - 1 do
			local t = math.clamp(((x + 0.5 - tw / 2) * ca + (y + 0.5 - th / 2) * sa) / ext + 0.5, 0, 1)
			local r, g, b = stops[1][2], stops[1][3], stops[1][4]
			for s = 1, #stops - 1 do
				local a, c = stops[s], stops[s + 1]
				if t >= a[1] and t <= c[1] then
					local k = (t - a[1]) / (c[1] - a[1])
					r, g, b = a[2] + (c[2] - a[2]) * k, a[3] + (c[3] - a[3]) * k, a[4] + (c[4] - a[4]) * k
				end
			end
			local u, v = (x + 0.5) / tw, (y + 0.5) / th
			r, g, b = orb(r, g, b, u, v, 0.5, 0.15, 0.7, 0.35, 0.5, 75, 45, 130)
			r, g, b = orb(r, g, b, u, v, 0.5, 0.90, 0.9, 0.45, 0.6, 255, 140, 80)
			local i = y * tw + x + 1
			R[i], G[i], B[i] = r, g, b
		end
	end
	return R, G, B
end

--=====================================================================
-- GAUSSIAN-ISH BLUR (3 box passes, edge clamped)
--=====================================================================

local function BoxH(src, dst, w, h, r)
	local inv = 1 / (2 * r + 1)
	for y = 0, h - 1 do
		local row = y * w
		local sum = src[row + 1] * (r + 1)
		for k = 1, r do
			sum += src[row + math.min(k, w - 1) + 1]
		end
		for x = 0, w - 1 do
			dst[row + x + 1] = sum * inv
			sum += src[row + math.min(x + r + 1, w - 1) + 1] - src[row + math.max(x - r, 0) + 1]
		end
	end
end

local function BoxV(src, dst, w, h, r)
	local inv = 1 / (2 * r + 1)
	for x = 0, w - 1 do
		local sum = src[x + 1] * (r + 1)
		for k = 1, r do
			sum += src[math.min(k, h - 1) * w + x + 1]
		end
		for y = 0, h - 1 do
			dst[y * w + x + 1] = sum * inv
			sum += src[math.min(y + r + 1, h - 1) * w + x + 1] - src[math.max(y - r, 0) * w + x + 1]
		end
	end
end

local function Soften(src, w, h, r, times)
	local a = table.clone(src)
	local b = table.create(#src, 0)
	for _ = 1, times do
		BoxH(a, b, w, h, r)
		Pace()
		BoxV(b, a, w, h, r)
		Pace()
	end
	return a
end

local function GaussBlur(src, w, h, sigma)
	local ideal = math.sqrt(12 * sigma * sigma / 3 + 1)
	return Soften(src, w, h, math.max(1, math.floor((ideal - 1) / 2 + 0.5)), 3)
end

local function Listen(ok)
	for _, fn in ipairs(BlurEngine.Listeners) do
		pcall(fn, ok)
	end
	table.clear(BlurEngine.Listeners)
end

--=====================================================================
-- GENERATION + CACHE
--=====================================================================

function BlurEngine._Generate(aspect)
	Pacer.t0 = os.clock()
	local tw = BlurEngine.TexW
	local th = math.max(16, math.floor(tw / aspect + 0.5))
	local dir = BlurEngine.CacheDir
	local sigmas = BlurEngine.Sigmas

	pcall(function()
		if not isfolder(dir) then
			makefolder(dir)
		end
	end)

	local srcPath, srcBytes
	for _, p in ipairs(BlurEngine.Candidates) do
		local okE, exists = pcall(isfile, p)
		if okE and exists then
			local okR, data = pcall(readfile, p)
			if okR and type(data) == "string" and #data > 8 then
				srcPath, srcBytes = p, data
				break
			end
		end
	end

	local sig = string.format(
		"v%d|%s|%d|%dx%d|%s|%s",
		BlurEngine.Version,
		srcPath or "procedural",
		srcBytes and #srcBytes or 0,
		tw,
		th,
		table.concat(sigmas, ","),
		tostring(BlurEngine.GlassSaturation) .. "/" .. tostring(BlurEngine.BackdropSaturation)
	)

	local files = {}
	for i = 1, #sigmas do
		files[i] = dir .. "/L" .. i .. ".png"
	end
	local sharp = dir .. "/L0.png" -- small but not blurred, for the real pixel blur
	BlurEngine.Aspect, BlurEngine.Source = aspect, srcPath
	local metaFile = dir .. "/meta.txt"

	local cached = false
	pcall(function()
		if isfile(metaFile) and readfile(metaFile) == sig then
			cached = isfile(sharp)
			for i = 1, #files do
				if not isfile(files[i]) then
					cached = false
				end
			end
		end
	end)

	if not cached then
		local R, G, B
		if srcBytes then
			local ok, r, g, b = pcall(DecodeToTexels, srcBytes, tw, th, aspect)
			if ok then
				R, G, B = r, g, b
			else
				warn("[ColorOS17 Blur] Could not decode " .. srcPath .. ": " .. tostring(r) .. " - using the procedural wallpaper for blur instead.")
			end
		end
		if not R then
			R, G, B = ProceduralTexels(tw, th)
		end

		local blurred = {}
		for i, sg in ipairs(sigmas) do
			local st = sg * tw / 338 -- screen px -> texels
			blurred[i] = {
				GaussBlur(R, tw, th, st),
				GaussBlur(G, tw, th, st),
				GaussBlur(B, tw, th, st),
			}
			Pace()
		end

		-- small saturation boost, like the real backdrop
		local bsat = BlurEngine.BackdropSaturation
		for i = 1, #sigmas do
			local c = blurred[i]
			for k = 1, tw * th do
				local r, g, b = c[1][k], c[2][k], c[3][k]
				local gray = r * 0.299 + g * 0.587 + b * 0.114
				c[1][k] = math.clamp(gray + (r - gray) * bsat, 0, 255)
				c[2][k] = math.clamp(gray + (g - gray) * bsat, 0, 255)
				c[3][k] = math.clamp(gray + (b - gray) * bsat, 0, 255)
			end
			Pace()
		end

		local failedWrites = 0
		pcall(writefile, sharp, EncodePng(R, G, B, tw, th))
		for i = 1, #sigmas do
			local png = EncodePng(blurred[i][1], blurred[i][2], blurred[i][3], tw, th)
			local ok = pcall(writefile, files[i], png)
			if not ok then
				failedWrites += 1
			elseif i == 1 then
				local okR, back = pcall(readfile, files[i])
				if not okR or type(back) ~= "string" or #back ~= #png then
					error("this executor's writefile cannot store binary PNG data")
				end
			end
			Pace()
		end
		if failedWrites > 0 then
			error("writefile failed for " .. failedWrites .. " blur image(s)")
		end
		pcall(writefile, metaFile, sig)
	end

	for i, f in ipairs(files) do
		BlurEngine.Images[i] = getcustomasset(f)
	end
end

function BlurEngine.Request(aspect)
	if BlurEngine.Ready or BlurEngine.Running then
		return
	end
	BlurEngine.Running = true
	task.spawn(function()
		local ok, err = pcall(BlurEngine._Generate, aspect)
		BlurEngine.Running = false
		if ok then
			BlurEngine.Ready = true
		else
			BlurEngine.Failed = true
			warn("[ColorOS17 Blur] " .. tostring(err))
		end
		Listen(ok)
	end)
end

-- fn(ok) runs once generation finishes (immediately if it already did)
function BlurEngine.Subscribe(fn)
	if BlurEngine.Ready then
		pcall(fn, true)
	elseif BlurEngine.Failed then
		pcall(fn, false)
	else
		table.insert(BlurEngine.Listeners, fn)
	end
end

--=====================================================================
-- REAL PIXEL BLUR: draws a small copy of the screen by itself, pixel by pixel, and blurs that.
--
-- A script cannot read the pixels of the screen, but it knows every part on it: where it is, its colour, its picture.
-- So Paint.Look writes them all down, Paint.Draw puts them on a canvas of 112 x 244 pixels, and Paint.Blur makes
-- five pictures of it, each softer than the one before. Letters are too small for that, they become soft bars.
--=====================================================================

local Paint = { W = 112, H = 244 }
BlurEngine.Paint = Paint

function Paint.New(width, height)
	local cells = width * height
	return { W = width, H = height, R = table.create(cells, 0), G = table.create(cells, 0), B = table.create(cells, 0) }
end

-- Runs work a little in every frame, and even less while something moves
function Paint.Quiet(work, ...)
	Pacer.Quiet = coroutine.running()
	local ok, result = pcall(work, ...)
	Pacer.Quiet = nil
	return ok, result
end

-- A PNG file as a small picture of width x height pixels: R, G, B from 0 to 255 and A from 0 to 1.
-- crop: width / height of the part to take out of its middle, or nothing for all of it. Returns false when it cannot be read.
local pictures, count = {}, 0
function Paint.Picture(file, width, height, crop)
	width, height = math.max(1, math.floor(width + 0.5)), math.max(1, math.floor(height + 0.5))
	local key = string.format("%s|%d|%d|%.2f", file, width, height, crop or 0)
	if pictures[key] == nil then
		local ok, made = pcall(function()
			local bytes = readfile(file)
			local wide, tall = Be32(bytes, 17), Be32(bytes, 21)
			if wide * tall > 3000000 then
				return false -- a photo this big would take many seconds
			end
			local w, h = math.min(width, wide), math.min(height, tall)
			local R, G, B, A = DecodeToTexels(bytes, w, h, crop or wide / tall)
			return { W = w, H = h, R = R, G = G, B = B, A = A, Aspect = wide / tall }
		end)
		if count > 200 then
			table.clear(pictures)
			count = 0
		end
		pictures[key], count = ok and made or false, count + 1
	end
	return pictures[key]
end

-- Draws one box. X, Y: its middle. W, H, Corner in pixels of the canvas. Cos, Sin: how it is turned.
-- Picture: what is in it, R, G, B then colour it. Shade: a gradient. Clip: left, top, right, bottom of the window it is in.
function Paint.Draw(canvas, box)
	local width, height = canvas.W, canvas.H
	local halfW, halfH = math.max(box.W, 1) / 2, math.max(box.H, 1) / 2
	local alpha = box.Alpha * math.min(box.W, 1) * math.min(box.H, 1) -- thinner than a pixel: fainter instead
	local corner = math.min(box.Corner or 0, halfW, halfH)
	local cos, sin = box.Cos, box.Sin
	local farX, farY = halfW, halfH
	if sin then
		farX, farY = math.abs(halfW * cos) + math.abs(halfH * sin), math.abs(halfW * sin) + math.abs(halfH * cos)
	end
	local left, right = math.max(0, math.floor(box.X - farX)), math.min(width - 1, math.ceil(box.X + farX))
	local top, bottom = math.max(0, math.floor(box.Y - farY)), math.min(height - 1, math.ceil(box.Y + farY))
	local clip = box.Clip
	if clip then
		left, right = math.max(left, math.floor(clip[1] + 0.5)), math.min(right, math.floor(clip[3] + 0.5) - 1)
		top, bottom = math.max(top, math.floor(clip[2] + 0.5)), math.min(bottom, math.floor(clip[4] + 0.5) - 1)
	end
	local outR, outG, outB = canvas.R, canvas.G, canvas.B
	local r, g, b = box.R, box.G, box.B
	local picture, shade = box.Picture, box.Shade
	local picW, picH, picR, picG, picB, picA
	if picture then
		picW, picH, picR, picG, picB, picA = picture.W, picture.H, picture.R, picture.G, picture.B, picture.A
	end
	local shadeX, shadeY, shadeSize
	if shade then
		shadeX, shadeY = shade.X, shade.Y
		shadeSize = math.max(math.abs(box.W * shadeX) + math.abs(box.H * shadeY), 0.001)
	end
	for y = top, bottom do
		local row = y * width + 1
		for x = left, right do
			local inX, inY = x + 0.5 - box.X, y + 0.5 - box.Y
			if sin then
				inX, inY = inX * cos + inY * sin, inY * cos - inX * sin
			end
			local overX, overY = math.abs(inX) - halfW + corner, math.abs(inY) - halfH + corner
			local far -- how far this pixel is outside the edge
			if overX > 0 and overY > 0 then
				far = math.sqrt(overX * overX + overY * overY) - corner
			else
				far = math.max(overX, overY) - corner
			end
			if far < 0.5 then
				local a = far > -0.5 and alpha * (0.5 - far) or alpha
				local red, green, blue = r, g, b
				if picture then
					local px = math.clamp(math.floor((inX / halfW * 0.5 + 0.5) * picW), 0, picW - 1)
					local py = math.clamp(math.floor((inY / halfH * 0.5 + 0.5) * picH), 0, picH - 1)
					local from = py * picW + px + 1
					a = a * picA[from]
					red, green, blue = red * picR[from] / 255, green * picG[from] / 255, blue * picB[from] / 255
				end
				if shade then
					local t = math.clamp((inX * shadeX + inY * shadeY) / shadeSize + 0.5, 0, 1)
					if shade.Color then
						local r2, g2, b2 = shade.Color(t)
						red, green, blue = red * r2 / 255, green * g2 / 255, blue * b2 / 255
					end
					if shade.Clear then
						a = a * (1 - shade.Clear(t))
					end
				end
				local to = row + x
				outR[to] = outR[to] + (red - outR[to]) * a
				outG[to] = outG[to] + (green - outG[to]) * a
				outB[to] = outB[to] + (blue - outB[to]) * a
			end
		end
	end
end

-- Letters as boxes: a bar for every word. Big numbers get their shape, 3 x 5 blocks (one digit 0-7 per line of blocks).
-- x, y: the middle of the text, width: how wide it is, size: how tall its letters are.
do
	local SHAPES = {
		["0"] = "75557", ["1"] = "26227", ["2"] = "71747", ["3"] = "71717", ["4"] = "55711", ["5"] = "74717", ["6"] = "74757",
		["7"] = "71111", ["8"] = "75757", ["9"] = "75717", [":"] = "02020", ["."] = "00002", ["-"] = "00700",
	}
	local WIDE = { [" "] = 0.5, i = 0.5, l = 0.5, j = 0.5, I = 0.5, ["."] = 0.5, [","] = 0.5, [":"] = 0.5, ["1"] = 0.9, m = 1.5, w = 1.4, M = 1.5, W = 1.5 }
	local function Wide(letter)
		local byte = string.byte(letter)
		return byte >= 128 and byte < 192 and 0 or WIDE[letter] or 1
	end
	function Paint.Letters(text, x, y, width, size)
		local boxes, all = {}, 0
		for letter in string.gmatch(text, ".") do
			all = all + Wide(letter)
		end
		local unit = width / math.max(all, 0.5)
		local at, from = x - width / 2, nil
		local function Word()
			if from then
				boxes[#boxes + 1] = { X = (from + at) / 2, Y = y + size * 0.04, W = at - from, H = size * 0.45, Corner = size * 0.12, Alpha = 0.55 }
				from = nil
			end
		end
		for letter in string.gmatch(text, ".") do
			local shape, wide = size >= 7 and SHAPES[letter], Wide(letter) * unit
			if shape then
				Word()
				local cell = math.min(wide * 0.8, size * 0.4) / 3
				for line = 1, 5 do
					local bits = tonumber(string.sub(shape, line, line))
					local start
					for column = 0, 3 do
						local on = column < 3 and bit32.band(bits, bit32.lshift(1, 2 - column)) ~= 0
						if on and not start then
							start = column
						elseif start and not on then
							boxes[#boxes + 1] = {
								X = at + wide / 2 + ((start + column) / 2 - 1.5) * cell, Y = y + (line - 3) * size * 0.125,
								W = (column - start) * cell, H = size * 0.125,
							}
							start = nil
						end
					end
				end
			elseif letter == " " then
				Word()
			else
				from = from or at
			end
			at = at + wide
		end
		Word()
		return boxes
	end
end

-- Writes down everything that can be seen in part, from back to front.
-- view: made by Paint.View. Its Marks say in words what is where, so two views can be compared.
function Paint.View(position, size, unit) -- the screen in real pixels, and how many of them one pixel of the design has
	return {
		X = position.X, Y = position.Y, Across = Paint.W / size.X, Down = Paint.H / size.Y, Unit = unit,
		Boxes = {}, Marks = {}, Left = 3000,
	}
end
do
	local function Follow(points, Read) -- a gradient as a function
		return function(t)
			local before = points[1]
			for index = 2, #points do
				local point = points[index]
				if t <= point.Time then
					local way = math.clamp((t - before.Time) / math.max(point.Time - before.Time, 0.0001), 0, 1)
					return Read(before.Value, point.Value, way)
				end
				before = point
			end
			return Read(before.Value, before.Value, 0)
		end
	end
	local function ReadColor(a, b, t)
		return Lerp(a.R, b.R, t) * 255, Lerp(a.G, b.G, t) * 255, Lerp(a.B, b.B, t) * 255
	end
	local function Shade(gradient)
		local angle = math.rad(gradient.Rotation or 0)
		local shade, mark = { X = math.cos(angle), Y = math.sin(angle) }, tostring(gradient.Rotation or 0)
		if gradient.Color then
			local points = gradient.Color.Keypoints
			shade.Color = Follow(points, ReadColor)
			for _, point in ipairs(points) do
				mark = mark .. string.format("/%d%d%d", point.Value.R * 99, point.Value.G * 99, point.Value.B * 99)
			end
		end
		if gradient.Transparency then
			local points = gradient.Transparency.Keypoints
			shade.Clear = Follow(points, Lerp)
			for _, point in ipairs(points) do
				mark = mark .. string.format("/%d", point.Value * 99)
			end
		end
		return shade, mark
	end

	local function Add(view, box, color, clear, name)
		local far = (box.W + box.H) / 2
		if box.Alpha < 0.02 or box.W <= 0 or box.H <= 0 or view.Left <= 0
			or box.X + far < 0 or box.Y + far < 0 or box.X - far > Paint.W or box.Y - far > Paint.H then
			return
		end
		local clip = box.Clip
		if clip and (clip[3] <= clip[1] or clip[4] <= clip[2] or box.X - far > clip[3] or box.Y - far > clip[4] or box.X + far < clip[1] or box.Y + far < clip[2]) then
			return
		end
		view.Left = view.Left - 1
		box.R, box.G, box.B = color.R * 255, color.G * 255, color.B * 255
		view.Boxes[#view.Boxes + 1] = box
		view.Marks[#view.Marks + 1] = string.format("%d %d %d %d %d %d %d %d %d%s", box.X * 4, box.Y * 4, box.W * 4, box.H * 4,
			(box.Sin or 0) * 60, box.R / 4, box.G / 4, box.B / 4, box.Alpha * 40, name or "")
	end

	local function Look(view, part, clip, alpha, unit, turn)
		if Pacer.Quiet == coroutine.running() then -- the look at the start of a pull has to be done at once
			Pace()
		end
		local corner, gradient, inside = nil, nil, {}
		for index, child in ipairs(part:GetChildren()) do
			local class = child.ClassName
			if class == "UICorner" then
				corner = child.CornerRadius
			elseif class == "UIGradient" then
				gradient = child.Enabled ~= false and child or nil
			elseif class == "UIScale" then
				unit = unit * child.Scale
			elseif child:IsA("GuiObject") and child.Visible then
				inside[#inside + 1] = { child, child.ZIndex * 10000 + index }
			end
		end
		local size, at = part.AbsoluteSize, part.AbsolutePosition
		local w, h = size.X * view.Across, size.Y * view.Down
		local left, top = (at.X - view.X) * view.Across, (at.Y - view.Y) * view.Down
		local x, y = left + w / 2, top + h / 2
		-- everything in a turned part turns with it
		local rotation = part.Rotation or 0
		if rotation ~= 0 or turn then
			local before = turn or { 1, 0, 0, 0, 0 } -- cos, sin, how far it is moved, degrees
			local degrees = before[5] + rotation
			local cos, sin = math.cos(math.rad(degrees)), math.sin(math.rad(degrees))
			local midX, midY = x * before[1] - y * before[2] + before[3], x * before[2] + y * before[1] + before[4]
			turn = { cos, sin, midX - (x * cos - y * sin), midY - (x * sin + y * cos), degrees }
			x, y = midX, midY
		end
		local group = part:IsA("CanvasGroup")
		if group then
			alpha = alpha * (1 - part.GroupTransparency)
		end
		if alpha < 0.02 then
			return
		end
		local round = corner and corner.Scale * math.min(w, h) + corner.Offset * unit * view.Across or 0
		local shade, shadeMark
		if gradient then
			shade, shadeMark = Shade(gradient)
		end
		local function Box(clear, width, height)
			return {
				X = x, Y = y, W = width or w, H = height or h, Corner = round, Alpha = alpha * (1 - clear), Clip = clip, Shade = shade,
				Cos = turn and turn[1], Sin = turn and turn[2],
			}
		end
		if part.BackgroundTransparency < 0.98 then
			Add(view, Box(part.BackgroundTransparency), part.BackgroundColor3, 0, shadeMark)
		end
		if part:IsA("ImageLabel") or part:IsA("ImageButton") then
			local known = AssetFiles[part.Image]
			if part.ImageTransparency < 0.98 and (part.Image ~= "" or part.ImageContent) then
				local box = Box(part.ImageTransparency)
				if known and part.ImageRectOffset.X < 20 then
					box.File, box.Fit = known, part.ScaleType.Name
					Add(view, box, part.ImageColor3, 0, known)
				elseif part.ScaleType ~= Enum.ScaleType.Slice then
					box.Alpha = box.Alpha * 0.6 -- its colours cannot be known
					local tint = part.ImageColor3
					Add(view, box, RGB(128 * tint.R, 132 * tint.G, 142 * tint.B), 0, part.Image)
				end
			end
		elseif (part:IsA("TextLabel") or part:IsA("TextButton") or part:IsA("TextBox")) and part.Text ~= "" and part.TextTransparency < 0.98 then
			local text, letter = part.Text, part.TextSize * unit
			local tall = letter * view.Down
			local bounds = part.TextBounds
			local length = bounds and bounds.X > 0 and bounds.X or #text * letter * 0.47
			local lines = {}
			for line in string.gmatch(text, "[^\n]+") do
				lines[#lines + 1] = line
			end
			if #lines == 1 and part.TextWrapped and #text * letter * 0.47 > size.X * 1.05 then -- one long text that goes on in the next line
				local rows = math.ceil(#text * letter * 0.47 / size.X)
				local each = math.ceil(#text / rows)
				for row = 1, rows do
					lines[row] = string.sub(text, (row - 1) * each + 1, row * each)
				end
				length = size.X
			end
			length = math.min(length, math.max(size.X, letter)) * view.Across
			local sideways, along = part.TextXAlignment, part.TextYAlignment
			local textX = sideways == Enum.TextXAlignment.Left and left + length / 2 or sideways == Enum.TextXAlignment.Right and left + w - length / 2 or left + w / 2
			local block = #lines * tall
			local textY = along == Enum.TextYAlignment.Top and top or along == Enum.TextYAlignment.Bottom and top + h - block or top + (h - block) / 2
			for index, line in ipairs(lines) do
				for _, box in ipairs(Paint.Letters(line, textX, textY + (index - 0.5) * tall, length, tall)) do
					if turn then
						box.X, box.Y = box.X * turn[1] - box.Y * turn[2] + turn[3], box.X * turn[2] + box.Y * turn[1] + turn[4]
						box.Cos, box.Sin = turn[1], turn[2]
					end
					box.Alpha, box.Clip = (box.Alpha or 1) * alpha * (1 - part.TextTransparency), clip
					Add(view, box, part.TextColor3)
				end
			end
		end
		if not turn and (group or part.ClipsDescendants or part:IsA("ScrollingFrame")) then
			local old = clip or { 0, 0, Paint.W, Paint.H }
			clip = { math.max(old[1], left), math.max(old[2], top), math.min(old[3], left + w), math.min(old[4], top + h) }
			if clip[3] <= clip[1] or clip[4] <= clip[2] then
				return
			end
		end
		table.sort(inside, function(a, b) return a[2] < b[2] end)
		for _, child in ipairs(inside) do
			Look(view, child[1], clip, alpha, unit, turn)
		end
	end
	function Paint.Look(view, part)
		Look(view, part, nil, 1, view.Unit, nil)
	end
end

-- How much of two views is the same, 0 to 1. A set knows its marks as Has[mark] and how many they are as Size.
function Paint.Same(view, set)
	local same = 0
	for _, mark in ipairs(view.Marks) do
		if set.Has[mark] then
			same = same + 1
		end
	end
	return same / math.max(#view.Marks, set.Size, 1)
end

-- Draws a whole view on top of the wallpaper
function Paint.All(view)
	local canvas = Paint.New(Paint.W, Paint.H)
	local wall = Paint.Picture(BlurEngine.CacheDir .. "/L0.png", Paint.W, Paint.H, BlurEngine.Aspect)
	if wall then
		canvas.R, canvas.G, canvas.B = table.clone(wall.R), table.clone(wall.G), table.clone(wall.B)
	end
	for _, box in ipairs(view.Boxes) do
		if box.File then
			local file, crop = box.File, box.Fit == "Crop" and box.W / box.H or nil
			if file == BlurEngine.Source then
				file = BlurEngine.CacheDir .. "/L0.png" -- the wallpaper is huge, but there is a small copy of it already
			end
			box.Picture = Paint.Picture(file, box.W, box.H, crop) or nil
			if box.Picture and box.Fit == "Fit" then
				local aspect = box.Picture.Aspect
				box.W, box.H = math.min(box.W, box.H * aspect), math.min(box.H, box.W / aspect)
			elseif not box.Picture then
				box.R, box.G, box.B, box.Alpha = box.R * 0.5, box.G * 0.52, box.B * 0.56, box.Alpha * 0.6
			end
		end
		Paint.Draw(canvas, box)
		Pace()
	end
	return canvas
end

-- Half as wide and half as tall
local function Half(from, width, height)
	local w, h = width // 2, height // 2
	local to = table.create(w * h, 0)
	for y = 0, h - 1 do
		local row = y * 2 * width
		for x = 0, w - 1 do
			local at = row + x * 2 + 1
			to[y * w + x + 1] = (from[at] + from[at + 1] + from[at + width] + from[at + width + 1]) / 4
		end
	end
	return to
end

-- Five pictures, each softer than the one before. The softer ones are smaller: that is faster and looks the same.
-- How soft, in pixels of the design: about 2.5, 4, 9, 15 and 30.
Paint.Levels = { { 1, 1, 1 }, { 1, 1, 3 }, { 2, 1, 3 }, { 2, 2, 3 }, { 4, 2, 3 } } -- how much smaller, how wide the brush is, how often
function Paint.Blur(canvas)
	local sizes, list = { [1] = canvas }, {}
	for index, level in ipairs(Paint.Levels) do
		local base = sizes[level[1]]
		if not base then
			local big = sizes[level[1] / 2]
			base = { W = big.W // 2, H = big.H // 2 }
			for _, channel in ipairs({ "R", "G", "B" }) do
				base[channel] = Half(big[channel], big.W, big.H)
				Pace()
			end
			sizes[level[1]] = base
		end
		local soft = { W = base.W, H = base.H }
		for _, channel in ipairs({ "R", "G", "B" }) do
			soft[channel] = Soften(base[channel], base.W, base.H, level[2], level[3])
		end
		list[index] = soft
	end
	return list
end

-- Saves one of them, its colours a little stronger like the real ones. rich: 0 = not at all, 1 = all of it
function Paint.Save(picture, path, rich)
	local pixels = buffer.create(picture.W * picture.H * 4)
	local much = 1 + (BlurEngine.BackdropSaturation - 1) * rich
	for index = 1, picture.W * picture.H do
		local r, g, b = picture.R[index], picture.G[index], picture.B[index]
		local gray = r * 0.299 + g * 0.587 + b * 0.114
		local noise, at = math.random(), (index - 1) * 4 -- the noise keeps soft colours free of stripes
		buffer.writeu8(pixels, at, math.clamp(math.floor(gray + (r - gray) * much + noise), 0, 255))
		buffer.writeu8(pixels, at + 1, math.clamp(math.floor(gray + (g - gray) * much + noise), 0, 255))
		buffer.writeu8(pixels, at + 2, math.clamp(math.floor(gray + (b - gray) * much + noise), 0, 255))
		if index % 2048 == 0 then
			Pace()
		end
	end
	BlurEngine.SavePng(path, pixels, picture.W, picture.H)
end

--=====================================================================
-- EMBEDDED ICONS (drawn to match the real ColorOS 17 header buttons)
--=====================================================================

BlurEngine.Icons = {
	ck_tab_alarm = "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",
	ck_tab_world_time = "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",
	ck_tab_stopwatch = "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",
	ck_tab_timer = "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",
	ck_clock_banner = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAACg0lEQVR4nOybO0scURiGv5UUIfekCCFFSIJYpAokhIRACPkFCanT5SekTJ0q9v4CLazU2kYsvOyqICgqKCjiDRHvFur4HmdFXVjfo9+O7ur7wMvB8cztYc6cMzNn60ycSZ2JM5EgggQRJIggQQQJIkgQQYIIEkSQIIIEEW5ZhUiS5AmKT8h75APyFLlfki1kvZg1ZBkZRApIPpfLTVqVkTMHkHIbxV/kF/LC/KwgXUgz0gFh23bFeAV1ovhm2dGP9CADSAHChs0BjvejpVd4C7a1HLPOhQVhZ69QXHaT2EB6kT5kGplB5pBZnPACjumRpU35QTHPkSAlNP3PJ7YzgfoNEftzCQo77LbapQGSJlglz03a1TyrgDsxldTNEySIIEEECSJIEKFijxo1SBJT6SZ381GoiREkiCBBBAkiSBBB3TxB3TxBTYwgQQQJIkgQQYII6uYJ6uYJamIECSJIEEGCCJ6b9D75/xIyjuyeWHbX0m/n94p5aFfHZkylLLr5f8h/fPdeiamMb/xvUHyxdIJBKF9a9ozh+KZiKnoElRtHTMXKCaDuCIqQpsONJskzFN+ReuQH8toqyyLyM7ZyFuMg1/gIwuatKAv8gbAwnydcWe8snblWb+djBxmy43lG7djHauzKVT+SxsnkUeSP/oawMO/nLfLYTk/vC7Pd1ksyj/UHzIFHULkeMNMRNk44zG3ssksiiyso6hmnVtCzGEEDRYIEEXQPIugeRFATI0gQQfcggu5BBDUxggQRPE1s75zLaxKPoNEyy12/6ao2LtzE8NohvJlrLFnciuUFu0a4eyK8wPqK4relctrsmnEjumoP6sUIEkSQIIIEESSIIEGEAwAAAP//L8S+2QAAAAZJREFUAwD4uHanDyoStQAAAABJRU5ErkJggg==",
	ck_clock_reset = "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",
	ck_clock_abolish = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAEAElEQVR4nOyby2oUQRSG/4nuxBuIioqaqOhGI2ShiRMTRN0Jrl248El8FtfuXWSl5iKoCOrCeAkqKlECouDGheP502ewM6me6qmuywj1waHDdGfm9DdV1dWna0aQ6csIMn3JgixkQRayIAtZkIUsyEIWZCELspAFWciCLGRBFrIgC40EdTqdcYnbEqMYMiSnMc1tHA1owRH54HOymZPYLrEqcbHVar3BECC57ZfNY4lDEj8lLkluT+GAkyBJ4IRsnklsK738FYWk10iI5LZXNvclTpVepqQJye0tBsS1i13DRjlkHxNTeUnQltMrh+yQuAIHXFvQLk3kjGE3u9tM7JYkOa1/QRInDbufo2jdPzAgTcag3ZrQacNuSmpLQu8QAe1WSxJjht0vUHxh3+GAsyBgOCSFlEMaCSIqaRGb+z0JKim0HNJYEJFE98jmISJKssh5JTHVVA7xMpOWRNZkM40isV54ZZmXEzoGT9SQM+1DDvHSgrrUaEnnJfEPaIB8xgH9jH5y1uAJr/diNVvSETiicjjeRZFDvLagLpaW9AnFmDRQSyrJMQkOIocEEUR8SkolhwQTRHxISimHBBVEVBKvOMcNu/tKSi2HBC+Y6Qm0JUx30ixHGAfuYZBDolQU5URYCqktSf4+jCGQQ4J3sTJajuCYVNXdOEX4g0LOQcMxFDwZSw6JKoiopAcSproRx6ItKFpVL8sSsyJnFRGJLoho7WYe5pZkgi2nrV01KkkEkQEkJZNDkgkiKumRxNGKQ5LKIVuRlg6KQbmKET0mGSm7WL+SRZkVFFeub0hAkierOgmsIwd6zJIKjU50QXKinN/wMm+Sw8v8e8PrPHZBx6yoxJ4oUs4CzDPk7kTxN6pn0exunEV/QSSiCbLcW224abUcy2OmYkmKImgQOTX/J5qkGOWOgeXU/N8okkIXzJzl1HyP4JKCXcUsJYvaJVc9+SkUMnrhey+qxCCEKtp35ZhKFiGK9sFakndBIeSU3ju6JN8PDvvJifHg0Lskb2NQDTntpnKInvwkikljL90x6TA84WvxQh05MRcvfEbRkj6iIT6Wv0SXU/rs4JKaLgMeRSI5REsgVd2NOTXubs6CVM4CquVMtyIswVNJF2B+pLR+c9xEkusizp2yeQJzPTnJmmnLIyV+URMuizhdW9CtikRYO55pJVhQro+DWC5ZNuzm4q0bcMBV0D2J3m8jyfLfMippBpslMdc5OOAkSBLh49+rEr/0pW7LWUZi9AnILP7du3GV/WWXVfbr74cGSL8/K5vrEnckgRUMEfwxi2xuStyV3F7CkaTPxf4H8u/FLGRBFrIgC1mQhSzIQhZkIQuykAVZyIIsZEEWsiALWZCFvwAAAP//fxR1cAAAAAZJREFUAwBTO+keMle0lQAAAABJRU5ErkJggg==",
	ck_button_start = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAACoklEQVR4nOybv2sUQRTHvxeE4B8ggo1WYiHYSCyM2GiloK2tpRYKgkFRVAiITapgExBTaQpBW1GsIoLaiCkUgilUMBZJSBEIIZfvYxkI+XEvm8zdvJl9H/iycLdb3OdmZnfezPbB6UgfnI64IAUXpOCCFFyQggtScEEKLkjBBSm4IAUXpOCCFPYhMu12+ywPA0w/87zVav1GxrQQEcp5y8P5DR8/kVDUHDIkWhejnEfYLEcYYqb5/TVkSLQWRAEzPBxWTvvF3GUm2KLayICYgur84C/MDUr6COOkuoudZCbp9DVzFIZJfZu/xExR0lPmAAySqottxSKqO94Iu94SjGBJUOAPc58Zp6hVJMaioMB35iYlvUdCLAsKvEMlagoJyGEudo75Rv/PmEPoMTm0oPXI4D2CauqyiB6Qm6DALPOQGaOoFXSRXAUFfjBDlPQGXSJ3QYFJVFOXr4hMKQWz08xn/kcvmCOISCktaD3LzCgzHKMGVaKggMgZZkYpahm7pGRBgT3VoJogKCAD+UVKmq9zUZNWNWQgf4yaNKkFCbNsQQfrXBB92cc4/TXPb5ygV6hJ0wbpC+xiC3UuasIgLbf5K8yZunKEkrtYlAfFEgVFnWqUJEjGwAnmDsXMIBKlCPJyxzZIwewyxQx2Q46QqyApuV5njnezmijk1sV6XrTPRZCssI4z9yjmL3pIDoKSLhxaFmRi6dniIC2bF64yJ1LLESy1IJPbXywIkpXRMeYBxfyHMVILkmeY2xTzE0ZJJaiRmzj/7eCcUJsZyEGOEFPQpw7fSdnhFnOMYl7mskdaiFly3Y9qTCnqVYSo72oIFDXIwylmmvmwmzKnJaILKg1/X0zBBSm4IAUXpOCCFFyQggtScEEKLkjBBSm4IAUXpLAGAAD//wNGPu4AAAAGSURBVAMADIvXC0h/qucAAAAASUVORK5CYII=",
	ck_button_pause = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAABbElEQVR4nOzboUpEQRSA4TOLqGCwGhWjcYvRIjYRm8GH02ASzOIr+AAmwSJqUzBsup7btOzvOBPc5f/gMOUOs/54N+1MQnNNQnMZCBgIGAgYCBgIGAgYCBgIGAgYCKxEB8Mw7OVynLMGj37mXJRS3uJv5+zmcpqzAY/Ocq7ynKdoVKJRfuhpLvcVW15ypvnhnyv2jOfs5PJYseU9Zz/PeYgGPV6xo6izlXMY9Q6izmbOSTTq8YrRa9Vrz2rUW49GfkkDAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBA4Eev7SfRb3/vOeHHv9BNzkfFc+Pl1luo95dzmvF8+Nlluto1HzbZzQMw3YuZ/G761CXpZSaP/T7OeNFmPNYpOtQy84vaWAgYCBgIGAgYCBgIGAgYCBgIGAg8AUAAP//hVl5PwAAAAZJREFUAwD3KDBaz3XcMQAAAABJRU5ErkJggg==",
	vol_on = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAACjUlEQVR4nOybv2oUURSHfwkWooVYCAYstBHfRFSwEBRRUCu18E8hqFhoJVqIoggqWAkWYiGCiCCK72CeQSSFoBgSSMLmm+wQNiHkbnbPzpx793xwOJNlsux+nHtn9tw7kwo2ZVLBpoSgBCEoQQhKEIIShKAERQjqdDqXielOlzsyZEKZg5BnpKu9r02AjMi6gpBzS+vk1K/vlRHZCqqH0kONmG3KEOTcIN1XA2QnqJqQSY8Sp43nHISca6QX/ZwqI7IRVE/IT9UwWQhCzj01MCFvhPs5CDkPSLe1NczmINeCkPOSdElbx2wOcisIOW9JZzQYZVcQcp5ocDkrbyEj3AlCzivSRTnBzVUMMbu9yakYSQXxRXeSrhDXiSlljLkg5BwifSX2qQBMBSFnB+mzCpFTYV1BN4kDKgjTjiIVNEPao/aZoqn4WwaYVVB1FZIPORUubxS3yw8ubxSzXwDYiFgXS2BZQWZl7YlSh5jLSdpTBcUk3RRZrov1QSw9N0WpFVR+T3pIYog1RQyxBHEnnSCGWIK4UUxgKei//ODvKkaL8x/pl3zgdn/QaxWGddO+WjCcJvarXcya9qYVxIeaJR0nZlQI5pd5JP0kHSTuEn+UOW4uzQzPXaRq1/w5DY/PITYMfKG/xHkOH8sR7u6kkVRtEn+n4Sj+1/xZ4oMc4FIQVbREnODwkwZjbDaSnyS+q0VcC6KK5knHiB9qCfftjlrSUbVUSVn0g5A0Rzqs7ta+vv5FRmTTMEPSorrD7YsaJKuOIpIWiCMcvk+cOn6PQ/WCpFOkN2qAbHvS9c+SbxoxJTwW/lHdFssq8Vj4Wk4Tz3v+viBDilyJsCTWxRKEoAQhKEEIShCCEoSgBMsAAAD//xHyD3EAAAAGSURBVAMAaeOZTmoP4NoAAAAASUVORK5CYII=",
	vol_cut = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAC/klEQVR4nOycTUtUURjH/0qLoiLa5a5VnyOCoDeCdlFQrapNtWhRtEhbRC2iKIIS3LhwIS5ExJeNfgn9DCIuFEVBURj/x7nKONwzZ16ec+/zXM8PDs8494wz9+dznjtz5hz7kWhJPxItSYICJEEBkqAASVCAJChAJQTVarXXbMu1Op8gSB+MQyF/GN403tdHIITpDKKcD2iSk91/DUKYFZQNpe+IzDkYhHLeM3xFAZgT5Aoyw49At7NZgyjnLcO/drpCCDOCsoL8GwVjQhDlDKKAgpyH+hpEOd8YPqIzxGqQakGU85/hFTpHrAapFUQ5YwxP0B3VziDK+YXu5Rz9CgihThDlDDO8hBLUXMUo5qo2OY4oGcQTPc/wLmsDMEysIeZqwE0Yl+OIMsQ4HbPH8IhtHsaJVoMoaRcVkBS1SFdBkpig7Co02Hx/SZJUTne4K9eQEkkqpzuO/2paJIkQqwZVRpKkoOa0roSkGEOskbIkqSzSvsJYhiTVRToPs8OtyE/zRUoy+7WPuUwqYz6oCEnmvxeLLakS36yaGG5lT7nGkqRyiHX7olRnkpZJe7WSinqj2A4qJUkK2kbvSEnSdxXjSWwxrKB3JCSpfR80AhnUDDfRZcA8qYsMy2zXIcMQpXzJeR43vTvJdsfzuAE+bhUCiGYQX9QOw0O2NchQeiaJX+b54pcYbrB9ZltH75QqSc1Ke0q4wuBWzT/zdOlkuOkcYr3AE9pke86bPz1dSskkdYs4ecJukfi453C7kiq/Tvop6sMmj0IzSfVuH4qYZnjgOdyqJl3gsQ0IoF2QO9kZtlueLj5JbkeUyLtp9fvFMklzqC/IyiNXkhTqV9pnteUe26KnS25NEnt+GIES3HLBWbbbni5RMsnMZhae/AHDffivUlEyydR2KEraZ7vLmxOeLuKSzG7qpYhR+D+WXKZIiQk8u3tWs48lC57DlyD1PDAOM2kK9SmWE9K28NM8Zvvb8PMLCGI+g2KT/ndHgCQoQBIUIAkKkAQFSIICHAIAAP//pML/qAAAAAZJREFUAwAAY1WFpu3AqQAAAABJRU5ErkJggg==",
	vol_wave1 = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAABxElEQVR4nOzZO0oDURTG8TPBQghYaWerjS5AbCx9IMTCBbgCe8HC0kZcgYW9NtNItHEP2vhYguCrEBUdv8GBhHCSrzwn8P3gcuHc7s9FZyYtk5FaJiMpEKFAhAIRCkQoEKFAhAIRCkQoEKFAhAIRCkQoEKFAhAIRCkQoEKFAhAIRCkQoEKFAxIQlUFXVDLZNrE+ss6IoviyJwoIhzg62E+vd5hJrC5EqSyA0EOJMYnvCag8cdRCotASi/wbVgdrOfM+SCA2EW/KC7dw5WsLtWrEEMvwNWsR24xx1EXDNgoX/m0eEW2xd52i1iRcqy3PQ4ZB5x4KlCIRbdI3tzTmatWCZnqTvnJkC9bl3ZuGBUrxqNBSI+HFm4a8bmQLNObMHC5Y90KMFyxRo3pnpBtXwxLyMbdo5UqDGvjOrP5pdWrDwQLg9C9jWnaNTPGE/W7AMN+hgyPzIEoj+ojiF7dU5usDt2bAEol81vrHenfmxJRH9RfED2y7Wb9+4xPzKkgj/olhrPoxt2//7mH72GSf6ZZVQIEKBCAUiFIhQIEKBCAUiFIhQIEKBCAUiFIhQIEKBCAUiFIhQIEKBCAUiFIhQIEKBiD8AAAD//xT2Kq0AAAAGSURBVAMAAzBJgEy/VnwAAAAASUVORK5CYII=",
	vol_wave2 = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAACdElEQVR4nOyavWpUURSF14w/iFjF30YFRSKoSAQRVBAbO8HOxhcQBV9CLEQEtbeziI1PIFiJNinEv6BYaCFiAiEJSRHIZB1mApPJOdnl2oH1wWYzezfDN/ueOffe04XZki7MllhQgAUFWFCABQVYUIAFBVhQgAUFWFCABQVYUIAFBVhQgAUFWFCAXFCv1+syJhh7kRCpIEq5zPSDMcX4y88XkIwORFDGMaafjF1D5T+M8U6ns4wkKCfoKjbKKRxlPEQilBM0zvQVm3+kVcZFTtEUEiCbIAqYZnpeaZXv9JICdyABsgkqUMI+9BfpI5X2bUp8DTHSfzEKWGS622jfRwKkE7QOJ+kD06VK6ywlfoGQLDvpx436A4jJMkHlhypr0YmR1iwn6ACEpJggSih/7U8rrf2Udw5CMt2sTjbq1yAkjSBO0Qz6l9koFjTE+0rtDITsRC6+V2qHISTbBP2r1Ma4UO+GiO0gqHAQIraLINlllm0NWm3UZXf22QS1ds0zEJFNUGutsaABtQla4SZyASKyCaptCv9DSDZB1yu1zxCSRhA3g4eYTlVabyEk0wTdadSlgrI8MCvfo9zJnxxpzTHGuEj3ICLLBN3AZjmFSaWcQhZB9xr1ZxAjF8TL6wrTzUrrHafnG8RIBVHOHqZXjfYLJEA9QY8Yxyv1j4w3SIDy8MJppvJSsHZ4YYKX1yckQDlB5bBU7XnUkyxyCuoDVGXvM/w41Qeo1qGE3+jfe/0alOYZtzLJKch30oPXzucZ05SzhGSkuNXIjM9JB1hQgAUFWFCABQVYUIAFBVhQgAUFWFCABQVYUIAFBVhQgAUFWFDAGgAAAP//n6hC/QAAAAZJREFUAwDlYn272rKolQAAAABJRU5ErkJggg==",
	vol_wave3 = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAC00lEQVR4nOybO2sVURSF9018oAg+EAuDWokIxkDESosQIxa2gliI+QGKltpYxFpFwcbCQhGCP0FuFEk6C5tExUoRRVQiEcF3JuvAhFxu9mSXawX2B4sDZzfDxz7zPNNjyYr0WLIiKSggBQWkoIAUFJCCAlJQQAoKSEEBKSiAJqiqqkFkAplDbiItE2SNEYCMwxieIRvqqUvIN2TMxGB10FlbkrPIVYg7aGKwBL135nqR+5BE6eomWILuIG+d+QHksglBOzGiU45imHRK/5CBVqv10gSgXcUgYArDXadUlthDCOw1AaiXVkjYhOE10ueUz0DiuJGh3ihCwA8M5xrKF0wAiZszdFIbwzGnNAiJL4yIyqPG9Yb5i0ZGpYPKccwg+7tKv5Gd6KJZIyHRQRBQYbjhlNYjp4yI0tP8A8TrlGEjIiMIXVSW0yOndNyIqL0PeurMbcM5qt9IqAlqN8zTlpmUoPpqNeOUUlAH3jIbxjKjHKuioGlnrjyz9RkBRUGfG+a3GgGpt3c1TYK2GIHVJCg7qEZKkNw5CJf6OQx/nFIusQ68twyVEZAThPudjRjWOqWvRkCxg7Y3zH8xAqtJUHZQTXZQQJOgT0ZAUdABZ+4dLv9/jYCiIO8N4pSRkBKES/xmDIec0qSRUOugEfNvElNQzYgzN8vc6SEjCMtrHYbTTonWPQWlDho1/4mddoIuKH16foXs6yrNI7uwxD4aCZUOOmnL5RTGmXIKKh1UvmQMOaV+CJo2IvQOgpzSPUNOqc2WU2BvwSs3hm+QHU75BAQ9NjLsDiobpzw5EwpyCsxtwGXLnfct/ieyF4I+mACsfzXKxqh7DeUrKnIKrCV2HtntzD9HbpsQLEF7nLn/yGi9HU8G1nexst3uV9fcmMrvB51QBEFEWUpHkCfId+QWcs0EkfzLT4n8ZzUgBQWkoIAUFJCCAlJQQAoKSEEBKSggBQUsAAAA//+Kipp6AAAABklEQVQDACxBn9Kz2rkyAAAAAElFTkSuQmCC",
	calc_clear = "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",
	calc_percent = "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",
	calc_delete = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAFc0lEQVR4nOybWYhcRRSG/x4XNAbEDSL4IC5RR0MeIsaYZaJO0KggRDQkoi8KGkXUKIIoKIKKgRAEFxAXJNEQlxc1RjMxTib64INBccEdlYBC9ocsZJv8Z2516PTcc6vqVnWnb6c+ONTQtXTN31V17jnV3YNEIT1IFJIEspAEspAEspAEspAEspAEspAEspAEspAEsnA8IjE8PDyOxTW0qbRL0bn8S1tdq9WWuTSuIRAKI2Msoj2KavEMRXrK1ihIIIozlsUK2g2oHn9SoAtsjUIF+oTFjagoFMj6/5c+gyjOPaiwOK6UWkEU5yIWv6DiuKygsm5+RUHdc7UOg3P6HSXx3mJcPYtZTFSq13A+T6CL8BKI4sxgsVCp3kybhy7DWSCKcxqKt9Y8rp7N6DJ8VtBS2jil7kWKswZdiJNAXD33QnfpP9IeQ5diFYjijGexRKneQ7uFq2cvuhQXN/8e7SSl7hGK8xs8oODXogTsNwVHgUKBHFz6K3BEglraG9KP5QJ4wPbTWKxlOUQ7BW1EfZI0Ln2dUi3e6hJXr8WxZCu/S7u14eW72P9Nh76TWayljTEvfUvrZ9/tcIRjyCq/sPl18xBZSI8yYDSXzrFOYPEBjhRHeJ11t1v6ijjiHcc0vDyJ9jXrzkAb0LaYJJM0l77E06U/Sbs553X59JbxH52f14mvX87iC9rYnOpe2ltoA6OWmHHpryrtxaVP8vFaHE8O+AHaNKXJAdocjvlRQ58JLNbTTlX6/E2bwj7/w20OcbZYK1w620u/62jfKE2Oo33I977ezOFiFoPQxdlIm+4qTijNW0zOHc2lP+zr0uuw3y4W/dBFkkN8FcV5iOUQ7XSl3X+0Po63EX4cREkOLzFOTp6GX1DareSkbkIgfA9ZFbJ1JsCfTbSrOI8/4EnIFquZAWTi/yB/WctS7uVY2xABvpesjkH4iSTizOAcSiXpYpxBs6Hv+bmxxDGT2spiJtwzktK+tDih1AXqVepf5sSGEBkjUh/tV0vTHcgeCkPFKX0G1YNVbam18uZ1GG458eC7u5Ax6gL8pNQv4P7tR2TMOSQrc7ylqWz7AeP6QwgWaBWy5ZzHck7wTESi4ZB2/adHxIwgUilGBOIeF3E0Fy/iLEcEjLcchL+bPwuZSNab0NgcPmMo0vMsvlfa9XNy9yEAc029GsXiPIAsU5BHXaTzUOLtUZLmQ/g2ZCFFHotNKOIN+0k0LgHuFUqT/bTZ/JBeYjkdmWvP42zaOo53DvwIPoOyUbJQQrvWkRBEYqYT4YEJVj+nTVaaSLAqMd5nZg7i0mdCPxNFnPXm6zYtZ5Qb5wQlkv9UaX8Z9LNK43HokbwwvzGSN3P4AVnstlPpcy7tNbSB3KVnEmaymjTvNcs1J2QSZu9jdE5IHt7u5DjvFPRtzibW+RnZ0/UWuM0hbkbRhBZFt6TOrp9j7WMxB5lIdeTQLBTH9JXoX1IluxpelpTrVFdxQlGflM0K0XJDXq6fY8lqmUur56DvtonT0PcrZCKJ85BMQJ9PPjoU6xLjSvkO+s3G/T43G2a8q9nnS3jCfvLdxw3suxuesK/EfKM8sHO6wzK4DCzPR3mJNPlUJ5ZNpLWL6GdQ0yDRXX+VcIrWjetfqVSL61+ELsUnnXEH9DDgwVZE/Z2As0AxXX+V8EqIxXT9VcE7Y0iR5MAuivqfRudROpov+zVgSV5toJ2MChPFzSsDS8S9EMcAoT9F+JhF8IXi0aJlK6gBia+q+uXNv1waBQkkd+60WfzzbVSPZ10axbhzGoHb7XxkP6a7EvpFZCcgP6hbyg92wKVxNIG6lfSbVQtJIAtJIAtJIAtJIAtJIAtJIAtJIAtJIAtJIAuHAAAA///vYwJUAAAABklEQVQDAAqEwiT6LGlLAAAAAElFTkSuQmCC",
	calc_divide = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAACk0lEQVR4nOybz2oUQRyEfxMEQT2IHhQvCXgQRIyIKAQSVhGfwqM+gQh6VC+aU8A38OLBFzCCIIqCIBI9+OcgKILsxUAISQgk2VRDB0KSnZrZha3ZUB8UnZ3phuy3PT0zPdMjYUoZCVOKBREsiGBBBAsiWBDhQDSETqdToDiTP/4siqITDUDegyDmNPICfy4g33MW0ra0L8QUIQJf/hCK+8hd5GCXaqvIkxT0qOUQoBQ0geJd8F68gUxB0PsQIBEEOYdRfEGqHkK/kHFIWooBoxqDJqO6nMh1J0OA6ix2MupzNAQMk6Be2vSNStCbqM/LEKAapNMpfjGqj4EryBEM0hsxYCSDdL6meVSjybRCTkJ5HZR+nNdIi1R9i1xVCZLdauQvfB15gKzvUSVte4hcU8lJyHrQdtCbzqE4j5zKm/4hcxDzLcQ0QlCT8XwQwYIIFkSwIIIFESyIYEEECyJYEMGCCKUTZrhHuoLicexv7uGe72O3nWxG8Xjw6Yhh51jZTh9iBAsiWBDBgggWRGBnsf/R2zOsYWK+bKenXAk+xAgWRLAgggURLIhgQQQLIlgQwYIIFkRoxFoNTO2m/2McuZQ+Ip+Qr5gKXQsx0nuxvIDlJjIdu99ibSN3kOfKhS3KV/AuoniKTJCqH5DbqpeplGPQ5eByIteZChHKHvQbxWjF6n/Qg8ZCgKQHQc5YVJeTGM1tBo7qEGtFfVohQHWab0d9emnTNypBc1GfXtr0jWopQuoNszWazOY2A0d5FjuL4nN0X6+6RVq3egGCfoQA5VKEdOE3U6HqjEpOQv7YBz3pBopnyIkdu/4ityDnVQhpylqN1JPTvdj2tRpt5SKWLfzgkOD5IIIFESyIYEEECyJYEGETAAD//6kI3HoAAAAGSURBVAMAUoiLPiFWulQAAAAASUVORK5CYII=",
	calc_times = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAADhElEQVR4nOyby2oUQRSGTwcRvC0UfQc34sKFItEoggTBhRtfwaeIiLh24cI3yMqVGzUyUUQR3YioiC8guFADinhn/H+nGpqQdN1PVaA+OFRPp1JV/XFm+lLVc9IYZU4aozRBFpogC02QhSbIQhNkoQmy0ARZaIIsRAmaTqdXEbulUjg2jlEiCBKETrch7mBzCTHB9i6pDDOmCWKJY+WYJYBOPEFH21FQzpnB7uf83HXdN6kAI2cVcXSwm5/PYYy/xAMvQeh4J4p7iBMb/LkKSZvI6XmMOIsx/hBHnAWh4z0oHiKOjFQrKskip+eZzCR9FQd8foNuyLgcwoFNjExVTJ8TGZdDjiGuiyM+GbQXxSPEIYfqqpnkmDk9LxCnMbYvDnW9f4Oqk5RTDgk5i1UjKbcc4i1IpA5JGnJIkCBSUpKWHBIsiJSQ5CnnNWI+VA6JuhdDx2soFsxAbPCAVmNuSwLkLMTIIVEZ1KORSYFy1iSSJIJITkml5JBkgkgOSSXlkKSCSEpJpeWQ5IJICkk1yCFZBJEYSbXIIdkEkRBJZrsKOSSrIAJJ+1A8QBx2qP7UlMcd6r6UWdZ9loxkF0Q8M8mF7JnToyKIJJSkJoeoCSIJJKnKIaqCSIQkdTlEXRAJkFREDik19fwb8cGj/nvETylAia/YDplNH7lc5wx5IrPpmu+iiGoGGTn3xV8Omef/mjbU0DzN93LmJQ7VTNK6UEwlp0dNUvavmJnPXxE3Oa8Qbxzqsa0V03ZWct+s+mTO/1O52Xa9BMieSTkfd3jL6a9zPK+TskrK9cAsWM6gjSok5XjkGi1n0FZxSakf2ieTM2iTkvic6KDYSS4p2Vkshxxi6nBF2zuxk/xiMtXEYRY56/rYL7MldKqZFC1IQ86gL3VJsYsX1OQM+lSVFLP8RV3OoG81SaELqIrJGYxBRVLIErzicgZjyS7JdxFnNXIGY8oqyWcZcHVyenJK8rlQvCLuck6pTs103UcUJxFvHarzGC6LIz4ZtNFLLOspNvtAHDPJ66UW5wwyDS4i7m5SpagcYjJp7LbkNmKx83jjx+teDA3/QXHedDSkuJyeEUm3EBfMMTjjfbOKDv6yI8Sy2VWNnJ4NJC1j30XEVDyJvdXgG4c30fEnqRCM7wCKSxjfNQmkyNTzVqK99WyhCbLQBFlogiw0QRaaIAtNkIUmyEITZOEfAAAA//+irGMTAAAABklEQVQDACZaF9NISTcSAAAAAElFTkSuQmCC",
	calc_minus = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAA1UlEQVR4nOzVsQ0CMRAAQT+iAiiGlLIogbJIKQZaeNwA3vw1I50cXLbSyafB0mmwJFAQKAgUBAoCBYGCQEGgIFAQKAgUBAoCBYGCQEGgIFAQKAgUBAoCBYGCQEGgIFAQKAgUBAoCBYHCebXc9/02n+c4tse2be9/y2Wg6TrnPo7tslo6sSBQECgIFAQK9Yt95rzGsX1Xy22w5MSCQEGgIFAQKAgUBAoCBYGCQEGgIFAQKAgUBAoCBYGCQEGgIFAQKAgUBAoCBYGCQEGgIFAQKAgUBAo/AAAA//+MmDVpAAAABklEQVQDAJv1CJa+mQCJAAAAAElFTkSuQmCC",
	calc_plus = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAABIUlEQVR4nOzcMQrCQBBA0UmwMHVKS/EMlh7Ee3gHb6WtZ8gV0moZR7DN/mpdi/9gSTGF8mFJYEP6UFEfKjIQMBAwEDAQMBDYRGPLshzzMqyMn13XPaKhLhrLQFNe9ivjKQMdoiG3GDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQMBAwEDAQKB4cfg/1rlHXrjTL/3CLui6lw0k6WR1znaKd4Qe/P5aGbjFgIGAgYCBgIEB3sTnXPer6PEpsV2avXLXfD5pLQ98PAm4xYCBgIGAgYCBgIGAgYCBgIGAgYCBgIGAgYCBgIGAgYCBgIGAgYCBgIGAgYCDQ/MMC6RyFDwtEY80PDv+dWwwYCBgIGAgYCBgIvAEAAP//2zkOcwAAAAZJREFUAwCZaB8tuGsNMwAAAABJRU5ErkJggg==",
	calc_equals = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAABAElEQVR4nOza0U3DMBRAUafqCnQJhgCWYB1YBzEFQ7BEGaJY6m/jO0DOkax8POXnSlYkO6fB0mmwJFAQKAgUBAoCBYGCQEGgIFAQKAgUBAoCBYGCQEGgcN4b3G63p/l4Hsfwu23b36PBefHS21xf4xje5/p+NLDFgkBBoCBQECgIFFaf+etcP+MYrnuDbbBkiwWBgkBBoCBQECgIFAQKAgWBgkBBoCBQECgIFAQKAoXV1fPrfHyOY/iYV88Pj5dXZ9KXuV7GMVz2BrZYECgIFAQKAgWBwu7Nql/w7lw9B1ssCBQECgIFgYJAQaAgUBAoCBQECgIFgYJAQaAgUBAo/AMAAP//o0LGXgAAAAZJREFUAwA/RxSDMeAdEwAAAABJRU5ErkJggg==",
	calc_history = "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",
	calc_switch = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAEHklEQVR4nOycTYhOURjHn3fQLJRY+MxolEIk+VrYkK+yopSYIlZKLCyUbIyNnRT52qCZkI2UhVBigXx/f4uRj2ZY2MzEYOb1f5rzmvueqfvc58x5e6/p+dW/Z85zu3Me/zn3vPee+x41ZKRSQ0YqZpCAGSRgBgmYQQKDKQLFYnE2wjJoLjQfGk3VoQ26Ad2GLhUKhfvUTwrUD2DMUIS90CbKH0XoELQdRv2gQIINgjk8Ws5AEynfvINWw6R7FECQQTBnOMJraCT9H3yFpsCk76QkdJI+Tn3NuQltgOoKVYL7hjZCt7zaRlHP5aZGPYIwehoQTnrpzajvMOUI1LkVYb+XXoU6z5KCkBG02Wsfz5s5DGo6gNDspbeQkpAR1ErlH+OjUMw3d6weoZ6qSwvqaeEfUM84hM+JYx9xbAIpUBnkPtbbE6lP6LAucbwRYRdVl92oqbHUQE1fEMYmjtfi+C/KiPYSG+e131H+eeO160iB9k7aN7RI+cevcRApsGcxATNIwAwSMIMEzCABM0jADBIwgwSiLLkmaIGuUnVpoYhENQjPOCcQTtAAwi4xATNIwAwSiG4QL8lC96B2FxsynDMGauLFOCf+eUwl+tISdZJGgdMQmqh3SWEWt5F/hAn8Wcqp+6A1ifY6aAi0tgJ9qYg9gpZS3/WWQS6fxvKMuRh9qbA5SCC2QZehLi/X5fJpXMiYi9GXiqgGuWt/PcRfGuhwcX2GOWEb9byiaXNqdrlK9KVC+1ZjMsLLROoaClpIOQY1X0VYkEhNRs2vs55vc5CAGSRgBgnEXu7ga55/J9/D8Hz1CrqY5U0mzpuEsMQ1r2SZJ0L70hD7TrqWer7+NiORfor8HBTemXIe3zkfS9TTjdwGnNMcuy8tsS+xlVReMDPd5dPYSeV/rBqXq0RfKmJfYlOV+RITM+Zi9KUi9gh6ocyXeJ8xF6MvFbENOgc99nJPXT6NPdCfRLvb5SrRl4rYa9Kd7jvTqk8WnoxxHn/HMfOnWGhfWqJ/zKNAHgnnnTTnvUV4qzwnqC8NdqMoYAYJmEECtmgvYIv2ArZoL2BzkIAt2gtoDfILKlvTzumifUH4N6SiXbTnifMn9RpbthUhj6Bm3qtR2iHAz3i17g48E6oRhF/8G+F5IjUeBYygnILahlH59oknGnOYkDnoodfeQfml0Ws/ICUh26F4V/N1L92Av8xpyhFuGbfJS89DnXdIgXoEoQPedn3ES59CQYehmW7LVFXgy93VcJT6mnNAaw4TuqmXTeClCfFxICfwRM1vVDtISdB9kOtoBfSB8g/XuDLEHCb4RhEd8isXXiDn/ap53DfGNR2EpqLWuxRIv/7nhX+V9Dx5L4YWOdVTdeCF/islwZhW6idRDBrI2MOqgBkkYAYJmEECZpDAXwAAAP//O5eI1wAAAAZJREFUAwCmoNQzXZ4R2gAAAABJRU5ErkJggg==",
	soft_box = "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", -- a white box with very soft edges
	cam_flash = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAEmklEQVR4nOycS0gWURTHjxW97CFuDMpHT8oiLbByU0G0KIKKXhszkYiiB5W0yChIkbDILCNaWImhtQiLqEW1CCtQc6GbomgjaZLQy7IXFV//w/dFMp5vZmDuzL3wzQ8Ox++eO6//nDtz750Zh1GILcMoxJZQIAdCgRwIBXIgFMiBEWQgkUhkEtwGip7Am0lJST2kiSQyDIiTAtcOmxEr+gbLg0jPSQMmNrFq+i8OMxa2ljRhVBND9qyA2yaExpEmjBEI4oyBq40T/kyaMCmDymFZcWIDpAkjBEL2LIDbb1OlnzShXSCIwzeKq7DhNtUSuokdgs11qJOYAiF7suCOu6iasBlUBxvlol7iCYTsKYZb5rK6NoG0DDUgThrcC1iKJfQBlmqtj2GGtiGRrqHGORoqDlNKhhF4E0P2rITbLISuwdqE8nekkUAzCOIkw10WQtwR3AObIMS0XX+YoJvYSdgUofwALjN8/TFOoMCaGLJnMdwuIdQMca7E/k5MgSAODyPqaehd8yesaNDvhM2go7BZQnkZsqdr0G9JIG0DVcZ3gZA9M+GOCKFnsEpLWUJmUL2wnQhsK7Lnj6U8sQRC9vBFeYkQqoE4HUK5NLW6BeuR1hGPr7AmrP8SKcC3LjwOajLcS1iyJfQGNhsHMCAs0wS3ntRwA9vYRB7xsx90kYaKw+yUxIkxntSxMXaSPOFLE8OO8ZlbI4T4rN6xWfQTqeMj7D15RHkGQZyJcDVCiK8Nex0Wv0XqOIGT8YM84kcGVcHShPIS7PBbuwURb4h1KqeROxbBVgnlnVjXKVKA0os0Dm4pXLMQasUO55NCsK3RFJ1TyrSEfsNyVD2qVpZB2OGRFJ1CtcI7XEjq4QzJFMorVT7HV9nEymBThfIK7PArUghORh7cbiHE23HzEMA1SpoYdjgXroO80Qo7CDFbyH5b3LR4mCJdp/KxfCspRNVd7Dx5h3vLbu5inKmSONWqxWE8ZxDOaDrca1JHBg60O862uGk9FUJdsGws950UoyKD+kntlMQXm1hdnPJiP8RhPAuEHePR9mpYNykA6xN708geblrZQqgWyzwkn1DdD+Jp1TEuq8+HnbWU9eBg04X15sB1CuvopejA1y7rPKG0J40dbXNbFwedKhT3CfU4y+tIZoef4jA6n81Lw5E+oewwLFcovw5x7pLPGC0Qsmc63DGhHo/SpY6ickzPoEbYSKHevthzNN8xViBkTwlFR+tWHkCcRgoIIwWCOBkUfanTCs9EFlGAmJpBDSR3F3hOqZcCRNt7N8gSvj1bn2LMgy0neWz3COK4feFKGToFigjFfDt/QkOF42FEtuUpbCBoaWKxlzclTpP8bKxUhziMrlfweGqjxWX1DoizkDSh6yKd5rIeT9cWkEZMF6hc13di/zBZIJ5WrSDNmCoQv/VRILz9ETimClQFcTrJAEwUqIvkF660YKJAhcieX2QIpgl0AeI8JoPQ1VGUhhn8bfwcm3eHtGDSN6vbTROH0fUxy23L7zMQ5x4ZiM7R/DqKforZDnHuk6EY968pTCP87y8OhAI5EArkQCiQA6FADvwFAAD//9Q03FUAAAAGSURBVAMANp8tjr9HxxYAAAAASUVORK5CYII=",
	cam_flash_off = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAFg0lEQVR4nOycXagWRRjH/8eiMiuPFhmU6bEPyqJPrCTpSFFURCV93YiFdJVeJFIXdhF58MJCs4jowkqKCiJO0E3UTZywUoSON0Up1aEkVPz+xC+O/8edV9d5n93ZfXfWGQ/7g4d535nZPTv/95nZmWd2zyg05DIKDbk0AjloBHLQCOSgEcjBuYiQ4eHhK5g8heQH/Lqrq2sTAtGFyKA43UzW0a41WQdo0yjS7whAjF1sBU6JI1xIewKBiKqL0XseYPK8UnQRAtGRB7Eht8EzPOdoJiszivcgEKUEYiN6aBv5cZDpBto18EcfbXJG2T4EoqwHpceH62irfYjEc9zO5OWcKrsRiMICmbvL41a23I5/Ytn16BAeK9fwKe2cnGrxdzHeZncx+UYpmkAbqOBJr9BuctQJJlCpeRBFmMLkZySi2Gym9VLIDSgIzzeZyR+08x1V7+R5f0UASo1BvMi/mdyLRAwb6W5lPWkV3OIIZ8ddTKBIfzGZgWyRCg3crDOXSS+KcXZ0sTRGhNVIRLER8WYYMbVjpYtK1+q2inbQxtv1eZ5gS6KOlxoVPeldtIsjLEJkVFqLdSISvz/I5Fml/he0tUr+NgSk8mK1jEhMxzD5SKknE8H5tEuUsmDjj+BlNV9CpDdpVyl1FvAcMv5EJ5C31byIRBFEJG3glu/SfcYrhw7w2I/N55HpQS0cnnQp2u+ah2gvpL6PbIEEh0g2i1l/KPVdEyjYQlWoJaJYUCQJmyy18ka+B7VIiXQ4o8o4tMd/Ru4gncFDtPMyyi5DcndLz7i10OpzrHMPirOf1s9zfggP1DaFZ6OuZPInbYyj6sllCY/p5+dZ8MNXPOczqEiduxofwC2OkJ4nXQx/PG1+pErUIhAvTH65x5Sib5EzmaQdgT920rajIt67GMUZi6Rr2UE1GRskni1elRUFkKhlN/zwKrvYW6hIHYP0cugRx4W84BPekzPjFnFEpE+QeICLu2iPKPnrfYgjePUgNvw+JgNK0Rpe8HSrbsfxJHP8BUhiSpOsoqO0W31tVXsbg3jBcjtfpRTJBc+xMz1EJsVDJin5S33u4/scpBfTepT8JbzgjdoBnYrEvGlM5inHyN95Ax7x0sXMVvQgqiEzbm1SeVp3M13rN9oUpe501lsDj/jyoPdQHRHnmJJve5J4qibOCt/iCJU9iBc+kcm/8MdW2uVKvnjSS7R+pWyINpUCHYRnfHjQbvgNSTyM7DHpy4xj5tYhjuAjJi2r7Udp/8EDPJ+MZVkDtzZvW8ljfkBN+J4H3c1kdMHqt9DesfI2sbETzbny5kkt/qfdwGP2oia8zqR5oWuL1qUAWnx6S+pceTHuFq/XKY4Q8hlFbTmyJf3F3No/RzZ9nh/iaiNqgUzj5yObws8CdErUAiHxnqyIZItaRYpWIDZ4IZLVus0hJa82kaIUiA29GslDnTbyMOf9qPjoTRli9aDPoE8XJKYkT7hVfj6pKMGeu2Ej5PZs72LcTJsJfW33I8XpTR1fKZ5UlJACDSvZEhWQRtvCyTJiqrULe0ZECtLFzMObGsug740tssURfD0OmEcQDzIbgb8UrD5IIe5wnK82Two1SE8oWE/CtbNdler0pNgF6isaX65LpJgFkrDqEpTAiCQ7K3ki9aAEsQokodfZbPAxlMRsEOR50jKUIFaBlrOh69EhxpNmon1tJ8yiF41DQWIUaIj2GipCkWT7W3ttQl4SLrJre4IYBZrDBnh5iCE1Jv1jsuRFmwUoQah5kOy/j1WK3mej5qEG5KU9E+8uRSiBtGWGvBt/IxsR7PVLjZjeen4xNnGEUGOQ/ebi2xTnO0RIyNX8k0hexVxHcb5HpET3rylio/nvLw4agRw0AjloBHLQCOTgOAAAAP//M4PUNgAAAAZJREFUAwAYqPM7ej5DnAAAAABJRU5ErkJggg==",
	cam_flip = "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",
	cam_filters = "iVBORw0KGgoAAAANSUhEUgAAAEgAAABICAYAAABV7bNHAAAHi0lEQVR4nOxbDcxWUxz/v8VbIpJSL9F8jJIVShnZojfVmGoWo3wMNbUljdYHS2irCPlsk5C0pkxCSh9iQunLV2NsVFJSveQj5aPX77d7Hr27/e9zzrnPuW9s97f9dp6dj/8993fPPfd//uc8dSRHUdSRHEWRC2RBLpAFuUAW5AJZkAtkQS6QBYfIfwDV1dWNkRwDNjZZVeDOsrKyKjnIKJODAAhyFJJLwT5gD/CIhKq/ggvAueB8CPaz1DJqVSAI0wTJKHAQeJj4YTf4BDihNkdWrQkEce5CMlr8hYnjN/BeiHS/1AJqRSCIMw3JjRIWUyDSYMkYmQoEYeoimQX2lWwwE7wWQlVLRsj6M/+0FBfnJ3CqRBN2a7ChYWuTx7JiE3M/cJpkiMxGEEbP7UgmJRR/A04An8XT/9Nip55Er+dI8MSEasNgZ7JkgEwEwk1VInlT9BE6A7zJJoxisxzJ8+BVSvE+sCtsvi2BEVwg3Eh9JJvApkrxcNzEJCkBsM+RNF4p2gqeAvu/S0BkMQfdKro440oVh4ANvpqaQBXgLRIYQUcQnu7hSDaATWJFi3Bj3SUgcK23kFwUy94GnhRyFIUeQb3kQHGI4RIeo5S8ZuBlEhChBeqq5K3EE/1EAgM2VyJZqxRdLAERWqBKJW+2ZAfNdlcJiGBzEOYErsh/UYqa4Wn/IBkA1zxBoi9mHOW+bkQSQo4g7cu1PStxCNj+ViJvPI5mEgghBTpWyauN+I12jaYSCCEjin8reQ3wGrSSKFq4R/ZHClMJB1tHGlsklyA7TRpHsAcfUqBtSh6dt8/jmbhR1p0HvgIuhWB/KG0LywtO/Iw8Xi76KNXwvQRCEKVxI6ciecCjCeeIgeAb4Ca0H2oWpQV79cxidzM4H7xZ3MUhJpo+lYySv2LoyFNIBkjp4FNnAIyj+lGwuZSOqRidA6UEpBYIwjRAshC8UMKhEPgKuQR6F+wBoXZLCqTqiNmVWAq2l/8H1kgUDtklnkg7By0WP3EoJtdo7SSKAs4VP/AL+DJ4NdjW2Frm0Z59XSgp4D2CMHpeQnJFQvEqiT69PZSywXiCU2rYaYRkmGHDBHv0zB8EJ9d8+mg7RKJ5Kg7uofEDcE6CvTmwc6V4wGsEma0bTRz6QCNw8Y5I+4PaUH4S7f+dr1CXHvAMKQ7anR4Tp4vo4tBeP9TlaOFKf59Spy/ajxAPOI8gGD4DyfqE4u7o2KIadYci0WLEe8HrUHe2qfcekvOlOOgnVZr6FJ9B+nKl3hDUe7xGH3pK5EZoOA11vxIH+Aj0IpL48ORT6o2LvabUZ15SbOYZ8HWJ5hUXMNh2DXh9Qvmr6EMvpQ+9zTXi9zkT9fuLA5wEwoXaIPlMKRqPC41OaMPo4nLwLNHB16duLG+L6VNFLP8vSfb6GRPqnBRFRD/owN6hFLVGmy/EAtc5SNsV5RbwhKQGuDjLOVmvSahSV8ljiEJb0yWJsxrsaQmxjpPoEEQcN4gDXAXSglDTbYtOlHPNdQE4R9zQEmzhWJc2O9vCKWaCn6UUOUUerQIZp7CdUuQUKUQH95pPK/ezNknp2EhbtEnbjm20vrY300BRuIwgbQ7Zhs69Ix4wX67TwbGyf0nhA7YZA7YqfAU9wB2Q+JEZ3ns7W0MXgbTg0zpJAdzYHvAe0f0kG3ag7X20IZ5AG35ttT5bA2su8aAsIoWNlDx6vwX/hjf0Yaxc207yQarIo4tAmkdaX0oDX5e4i7HFTOqc9yokPA5V8qxvkMsrpkUKSw2K77DYrHDshw80m9bIo4tAmpE25nBUWmg22yb8LmCrpITp65lpbLoI9LEc+NXhHlhHSQ9tp7Wmr1WZ0I+0oC8WD+7TIV1va2gVyETiPlCKKiU9Fil5NUMk3RzbuEJzdJe7RBldPWmtcwMwdNOeWF2g5DWHvT4gnUrtyzlfUsCcV9Li0osdmpckELd975QUwJPbjuRTpYhxnkeU/HVl6Q+RjxV9A8BpRDoJhM7xFftIKRqJJ9RJ0uExJY/rsOaOda0wATptJb8K97TKwYRXPIhCrFCK+PntgAtuFk/AJkMVZ1uqrYbtc8XfNg98MpKgOZjs7xoXO84hV3Me5wWliP7L2pQjyeXI3CDxhOkLQyGaOM+5ikP47mrw/OGXSj5d9hXo2BjxA9dkG4uUfw3+KB5AH+6WaKRrywhug98mHkizq3GyREO3UUIV3tTD4Pt4UmuV9gyf0C+5BBwqbngIXGJs7lJsMlDP2Da3q1sm2OBuC1+tDeKBtBuHDIEwIO6yZuIZnu8kci6PB4+W0sCwBUOzjBK2ELcAGz1mRh69nc1Stp45hHlY3DbJepk1acitZ4Y5uhvXwhupT3eYC3Iy5AnWEAel+Np2AM+T0pYVBbBP/MR3SisOEeRJmT/KTZQoEO4rOl8XbvTNKPxrB/bKjC0eGPeNHDA8w22lUbC3Q0pE6IPkx0l02In7UV0kOd5U8wDVkqQDl+YAVTdjr9gBKrZfZuzNg70tEghZ/1+MN1T4w27oI3jlxl5VpgdFJUdR5P+btyAXyIJcIAtygSzIBbIgF8iCXCALcoEsyAWy4B8AAAD//9wfv2YAAAAGSURBVAMAp20qRU8Ma5YAAAAASUVORK5CYII=",
	cam_timer = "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",
	beam = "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",
	bell_gear = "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",
	pencil_c17 = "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",
	gear_c17 = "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",
}

local B64LUT = {}
do
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do
		B64LUT[string.byte(chars, i)] = i - 1
	end
end

local function DecodeBase64(str)
	local out, n = {}, 0
	local acc, bits = 0, 0
	for i = 1, #str do
		local v = B64LUT[string.byte(str, i)]
		if v then
			acc = acc * 64 + v
			bits += 6
			if bits >= 8 then
				bits -= 8
				local p = 2 ^ bits
				local byte = math.floor(acc / p)
				acc = acc - byte * p
				n += 1
				out[n] = string.char(byte)
			end
		end
	end
	return table.concat(out)
end

-- writes the embedded PNGs to ColorOS17/Assets/CC (once; existing files are kept)
function BlurEngine.WriteIcons()
	pcall(function()
		if not isfolder("ColorOS17/Assets/CC") then
			makefolder("ColorOS17/Assets/CC")
		end
	end)
	for name, b64 in pairs(BlurEngine.Icons) do
		local path = "ColorOS17/Assets/CC/" .. name .. ".png"
		pcall(function()
			if not isfile(path) then
				writefile(path, DecodeBase64(b64))
				Asset(path, true)
			end
		end)
	end
end

local Glass = {}

-- Thin specular rim: brightest top-left and bottom-right, nearly clear elsewhere (like the real tiles)
local function AddContourGlow(stroke)
	if stroke:FindFirstChild("ContourGlow") then
		return
	end
	New("UIGradient", stroke, {
		Name = "ContourGlow", Rotation = 45,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.30),
			NumberSequenceKeypoint.new(0.22, 0.72),
			NumberSequenceKeypoint.new(0.50, 0.90),
			NumberSequenceKeypoint.new(0.78, 0.72),
			NumberSequenceKeypoint.new(1, 0.30),
		}),
	})
	stroke.Color = WHITE
	stroke.Transparency = 0
	stroke.Thickness = 1.2
end

-- Faint diagonal sheen plus a soft glow just inside the edge
local function AddAcrylicLayers(target, corner)
	local sheen = New("Frame", nil, {
		Name = "GlassSheen", BackgroundColor3 = WHITE, BackgroundTransparency = 0,
		Size = UDim2.new(1, 0, 1, 0), ZIndex = 0,
	})
	if corner then
		New("UICorner", sheen, { CornerRadius = corner.CornerRadius })
	end
	New("UIGradient", sheen, {
		Rotation = 45,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.88),
			NumberSequenceKeypoint.new(0.5, 0.97),
			NumberSequenceKeypoint.new(1, 0.93),
		}),
	})
	sheen.Parent = target

	local rim = New("Frame", nil, {
		Name = "GlassInnerRim", BackgroundTransparency = 1, Position = UDim2.new(0, 3, 0, 3),
		Size = UDim2.new(1, -6, 1, -6), ZIndex = 0,
	})
	if corner then
		New("UICorner", rim, {
			CornerRadius = UDim.new(corner.CornerRadius.Scale, math.max(corner.CornerRadius.Offset - 3, 0)),
		})
	end
	local st = Stroke(rim, WHITE, 3, 0)
	New("UIGradient", st, {
		Rotation = 45,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.82),
			NumberSequenceKeypoint.new(0.3, 0.95),
			NumberSequenceKeypoint.new(0.7, 0.95),
			NumberSequenceKeypoint.new(1, 0.84),
		}),
	})
	rim.Parent = target
end

local function BigEnough(sz)
	return (sz.X.Offset >= 44 or sz.X.Scale > 0.15) and (sz.Y.Offset >= 44 or sz.Y.Scale > 0.15)
end

function Glass.Attach(target)
	local corner = target:FindFirstChildOfClass("UICorner")
	local stroke = target:FindFirstChildOfClass("UIStroke")
	if stroke then
		pcall(AddContourGlow, stroke)
	end
	if BigEnough(target.Size) then
		pcall(AddAcrylicLayers, target, corner)
	end

end

function Glass.AutoApply(root)
	for _, d in ipairs(root:GetDescendants()) do
		local cls = d:IsA("Frame") or d:IsA("TextButton") or d:IsA("ImageButton") or d:IsA("CanvasGroup")
		if cls and string.sub(d.Name, 1, 5) ~= "Glass" then
			local c = d.BackgroundColor3
			local sz = d.Size
			local bigX = sz.X.Offset >= 28 or sz.X.Scale >= 0.2
			local bigY = sz.Y.Offset >= 28 or sz.Y.Scale >= 0.2
			local tr = d.BackgroundTransparency
			local stroke = d:FindFirstChildOfClass("UIStroke")
			local whiteGlass = tr >= 0.55 and tr <= 0.95 and c.R >= 0.9 and c.G >= 0.9 and c.B >= 0.9
			local strokedTile = stroke ~= nil and tr < 1 and stroke.Color.R >= 0.9 and stroke.Color.G >= 0.9
			if bigX and bigY and (whiteGlass or strokedTile) and d:FindFirstChildOfClass("UICorner") then
				Glass.Attach(d)
			end
		end
	end
end

return BlurEngine, Glass
end)()

--=====================================================================
-- QUICK SETTINGS
--=====================================================================

function ControlCenter.Build()
	-- [Video] A control that is off is dark glass, one that is on is blue with a white picture
	local TILE_BACK, TILE_CLEAR, TILE_ON = RGB(0, 0, 0), 0.62, RGB(35, 123, 251)
	-- Fixed full-screen overlay: it never moves, so the backdrop always lines up with the phone screen
	local Root = New("Frame", Display, {
		Name = "LiquidControlCenter", Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1, ZIndex = 50, Visible = false,
	})
	ControlCenter.Root = Root

	-- Real-time blur stack. The BlurEngine builds the blur levels from the wallpaper at runtime
	-- (cached in ColorOS17/Cache/Blur). The levels cross-fade continuously with the pull progress,
	-- and two "progressive blur" bands (strongest level) fade in under the status bar and nav bar.
	local BlurLayers = {}
	local BlurEdges = {}
	do
		local function MakeBlurLayer(name)
			local layer = New("ImageLabel", Root, {
				Name = name, Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
				BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Stretch, ImageTransparency = 1,
				ZIndex = 50,
			})
			return layer
		end
		for li = 1, BlurEngine.BaseLevels do
			BlurLayers[li] = MakeBlurLayer("BlurLevel" .. li)
		end
		local top = MakeBlurLayer("ProgressiveBlurTop")
		New("UIGradient", top, {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.10, 0.25),
				NumberSequenceKeypoint.new(0.28, 1),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
		local bottom = MakeBlurLayer("ProgressiveBlurBottom")
		New("UIGradient", bottom, {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.72, 1),
				NumberSequenceKeypoint.new(0.90, 0.25),
				NumberSequenceKeypoint.new(1, 0),
			}),
		})
		BlurEdges[1], BlurEdges[2] = top, bottom

		BlurEngine.Request(338 / 739)
	end

	-- Soft dark tint that deepens with the pull (keeps white controls readable)
	local Tint = New("Frame", Root, {
		Name = "BackdropTint", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(12, 8, 18),
		BackgroundTransparency = 1, ZIndex = 51,
	})

	-- Catches drags that start on empty space (swipe up to close)
	local PullCatcher = New("TextButton", Root, {
		Name = "PullCatcher", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 52,
	})

	-- Roblox cannot blur an open app, so this lies over it instead: the colour of its page with a soft spot for everything on it
	local AppBlur = New("CanvasGroup", Root, {
		Name = "AppBlur", Size = UDim2.new(1, 0, 1, 0), GroupTransparency = 1, ZIndex = 50, Visible = false,
	})
	local spots = {}
	local function BlurApp()
		local list, paper, clear = ApplicationsManager.Spots(80)
		AppBlur.BackgroundColor3, AppBlur.BackgroundTransparency = paper, clear
		for index = 1, math.max(#list, #spots) do
			local spot = list[index]
			local part = spots[index]
			if spot and not part then
				part = New("ImageLabel", AppBlur, {
					Name = "Spot", BackgroundTransparency = 1, Image = Asset("CC/soft_box.png"), ScaleType = Enum.ScaleType.Slice,
					SliceCenter = Rect.new(31, 31, 33, 33), SliceScale = 0.45,
				})
				spots[index] = part
			end
			part.Visible = spot ~= nil
			if spot then
				part.Position = UDim2.new(0, spot.X - 11, 0, spot.Y - 11)
				part.Size = UDim2.new(0, spot.Width + 22, 0, spot.Height + 22)
				part.ImageColor3, part.ImageTransparency = spot.Color, spot.Clear
			end
		end
		return paper.R * 0.3 + paper.G * 0.59 + paper.B * 0.11 -- how bright the page is
	end

	-- Moving content layer. It stays where it is; the rows in it come down one after another.
	local Modal = New("CanvasGroup", Root, {
		Name = "ControlCenterContent", Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 53,
	})

	-- Everything above the round tiles. It scrolls out of the way while you choose new tiles.
	local Top = New("Frame", Modal, {
		Name = "TopControls", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 53,
	})
	-- [Video] A row starts higher up, narrower and faint. The lower its place, the later it starts and the further it comes down;
	-- pulled past the end, the lower ones go further too.
	local Rows = {} -- Tiles and Edit are set further down
	function Rows.Clearing() -- how much of the panel is left while a window grows out of a tile
		return 1 - math.clamp((Rows.Window or 0) / Motion.TilesGone, 0, 1)
	end
	local PLACE_1, PLACE_LAST = 37, 586 -- the first and the last row
	local pulled = 0
	-- The change from one panel to the other. Mode: "Slide" = sideways, "Pull" = out of the top edge, nil = none.
	-- Its spring goes from 0 (From) to 1 (Into).
	local Swap = { Mode = nil, From = "Alerts", Into = "Quick", Scale = New("UIScale", Modal, {}) }
	function Swap.View(name, p) -- how far this panel is pulled out, how far it is to the side, how much of it is seen
		if not Swap.Mode then
			return p, 0, name == ControlCenter.Panel and 1 or 0
		end
		local q, slide = Swap.Spring.Value, Swap.Mode == "Slide"
		if name ~= Swap.Into then
			return p, 0, 1 - math.clamp(q / (slide and 0.45 or 0.15), 0, 1)
		elseif slide then
			return p, (name == "Quick" and 1 or -1) * (1 - q) * SCREEN_W, 1
		end
		return p * math.max(q, 0), 0, 1
	end
	function Swap.Put(group, scale, x, y, seen) -- moves a whole panel and makes it smaller around its middle
		local size = Lerp(Motion.PanelLeaves, 1, seen)
		scale.Scale = size
		group.Position = UDim2.new(x / SCREEN_W + (1 - size) / 2, 0, y / SCREEN_H + (1 - size) / 4, 0)
		return size
	end
	local function RowAt(y) -- y: where the row belongs. Returns how far it is from there, and how far it is on its way (0 to 1)
		local low = (y - PLACE_1) / (PLACE_LAST - PLACE_1)
		if pulled > 1 then
			return (pulled - 1) * (Motion.RowOver + low * Motion.RowSpread), 1
		end
		local lag = Motion.RowLag * math.clamp(low, 0, 1)
		local way = math.clamp((pulled - lag) / (1 - lag), 0, 1)
		return -(1 - way) * (Motion.RowRise + (y - PLACE_1) * Motion.RowSqueeze), way
	end
	local function PlaceRow(row)
		local away, way = RowAt(row.Y)
		row.Frame.Position = UDim2.new(0.5, 0, (row.Y - row.Rim - (row.Lift or 0) + away) / SCREEN_H, 0)
		row.Frame.GroupTransparency = 1 - math.clamp(way / 0.6, 0, 1)
		row.Scale.Scale = Lerp(Motion.RowSize, 1, way)
	end
	local function Row(name, y, height, parent, rim)
		local frame = New("CanvasGroup", parent, {
			Name = name, Size = UDim2.new(1, 0, 0, height + 2 * rim), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, ZIndex = 53,
		})
		local row = { Frame = frame, Scale = New("UIScale", frame, {}), Y = y, Rim = rim }
		Rows[#Rows + 1] = row
		PlaceRow(row)
		return frame, row
	end
	local StopEditing -- set further down
	local ShowShade -- set further down
	local behind, darkest = nil, 0 -- what is blurred behind the panel ("Home", "App" or "Paper"), and how dark it gets

	BlurEngine.WriteIcons()

	local function GetIcon(name)
		local cast = name == "cast" and Asset("Media/fc_cast.png") or ""
		return cast ~= "" and cast or Glyph(name)
	end

	-- Closes the panel while the app grows out of the button that was tapped
	function ControlCenter.OpenFrom(button, app)
		local size = button.AbsoluteSize / PhoneScale
		local at = (button.AbsolutePosition - Display.AbsolutePosition) / PhoneScale + size / 2
		ControlCenter.SetOpen(false)
		Chassis2D.UnlockToHomeScreen()
		ApplicationsManager.OpenOver(app, at, math.min(size.X, size.Y))
	end

	-- Pull progress driver: 0 = closed, 1 = fully open (spring settles it, finger drives it directly)
	local function ApplyCCProgress(p)
		p = math.max(p, 0)
		local seenBehind = 1 - (Rows.Clear or 0) -- while you hold the brightness bar you look through the panel
		local whole = math.min(p, 1) * seenBehind -- above 1 it is pulled past its end
		-- above the tiles while the panel moves, so it can be caught anywhere; below them once it is open
		PullCatcher.ZIndex = (p < 0.98 or Swap.Mode) and 60 or 52
		Root.Visible = p > 0.002
		if ApplicationsManager.Lower and (not Root.Visible or ControlCenter.Spring.Target > 0) then
			ApplicationsManager.Lower()
		end
		if not Root.Visible and StopEditing then
			StopEditing(true)
			Rows.CloseWindow(true)
		elseif Rows.PlaceWindow then
			Rows.PlaceWindow(p)
		end

		-- What is behind it gets blurred: the home screen itself, a stand-in for the open app, or else the wallpaper.
		-- Best of all are pictures of the screen that were blurred pixel by pixel, if they are ready.
		-- That is decided when the pull starts.
		if not Root.Visible then
			behind, whole = nil, 0
			Swap.Mode = nil
		elseif not behind then
			local route = State:Get("Session.Route")
			local light = Chassis2D.TakePixels and Chassis2D.TakePixels()
			behind = light and "Pixels" or route == "Home" and Chassis2D.ShadeHome and "Home" or route == "App" and ApplicationsManager.Current and "App" or "Paper"
			darkest = Motion.ShadeDark
			if route == "App" and behind ~= "Paper" then
				darkest = Lerp(Motion.ShadeDark, Motion.ShadeDarkest, light or BlurApp())
			end
		end
		if Chassis2D.ShowPixels then
			Chassis2D.ShowPixels(behind == "Pixels" and whole or nil)
		end
		if Chassis2D.LensBlur then -- the camera looks into the game, and that is the one thing Roblox can blur
			Chassis2D.LensBlur(behind == "App" and State:Get("Display.RealBlur") and whole * Motion.PixelLens or 0)
		end
		if Chassis2D.ShadeHome then
			Chassis2D.ShadeHome(behind == "Home" and whole or 0)
		end
		AppBlur.Visible = behind == "App"
		local paper = behind == "Paper" and whole or 0
		for li, layer in ipairs(BlurLayers) do
			layer.ImageTransparency = 1 - math.clamp(paper * #BlurLayers - (li - 1), 0, 1)
		end
		-- progressive blur: the strongest level blooms under the status bar / nav bar late in the pull
		local edge = math.clamp((paper - 0.35) / 0.65, 0, 1)
		BlurEdges[1].ImageTransparency = 1 - edge
		BlurEdges[2].ImageTransparency = 1 - edge
		-- ColorOS 17: the background dims first, the panel follows
		local dim = math.clamp(whole / 0.45, 0, 1)
		dim = dim * dim * (3 - 2 * dim)
		Tint.BackgroundTransparency = 1 - darkest * dim

		local shift, seen
		pulled, shift, seen = Swap.View("Quick", p)
		Modal.Visible = seen > 0 and Rows.Clearing() > 0
		if not Modal.Visible then
			Modal.GroupTransparency = 1
		else
			local open = math.min(pulled, 1)
			local shown = Rows.Editing and math.clamp((open - 0.22) / 0.60, 0, 1) or math.clamp(open / 0.08, 0, 1)
			Modal.GroupTransparency = 1 - shown * seen * seenBehind * Rows.Clearing()
			Swap.Put(Modal, Swap.Scale, shift, 0, seen)
			for _, row in ipairs(Rows) do
				PlaceRow(row)
			end
			if Rows.Tiles then
				Rows.Tiles()
			end
		end
		if ApplicationsManager.Melt then
			ApplicationsManager.Melt(whole)
		end
		ShowShade(p * seenBehind)
		-- While you hold the brightness bar it goes without the copies: that many layers at once make phones drop whole frames
		local copies = (Rows.Clear or 0) <= 0.001 and behind == "App"
		if Chassis2D.Haze(copies, whole) then
			local ends = Motion.HazeEnds
			AppBlur.GroupTransparency = 1 - math.clamp((whole - ends[1]) / (ends[2] - ends[1]), 0, 1)
		else
			AppBlur.GroupTransparency = 1 - math.clamp(whole / 0.5, 0, 1)
		end
	end

	-- NOTIFICATIONS: the panel for the left half of the top edge. Same background and same spring, other contents:
	-- the time and the live alerts as cards. The small time of the status bar moves down and grows into the big one.
	-- The signs on the right of the status bar come down too, for both panels.
	do
		local Panel = New("CanvasGroup", Root, {
			Name = "NotificationContent", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 53,
			Visible = false,
		})
		local PanelScale = New("UIScale", Panel, {})
		-- the first line belongs to both panels: it stays while they change
		local FirstLine = New("CanvasGroup", Root, {
			Name = "ShadeFirstLine", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 54,
		})
		local Carrier = New("TextLabel", FirstLine, {
			Name = "ShadeCarrier", Size = UDim2.new(0, 130, 0, 20), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1,
			Text = "OPPO Mobile", TextColor3 = WHITE, TextTransparency = 1, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
			Weight = "Medium", ZIndex = 54,
		})
		local PaintSigns, Signs = StatusIcons(FirstLine, UDim2.new(0, 0, 0, 0))
		Signs.Name, Signs.ZIndex, Signs.Visible = "ShadeStatus", 55, false
		local Date = New("TextLabel", Panel, {
			Name = "ShadeDate", Size = UDim2.new(0, 130, 0, 20), Position = UDim2.new(0, 94, 0, 82), BackgroundTransparency = 1,
			Text = "", TextColor3 = WHITE, TextTransparency = 0.08, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left,
			Weight = "Medium",
		})
		local Bell = New("TextButton", Panel, {
			Name = "ShadeBell", Size = UDim2.new(0, 36, 0, 36), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 301.4, 0, 93),
			BackgroundTransparency = 1, Text = "",
		})
		New("ImageLabel", Bell, {
			Name = "Picture", Size = UDim2.new(0, 21, 0, 21), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundTransparency = 1, Image = GetIcon("bell_gear"), ImageColor3 = WHITE,
		})
		OnClick(Bell, function()
			ControlCenter.OpenFrom(Bell, "Settings")
		end)
		local HomeBar = New("Frame", Root, { -- one for both panels
			Name = "HomeBar", Size = UDim2.new(0, 111.9, 0, 3.5), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -7.2),
			BackgroundColor3 = WHITE, BackgroundTransparency = 1, ZIndex = 54,
		})
		Round(HomeBar)
		local Clock = New("TextLabel", Root, {
			Name = "ShadeClock", Size = UDim2.new(0, 110, 0, 34), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1, Text = "",
			TextColor3 = WHITE, TextSize = 27, TextXAlignment = Enum.TextXAlignment.Left, Weight = "SemiBold", ZIndex = 54, Visible = false,
		})
		local ClockScale = New("UIScale", Clock, {})
		-- quick settings have the time at the size it has in the status bar
		local QuickClock = New("TextLabel", Root, {
			Name = "QuickClock", Size = UDim2.new(0, 60, 0, 20), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1, Text = "",
			TextColor3 = WHITE, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Weight = "SemiBold", ZIndex = 54, Visible = false,
		})
		EverySecond(function()
			Clock.Text = TimeText()
			Date.Text = os.date("%a, %b ") .. tonumber(os.date("%d"))
			QuickClock.Text = Clock.Text
			if Rows.Date then
				Rows.Date.Text = Date.Text
			end
		end)

		local showing, from = false, WHITE
		function ShowShade(p)
			if p <= 0.002 then
				p = 0
			end
			if p == 0 and not showing then
				return
			end
			local route = State:Get("Session.Route")
			if showing ~= (p > 0) then
				showing = p > 0
				from = StatusClocks[route == "App" and 2 or 1].TextColor3
				for _, clock in ipairs(StatusClocks) do
					clock.TextTransparency = showing and 1 or SOFT -- this panel's clock takes over from it
				end
				for _, signs in ipairs(StatusClocks.Signs) do
					signs.Visible = not showing
				end
			end
			local color = from:Lerp(WHITE, math.clamp(p * 3, 0, 1))

			-- the first line: carrier and signs. quick: 0 = as in the notifications, 1 = as in quick settings
			local quick = ControlCenter.Panel == "Quick" and 1 or 0
			if Swap.Mode then
				quick = math.clamp(Swap.Spring.Value, 0, 1)
				quick = Swap.Into == "Quick" and quick or 1 - quick
			end
			-- a message or an open window takes the place of these lines
			local lines = Lerp(1, math.min(Rows.Clearing(), 1 - math.clamp((Rows.Note or 0) * 2, 0, 1)), quick)
			FirstLine.GroupTransparency = 1 - lines
			local over = math.max(p - 1, 0) * Motion.RowOver
			Signs.Visible = showing and not Rows.Editing
			Carrier.Visible = Signs.Visible
			HomeBar.BackgroundTransparency = Lerp(1, 0.35, math.clamp((p - 0.22) / 0.6, 0, 1))
			PaintSigns(color)
			Signs.Position = UDim2.new(Lerp(248.2, Lerp(249.5, 239.5, quick), p) / SCREEN_W, 0, Lerp(20.2, Lerp(50.7, 41.1, quick), p) / SCREEN_H, 0)
			Carrier.Position = UDim2.new(Lerp(20.7, 32.6, quick) / SCREEN_W, 0, (Lerp(57.3, 46.7, quick) + over) / SCREEN_H, 0)
			-- it comes once the time has passed it
			Carrier.TextTransparency = Lerp(1, 0.08, math.clamp((p - Lerp(0.86, 0.55, quick)) / Lerp(0.14, 0.35, quick), 0, 1))

			-- notifications
			local open, shift, seen = Swap.View("Alerts", p)
			local fade = math.clamp((math.min(open, 1) - 0.22) / 0.60, 0, 1)
			local shown = showing and seen > 0
			Panel.Visible, Clock.Visible = shown, shown
			if shown then
				Panel.GroupTransparency = 1 - fade * seen
				local size = Swap.Put(Panel, PanelScale, shift, (open - 1) * (open > 1 and 60 or 24), seen)
				ClockScale.Scale = Lerp(14 / 27, 1, math.min(open, 1)) * size
				Clock.TextColor3 = color
				Clock.Position = UDim2.new((Lerp(22.4, 22.5, open) + shift) / SCREEN_W, 0, Lerp(Swap.Mode == "Pull" and 74 or 25.8, 87.3, open) / SCREEN_H, 0)
				-- the lock screen has no small time, and neither has the other panel at that place
				local clear = (route == "Lock" or Swap.Mode == "Pull") and 1 - fade or Lerp(SOFT, 0.05, math.min(open, 1))
				Clock.TextTransparency = 1 - (1 - clear) * seen
			end
			FluidCloud.InPanel(shown and math.max(fade, 0.001) or 0, math.max(open - 1, 0) * 60, shift, seen)

			-- quick settings: the time comes down to the second line, the date and the buttons fade in beside it
			open, shift, seen = Swap.View("Quick", p)
			shown = showing and seen > 0 and not Rows.Editing
			QuickClock.Visible = shown
			if shown then
				local x, y = Lerp(22.4, 32.6, math.min(open, 1)), Lerp(25.8, 88.7, math.min(open, 1)) + math.max(open - 1, 0) * Motion.RowOver
				local beside = math.clamp((open - 0.4) / 0.4, 0, 1)
				local size = Lerp(Motion.PanelLeaves, 1, seen)
				QuickClock.TextColor3 = color
				QuickClock.Position = UDim2.new((x + shift + (1 - size) * (SCREEN_W / 2 - x)) / SCREEN_W, 0, y / SCREEN_H, 0)
				local clear = (route == "Lock" or Swap.Mode == "Pull") and 1 - beside or Lerp(SOFT, 0.05, math.min(open, 1))
				QuickClock.TextTransparency = 1 - (1 - clear) * seen * lines
				Rows.Header.Frame.Position = UDim2.new(0.5, 0, (y - 16 - Rows.Header.Rim) / SCREEN_H, 0)
				Rows.Header.Frame.GroupTransparency = 1 - beside * lines
				Rows.Header.Scale.Scale = 1
			end
		end
	end

	Swap.Spring = Spring.new(1, Motion.PanelSwap, function()
		if Swap.Mode then
			ApplyCCProgress(ControlCenter.Spring.Value)
		end
	end, function()
		Swap.Mode = nil
		ApplyCCProgress(ControlCenter.Spring.Value)
	end)
	function Swap.Start(into, mode)
		if Swap.Mode then
			if into ~= Swap.Into then -- the other way: the same picture, seen from the other side
				Swap.Spring:SnapTo(1 - math.clamp(Swap.Spring.Value, 0, 1))
			end
		else
			Swap.Spring:SnapTo(0)
		end
		Swap.Mode, Swap.Into, Swap.From = mode, into, into == "Quick" and "Alerts" or "Quick"
	end
	function Swap.End(open, moved) -- goes on to the new panel, or back
		ControlCenter.Panel = open and Swap.Into or Swap.From
		Swap.Spring:Release(open and 1 or 0, moved)
	end
	ControlCenter.Swap = Swap

	local CCSpring = Spring.new(0, Motion.QuickSettings, ApplyCCProgress)
	ControlCenter.Spring = CCSpring

	-- Bottom Home Gesture Dismissal Bar (Swipe up or click to close)
	local DismissZone = New("TextButton", Modal, {
		Name = "CC_DismissZone", Size = UDim2.new(1, 0, 0, 48), Position = UDim2.new(0, 0, 1, -48),
		BackgroundTransparency = 1, Text = "", ZIndex = 65,
	})

	--=================================================================
	-- UNIFIED 4-COLUMN GRID SPECIFICATIONS (Calibrated to 338px Screen):
	-- Total Content Width: 306px (Left=16, Right=16)
	-- Spacing Between Columns: 10px
	-- Col 1: Left = 16, Width = 69, Center = 50.5
	-- Col 2: Left = 95, Width = 69, Center = 129.5
	-- Col 3: Left = 174, Width = 69, Center = 208.5
	-- Col 4: Left = 253, Width = 69, Center = 287.5
	-- Capsule Width (Span 2 Cols): 148px
	-- Slider Width (1 Col): 69px
	-- Quick Toggle Button Size: 50x50 round
	--=================================================================

	--=================================================================
	-- 1. SECOND LINE (the first one, carrier and signs, belongs to both panels): time, date, and three buttons
	--=================================================================
	function ControlCenter.IsEditing()
		return Rows.Editing == true
	end
	local rowFrame
	rowFrame, Rows.Header = Row("RowHeader", 72.7, 32, Top, 4)
	local HeaderFrame = New("Frame", rowFrame, {
		Name = "HeaderFrame", Size = UDim2.new(1, 0, 0, 32), Position = UDim2.new(0, 0, 0, 4), BackgroundTransparency = 1, ZIndex = 52,
	})
	Rows.Date = New("TextLabel", HeaderFrame, {
		Name = "QuickDate", Size = UDim2.new(0, 110, 0, 20), Position = UDim2.new(0, 74.4, 0.5, -10), BackgroundTransparency = 1, Text = "",
		TextColor3 = WHITE, TextTransparency = 0.05, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Weight = "SemiBold",
	})
	local function HeaderButton(name, x)
		local button = New("TextButton", HeaderFrame, {
			Name = name, Size = UDim2.new(0, 29.6, 0, 29.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x, 0.5, 0),
			BackgroundColor3 = TILE_BACK, BackgroundTransparency = TILE_CLEAR, Text = "", AutoButtonColor = false, ZIndex = 53,
		})
		Round(button)
		Stroke(button, WHITE, 1, 0.85)
		Pressable(button, button)
		return button
	end
	local EditBtn, SettingsBtn, MoreBtn = HeaderButton("EditButton", 207.5), HeaderButton("SettingsButton", 249), HeaderButton("MoreButton", 290.6)
	for button, picture in pairs({ [EditBtn] = { "pencil_c17", 13.5 }, [SettingsBtn] = { "gear_c17", 19 } }) do
		New("ImageLabel", button, {
			Name = "Picture", Size = UDim2.new(0, picture[2], 0, picture[2]), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Image = GetIcon(picture[1]), ImageColor3 = WHITE, ZIndex = 54,
		})
	end
	for dot = -1, 1 do
		Round(New("Frame", MoreBtn, {
			Name = "Dot", Size = UDim2.new(0, 2.7, 0, 2.7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, dot * 5.6),
			BackgroundColor3 = WHITE, ZIndex = 54,
		}))
	end

	--=================================================================
	-- 2. ROW 1: DUAL NETWORK CAPSULES (WLAN & Bluetooth, Y = 92, H = 52)
	--=================================================================
	-- Fades a circle and its picture from off to on and back
	function Rows.Lit(back, icon, color, clear)
		local spring = Spring.new(0, Motion.TileLit, function(p)
			back.BackgroundColor3 = color:Lerp(TILE_ON, math.clamp(p, 0, 1))
			back.BackgroundTransparency = Lerp(clear, 0, p)
			icon.ImageTransparency = 0.3 * math.sin(math.clamp(p, 0, 1) * math.pi)
		end)
		return function(on)
			if Root.Visible then
				spring:SetTarget(on and 1 or 0)
			else
				spring:SnapTo(on and 1 or 0)
			end
		end
	end
	-- The little show a picture gives when it is tapped. Turn = once around, Draw = drawn from the bottom to the top,
	-- Cut = drawn from left to right, Moon = gone and back, Swing and Shake = like a bell and a phone that rings
	function Rows.Player(icon, kind)
		local veil = (kind == "Draw" or kind == "Cut" or kind == "Moon") and New("UIGradient", icon, {
			Name = "Veil", Rotation = kind == "Draw" and -90 or 0, Enabled = false,
		})
		local spring = Spring.new(1, Motion.TilePlay, function(p)
			local rest = p >= 1
			if veil then
				veil.Enabled = not rest
				local edge = kind == "Moon" and math.abs(2 * p - 1) or p
				edge = math.clamp(edge, 0.01, 0.89)
				if not rest then
					veil.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(edge, 0),
						NumberSequenceKeypoint.new(edge + 0.1, 1), NumberSequenceKeypoint.new(1, 1),
					})
				end
			elseif kind == "Turn" then
				icon.Rotation = rest and 0 or 360 * p
			else
				icon.Rotation = rest and 0 or (kind == "Swing" and 24 or 14) * math.sin(p * math.pi * (kind == "Swing" and 4 or 8)) * (1 - p)
			end
		end)
		return function()
			if Root.Visible then
				spring:SnapTo(0)
				spring:SetTarget(1)
			end
		end
	end

	-- Wi-Fi and Bluetooth. The circle switches, the rest opens a window.
	rowFrame = Row("RowNetwork", 125, 57, Top, 4)
	for index, net in ipairs({
		{ Name = "Wi-Fi", Id = "WLAN", Path = "System.WiFi", Icon = "wifi", Line = "Connected" },
		{ Name = "Bluetooth", Id = "Bluetooth", Path = "System.Bluetooth", Icon = "bluetooth", Line = "On" },
	}) do
		local tile = New("TextButton", rowFrame, {
			Name = "Tile_" .. net.Id, Size = UDim2.new(0, 128, 0, 57), Position = UDim2.new(0, index == 1 and 34 or 176, 0, 4),
			BackgroundColor3 = TILE_BACK, BackgroundTransparency = TILE_CLEAR, Text = "", AutoButtonColor = false, ZIndex = 53,
		})
		Round(tile, 24)
		Stroke(tile, WHITE, 1, 0.85)
		local circle = New("TextButton", tile, {
			Name = net.Id .. "Toggle", Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0, 9, 0.5, -20), Text = "", AutoButtonColor = false,
			ZIndex = 54,
		})
		Round(circle)
		Pressable(circle, circle)
		local icon = New("ImageLabel", circle, {
			Name = "Icon", Size = UDim2.new(0, 22, 0, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundTransparency = 1, Image = GetIcon(net.Icon), ImageColor3 = WHITE, ZIndex = 54,
		})
		local title = New("TextLabel", tile, {
			Name = "Title", Size = UDim2.new(1, -62, 0, 16), Position = UDim2.new(0, 56, 0, 20.5), BackgroundTransparency = 1, Text = net.Name,
			TextColor3 = WHITE, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Weight = "Medium",
		})
		local line = New("TextLabel", tile, {
			Name = "Line", Size = UDim2.new(1, -62, 0, 14), Position = UDim2.new(0, 56, 0, 30), BackgroundTransparency = 1, Text = net.Line,
			TextColor3 = RGB(190, 190, 196), TextTransparency = 1, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, Weight = "Medium",
		})
		local lineSpring = Spring.new(0, Motion.TileLit, function(p)
			title.Position = UDim2.new(0, 56, Lerp(20.5, 12.5, p) / 57, 0)
			line.TextTransparency = 1 - math.clamp(p, 0, 1)
		end)
		local lit, play = Rows.Lit(circle, icon, WHITE, 0.9), Rows.Player(icon, "Draw")
		State:Bind(net.Path, function(on)
			lit(on)
			lineSpring:SetTarget(on and 1 or 0)
			if on then
				play()
			end
		end)
		OnClick(circle, function() Rows.Flip(net.Name) end)
		OnClick(tile, function() Rows.OpenWindow(net.Name, tile) end)
	end

	--=================================================================
	-- 3. ROWS 2 & 3: MEDIA CARD (Left) & DUAL SLIDERS (Right) (Y = 154, H = 140)
	--=================================================================
	-- Media Player Card (Spans Col 1 & 2: Left = 16, Width = 148, Height = 140)
	rowFrame = Row("RowMedia", 196, 127, Top, 4)
	local MediaCard = New("Frame", rowFrame, {
		Name = "MediaCard", Size = UDim2.new(0, 128, 0, 127), Position = UDim2.new(0, 34, 0, 4),
		BackgroundColor3 = TILE_BACK, BackgroundTransparency = TILE_CLEAR, ZIndex = 53,
	})
	Round(MediaCard, 32)
	Stroke(MediaCard, WHITE, 1, 0.85)

	-- Album art thumbnail
	local MediaThumb = New("Frame", MediaCard, {
		Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0, 12, 0, 12),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.80, ClipsDescendants = true,
	})
	Round(MediaThumb, 12)

	-- Cast icon top right
	New("ImageLabel", MediaCard, {
		Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(1, -28, 0, 14), BackgroundTransparency = 1,
		Image = GetIcon("cast"), ImageColor3 = RGB(210, 205, 225),
	})

	-- Status text ("Not playing")
	local MediaTitle = New("TextLabel", MediaCard, {
		Size = UDim2.new(1, -24, 0, 20), Position = UDim2.new(0, 12, 0, 64), BackgroundTransparency = 1,
		Text = "Not playing", TextColor3 = RGB(240, 240, 248), TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left, Weight = "SemiBold",
	})

	-- Transport Controls Row
	local CtrlRow = New("Frame", MediaCard, {
		Size = UDim2.new(1, -24, 0, 28), Position = UDim2.new(0, 12, 1, -36), BackgroundTransparency = 1,
	})

	local PrevBtn = New("ImageButton", CtrlRow, {
		Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(0, 2, 0.5, -11), BackgroundTransparency = 1,
		Image = GetIcon("prev"), ImageColor3 = RGB(240, 240, 250),
	})

	local PlayBtn = New("ImageButton", CtrlRow, {
		Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(0.5, -13, 0.5, -13), BackgroundTransparency = 1,
		Image = GetIcon("play"), ImageColor3 = WHITE,
	})

	local NextBtn = New("ImageButton", CtrlRow, {
		Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(1, -24, 0.5, -11), BackgroundTransparency = 1,
		Image = GetIcon("next"), ImageColor3 = RGB(240, 240, 250),
	})

	-- Same player as the music pill
	OnClick(PlayBtn, FluidCloud.TogglePlay)
	OnClick(PrevBtn, function() FluidCloud.Skip(-1) end)
	OnClick(NextBtn, function() FluidCloud.Skip(1) end)
	FluidCloud.OnChange(function(track, playing)
		PlayBtn.Image = GetIcon(playing and "pause" or "play")
		MediaTitle.Text = playing and track.Title or "Not playing"
		BuildArtwork(FluidCloud.TrackIndex, MediaThumb, 14)
	end)

	-- RIGHT HALF: DUAL VERTICAL SLIDERS (Brightness in Col 3, Volume in Col 4)
	-- Sliders Group: Left = 174, Width = 148, Height = 140
	local SlidersGroup = New("Frame", rowFrame, {
		Name = "SlidersGroup", Size = UDim2.new(0, 128, 0, 127), Position = UDim2.new(0, 176, 0, 4),
		BackgroundTransparency = 1, ZIndex = 53,
	})

	-- 1. BRIGHTNESS SLIDER (Col 3: Left = 0, Width = 69, CornerRadius = 34)
	local BrightnessSlider = New("ImageButton", SlidersGroup, {
		Name = "BrightnessSlider", Size = UDim2.new(0, 57, 1, 0), Position = UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = TILE_BACK, BackgroundTransparency = TILE_CLEAR, AutoButtonColor = false,
		ClipsDescendants = true, ZIndex = 54,
	})
	Round(BrightnessSlider, 29)
	Stroke(BrightnessSlider, WHITE, 1, 0.85)

	State:Bind("Display.Brightness", FillSlider(BrightnessSlider, 29, {
		Icon = "sun", Stretch = true,
		OnChange = function(level) State:Set("Display.Brightness", math.max(level, 0.08)) end,
		OnHold = function(held) Rows.HoldBrightness(held) end,
	}))
	-- Held for a moment, everything but this bar clears away, so you see what you change. Its double stands in for it then.
	do
		local Mirror = New("CanvasGroup", Root, {
			Name = "BrightnessMirror", Size = UDim2.new(0, 57, 0, 127), BackgroundColor3 = RGB(60, 60, 66), BackgroundTransparency = 0.25,
			GroupTransparency = 1, ZIndex = 56, Visible = false,
		})
		Round(Mirror, 29)
		State:Bind("Display.Brightness", FillSlider(Mirror, 29, { Icon = "sun", Still = true }))
		local MirrorSpring = Spring.new(0, Motion.Mirror, function(p)
			Rows.Clear = p
			Mirror.Visible = p > 0.002
			Mirror.GroupTransparency = 1 - math.clamp(p * 3, 0, 1)
			local at = (BrightnessSlider.AbsolutePosition - Display.AbsolutePosition) / PhoneScale
			Mirror.Position = UDim2.new(at.X / SCREEN_W, 0, at.Y / SCREEN_H, 0)
			Mirror.Size = UDim2.new(0, BrightnessSlider.AbsoluteSize.X / PhoneScale, 0, BrightnessSlider.AbsoluteSize.Y / PhoneScale)
			ApplyCCProgress(ControlCenter.Spring.Value)
		end)
		local count = 0
		function Rows.HoldBrightness(held)
			count = count + 1
			local mine = count
			if not held then
				MirrorSpring:SetTarget(0)
				return
			end
			task.delay(Motion.MirrorWait, function()
				if Running and mine == count and ControlCenter.IsOpen then
					MirrorSpring:SetTarget(1)
				end
			end)
		end
	end

	-- 2. VOLUME SLIDER (Col 4: Left = 79, Width = 69, CornerRadius = 34)
	local VolumeSlider = New("ImageButton", SlidersGroup, {
		Name = "VolumeSlider", Size = UDim2.new(0, 57, 1, 0), Position = UDim2.new(0, 71, 0, 0),
		BackgroundColor3 = TILE_BACK, BackgroundTransparency = TILE_CLEAR, AutoButtonColor = false,
		ClipsDescendants = true, ZIndex = 54,
	})
	Round(VolumeSlider, 29)
	Stroke(VolumeSlider, WHITE, 1, 0.85)

	State:Bind("Audio.MediaVolume", FillSlider(VolumeSlider, 29, {
		Icon = "speaker", Stretch = true,
		OnChange = function(level) State:Set("Audio.MediaVolume", level) end,
	}))

	--=================================================================
	-- 4. ROW 3: SUB-CAPSULES (My Devices & 3-Way Sound Profile, Y = 304, H = 48)
	--=================================================================
	-- My Devices (Spans Col 1 & 2: Left = 16, Width = 148, Height = 48)
	rowFrame = Row("RowDevices", 337, 57, Top, 4)
	local DevicesBtn = New("TextButton", rowFrame, {
		Name = "Tile_MyDevices", Size = UDim2.new(0, 128, 0, 57), Position = UDim2.new(0, 34, 0, 4),
		BackgroundColor3 = TILE_BACK, BackgroundTransparency = TILE_CLEAR, Text = "", AutoButtonColor = false,
		ZIndex = 53,
	})
	Round(DevicesBtn, 29)
	Stroke(DevicesBtn, WHITE, 1, 0.85)

	New("ImageLabel", DevicesBtn, {
		Name = "Icon", Size = UDim2.new(0, 26.3, 0, 26.3), Position = UDim2.new(0, 13.4, 0.5, -13.15), BackgroundTransparency = 1,
		Image = GetIcon("mydevices"), ImageColor3 = WHITE,
	})

	New("TextLabel", DevicesBtn, {
		Name = "Title", Size = UDim2.new(1, -56, 0, 16), Position = UDim2.new(0, 51.7, 0, 11), BackgroundTransparency = 1,
		Text = "My Devices", TextColor3 = RGB(245, 245, 250), TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, Weight = "SemiBold",
	})

	New("TextLabel", DevicesBtn, {
		Size = UDim2.new(1, -56, 0, 14), Position = UDim2.new(0, 51.7, 0, 28), BackgroundTransparency = 1,
		Text = "Tap to add", TextColor3 = RGB(175, 170, 195), TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Left, Weight = "Medium",
	})

	OnClick(DevicesBtn, function() Toast("No other devices nearby") end)

	-- Ring, vibrate, silent. The blue circle can be dragged from one to the next.
	do
		local pill = New("TextButton", rowFrame, {
			Name = "Tile_SoundMode", Size = UDim2.new(0, 128, 0, 57), Position = UDim2.new(0, 176, 0, 4), Text = "", AutoButtonColor = false,
			BackgroundColor3 = TILE_BACK, BackgroundTransparency = TILE_CLEAR, ZIndex = 53,
		})
		Round(pill, 24)
		Stroke(pill, WHITE, 1, 0.85)
		local knob = New("Frame", pill, {
			Name = "SoundIndicator", Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0, 10, 0.5, -19), BackgroundColor3 = TILE_ON, ZIndex = 54,
		})
		Round(knob)
		local slots = {
			{ Icon = "bell", Show = "Swing", X = 10, Says = "Ring mode" }, { Icon = "vibrate", Show = "Shake", X = 47.5, Says = "Vibrate mode" },
			{ Icon = "silent", Show = "Cut", X = 85, Says = "Silent mode" },
		}
		local spring = Spring.new(10, Motion.Knob, function(x)
			knob.Position = UDim2.new(x / 128, 0, 0.5, -19)
			for _, slot in ipairs(slots) do
				if slot.Picture then -- the nearer the circle, the brighter and bigger
					local near = math.clamp(1 - math.abs(x - slot.X) / 30, 0, 1)
					slot.Picture.ImageColor3 = RGB(150, 150, 155):Lerp(WHITE, near)
					slot.Picture.Size = UDim2.new(Lerp(20, 25, near) / 38, 0, Lerp(20, 25, near) / 38, 0)
				end
			end
		end)
		local start = 10
		local touch = {
			Begin = function() start = spring:Catch() end,
			Move = function(delta) spring:Hold(math.clamp(start + delta.X, 10, 85)) end,
			End = function(moved)
				local mode = State:Get("Audio.SoundMode")
				if moved then
					mode = math.clamp(math.floor((spring:Aim(true) - 10) / 37.5 + 0.5), 0, 2) + 1
				end
				spring:Release(slots[mode].X, moved)
				State:Set("Audio.SoundMode", mode)
			end,
		}
		Drag(pill, touch)
		for index, slot in ipairs(slots) do
			local button = New("TextButton", pill, {
				Name = "SoundSlot" .. index, Size = UDim2.new(0, 38, 0, 38), Position = UDim2.new(0, slot.X, 0.5, -19), BackgroundTransparency = 1,
				Text = "", ZIndex = 56,
			})
			slot.Picture = New("ImageLabel", button, {
				Name = "SoundIcon" .. index, Size = UDim2.new(0, 20, 0, 20), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
				BackgroundTransparency = 1, Image = GetIcon(slot.Icon), ZIndex = 57,
			})
			slot.Play = Rows.Player(slot.Picture, slot.Show)
			Drag(button, touch)
			OnClick(button, function() State:Set("Audio.SoundMode", index) end)
		end
		spring:SnapTo(slots[State:Get("Audio.SoundMode")].X)
		State:Bind("Audio.SoundMode", function(mode)
			spring:SetTarget(slots[mode].X)
			slots[mode].Play()
			if Rows.Say then
				Rows.Say(slots[mode].Says)
			end
		end)
	end

	-- ROUND TILES. Every tile the phone knows, in the order of the "Tap a tile to add" screen.
	--   On = switched on the first time   Show = what its picture does when it is tapped   HasCaret = small arrows after the name
	--   Path = a real phone setting       Open = opens this app        Press = does this
	--   Once = a button, not a switch     Off = greyed out             OnTop = already one of the big controls above
	local TILE_LIST = {
		{ "Connection", {
			{ Name = "Wi-Fi", Path = "System.WiFi", Icon = "wifi", OnTop = true },
			{ Name = "Bluetooth", Path = "System.Bluetooth", Icon = "bluetooth", OnTop = true },
			{ Name = "Mobile data", HasCaret = true, Icon = "cellular", On = true },
			{ Name = "Airplane mode", Icon = "airplane" },
			{ Name = "Device controls", Icon = "devicecontrols", Off = true },
			{ Name = "OPPO Share", Show = "Draw", HasCaret = true, Icon = "share", On = true },
			{ Name = "Quick Share", Show = "Turn", Icon = "quickshare" },
			{ Name = "Personal hotspot", Show = "Draw", HasCaret = true, Icon = "hotspot" },
			{ Name = "NFC", Icon = "nfc" },
			{ Name = "Cast", Icon = "casttile", Once = true },
			{ Name = "Link to Windows", Icon = "windows" },
			{ Name = "Device Connect", Icon = "deviceconnect" },
		} },
		{ "Display", {
			{ Name = "Auto rotate", Show = "Turn", Icon = "rotate", On = true },
			{ Name = "Dark mode", Show = "Turn", Icon = "darkmode" },
			{ Name = "Eye Comfort", Icon = "eye" },
			{ Name = "Motion cues", Icon = "motioncues" },
		} },
		{ "Tools", {
			{ Name = "Calculator", Icon = "calculator", Open = "Calculator" },
			{ Name = "Camera permission", Icon = "camerablocked" },
			{ Name = "Cleanup", Icon = "cleanup", Once = true },
			{ Name = "Wireless debugging", Icon = "debugging" },
			{ Name = "AI VoiceScribe", Icon = "voicescribe", Once = true },
			{ Name = "Kids mode", Icon = "kids", Once = true },
			{ Name = "Assistive Ball", Icon = "assistiveball" },
			{ Name = "Speaker cleaner", Icon = "dust", Once = true },
			{ Name = "System boost", Icon = "boost", Once = true },
			{ Name = "Virus scan", Icon = "virus", Once = true },
			{ Name = "Clear Voice", Icon = "clearvoice" },
			{ Name = "Storage", Icon = "storage", Once = true },
			{ Name = "Focus", Icon = "focus" },
			{ Name = "Bedtime mode", Icon = "bedtime" },
			{ Name = "Song Search", Icon = "songsearch", Once = true },
			{ Name = "Select to Speak", Icon = "speak" },
			{ Name = "Security and privacy", Icon = "security", Once = true },
			{ Name = "One-Tap Search", Icon = "search", Once = true },
			{ Name = "High performance mode", Icon = "performance" },
			{ Name = "Bypass charging", Icon = "bypass", Off = true },
			{ Name = "Power saving mode", Show = "Cut", Icon = "battery" },
			{ Name = "Camera", Icon = "camera", Open = "Camera" },
			{ Name = "Air scroll", Icon = "airscroll" },
			{ Name = "App Lock", Icon = "applock" },
			{ Name = "Do Not Disturb", Show = "Moon", HasCaret = true, Icon = "moon" },
			{ Name = "Flashlight", HasCaret = true, Icon = "flashlight", Path = "System.Flashlight" },
			{ Name = "Digital assistant", Icon = "assistant", Once = true },
			{ Name = "Location", Icon = "location", On = true },
			{ Name = "Screen Lock", Icon = "lock", Press = function() Chassis2D.SetScreenAwake(false) end },
			{ Name = "Microphone permission", Icon = "micblocked" },
			{ Name = "Mute notifications", Icon = "mutenotif", OneLine = true },
			{ Name = "QR code", Icon = "qrcode", Once = true },
			{ Name = "Vibrate", Icon = "vibrate", OnTop = true },
			{ Name = "Screen recording", HasCaret = true, Icon = "record" },
			{ Name = "Screenshot", HasCaret = true, Icon = "screenshot" },
			{ Name = "Power off", Icon = "power", Press = function()
				State:Set("Power.IsPoweredOn", false)
				Chassis2D.SetScreenAwake(false)
			end },
			{ Name = "Super power saving mode", Icon = "superpower" },
			{ Name = "E-wallet", Icon = "wallet", Off = true },
		} },
		{ "App controls", {
			{ Name = "IR Remote", Icon = "irremote", Once = true },
			{ Name = "ChatGPT", Icon = "chatgpt", Once = true },
			{ Name = "Outdoor mode", Icon = "outdoor" },
		} },
	}
	-- What is on the pages the first time, 12 to a page
	local FIRST_TILES = {
		"Mobile data", "Flashlight", "Location", "Airplane mode",
		"Device controls", "E-wallet", "Auto rotate", "Do Not Disturb",
		"OPPO Share", "Quick Share", "Power saving mode", "Screenshot",

		"Screen recording", "Personal hotspot", "Speaker cleaner", "Calculator",
		"IR Remote", "ChatGPT", "NFC", "Cast",
		"Screen Lock", "Link to Windows", "QR code", "Eye Comfort",

		"Security and privacy", "AI VoiceScribe", "Cleanup", "Song Search",
		"Air scroll", "Bypass charging", "Motion cues", "Outdoor mode",
		"Super power saving mode", "Dark mode",
	}
	local TILE_X = { 62, 133, 204, 275 }
	local PER_PAGE, TILE_ROW, GRID_Y, GRID_H, GRID_LIFT = 12, 86.7, 413, 310, 329.7

	local INFO = {}
	for _, section in ipairs(TILE_LIST) do
		for _, tile in ipairs(section[2]) do
			INFO[tile.Name] = tile
		end
	end

	-- Saved order. Names that are unknown or there twice are left out.
	local toggles, order, isPlaced = State:Get("QuickSettings.Toggles"), {}, {}
	for _, list in ipairs({ State:Get("QuickSettings.Tiles"), FIRST_TILES }) do
		if #order == 0 then
			for _, name in ipairs(list) do
				if INFO[name] and not INFO[name].OnTop and not isPlaced[name] then
					isPlaced[name] = true
					order[#order + 1] = name
				end
			end
		end
	end

	-- Splits a long name over two lines: as many words as fit in "limit" letters, then the rest
	local function TwoLines(name, limit)
		if #name <= limit then
			return name
		end
		local cut
		for at in string.gmatch(name, "() ") do
			if not cut or at - 1 <= limit then
				cut = at
			end
		end
		return cut and string.sub(name, 1, cut - 1) .. "\n" .. string.sub(name, cut + 1) or name
	end

	local Grid, gridRow = Row("TileGrid", GRID_Y, GRID_H, Modal, 0)
	Grid.ZIndex = 54
	local TileSwipeArea = New("TextButton", Grid, {
		Name = "TileSwipeArea", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
	})
	local Strip = New("Frame", Grid, {
		Name = "TileStrip", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 2,
	})
	local DotRow = New("Frame", Grid, {
		Name = "TileDots", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 264), BackgroundTransparency = 1,
	})

	local tiles, dots, emptySlots = {}, {}, {}
	local editing, picked, firstShown, lastShown = false, nil, 0, 0

	local function PageCount()
		return math.max(math.ceil(#order / PER_PAGE), 1)
	end
	local function ShowTiles() -- tiles on pages that are out of sight are switched off
		for place, name in ipairs(order) do
			local page = math.ceil(place / PER_PAGE) - 1
			tiles[name].Frame.Visible = page >= firstShown and page <= lastShown
		end
	end
	-- The rows of tiles have places of their own on the way down
	local function PlaceTile(tile)
		local at = tile.Spring.Value
		tile.Frame.Position = UDim2.new(at.X / SCREEN_W, 0, (at.Y + RowAt(GRID_Y + at.Y) - RowAt(GRID_Y)) / GRID_H, 0)
	end
	function Rows.Tiles()
		for _, name in ipairs(order) do
			PlaceTile(tiles[name]) -- the ones on the other pages too, you may swipe to them next
		end
		DotRow.Position = UDim2.new(0.5, 0, (264 + RowAt(GRID_Y + 2.5 * TILE_ROW) - RowAt(GRID_Y)) / GRID_H, 0)
	end
	local tilePager = Pager(PageCount, function(offset)
		Strip.Position = UDim2.new(-offset, 0, 0, 0)
		for index, dot in ipairs(dots) do
			dot.BackgroundTransparency = Lerp(0.6, 0, math.clamp(1 - math.abs(offset - (index - 1)), 0, 1))
		end
		local first, last = math.floor(offset + 0.001), math.ceil(offset - 0.001)
		if first ~= firstShown or last ~= lastShown then
			firstShown, lastShown = first, last
			ShowTiles()
		end
	end)
	Drag(TileSwipeArea, tilePager.Touch)

	local function PlaceAt(place)
		local row, page = math.floor((place - 1) % PER_PAGE / 4), math.floor((place - 1) / PER_PAGE)
		return Vector2.new(page * SCREEN_W + TILE_X[(place - 1) % 4 + 1], row * TILE_ROW)
	end

	-- Puts every tile, dot and empty place where it belongs
	local function Arrange(move)
		for place, name in ipairs(order) do
			local tile = tiles[name]
			tile.Spring[tile.IsNew and "SnapTo" or move](tile.Spring, PlaceAt(place))
			tile.IsNew = false
		end
		local pages = PageCount()
		for index = 1, math.max(pages, #dots) do
			if not dots[index] then
				dots[index] = New("Frame", DotRow, {
					Name = "TileDot" .. index, Size = UDim2.new(0, 5.9, 0, 5.9), Position = UDim2.new(0, (index - 1) * 13.2, 0, 0),
					BackgroundColor3 = WHITE, BackgroundTransparency = 0.6,
				})
				Round(dots[index])
			end
			dots[index].Visible = index <= pages and pages > 1
		end
		DotRow.Size = UDim2.new(0, pages * 13.2 - 7.3, 0, 5.9)
		for index = 1, PER_PAGE - 1 do -- while editing, the places that are still free on the last page
			local place = #order + index
			local free = editing and place <= pages * PER_PAGE
			if free and not emptySlots[index] then
				emptySlots[index] = New("Frame", Strip, {
					Name = "EmptySlot" .. index, Size = UDim2.new(0, 57, 0, 57), AnchorPoint = Vector2.new(0.5, 0),
					BackgroundColor3 = WHITE, BackgroundTransparency = 0.94,
				})
				Round(emptySlots[index])
			end
			if emptySlots[index] then
				local at = PlaceAt(place)
				emptySlots[index].Position = UDim2.new(0, at.X, 0, at.Y)
				emptySlots[index].Visible = free
			end
		end
		ShowTiles()
		if tilePager.Page > pages then
			tilePager.Go(pages)
		end
	end

	local function Unpick()
		if picked then
			tiles[picked].Button.Rotation = 0
			picked = nil
		end
	end

	local addButtons = {} -- the same tiles in the "Tap a tile to add" list
	local function SaveTiles()
		State:Set("QuickSettings.Tiles", order)
		for name, button in pairs(addButtons) do
			local used = isPlaced[name] or INFO[name].OnTop
			button.Circle.BackgroundTransparency = used and 0.93 or 0.8
			button.Icon.ImageTransparency = used and 0.55 or 0
			button.Label.TextTransparency = used and 0.55 or 0
		end
	end

	local function RemoveTile(name)
		if #order == 1 then
			Toast("Keep at least one tile")
			return
		end
		Unpick()
		table.remove(order, table.find(order, name))
		isPlaced[name] = nil
		tiles[name].Frame.Visible = false
		Arrange("SetTarget")
		SaveTiles()
	end

	local function TapTile(name)
		local tile, info = tiles[name], INFO[name]
		if editing then
			if not picked then
				picked = name
				tile.Button.Rotation = 8
			else
				local a, b = table.find(order, picked), table.find(order, name)
				order[a], order[b] = order[b], order[a]
				Unpick()
				Arrange("SetTarget")
				SaveTiles()
			end
		elseif info.Off then
			Toast(name .. " isn't available")
		elseif info.Press then
			info.Press()
		elseif info.Open then
			ControlCenter.OpenFrom(tiles[name].Button, info.Open)
		elseif info.Once then
			Toast(name .. " doesn't work in Roblox")
		else
			Rows.Flip(name)
		end
	end
	function Rows.IsOn(name)
		local path = INFO[name].Path
		if path then
			return State:Get(path)
		end
		return toggles[name] == true
	end
	function Rows.Flip(name)
		local path, on = INFO[name].Path, not Rows.IsOn(name)
		if path then
			State:Set(path, on)
		else
			toggles[name] = on
			if tiles[name] then
				tiles[name].Show(on)
			end
			if name == "Do Not Disturb" then
				State:Set("QuickSettings.QuietUntil", 0)
			end
			State:Set("QuickSettings.Toggles", toggles)
			State:Tell("QuickSettings.Toggles")
		end
		Rows.Say(name .. (on and " on" or " off"))
		if Rows.RefreshWindow then
			Rows.RefreshWindow()
		end
	end

	ControlCenter.IsOn, ControlCenter.Flip = Rows.IsOn, Rows.Flip

	local function MakeTile(name)
		local info = INFO[name]
		local tile = { IsNew = true }
		tiles[name] = tile
		tile.Frame = New("Frame", Strip, {
			Name = "ToggleCol_" .. name, Size = UDim2.new(0, 71, 0, 86), AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1, ZIndex = 2,
		})
		tile.Spring = Spring.new(Vector2.new(0, 0), Motion.Tiles, function() PlaceTile(tile) end)

		local button = New("TextButton", tile.Frame, {
			Name = "Button", Size = UDim2.new(0, 57, 0, 57), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 28.5), BackgroundColor3 = TILE_BACK, BackgroundTransparency = TILE_CLEAR, Text = "",
			AutoButtonColor = false,
		})
		tile.Button = button
		Round(button)
		Stroke(button, WHITE, 1, 0.88)
		Pressable(button, button)
		Drag(button, tilePager.Touch)
		local icon = New("ImageLabel", button, {
			Name = "Icon", Size = UDim2.new(0, 26, 0, 26), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Image = GetIcon(info.Icon),
			ImageColor3 = RGB(240, 240, 250), ImageTransparency = info.Off and 0.6 or 0, ZIndex = 2,
		})

		local text = TwoLines(name, info.HasCaret and 12 or 14)
		local lines = string.find(text, "\n") and 2 or 1
		local labelRow = New("Frame", tile.Frame, {
			Name = "LabelRow", Size = UDim2.new(1, 0, 0, 11 * lines), Position = UDim2.new(0, 0, 0, 60.4), BackgroundTransparency = 1,
		})
		New("UIListLayout", labelRow, {
			FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 1),
		})
		New("TextLabel", labelRow, {
			Name = "Text", LayoutOrder = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 1, Text = text, TextColor3 = RGB(240, 240, 248), TextSize = 11, Weight = "Medium",
			TextTransparency = info.Off and 0.7 or 0,
		})
		if info.HasCaret then
			New("ImageLabel", labelRow, {
				Name = "Caret", LayoutOrder = 2, Size = UDim2.new(0, 10, 0, 10), BackgroundTransparency = 1,
				Image = GetIcon("caret"), ImageColor3 = RGB(190, 185, 210),
			})
		end

		-- Takes the tile off the page; only there while editing
		tile.Remove = New("TextButton", tile.Frame, {
			Name = "RemoveButton", Size = UDim2.new(0, 19, 0, 19), Position = UDim2.new(0, 4, 0, -2), BackgroundColor3 = RGB(225, 225, 230),
			Text = "", AutoButtonColor = false, Visible = editing, ZIndex = 3,
		})
		Round(tile.Remove)
		New("Frame", tile.Remove, {
			Name = "Minus", Size = UDim2.new(0, 9, 0, 1.8), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundColor3 = RGB(40, 40, 46),
		})
		OnClick(tile.Remove, function()
			if editing then
				RemoveTile(name)
			end
		end)

		local lit, play = Rows.Lit(button, icon, TILE_BACK, TILE_CLEAR), info.Show and Rows.Player(icon, info.Show)
		function tile.Show(on)
			lit(on)
			if play then
				play()
			end
		end
		if info.Path then
			State:Bind(info.Path, tile.Show)
		elseif not (info.Off or info.Once or info.Open or info.Press) then
			if type(toggles[name]) ~= "boolean" then
				toggles[name] = info.On or false
			end
			tile.Show(toggles[name])
		end
		OnClick(button, function()
			if not tilePager.Swiped then
				TapTile(name)
			end
		end)
		if info.HasCaret then -- the name with the small arrows opens a window
			local below = New("TextButton", tile.Frame, {
				Name = "NameButton", Size = UDim2.new(1, 0, 0, 27), Position = UDim2.new(0, 0, 0, 59), BackgroundTransparency = 1, Text = "", ZIndex = 2,
			})
			Drag(below, tilePager.Touch)
			OnClick(below, function()
				if tilePager.Swiped then
					return
				elseif editing or not Rows.OpenWindow(name, button) then
					TapTile(name)
				end
			end)
		end
	end
	for _, name in ipairs(order) do
		MakeTile(name)
	end
	Arrange("SnapTo")
	tilePager.Spring:SnapTo(0)

	-- EDITING. The pencil shows + and Done; + brings up the list of every tile there is.
	local EditBar = New("Frame", Modal, {
		Name = "EditBar", Size = UDim2.new(1, 0, 0, 27.4), Position = UDim2.new(0, 0, 0, 38), BackgroundTransparency = 1, ZIndex = 56,
	})
	local function EditPill(name, x, text)
		local pill = New("TextButton", EditBar, {
			Name = name, Size = UDim2.new(0, 52, 1, 0), Position = UDim2.new(0, x, 0, 0), BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.84, Text = text, TextColor3 = WHITE, TextSize = 15, Weight = "Medium", AutoButtonColor = false,
			Visible = false,
		})
		Round(pill)
		Pressable(pill, pill)
		return pill
	end
	local AddBtn, DoneBtn = EditPill("AddButton", 33.4, ""), EditPill("DoneButton", 252.6, "Done")
	for index, size in ipairs({ UDim2.new(0, 13.5, 0, 2), UDim2.new(0, 2, 0, 13.5) }) do
		New("Frame", AddBtn, {
			Name = "Plus" .. index, Size = size, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundColor3 = WHITE,
		})
	end

	local SHEET_Y = 371.8
	local Sheet = New("TextButton", Modal, {
		Name = "TileSheet", Size = UDim2.new(1, 0, 1, -SHEET_Y + 40), BackgroundColor3 = RGB(37, 37, 39), BackgroundTransparency = 0.04,
		Visible = false, ZIndex = 58, Text = "", AutoButtonColor = false,
	})
	Round(Sheet, 37)
	local TileList = New("ScrollingFrame", Sheet, {
		Name = "TileList", Size = UDim2.new(1, 0, 1, -90), Position = UDim2.new(0, 0, 0, 50), BackgroundTransparency = 1,
		ScrollBarThickness = 0,
	})
	New("TextLabel", Sheet, {
		Name = "SheetTitle", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, 21), BackgroundTransparency = 1,
		Text = "Tap a tile to add", TextColor3 = RGB(240, 240, 244), TextSize = 17, Weight = "Medium",
	})

	-- 0 = away, 1 = up. The tiles and everything above them move up as the sheet comes.
	local SheetSpring = Spring.new(0, Motion.TileSheet, function(p)
		Sheet.Visible = p > 0.002
		Sheet.Position = UDim2.new(0, 0, 0, SHEET_Y + (1 - p) * (SCREEN_H - SHEET_Y + 10))
		gridRow.Lift = GRID_LIFT * p
		PlaceRow(gridRow)
		Top.Position = UDim2.new(0, 0, 0, -430 * p)
		Top.Visible = p < 0.99
	end)
	SheetSpring:SnapTo(0)

	-- Drag the sheet by its title; it can be caught while it moves
	local sheetFrom = 0
	Drag(New("TextButton", Sheet, {
		Name = "SheetHandle", Size = UDim2.new(1, 0, 0, 50), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 3,
	}), {
		Begin = function()
			sheetFrom = SheetSpring:Catch()
		end,
		Move = function(delta)
			SheetSpring:Hold(math.clamp(sheetFrom - delta.Y / (SCREEN_H - SHEET_Y + 10), 0, 1))
		end,
		End = function(moved)
			SheetSpring:Release(SheetSpring:Aim(moved) > 0.5 and 1 or 0, moved)
		end,
	})

	local function AddTile(name)
		if isPlaced[name] or INFO[name].OnTop then
			return
		end
		Unpick()
		isPlaced[name] = true
		order[#order + 1] = name
		if tiles[name] then
			tiles[name].IsNew = true
		else
			MakeTile(name)
			Glass.AutoApply(tiles[name].Frame)
		end
		Arrange("SetTarget")
		tilePager.Go(PageCount())
		SaveTiles()
	end

	local y = 20.6
	for _, section in ipairs(TILE_LIST) do
		New("TextLabel", TileList, {
			Name = "Header_" .. section[1], Size = UDim2.new(1, -46, 0, 20), Position = UDim2.new(0, 23, 0, y - 10),
			BackgroundTransparency = 1, Text = section[1], TextColor3 = RGB(235, 235, 240), TextSize = 15, Weight = "Regular",
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		y = y + 44.2
		for index, info in ipairs(section[2]) do
			local column = (index - 1) % 4
			if index > 1 and column == 0 then
				y = y + 81
			end
			local slot = New("Frame", TileList, {
				Name = "Add_" .. info.Name, Size = UDim2.new(0, 80, 0, 81), Position = UDim2.new(0, 7.2 + column * 81, 0, y - 24.5),
				BackgroundTransparency = 1,
			})
			local circle = New("TextButton", slot, {
				Name = "Button", Size = UDim2.new(0, 49, 0, 49), Position = UDim2.new(0.5, -24.5, 0, 0), BackgroundColor3 = WHITE,
				Text = "", AutoButtonColor = false,
			})
			Round(circle)
			Pressable(circle, circle)
			local label = TwoLines(info.Name, info.OneLine and 18 or 16)
			addButtons[info.Name] = {
				Circle = circle,
				Icon = New("ImageLabel", circle, {
					Name = "Icon", Size = UDim2.new(0, 23, 0, 23), AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Image = GetIcon(info.Icon), ImageColor3 = WHITE,
				}),
				Label = New("TextLabel", slot, {
					Name = "Label", Size = UDim2.new(1, 0, 0, string.find(label, "\n") and 20 or 10), Position = UDim2.new(0, 0, 0, 52.2),
					BackgroundTransparency = 1, Text = label, TextColor3 = WHITE, TextSize = 10, Weight = "Regular",
				}),
			}
			OnClick(circle, function() AddTile(info.Name) end)
		end
		y = y + 78
	end
	TileList.CanvasSize = UDim2.new(0, 0, 0, y)
	SaveTiles()

	-- instant: quick settings has just closed, so nobody sees it move
	StopEditing = function(instant)
		if instant and Rows.HideMenu then
			Rows.HideMenu()
		end
		if not editing then
			return
		end
		editing, Rows.Editing = false, false
		Unpick()
		HeaderFrame.Visible, AddBtn.Visible, DoneBtn.Visible = true, false, false
		for _, tile in pairs(tiles) do
			tile.Remove.Visible = false
		end
		Arrange("SetTarget")
		if instant then
			SheetSpring:SnapTo(0)
		else
			SheetSpring:SetTarget(0)
			Toast("Tiles saved")
			ApplyCCProgress(ControlCenter.Spring.Value)
		end
	end
	local function StartEditing()
		editing, Rows.Editing = true, true
		HeaderFrame.Visible, AddBtn.Visible, DoneBtn.Visible = false, true, true
		for _, tile in pairs(tiles) do
			tile.Remove.Visible = true
		end
		Arrange("SetTarget")
		Toast("Tap two tiles to swap them")
		ApplyCCProgress(ControlCenter.Spring.Value)
	end
	OnClick(EditBtn, StartEditing)
	OnClick(AddBtn, function()
		SheetSpring:SetTarget(SheetSpring.Target == 1 and 0 or 1)
	end)
	OnClick(DoneBtn, function() StopEditing() end)
	local function OpenSettings(page) -- page: the one to start with
		if page and ApplicationsManager.Current == "Settings" and ApplicationsManager.ShowSettings then
			ApplicationsManager.ShowSettings(page)
		else
			ApplicationsManager.SettingsPage = page
		end
		ControlCenter.OpenFrom(SettingsBtn, "Settings")
	end
	OnClick(SettingsBtn, function() OpenSettings() end)

	-- The menu of the three dots, with the entries ColorOS has there
	do
		local Away = New("TextButton", Modal, {
			Name = "MenuAway", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 66,
			Visible = false,
		})
		local Menu = New("CanvasGroup", Modal, {
			Name = "MoreMenu", Size = UDim2.new(0, 178, 0, 132), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0, 305, 0, 110),
			BackgroundColor3 = RGB(44, 44, 47), GroupTransparency = 1, ZIndex = 67, Visible = false,
		})
		Round(Menu, 18)
		local size = New("UIScale", Menu, { Scale = 0.7 })
		local MenuSpring = Spring.new(0, Motion.Menu, function(p)
			Menu.Visible, Away.Visible = p > 0.01, p > 0.5
			Menu.GroupTransparency = 1 - math.clamp(p, 0, 1)
			size.Scale = Lerp(0.7, 1, p)
		end)
		for index, entry in ipairs({
			{ "MenuEdit", "Edit tiles", StartEditing }, { "MenuSettings", "Customize Quick Settings", function() OpenSettings("Notify") end },
			{ "MenuUser", "Switch user", function() Toast("There is only one user") end },
		}) do
			OnClick(New("TextButton", Menu, {
				Name = entry[1], Size = UDim2.new(1, -32, 0, 40), Position = UDim2.new(0, 16, 0, 6 + (index - 1) * 40), BackgroundTransparency = 1,
				Text = entry[2], TextColor3 = WHITE, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Weight = "Medium",
			}), function()
				MenuSpring:SetTarget(0)
				entry[3]()
			end)
		end
		OnClick(MoreBtn, function() MenuSpring:SetTarget(1) end)
		OnClick(Away, function() MenuSpring:SetTarget(0) end)
		Rows.HideMenu = function() MenuSpring:SnapTo(0) end
	end

	-- MESSAGES AND WINDOWS. A message takes the place of the first lines for two seconds. A window grows out of its tile;
	-- a tap beside it brings it back. Both follow a spring, so they can be turned round at any moment.
	do
		local Note = New("TextLabel", Root, {
			Name = "ShadeNote", Size = UDim2.new(1, -40, 0, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 80 / SCREEN_H, 0),
			BackgroundTransparency = 1, Text = "", TextColor3 = WHITE, TextTransparency = 1, TextSize = 13, TextWrapped = true, Weight = "Medium", ZIndex = 72,
		})
		local NoteSpring = Spring.new(0, Motion.Note, function(p)
			Rows.Note = p
			ApplyCCProgress(ControlCenter.Spring.Value)
		end)
		local said = 0
		function Rows.Say(text)
			if not ControlCenter.IsOpen or ControlCenter.Panel ~= "Quick" or Rows.Editing then
				return
			end
			said = said + 1
			local mine = said
			Note.Text = text
			NoteSpring:SetTarget(1)
			task.delay(Motion.NoteStays, function()
				if Running and mine == said then
					NoteSpring:SetTarget(0)
				end
			end)
		end

		-- Everything in a window is placed in the sizes of the real phone, 360 wide
		local DP = SCREEN_W / 360
		local Away = New("TextButton", Root, {
			Name = "DetailAway", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 70, Visible = false,
		})
		local Window = New("CanvasGroup", Root, { Name = "DetailWindow", ZIndex = 71, Visible = false })
		local corner = Round(Window, 24)
		Stroke(Window, WHITE, 1, 0.88)
		local Headline = New("TextLabel", Root, {
			Name = "DetailHeadline", Size = UDim2.new(1, 0, 0, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 158 * DP / SCREEN_H, 0),
			BackgroundTransparency = 1, Text = "", TextColor3 = WHITE, TextTransparency = 1, TextSize = 15, Weight = "Medium", ZIndex = 71,
		})
		local now -- the open window: From = its tile, X, Y, W, H = its place, Floor = its page, Ghost = a picture of the tile

		local function Text(parent, name, text, x, y, width, size, color, side)
			return New("TextLabel", parent, {
				Name = name, Size = UDim2.new(0, width, 0, size * 1.4), AnchorPoint = Vector2.new(side == "Right" and 1 or side == "Center" and 0.5 or 0, 0.5),
				Position = UDim2.new(0, x, 0, y), BackgroundTransparency = 1, Text = text, TextColor3 = color or WHITE, TextSize = size,
				TextXAlignment = Enum.TextXAlignment[side or "Left"], Weight = "Medium", ZIndex = 3,
			})
		end
		local GREY = RGB(160, 160, 164)
		local function Picture(parent, icon, x, y, size)
			return New("ImageLabel", parent, {
				Name = "Picture", Size = UDim2.new(0, size, 0, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x, 0, y),
				BackgroundTransparency = 1, Image = GetIcon(icon), ImageColor3 = WHITE, ZIndex = 3,
			})
		end
		local function Line(parent, y, from)
			New("Frame", parent, {
				Name = "Line", Size = UDim2.new(1, -2 * from, 0, 1), Position = UDim2.new(0, from, 0, y), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9,
				ZIndex = 3,
			})
		end
		local function Radio(parent, y) -- returns what shows whether it is the chosen one
			local ring = New("Frame", parent, {
				Name = "Radio", Size = UDim2.new(0, 18, 0, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 280, 0, y), ZIndex = 3,
				BackgroundColor3 = TILE_ON,
			})
			Round(ring)
			local edge = Stroke(ring, GREY, 1.4, 0)
			local dot = New("Frame", ring, {
				Name = "Dot", Size = UDim2.new(0, 9, 0, 9), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = WHITE, ZIndex = 4,
			})
			Round(dot)
			return function(on)
				ring.BackgroundTransparency, edge.Transparency, dot.Visible = on and 0 or 1, on and 1 or 0, on
			end
		end
		-- Title, switch and "More settings". Returns a page for what is there while it is on, and one for when it is off.
		local function Common(floor, name)
			Text(floor, "DetailTitle", name, 20, 42, 220, 20)
			local switch = New("TextButton", floor, {
				Name = "DetailSwitch", Size = UDim2.new(0, 38, 0, 23), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0, 42), Text = "",
				AutoButtonColor = false, ZIndex = 3,
			})
			Round(switch)
			local knob = New("Frame", switch, { Name = "Knob", Size = UDim2.new(0, 18, 0, 18), BackgroundColor3 = WHITE, ZIndex = 4 })
			Round(knob)
			now.Switch = Spring.new(0, Motion.Switch, function(p)
				knob.Position = UDim2.new((2.5 + 15 * p) / 38, 0, 0.5, -9)
				switch.BackgroundColor3 = RGB(90, 90, 94):Lerp(TILE_ON, math.clamp(p, 0, 1))
			end)
			now.Switch:SnapTo(Rows.IsOn(name) and 1 or 0)
			OnClick(switch, function() Rows.Flip(name) end)
			local more = New("TextButton", floor, {
				Name = "DetailMore", Size = UDim2.new(1, 0, 0, 65), Position = UDim2.new(0, 0, 1, -65), BackgroundTransparency = 1, Text = "More settings",
				TextColor3 = WHITE, TextSize = 16, Weight = "Medium", ZIndex = 3,
			})
			OnClick(more, function()
				OpenSettings(({ ["Wi-Fi"] = "WiFi", Bluetooth = "Bluetooth", ["Mobile data"] = "Mobile", ["Do Not Disturb"] = "Notify" })[name])
			end)
			local function Page(id)
				return New("Frame", floor, { Name = id, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 3 })
			end
			return Page("DetailOn"), Page("DetailOff")
		end
		local function Off(page, icon, text)
			Picture(page, icon, 155.5, 170, 56).ImageTransparency = 0.6
			Text(page, "OffText", text, 155.5, 222, 280, 14, GREY, "Center")
		end
		local function Item(page, icon, title, below, y)
			Picture(page, icon, 32, y, 22)
			Text(page, "ItemTitle", title, 60, y - 9, 230, 15)
			return Text(page, "ItemLine", below, 60, y + 10, 230, 12, GREY)
		end

		-- What is in each window. The function builds it and may return one that is called when something changes.
		local WINDOWS = {}
		WINDOWS["Wi-Fi"] = function(floor)
			local on, off = Common(floor, "Wi-Fi")
			Off(off, "wifi", "Wi-Fi turned off")
			Line(floor, 329, 0)
			Text(on, "Part", "Saved networks", 20, 84, 200, 13, GREY)
			local line = Item(on, "wifi", "Roblox server", "", 118) -- the one real connection there is
			local function Ask()
				local ok, ping = pcall(function() return LocalPlayer:GetNetworkPing() end)
				line.Text = ok and type(ping) == "number" and ping > 0 and string.format("Connected, %d ms", ping * 1000 + 0.5) or "Connected"
			end
			Ask()
			Text(on, "Part", "Other networks", 20, 166, 180, 13, GREY)
			Text(on, "Nothing", "No other networks", 20, 196, 240, 15)
			local refresh = New("TextButton", on, {
				Name = "Refresh", Size = UDim2.new(0, 70, 0, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 166), BackgroundTransparency = 1,
				Text = "Refresh", TextColor3 = TILE_ON, TextSize = 13, Weight = "Medium", ZIndex = 3,
			})
			OnClick(refresh, Ask)
		end
		WINDOWS["Bluetooth"] = function(floor)
			local on, off = Common(floor, "Bluetooth")
			Off(off, "bluetooth", "Bluetooth turned off")
			Line(floor, 329, 0)
			Text(on, "Part", "Paired devices", 20, 84, 200, 13, GREY)
			local y = 118 -- what you really play with
			for _, device in ipairs({ { "KeyboardEnabled", "Keyboard" }, { "MouseEnabled", "Mouse" }, { "GamepadEnabled", "Gamepad" } }) do
				if UserInputService[device[1]] then
					Item(on, "bluetooth", device[2], "Connected", y)
					y = y + 52
				end
			end
			if y == 118 then
				Text(on, "Nothing", "No paired devices", 20, 118, 240, 15)
			end
		end
		WINDOWS["Mobile data"] = function(floor)
			local on, off = Common(floor, "Mobile data")
			for _, page in ipairs({ on, off }) do
				local card = New("Frame", page, {
					Name = "Sim", Size = UDim2.new(0, 20, 0, 25), Position = UDim2.new(0, 22, 0, 98), BackgroundColor3 = RGB(34, 172, 56), ZIndex = 3,
				})
				Round(card, 4)
				Text(card, "Number", "1", 10, 12.5, 20, 14, WHITE, "Center").ZIndex = 4
				Text(page, "ItemTitle", "SIM1", 64, 98, 200, 15)
				Text(page, "ItemLine", "OPPO Mobile", 64, 119, 200, 12, GREY)
				Radio(page, 110)(page == on)
			end
		end
		WINDOWS["Do Not Disturb"] = function(floor)
			Common(floor, "Do Not Disturb")
			local hours, radios = { 0, 1, 2, 8 }, {}
			local picked = 1
			local function Show()
				for index, radio in ipairs(radios) do
					radio(Rows.IsOn("Do Not Disturb") and index == picked)
				end
			end
			local ends = State:Get("QuickSettings.QuietUntil")
			if ends > 0 then
				picked = ends - os.time() > 7300 and 4 or ends - os.time() > 3700 and 3 or 2
			end
			for index, hour in ipairs(hours) do
				local y = 52 + index * 48.5
				local button = New("TextButton", floor, {
					Name = "Choice" .. index, Size = UDim2.new(1, 0, 0, 48), Position = UDim2.new(0, 0, 0, y - 24), BackgroundTransparency = 1, Text = "", ZIndex = 3,
				})
				Text(button, "Choice", index == 1 and "Stays on until turned off manually." or hour .. " h", 20, 24, 240, 14.5)
				radios[index] = Radio(button, 24)
				if index < #hours then
					Line(floor, y + 24, 20)
				end
				OnClick(button, function()
					if not Rows.IsOn("Do Not Disturb") then
						Rows.Flip("Do Not Disturb")
					end
					picked = index
					State:Set("QuickSettings.QuietUntil", hour > 0 and os.time() + hour * 3600 or 0)
					Show()
				end)
			end
			Show()
			return function(on)
				if not on then
					picked = 1
				end
				Show()
			end
		end
		for name, text in pairs({
			["OPPO Share"] = "Others nearby can find this phone.", ["Personal hotspot"] = "Shares this phone's connection.",
			["Screen recording"] = "Records what is on this screen.",
		}) do
			WINDOWS[name] = function(floor)
				local on, off = Common(floor, name)
				for _, page in ipairs({ on, off }) do
					Text(page, "ItemLine", text, 20, 90, 270, 14, GREY)
				end
				Text(on, "ItemLine", "For show only: Roblox can't do this.", 20, 114, 270, 14, GREY)
			end
		end
		-- The torch: pull up for more light. Its reach goes from 0 to 1.
		WINDOWS["Flashlight"] = function(floor)
			local W, H, LOW, HIGH = 311, 449, 333, 85
			local beam = New("ImageLabel", floor, {
				Name = "Beam", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 338 / H, 0), BackgroundTransparency = 1, Image = GetIcon("beam"), ZIndex = 3,
			})
			Picture(floor, "flashlight", W / 2, 366, 64).ZIndex = 4
			local arc = {}
			local function Bow(x, wide, sag) -- how far the arc hangs down at x
				return sag * (2 * x / wide) ^ 2
			end
			for dot = -14, 14 do
				local x = dot * 8.6
				Round(New("Frame", floor, {
					Name = "Mark", Size = UDim2.new(0, 1.4, 0, 1.4), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, ZIndex = 3,
					Position = UDim2.new((W / 2 + x) / W, 0, (HIGH - 9 + Bow(x, 231, 21)) / H, 0),
				}))
			end
			for part = 1, 16 do
				arc[part] = New("Frame", floor, {
					Name = "Arc", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, ZIndex = 4,
				})
				Round(arc[part])
			end
			local function Show(level)
				local wide, sag, y = Lerp(46, 231, level), Lerp(0, 21, level), Lerp(LOW, HIGH, level)
				for part, piece in ipairs(arc) do
					local x1, x2 = ((part - 1) / #arc - 0.5) * wide, (part / #arc - 0.5) * wide
					local y1, y2 = Bow(x1, wide, sag), Bow(x2, wide, sag)
					piece.Position = UDim2.new((W / 2 + (x1 + x2) / 2) / W, 0, (y + (y1 + y2) / 2) / H, 0)
					piece.Size = UDim2.new((math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) + 2.5) / W, 0, 3.6 / H, 0)
					piece.Rotation = math.deg(math.atan2(y2 - y1, x2 - x1))
				end
				beam.Size = UDim2.new(Lerp(24, 250, level) / W, 0, Lerp(8, 262, level) / H, 0)
				beam.ImageTransparency = 1 - math.clamp(level * 8, 0, 1)
			end
			local level = 0
			local function Look()
				level = State:Get("System.Flashlight") and State:Get("System.FlashLevel") or 0
				Headline.Text = level > 0 and "Flashlight: on" or "Flashlight: off"
				Show(level)
			end
			Look()
			local start = 0
			Drag(floor, {
				Begin = function() start = level end,
				Move = function(delta)
					local to = math.clamp(start - delta.Y / ((LOW - HIGH) * DP), 0, 1)
					if to > 0.02 then
						State:Set("System.FlashLevel", to)
					end
					State:Set("System.Flashlight", to > 0.02)
					Look()
				end,
			})
		end

		local function Finish()
			local old = now
			now, Rows.Window = nil, 0
			if old then
				Window.Visible, Away.Visible, Headline.Text = false, false, ""
				Undo(old.Links)
				old.Floor:Destroy()
				old.Ghost:Destroy()
			end
		end
		local WindowSpring = Spring.new(0, Motion.TileWindow, function(p)
			Rows.Window = p
			ApplyCCProgress(ControlCenter.Spring.Value)
		end, function(p)
			if p == 0 then
				Finish()
				ApplyCCProgress(ControlCenter.Spring.Value)
			end
		end)
		function Rows.PlaceWindow(open) -- open: how far the panel is
			local fade = math.clamp((open - 0.22) / 0.6, 0, 1)
			Note.TextTransparency = 1 - math.clamp((Rows.Note or 0) * 2 - 1, 0, 1) * fade
			if not now then
				return
			end
			local p, from = Rows.Window, now.From
			local at, size = (from.AbsolutePosition - Display.AbsolutePosition) / PhoneScale, from.AbsoluteSize / PhoneScale
			local wide, high = Lerp(size.X, now.W * DP, p), Lerp(size.Y, now.H * DP, p)
			Window.Position = UDim2.new(Lerp(at.X, now.X * DP, p) / SCREEN_W, 0, Lerp(at.Y, now.Y * DP, p) / SCREEN_H, 0)
			Window.Size = UDim2.new(wide / SCREEN_W, 0, high / SCREEN_H, 0)
			corner.CornerRadius = UDim.new(0, Lerp(size.X > size.Y * 1.5 and 24 or size.Y / 2, 24, math.clamp(p, 0, 1)))
			local gone = math.clamp(p / 0.35, 0, 1) -- the tile's own look
			Window.BackgroundColor3 = from.BackgroundColor3:Lerp(RGB(37, 37, 38), gone)
			Window.BackgroundTransparency = Lerp(from.BackgroundTransparency, 0.06, gone)
			Window.GroupTransparency = 1 - fade
			now.Ghost.GroupTransparency, now.Ghost.Visible = gone, gone < 1
			now.GhostSize.Scale = wide / size.X
			now.FloorSize.Scale = wide / now.W
			now.Floor.GroupTransparency = 1 - math.clamp((p - 0.12) / 0.5, 0, 1)
			Headline.TextTransparency = 1 - math.clamp((p - 0.4) / 0.5, 0, 1) * fade
		end
		function Rows.CloseWindow(instant)
			Away.Visible = false
			if instant then
				Finish()
				said = said + 1
				for _, spring in ipairs({ NoteSpring, WindowSpring }) do
					if spring.Value ~= 0 or spring.IsActive then
						spring:SnapTo(0)
					end
				end
			elseif now then
				WindowSpring:SetTarget(0)
			end
		end
		function Rows.RefreshWindow()
			if not now then
				return
			end
			local on = Rows.IsOn(now.Name)
			if now.Switch then
				now.Switch:SetTarget(on and 1 or 0)
			end
			local pages = { now.Page:FindFirstChild("DetailOn"), now.Page:FindFirstChild("DetailOff") }
			if pages[1] then
				pages[1].Visible, pages[2].Visible = on, not on
			end
			if now.Refresh then
				now.Refresh(on)
			end
		end
		function Rows.OpenWindow(name, from) -- returns whether there is one
			if not WINDOWS[name] then
				return false
			elseif editing or not ControlCenter.IsOpen then
				return true
			end
			if not now or now.Name ~= name then
				Finish()
				local torch = name == "Flashlight"
				now = { Name = name, From = from, Links = {}, X = 24.6, Y = torch and 273 or 190, W = 311, H = torch and 449 or 394 }
				now.Floor = New("CanvasGroup", Window, {
					Name = "DetailPage", Size = UDim2.new(0, now.W, 0, now.H), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 2,
				})
				now.FloorSize = New("UIScale", now.Floor, {})
				now.Page = New("TextButton", now.Floor, { -- a button, because only buttons stop a tap
					Name = "DetailFloor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 2,
				})
				local size = from.AbsoluteSize / PhoneScale
				now.Ghost = New("CanvasGroup", Window, {
					Name = "DetailGhost", Size = UDim2.new(0, size.X, 0, size.Y), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
					BackgroundTransparency = 1, ZIndex = 1,
				})
				now.GhostSize = New("UIScale", now.Ghost, {})
				local copy = from:Clone()
				copy.AnchorPoint, copy.Position, copy.BackgroundTransparency = Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), 1
				copy.Size = UDim2.new(1, 0, 1, 0)
				for _, part in ipairs(copy:GetChildren()) do
					if part:IsA("UIScale") or part:IsA("UIStroke") or string.sub(part.Name, 1, 5) == "Glass" then
						part:Destroy()
					end
				end
				copy.Parent = now.Ghost
				local scope = Scope
				Scope = now.Links
				now.Refresh = WINDOWS[name](now.Page)
				Scope = scope
				Rows.RefreshWindow()
			end
			Window.Visible, Away.Visible = true, true
			WindowSpring:SetTarget(1)
			return true
		end
		ControlCenter.CloseWindow = function() -- for the back gesture: whether there was one to close
			local open = now ~= nil and WindowSpring.Target == 1
			if open then
				Rows.CloseWindow()
			end
			return open
		end
		OnClick(Away, function() Rows.CloseWindow() end)
		Rows.Away = Away

		EverySecond(function()
			local ends = State:Get("QuickSettings.QuietUntil")
			if ends > 0 and os.time() >= ends then
				State:Set("QuickSettings.QuietUntil", 0)
				if toggles["Do Not Disturb"] then
					Rows.Flip("Do Not Disturb")
				end
			end
		end)
	end

	-- Frosted glass look: a bright rim and soft sheen on every translucent white control
	do
		Glass.AutoApply(Modal)
		BlurEngine.Subscribe(function(ok)
			if ok then
				for li, layer in ipairs(BlurLayers) do
					layer.Image = BlurEngine.Images[li] or ""
				end
				local edgeImage = BlurEngine.Images[#BlurEngine.Sigmas] or ""
				BlurEdges[1].Image = edgeImage
				BlurEdges[2].Image = edgeImage
			else
				-- engine failed: fall back to hand-made ColorOS17/Assets/wallpaper_blur_N.png files if present
				for li, layer in ipairs(BlurLayers) do
					layer.ScaleType = Enum.ScaleType.Crop
					layer.Image = Asset(string.format("wallpaper_blur_%d.png", li))
				end
			end
		end)
	end

	--=================================================================
	-- PULL GESTURE: drag down from the top edge to open, drag up to close.
	-- The finger drives the progress; letting go hands its speed to the spring.
	--=================================================================
	-- With a panel open a finger can also bring the other one: sideways, or down from that half of the top edge.
	-- fromTop: the panel that is pulled out of the top edge here
	local function Pull(target, fromTop)
		local startP, way, half, start, slack = 0, nil, nil, 0, 0 -- way: what this finger does, once that is clear
		local wasOpen
		local touch = {
			Begin = function(point)
				if not IsReady() then
					return false
				end
				startP = Harden(CCSpring:Catch(), 0, 1)
				way, half, wasOpen = nil, nil, ControlCenter.IsOpen
				if startP < 0.02 then
					way = "Down"
					if fromTop then
						Swap.Mode, ControlCenter.Panel = nil, fromTop
					end
				elseif point and point.Y < Display.AbsolutePosition.Y + Motion.PanelTop * PhoneScale then
					half = point.X < Display.AbsolutePosition.X + Display.AbsoluteSize.X / 2 and "Alerts" or "Quick"
				end
				start = Swap.Mode and Swap.Spring:Catch() or 0
			end,
			Move = function(delta, _, moved)
				if not way then
					if not moved then
						return
					end
					local sideways = math.abs(delta.X) > math.abs(delta.Y)
					local into = sideways and (delta.X < 0 and "Quick" or "Alerts") or delta.Y > 0 and half
					if Swap.Mode and sideways == (Swap.Mode == "Slide") then
						way = Swap.Mode
					elseif not Swap.Mode and not Rows.Editing and into and into ~= ControlCenter.Panel then
						way, start = sideways and "Slide" or "Pull", 0
						Swap.Start(into, way)
						Swap.Spring:Catch()
					else
						way = sideways and "None" or "Down"
						if Swap.Mode then
							Swap.End(ControlCenter.Panel == Swap.Into, false)
						end
					end
					if way == "Down" then
						slack = 0
					else
						slack = way == "Pull" and delta.Y or delta.X
						CCSpring:Release(1, false) -- the background stays
					end
				end
				if way == "Down" then
					CCSpring:Hold(math.max(Soften(startP + delta.Y / Motion.QuickSettingsDrag, 0, 1), 0))
				elseif way == "Pull" then
					Swap.Spring:Hold(Soften(start + (delta.Y - slack) / Motion.QuickSettingsDrag, 0, 1))
				elseif way == "Slide" then
					local far = (delta.X - slack) / SCREEN_W * (Swap.Into == "Quick" and -1 or 1)
					Swap.Spring:Hold(Soften(start + far, 0, 1))
				end
			end,
			End = function(moved)
				if way == "Pull" or way == "Slide" then
					Swap.End(Swap.Spring:Aim(moved) > 0.5, moved)
					return
				elseif Swap.Mode and way ~= "Down" and way ~= "None" then
					Swap.End(ControlCenter.Panel == Swap.Into, false)
				end
				if way == "None" then
					return
				end
				local open = CCSpring:Aim(moved) > 0.5
				if fromTop and not moved then
					open = true -- a tap on the status bar opens it
				elseif ControlCenter.IsOpen ~= wasOpen then
					open = ControlCenter.IsOpen -- the button under this finger has just opened or closed it
				end
				ControlCenter.SetOpen(open, CCSpring:HandSpeed(moved), ControlCenter.Panel)
			end,
		}
		if target then
			Drag(target, touch)
		end
		return touch
	end

	-- ColorOS: from the left half of the top edge come the notifications, from the right half quick settings.
	-- .Touch is also used by the live alert, which lies on top of it, and by the cards in the panel.
	ControlCenter.Touch = { Shut = Pull(PullCatcher, nil) }
	for side, name in ipairs({ "Alerts", "Quick" }) do
		local zone = New("TextButton", Display, {
			Name = side == 1 and "NotificationPullZone" or "ControlCenterPullZone", Size = UDim2.new(0.5, 0, 0, 32),
			Position = UDim2.new((side - 1) / 2, 0, 0, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 41,
		})
		ControlCenter.Touch[name] = Pull(zone, name)
		ControlCenter.PullZone = zone
	end
	Pull(DismissZone, nil)
	do -- beside an open window: only up and down
		local touch = Pull(nil)
		local move = touch.Move
		touch.Begin = (function(begin) return function() return begin(nil) end end)(touch.Begin)
		touch.Move = function(delta, point, moved) move(Vector2.new(0, delta.Y), point, moved) end
		Drag(Rows.Away, touch)
	end
	-- a finger on any button of quick settings may turn out to be a swipe
	for _, button in ipairs(Top:GetDescendants()) do
		if button:IsA("GuiButton") and not string.find(button.Name, "Slider") and not string.find(button.Name, "Sound") then
			Drag(button, ControlCenter.Touch.Shut)
		end
	end
	-- The tiles: sideways turns their pages, before the first page come the notifications, up and down moves the panel
	do
		local touch, panel, lane = tilePager.Touch, Pull(nil), nil
		local turn = table.clone(touch)
		function touch.Begin(point)
			if panel.Begin(point) == false then
				return false
			end
			lane = nil
			turn.Begin(point)
		end
		function touch.Move(delta, point, moved)
			if not lane and moved then
				local sideways = math.abs(delta.X) > math.abs(delta.Y)
				local before = delta.X > 0 and tilePager.Page == 1 and not tilePager.Swiped and not Rows.Editing
				lane = (not sideways or before or Swap.Mode) and panel or turn
				local other = lane == panel and turn or panel
				other.End(false)
				tilePager.Swiped = true -- not a tap
			end
			if lane then
				lane.Move(delta, point, moved)
			end
		end
		function touch.End(moved)
			if lane then
				lane.End(moved)
			else
				turn.End(moved)
				panel.End(moved)
			end
		end
	end
end

-- panel: "Quick" or "Alerts". Without it a closed one opens as quick settings.
function ControlCenter.SetOpen(open, speed, panel)
	if open and not IsReady() then
		return
	end
	local closed, swap = ControlCenter.Spring.Value < 0.02, ControlCenter.Swap
	if closed then
		swap.Mode = nil
	end
	if open and panel and not closed and panel ~= ControlCenter.Panel then
		swap.Start(panel, swap.Mode or "Pull")
		ControlCenter.Panel = panel
		swap.Spring:SetTarget(1)
	elseif panel or open and closed then
		ControlCenter.Panel = panel or "Quick"
	end
	ControlCenter.IsOpen = open
	if ControlCenter.HasVolume() then
		Chassis2D.HideVolume()
	end
	ControlCenter.Spring:SetTarget(open and 1 or 0, speed)
end

-- Straight to closed, used when the screen goes off or the phone starts up
function ControlCenter.Reset()
	ControlCenter.IsOpen = false
	ControlCenter.Spring:SnapTo(0)
end

ControlCenter.Build()

--=====================================================================
-- APPS: one window that grows out of the app's icon and shrinks back into it
--=====================================================================

do
local Host = New("CanvasGroup", Display, {
	Name = "ApplicationsHost", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = RGB(15, 15, 18), ZIndex = 35,
	Visible = false,
})
-- The parts of the window that change with its size. An app that flies home under another one has a copy of them.
local Window = { Host = Host, Corner = Round(Host, 38) }

-- The app itself is always laid out at full size and scaled as one picture
local Stage = New("Frame", Host, {
	Name = "Stage", Size = UDim2.new(0, SCREEN_W, 0, SCREEN_H), BackgroundTransparency = 1,
})
Window.Scale = New("UIScale", Stage, {})

-- Below everything in an open app: keeps taps away from the home screen behind it
local Shield = New("TextButton", Host, {
	Name = "Shield", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 0,
})

-- Copy of the icon that covers the window while it is small
local Cover = New("CanvasGroup", Host, {
	Name = "IconCover", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 60,
})
-- The icon is square and the window is taller: its lowest pixels, pulled down, fill the rest
Window.Below = New("Frame", Cover, {
	Name = "IconBelow", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), ClipsDescendants = true,
})
-- A window that comes out of a live alert, or goes into one, is black while it is small. Alert: its size there, or nil.
Window.Night = New("Frame", Host, {
	Name = "AlertCover", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(0, 0, 0), BackgroundTransparency = 1, ZIndex = 60, Visible = false,
})
Window.Stage, Window.Cover = Stage, Cover
function Window.DropMark()
	if Window.Mark then
		Window.Mark:Destroy()
		Window.Mark = nil
	end
end
local function CoverWithIcon(name)
	Window.Below:ClearAllChildren()
	local copy = AssetEngine.CreateIcon(name, ICON_SIZE, Cover)
	copy.ZIndex = 2
	Window.Copy = copy
	for _, part in ipairs(copy:GetDescendants()) do
		if part:IsA("UICorner") then
			part:Destroy() -- the window has its own round corners
		end
	end
	Window.Below.BackgroundColor3, Window.Below.BackgroundTransparency = copy.BackgroundColor3, copy.BackgroundTransparency
	local picture = copy:FindFirstChild("OfficialAppIcon")
	if picture then
		New("ImageLabel", Window.Below, {
			Name = "Stretched", Size = UDim2.new(1, 0, 60, 0), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
			BackgroundTransparency = 1, Image = picture.Image, ScaleType = Enum.ScaleType.Stretch,
		})
	end
end
-- Lies over a moving window: drag it to catch the app, tap it to open the app
local Grab = New("TextButton", Host, {
	Name = "GrabZone", AutoButtonColor = false, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 61, Visible = false,
})

local PaintStatusBar = StatusBar(Stage, 39)

local HeaderBar = New("Frame", Stage, {
	Name = "AppHeaderBar", Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0, 38),
	BackgroundTransparency = 1, ZIndex = 38,
})
local BackBtn = New("TextButton", HeaderBar, {
	Name = "BackButton", Size = UDim2.new(0, 36, 0, 36), Position = UDim2.new(0, 16, 0.5, -18), Text = "<",
	TextSize = 18, Weight = "Bold", ZIndex = 39,
})
Round(BackBtn)
local HeaderTitle = New("TextLabel", HeaderBar, {
	Name = "HeaderTitle", Size = UDim2.new(1, -120, 1, 0), Position = UDim2.new(0, 60, 0, 0),
	BackgroundTransparency = 1, Text = "", TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Weight = "Bold",
	ZIndex = 38,
})

local BottomNav = New("Frame", Stage, {
	Name = "GestureNavPill", Size = UDim2.new(0, 110, 0, 4), AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10), ZIndex = 40,
})
Round(BottomNav)
local ContentFrame = New("Frame", Stage, {
	Name = "AppContentFrame", Size = UDim2.new(1, 0, 1, -86), Position = UDim2.new(0, 0, 0, 82),
	BackgroundTransparency = 1, ZIndex = 36, ClipsDescendants = true,
})

local function SetAppTheme(isDark, background)
	local color = isDark and WHITE or RGB(24, 24, 28)
	Host.BackgroundColor3 = background
	PaintStatusBar(color)
	HeaderTitle.TextColor3 = color
	BackBtn.TextColor3 = color
	BackBtn.BackgroundColor3 = color
	BackBtn.BackgroundTransparency = isDark and 0.88 or 0.92
	BottomNav.BackgroundColor3 = color
	BottomNav.BackgroundTransparency = isDark and 0.25 or 0.50
end

local function CreateCard(parent, size, pos, color, transparency)
	local card = New("Frame", parent, {
		Size = size, Position = pos, BackgroundColor3 = color, BackgroundTransparency = transparency,
		ZIndex = parent.ZIndex + 1,
	})
	Round(card, 16)
	Stroke(card, RGB(0, 0, 0), 1, 0.94)
	return card
end

-- On/off switch that shows and changes one saved setting
-- path may also be { Get = , Set = , Bind = , On = color, Off = color } for something that isn't one saved setting
local function CreateSwitch(parent, path, onChange) -- or: whether it is on, and what to do when it is tapped
	local source = type(path) == "table" and path or {
		Get = function() return State:Get(path) end,
		Set = function(on) State:Set(path, on) end,
		Bind = function(callback) State:Bind(path, callback) end,
	}
	local switch = New("TextButton", parent, {
		Name = "Switch", Size = UDim2.new(0, 44, 0, 26), Position = UDim2.new(1, -16, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5), Text = "", AutoButtonColor = false, ZIndex = parent.ZIndex + 1,
	})
	Round(switch)
	local knob = New("Frame", switch, {
		Name = "Knob", Size = UDim2.new(0, 22, 0, 22), BackgroundColor3 = WHITE, ZIndex = switch.ZIndex + 1,
	})
	Round(knob)
	local spring = Spring.new((onChange and path or not onChange and source.Get()) and 1 or 0, Motion.Switch, function(value)
		knob.Position = UDim2.new(0, 2 + 18 * value, 0.5, -11)
		switch.BackgroundColor3 = (source.Off or RGB(210, 212, 218)):Lerp(source.On or RGB(0, 198, 105), math.clamp(value, 0, 1))
	end)
	spring:SnapTo(spring.Value)
	if onChange then
		OnClick(switch, function() onChange(not path) end)
		return
	end
	source.Bind(function(on)
		spring:SetTarget(on and 1 or 0)
	end)
	OnClick(switch, function()
		source.Set(not source.Get())
	end)
end

local AppScope = {} -- connections and per-frame jobs of the open app
Keep(function()
	Undo(AppScope)
end)
local AppBack -- set by an app with pages of its own: goes one page back and returns true, or returns false

local INK, GREY, GREEN, ORANGE = RGB(20, 20, 25), RGB(130, 130, 140), RGB(0, 198, 105), RGB(240, 100, 20)

-- Text at a place: Label(parent, "Hi", 14, INK, "Bold", UDim2 size, UDim2 position, "Left")
local function Label(parent, text, size, color, weight, box, place, side)
	return New("TextLabel", parent, {
		Text = text, TextSize = size, TextColor3 = color, Weight = weight, Size = box, Position = place,
		BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment[side or "Center"], ZIndex = parent.ZIndex + 1,
	})
end

local function TextBtn(parent, name, text, size, place, back, color)
	local button = New("TextButton", parent, {
		Name = name, Text = text, Size = size, Position = place, BackgroundColor3 = back, TextColor3 = color or WHITE,
		TextSize = 13, Weight = "Bold", AutoButtonColor = false, ZIndex = parent.ZIndex + 1,
	})
	Round(button)
	return button
end

local function Beep(speed)
	if State:Get("Audio.SoundMode") == 1 then
		local sound = New("Sound", Chassis2D.ScreenGui, {
			Name = "Beep", SoundId = "rbxasset://sounds/volume_slider.ogg", PlaybackSpeed = speed,
			Volume = State:Get("Audio.MediaVolume"),
		})
		sound:Play()
		task.delay(1, function() sound:Destroy() end)
	end
end

--=====================================================================
-- GALLERY: your photos and videos. Three places they come from:
--   photos taken now       kept by Roblox until you leave the game, unless they are saved
--   Roblox's Captures      photos you saved there, shown again after you allow it
--   ColorOS17/DCIM/Photos  what you saved, and any .png, .jpg or .mp4 you put in this folder
--=====================================================================

local Gallery = { List = {}, Views = {}, Marks = {}, Busy = false } -- List: newest first. Marks: told when a photo was saved. Film: the video being recorded.
ApplicationsManager.Gallery = Gallery

local function GalleryChanged()
	for _, view in ipairs(table.clone(Gallery.Views)) do
		Guard(view)
	end
end

function Gallery.PosterOf(path) -- Roblox can't show a video file, so a small picture of every saved one is kept
	return "ColorOS17/Cache/" .. string.gsub(string.match(path, "[^/]*$"), "%.%w+$", "") .. ".jpg"
end

pcall(function()
	local paths = listfiles("ColorOS17/DCIM/Photos") or {}
	local function When(path) -- the name has the date in it
		return string.match(path, "_(%d+_%d+[^/\\]*)$") or string.match(path, "[^/\\]*$")
	end
	table.sort(paths, function(a, b) return When(a) > When(b) end) -- newest first
	for _, path in ipairs(paths) do
		path = string.gsub(path, "\\", "/")
		local ending = string.lower(string.match(path, "%.(%w+)$") or "")
		if ending == "png" or ending == "jpg" or ending == "jpeg" then
			local ok, id = pcall(getcustomasset, path)
			if ok and id then
				table.insert(Gallery.List, { Image = id, File = path })
			end
		elseif ending == "mp4" then
			local film = { Video = true, File = path, Poster = Gallery.PosterOf(path), Length = State:Get("Session.VideoLengths")[path] }
			local ok, id = pcall(function() return isfile(film.Poster) and getcustomasset(film.Poster) end)
			film.Image, film.Poster = ok and id or "", ok and id and film.Poster or nil
			table.insert(Gallery.List, film)
		end
	end
end)

-- Width divided by height of a photo. read: readfile, or a stand-in for the tests.
function Gallery.Shape(photo, read)
	if photo.Cut then
		return photo.Cut.Width / photo.Cut.Height
	elseif not photo.Shape and photo.Video and not photo.Poster then
		photo.Shape = SCREEN_W / 450 -- like the viewfinder
	elseif not photo.Shape and photo.File then
		pcall(function()
			local data = (read or readfile)(photo.Poster or photo.File)
			if string.sub(data, 2, 4) == "PNG" then
				photo.Shape = string.unpack(">I4", data, 17) / string.unpack(">I4", data, 21)
				return
			end
			local at = 3 -- JPEG: go from block to block until the one with the size
			while string.byte(data, at) == 0xFF do
				local kind = string.byte(data, at + 1)
				if kind >= 0xC0 and kind <= 0xC3 then
					photo.Shape = string.unpack(">I2", data, at + 7) / string.unpack(">I2", data, at + 5)
					return
				end
				at = at + 2 + string.unpack(">I2", data, at + 2)
			end
		end)
	end
	local screen = workspace.CurrentCamera.ViewportSize
	return photo.Shape or screen.X / screen.Y
end

-- Draws a photo or the first picture of a video so that it covers a box of width x height phone pixels.
-- Returns a function that fits it to a new size, and the object that shows it.
function Gallery.Draw(parent, photo, width, height)
	local film = photo.Video and photo.Content ~= nil
	local image = New(film and "VideoFrame" or "ImageLabel", nil, {
		Name = "Photo", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = parent.ZIndex + 1,
	})
	if film then
		image.VideoContent = photo.Content
	else
		image.ScaleType = photo.Cut and Enum.ScaleType.Stretch or Enum.ScaleType.Crop
		if photo.Content then
			image.ImageContent = photo.Content
		else
			image.Image = photo.Image
		end
	end
	if not photo.Cut then
		image.Parent = parent
		return function() end, image
	end
	-- Roblox photographs the whole window. Only the part that was in the viewfinder is shown.
	local cut = photo.Cut
	local frame = New("Frame", parent, {
		Name = "PhotoCut", ClipsDescendants = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundTransparency = 1, ZIndex = parent.ZIndex + 1,
	})
	image.Size = UDim2.new(cut.FullWidth / cut.Width, 0, cut.FullHeight / cut.Height, 0)
	image.Position = UDim2.new(-cut.X / cut.Width, 0, -cut.Y / cut.Height, 0)
	image.Parent = frame
	local function Fit(newWidth, newHeight)
		local scale = math.max(newWidth / cut.Width, newHeight / cut.Height)
		frame.Size = UDim2.new(0, cut.Width * scale, 0, cut.Height * scale)
	end
	Fit(width, height)
	return Fit, image
end

-- Where the viewfinder is on the whole screen, which is what Roblox photographs and records
function Gallery.CutOf(viewfinder)
	local corner, size, screen = viewfinder.AbsolutePosition + GuiService:GetGuiInset(), viewfinder.AbsoluteSize, workspace.CurrentCamera.ViewportSize
	return { X = corner.X, Y = corner.Y, Width = size.X, Height = size.Y, FullWidth = screen.X, FullHeight = screen.Y }
end

-- Takes a picture. cut = the part of the screen to keep, or nil for what is inside viewfinder
function Gallery.Take(cut, viewfinder, onDone)
	if Gallery.Busy then
		return
	end
	Gallery.Busy = true
	cut = cut or Gallery.CutOf(viewfinder)
	local hidden, finished, at = false, false, 0

	local function Finish(photo, problem)
		if finished then
			return
		end
		finished = true
		Gallery.Busy = false
		if not Running then
			return
		end
		if hidden then
			Chassis2D.ShowGui()
		end
		if photo then
			photo.Cut, photo.At = cut, at
			table.insert(Gallery.List, 1, photo)
			GalleryChanged()
			-- With the web helper, and where the game lets scripts read it, every photo becomes a file by itself
			photo.Saving = true
			task.spawn(function()
				if not Gallery.FromPC(photo) then
					Gallery.Quiet = Gallery.Quiet or not Gallery.WriteFile(photo)
				end
				photo.Saving = false
				Gallery.Mark()
			end)
		else
			Toast(problem or "Roblox did not give a photo")
		end
		onDone(photo)
	end
	task.delay(5, Finish)

	task.spawn(function()
		-- let the game draw the view for the photo first
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		at = DateTime.now().UnixTimestampMillis
		-- The new way leaves every menu out of the picture by itself
		local ok = pcall(function()
			CaptureService:TakeScreenshotCaptureAsync(function(result, capture)
				if result == Enum.ScreenshotCaptureResult.Success and capture then
					Finish({ Content = Content.fromObject(capture), Capture = capture })
				elseif result == Enum.ScreenshotCaptureResult.NoSpaceOnDevice then
					Finish(nil, "No space left for photos")
				else
					Finish(nil)
				end
			end, { UICaptureMode = Enum.UICaptureMode.None })
		end)
		if ok or finished then
			return
		end
		-- The old way: hide the phone for a moment
		hidden = true
		Chassis2D.ShowGui(false)
		RunService.RenderStepped:Wait()
		RunService.RenderStepped:Wait()
		at = DateTime.now().UnixTimestampMillis
		local worked = Gallery.Ask(5, function()
			CaptureService:CaptureScreenshot(function(id)
				Finish({ Image = id, Capture = id })
			end)
		end)
		if not worked then
			Finish(nil, "Photos do not work in this game")
		end
	end)
end

-- Records a video of what is inside viewfinder. Roblox records the whole screen without the menus, at most 30 seconds. The phone shows the
-- part of it that the viewfinder showed, and the web helper cuts the file. onDone gets the video, or nil.
-- Roblox throws a recording away once nobody holds its capture, so the video keeps it.
function Gallery.Record(viewfinder, onDone)
	if Gallery.Film or Gallery.Busy then
		return
	end
	local film = { Video = true, At = DateTime.now().UnixTimestampMillis, Cut = Gallery.CutOf(viewfinder) }
	Gallery.Film = film
	function film.Finish(problem)
		if Gallery.Film ~= film then
			return
		end
		Gallery.Film = nil
		if not Running then
			return
		end
		if problem then
			Toast(problem)
		end
		if film.Content then
			table.insert(Gallery.List, 1, film)
			GalleryChanged()
			film.Saving = true
			task.spawn(function()
				Gallery.FromPC(film)
				film.Saving = false
				Gallery.Mark()
			end)
		end
		onDone(film.Content and film or nil)
	end
	task.spawn(function()
		local answer
		local asked = Gallery.Ask(5, function()
			answer = CaptureService:StartVideoCaptureAsync(function(result, capture)
				if capture and Gallery.Film == film then
					film.Content, film.Capture, film.Length = Content.fromObject(capture), capture, capture.TimeLength
				end
				film.Finish(result == Enum.VideoCaptureResult.TimeLimitReached and "Roblox records at most 30 seconds"
					or result == Enum.VideoCaptureResult.ScreenSizeChanged and "The window changed its size, so the video ended"
					or not capture and "Roblox did not give a video" or nil)
			end, { UICaptureMode = Enum.UICaptureMode.None })
			if answer == Enum.VideoCaptureStartedResult.Success and Gallery.Film ~= film then -- it started too late, nobody waits for it
				CaptureService:StopVideoCapture()
			end
		end)
		if not asked or answer ~= Enum.VideoCaptureStartedResult.Success then
			film.Finish(answer == Enum.VideoCaptureStartedResult.CapturingAlready and "Something else is recording already"
				or answer == Enum.VideoCaptureStartedResult.NoDeviceSupport and "This device can't record videos"
				or answer == Enum.VideoCaptureStartedResult.NoSpaceOnDevice and "No space left for videos"
				or "Videos do not work in this game")
			return
		end
		film.From = os.clock()
		if film.Stopped then
			film.Stopped = nil
			Gallery.StopFilm()
		end
	end)
end
function Gallery.StopFilm()
	local film = Gallery.Film
	if not film or film.Stopped then
		return
	end
	film.Stopped = true
	if film.From then -- otherwise it stops as soon as it has started
		pcall(function() CaptureService:StopVideoCapture() end)
		task.delay(5, film.Finish, "Roblox did not give a video")
	end
end

-- Asks Roblox something in a thread of its own. Some executors block these functions, and then the thread that calls one never goes on.
-- Returns whether it worked, and the answer.
function Gallery.Ask(seconds, work)
	local done, ok, answer = false, false, nil
	local thread = task.spawn(function()
		ok, answer = pcall(work)
		done = true
	end)
	local stop = os.clock() + seconds
	while not done and Running and coroutine.status(thread) ~= "dead" and os.clock() < stop do
		task.wait(0.1)
	end
	return ok, answer
end

function Gallery.NewFile(video)
	local name, ending = "ColorOS17/DCIM/Photos/" .. (video and "VID_" or "IMG_") .. os.date("%Y%m%d_%H%M%S"), video and ".mp4" or ".png"
	local path, number = name .. ending, 1
	while isfile(path) do
		number = number + 1
		path = name .. "_" .. number .. ending
	end
	return path
end

-- Tries to read the photo's pixels and write them to a file. Returns true when that worked.
-- Roblox only lets scripts read a photo that is saved in its Captures, and only in games that allow it.
function Gallery.WriteFile(photo, savedId)
	if photo.Video then
		return false
	end
	local tries = {}
	local function Add(id)
		if type(id) == "string" and id ~= "" then
			table.insert(tries, id)
		end
	end
	Add(savedId)
	pcall(function()
		Add(type(photo.Capture) == "string" and photo.Capture or photo.Capture.LocalId)
	end)
	local image
	local function Attempt(content)
		if not image then
			local ok, result = pcall(function()
				return game:GetService("AssetService"):CreateEditableImageAsync(content)
			end)
			image = ok and result or nil
		end
	end
	for _, id in ipairs(tries) do
		Attempt(Content.fromUri(id))
	end
	if photo.Content then
		Attempt(photo.Content)
	end
	if not image then
		return false
	end
	local worked = pcall(function()
		local cut = photo.Cut or { X = 0, Y = 0, Width = 1, Height = 1, FullWidth = 1, FullHeight = 1 }
		local x, y = image.Size.X / cut.FullWidth, image.Size.Y / cut.FullHeight -- Roblox may have made it smaller
		local left, top = math.max(math.floor(cut.X * x + 0.5), 0), math.max(math.floor(cut.Y * y + 0.5), 0)
		local width = math.min(math.floor(cut.Width * x + 0.5), image.Size.X - left)
		local height = math.min(math.floor(cut.Height * y + 0.5), image.Size.Y - top)
		local pixels = image:ReadPixelsBuffer(Vector2.new(left, top), Vector2.new(width, height))
		local path = Gallery.NewFile()
		BlurEngine.SavePng(path, pixels, width, height)
		photo.File = path
	end)
	pcall(function()
		image:Destroy()
	end)
	return worked
end

function Gallery.Mark()
	for _, mark in ipairs(table.clone(Gallery.Marks)) do
		Guard(mark)
	end
end

-- Hands the real picture to the share list of the phone or computer, where you can save it. Returns whether you took it.
local function Share(photo)
	local answer
	local asked = Gallery.Ask(5, function()
		local content = type(photo.Capture) == "string" and Content.fromUri(photo.Capture) or Content.fromObject(photo.Capture)
		CaptureService:PromptShareCapture(content, "", function() answer = true end, function() answer = false end)
	end)
	local stop = os.clock() + 120
	while asked and answer == nil and Running and os.clock() < stop do
		task.wait(0.1)
	end
	return answer == true, asked
end

-- The save button. A file in the workspace folder if the web helper is there or the game allows that. Some only do for pictures that are in Roblox's own
-- Captures (Roblox asks you itself), so that is tried once in every game. Otherwise the share list.
function Gallery.Save(photo)
	if photo.Saving or photo.File then
		return
	end
	photo.Saving = true
	Gallery.Mark()
	task.spawn(function()
		local savedId
		local written = Gallery.FromPC(photo) or Gallery.WriteFile(photo)
		local refused, place = State:Get("Session.NoPhotoFiles"), tostring(game.PlaceId)
		if not written and not photo.Saved and not refused[place] then
			Gallery.Ask(30, function()
				CaptureService:PromptCaptureGalleryPermissionAsync(Enum.CaptureGalleryPermission.ReadAndUpload)
			end)
			local link
			pcall(function()
				link = CaptureService.UserCaptureSaved:Connect(function(id)
					savedId = tostring(id)
				end)
			end)
			local answer
			local asked = Gallery.Ask(5, function()
				CaptureService:PromptSaveCapturesToGallery({ photo.Capture }, function(results)
					answer = results[photo.Capture] == true
				end)
			end)
			local stop = os.clock() + 60
			while asked and answer == nil and Running and os.clock() < stop do
				task.wait(0.1)
			end
			photo.Saved = answer == true
			stop = os.clock() + 1.5
			while photo.Saved and not savedId and os.clock() < stop do
				task.wait(0.1)
			end
			if link then
				link:Disconnect()
			end
			if photo.Saved then
				written = Gallery.WriteFile(photo, savedId)
				if not written then
					refused[place] = true
					State:Set("Session.NoPhotoFiles", refused)
				end
			end
		end
		local shared, asked = false, true
		if not written and Running then
			Toast(photo.Video and "On a PC the web helper saves videos. Here you can use the share list" or "This game keeps its photos. Save the picture from the share list")
			shared, asked = Share(photo)
			photo.Shared = photo.Shared or shared
		end
		photo.Saving = false
		if not Running then
			return
		end
		if written then
			Toast("Saved in ColorOS17/DCIM/Photos")
		elseif not asked then
			Toast(photo.Saved and "Saved in Roblox Captures only. This game does not let the phone save files" 
				or "Roblox does not let the phone save " .. (photo.Video and "videos" or "photos") .. ". On a PC, start the web helper")
		end
		Gallery.Mark()
	end)
end

-- Shows photos that were saved in Roblox's Captures in this game before
function Gallery.LoadSaved()
	task.spawn(function()
		local ok, allowed = Gallery.Ask(60, function()
			return CaptureService:PromptCaptureGalleryPermissionAsync(Enum.CaptureGalleryPermission.ReadAndUpload)
		end)
		if not Running then return end
		if not ok or not allowed then
			Toast(ok and "Not allowed" or "Roblox did not open its Captures")
			return
		end
		local pages
		local read, result = Gallery.Ask(30, function()
			local answer, list = CaptureService:ReadCapturesFromGalleryAsync({ Enum.CaptureType.Screenshot })
			pages = list
			return answer
		end)
		if not Running then return end
		if not read or result ~= Enum.ReadCapturesFromGalleryResult.Success then
			Toast("Roblox did not open its Captures")
			return
		end
		local known, added = {}, 0
		for _, photo in ipairs(Gallery.List) do
			if photo.Saved and photo.Capture and type(photo.Capture) ~= "string" then
				known[photo.Capture.LocalId] = true
			end
		end
		for _, capture in ipairs(pages:GetCurrentPage()) do -- the first page is enough and keeps memory low
			if not known[capture.LocalId] then
				table.insert(Gallery.List, { Content = Content.fromObject(capture), Capture = capture, Saved = true })
				added = added + 1
			end
		end
		Toast(added > 0 and added .. " photos found" or "No saved photos in this game")
		GalleryChanged()
	end)
end

function Gallery.Delete(photo)
	photo.Gone = true
	if photo.File then
		pcall(delfile, photo.File)
	end
	if photo.Poster then
		pcall(delfile, photo.Poster)
	end
	if photo.Video and photo.File then
		local lengths = State:Get("Session.VideoLengths")
		lengths[photo.File] = nil
		State:Set("Session.VideoLengths", lengths)
	end
	local index = table.find(Gallery.List, photo)
	if index then
		table.remove(Gallery.List, index)
	end
	GalleryChanged()
end

--=====================================================================
-- APP SCREENS
--=====================================================================

local Views = {}

-----------------------------------------------------------------------
-- 2. MESSAGES (Threads, Full Chat View, Interactive Typing)
-----------------------------------------------------------------------
local threads = {
	{ Sender = "OPPO Service", Msg = "Welcome to ColorOS 17. Discover Aquamorphic 2.0 design.", Time = "10:24 AM", Initials = "OP" },
	{ Sender = "Sarah Chen", Msg = "Check out the photos from the Find X9 camera launch!", Time = "Yesterday", Initials = "SC" },
	{ Sender = "Alex Rivera", Msg = "Are you ready for the presentation today?", Time = "Oct 28", Initials = "AR" },
	{ Sender = "David Kim", Msg = "Thanks for sending the system specifications over.", Time = "Oct 26", Initials = "DK" },
	{ Sender = "System Security", Msg = "Security database updated to November 2026 patch.", Time = "Oct 24", Initials = "SS" },
}

Views["Messages"] = function()
	SetAppTheme(false, RGB(246, 247, 250))

	local SearchCard = CreateCard(ContentFrame, UDim2.new(1, -32, 0, 36), UDim2.new(0, 16, 0, 6), RGB(238, 239, 242), 0)
	New("TextLabel", SearchCard, {
		Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 16, 0, 0), BackgroundTransparency = 1,
		Text = "Search messages...", TextColor3 = RGB(150, 150, 160), TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left, Weight = "Regular", ZIndex = SearchCard.ZIndex + 1,
	})

	local ThreadsList = New("ScrollingFrame", ContentFrame, {
		Name = "ThreadsList", Size = UDim2.new(1, 0, 1, -54), Position = UDim2.new(0, 0, 0, 50),
		BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = RGB(180, 180, 190),
		CanvasSize = UDim2.new(0, 0, 0, 400), ZIndex = 37,
	})

	-- Chat Thread Detail View
	local ChatView = New("Frame", ContentFrame, {
		Name = "ChatDetailView", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(246, 247, 250),
		ZIndex = 45, Visible = false,
	})

	local ChatHeader = New("Frame", ChatView, {
		Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = WHITE, ZIndex = 46,
	})

	local ChatBack = New("TextButton", ChatHeader, {
		Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(0, 12, 0.5, -16), BackgroundTransparency = 1,
		Text = "<", TextColor3 = RGB(20, 20, 25), TextSize = 18, Weight = "Bold", ZIndex = 47,
	})

	local ChatSender = New("TextLabel", ChatHeader, {
		Size = UDim2.new(1, -100, 1, 0), Position = UDim2.new(0, 48, 0, 0), BackgroundTransparency = 1,
		Text = "Sender", TextColor3 = RGB(20, 20, 25), TextSize = 15, Weight = "Bold",
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 47,
	})

	AppBack = function()
		local wasOpen = ChatView.Visible
		ChatView.Visible = false
		return wasOpen
	end
	OnClick(ChatBack, function() AppBack() end)

	local MessagesScroll = New("ScrollingFrame", ChatView, {
		Size = UDim2.new(1, -24, 1, -130), Position = UDim2.new(0, 12, 0, 50), BackgroundTransparency = 1,
		ScrollBarThickness = 2, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 46,
	})

	New("UIListLayout", MessagesScroll, {
		Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder,
	})

	local InputBar = New("Frame", ChatView, {
		Size = UDim2.new(1, 0, 0, 74), Position = UDim2.new(0, 0, 1, -74), BackgroundColor3 = WHITE,
		ZIndex = 47,
	})

	local MsgBox = New("TextBox", InputBar, {
		Size = UDim2.new(1, -74, 0, 34), Position = UDim2.new(0, 16, 0, 8),
		BackgroundColor3 = RGB(240, 241, 244), Text = "", PlaceholderText = "Text message...",
		TextColor3 = RGB(20, 20, 25), PlaceholderColor3 = RGB(150, 150, 160), TextSize = 13, Weight = "Regular",
		ClearTextOnFocus = false, ZIndex = 48,
	})
	Round(MsgBox, 17)

	local SendBtn = New("TextButton", InputBar, {
		Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(1, -50, 0, 8),
		BackgroundColor3 = RGB(0, 198, 105), Text = ">", TextColor3 = WHITE, TextSize = 15,
		Weight = "Bold", ZIndex = 48,
	})
	Round(SendBtn)

	local openThread
	local function AddBubble(text, isSent)
		-- full-width row, so the list layout cannot pull sent messages to the left
		local row = New("Frame", MessagesScroll, {
			Name = "Bubble", Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1, LayoutOrder = #MessagesScroll:GetChildren(), ZIndex = 47,
		})
		local bubble = New("TextLabel", row, {
			AnchorPoint = Vector2.new(isSent and 1 or 0, 0), Position = UDim2.new(isSent and 1 or 0, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.XY, BackgroundColor3 = isSent and RGB(0, 198, 105) or WHITE, Text = text,
			TextColor3 = isSent and WHITE or RGB(20, 20, 25), TextSize = 12, TextWrapped = true, Weight = "Regular",
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 47,
		})
		Round(bubble, 16)
		New("UISizeConstraint", bubble, { MaxSize = Vector2.new(230, 2000) })
		New("UIPadding", bubble, {
			PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 9),
			PaddingBottom = UDim.new(0, 9),
		})
	end

	local function Send()
		if openThread and string.find(MsgBox.Text, "%S") then
			openThread.Sent = openThread.Sent or {}
			table.insert(openThread.Sent, MsgBox.Text)
			AddBubble(MsgBox.Text, true)
			MsgBox.Text = ""
		end
	end
	SendBtn.MouseButton1Click:Connect(Send)
	MsgBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then Send() end
	end)

	for i, t in ipairs(threads) do
		local item = New("TextButton", ThreadsList, {
			Name = "Thread_" .. tostring(i), Size = UDim2.new(1, -32, 0, 68),
			Position = UDim2.new(0, 16, 0, (i - 1) * 74), BackgroundColor3 = WHITE, Text = "",
			AutoButtonColor = false, ZIndex = 38,
		})
		Round(item, 16)

		local av = New("Frame", item, {
			Size = UDim2.new(0, 44, 0, 44), Position = UDim2.new(0, 12, 0.5, -22),
			BackgroundColor3 = RGB(0, 198, 105), ZIndex = 39,
		})
		Round(av)

		New("TextLabel", av, {
			Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = t.Initials,
			TextColor3 = WHITE, TextSize = 14, Weight = "Bold", ZIndex = 40,
		})

		New("TextLabel", item, {
			Size = UDim2.new(1, -140, 0, 20), Position = UDim2.new(0, 66, 0, 14), BackgroundTransparency = 1,
			Text = t.Sender, TextColor3 = RGB(20, 20, 25), TextSize = 14, Weight = "Bold",
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 39,
		})

		New("TextLabel", item, {
			Size = UDim2.new(1, -80, 0, 18), Position = UDim2.new(0, 66, 0, 36), BackgroundTransparency = 1,
			Text = t.Msg, TextColor3 = RGB(120, 120, 130), TextSize = 11, Weight = "Regular",
			TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 39,
		})

		New("TextLabel", item, {
			Size = UDim2.new(0, 70, 0, 16), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 16),
			BackgroundTransparency = 1, Text = t.Time, TextColor3 = RGB(150, 150, 160), TextSize = 10,
			Weight = "Regular", TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 39,
		})

		item.MouseButton1Click:Connect(function()
			ChatSender.Text = t.Sender
			for _, c in ipairs(MessagesScroll:GetChildren()) do
				if c:IsA("Frame") then c:Destroy() end
			end
			openThread = t
			AddBubble(t.Msg, false)
			for _, text in ipairs(t.Sent or {}) do
				AddBubble(text, true)
			end
			ChatView.Visible = true
		end)
	end
end

-----------------------------------------------------------------------
-- 3. CAMERA
-- The viewfinder is a hole in the phone: you look at the real game through it, with everything in it.
-- While the app is open the game's camera sits where the phone's lens is, and zoom is its field of view.
-----------------------------------------------------------------------
local Lens = { Selfie = false, Zoom = 1, Turn = Vector2.new(0, 0), Low = math.log(0.5), High = math.log(120), Top = 104, Tall = 450 }
ApplicationsManager.Lens = Lens
do
	local own, given, fov -- how the game has its camera, what it got back last time, and its field of view
	local WIDE, LEAST = 0.866, math.tan(math.rad(0.5)) -- half the height you see from 1 stud away, at 1x and at Roblox's limit
	local BACK, STEP = "ColorOS17_LensBack", "ColorOS17_Lens"
	-- The viewfinder of the open app, also while its window is still smaller: its corner and size on your screen
	function Lens.Place()
		local screen, size = Chassis2D.DisplayScreen.AbsolutePosition, Chassis2D.DisplayScreen.AbsoluteSize
		return screen + Vector2.new(0, size.Y * Lens.Top / SCREEN_H), Vector2.new(size.X, size.Y * Lens.Tall / SCREEN_H)
	end
	local across, up, part = 0, 0, 0.4 -- middle of the viewfinder from the middle of the screen, and its part of the height

	-- Roblox shows 1 to 120 degrees. So 0.5x is exactly 120 degrees, and 120x exactly 1 degree.
	local function HalfView(zoom)
		return zoom <= 1 and WIDE / zoom or WIDE / zoom ^ (math.log(WIDE / LEAST) / math.log(120))
	end

	local function LensPlace(look)
		local character = LocalPlayer.Character
		local head = character and character:FindFirstChild("Head")
		if not head then
			return look
		end
		local forward = look.LookVector
		if Lens.Selfie then
			local flat = Vector3.new(forward.X, 0, forward.Z)
			flat = flat.Magnitude > 0.05 and flat.Unit or head.CFrame.LookVector
			return CFrame.lookAt(head.Position + flat * Motion.SelfieReach + Vector3.new(0, 0.3, 0), head.Position)
		end
		-- in front of the phone, but never inside a wall
		local reach = 2.4
		local ignore = RaycastParams.new()
		ignore.FilterDescendantsInstances = { character }
		local wall = workspace:Raycast(head.Position, forward * (reach + 0.4), ignore)
		if wall then
			reach = math.max((wall.Position - head.Position).Magnitude - 0.4, 0)
		end
		return look - look.Position + head.Position + forward * reach
	end

	-- The game's view with its look turned (in radians), around your head like Roblox does it
	local function Turned(view, right, higher)
		local x, y = view:ToOrientation()
		local new = CFrame.fromOrientation(math.clamp(x + higher, -1.4, 1.4), y - right, 0)
		local head = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Head")
		local middle = head and head.Position or view.Position
		local offset = (view - view.Position):Inverse() * CFrame.new(view.Position - middle)
		return CFrame.new(middle) * new * CFrame.new(offset.Position)
	end

	-- Zoomed in, a small turn of the game's camera moves the picture a lot, so only a part of it counts
	local function Steady(view)
		if given and Lens.Zoom > 1.01 then
			local x, y = view:ToOrientation()
			local oldX, oldY = given:ToOrientation()
			local right, higher = (oldY - y + math.pi) % (2 * math.pi) - math.pi, x - oldX
			local size = math.abs(right) + math.abs(higher)
			if size > 1e-5 and size < 0.8 then -- a bigger jump is the game showing something else
				local most = 1 / Lens.Zoom - 1
				return Turned(view, right * most, higher * most)
			end
		end
		return view
	end

	-- Roblox's own camera script must see its own view, not ours, so it is put back before that script runs
	local function GiveBack()
		if own then
			local turn = Lens.Turn
			if turn.X ~= 0 or turn.Y ~= 0 then
				own = Turned(own, turn.X, turn.Y)
				Lens.Turn = Vector2.new(0, 0)
			end
			workspace.CurrentCamera.CFrame = own
			own, given = nil, own
		end
	end

	-- What the photo has to show: narrows the view until the viewfinder's part fills the whole screen, so it gets as sharp
	-- as possible. Returns where that part is on the screen.
	function Lens.Sharpen(on)
		if not on then
			Lens.Shot = nil
			return nil
		end
		local screen, _, window = workspace.CurrentCamera.ViewportSize, Lens.Place()
		local want = HalfView(Lens.Zoom) * window.Y / screen.Y -- half the height inside the viewfinder
		local fits = math.max(1, window.X / window.Y * screen.Y / screen.X)
		Lens.Shot = math.max(want * fits, LEAST)
		local height = screen.Y * want / Lens.Shot
		local width = height * window.X / window.Y
		return {
			X = (screen.X - width) / 2, Y = (screen.Y - height) / 2, Width = width, Height = height,
			FullWidth = screen.X, FullHeight = screen.Y,
		}
	end

	local function Look()
		local camera = workspace.CurrentCamera
		own = camera.CFrame
		Guard(function()
			own = Steady(own)
			local screen, corner, size = camera.ViewportSize, Lens.Place()
			local middle = corner + size / 2 + GuiService:GetGuiInset()
			across, up = (middle.X - screen.X / 2) / (screen.Y / 2), (screen.Y / 2 - middle.Y) / (screen.Y / 2)
			part = size.Y / screen.Y
			local half, before = Lens.Shot or HalfView(Lens.Zoom), math.tan(math.rad(fov) / 2)
			local place = LensPlace(own)
			if not Lens.Shot then -- turn a little, so that the middle of the viewfinder is what you look at
				place = place * CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(across * half, up * half, -1)):Inverse()
			end
			local open = math.clamp(Lens.Open.Value, 0, 1)
			camera.CFrame = open == 1 and place or own:Lerp(place, open)
			camera.FieldOfView = math.clamp(math.deg(2 * math.atan(before * (half / before) ^ open)), 1, 120)
		end)
	end

	local function Drop()
		if fov then
			RunService:UnbindFromRenderStep(BACK)
			RunService:UnbindFromRenderStep(STEP)
			GiveBack()
			workspace.CurrentCamera.FieldOfView = fov
			fov, given, Lens.Shot = nil, nil, nil
		end
	end

	-- 0 = your own view, 1 = through the lens
	Lens.Open = Spring.new(0, Motion.LensOpen, nil, function(open)
		if open == 0 then
			Drop()
		end
	end)

	-- atOnce: no glide back, the view is the game's again right away
	function Lens.Set(on, atOnce)
		if on and not fov then
			local after = Enum.RenderPriority.Camera.Value
			fov, given = workspace.CurrentCamera.FieldOfView, nil
			RunService:BindToRenderStep(BACK, after - 1, GiveBack)
			RunService:BindToRenderStep(STEP, after + 1, Look)
		end
		if on or not atOnce then
			Lens.Open:SetTarget(on and 1 or 0)
		else
			Lens.Open:SnapTo(0)
			Drop()
		end
	end
	Keep(function()
		Lens.Set(false, true)
	end)
	State:Bind("Power.ScreenAwake", function(awake)
		if not awake then
			Lens.Set(false, true)
		end
	end)
end

-- Black over the game behind the phone while the view narrows for a photo. Photos leave every menu out, so it is not in them.
Lens.Curtain = New("Frame", Chassis2D.ScreenGui, {
	Name = "ShotCurtain", Size = UDim2.new(1, 0, 1, 200), Position = UDim2.new(0, 0, 0, -100), BackgroundColor3 = RGB(0, 0, 0),
	ZIndex = -5, Visible = false,
})

Views["Camera"] = function()
	local BLACK, DARK, YELLOW, RED = RGB(0, 0, 0), RGB(28, 28, 32), RGB(255, 137, 51), RGB(240, 50, 50)
	local TOP, TALL = Lens.Top, Lens.Tall -- the viewfinder, in pixels of the phone's screen. It is 3:4 like the photos.
	SetAppTheme(true, BLACK)
	Lens.Selfie, Lens.Zoom, Lens.Turn = false, 1, Vector2.new(0, 0)
	HeaderBar.Visible = false
	Keep(function()
		HeaderBar.Visible = true
	end)

	-- Black parts around the hole
	for _, box in ipairs({ { 0, TOP }, { SCREEN_H - 6, 6 } }) do
		Keep(New("Frame", Stage, {
			Name = "CameraBlack", Size = UDim2.new(1, 0, 0, box[2]), Position = UDim2.new(0, 0, 0, box[1]), BackgroundColor3 = BLACK, ZIndex = 35,
		}))
	end
	local BottomBar = New("Frame", ContentFrame, {
		Name = "CameraControls", Size = UDim2.new(1, 0, 1, 82 - TOP - TALL), Position = UDim2.new(0, 0, 0, TOP + TALL - 82),
		BackgroundColor3 = BLACK, ZIndex = 38,
	})
	local Viewfinder = New("TextButton", ContentFrame, {
		Name = "Viewfinder", Size = UDim2.new(1, 0, 0, TALL), Position = UDim2.new(0, 0, 0, TOP - 82), BackgroundColor3 = BLACK,
		ClipsDescendants = true, Text = "", AutoButtonColor = false, ZIndex = 37,
	})

	-- A button with a picture, or with a word when the picture file is missing
	local function IconButton(parent, name, file, word, size, place, back)
		local button = New("TextButton", parent, {
			Name = name, Size = UDim2.new(0, size, 0, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = place,
			BackgroundColor3 = back or DARK, Text = "", TextColor3 = WHITE, TextSize = 9, Weight = "Bold", AutoButtonColor = false, ZIndex = 40,
		})
		Round(button)
		local image = New("ImageLabel", button, {
			Name = "Icon", Size = UDim2.new(0, 22, 0, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundTransparency = 1, Image = Asset("CC/" .. file .. ".png"), ZIndex = 41,
		})
		button.Text = image.Image == "" and word or ""
		Pressable(button, button)
		return button, image
	end

	-- Everything that changes the picture is a real effect on the game's view, so it is in the photo too
	local live, mode, light, filter = false, "PHOTO", 0, "Original"
	local FILTERS = {
		{ "Original", 0, 0, 0, WHITE }, { "Vivid", 0, 0.08, 0.35, WHITE }, { "Warm", 0.02, 0.02, 0.1, RGB(255, 236, 208) },
		{ "Cool", 0.01, 0.02, 0, RGB(212, 230, 255) }, { "Mono", 0, 0.12, -1, WHITE },
	}
	local grade, depth, haze
	local function Drop(effect)
		if effect then
			effect:Destroy()
		end
	end
	local function ShowEffects()
		Drop(grade)
		Drop(depth)
		grade, depth = nil, nil
		if not live then
			return
		end
		local night = mode == "NIGHT"
		if night or light ~= 0 or filter ~= "Original" then
			for _, look in ipairs(FILTERS) do
				if look[1] == filter then
					grade = New("ColorCorrectionEffect", workspace.CurrentCamera, {
						Brightness = look[2] + light * 0.08 + (night and 0.12 or 0), Contrast = look[3] + (night and 0.15 or 0),
						Saturation = look[4], TintColor = look[5],
					})
				end
			end
		end
		if mode == "PORTRAIT" then
			depth = New("DepthOfFieldEffect", workspace.CurrentCamera, {
				FocusDistance = Lens.Selfie and Motion.SelfieReach or 8, InFocusRadius = Lens.Selfie and 2 or 6, FarIntensity = 0.6, NearIntensity = 0,
			})
		end
	end
	-- A short blur while the camera starts or changes, like the real one
	local HazeSpring, behindPanel = nil, 0
	local function ShowHaze()
		local size = math.max(HazeSpring.Value, Gallery.Film and 0 or behindPanel) -- the blur behind a panel would be in the video
		if live and size > 0.2 then
			haze = haze or New("BlurEffect", workspace.CurrentCamera, {})
			haze.Size = size
		else
			Drop(haze)
			haze = nil
		end
	end
	HazeSpring = Spring.new(0, Motion.LensHaze, ShowHaze)
	function Chassis2D.LensBlur(size)
		if behindPanel ~= size then
			behindPanel = size
			ShowHaze()
		end
	end
	Keep(function() Chassis2D.LensBlur = nil end)
	local function Haze()
		HazeSpring:SnapTo(Motion.LensHazeSize)
		HazeSpring:SetTarget(0)
	end

	-- The hole is open while the app is, and already while it grows out of its icon. Anything else that moves closes it.
	local Hole = Spring.new(0, Motion.LensHole, function(open)
		Viewfinder.BackgroundTransparency = open
	end)
	local opening = false
	local function SetLive(on, early)
		if early or opening then
			opening = early
			Chassis2D.SetSeeThrough(on, early and Viewfinder or nil, Host.AbsolutePosition.Y + Host.AbsoluteSize.Y - Window.Corner.CornerRadius.Offset * 0.4)
		elseif on ~= live then
			Chassis2D.SetSeeThrough(on)
		end
		if on == live then
			return
		end
		live = on
		Host.BackgroundTransparency = on and 1 or 0
		Lens.Set(on)
		if early then
			Hole:SnapTo(1)
		elseif on then
			Hole:SetTarget(1)
		else
			Hole:SnapTo(0)
			HazeSpring:SnapTo(0)
		end
		ShowEffects()
	end

	-- Framing grid
	for index = 1, 2 do
		for _, upright in ipairs({ true, false }) do
			local at = index / 3
			New("Frame", Viewfinder, {
				Name = "Grid", BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, ZIndex = 38,
				Size = upright and UDim2.new(0, 1, 1, 0) or UDim2.new(1, 0, 0, 1),
				Position = upright and UDim2.new(at, 0, 0, 0) or UDim2.new(0, 0, at, 0),
			})
		end
	end

	-------------------------------------------------------------------
	-- Zoom: tap a number, drag along the numbers, pinch the picture or turn the mouse wheel
	-------------------------------------------------------------------
	local ZOOMS = { 0.5, 1, 2, 3.5, 7 }
	local LENSES = { { 0.5, 13 }, { 1, 26 }, { 2, 50 }, { 3.5, 85 }, { 7, 170 }, { 120, 2900 } } -- zoom and the lens in mm that belongs to it
	local function Millimetres(zoom)
		for index = 2, #LENSES do
			local a, b = LENSES[index - 1], LENSES[index]
			if zoom <= b[1] or index == #LENSES then
				return math.round(a[2] * (b[2] / a[2]) ^ (math.log(zoom / a[1]) / math.log(b[1] / a[1])))
			end
		end
	end
	local function ZoomText(zoom)
		return zoom >= 9.95 and string.format("%.0f", zoom) or (string.gsub(string.format("%.1f", zoom), "%.0$", ""))
	end

	local Row = New("TextButton", Viewfinder, {
		Name = "ZoomBar", Size = UDim2.new(0, 214, 0, 44), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -26),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 45,
	})
	local chips = {}
	local Extras = New("Frame", Viewfinder, { -- what makes room for the dial
		Name = "CameraExtras", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 42,
	})

	-- The dial: a big wheel, most of it below the picture, that turns under a fixed mark
	local DIAL_R, DIAL_H = 190, 99
	local Dial = New("CanvasGroup", Viewfinder, {
		Name = "ZoomDial", Size = UDim2.new(1, 0, 0, DIAL_H), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
		BackgroundTransparency = 1, GroupTransparency = 1, Visible = false, ZIndex = 44,
	})
	Round(New("Frame", Dial, {
		Name = "Wheel", Size = UDim2.new(0, DIAL_R * 2, 0, DIAL_R * 2), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, ZIndex = 44,
	}))
	local dialZoom = Label(Dial, "", 15, YELLOW, "Bold", UDim2.new(0, 90, 0, 18), UDim2.new(0.5, -45, 0, 32))
	dialZoom.Name = "DialZoom"
	local dialLens = Label(Dial, "", 10, RGB(200, 200, 206), "Medium", UDim2.new(0, 90, 0, 14), UDim2.new(0.5, -45, 0, 50))
	New("Frame", Dial, {
		Name = "Mark", Size = UDim2.new(0, 2, 0, 15), Position = UDim2.new(0.5, -1, 0, 6), BackgroundColor3 = YELLOW, ZIndex = 47,
	})
	local ticks, TICK = {}, 0.12 -- one line for every 0.12 of the zoom's logarithm
	for index = 1, 45 do
		ticks[index] = New("Frame", Dial, {
			Name = "Tick", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, ZIndex = 45,
		})
	end
	local numbers = {}
	for index, zoom in ipairs({ 0.5, 1, 2, 3.5, 7, 15, 30, 60, 120 }) do
		local text = Label(Dial, ZoomText(zoom), 10, WHITE, "Medium", UDim2.new(0, 30, 0, 14), UDim2.new(0, 0, 0, 0))
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		numbers[index] = { Text = text, At = math.log(zoom) }
	end
	local function OnDial(at, value, depthIn) -- place and angle of a zoom on the wheel
		local angle = (at - value) * Motion.DialTurn
		local r = DIAL_R - depthIn
		return SCREEN_W / 2 + math.sin(math.rad(angle)) * r, DIAL_R - math.cos(math.rad(angle)) * r, angle
	end
	local function DrawDial(value)
		local first = math.round(value / TICK) - (#ticks - 1) / 2
		for index, tick in ipairs(ticks) do
			local at = (first + index - 1) * TICK
			local x, y, angle = OnDial(at, value, 13)
			tick.Visible = y < DIAL_H + 6 and at > Lens.Low - 0.01 and at < Lens.High + 0.05
			if tick.Visible then
				tick.Size = UDim2.new(0, 1, 0, 8)
				tick.BackgroundTransparency = 0.35
				tick.Position = UDim2.new(0, x, 0, y)
				tick.Rotation = angle
			end
		end
		for _, number in ipairs(numbers) do
			local x, y, angle = OnDial(number.At, value, 30)
			number.Text.Visible = y < DIAL_H + 8 and math.abs(angle) > 11 -- the middle belongs to the big number
			number.Text.Position = UDim2.new(0, x, 0, y)
			number.Text.Rotation = angle
		end
		dialZoom.Text = ZoomText(math.exp(value)) .. "×"
		dialLens.Text = Millimetres(math.exp(value)) .. " mm"
	end

	-- the spring works with the logarithm of the zoom, so 1x to 2x feels as fast as 3.5x to 7x
	local ZoomSpring
	local lensUntil = 0 -- until when the chosen number shows the lens in mm
	local function DrawZoom()
		Lens.Zoom = math.exp(ZoomSpring.Value)
		local near = 1
		for index, zoom in ipairs(ZOOMS) do
			if Lens.Zoom >= zoom * 0.99 then near = index end
		end
		for index, chip in ipairs(chips) do
			local on = index == near
			chip.TextColor3 = on and YELLOW or WHITE
			chip.TextSize = on and os.clock() < lensUntil and 9 or 11.5
			chip.BackgroundTransparency = on and 0.35 or 1
			chip.Text = not on and ZoomText(ZOOMS[index]) or os.clock() < lensUntil and Millimetres(Lens.Zoom) .. "mm" or ZoomText(Lens.Zoom) .. "×"
		end
		if Dial.Visible then
			DrawDial(ZoomSpring.Value)
		end
	end
	ZoomSpring = Spring.new(0, Motion.Zoom, DrawZoom)
	Lens.Spring = ZoomSpring

	local dialUntil, dialHeld = 0, false
	local DialSpring = Spring.new(0, Motion.Dial, function(shown)
		shown = math.clamp(shown, 0, 1)
		local seen = shown > 0.01
		if seen and not Dial.Visible then
			DrawDial(ZoomSpring.Value)
		end
		Dial.Visible = seen
		Dial.GroupTransparency = 1 - shown
		for _, chip in ipairs(chips) do
			chip.Visible = shown < 0.5
		end
		Extras.Visible = shown < 0.5
	end)
	local function ShowDial()
		dialUntil = os.clock() + Motion.DialStays
		if DialSpring.Target ~= 1 then
			DialSpring:SetTarget(1)
		end
	end

	local zoomFrom, raw, zoomed, picked = 0, 0, false, false
	local Zooming = {
		Begin = function()
			zoomFrom, zoomed, picked = Harden(ZoomSpring:Catch(), Lens.Low, Lens.High), false, false
		end,
		Move = function(delta)
			zoomed = zoomed or math.abs(delta.X) > Motion.TapSlop
			if zoomed then
				dialHeld = true
				ShowDial()
				ZoomSpring:Hold(Soften(zoomFrom - delta.X / Motion.ZoomDrag, Lens.Low, Lens.High))
			end
		end,
		End = function(moved)
			dialHeld = false
			if not picked then -- Roblox sends the click before the finger is up: a tapped number keeps its zoom
				ZoomSpring:Release(math.clamp(ZoomSpring:Aim(moved), Lens.Low, Lens.High), moved)
			end
		end,
	}
	Drag(Row, Zooming)
	for index, zoom in ipairs(ZOOMS) do
		local chip = New("TextButton", Row, {
			Name = "Zoom_" .. zoom, Size = UDim2.new(0, 32.4, 0, 32.4), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, (index - 3) * 31, 0.5, 0), BackgroundColor3 = RGB(18, 18, 22), Weight = "Medium", AutoButtonColor = false, ZIndex = 46,
		})
		Round(chip)
		chips[index] = chip
		Drag(chip, Zooming)
		OnClick(chip, function()
			if not zoomed then
				picked = true
				if math.abs(ZoomSpring.Target - math.log(zoom)) < 0.01 then
					lensUntil = os.clock() < lensUntil and 0 or os.clock() + 2
					ZoomSpring:SetTarget(math.log(zoom))
				else
					ZoomSpring:SetTarget(math.log(zoom))
				end
				DrawZoom()
			end
		end)
	end
	ZoomSpring:SnapTo(0)

	-- On the picture: one finger looks around, two fingers zoom
	local last = Vector2.new(0, 0)
	Drag(Viewfinder, {
		Begin = function()
			last = Vector2.new(0, 0)
			if not live then
				return false
			end
		end,
		Move = function(delta)
			local step = (delta - last) * math.rad(Motion.LensTurn) / math.max(Lens.Zoom, 1)
			last = delta
			if live and not Lens.Selfie then
				Lens.Turn = Lens.Turn + Vector2.new(step.X, -step.Y)
			elseif live then
				Lens.Turn = Lens.Turn + Vector2.new(step.X, 0)
			end
		end,
		Pinch = function(_, ratio)
			if not dialHeld then
				dialHeld = true
				raw = Harden(ZoomSpring:Catch(), Lens.Low, Lens.High)
			end
			raw = raw + math.log(ratio)
			ShowDial()
			ZoomSpring:Hold(Soften(raw, Lens.Low, Lens.High))
		end,
		End = function()
			if dialHeld then
				dialHeld = false
				ZoomSpring:SetTarget(math.clamp(ZoomSpring.Value, Lens.Low, Lens.High), 0) -- a pinch stops where the fingers stop
			end
		end,
	})
	OnWheel(Viewfinder, function()
		return live
	end, function(way)
		ShowDial()
		ZoomSpring:SetTarget(math.clamp(ZoomSpring.Target + way * math.log(Motion.WheelZoom), Lens.Low, Lens.High))
	end)

	-------------------------------------------------------------------
	-- Top row: flash and brightness on the left, timer on the right
	-------------------------------------------------------------------
	local Top = Keep(New("Frame", Stage, {
		Name = "CameraTop", Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0, 48), BackgroundTransparency = 1, ZIndex = 39,
	}))
	local Quick = New("Frame", Top, {
		Name = "QuickPill", Size = UDim2.new(0, 104, 0, 34), Position = UDim2.new(0, 16, 0.5, -17), BackgroundColor3 = DARK, ZIndex = 39,
	})
	Round(Quick)
	local flash = false
	local FlashButton, flashIcon = IconButton(Quick, "FlashButton", "cam_flash_off", "Flash", 34, UDim2.new(0, 19, 0.5, 0))
	OnClick(FlashButton, function()
		flash = not flash
		flashIcon.Image = Asset(flash and "CC/cam_flash.png" or "CC/cam_flash_off.png")
		flashIcon.ImageColor3 = flash and YELLOW or WHITE
		FlashButton.TextColor3 = flash and YELLOW or WHITE
	end)
	local ExposureButton = New("TextButton", Quick, {
		Name = "ExposureButton", Size = UDim2.new(0, 62, 1, 0), Position = UDim2.new(1, -66, 0, 0), BackgroundTransparency = 1,
		Text = "EV 0.0", TextColor3 = WHITE, TextSize = 12, Weight = "Medium", AutoButtonColor = false, ZIndex = 40,
	})
	local WAITS, wait = { 0, 3, 10 }, 1
	local TimerButton, timerIcon = IconButton(Top, "TimerButton", "cam_timer", "Timer", 34, UDim2.new(1, -33, 0.5, 0))
	local timerText = Label(TimerButton, "", 9, YELLOW, "Bold", UDim2.new(0, 20, 0, 12), UDim2.new(1, -13, 0, -1))
	timerText.Name = "Seconds"
	OnClick(TimerButton, function()
		wait = wait % #WAITS + 1
		timerIcon.ImageColor3 = wait > 1 and YELLOW or WHITE
		timerText.Text = wait > 1 and WAITS[wait] .. "s" or ""
	end)

	-- One strip above the zoom numbers, for the brightness slider or the filters
	local Exposure = New("TextButton", Extras, {
		Name = "ExposureSlider", Size = UDim2.new(0, 320, 0, 57), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -81),
		BackgroundColor3 = RGB(18, 18, 22), BackgroundTransparency = 0.35, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 42,
	})
	Round(Exposure)
	for index = 0, 20 do
		New("Frame", Exposure, {
			Name = "Tick", Size = UDim2.new(0, 1, 0, index % 5 == 0 and 12 or 7), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, (index - 10) * 11, 0, 39), BackgroundColor3 = WHITE, BackgroundTransparency = 0.4, ZIndex = 43,
		})
	end
	local lightText = Label(Exposure, "0.0", 13, WHITE, "Medium", UDim2.new(0, 60, 0, 18), UDim2.new(0.5, -30, 0, 7))
	lightText.Name, lightText.ZIndex = "ExposureValue", 43
	local LightReset = IconButton(Exposure, "ExposureReset", "ck_clock_reset", "0", 30, UDim2.new(0, 28, 0.5, 0))
	local Needle = New("Frame", Exposure, {
		Name = "Needle", Size = UDim2.new(0, 2, 0, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 39),
		BackgroundColor3 = YELLOW, ZIndex = 44,
	})
	Round(Needle)
	local function ShowLight(value)
		light = math.round(math.clamp(value, -2, 2) * 10) / 10
		light = light == 0 and 0 or light
		Needle.Position = UDim2.new(0.5, light * 55, 0, 39)
		lightText.Text = (light > 0 and "+" or "") .. string.format("%.1f", light)
		ExposureButton.Text = "EV " .. (light > 0 and "+" or "") .. string.format("%.1f", light)
		ExposureButton.TextColor3 = light ~= 0 and YELLOW or WHITE
		ShowEffects()
	end
	OnClick(LightReset, function() ShowLight(0) end)
	local lightFrom = 0
	Drag(Exposure, {
		Begin = function()
			lightFrom = light
		end,
		Move = function(delta)
			ShowLight(lightFrom + delta.X / 55)
		end,
	})
	local Filters = New("Frame", Extras, {
		Name = "FilterRow", Size = UDim2.new(0, 310, 0, 32), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -84),
		BackgroundTransparency = 1, Visible = false, ZIndex = 42,
	})
	local filterButtons = {}
	local FilterButton, filterIcon = IconButton(Extras, "FilterButton", "cam_filters", "Filter", 34, UDim2.new(1, -28, 1, -26), RGB(18, 18, 22))
	FilterButton.BackgroundTransparency = 0.35
	local function ShowFilter()
		for name, button in pairs(filterButtons) do
			button.TextColor3 = name == filter and YELLOW or WHITE
		end
		filterIcon.ImageColor3 = filter ~= "Original" and YELLOW or WHITE
		ShowEffects()
	end
	for index, look in ipairs(FILTERS) do
		local button = TextBtn(Filters, "Filter_" .. look[1], look[1], UDim2.new(0, 58, 0, 30), UDim2.new(0, (index - 1) * 63, 0, 1), RGB(18, 18, 22))
		button.TextSize, button.BackgroundTransparency = 11, 0.35
		filterButtons[look[1]] = button
		OnClick(button, function()
			filter = look[1]
			ShowFilter()
		end)
	end
	OnClick(ExposureButton, function()
		Exposure.Visible, Filters.Visible = not Exposure.Visible, false
	end)
	OnClick(FilterButton, function()
		Filters.Visible, Exposure.Visible = not Filters.Visible, false
	end)
	ShowFilter()

	-------------------------------------------------------------------
	-- Modes: a row that slides, with the chosen one in the middle
	-------------------------------------------------------------------
	local MODES, MODE_W = { "NIGHT", "VIDEO", "PHOTO", "PORTRAIT" }, 82
	local PLACES = { -132, -67, 0, 88 } -- the names are not equally long
	local FIRST = 3 -- PHOTO
	local function PlaceOf(at)
		local low = math.clamp(math.floor(at), 1, #PLACES - 1)
		return Lerp(PLACES[low], PLACES[low + 1], at - low)
	end
	local Strip = New("TextButton", BottomBar, {
		Name = "ModeStrip", Size = UDim2.new(1, -20, 0, 36), Position = UDim2.new(0, 10, 0, 107), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ClipsDescendants = true, ZIndex = 39,
	})
	Round(New("Frame", Strip, {
		Name = "Chosen", Size = UDim2.new(0, MODE_W, 0, 32), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundColor3 = DARK, ZIndex = 39,
	}))
	local modeButtons = {}
	local ModeSpring = Spring.new(FIRST, Motion.Tiles, function(at)
		for index, button in ipairs(modeButtons) do
			local far = math.abs(index - at)
			button.Position = UDim2.new(0.5, PLACES[index] - PlaceOf(at), 0.5, 0)
			button.TextColor3 = YELLOW:Lerp(WHITE, math.clamp(far * 2, 0, 1))
		end
	end)
	ModeSpring.Precision = 0.002
	local ShowShutter -- red for videos
	local function SetMode(index, moved)
		if mode ~= MODES[index] then
			mode = MODES[index]
			ShowShutter()
			ShowEffects()
			Haze()
		end
		if moved ~= nil then
			ModeSpring:Release(index, moved)
		else
			ModeSpring:SetTarget(index)
		end
	end
	local modeFrom, modeMoved, modePicked = FIRST, false, false
	local Sliding = {
		Begin = function()
			modeFrom, modeMoved, modePicked = Harden(ModeSpring:Catch(), 1, #MODES), false, false
		end,
		Move = function(delta)
			modeMoved = modeMoved or math.abs(delta.X) > Motion.TapSlop
			if modeMoved then
				ModeSpring:Hold(Soften(modeFrom - delta.X / MODE_W, 1, #MODES))
			end
		end,
		End = function(moved)
			if not modePicked then
				SetMode(math.clamp(math.round(ModeSpring:Aim(moved)), 1, #MODES), moved)
			end
		end,
	}
	Drag(Strip, Sliding)
	for index, name in ipairs(MODES) do
		local button = New("TextButton", Strip, {
			Name = "Mode_" .. name, Size = UDim2.new(0, name == "PORTRAIT" and MODE_W - 6 or 62, 1, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
			Text = name, TextSize = 13, Weight = "Medium", AutoButtonColor = false, ZIndex = 40,
		})
		modeButtons[index] = button
		Drag(button, Sliding)
		OnClick(button, function()
			if not modeMoved then
				modePicked = true
				SetMode(index)
			end
		end)
	end
	ModeSpring:SnapTo(FIRST)

	-------------------------------------------------------------------
	-- Last photo, shutter, other camera
	-------------------------------------------------------------------
	local Thumb = New("TextButton", BottomBar, {
		Name = "GalleryButton", Size = UDim2.new(0, 37.6, 0, 37.6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 56.3, 0, 50),
		BackgroundColor3 = DARK, Text = "", AutoButtonColor = false, ZIndex = 39,
	})
	Round(Thumb, 8)
	local ThumbScale = New("UIScale", Thumb, {})
	local ThumbSpring = Spring.new(1, Motion.Press, function(size) ThumbScale.Scale = size end)
	local ThumbBox = New("CanvasGroup", Thumb, { Name = "Box", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 40 })
	local function ShowThumb()
		ThumbBox:ClearAllChildren()
		Round(ThumbBox, 8)
		if Gallery.List[1] then
			Gallery.Draw(ThumbBox, Gallery.List[1], 37.6, 37.6)
		end
	end
	AddJob(Gallery.Views, ShowThumb)
	ShowThumb()
	OnClick(Thumb, function()
		ApplicationsManager.OpenApp("Photos")
	end)

	local ShutterRing = New("Frame", BottomBar, {
		Name = "ShutterRing", Size = UDim2.new(0, 56.4, 0, 56.4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 50),
		BackgroundTransparency = 1, ZIndex = 39,
	})
	Round(ShutterRing)
	Stroke(ShutterRing, WHITE, 2.8, 0)
	local ShutterDisc = New("Frame", ShutterRing, {
		Name = "Disc", Size = UDim2.new(0, 52, 0, 52), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
		BackgroundColor3 = WHITE, ZIndex = 40,
	})
	local discCorner = Round(ShutterDisc, 26)
	local RedSpring = Spring.new(0, Motion.Record, function(red)
		ShutterDisc.BackgroundColor3 = WHITE:Lerp(RED, math.clamp(red, 0, 1))
	end)
	local StopSpring = Spring.new(0, Motion.Record, function(stop) -- a dot, or a square while it records
		local size = Lerp(52, 24, stop)
		ShutterDisc.Size = UDim2.new(0, size, 0, size)
		discCorner.CornerRadius = UDim.new(0, math.max(Lerp(26, 6, stop), 0))
	end)
	function ShowShutter()
		RedSpring:SetTarget(mode == "VIDEO" and 1 or 0)
	end
	local Shutter = New("TextButton", ShutterRing, {
		Name = "ShutterButton", Size = UDim2.new(1, 16, 1, 16), Position = UDim2.new(0, -8, 0, -8), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 41,
	})
	Pressable(Shutter, ShutterDisc)
	local Countdown = Label(Viewfinder, "", 84, WHITE, "Medium", UDim2.new(1, 0, 0, 100), UDim2.new(0, 0, 0.5, -70))
	Countdown.Name, Countdown.ZIndex = "Countdown", 48

	-- The picture goes black for the moment of the photo, like the real shutter
	local Blink = New("Frame", Viewfinder, {
		Name = "Blink", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = BLACK, BackgroundTransparency = 1, ZIndex = 60,
	})
	local BlinkSpring = Spring.new(0, Motion.Blink, function(dark)
		dark = math.clamp(dark, 0, 1)
		Blink.BackgroundTransparency = 1 - dark
		Lens.Curtain.BackgroundTransparency = 1 - dark
		Lens.Curtain.Visible = dark > 0.01
	end)
	local flashLight
	local function Flash()
		local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if flash and root then
			flashLight = New("SpotLight", root, { Name = "CameraFlash", Range = 60, Brightness = 4, Color = RGB(255, 250, 240), Angle = 180 })
		end
	end
	local shots = 0 -- counts photos, so that a late answer never ends the next one
	local function EndShot()
		shots = shots + 1
		Lens.Sharpen(false)
		Drop(flashLight)
		flashLight = nil
		BlinkSpring:SetTarget(0)
	end
	local function PopThumb(photo)
		if photo and Blink.Parent then
			ThumbSpring:SnapTo(0.6)
			ThumbSpring:SetTarget(1)
		end
	end

	-- A video is what the viewfinder shows, zoom and all. The part to cut out is one place on your screen, so the phone stays there meanwhile.
	-- No sound at the start: Roblox records what the game sounds like, and the phone is a part of that.
	local RecordPill = New("Frame", Top, {
		Name = "RecordPill", Size = UDim2.new(0, 76, 0, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = RED,
		Visible = false, ZIndex = 40,
	})
	Round(RecordPill)
	local recordTime = Label(RecordPill, "00:00", 14, WHITE, "Medium", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0))
	recordTime.Name, recordTime.ZIndex = "RecordTime", 41
	local function ShowRecording(on)
		RecordPill.Visible, recordTime.Text = on, "00:00"
		Strip.Visible, Thumb.Visible, TimerButton.Visible = not on, not on, not on
		StopSpring:SetTarget(on and 1 or 0)
		Chassis2D.Locked = on and function()
			Toast("The phone stays in place while it records")
		end or nil
	end
	local function Film()
		ShowRecording(true)
		Flash()
		Gallery.Record(Viewfinder, function(film)
			Chassis2D.Locked = nil
			if Blink.Parent then
				ShowRecording(false)
				Drop(flashLight)
				flashLight = nil
				Beep(1.2)
			end
			PopThumb(film)
		end)
	end

	local function Shoot()
		if not ApplicationsManager.IsFull() or Gallery.Busy or Gallery.Film then
			return
		elseif mode == "VIDEO" then
			Film()
			return
		end
		Beep(1.6)
		HazeSpring:SnapTo(0)
		BlinkSpring:SnapTo(1)
		Flash()
		local cut = Motion.SharpPhotos and Lens.Sharpen(true) or nil
		local mine = shots
		task.delay(Motion.ShotLongest, function()
			if shots == mine then
				EndShot()
			end
		end)
		Gallery.Take(cut, Viewfinder, function(photo)
			if shots == mine then
				EndShot()
			end
			PopThumb(photo)
		end)
	end
	pcall(function() -- Roblox says when it has the picture, which is sooner than it hands it over
		Keep(CaptureService.CaptureEnded:Connect(EndShot))
	end)
	local shootAt -- when the timer is running
	OnClick(Shutter, function()
		if Gallery.Film then
			Gallery.StopFilm()
		elseif shootAt then
			shootAt = nil
			Countdown.Text = ""
		elseif live and wait > 1 then
			shootAt = os.clock() + WAITS[wait]
		else
			Shoot()
		end
	end)

	local Flip, flipIcon = IconButton(BottomBar, "SelfieButton", "cam_flip", "Flip", 37.6, UDim2.new(1, -56.3, 0, 50))
	local FlipSpring = Spring.new(0, Motion.Flip, function(angle)
		flipIcon.Rotation = angle
	end)
	OnClick(Flip, function()
		Lens.Selfie = not Lens.Selfie
		FlipSpring:SetTarget(FlipSpring.Target + 180)
		Haze()
		ShowEffects()
	end)

	EveryFrame(function()
		local early = ApplicationsManager.IsOpening()
		SetLive(early or ApplicationsManager.IsFull(), early)
		local now = os.clock()
		if DialSpring.Target == 1 and not dialHeld and now > dialUntil then
			DialSpring:SetTarget(0)
		end
		if lensUntil > 0 and now > lensUntil then
			lensUntil = 0
			DrawZoom()
		end
		local film = Gallery.Film
		if film then
			local sofar = film.From and math.floor(now - film.From) or 0
			local text = string.format("%02d:%02d", sofar // 60, sofar % 60)
			if recordTime.Text ~= text then
				recordTime.Text = text
			end
			if not live then
				Gallery.StopFilm()
			end
		end
		if shootAt then
			local left = shootAt - now
			local text = live and left > 0 and tostring(math.ceil(left)) or ""
			if Countdown.Text ~= text then
				Countdown.Text = text
				if text ~= "" then
					Beep(1.2)
				end
			end
			if not live then
				shootAt = nil
			elseif left <= 0 then
				shootAt = nil
				Shoot()
			end
		end
	end)
	Keep(function()
		Gallery.StopFilm()
		SetLive(false, false)
		EndShot()
		BlinkSpring:SnapTo(0)
	end)
end

-----------------------------------------------------------------------
-- 4. PHOTOS AND VIDEOS: grid, and a viewer that grows out of the photo you tap. Videos is the same app with only the videos in it.
-----------------------------------------------------------------------
function Gallery.Album(onlyFilms)
	local PAPER = RGB(246, 247, 250)
	SetAppTheme(false, PAPER)
	local CONTENT_H = SCREEN_H - 86
	local SIDE, CELL, GAP, PAGE = 16, 99, 4, SCREEN_W + 16
	local list = Gallery.List
	local function ReadList()
		list = Gallery.List
		if onlyFilms then
			list = {}
			for _, photo in ipairs(Gallery.List) do
				if photo.Video then
					table.insert(list, photo)
				end
			end
		end
	end
	ReadList()
	local function Time(seconds)
		seconds = math.floor(seconds)
		return string.format("%d:%02d", seconds // 60, seconds % 60)
	end

	local Grid = New("ScrollingFrame", ContentFrame, {
		Name = "PhotoGrid", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ScrollBarThickness = 2,
		CanvasSize = UDim2.new(), ZIndex = 37,
	})

	-- Viewer
	local Viewer = New("TextButton", ContentFrame, {
		Name = "PhotoViewer", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(0, 0, 0), Text = "", AutoButtonColor = false,
		ZIndex = 50, Visible = false, ClipsDescendants = true,
	})
	local Track = New("Frame", Viewer, {
		Name = "Track", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 51,
	})
	local Bar = New("Frame", Viewer, {
		Name = "ViewerBar", Size = UDim2.new(1, 0, 0, 64), Position = UDim2.new(0, 0, 1, -76), BackgroundTransparency = 1, ZIndex = 55,
	})
	local SaveButton = TextBtn(Bar, "SaveButton", "Save photo", UDim2.new(0, 140, 0, 38), UDim2.new(0, 22, 0, 10), RGB(50, 50, 58))
	local DeleteButton = TextBtn(Bar, "DeleteButton", "Delete", UDim2.new(0, 120, 0, 38), UDim2.new(1, -142, 0, 10), RGB(50, 50, 58))

	-- For videos: a line with the time, which you can drag. Saved ones from before play on a page of the web helper instead, see Gallery.PlayFile.
	local FilmLine = New("TextButton", Viewer, {
		Name = "FilmLine", Size = UDim2.new(1, -44, 0, 32), Position = UDim2.new(0, 22, 1, -112), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, Visible = false, ZIndex = 55,
	})
	Round(New("Frame", FilmLine, {
		Name = "Line", Size = UDim2.new(1, 0, 0, 3), Position = UDim2.new(0, 0, 1, -8), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, ZIndex = 55,
	}))
	local filmDone = New("Frame", FilmLine, { Name = "Done", Size = UDim2.new(0, 0, 0, 3), Position = UDim2.new(0, 0, 1, -8), BackgroundColor3 = WHITE, ZIndex = 56 })
	Round(filmDone)
	local filmTime = Label(FilmLine, "", 12, WHITE, "Medium", UDim2.new(0, 90, 0, 16), UDim2.new(0, 0, 0, 2), "Left")
	filmTime.Name, filmTime.ZIndex = "FilmTime", 56
	local FilmPage = New("Frame", Viewer, {
		Name = "FilmPage", Size = UDim2.new(1, 0, 1, -76), BackgroundColor3 = RGB(0, 0, 0), Active = true, Visible = false, ClipsDescendants = true, ZIndex = 58,
	})
	local endFilmPage -- ends the page a saved video plays on

	local slides, cells, asked = {}, {}, false -- slides[index] = { Frame, Box, Fit, Width, Height, Media, Mark }
	local home = Vector2.new(SCREEN_W / 2, CONTENT_H / 2) -- middle of the small photo it grows out of
	local OpenSpring, PullSpring, PageSpring
	local LookSpring -- zoom of the open photo: X, Y = how far it was moved, Z = how wide the screen would be, SCREEN_W = not zoomed

	-- The photo changes its shape on the way: a square in the grid, all of it when it is open
	local function PlacePhoto()
		local open, pull, look = OpenSpring.Value, PullSpring.Value, LookSpring.Value
		local dark = math.clamp(open * (1 - math.max(pull.Y, 0) / 300), 0, 1)
		Viewer.BackgroundTransparency = 1 - dark
		SetAppTheme(dark > 0.5, PAPER:Lerp(RGB(0, 0, 0), dark)) -- the top of the app goes dark with it
		local still = open > 0.95 and pull.Y < 10
		Bar.Visible = still
		local chosen = list[PageSpring.Target]
		FilmLine.Visible = still and chosen ~= nil and chosen.Video == true and chosen.Content ~= nil
		local middle = math.round(PageSpring.Value)
		for index, slide in pairs(slides) do
			local width, height, place = slide.Width, slide.Height, Vector2.new(SCREEN_W / 2, CONTENT_H / 2)
			if index == middle then
				local size = (1 - math.clamp(pull.Y, 0, 400) / 900) * look.Z / SCREEN_W
				width, height = math.max(Lerp(CELL, width, open) * size, 8), math.max(Lerp(CELL, height, open) * size, 8)
				place = home + (place - home) * open + pull + Vector2.new(look.X, look.Y)
			end
			slide.Frame.Visible = still or index == middle -- no neighbours beside a small photo
			slide.Box.Size = UDim2.new(0, width, 0, height)
			slide.Box.Position = UDim2.new(0, place.X, 0, place.Y)
			slide.Fit(width, height)
			if slide.Mark then
				slide.Mark.Visible = still and not slide.Plays
			end
		end
		for index, cell in pairs(cells) do -- the small photo is away while the big one is out
			local there = not (Viewer.Visible and index == middle)
			if cell.Visible ~= there then
				cell.Visible = there
			end
		end
	end
	local function CellMiddle(index)
		local cell = cells[index]
		if not cell then
			return home
		end
		local top = cell.Position.Y.Offset
		local seen = Grid.CanvasPosition.Y
		if top < seen or top + CELL > seen + CONTENT_H then -- scrolled away: bring it back first
			Grid.CanvasPosition = Vector2.new(0, math.max(top - CONTENT_H / 2 + CELL / 2, 0))
		end
		return (cell.AbsolutePosition + cell.AbsoluteSize / 2 - ContentFrame.AbsolutePosition) / PhoneScale
	end
	local function DropSlides()
		for index, slide in pairs(slides) do
			slide.Frame:Destroy()
			slides[index] = nil
		end
	end

	OpenSpring = Spring.new(0, Motion.Photo, PlacePhoto, function(open)
		if open == 0 then
			Viewer.Visible = false
			Grid.ScrollingEnabled = true
			DropSlides()
			PlacePhoto()
		end
	end)
	PullSpring = Spring.new(Vector2.new(0, 0), Motion.Card, PlacePhoto)
	LookSpring = Spring.new(Vector3.new(0, 0, SCREEN_W), Motion.PhotoZoom, PlacePhoto)
	-- which photo is in the middle. Only that one and its neighbours exist.
	PageSpring = Spring.new(1, Motion.Pages, function(page)
		local middle = math.clamp(math.round(page), 1, math.max(#list, 1))
		for index = middle - 1, middle + 1 do
			local photo = list[index]
			if photo and not slides[index] then
				local shape = Gallery.Shape(photo)
				local width = math.min(SCREEN_W, CONTENT_H * shape)
				local frame = New("Frame", Track, {
					Name = "Slide" .. index, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 52,
				})
				local box = New("Frame", frame, {
					Name = "PhotoBox", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 52,
				})
				local fit, media = Gallery.Draw(box, photo, width, width / shape)
				local mark
				if photo.Video then
					mark = New("Frame", frame, {
						Name = "FilmMark", Size = UDim2.new(0, 64, 0, 64), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
						BackgroundColor3 = RGB(0, 0, 0), BackgroundTransparency = 0.5, Visible = false, ZIndex = 56,
					})
					Round(mark)
					New("ImageLabel", mark, {
						Name = "Play", Size = UDim2.new(0, 30, 0, 30), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2, 0.5, 0),
						BackgroundTransparency = 1, Image = Glyph("play"), ZIndex = 57,
					})
				end
				slides[index] = {
					Frame = frame, Box = box, Width = width, Height = width / shape, Fit = fit, Mark = mark,
					Media = photo.Video and photo.Content and media or nil,
				}
			end
		end
		for index, slide in pairs(slides) do
			if math.abs(index - middle) > 1 then
				slide.Frame:Destroy()
				slides[index] = nil
			else
				slide.Frame.Position = UDim2.new(0, (index - page) * PAGE, 0, 0)
			end
		end
		PlacePhoto()
	end)

	-- Zoom. A look is "allowed" when the photo covers the screen as well as it can.
	local function Room(z)
		local slide = slides[PageSpring.Target]
		local size = z / SCREEN_W
		return slide and math.max((slide.Width * size - SCREEN_W) / 2, 0) or 0, slide and math.max((slide.Height * size - CONTENT_H) / 2, 0) or 0
	end
	local function Allowed(look)
		local z = math.clamp(look.Z, SCREEN_W, SCREEN_W * Motion.PhotoMostZoom)
		local x, y = Room(z)
		return Vector3.new(math.clamp(look.X, -x, x), math.clamp(look.Y, -y, y), z)
	end
	-- the look after zooming to z while the spot under point (from the middle of the viewer) stays where it is
	local function ZoomAt(look, point, z)
		local more = z / look.Z
		return Vector3.new(point.X - (point.X - look.X) * more, point.Y - (point.Y - look.Y) * more, z)
	end
	local function FromMiddle(point)
		return (point - Viewer.AbsolutePosition - Viewer.AbsoluteSize / 2) / PhoneScale
	end
	OnWheel(Viewer, function()
		return Viewer.Visible and OpenSpring.Target == 1 and #list > 0
	end, function(way, point)
		local look = LookSpring.Target
		LookSpring:SetTarget(Allowed(ZoomAt(look, FromMiddle(point), Allowed(look * Motion.WheelZoom ^ way).Z)))
	end)

	local function Current()
		return list[PageSpring.Target]
	end
	local function Loud()
		return State:Get("Audio.MediaVolume")
	end
	local function Rest(but) -- no video plays, except the one of the slide "but"
		for _, slide in pairs(slides) do
			if slide.Media and slide ~= but and slide.Media.Playing then
				slide.Media:Pause()
			end
		end
	end
	local function EndFilmPage()
		FilmPage.Visible = false
		if endFilmPage then
			endFilmPage()
			endFilmPage = nil
		end
	end
	local function PlayOrPause()
		local photo, slide = Current(), slides[PageSpring.Target]
		if not photo or not photo.Video or not slide then
			return
		elseif not slide.Media then
			if not FilmPage.Visible then
				endFilmPage = Gallery.PlayFile(photo, FilmPage, CONTENT_H - 76)
				FilmPage.Visible = endFilmPage ~= nil
			end
		elseif slide.Media.Playing then
			slide.Media:Pause()
		else
			if slide.Media.TimePosition >= (photo.Length or math.huge) - 0.1 then
				slide.Media.TimePosition = 0
			end
			slide.Media.Volume = Loud()
			slide.Media:Play()
		end
	end
	State:Bind("Audio.MediaVolume", function()
		for _, slide in pairs(slides) do
			if slide.Media then
				slide.Media.Volume = Loud()
			end
		end
	end)
	local filmHeld, filmWent = false, false -- a finger is on the line; it played before that
	local function SeekTo(point)
		local slide, photo = slides[PageSpring.Target], Current()
		if slide and slide.Media and photo.Length then
			slide.Media.TimePosition = math.clamp((point.X - FilmLine.AbsolutePosition.X) / FilmLine.AbsoluteSize.X, 0, 1) * photo.Length
		end
	end
	Drag(FilmLine, {
		Begin = function(point)
			local slide = slides[PageSpring.Target]
			filmHeld, filmWent = true, slide ~= nil and slide.Media ~= nil and slide.Media.Playing
			Rest()
			SeekTo(point)
		end,
		Move = function(_, point) SeekTo(point) end,
		End = function()
			filmHeld = false
			if filmWent then
				PlayOrPause()
			end
		end,
	})
	EveryFrame(function()
		if not Viewer.Visible then
			return
		end
		local slide, photo = slides[PageSpring.Target], Current()
		Rest(ApplicationsManager.IsFull() and OpenSpring.Target == 1 and slide or nil)
		for _, one in pairs(slides) do
			if one.Media then
				local plays = one.Media.Playing or filmHeld and one == slide
				if one.Plays ~= plays then
					one.Plays = plays
					PlacePhoto()
				end
			end
		end
		if FilmLine.Visible and slide and slide.Media and photo then
			local at, length = slide.Media.TimePosition, photo.Length or 0
			filmDone.Size = UDim2.new(math.clamp(length > 0 and at / length or 0, 0, 1), 0, 0, 3)
			local text = Time(at) .. " / " .. Time(length)
			if filmTime.Text ~= text then
				filmTime.Text = text
			end
		end
	end)
	Keep(EndFilmPage)
	local function ShowBar()
		asked = false
		DeleteButton.Text = "Delete"
		DeleteButton.BackgroundColor3 = RGB(50, 50, 58)
		local photo = Current()
		SaveButton.Visible = photo ~= nil and photo.Capture ~= nil
		SaveButton.Text = not photo and "" or photo.Saving and "Saving..." or photo.File and "Saved" or photo.Shared and "Save again" or photo.Video and "Save video" or "Save photo"
	end
	local function OpenPhoto(index)
		home = CellMiddle(index)
		DropSlides()
		PullSpring:SnapTo(Vector2.new(0, 0))
		LookSpring:SnapTo(Vector3.new(0, 0, SCREEN_W))
		Viewer.Visible = true
		Grid.ScrollingEnabled = false
		PageSpring:SnapTo(index)
		ShowBar()
		OpenSpring:SetTarget(1)
	end
	local function ClosePhoto(moved)
		home = CellMiddle(PageSpring.Target)
		LookSpring:SetTarget(Vector3.new(0, 0, SCREEN_W))
		OpenSpring:SetTarget(0)
		PullSpring:Release(Vector2.new(0, 0), moved)
	end
	AppBack = function()
		if FilmPage.Visible then
			EndFilmPage()
			return true
		elseif OpenSpring.Target == 1 then
			PullSpring:Catch()
			ClosePhoto(false)
			return true
		end
		return false
	end

	-- Sideways = next photo, down = back to the grid. Zoomed in, the finger moves the photo. Two fingers or two taps zoom.
	local axis, pageFrom, pullFrom, slack = nil, 1, Vector2.new(0, 0), 0
	local caught, pinched = false, false -- the touch stopped something that moved, or had two fingers: not a tap on the video
	local raw, last, tapAt, touched = nil, nil, -1, Vector2.new(0, 0) -- raw: the look without soft edges
	local function HoldLook(look)
		raw = look
		local low, high = math.log(SCREEN_W), math.log(SCREEN_W * Motion.PhotoMostZoom)
		local z = math.exp(Soften(math.log(look.Z), low, high))
		local x, y = Room(z)
		LookSpring:Hold(Vector3.new(Soften(look.X, -x, x), Soften(look.Y, -y, y), z))
	end
	local function CatchLook()
		local look = LookSpring:Catch()
		local x, y = Room(look.Z)
		raw = Vector3.new(Harden(look.X, -x, x), Harden(look.Y, -y, y), look.Z)
		axis = "look"
	end
	Drag(Viewer, { -- does nothing while it fades out after the last photo was deleted
		Begin = function(point)
			if #list == 0 then
				return
			end
			touched, last, slack = point, Vector2.new(0, 0), 0
			axis = PageSpring.IsActive and "x" or (PullSpring.IsActive or OpenSpring.IsActive) and "y" or nil
			caught, pinched = axis ~= nil, false
			pageFrom = Harden(PageSpring:Catch(), 1, #list)
			pullFrom = PullSpring:Catch()
			OpenSpring:Catch()
			if not axis and LookSpring.Value.Z > SCREEN_W * 1.01 then
				CatchLook()
			end
		end,
		Move = function(delta)
			if #list == 0 then
				return
			end
			if not axis and math.max(math.abs(delta.X), math.abs(delta.Y)) > Motion.PageSlop then
				axis = math.abs(delta.X) > math.abs(delta.Y) and "x" or "y"
				slack = axis == "x" and delta.X or 0
			end
			if axis == "x" then
				PageSpring:Hold(Soften(pageFrom - (delta.X - slack) / PAGE, 1, #list))
			elseif axis == "y" then
				PullSpring:Hold(pullFrom + delta)
			elseif axis == "look" then
				HoldLook(raw + Vector3.new(delta.X - last.X, delta.Y - last.Y, 0))
			end
			last = delta
		end,
		Pinch = function(step, ratio, middle)
			if #list == 0 then
				return
			end
			pinched = true
			if axis ~= "look" then -- whatever the first finger had begun goes back by itself
				PageSpring:SetTarget(math.clamp(math.round(PageSpring.Value), 1, #list))
				PullSpring:SetTarget(Vector2.new(0, 0))
				OpenSpring:SetTarget(1)
				CatchLook()
			end
			local look = ZoomAt(raw + Vector3.new(step.X, step.Y, 0), FromMiddle(middle), raw.Z * ratio)
			HoldLook(look)
		end,
		End = function(moved)
			if #list == 0 then
				return
			end
			local twice = not moved and OpenSpring.Target == 1 and os.clock() - tapAt < Motion.DoubleTap
			tapAt = not moved and not twice and os.clock() or -1
			if not moved and not caught and not pinched and OpenSpring.Target == 1 then
				PlayOrPause() -- the second tap of two takes the first one back, and zooms
			end
			if axis == "look" and not twice then
				LookSpring:Release(Allowed(LookSpring:Aim(moved) * Vector3.new(1, 1, 0) + Vector3.new(0, 0, LookSpring.Value.Z)), moved)
				if OpenSpring.Target == 1 and not OpenSpring.IsActive then
					OpenSpring:SetTarget(1)
				end
				return
			end
			if twice then
				local look = LookSpring.Value
				LookSpring:SetTarget(LookSpring.Target.Z > SCREEN_W * 1.01 and Vector3.new(0, 0, SCREEN_W)
					or Allowed(ZoomAt(look, FromMiddle(touched), SCREEN_W * Motion.PhotoTapZoom)))
			end
			local before = PageSpring.Target
			local page = math.clamp(math.round(PageSpring:Aim(moved)), math.floor(pageFrom + 0.5) - 1, math.floor(pageFrom + 0.5) + 1)
			PageSpring:Release(math.clamp(page, 1, math.max(#list, 1)), moved)
			if axis == "y" and PullSpring:Aim(moved).Y > 90 then
				ClosePhoto(moved)
			else
				PullSpring:Release(Vector2.new(0, 0), moved)
				OpenSpring:SetTarget(1, OpenSpring:HandSpeed(false))
			end
			if before ~= PageSpring.Target or axis then
				ShowBar()
			end
		end,
	})

	OnClick(SaveButton, function()
		local photo = Current()
		if photo and photo.Capture then
			Gallery.Save(photo)
		end
	end)
	OnClick(DeleteButton, function()
		local photo = Current()
		if not photo then
			return
		end
		if not asked then
			asked = true
			DeleteButton.Text = photo.File and "Delete file?" or photo.Saved and "Hide here?" or "Really delete?"
			DeleteButton.BackgroundColor3 = RGB(235, 55, 60)
		else
			Gallery.Delete(photo)
		end
	end)

	local function ShowGrid()
		Grid:ClearAllChildren()
		cells = {}
		local count = #list
		local films = 0
		for _, photo in ipairs(list) do
			films = films + (photo.Video and 1 or 0)
		end
		local parts = {}
		for _, kind in ipairs({ { count - films, "photo" }, { films, "video" } }) do
			if kind[1] > 0 then
				table.insert(parts, kind[1] .. " " .. kind[2] .. (kind[1] > 1 and "s" or ""))
			end
		end
		Label(Grid, count > 0 and table.concat(parts, ", ") or onlyFilms and "No videos yet" or "No photos yet", 15, INK, "Bold",
			UDim2.new(1, -32, 0, 24), UDim2.new(0, 16, 0, 6), "Left")
		for index, photo in ipairs(list) do
			local cell = New("TextButton", Grid, {
				Name = "Photo_" .. index, Size = UDim2.new(0, CELL, 0, CELL), Text = "", AutoButtonColor = false, ClipsDescendants = true,
				Position = UDim2.new(0, SIDE + (index - 1) % 3 * (CELL + GAP), 0, 38 + (index - 1) // 3 * (CELL + GAP)),
				BackgroundColor3 = RGB(225, 226, 232), ZIndex = 38,
			})
			Gallery.Draw(cell, photo, CELL, CELL)
			if photo.Video then
				cell.BackgroundColor3 = RGB(40, 40, 46)
				local pill = New("Frame", cell, {
					Name = "FilmPill", Size = UDim2.new(0, photo.Length and 48 or 22, 0, 18), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -5, 1, -5),
					BackgroundColor3 = RGB(0, 0, 0), BackgroundTransparency = 0.45, ZIndex = 42,
				})
				Round(pill)
				New("ImageLabel", pill, {
					Name = "Play", Size = UDim2.new(0, 9, 0, 9), Position = UDim2.new(0, 7, 0.5, -4), BackgroundTransparency = 1, Image = Glyph("play"), ZIndex = 43,
				})
				if photo.Length then
					local length = Label(pill, Time(photo.Length), 11, WHITE, "Medium", UDim2.new(0, 26, 1, 0), UDim2.new(0, 18, 0, 0))
					length.Name, length.ZIndex = "Length", 43
				end
			end
			cells[index] = cell
			OnClick(cell, function() OpenPhoto(index) end)
		end
		local bottom = 38 + math.ceil(count / 3) * (CELL + GAP) + 14
		if count == 0 then
			OnClick(TextBtn(Grid, "OpenCameraButton", "Open the camera", UDim2.new(0, 200, 0, 40), UDim2.new(0.5, -100, 0, bottom), GREEN), function()
				ApplicationsManager.OpenApp("Camera")
			end)
			bottom = bottom + 52
		end
		if onlyFilms then
			Grid.CanvasSize = UDim2.new(0, 0, 0, bottom + 14)
			return
		end
		OnClick(TextBtn(Grid, "LoadSavedButton", "Show photos saved in Roblox", UDim2.new(0, 230, 0, 40),
			UDim2.new(0.5, -115, 0, bottom), RGB(230, 232, 238), INK), Gallery.LoadSaved)
		local note = Label(Grid, "Save puts a photo in ColorOS17/DCIM/Photos. If the game does not allow that, it goes through the share list of your phone.", 11, GREY,
			"Regular", UDim2.new(1, -48, 0, 34), UDim2.new(0, 24, 0, bottom + 48))
		note.TextWrapped = true
		Grid.CanvasSize = UDim2.new(0, 0, 0, bottom + 110)
	end
	AddJob(Gallery.Views, function()
		ReadList()
		EndFilmPage()
		ShowGrid()
		if OpenSpring.Target == 1 then
			DropSlides()
			LookSpring:SnapTo(Vector3.new(0, 0, SCREEN_W))
			if #list == 0 then
				OpenSpring:SetTarget(0)
			else
				PageSpring:SnapTo(math.min(PageSpring.Target, #list))
				ShowBar()
			end
		end
	end)
	AddJob(Gallery.Marks, ShowBar)
	function Gallery.At() -- which photo is in the middle
		return PageSpring.Target
	end
	Keep(function() -- nothing may move the photo once the app is gone
		table.clear(cells)
	end)
	ShowGrid()
	local wanted = table.find(list, Gallery.Wanted) -- My Files asked for this one
	Gallery.Wanted = nil
	if wanted then
		OpenPhoto(wanted)
		OpenSpring:SnapTo(1)
	end
end
Views["Photos"] = function() Gallery.Album(false) end

-----------------------------------------------------------------------
-- 5. SETTINGS (the pages, rows, sizes and pictures of the ColorOS 17 settings app)
-----------------------------------------------------------------------

do
-- What a slider, switch or row looks like in the light and the dark settings
local SETTINGS_LOOK = {
	Light = {
		Back = RGB(240, 241, 242), Card = WHITE, Text = RGB(26, 26, 26), Second = RGB(117, 117, 117), Pale = RGB(189, 189, 189),
		Line = RGB(228, 228, 228), Blue = RGB(0, 128, 255), Off = RGB(222, 223, 225), Search = RGB(228, 229, 230), Press = RGB(0, 0, 0),
	},
	Dark = {
		Back = RGB(0, 0, 0), Card = RGB(26, 26, 26), Text = RGB(230, 230, 230), Second = RGB(140, 140, 140), Pale = RGB(84, 84, 84),
		Line = RGB(52, 52, 52), Blue = RGB(26, 140, 255), Off = RGB(70, 70, 72), Search = RGB(38, 38, 38), Press = WHITE,
	},
}

ApplicationsManager.Look = SETTINGS_LOOK

-- Slider for a saved number between low and high. show(value) makes the text on the right.
local function CreateSlider(parent, path, low, high, show, look)
	local value = Label(parent, "", 13, look.Second, "Medium", UDim2.new(0, 70, 0, 20), UDim2.new(1, -86, 0, 12), "Right")
	local touch = New("TextButton", parent, {
		Name = "Slider_" .. string.match(path, "%w+$"), Size = UDim2.new(1, -32, 0, 32), Position = UDim2.new(0, 16, 0, 34),
		BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = parent.ZIndex + 1,
	})
	local rail = New("Frame", touch, {
		Name = "Rail", Size = UDim2.new(1, 0, 0, 8), Position = UDim2.new(0, 0, 0.5, -4), BackgroundColor3 = look.Off,
		ZIndex = touch.ZIndex + 1,
	})
	Round(rail)
	local fill = New("Frame", rail, { Name = "Fill", BackgroundColor3 = look.Blue, ZIndex = rail.ZIndex + 1 })
	Round(fill)
	local knob = New("Frame", rail, {
		Name = "Knob", Size = UDim2.new(0, 22, 0, 22), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, ZIndex = rail.ZIndex + 2,
	})
	Round(knob)
	Stroke(knob, RGB(0, 0, 0), 1, 0.85)
	local function Part()
		return math.clamp((State:Get(path) - low) / (high - low), 0, 1)
	end
	local spring = Spring.new(Part(), Motion.Slider, function(part)
		fill.Size = UDim2.new(part, 0, 1, 0)
		knob.Position = UDim2.new(part, 0, 0.5, 0)
	end)
	spring:SnapTo(spring.Value)
	local held = false
	State:Bind(path, function(now)
		value.Text = show(now)
		if held then spring:SnapTo(Part()) else spring:SetTarget(Part()) end
	end)
	local function Follow(point)
		local part = math.clamp((point.X - rail.AbsolutePosition.X) / math.max(rail.AbsoluteSize.X, 1), 0, 1)
		State:Set(path, Lerp(low, high, part))
	end
	Drag(touch, {
		Begin = function(point)
			held = true
			Follow(point)
		end,
		Move = function(_, point) Follow(point) end,
		End = function() held = false end,
	})
end

local function Percent(value)
	return math.round(value * 100) .. "%"
end

local SettingsPages = {}
ApplicationsManager.SettingsPages = SettingsPages
do
	-- A page is a list of cards, a card is a list of rows. In a row:
	--   [1] = its name   Icon = a picture of Assets/Settings_v6   Note = small text under the name   Value = text on the right
	--   Page = opens that page   Open = opens that app   Say = a message for what a real phone has and this one hasn't
	--   Path = a switch for a saved setting   Tile = the same switch as that tile of quick settings   Pref = a switch that is only
	--   remembered (true or false = how it starts)   Range = { path, low, high, text } = a slider
	--   Choices = { first one, ... } = a small menu to choose from, remembered   Mark = { which setting, its first choice } = a row to tick
	--   Build = draws the row itself, Tall = its height.   Head = the small title above a card.
	-- Note and Value may be functions; Watch = the setting that changes them.
	local function Elsewhere(name)
		return name .. " is an app of its own that isn't on this phone"
	end
	local function WiFiName()
		return State:Get("System.WiFi") and "OPPO_HyperNet_5G" or "Off"
	end
	local function Chosen(name, first) -- what was chosen for a setting that is only remembered
		return function() return State:Get("Prefs.On")[name] or first end
	end
	local function Ask(question) -- for things that not every game or executor answers
		local ok, answer = pcall(question)
		return ok and tostring(answer) or "Unknown"
	end

	SettingsPages.Main = { Title = "Settings", Cards = function()
		return {
			{ { LocalPlayer.DisplayName, Name = "Account", Note = "@" .. LocalPlayer.Name, Page = "Account", Face = true, Tall = 76 } },
			{
				{ "Airplane mode", Icon = "airplane", Tile = "Airplane mode" },
				{ "Wi-Fi", Icon = "wifi", Page = "WiFi", Value = WiFiName, Watch = "System.WiFi" },
				{ "Bluetooth", Icon = "bluetooth", Page = "Bluetooth", Watch = "System.Bluetooth", Value = function()
					return State:Get("System.Bluetooth") and "On" or "Off"
				end },
				{ "Mobile network", Icon = "mobile", Page = "Mobile" },
				{ "Satellite network", Icon = "satellite", Say = "No satellite in sight" },
				{ "Device Connect", Icon = "connect", Page = "Connect" },
			},
			{
				{ "Wallpapers & style", Icon = "style", Open = "Theme Store" },
				{ "Home screen & Lock screen", Icon = "homelock", Page = "HomeLock" },
				{ "Display & brightness", Icon = "display", Page = "Display" },
				{ "Sound & vibration", Icon = "sound", Page = "Sound" },
				{ "Notifications & Quick Settings", Icon = "notify", Page = "Notify" },
			},
			{
				{ "Password & biometrics", Icon = "password", Page = "Password" },
				{ "Security & privacy", Icon = "security", Page = "Privacy" },
				{ "Safety & emergency", Icon = "sos", Page = "Emergency" },
				{ "Location", Icon = "location", Page = "Location" },
				{ "Digital Wellbeing & parental controls", Icon = "wellbeing", Say = Elsewhere("Digital Wellbeing") },
			},
			{
				{ "Apps", Icon = "apps", Page = "Apps" },
				{ "Battery", Icon = "battery", Page = "Battery", Watch = "Power.BatteryLevel", Value = function()
					return State:Get("Power.BatteryLevel") .. "%"
				end },
				{ "Accessibility & care", Icon = "access", Page = "Access" },
			},
			{
				{ "AI", Icon = "ai", Say = Elsewhere("AI") },
				{ "Gaming", Icon = "gaming", Open = "Game Assistant" },
				{ "HeyTap Cloud", Icon = "cloud", Say = Elsewhere("HeyTap Cloud") },
				{ "Wallet & payment", Icon = "wallet", Say = Elsewhere("Wallet") },
			},
			{
				{ "System & update", Icon = "system", Page = "System" },
				{ "About device", Icon = "about", Page = "About" },
				{ "Google Services", Icon = "google", Say = Elsewhere("Google Services") },
				{ "In-game phone", Icon = "lab", Page = "Phone" },
				{ "Help & feedback", Icon = "help", Say = Elsewhere("Help & feedback") },
			},
		}
	end }

	SettingsPages.Account = { Title = "Account", Cards = {
		{ { LocalPlayer.DisplayName, Name = "Me", Note = "@" .. LocalPlayer.Name, Face = true, Tall = 76 } },
		{ Head = "From Roblox",
			{ "User ID", Value = tostring(LocalPlayer.UserId) },
			{ "Account age", Value = function() return (LocalPlayer.AccountAge or 0) .. " days" end },
		},
	} }

	SettingsPages.WiFi = { Title = "Wi-Fi", Watch = "System.WiFi", More = "WiFiMore", Cards = function()
		local cards = { {
			{ "Wi-Fi", Path = "System.WiFi" }, { "Wi-Fi sharing", Say = "Turn on Personal hotspot to share this connection" }, { "Wi-Fi Assistant", Page = "WiFiHelper" },
		} }
		if State:Get("System.WiFi") then
			table.insert(cards, { Head = "Saved networks", { "OPPO_HyperNet_5G", Note = "Connected", Lock = true, Page = "Network" } })
			table.insert(cards, { Head = "Other networks",
				{ "HomeNet_2.4G", Lock = true, Say = "Only OPPO_HyperNet_5G works here" },
				{ "Coffee House Guest", Lock = true, Say = "Only OPPO_HyperNet_5G works here" },
			})
		end
		return cards
	end }
	SettingsPages.WiFiHelper = { Title = "Wi-Fi Assistant", Cards = {
		{
			{ "Auto connect to the best Wi-Fi", Pref = true },
			{ "Auto switch to mobile network", Pref = true, Note = "Automatically switch to the mobile network when the Wi-Fi connection is poor." },
		},
		{
			{ "Dual channel network acceleration", Pref = false, Note = "Connect to Wi-Fi and the mobile network at the same time." },
			{ "Dual Wi-Fi acceleration", Pref = false, Note = "Connect to two Wi-Fi networks at the same time." },
		},
	} }
	SettingsPages.WiFiMore = { Title = "More settings", Cards = {
		{ { "Auto Wi-Fi", Pref = true, Note = "Automatically turn on Wi-Fi when you're near a network you used before." } },
		{ { "Saved networks", Page = "Network" }, { "Wi-Fi data usage", Say = "Roblox doesn't say how much data it uses" } },
		{ { "Passpoint", Pref = true }, { "Wi-Fi Direct", Say = "No other devices nearby" } },
		{ { "VPN", Say = "No VPN on this phone" }, { "Private DNS", Choices = { "Auto", "Off" } } },
	} }
	SettingsPages.Network = { Title = "OPPO_HyperNet_5G", Cards = {
		{ { "Auto connect", Pref = true, Note = "Automatically connect when in range." } },
		{ Head = "Network details",
			{ "Signal strength", Value = "Strong" }, { "Connection speed", Value = "2401 Mbps" }, { "Security", Value = "WPA3-Personal" },
			{ "IP address", Value = "192.168.1.27" },
			{ "Answer time of the game", Every = true, Value = function()
				return Ask(function() return math.round(LocalPlayer:GetNetworkPing() * 2000) .. " ms" end)
			end },
		},
		{ Head = "Advanced settings",
			{ "Proxy", Choices = { "None", "Manual", "Auto" } }, { "IP settings", Choices = { "DHCP", "Static" } },
			{ "Privacy", Choices = { "Use randomized MAC", "Use device MAC" } }, { "Metered", Choices = { "Detect automatically", "Metered", "Not metered" } },
		},
	} }
	SettingsPages.Bluetooth = { Title = "Bluetooth", Watch = "System.Bluetooth", More = "BluetoothMore", Cards = function()
		local isOn = State:Get("System.Bluetooth")
		local cards = { { Tip = isOn and "This device can be found as OPPO Find X9 Ultra.", { "Bluetooth", Path = "System.Bluetooth" }, { "Device name", Value = "OPPO Find X9 Ultra" } } }
		if isOn then
			table.insert(cards, { Head = "Paired devices", { "OPPO Enco X3", Note = "Connected", Page = "Earbuds" } })
		end
		return cards
	end }
	SettingsPages.BluetoothMore = { Title = "More settings", Cards = {
		{ { "Display codec standard", Pref = false, Note = "Display the current codec standards for paired devices." } },
	} }
	SettingsPages.Earbuds = { Title = "OPPO Enco X3", Cards = {
		{ Head = "Use for", { "Media audio", Pref = true }, { "Phone calls", Pref = true } },
		{ { "Earbud functions", Say = "The earbuds are not in this game" } },
	} }
	SettingsPages.Mobile = { Title = "Mobile network", Cards = {
		{ { "Mobile data", Tile = "Mobile data" }, { "Data roaming", Pref = false }, { "5G", Pref = true } },
		{ { "Personal hotspot", Page = "Hotspot" } },
	} }
	SettingsPages.Hotspot = { Title = "Personal hotspot", Cards = {
		{
			{ "Personal hotspot", Tile = "Personal hotspot", Note = "Share your mobile data or Wi-Fi connection with other devices." },
			{ "Hotspot settings", Value = "OPPO Find X9 Ultra" },
			{ "Connection management", Say = "No devices connected" },
			{ "Automatically turn off personal hotspot", Pref = true, Note = "When no devices are connected to it." },
		},
		{ Head = "Tethering", { "Bluetooth tethering", Pref = false }, { "USB tethering", Pref = false } },
	} }
	SettingsPages.Connect = { Title = "Connection & sharing", Cards = {
		{ { "Airplane mode", Tile = "Airplane mode" } },
		{ { "Personal hotspot", Page = "Hotspot" } },
		{
			{ "VPN", Say = "No VPN on this phone" }, { "NFC", Page = "NFC" }, { "Private DNS", Choices = { "Auto", "Off" } },
			{ "Android Auto", Note = "Use apps on your car display.", Say = "No car nearby" },
		},
		{ { "Connect to TV", Say = "No TV nearby" }, { "Link to Windows", Tile = "Link to Windows" }, { "Screen sharing", Say = "No other devices nearby" } },
	} }
	SettingsPages.NFC = { Title = "NFC", Cards = {
		{ { "NFC", Tile = "NFC" }, { "Require screen to be unlocked", Pref = true, Note = "NFC will work only when the screen is unlocked." } },
		{ { "Prioritize foreground app", Pref = false, Note = "Pay using an app that is NFC-enabled and running in the foreground." } },
	} }

	SettingsPages.HomeLock = { Title = "Home screen & Lock screen", Cards = {
		{ { "Wallpapers", Open = "Theme Store" }, { "Always-On Display", Pref = true } },
		{ Head = "Home screen",
			{ "Recent tasks manager", Page = "Recents", Watch = "Display.StackedRecents", Value = function()
				return State:Get("Display.StackedRecents") and "Stacked" or "Flat"
			end },
			{ "Lock Home screen layout", Pref = false }, { "Double-tap to lock", Pref = true },
		},
		{ Head = "Lock screen", { "Double-tap to turn on screen", Pref = true }, { "Raise to turn on screen", Pref = true } },
	} }
	SettingsPages.Recents = { Title = "Recent tasks manager", Cards = { { { "Style", Tall = 200, Build = function(row, look)
		for index, name in ipairs({ "Stacked", "Flat" }) do
			local isStack = name == "Stacked"
			local choice = New("TextButton", row, {
				Name = "Recents" .. name, Size = UDim2.new(0.5, 0, 1, -16), Position = UDim2.new((index - 1) * 0.5, 0, 0, 16), BackgroundTransparency = 1,
				Text = "", AutoButtonColor = false, ZIndex = row.ZIndex + 1,
			})
			local small = New("CanvasGroup", choice, {
				Name = "Phone", Size = UDim2.new(0, 62, 0, 132), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), BackgroundColor3 = WHITE,
			})
			Round(small, 10)
			Stroke(small, RGB(120, 120, 125), 1.5, 0)
			New("UIGradient", small, { Rotation = 80, Color = ColorSequence.new(RGB(66, 150, 236), RGB(48, 200, 200)) })
			-- the little cards: { left edge, height, how dark }, as parts of the small phone
			for order, spot in ipairs(isStack and { { 0.01, 0.53, 0.45 }, { 0.08, 0.57, 0.35 }, { 0.19, 0.61, 0.2 } } or { { -0.07, 0.61, 0.3 }, { 0.62, 0.61, 0.3 } }) do
				Round(New("Frame", small, {
					Name = "SmallCard", Size = UDim2.new(0.64, 0, spot[2], 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(spot[1], 0, 0.49, 0),
					BackgroundColor3 = RGB(45, 112, 145):Lerp(RGB(0, 0, 0), spot[3] * 0.6), ZIndex = order + 1,
				}), 6)
			end
			Label(choice, name, 14, look.Text, "Medium", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 138), "Center")
			local ring = New("Frame", choice, {
				Name = "Ring", Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 160), BackgroundTransparency = 1,
			})
			Round(ring)
			local line = Stroke(ring, look.Pale, 1.5, 0)
			State:Bind("Display.StackedRecents", function(on)
				line.Color = on == isStack and look.Blue or look.Pale
				line.Thickness = on == isStack and 5 or 1.5
			end)
			OnClick(choice, function() State:Set("Display.StackedRecents", isStack) end)
		end
	end } } } }

	SettingsPages.Display = { Title = "Display & brightness", Cards = {
		{ { "Light or dark", Tall = 178, Build = function(row, look) -- two small phones, as on the real page
			for index, name in ipairs({ "Light", "Dark" }) do
				local isDark = name == "Dark"
				local colors = SETTINGS_LOOK[name]
				local choice = New("TextButton", row, {
					Name = "Look" .. name, Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.new((index - 1) * 0.5, 0, 0, 0), BackgroundTransparency = 1, Text = "",
					AutoButtonColor = false, ZIndex = row.ZIndex + 1,
				})
				local small = New("Frame", choice, {
					Name = "Phone", Size = UDim2.new(0, 56, 0, 112), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), BackgroundColor3 = colors.Back,
				})
				Round(small, 9)
				Stroke(small, look.Pale, 1, 0)
				for part = 0, 3 do
					Round(New("Frame", small, {
						Name = "SmallCard", Size = UDim2.new(1, -10, 0, 18), Position = UDim2.new(0, 5, 0, 18 + part * 22), BackgroundColor3 = colors.Card, ZIndex = 2,
					}), 5)
				end
				Round(New("Frame", small, { Name = "SmallTitle", Size = UDim2.new(0, 24, 0, 4), Position = UDim2.new(0, 6, 0, 9), BackgroundColor3 = colors.Text, ZIndex = 2 }))
				local mine = isDark == (ControlCenter.IsOn("Dark mode") == true)
				Label(choice, name, 14, mine and look.Blue or look.Text, "Medium", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 142), "Center")
				OnClick(choice, function()
					if ControlCenter.IsOn("Dark mode") ~= isDark then
						ControlCenter.Flip("Dark mode")
					end
				end)
			end
		end }, { "Auto switch", Pref = false }, { "Dark mode settings", Page = "DarkMode" } },
		{ Head = "Brightness",
			{ "Brightness", Range = { "Display.Brightness", 0.08, 1, Percent } }, { "Auto brightness", Pref = true },
			{ "Extra brightness", Pref = false, Note = "Allows you to manually adjust the screen brightness beyond the usual limit. This uses more power." },
		},
		{ Head = "Comfort view",
			{ "Eye Comfort", Page = "Eyes", Watch = "QuickSettings.Toggles", Value = function() return ControlCenter.IsOn("Eye Comfort") and "On" or "Off" end },
			{ "Screen color mode", Page = "Colors", Watch = "Prefs.On", Value = Chosen("Screen color mode", "Vivid") },
			{ "Adaptive tone", Pref = true, Note = "Automatically adjusts the screen color temperature based on the light around you." },
		},
		{ { "HDR video enhancement", Pref = true } },
		{ Head = "Display effects",
			{ "Font", Value = "OPPO Sans" }, { "Display size", Page = "Zoom", Watch = "Prefs.On", Value = Chosen("Display size", "Standard") },
		},
		{
			{ "Screen resolution", Page = "Resolution", Watch = "Prefs.On", Value = Chosen("Screen resolution", "Standard") },
			{ "Screen refresh rate", Page = "Refresh", Watch = "Prefs.On", Value = Chosen("Screen refresh rate", "High") },
			{ "Image sharpener", Pref = false }, { "Video motion enhancement", Pref = false },
			{ "Bright HDR video mode", Pref = false, Note = "Increase screen brightness when playing HDR videos. This will use more power." },
		},
		{ Head = "Screen controls", { "Auto rotate", Tile = "Auto rotate" }, { "Auto screen off", Value = "Never" } },
		{ { "Low-brightness flicker-free eye comfort", Pref = true, Note = "Reduce the visual fatigue caused by screen flickering at a low brightness." } },
	} }
	SettingsPages.DarkMode = { Title = "Dark mode settings", Cards = {
		{ { "Enhanced", Mark = { "Dark mode style", "Enhanced" } }, { "Medium", Mark = { "Dark mode style", "Enhanced" } }, { "Gentle", Mark = { "Dark mode style", "Enhanced" } } },
		{
			{ "Adjust wallpapers to Dark mode", Pref = true },
			{ "Reduce contrast in low light conditions", Pref = true, Note = "Adapt the contrast on screen to your environment." },
		},
	} }
	SettingsPages.Eyes = { Title = "Eye Comfort", Cards = {
		{ { "Enable now", Tile = "Eye Comfort" }, { "Schedule time", Pref = false } },
		{ Head = "Display effects", Tip = "Eye Comfort reduces blue light from the screen.",
			{ "Color", Mark = { "Eye Comfort effect", "Color" }, Note = "Protects your eyes while retaining the original colors." },
			{ "Black and white", Mark = { "Eye Comfort effect", "Color" }, Note = "Further reduces the intensity of bright colors." },
		},
	} }
	SettingsPages.Colors = { Title = "Screen color mode", Cards = {
		{ { "Vivid", Mark = { "Screen color mode", "Vivid" } }, { "Natural", Mark = { "Screen color mode", "Vivid" } }, { "Pro", Mark = { "Screen color mode", "Vivid" } } },
	} }
	SettingsPages.Zoom = { Title = "Display size", Cards = {
		{ Tip = "The size of the phone in the game is under In-game phone.",
			{ "Large", Mark = { "Display size", "Standard" } }, { "Standard", Mark = { "Display size", "Standard" } }, { "Small", Mark = { "Display size", "Standard" } },
		},
	} }
	SettingsPages.Resolution = { Title = "Screen resolution", Cards = {
		{
			{ "Auto select", Mark = { "Screen resolution", "Standard" }, Note = "Saves power by automatically switching the screen resolution." },
			{ "High", Mark = { "Screen resolution", "Standard" } }, { "Standard", Mark = { "Screen resolution", "Standard" } },
		},
		{ { "Adaptive details enhancement", Pref = false, Note = "Recognizes your scene and brings out subtle details." } },
	} }
	SettingsPages.Refresh = { Title = "Screen refresh rate", Cards = {
		{ Tip = "In Roblox the phone moves as fast as your game: its frames per second are the refresh rate.",
			{ "Auto select", Mark = { "Screen refresh rate", "High" }, Note = "Automatically select the best screen refresh rate." },
			{ "Standard", Mark = { "Screen refresh rate", "High" } }, { "High", Mark = { "Screen refresh rate", "High" } },
		},
		{ { "Frames per second right now", Every = true, Value = function()
			return Ask(function() return math.round(1 / game:GetService("Stats").FrameTime) end)
		end } },
	} }

	SettingsPages.Sound = { Title = "Sound & vibration", Cards = {
		{ { "Mode", Tall = 60, Build = function(row, look)
			local buttons = {}
			for index, name in ipairs({ "Ring", "Vibrate", "Silent" }) do
				buttons[index] = TextBtn(row, "Mode_" .. name, name, UDim2.new(0, 94, 0, 36), UDim2.new(0, 14 + (index - 1) * 103, 0, 12), look.Off, look.Text)
				OnClick(buttons[index], function() State:Set("Audio.SoundMode", index) end)
			end
			State:Bind("Audio.SoundMode", function(mode)
				for index, button in ipairs(buttons) do
					button.BackgroundColor3 = index == mode and look.Blue or look.Off
					button.TextColor3 = index == mode and WHITE or look.Text
				end
			end)
		end } },
		{
			{ "Vibrate on ring", Pref = true }, { "Vibrate on silent", Pref = true }, { "Turn off media sounds in Silent mode", Pref = false },
			{ "Do Not Disturb", Tile = "Do Not Disturb" },
		},
		{ { "App-specific volume", Say = "Only Roblox plays sound here" } },
		{ Head = "Volume",
			{ "Media", Range = { "Audio.MediaVolume", 0, 1, Percent } }, { "Ringtone", Range = { "Audio.RingVolume", 0, 1, Percent } },
			{ "Notification", Range = { "Audio.NoticeVolume", 0, 1, Percent } }, { "Alarm", Range = { "Audio.AlarmVolume", 0, 1, Percent } },
		},
		{ { "Volume button function", Choices = { "Media", "Ringtone" } } },
		{ Head = "Ringtone & alert sounds",
			{ "Ringtone", Name = "Ringtone sound", Value = "ColorOS" }, { "Message tone", Value = "Droplet" }, { "Notification tone", Value = "Droplet" },
			{ "More sounds", Page = "Tones" },
		},
		{ Head = "Sound effects",
			{ "Sound effect settings", Page = "Effects", Note = "Tailor the audio experience to different situations." },
			{ "Holo Audio", Pref = false, Note = "Experience sound from different locations when playing multiple sounds." },
		},
		{ Head = "Haptics", { "Haptics", Page = "Haptics" } },
		{ { "More", Page = "SoundMore" } },
	} }
	SettingsPages.Tones = { Title = "More sounds", Cards = { {
		{ "Dial pad tone", Pref = true }, { "Lock screen sound", Pref = true }, { "Screenshot sound", Pref = true }, { "Deletion sound", Pref = true },
		{ "Touch sound", Pref = false }, { "Charging sound", Pref = true },
	} } }
	SettingsPages.Effects = { Title = "Sound effect settings", Cards = { {
		{ "Smart", Mark = { "Sound effect", "Smart" } }, { "Movie", Mark = { "Sound effect", "Smart" } }, { "Gaming", Mark = { "Sound effect", "Smart" } },
		{ "Music", Mark = { "Sound effect", "Smart" } },
	} } }
	SettingsPages.Haptics = { Title = "Haptics", Cards = {
		{
			{ "Haptic feedback", Pref = true, Note = "Provides feedback during interactions and system status changes." },
			{ "How touches feel", Choices = { "Crisp", "Gentle" } },
		},
		{ { "Keypresses", Pref = true, Note = "Supports only the default system keyboard." } },
	} }
	SettingsPages.SoundMore = { Title = "More", Cards = { {
		{ "Play ringtones through headphones", Pref = false, Note = "Incoming call ringtones play only through the headphones." },
		{ "Audio from multiple apps", Pref = false, Note = "Allows multiple apps to play media audio at the same time." },
	} } }

	SettingsPages.Notify = { Title = "Notifications & Quick Settings", Cards = {
		{ Head = "Notifications",
			{ "Display data usage in notification drawer", Pref = false }, { "Swipe down on Lock screen to view notification drawer", Pref = true },
			{ "Anti-peeping for notifications", Pref = false },
		},
		{ { "Manage notifications", Page = "AppList" } },
		{ Head = "Status bar", { "Show Battery Percentage on Status Bar", Value = "On" }, { "Display carrier name", Pref = true } },
		{ Head = "Other",
			{ "Simplify banner notifications when using an app in full screen", Pref = true }, { "Wake screen when a notification is received", Pref = true },
		},
	} }

	local swipes = "This phone unlocks with a swipe"
	SettingsPages.Password = { Title = "Password & biometrics", Cards = {
		{ Head = "Unlock methods",
			{ "Lock screen password", Say = swipes }, { "Face", Say = swipes }, { "Fingerprint", Say = swipes }, { "Smart Lock", Say = swipes },
		},
		{ Head = "Password management",
			{ "Privacy password", Note = "Used to unlock App Lock, Hide Apps, and Private Safe", Say = "This phone keeps no passwords" },
			{ "Additional settings", Page = "PasswordMore" },
		},
	} }
	SettingsPages.PasswordMore = { Title = "Additional settings", Cards = { { { "Show password", Pref = true, Note = "Show password characters briefly as you enter them." } } } }
	SettingsPages.Privacy = { Title = "Security & privacy", Cards = {
		{ { "Block camera", Tile = "Camera permission" }, { "Block microphone", Tile = "Microphone permission" }, { "App Lock", Tile = "App Lock" } },
		{ { "Web browser", Note = "What Chrome keeps, and how to clear it", Open = "Chrome" } },
	} }
	SettingsPages.Emergency = { Title = "Safety & emergency", Cards = {
		{ { "Emergency SOS", Pref = false, Note = "A game phone cannot call for help" } }, { { "Emergency alerts", Pref = true } },
	} }
	SettingsPages.Location = { Title = "Location", Cards = {
		{ { "Use location", Tile = "Location" } },
		{ { "Alerts for location access in background", Pref = true, Note = "You'll receive an alert when an app keeps accessing your location." } },
		{ { "App location permissions", Page = "AppList" } },
		{ Head = "Positioning control", { "Wi-Fi and Bluetooth scanning", Pref = true } },
		{ Head = "Where you are in the game", { "Position", Every = true, Value = function()
			local body = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
			local place = body and body.Position
			return place and string.format("%d, %d, %d", place.X, place.Y, place.Z) or "Unknown"
		end } },
	} }

	SettingsPages.Apps = { Title = "Apps", Cards = {
		{ { "App management", Page = "AppList" }, { "Default apps", Page = "Defaults" } },
		{ { "Recent tasks manager", Page = "Recents" } },
		{ { "Auto launch", Pref = false }, { "App Lock", Tile = "App Lock" } },
	} }
	SettingsPages.Defaults = { Title = "Default apps", Cards = {
		{ { "Browser app", Value = "Chrome" }, { "Phone app", Value = "Phone" }, { "Messages app", Value = "Messages" }, { "Home app", Value = "System Launcher" } },
	} }
	SettingsPages.AppList = { Title = "App management", Cards = function()
		local rows = {}
		for name in pairs(Views) do
			table.insert(rows, { name, App = name, Open = name })
		end
		table.sort(rows, function(a, b) return string.lower(a[1]) < string.lower(b[1]) end)
		return { rows }
	end }
	SettingsPages.Battery = { Title = "Battery", Cards = {
		{ { "Battery level", Watch = "Power.BatteryLevel", Value = function() return State:Get("Power.BatteryLevel") .. "%" end } },
		{ { "Power saving mode", Tile = "Power saving mode" }, { "Super power saving mode", Tile = "Super power saving mode" }, { "High performance mode", Tile = "High performance mode" } },
		{ { "Smart charging", Pref = true } },
	} }
	SettingsPages.Access = { Title = "Accessibility & care", Cards = {
		{ Head = "Vision", { "Select to Speak", Tile = "Select to Speak" }, { "Text-to-speech settings", Say = "Roblox cannot read text aloud for scripts" } },
		{ Head = "Display",
			{ "Magnification", Say = "Pinch a photo to make it bigger" }, { "Color correction", Pref = false }, { "Color inversion", Pref = false },
			{ "High contrast text", Pref = false }, { "Reduce white point", Pref = false, Note = "Reduce the intensity of bright colors." },
			{ "Remove animations", Say = "Use Animation speed below" },
		},
		{ Head = "Hearing", { "Live Caption", Pref = false, Note = "Get captions for calls, videos, and other media" }, { "Mono audio", Pref = false, Note = "Merges the left and right channels" } },
		{ Head = "Operation feedback", { "Touch & hold delay", Choices = { "Short", "Medium", "Long" } }, { "Ignore repeated taps", Pref = false } },
		{ Head = "Interaction", { "Animation speed", Range = { "Display.AnimationSpeed", 0.5, 2, function(speed) return string.format("%.1fx", speed) end } },
			{ "Assistive Ball", Tile = "Assistive Ball" }, { "Motion cues", Tile = "Motion cues" }, { "Air scroll", Tile = "Air scroll" } },
	} }

	SettingsPages.System = { Title = "System & update", Cards = {
		{ { "Software update", Say = "ColorOS 17 is up to date" } },
		{
			{ "System navigation", Page = "Navigation", Value = "Gestures" }, { "Language", Value = "English" }, { "App languages", Say = "Every app here speaks English" },
			{ "Input method", Value = "Roblox keyboard" }, { "Date & time", Page = "Time" },
		},
		{ { "Reset phone", Say = "Delete ColorOS17/System/settings.json to start anew" }, { "Recommended services", Say = Elsewhere("Recommended services") } },
	} }
	SettingsPages.Navigation = { Title = "System navigation", Cards = {
		{ { "Gestures", Mark = { "System navigation", "Gestures" }, Note = "Swipe up to go home, swipe up and hold for recent tasks, swipe from the side to go back." } },
		{ { "Vibrate on back navigation", Pref = true }, { "Mistouch prevention", Choices = { "Only in full screen", "On", "Off" } } },
		{ Head = "Other", { "Swipe animations (beta)", Pref = true, Note = "Show an animation when you swipe to go back." } },
	} }
	SettingsPages.Time = { Title = "Date & time", Cards = {
		{ { "Time format", Value = "24-hour" } },
		{ { "Set time automatically", Pref = true }, { "Date", Every = true, Value = function() return os.date("%d %B %Y") end }, { "Time", Every = true, Value = TimeText } },
		{ { "Set time zone automatically", Pref = true }, { "Time zone", Value = function() return "UTC" .. os.date("%z") end } },
		{ { "Dual clock", Open = "Clock", Note = "Display both clocks when they are set to different time zones" } },
	} }
	SettingsPages.About = { Title = "About device", Cards = {
		{ { "ColorOS", Tall = 150, Build = function(row, look)
			local card = New("ImageLabel", row, {
				Name = "ColorOSCard", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(52, 44, 128), Image = Asset("Settings_v6/st_banner.png"),
				ScaleType = Enum.ScaleType.Crop, ZIndex = row.ZIndex + 1,
			})
			Round(card, 16)
			Label(card, "ColorOS 17", 28, WHITE, "Bold", UDim2.new(1, -40, 0, 36), UDim2.new(0, 20, 0, 84), "Left")
			Label(card, "Up to date", 13, WHITE, "Medium", UDim2.new(1, -40, 0, 18), UDim2.new(0, 20, 0, 118), "Left")
		end } },
		{ { "Squares", Tall = 96, Build = function(row, look)
			for index, spec in ipairs({ { "Device name", "OPPO Find X9 Ultra" }, { "Storage", "187 GB / 512 GB" } }) do
				local x = (index - 1) * 164 + 16
				Label(row, spec[1], 13, look.Second, "Medium", UDim2.new(0, 140, 0, 18), UDim2.new(0, x, 0, 18), "Left")
				Label(row, spec[2], 15, look.Text, "Bold", UDim2.new(0, 140, 0, 40), UDim2.new(0, x, 0, 40), "Left").TextWrapped = true
			end
			New("Frame", row, { Name = "Line", Size = UDim2.new(0, 1, 1, -32), Position = UDim2.new(0.5, 0, 0, 16), BackgroundColor3 = look.Line, ZIndex = row.ZIndex + 1 })
		end } },
		{
			{ "Processor", Value = "Snapdragon 8 Elite" }, { "RAM", Value = "16 GB" }, { "Cameras", Value = "0.5x to 120x" }, { "Battery", Value = "7000 mAh" },
			{ "Display", Value = "6.8 inches, 120 Hz" },
		},
		{ { "Warranty", Say = "No warranty on a phone made of Luau" }, { "Version", Page = "Version" }, { "Legal information", Page = "Legal" }, { "Status", Page = "Status" } },
		{ { "Experience improvement programs", Say = "This phone sends nothing to anyone" } },
	} }
	local started = os.clock()
	SettingsPages.Status = { Title = "Status", Cards = { {
		{ "SIM card status", Value = "No SIM card" }, { "Battery status", Value = "Not charging" },
		{ "Battery level", Watch = "Power.BatteryLevel", Value = function() return State:Get("Power.BatteryLevel") .. "%" end }, { "Brand", Value = "OPPO" },
		{ "IP address", Value = "192.168.1.27" },
		{ "Up time", Every = true, Value = function()
			local time = math.floor(os.clock() - started)
			return string.format("%d:%02d:%02d", time / 3600, time / 60 % 60, time % 60)
		end },
		{ "Account", Page = "Account" },
	} } }
	SettingsPages.Version = { Title = "Version", Cards = {
		{
			{ "Version number", Value = "CPH2791_17.0.0.120(EX01)" }, { "ColorOS version", Value = "17.0" }, { "Phone script", Value = BUILD },
		},
		{
			{ "Android version", Value = "17" }, { "Roblox version", Value = function() return Ask(version) end },
		},
	} }
	SettingsPages.Legal = { Title = "Legal information", Cards = {
		{ { "Pictures and fonts", Note = "Belong to OPPO, the Chrome logo to Google" }, { "Web pages", Note = "Run by the web helper on your PC, or read by the phone itself" } },
	} }

	SettingsPages.Phone = { Title = "In-game phone", Cards = {
		{ Head = "Holding the phone",
			{ "Key to raise the phone", Note = "Press it again to put it away", Build = function(row, look)
				local KeyButton = TextBtn(row, "RaiseKeyButton", "", UDim2.new(0, 84, 0, 32), UDim2.new(1, -100, 0.5, -16), look.Off, look.Text)
				State:Bind("Session.RaiseKey", function(key)
					KeyButton.Text = key
				end)
				OnClick(KeyButton, function()
					KeyButton.Text = "Press..."
					Chassis2D.CatchKey = function(key)
						if key ~= "Escape" and key ~= "Unknown" then
							State:Set("Session.RaiseKey", key)
						end
						KeyButton.Text = State:Get("Session.RaiseKey")
					end
				end)
				Keep(function() Chassis2D.CatchKey = nil end)
			end },
			{ "Phone button on the screen", Note = "For touch, or if you like it", Path = "Session.PhoneButton" },
			{ "Phone size", Note = function() return Percent(State:Get("Session.PhoneScale")) end, Watch = "Session.PhoneScale", Build = function(row, look)
				for index, step in ipairs({ -0.05, 0.05 }) do
					OnClick(TextBtn(row, step < 0 and "SmallerButton" or "BiggerButton", step < 0 and "-" or "+", UDim2.new(0, 38, 0, 32),
						UDim2.new(1, -146 + index * 46, 0.5, -16), look.Off, look.Text), function()
						Chassis2D.ChangeSize(step)
					end)
				end
			end },
		},
		{ Head = "Motion and effects",
			{ "Animation speed", Range = { "Display.AnimationSpeed", 0.5, 2, function(speed) return string.format("%.1fx", speed) end } },
			{ "Real blur", Note = "Behind quick settings. Off: the old blur", Path = "Display.RealBlur" },
			{ "Full start-up animation", Note = "About 23 seconds instead of 5", Path = "Display.FullBoot" },
		},
	} }
end

Views["Settings"] = function()
	local DP = SCREEN_W / 360 -- everything here has the sizes of the real app, whose screen is 360 wide
	local TALL = SCREEN_H / DP
	local BAR = 90 -- status bar and the row of the back arrow
	local BIG, SMALL = 32, 18 -- size of the title at the top, and once you have scrolled
	HeaderBar.Visible = false
	Keep(function() HeaderBar.Visible = true end)

	local App = New("Frame", Stage, {
		Name = "SettingsApp", Size = UDim2.new(0, 360, 0, TALL), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 36,
	})
	Keep(App)
	New("UIScale", App, { Scale = DP })

	local look
	local open = {} -- the pages from the first to the one you see: { Id, Frame, Scope, List }
	local leaving = {} -- pages that slide out
	local leavingMenus = {} -- small menus, taken away with the app at the latest
	Keep(function()
		for _, scope in ipairs(leavingMenus) do
			Undo(scope)
		end
	end)
	local Push, Pop

	-- One number for all pages: 0 = the first page is there, 1 = the second one. In between both are, so it can turn around anywhere.
	local function Place(page, away) -- away: -1 = right of the screen, 0 = there, 1 = under the next page
		page.Frame.Visible = away > -0.999 and away < 0.999
		page.Frame.Position = UDim2.new(away < 0 and math.min(-away, 1) or -0.28 * math.min(away, 1), 0, 0, 0)
	end
	local depth = Spring.new(0, Motion.SettingsPage, function(at)
		for index, page in ipairs(open) do
			Place(page, at - (index - 1))
		end
		for index = #leaving, 1, -1 do
			local page = leaving[index]
			Place(page, at - page.Order)
			if not page.Frame.Visible then
				table.remove(leaving, index)
				Undo(page.Scope)
			end
		end
	end)

	local function Read(value)
		return type(value) == "function" and value() or value or ""
	end
	-- What a switch shows and what it changes
	local function Source(row)
		local source = { On = look.Blue, Off = look.Off }
		if row.Path then
			source.Get = function() return State:Get(row.Path) end
			source.Set = function(on) State:Set(row.Path, on) end
			source.Bind = function(callback) State:Bind(row.Path, callback) end
		elseif row.Tile then
			source.Get = function() return ControlCenter.IsOn(row.Tile) == true end
			source.Set = function() ControlCenter.Flip(row.Tile) end
			source.Bind = function(callback)
				State:Bind("QuickSettings.Toggles", function() callback(source.Get()) end)
			end
		else
			source.Get = function()
				local saved = State:Get("Prefs.On")[row[1]]
				if saved == nil then
					return row.Pref
				end
				return saved
			end
			source.Set = function(on)
				State:Get("Prefs.On")[row[1]] = on
				State:Set("Prefs.On", State:Get("Prefs.On"))
				State:Tell("Prefs.On")
			end
			source.Bind = function(callback)
				State:Bind("Prefs.On", function() callback(source.Get()) end)
			end
		end
		return source
	end

	local function Choose(name, value)
		State:Get("Prefs.On")[name] = value
		State:Set("Prefs.On", State:Get("Prefs.On"))
		State:Tell("Prefs.On")
	end
	-- The small menu of a row with a choice. It opens beside the row and shuts with a choice, a tap beside it or back.
	local closeMenu
	local function OpenMenu(row, frame)
		local scope, before = {}, Scope
		Scope = scope
		local away = New("TextButton", App, { Name = "MenuAway", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 90 })
		Keep(away)
		local scale = math.max(App.AbsoluteSize.X / 360, 0.01)
		local tall, y = #row.Choices * 48 + 16, (frame.AbsolutePosition.Y + frame.AbsoluteSize.Y - App.AbsolutePosition.Y) / scale - 6
		local below = y + tall < TALL - 30
		local menu = New("CanvasGroup", App, {
			Name = "ChoiceMenu", Size = UDim2.new(0, 220, 0, tall), AnchorPoint = Vector2.new(1, below and 0 or 1), BackgroundColor3 = look.Card, ZIndex = 91,
			Position = UDim2.new(0, 336, 0, below and y or y - frame.AbsoluteSize.Y / scale + 12),
		})
		Keep(menu)
		Round(menu, 20)
		Stroke(menu, look.Line, 1, 0)
		local size = New("UIScale", menu, { Scale = 0.6 })
		local spring
		spring = Spring.new(0, Motion.Menu, function(p)
			size.Scale = Lerp(0.6, 1, p)
			menu.GroupTransparency = 1 - math.clamp(p, 0, 1)
			if spring and spring.Target == 0 and p < 0.02 then
				Undo(scope)
			end
		end)
		local now = State:Get("Prefs.On")[row[1]] or row.Choices[1]
		local function Shut()
			closeMenu = nil
			away.Visible = false
			spring:SetTarget(0)
		end
		for index, choice in ipairs(row.Choices) do
			local line = New("TextButton", menu, {
				Name = "Choice_" .. choice, Size = UDim2.new(1, 0, 0, 48), Position = UDim2.new(0, 0, 0, 8 + (index - 1) * 48), BackgroundTransparency = 1, Text = "",
				AutoButtonColor = false, ZIndex = 92,
			})
			Label(line, choice, 16, choice == now and look.Blue or look.Text, "Medium", UDim2.new(1, -64, 1, 0), UDim2.new(0, 20, 0, 0), "Left")
			if choice == now then
				New("ImageLabel", line, {
					Name = "Tick", Size = UDim2.new(0, 20, 0, 20), Position = UDim2.new(1, -38, 0.5, -10), BackgroundTransparency = 1, Image = Asset("Chrome/cr_check.png"),
					ImageColor3 = look.Blue, ZIndex = 93,
				})
			end
			OnClick(line, function()
				Choose(row[1], choice)
				Shut()
			end)
		end
		OnClick(away, Shut)
		closeMenu = Shut
		Scope = before
		table.insert(leavingMenus, scope)
		spring:SetTarget(1)
	end

	local function Go(row, frame)
		if row.Choices then
			if frame then
				OpenMenu(row, frame)
			end
		elseif row.Mark then
			Choose(row.Mark[1], row[1])
		elseif row.Page then
			Push(row.Page)
		elseif row.Open then
			ApplicationsManager.OpenApp(row.Open)
		elseif row.Say then
			Toast(row.Say)
		end
	end

	-- Draws a row at y of a card and returns its height
	local function DrawRow(card, row, y, isLast)
		local goes = row.Page or row.Open or row.Say or row.Choices or row.Mark
		local left = row.Icon and 56 or (row.Face or row.App) and 72 or 16
		local hasSwitch = row.Path or row.Tile or row.Pref ~= nil
		local lines = 1 -- a long note breaks into lines, and so does a long name
		if type(row.Note) == "string" then
			lines = math.ceil(#row.Note * 5.1 / (328 - left - (hasSwitch and 72 or goes and 36 or 16)))
		end
		local names = math.ceil(#row[1] * 7 / (328 - left - (hasSwitch and 72 or goes and 36 or 16)))
		if row.Value or row.Choices or row.Range or row.Build then
			names = 1
		end
		local tall = row.Tall or row.Range and 74 or row.Note and 48 + lines * 16 + (names - 1) * 20 or 52 + (names - 1) * 20
		local frame = New(goes and "TextButton" or "Frame", card, {
			Name = "Row_" .. (row.Name or row[1]), Size = UDim2.new(1, 0, 0, tall), Position = UDim2.new(0, 0, 0, y), BackgroundTransparency = 1,
			BackgroundColor3 = look.Press, ZIndex = card.ZIndex + 1,
		})
		if goes then
			frame.Text, frame.AutoButtonColor = "", false
			Round(frame, 16)
			Drag(frame, {
				Begin = function() frame.BackgroundTransparency = 0.93 end,
				End = function() frame.BackgroundTransparency = 1 end,
			})
			OnClick(frame, function() Go(row, frame) end)
		end
		if row.Tall and row.Build then
			row.Build(frame, look)
			return tall
		end
		if row.Icon then
			New("ImageLabel", frame, {
				Name = "Icon", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0, 16, 0.5, -12), BackgroundTransparency = 1,
				Image = Asset("Settings_v6/st_" .. row.Icon .. ".png"), ZIndex = frame.ZIndex + 1,
			})
		elseif row.Face then
			Round(New("ImageLabel", frame, {
				Name = "Face", Size = UDim2.new(0, 44, 0, 44), Position = UDim2.new(0, 16, 0.5, -22), BackgroundColor3 = look.Off, ZIndex = frame.ZIndex + 1,
				Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150",
			}))
		elseif row.App then
			local icon = AssetEngine.CreateIcon(row.App, 36, frame)
			icon.Position, icon.ZIndex = UDim2.new(0, 16, 0.5, -18), frame.ZIndex + 1
		end
		local right = 16
		if row.Choices then
			for turn = -1, 1, 2 do -- two small arrows, up and down
				New("ImageLabel", frame, {
					Name = "UpDown", Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new(1, -31, 0.5, turn * 5 - 7), BackgroundTransparency = 1, Rotation = turn * 90,
					Image = Asset("Settings_v6/st_next.png"), ImageColor3 = look.Second, ZIndex = frame.ZIndex + 1,
				})
			end
			right = 36
		elseif row.Mark then
			local tick = New("ImageLabel", frame, {
				Name = "Tick", Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(1, -38, 0.5, -11), BackgroundTransparency = 1, Image = Asset("Chrome/cr_check.png"),
				ImageColor3 = look.Blue, ZIndex = frame.ZIndex + 1,
			})
			State:Bind("Prefs.On", function(all)
				tick.Visible = (all[row.Mark[1]] or row.Mark[2]) == row[1]
			end)
			right = 36
		elseif goes and not row.Lock then
			New("ImageLabel", frame, {
				Name = "Arrow", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, -34, 0.5, -12), BackgroundTransparency = 1,
				Image = Asset("Settings_v6/st_next.png"), ImageColor3 = look.Pale, ZIndex = frame.ZIndex + 1,
			})
			right = 36
		elseif row.Lock then
			New("ImageLabel", frame, {
				Name = "Signal", Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(1, -38, 0.5, -11), BackgroundTransparency = 1,
				Image = Glyph("wifi"), ImageColor3 = look.Text, ZIndex = frame.ZIndex + 1,
			})
			right = 48
		end
		if hasSwitch then
			CreateSwitch(frame, Source(row))
			right = 72
		elseif row.Build then
			row.Build(frame, look)
			right = 116
		elseif row.Range then
			CreateSlider(frame, row.Range[1], row.Range[2], row.Range[3], row.Range[4], look)
		end
		local wide = 328 - left - right
		local value
		local says, watch = row.Value, row.Watch
		if row.Choices then
			says, watch = function() return State:Get("Prefs.On")[row[1]] or row.Choices[1] end, "Prefs.On"
		end
		if says then
			value = Label(frame, "", 14, look.Second, "Medium", UDim2.new(0, wide * 0.6, 1, 0), UDim2.new(1, -right - wide * 0.6, 0, 0), "Right")
			value.Name, value.TextTruncate = "Value", Enum.TextTruncate.AtEnd
			wide = wide * (right == 36 and 0.6 or 0.5)
		end
		local title = Label(frame, row[1], 16, look.Text, "Medium", UDim2.new(0, wide, 0, row.Range and 22 or row.Note and names * 20 + 2 or tall),
			UDim2.new(0, left, 0, row.Range and 12 or row.Note and 11 or 0), "Left")
		title.Name, title.TextWrapped = "Title", true
		local note
		if row.Note then
			note = Label(frame, "", 12, look.Second, "Regular", UDim2.new(0, wide, 0, 2 + lines * 16), UDim2.new(0, left, 0, 14 + names * 20), "Left")
			note.Name, note.TextTruncate, note.TextWrapped = "Note", Enum.TextTruncate.AtEnd, lines > 1
			note.TextYAlignment = lines > 1 and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center
		end
		local function Fill()
			if value then value.Text = Read(says) end
			if note then note.Text = Read(row.Note) end
		end
		if watch then
			State:Bind(watch, Fill)
		else
			Fill()
		end
		if row.Every then
			EverySecond(Fill)
		end
		if not isLast then
			New("Frame", frame, {
				Name = "Line", Size = UDim2.new(1, -left - 16, 0, 1), Position = UDim2.new(0, left, 1, -1), BackgroundColor3 = look.Line, ZIndex = frame.ZIndex + 1,
			})
		end
		return tall
	end

	-- Draws all cards under y into content and returns where they end
	local function DrawCards(content, cards, y)
		for _, rows in ipairs(cards) do
			if rows.Head then
				Label(content, rows.Head, 14, look.Second, "Medium", UDim2.new(1, -64, 0, 28), UDim2.new(0, 32, 0, y + 2), "Left")
				y = y + 30
			end
			local card = New("Frame", content, {
				Name = "Card", Size = UDim2.new(0, 328, 0, 0), Position = UDim2.new(0, 16, 0, y), BackgroundColor3 = look.Card, ZIndex = content.ZIndex + 1,
			})
			Round(card, 16)
			local inCard = 0
			for index, row in ipairs(rows) do
				inCard = inCard + DrawRow(card, row, inCard, index == #rows)
			end
			card.Size = UDim2.new(0, 328, 0, inCard)
			y = y + inCard + 12
			if rows.Tip then
				local tall = math.ceil(#rows.Tip * 5.1 / 296) * 16 + 2
				local tip = Label(content, rows.Tip, 12, look.Second, "Regular", UDim2.new(0, 296, 0, tall), UDim2.new(0, 32, 0, y - 6), "Left")
				tip.Name, tip.TextWrapped = "Tip", true
				y = y + tall + 6
			end
		end
		return y
	end

	-- Every row of every page, for the search
	local index
	local function Index()
		index = {}
		for id, page in pairs(SettingsPages) do
			for _, rows in ipairs(Read(page.Cards)) do
				for _, row in ipairs(rows) do
					if not (row.Face or row.App or row.Tall) then
						table.insert(index, { Row = row, Id = id, Where = page.Title })
					end
				end
			end
		end
		table.sort(index, function(a, b)
			return a.Row[1] == b.Row[1] and a.Id < b.Id or a.Row[1] < b.Row[1]
		end)
	end

	local function MakeSearch(page, top)
		local bar = New("Frame", top, {
			Name = "SearchBar", Size = UDim2.new(1, -32, 0, 40), Position = UDim2.new(0, 16, 0, BAR + 62), BackgroundColor3 = look.Search, ZIndex = 45,
		})
		Round(bar)
		New("ImageLabel", bar, {
			Name = "Magnifier", Size = UDim2.new(0, 20, 0, 20), Position = UDim2.new(0, 14, 0.5, -10), BackgroundTransparency = 1, Image = Asset("Settings_v6/st_search.png"),
			ImageColor3 = look.Second, ZIndex = 46,
		})
		local box = New("TextBox", bar, {
			Name = "SettingsSearch", Size = UDim2.new(1, -56, 1, 0), Position = UDim2.new(0, 42, 0, 0), BackgroundTransparency = 1, Text = "",
			PlaceholderText = "Search settings", PlaceholderColor3 = look.Second, TextColor3 = look.Text, TextSize = 15, Weight = "Regular",
			TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 46,
		})
		local results = New("ScrollingFrame", page.Frame, {
			Name = "SearchResults", Size = UDim2.new(1, 0, 1, -BAR - 112), Position = UDim2.new(0, 0, 0, BAR + 112), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 0, Visible = false, ZIndex = 38,
		})
		local none = Label(page.Frame, "No results", 15, look.Second, "Medium", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 260), "Center")
		none.Name, none.Visible, none.ZIndex = "NoHits", false, 39
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local wanted = string.lower(string.match(box.Text, "^%s*(.-)%s*$"))
			results:ClearAllChildren()
			page.List.Visible, results.Visible, none.Visible = wanted == "", wanted ~= "", false
			if wanted == "" then
				page.Shift()
				return
			end
			page.ToTop()
			if not index then
				Index()
			end
			local rows = {}
			for _, entry in ipairs(index) do
				if #rows < 30 and string.find(string.lower(entry.Row[1]), wanted, 1, true) then
					table.insert(rows, entry)
				end
			end
			none.Visible = #rows == 0
			local y = 8
			for _, entry in ipairs(rows) do
				local hit = New("TextButton", results, {
					Name = "Hit_" .. entry.Row[1], Size = UDim2.new(0, 328, 0, 60), Position = UDim2.new(0, 16, 0, y), BackgroundColor3 = look.Card, Text = "",
					AutoButtonColor = false, ZIndex = 39,
				})
				Round(hit, 16)
				Label(hit, entry.Row[1], 16, look.Text, "Medium", UDim2.new(1, -32, 0, 22), UDim2.new(0, 16, 0, 9), "Left")
				Label(hit, entry.Where, 12, look.Second, "Regular", UDim2.new(1, -32, 0, 18), UDim2.new(0, 16, 0, 32), "Left")
				OnClick(hit, function()
					box:ReleaseFocus()
					if entry.Id == "Main" then
						Go(entry.Row)
					else
						Push(entry.Id)
					end
				end)
				y = y + 68
			end
			results.CanvasSize = UDim2.new(0, 0, 0, y + 30)
			results.CanvasPosition = Vector2.new(0, 0)
		end)
		page.Search, page.SearchBar = box, bar
	end

	-- Draws a page. order: 0 = the first one
	local function Draw(page)
		local info, before = SettingsPages[page.Id], Scope
		Scope = page.Scope
		local frame = New("Frame", App, {
			Name = "Page_" .. page.Id, Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = look.Back, Active = true, ZIndex = 37 + page.Order, Visible = false,
		})
		page.Frame = frame
		Keep(frame)
		-- a button under everything: a tap beside a row must not reach the page below
		New("TextButton", frame, { Name = "Floor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 37 })
		local isMain = page.Order == 0
		local list = New("ScrollingFrame", frame, {
			Name = isMain and "SettingsList" or "PageList", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ZIndex = 38,
		})
		page.List = list
		local start = New("Frame", list, { Name = "Start", Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 }) -- shows how far the list is scrolled
		local ends = DrawCards(list, Read(info.Cards), BAR + (isMain and 114 or 62))
		list.CanvasSize = UDim2.new(0, 0, 0, ends + 40)
		local top = New("Frame", frame, { Name = "TopBar", Size = UDim2.new(1, 0, 0, BAR), BackgroundColor3 = look.Back, ZIndex = 44 })
		if isMain then
			MakeSearch(page, top)
		else
			local back = New("ImageButton", top, {
				Name = "PageBack", Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0, 10, 0, 45), BackgroundTransparency = 1, AutoButtonColor = false, ZIndex = 45,
				Image = "",
			})
			New("ImageLabel", back, {
				Name = "Picture", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0.5, -12, 0.5, -12), BackgroundTransparency = 1, ZIndex = 46,
				Image = Asset("Settings_v6/st_back.png"), ImageColor3 = look.Text,
			})
			Pressable(back, back)
			OnClick(back, function() Pop() end)
			if info.More then -- three dots at the right
				local more = New("TextButton", top, {
					Name = "PageMore", Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(1, -50, 0, 45), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 45,
				})
				for dot = -1, 1 do
					Round(New("Frame", more, {
						Name = "Dot", Size = UDim2.new(0, 4, 0, 4), Position = UDim2.new(0.5, -2, 0.5, dot * 7 - 2), BackgroundColor3 = look.Text, ZIndex = 46,
					}))
				end
				Pressable(more, more)
				OnClick(more, function() Push(info.More) end)
			end
		end
		local title = Label(top, info.Title, BIG, look.Text, "Medium", UDim2.new(0, 312, 0, 44), UDim2.new(0, 24, 0, 0), "Left")
		title.Name, title.AnchorPoint, title.ZIndex, title.TextTruncate = "BigTitle", Vector2.new(0, 0.5), 45, Enum.TextTruncate.AtEnd
		if #info.Title > 18 then
			title.TextSize = 25 -- the real one breaks long titles into two lines or makes them smaller
		end
		local grown = New("UIScale", title, { Scale = 1 })
		function page.Shift() -- places the title for how far the list is scrolled
			local scale = math.max(list.AbsoluteSize.X / 360, 0.01)
			local scrolled = list.Visible and (list.AbsolutePosition.Y - start.AbsolutePosition.Y) / scale or 0
			local part = math.clamp(scrolled / 56, 0, 1)
			grown.Scale = Lerp(1, SMALL / title.TextSize, part)
			title.Position = UDim2.new(0, Lerp(24, isMain and 24 or 56, part), 0, Lerp(BAR + 30, 65, part) - math.min(scrolled, 0))
			if page.SearchBar then
				page.SearchBar.Position = UDim2.new(0, 16, 0, BAR + 62 - math.min(scrolled, 62))
				top.Size = UDim2.new(1, 0, 0, BAR + math.clamp(scrolled, 0, 50)) -- what scrolls away stays behind the search bar
			end
		end
		function page.ToTop()
			list.CanvasPosition = Vector2.new(0, 0)
			page.Shift()
		end
		list:GetPropertyChangedSignal("CanvasPosition"):Connect(page.Shift)
		page.Shift()
		if info.Watch then -- rows come and go with this setting
			local first = true
			State:Bind(info.Watch, function()
				if not first then
					task.delay(Motion.SettingsWait, function() -- the switch glides over first
						if page.Frame == frame and frame.Parent then
							page.Again()
						end
					end)
				end
				first = false
			end)
		end
		Scope = before
		function page.Again()
			local at, text = list.CanvasPosition, page.Search and page.Search.Text
			local old = page.Scope
			page.Scope = {}
			Draw(page)
			page.List.CanvasPosition = at
			page.Shift()
			if text and text ~= "" then
				page.Search.Text = text
			end
			page.Frame.Position, page.Frame.Visible = frame.Position, frame.Visible
			Undo(old)
		end
	end

	function Push(id)
		for index = #leaving, 1, -1 do -- a page that still slides out would lie on the same level
			Undo(table.remove(leaving, index).Scope)
		end
		local page = { Id = id, Order = #open, Scope = {} }
		table.insert(open, page)
		Draw(page)
		depth:SetTarget(page.Order)
	end
	function Pop()
		if closeMenu then
			closeMenu()
			return true
		end
		local page = open[#open]
		if #open > 1 then
			table.remove(open)
			table.insert(leaving, page)
			depth:SetTarget(#open - 1)
			return true
		end
		if page.Search.Text ~= "" then
			page.Search.Text = ""
			return true
		end
		return false
	end
	AppBack = Pop
	Keep(function()
		for _, list in ipairs({ open, leaving }) do
			for _, page in ipairs(list) do
				Undo(page.Scope)
			end
		end
	end)

	local isDark
	State:Bind("QuickSettings.Toggles", function()
		if isDark == (ControlCenter.IsOn("Dark mode") == true) then
			return
		end
		isDark = ControlCenter.IsOn("Dark mode") == true
		look = isDark and SETTINGS_LOOK.Dark or SETTINGS_LOOK.Light
		SetAppTheme(isDark, look.Back)
		for _, page in ipairs(open) do
			page.Again()
		end
	end)
	Push("Main")
	depth:SnapTo(0)
	ApplicationsManager.ShowSettings = Push
	Keep(function() ApplicationsManager.ShowSettings = nil end)
	local wanted = ApplicationsManager.SettingsPage
	ApplicationsManager.SettingsPage = nil
	if wanted then
		Push(wanted)
		depth:SnapTo(1)
	end
end
end

-----------------------------------------------------------------------
-- 6. WEATHER (Dynamic Sky, Forecast Strip, 7-Day Outlook)
-----------------------------------------------------------------------
Views["Weather"] = function()
	SetAppTheme(true, RGB(35, 95, 175))

	local WScroll = New("ScrollingFrame", ContentFrame, {
		Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ScrollBarThickness = 2,
		CanvasSize = UDim2.new(0, 0, 0, 580), ZIndex = 37,
	})

	New("TextLabel", WScroll, {
		Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, 12), BackgroundTransparency = 1,
		Text = "San Francisco", TextColor3 = WHITE, TextSize = 22, Weight = "Bold", ZIndex = 38,
	})

	New("TextLabel", WScroll, {
		Size = UDim2.new(1, 0, 0, 68), Position = UDim2.new(0, 0, 0, 36), BackgroundTransparency = 1,
		Text = "26°", TextColor3 = WHITE, TextSize = 56, Weight = "Medium", ZIndex = 38,
	})

	New("TextLabel", WScroll, {
		Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 0, 106), BackgroundTransparency = 1,
		Text = "Sunny / Clear  •  H: 29°  L: 19°", TextColor3 = RGB(220, 235, 255), TextSize = 13,
		Weight = "Regular", ZIndex = 38,
	})

	-- Hourly Forecast Strip Card
	local HourlyCard = CreateCard(WScroll, UDim2.new(1, -32, 0, 100), UDim2.new(0, 16, 0, 140), WHITE, 0.82)
	local HScroll = New("ScrollingFrame", HourlyCard, {
		Size = UDim2.new(1, -16, 1, -16), Position = UDim2.new(0, 8, 0, 8), BackgroundTransparency = 1,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 360, 0, 0), ZIndex = HourlyCard.ZIndex + 1,
	})

	local hours = {
		{ V = "26°" },
		{ V = "26°" },
		{ V = "25°" },
		{ V = "23°" },
		{ V = "21°" },
		{ V = "20°" },
	}

	for i, h in ipairs(hours) do
		local hItem = New("Frame", HScroll, {
			Size = UDim2.new(0, 56, 1, 0), Position = UDim2.new(0, (i - 1) * 60, 0, 0),
			BackgroundTransparency = 1, ZIndex = HScroll.ZIndex + 1,
		})

		New("TextLabel", hItem, {
			Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 0, 4), BackgroundTransparency = 1,
			Text = i == 1 and "Now" or os.date("%H:00", os.time() + (i - 1) * 3600), TextColor3 = RGB(220, 235, 255), TextSize = 11, Weight = "Regular",
			ZIndex = hItem.ZIndex + 1,
		})

		New("TextLabel", hItem, {
			Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 1, -26), BackgroundTransparency = 1,
			Text = h.V, TextColor3 = WHITE, TextSize = 14, Weight = "Bold",
			ZIndex = hItem.ZIndex + 1,
		})
	end

	-- 7-Day Forecast Card
	local SevenCard = CreateCard(WScroll, UDim2.new(1, -32, 0, 220), UDim2.new(0, 16, 0, 250), WHITE, 0.82)
	local days = {
		{ C = "Sunny", H = "29°", L = "19°" },
		{ C = "Clear", H = "28°", L = "18°" },
		{ C = "Partly Cloudy", H = "27°", L = "17°" },
		{ C = "Sunny", H = "29°", L = "19°" },
		{ C = "Breezy", H = "25°", L = "16°" },
	}

	for di, day in ipairs(days) do
		local dRow = New("Frame", SevenCard, {
			Size = UDim2.new(1, -24, 0, 36), Position = UDim2.new(0, 12, 0, 10 + (di - 1) * 40),
			BackgroundTransparency = 1, ZIndex = SevenCard.ZIndex + 1,
		})

		New("TextLabel", dRow, {
			Size = UDim2.new(0.3, 0, 1, 0), BackgroundTransparency = 1, Text = di == 1 and "Today" or os.date("%a", os.time() + (di - 1) * 86400),
			TextColor3 = WHITE, TextSize = 13, Weight = "Medium",
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = dRow.ZIndex + 1,
		})

		New("TextLabel", dRow, {
			Size = UDim2.new(0.35, 0, 1, 0), Position = UDim2.new(0.3, 0, 0, 0), BackgroundTransparency = 1,
			Text = day.C, TextColor3 = RGB(220, 235, 255), TextSize = 11, Weight = "Regular",
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = dRow.ZIndex + 1,
		})

		New("TextLabel", dRow, {
			Size = UDim2.new(0.35, 0, 1, 0), Position = UDim2.new(0.65, 0, 0, 0), BackgroundTransparency = 1,
			Text = day.L .. "  -  " .. day.H, TextColor3 = WHITE, TextSize = 12, Weight = "Bold",
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = dRow.ZIndex + 1,
		})
	end
end

-----------------------------------------------------------------------
-- MUSIC: the page behind the music alert. The songs play in the alert, so this only shows and steers them.
-----------------------------------------------------------------------
Views["Music"] = function()
	local art = New("Frame", ContentFrame, {
		Name = "SongArt", Size = UDim2.new(0, 236, 0, 236), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14),
		ClipsDescendants = true, ZIndex = 38,
	})
	local title = Label(ContentFrame, "", 20, WHITE, "Bold", UDim2.new(1, -100, 0, 28), UDim2.new(0, 28, 0, 270), "Left")
	local artist = Label(ContentFrame, "", 14, WHITE, "Regular", UDim2.new(1, -100, 0, 20), UDim2.new(0, 28, 0, 298), "Left")
	title.Name, artist.Name, artist.TextTransparency = "SongTitle", "SongArtist", 0.4
	local function Bar(name, parent, transparency)
		local bar = New("Frame", parent, {
			Name = name, Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = transparency, ZIndex = 38,
		})
		Round(bar)
		return bar
	end
	local track = Bar("SongBar", ContentFrame, 0.82)
	track.Size, track.Position = UDim2.new(1, -56, 0, 5), UDim2.new(0, 28, 0, 336)
	local fill = Bar("SongBarFill", track, 0.1)
	local gone = Label(ContentFrame, "", 11, WHITE, "Digits", UDim2.new(0, 60, 0, 16), UDim2.new(0, 28, 0, 346), "Left")
	local length = Label(ContentFrame, "", 11, WHITE, "Digits", UDim2.new(0, 60, 0, 16), UDim2.new(1, -88, 0, 346), "Right")
	gone.TextTransparency, length.TextTransparency = 0.4, 0.4

	local function Button(name, icon, size, x, action)
		local button = New("TextButton", ContentFrame, {
			Name = name, Size = UDim2.new(0, 60, 0, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0, 402),
			BackgroundColor3 = WHITE, BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 38,
		})
		Round(button)
		Pressable(button, button)
		OnClick(button, action)
		return button, New("ImageLabel", button, {
			Name = "Picture", Size = UDim2.new(0, size, 0, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
			BackgroundTransparency = 1, Image = Glyph(icon), ZIndex = 39,
		})
	end
	Button("SongPrevious", "prev", 28, -84, function() FluidCloud.Skip(-1) end)
	Button("SongNext", "next", 28, 84, function() FluidCloud.Skip(1) end)
	local play, playPicture = Button("SongPlay", "play", 28, 0, FluidCloud.TogglePlay)
	play.BackgroundTransparency = 0

	local rows = {}
	for index, song in ipairs(FluidCloud.Tracks) do
		local row = TextBtn(ContentFrame, "Song" .. index, "", UDim2.new(1, -40, 0, 56), UDim2.new(0, 20, 0, 462 + (index - 1) * 62), WHITE)
		row:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 16)
		local cover = New("Frame", row, {
			Name = "Cover", Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0, 8, 0.5, -20), ClipsDescendants = true, ZIndex = row.ZIndex + 1,
		})
		BuildArtwork(index, cover, 10)
		Label(row, song.Title, 14, WHITE, "SemiBold", UDim2.new(1, -120, 0, 20), UDim2.new(0, 60, 0, 9), "Left")
		Label(row, song.Artist, 11, WHITE, "Regular", UDim2.new(1, -120, 0, 16), UDim2.new(0, 60, 0, 29), "Left").TextTransparency = 0.4
		OnClick(row, function()
			if index ~= FluidCloud.TrackIndex then
				FluidCloud.Skip(index - FluidCloud.TrackIndex)
			end
		end)
		rows[index] = row
	end
	EverySecond(function()
		local song = FluidCloud.Tracks[FluidCloud.TrackIndex]
		gone.Text = string.format("%02d:%02d", song.Elapsed // 60, song.Elapsed % 60)
		fill.Size = UDim2.new(math.clamp(song.Elapsed / song.Duration, 0.02, 1), 0, 1, 0)
	end)
	FluidCloud.OnChange(function(song, playing)
		SetAppTheme(true, song.Card)
		title.Text, artist.Text = song.Title, song.Artist
		length.Text = string.format("%02d:%02d", song.Duration // 60, song.Duration % 60)
		BuildArtwork(FluidCloud.TrackIndex, art, 52)
		playPicture.Image, playPicture.ImageColor3 = Glyph(playing and "pause" or "play"), song.Card
		for index, row in ipairs(rows) do
			row.BackgroundTransparency = index == FluidCloud.TrackIndex and 0.86 or 1
		end
	end)
end

-----------------------------------------------------------------------
-- 7. CALCULATOR: sizes, colours and words are those of the real app (Calculator 17.4.12). Distances are in dp.
-----------------------------------------------------------------------
do
	local History = {} -- the newest sum first: { Sum = "2+3", Answer = "5" }. It stays while the script runs.
	local saved = { Tokens = {}, Done = false, Scientific = false, Radians = false } -- what was on the screen, for the next time you open it
	local ERRORS = { Zero = "Cannot divide by 0", Syntax = "Expression error", Number = "Not a number" }
	local SIGNS = { ["+"] = true, ["−"] = true, ["×"] = true, ["÷"] = true, ["^"] = true }

	-- WORKING IT OUT. The sum is a list of tokens: "12.5", "+", "sin(", ")", "π" ...
	local function Text(number)
		if number == 0 then
			number = 0 -- not -0
		end
		return (string.gsub(string.upper(string.format("%.12g", number)), "^%-", "−"))
	end
	local function Grouped(text) -- 1234567.5 -> 1,234,567.5
		local whole, rest = string.match(text, "^(%d+)(.*)$")
		if not whole or string.find(text, "E", 1, true) then
			return text
		end
		whole = string.gsub(string.reverse(whole), "(%d%d%d)", "%1,")
		return (string.gsub(string.reverse(whole), "^,", "")) .. rest
	end
	local function Pretty(answer)
		local below = string.match(answer, "^−(.*)$")
		return below and "−" .. Grouped(below) or Grouped(answer)
	end
	local function Written(tokens)
		local parts = {}
		for index, token in ipairs(tokens) do
			parts[index] = Grouped(token)
		end
		return table.concat(parts)
	end
	-- Returns the answer, or nothing and what is wrong
	local function Solve(tokens, radians)
		local at = 1
		local turn = radians and 1 or math.pi / 180
		local function Inside(value, low, high)
			return value >= low and value <= high and value or error(ERRORS.Number, 0)
		end
		local FUNCTIONS = {
			["("] = function(value) return value end,
			["sin("] = function(value) return math.sin(value * turn) end,
			["cos("] = function(value) return math.cos(value * turn) end,
			["tan("] = function(value)
				return math.abs(math.cos(value * turn)) > 1e-14 and math.tan(value * turn) or error(ERRORS.Number, 0)
			end,
			["sin⁻¹("] = function(value) return math.asin(Inside(value, -1, 1)) / turn end,
			["cos⁻¹("] = function(value) return math.acos(Inside(value, -1, 1)) / turn end,
			["tan⁻¹("] = function(value) return math.atan(value) / turn end,
			["log("] = function(value) return math.log10(Inside(value, 1e-300, math.huge)) end,
			["ln("] = function(value) return math.log(Inside(value, 1e-300, math.huge)) end,
			["√("] = function(value) return math.sqrt(Inside(value, 0, math.huge)) end,
		}
		local Sum
		local function Piece() -- a number, π, e or something in brackets
			local token = tokens[at]
			at += 1
			if token == "π" then
				return math.pi
			elseif token == "e" then
				return math.exp(1)
			elseif FUNCTIONS[token] then
				local value = Sum()
				if tokens[at] == ")" then
					at += 1
				end
				value = FUNCTIONS[token](value)
				return math.abs(value) < 1e-14 and 0 or value
			end
			return token and tonumber(token) or error(ERRORS.Syntax, 0)
		end
		local Signed
		local function Power()
			local value = Piece()
			while tokens[at] == "!" or tokens[at] == "%" do
				if tokens[at] == "%" then
					value /= 100
				else
					if value ~= math.floor(value) or value < 0 or value > 170 then
						error(ERRORS.Number, 0)
					end
					local product = 1
					for factor = 2, value do
						product *= factor
					end
					value = product
				end
				at += 1
			end
			if tokens[at] == "^" then
				at += 1
				return value ^ Signed()
			end
			return value
		end
		function Signed()
			if tokens[at] == "−" then
				at += 1
				return -Signed()
			end
			return Power()
		end
		local function Product()
			local value = Signed()
			while tokens[at] and tokens[at] ~= "+" and tokens[at] ~= "−" and tokens[at] ~= ")" do
				if tokens[at] == "÷" then
					at += 1
					local by = Signed()
					value = by ~= 0 and value / by or error(ERRORS.Zero, 0)
				else
					if tokens[at] == "×" then -- 2π means 2 × π
						at += 1
					end
					value *= Signed()
				end
			end
			return value
		end
		function Sum()
			local value = Product()
			while tokens[at] == "+" or tokens[at] == "−" do
				local minus = tokens[at] == "−"
				at += 1
				value += (minus and -1 or 1) * Product()
			end
			return value
		end
		local ok, value = pcall(Sum)
		if ok and (value ~= value or math.abs(value) == math.huge) then
			ok, value = false, ERRORS.Number
		elseif ok and tokens[at] then
			ok, value = false, ERRORS.Syntax
		end
		if ok then
			return value
		end
		return nil, value
	end

	-- What each key puts into the sum: normally, and after "inv"
	local PUTS = {
		sin = { "sin(" }, cos = { "cos(" }, tan = { "tan(" }, log = { "log(" }, ln = { "ln(" }, ["√"] = { "√(" },
		["("] = { "(" }, ["π"] = { "π" }, e = { "e" },
	}
	local INVERSE = {
		sin = { "sin⁻¹(" }, cos = { "cos⁻¹(" }, tan = { "tan⁻¹(" }, log = { "10", "^", "(" }, ln = { "e", "^", "(" }, ["√"] = { "^", "2" },
	}
	local NAMES = { sin = "sin⁻¹", cos = "cos⁻¹", tan = "tan⁻¹", log = "10^", ln = "e^", ["√"] = "x²" } -- on the keys after "inv"

	-- Every key: its place in the basic keyboard (row, column) and in the scientific one
	local KEYS = {}
	for row, names in ipairs({ { "C", "percent", "DEL", "÷" }, { "7", "8", "9", "×" }, { "4", "5", "6", "−" }, { "1", "2", "3", "+" }, { "00", "0", ".", "=" } }) do
		for column, name in ipairs(names) do
			KEYS[#KEYS + 1] = { Name = name, Row = row, Column = column, Low = row + 2, Right = column + 1 }
		end
	end
	for row, names in ipairs({ { "sin", "cos", "tan", "rad", "deg" }, { "log", "ln", "(", ")", "inv" }, { "!" }, { "^" }, { "√" }, { "π" }, { "e" } }) do
		for column, name in ipairs(names) do
			KEYS[#KEYS + 1] = { Name = name, Low = row, Right = column }
		end
	end
	local PICTURES = {
		C = "clear", percent = "percent", DEL = "delete", ["÷"] = "divide", ["×"] = "times", ["−"] = "minus", ["+"] = "plus", ["="] = "equals",
	}

	Views["Calculator"] = function()
		local INK, SOFT_INK, ORANGE, PAPER = RGB(24, 24, 24), RGB(112, 112, 112), RGB(255, 132, 0), RGB(232, 232, 232)
		local dp = SCREEN_W / 360
		SetAppTheme(false, PAPER)
		HeaderTitle.Text = "" -- the real one has no title either
		local tokens, done, inverse = saved.Tokens, saved.Done, false -- done: this is an answer, so the next number starts a new sum
		local Sheet = New("Frame", ContentFrame, { -- as big as the screen
			Name = "Calculator", Size = UDim2.new(1, 0, 0, SCREEN_H), Position = UDim2.new(0, 0, 0, -82), BackgroundTransparency = 1, ZIndex = 37,
		})

		-- THE SUM AND THE ANSWER. They stand on the keyboard.
		local Screen = New("Frame", Sheet, {
			Name = "CalcScreen", Size = UDim2.new(1, -48 * dp, 0, 216 * dp), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1,
			ClipsDescendants = true, ZIndex = 37,
		})
		local function Line(name, size, color, height, bottom)
			local line = Label(Screen, "", size, color, "Medium", UDim2.new(1, 0, 0, height * dp), UDim2.new(0, 0, 1, -bottom * dp), "Right")
			line.Name, line.AnchorPoint = name, Vector2.new(0, 1)
			return line
		end
		local Above = Line("CalcAbove", 18, SOFT_INK, 72, 124)
		Above.TextYAlignment = Enum.TextYAlignment.Bottom
		local Formula = Line("CalcFormula", 70, INK, 78, 44)
		local Hint = Line("CalcHint", 70, INK, 78, 44)
		Hint.Text = "0"
		local Result = Line("CalcResult", 30, SOFT_INK, 36, 6)
		-- = moves the answer up into the place of the sum
		local Rise = Spring.new(0, Motion.Calculator, function(p)
			Formula.Position = UDim2.new(0, 0, 1 - (44 - 40 * p) / 216, 0)
			Above.Position = UDim2.new(0, 0, 1 - (124 - 40 * p) / 216, 0)
		end)

		local function Show(problem)
			local text = Written(tokens)
			-- 64 dp letters, 4 smaller each time until the sum fits, at least 28
			local wide = 0
			for _, code in utf8.codes(text) do
				wide += (code == 44 or code == 46) and 0.3 or code == 37 and 0.95 or 0.65 -- a comma or a dot, %, anything else
			end
			local size = 64
			while size > 28 and wide * size > 312 do
				size -= 4
			end
			Formula.Text, Formula.TextSize = text, size * 1.1
			Hint.Visible = text == ""
			local answer
			if not problem and not done and #tokens > 1 and not SIGNS[tokens[#tokens]] then
				answer = Solve(tokens, saved.Radians)
			end
			Result.Text = problem or answer and "=" .. Pretty(Text(answer)) or ""
			local last = {}
			for index = math.min(#History, 3), 1, -1 do
				last[#last + 1] = History[index].Sum .. "=" .. History[index].Answer
			end
			Above.Text = table.concat(last, "\n")
			saved.Tokens, saved.Done = tokens, done
		end
		local function Take(text) -- an answer becomes the sum
			tokens = { text }
			local rest = string.match(text, "^−(.*)$")
			if rest then
				tokens = { "−", rest }
			end
		end
		local function Ends() -- does the sum end in something you can go on with?
			local last = tokens[#tokens]
			return last and not SIGNS[last] and string.sub(last, -1) ~= "("
		end
		local function IsNumber(token)
			return token ~= nil and string.find(token, "^[%d.]") ~= nil
		end

		local Keys = {}
		local ShowKeys -- set further down
		local function PressKey(key)
			local last = tokens[#tokens]
			local problem
			if key == "C" then
				tokens, done = {}, false
			elseif key == "DEL" then
				if done or not IsNumber(last) or #last == 1 or string.find(last, "E", 1, true) then
					tokens[#tokens] = nil
				else
					tokens[#tokens] = string.sub(last, 1, -2)
				end
				done = false
			elseif tonumber(key) or key == "." then
				if done then
					tokens, last, done = {}, nil, false
				end
				if not IsNumber(last) then
					tokens[#tokens + 1] = key == "." and "0." or key == "00" and "0" or key
				elseif (key ~= "." or not string.find(last, ".", 1, true)) and #last + #key <= 16 then
					tokens[#tokens] = last == "0" and key ~= "." and (key == "00" and "0" or key) or last .. key
				end
			elseif SIGNS[key] then
				if key == "−" and (last == "×" or last == "÷" or last == "^" or last and string.sub(last, -1) == "(") then
					tokens[#tokens + 1] = key
				else
					while SIGNS[tokens[#tokens]] do
						tokens[#tokens] = nil
					end
					if Ends() or key == "−" then
						tokens[#tokens + 1] = key
					end
				end
				done = false
			elseif key == "percent" or key == "!" then
				if Ends() then
					tokens[#tokens + 1] = key == "!" and "!" or "%"
					done = false
				end
			elseif key == ")" then
				local open = 0
				for _, token in ipairs(tokens) do
					open += string.sub(token, -1) == "(" and 1 or token == ")" and -1 or 0
				end
				if open > 0 and Ends() then
					tokens[#tokens + 1] = ")"
				end
			elseif key == "rad" or key == "deg" then
				saved.Radians = key == "rad"
				ShowKeys()
			elseif key == "inv" then
				inverse = not inverse
				ShowKeys()
			elseif key == "=" then
				if #tokens > 1 and not done then
					local answer, wrong = Solve(tokens, saved.Radians)
					if answer then
						local text = Text(answer)
						table.insert(History, 1, { Sum = Written(tokens), Answer = Pretty(text), Value = text })
						History[51] = nil
						Take(text)
						done = true
						Rise:SnapTo(1)
						Rise:SetTarget(0)
					else
						problem = wrong
					end
				end
			else
				local puts = inverse and INVERSE[key] or PUTS[key]
				if puts[1] ~= "^" then
					if done then
						tokens = {}
					end
				elseif not Ends() then
					puts = {}
				end
				for _, token in ipairs(puts) do
					tokens[#tokens + 1] = token
				end
				done = false
			end
			Show(problem)
		end

		-- THE KEYS. The part you can tap reaches to the next key, so a tap in between counts too.
		for _, key in ipairs(KEYS) do
			local name = key.Name
			local button = New("TextButton", Sheet, {
				Name = "Key_" .. name, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 38,
			})
			local cap = New("Frame", button, {
				Name = "Cap", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), ZIndex = 39,
				BackgroundColor3 = name == "=" and ORANGE or (key.Row == 1 or key.Column == 4 or not key.Row) and RGB(235, 235, 235) or RGB(247, 247, 247),
			})
			Round(cap)
			if PICTURES[name] then
				key.Picture = New("ImageLabel", cap, {
					Name = "Picture", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, ZIndex = 40,
					Image = Asset("CC/calc_" .. PICTURES[name] .. ".png"), ImageColor3 = name == "=" and WHITE or INK,
				})
				if key.Picture.Image == "" then -- an executor that cannot save pictures
					Label(cap, name == "percent" and "%" or name, 22, name == "=" and WHITE or INK, "Medium", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0))
				end
			else
				key.Text = Label(cap, name, key.Row and 25 or 19, key.Row and INK or SOFT_INK, "Medium", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0))
			end
			Pressable(button, cap)
			OnClick(button, function() PressKey(name) end)
			Keys[name] = { Button = button, Cap = cap, Text = key.Text, Picture = key.Picture, Place = key }
		end
		function ShowKeys()
			for name, text in pairs(NAMES) do
				Keys[name].Text.Text = inverse and text or name
			end
			Keys.inv.Text.TextColor3 = inverse and ORANGE or SOFT_INK
			Keys.rad.Text.TextColor3 = saved.Radians and ORANGE or SOFT_INK
			Keys.deg.Text.TextColor3 = saved.Radians and SOFT_INK or ORANGE
		end
		-- 0 = basic, 1 = scientific. The keys glide from one keyboard to the other.
		local ModeSpring = Spring.new(saved.Scientific and 1 or 0, Motion.Calculator, function(p)
			for _, key in pairs(Keys) do
				local place = key.Place
				local x, y = 20 + 29 + (place.Right - 1) * 65.5, 300 + 29 + (place.Low - 1) * 65.5
				local size, pitch = 58, 65.5
				if place.Row then
					x = Lerp(21 + 36 + (place.Column - 1) * 82, x, p)
					y = Lerp(328.8 + 36 + (place.Row - 1) * 82, y, p)
					size, pitch = Lerp(72, 58, p), Lerp(82, 65.5, p)
				else
					local seen = math.clamp(p * 1.6 - 0.6, 0, 1)
					key.Button.Visible = seen > 0
					key.Cap.BackgroundTransparency, key.Text.TextTransparency = 1 - seen, 1 - seen
					size = Lerp(36, 58, p)
				end
				key.Button.Position = UDim2.new(x / 360, 0, y * dp / SCREEN_H, 0)
				key.Button.Size = UDim2.new(pitch / 360, 0, pitch * dp / SCREEN_H, 0)
				key.Cap.Size = UDim2.new(size / pitch, 0, size / pitch, 0)
				if key.Picture then
					key.Picture.Size = UDim2.new(22 / 72, 0, 22 / 72, 0)
				end
			end
			Screen.Position = UDim2.new(0.5, 0, Lerp(317, 290, p) * dp / SCREEN_H, 0)
		end)

		-- TOP RIGHT: history, and the choice of keyboard
		local function TopButton(name, picture, right, action)
			local button = New("TextButton", HeaderBar, {
				Name = name, Size = UDim2.new(0, 40, 0, 40), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -right, 0.5, 0),
				BackgroundTransparency = 1, Text = "", ZIndex = 39,
			})
			New("ImageLabel", button, {
				Name = "Picture", Size = UDim2.new(0, 22, 0, 22), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
				BackgroundTransparency = 1, Image = Asset("CC/calc_" .. picture .. ".png"), ImageColor3 = INK, ZIndex = 40,
			})
			Pressable(button, button)
			OnClick(button, action)
			Keep(function() button:Destroy() end)
		end
		local function Popup(name, size, place, anchor, parent) -- grows out of its corner
			local box = New("CanvasGroup", parent, {
				Name = name, Size = size, Position = place, AnchorPoint = anchor, BackgroundColor3 = WHITE, GroupTransparency = 1, Visible = false, ZIndex = 60,
			})
			Round(box, 18)
			local scale = New("UIScale", box, { Scale = 0.6 })
			local spring = Spring.new(0, Motion.Calculator, function(p)
				box.Visible = p > 0.01
				box.GroupTransparency = 1 - math.clamp(p, 0, 1)
				scale.Scale = Lerp(0.6, 1, p)
			end)
			return box, spring
		end
		local Menu, MenuSpring = Popup("CalcMenu", UDim2.new(0, 150, 0, 96), UDim2.new(1, -16, 0, 86), Vector2.new(1, 0), Sheet)
		local Outside = New("TextButton", Sheet, { -- a tap beside the menu shuts it
			Name = "CalcMenuOutside", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", Visible = false, ZIndex = 59,
		})
		local function ShowMenu(open)
			Outside.Visible = open
			MenuSpring:SetTarget(open and 1 or 0)
			for _, mode in ipairs({ "Basic", "Scientific" }) do
				Menu["Mode_" .. mode].TextColor3 = (mode == "Scientific") == saved.Scientific and ORANGE or INK
			end
		end
		for index, mode in ipairs({ "Basic", "Scientific" }) do
			local row = TextBtn(Menu, "Mode_" .. mode, mode, UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, 4 + (index - 1) * 44), WHITE, INK)
			row.TextSize = 15
			OnClick(row, function()
				saved.Scientific = mode == "Scientific"
				ModeSpring:SetTarget(saved.Scientific and 1 or 0)
				ShowMenu(false)
			end)
		end
		OnClick(Outside, function() ShowMenu(false) end)

		-- HISTORY: a page that comes up from below
		local Page = New("Frame", ContentFrame, {
			Name = "CalcHistory", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = PAPER, Visible = false, Active = true, ZIndex = 70,
		})
		local PageSpring = Spring.new(0, Motion.Calculator, function(p)
			Page.Visible = p > 0.002
			Page.Position = UDim2.new(0, 0, 1 - p, 0)
		end)
		Label(Page, "History", 24, INK, "Bold", UDim2.new(0, 160, 0, 32), UDim2.new(0, 22, 0, 10), "Left")
		local None = Label(Page, "No history", 15, SOFT_INK, "Medium", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0.42, 0))
		None.Name = "NoHistory"
		local ClearAll = TextBtn(Page, "ClearHistory", "Clear", UDim2.new(0, 66, 0, 32), UDim2.new(1, -86, 0, 10), RGB(247, 247, 247), ORANGE)
		local List = New("ScrollingFrame", Page, {
			Name = "Sums", Size = UDim2.new(1, -32, 1, -60), Position = UDim2.new(0, 16, 0, 54), BackgroundTransparency = 1, ScrollBarThickness = 0, ZIndex = 71,
		})
		local Sure, SureSpring = Popup("ClearSure", UDim2.new(0, 290, 0, 164), UDim2.new(0.5, 0, 1, -24), Vector2.new(0.5, 1), Page)
		Sure.ZIndex = 74
		Label(Sure, "Delete all history?", 17, INK, "Bold", UDim2.new(1, -40, 0, 24), UDim2.new(0, 20, 0, 18))
		local Info = Label(Sure, "All history will be permanently deleted from this device. This action cannot be undone.", 13, SOFT_INK, "Regular",
			UDim2.new(1, -40, 0, 50), UDim2.new(0, 20, 0, 46))
		Info.TextWrapped = true
		local open = false
		local function ShowHistory(want)
			open = want
			PageSpring:SetTarget(want and 1 or 0)
			SureSpring:SetTarget(0)
			if not want then
				return
			end
			List:ClearAllChildren()
			for index, item in ipairs(History) do
				local row = New("TextButton", List, {
					Name = "Sum_" .. index, Size = UDim2.new(1, 0, 0, 66), Position = UDim2.new(0, 0, 0, (index - 1) * 74), BackgroundColor3 = RGB(247, 247, 247),
					Text = item.Sum .. "\n=" .. item.Answer, TextColor3 = INK, TextSize = 17, Weight = "Medium", AutoButtonColor = false, ZIndex = 72,
					TextXAlignment = Enum.TextXAlignment.Right,
				})
				Round(row, 16)
				New("UIPadding", row, { PaddingRight = UDim.new(0, 16), PaddingLeft = UDim.new(0, 16) })
				row.MouseButton1Click:Connect(function() -- goes away with the row
					Take(item.Value)
					done = true
					Show()
					ShowHistory(false)
				end)
			end
			List.CanvasSize = UDim2.new(0, 0, 0, #History * 74)
			List.CanvasPosition = Vector2.new(0, 0)
			None.Visible, ClearAll.Visible = #History == 0, #History > 0
		end
		OnClick(ClearAll, function() SureSpring:SetTarget(1) end)
		for index, choice in ipairs({ "Cancel", "Delete" }) do
			local button = TextBtn(Sure, index == 1 and "ClearNo" or "ClearYes", choice, UDim2.new(0, 118, 0, 40), UDim2.new(0, index == 1 and 20 or 152, 0, 108),
				RGB(240, 240, 240), index == 1 and INK or RGB(230, 60, 50))
			OnClick(button, function()
				if index == 2 then
					table.clear(History)
					Show()
					ShowHistory(true)
				end
				SureSpring:SetTarget(0)
			end)
		end
		TopButton("CalcHistoryButton", "history", 78, function() ShowHistory(not open) end)
		TopButton("CalcSwitch", "switch", 34, function()
			if not open then
				ShowMenu(not Outside.Visible)
			end
		end)
		AppBack = function()
			local was = open or Outside.Visible
			ShowHistory(false)
			ShowMenu(false)
			return was
		end
		ModeSpring:SnapTo(saved.Scientific and 1 or 0)
		Rise:SnapTo(0)
		ShowKeys()
		Show()
	end
end

-----------------------------------------------------------------------
-- 8. CLOCK: clock, alarm, timer and stopwatch. All of them keep going while the app is closed.
-----------------------------------------------------------------------
local Stopwatch = { Before = 0, Started = nil, Laps = {} }
local Timer = { Length = 300, Left = 300, Ends = nil } -- Ends: os.clock() time when it rings
local clockTab = "Clock"
local TellAlert -- shows a busy timer or stopwatch as a live alert; call it after every change
do
	local function Seconds()
		if Timer.Ends or Timer.Left < Timer.Length then
			return math.ceil(math.max(Timer.Ends and Timer.Ends - os.clock() or Timer.Left, 0))
		end
		return math.floor(Stopwatch.Time())
	end
	function Timer.Text(seconds)
		if seconds >= 3600 then
			return string.format("%d:%02d:%02d", seconds // 3600, seconds // 60 % 60, seconds % 60)
		end
		return string.format("%02d:%02d", seconds // 60, seconds % 60)
	end
	local function Time()
		return Timer.Text(Seconds())
	end
	local function Open(tab)
		clockTab = tab
		FluidCloud.OpenApp("Clock")
	end
	function Timer.Toggle()
		if Timer.Ends then
			Timer.Left, Timer.Ends = math.max(Timer.Ends - os.clock(), 1), nil
		else
			Timer.Ends = os.clock() + Timer.Left
		end
		TellAlert()
	end
	function Timer.Stop()
		Timer.Ends, Timer.Left = nil, Timer.Length
		TellAlert()
	end
	function Stopwatch.Toggle()
		Stopwatch.Before = Stopwatch.Before + (Stopwatch.Started and os.clock() - Stopwatch.Started or 0)
		Stopwatch.Started = not Stopwatch.Started and os.clock() or nil
		TellAlert()
	end
	function Stopwatch.Stop()
		Stopwatch.Before, Stopwatch.Started = 0, nil
		table.clear(Stopwatch.Laps)
		TellAlert()
	end
	function Stopwatch.Time()
		return Stopwatch.Before + (Stopwatch.Started and os.clock() - Stopwatch.Started or 0)
	end
	function Stopwatch.Lap()
		if Stopwatch.Started and #Stopwatch.Laps < 99 then
			table.insert(Stopwatch.Laps, Stopwatch.Time())
		end
	end
	function TellAlert()
		local alert
		if Timer.Ends or Timer.Left < Timer.Length then
			alert = {
				Note = Timer.Ends and "Timer running…" or "Timer paused", Time = Time, Running = Timer.Ends ~= nil, Toggle = Timer.Toggle, Left = Timer.Stop,
				Open = function() Open("Timer") end,
			}
		elseif Stopwatch.Started or Stopwatch.Before > 0 then
			alert = {
				Note = Stopwatch.Started and "Stopwatch" or "Paused", Time = Time, Running = Stopwatch.Started ~= nil, Toggle = Stopwatch.Toggle,
				Lap = Stopwatch.Started ~= nil, Left = Stopwatch.Started and Stopwatch.Lap or Stopwatch.Stop,
				Turn = function() return Stopwatch.Time() % 1 * 360 end,
				Open = function() Open("Stopwatch") end,
			}
		end
		FluidCloud.SetClockAlert(alert)
	end
end

-- The message that comes down from the top when an alarm or timer rings
local Ring
do
	local Panel = New("TextButton", Display, {
		Name = "RingPanel", Size = UDim2.new(1, -24, 0, 84), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = RGB(24, 24, 30),
		ZIndex = 47, Visible = false, Text = "", AutoButtonColor = false,
	})
	Round(Panel, 26)
	Stroke(Panel, WHITE, 1, 0.85)
	local title = Label(Panel, "", 17, WHITE, "Bold", UDim2.new(1, -130, 0, 24), UDim2.new(0, 20, 0, 20), "Left")
	local note = Label(Panel, "", 12, RGB(170, 170, 182), "Regular", UDim2.new(1, -130, 0, 18), UDim2.new(0, 20, 0, 44), "Left")
	local StopButton = TextBtn(Panel, "RingStop", "Stop", UDim2.new(0, 84, 0, 44), UDim2.new(1, -100, 0.5, -22), ORANGE)
	local spring = Spring.new(0, Motion.MusicCard, function(p)
		Panel.Visible = p > 0.004
		Panel.Position = UDim2.new(0.5, 0, 0, Lerp(-100, 46, p))
	end)
	local left = 0 -- seconds it still rings
	OnClick(StopButton, function()
		left = 0
		spring:SetTarget(0)
	end)
	function Ring(name, text)
		title.Text, note.Text = name, text
		left = 60
		if not State:Get("Power.ScreenAwake") then
			Chassis2D.SetScreenAwake(true)
		end
		spring:SetTarget(1)
	end
	EverySecond(function()
		if left > 0 then
			left = left - 1
			if State:Get("Audio.SoundMode") == 2 then
				Buzz()
			end
			Beep(left % 2 == 0 and 1 or 1.3)
			if left == 0 then
				spring:SetTarget(0)
			end
		end
	end)
end

local function Clock24(hour, minute)
	return string.format("%02d:%02d", hour, minute)
end

-- The hour, the minute and how far the day is from yours, for a city. Rule: when it has summer time.
local Cities = {
	List = {
		{ "Bangkok", 420 }, { "Beijing", 480 }, { "Berlin", 60, "Europe" }, { "Brisbane", 600 }, { "Chicago", -360, "America" },
		{ "Denver", -420, "America" }, { "Dubai", 240 }, { "Hong Kong", 480 }, { "Honolulu", -600 }, { "Istanbul", 180 },
		{ "London", 0, "Europe" }, { "Los Angeles", -480, "America" }, { "Madrid", 60, "Europe" }, { "Moscow", 180 },
		{ "New Delhi", 330 }, { "New York", -300, "America" }, { "Paris", 60, "Europe" }, { "Sao Paulo", -180 }, { "Seoul", 540 },
		{ "Singapore", 480 }, { "Tokyo", 540 },
	},
}
function Cities.Offset(city, now) -- minutes from UTC
	local rule = city[3]
	if not rule then
		return city[2]
	end
	local year = os.date("!*t", now).year
	local function Sunday(month, which) -- the start of a Sunday of that month in UTC; 0 = its last one
		local first = os.time({ year = year, month = which == 0 and month + 1 or month, day = 1, hour = 0, min = 0, sec = 0 })
		local ahead = (8 - os.date("!*t", first).wday) % 7
		return first + (ahead + (which == 0 and -7 or 7 * (which - 1))) * 86400
	end
	local from, to
	if rule == "Europe" then
		from, to = Sunday(3, 0) + 3600, Sunday(10, 0) + 3600
	else
		from, to = Sunday(3, 2) + 7200 - city[2] * 60, Sunday(11, 1) + 3600 - city[2] * 60
	end
	return city[2] + (now >= from and now < to and 60 or 0)
end
function Cities.Show(name) -- its time, and the line under its name
	for _, city in ipairs(Cities.List) do
		if city[1] == name then
			local now, here = os.time(), os.date("*t")
			local mine = here.hour * 60 + here.min
			local yours = os.time({ year = here.year, month = here.month, day = here.day, hour = here.hour, min = here.min, sec = here.sec }) - now
			local ahead = Cities.Offset(city, now) - math.floor(yours / 900 + 0.5) * 15
			local there = mine + ahead
			local day = there < 0 and "Yesterday" or there >= 1440 and "Tomorrow" or "Today"
			local hours, minutes = math.abs(ahead) // 60, math.abs(ahead) % 60
			local far = (hours > 0 and hours .. (hours == 1 and " hour" or " hours") or "") .. (minutes > 0 and " " .. minutes .. " min" or "")
			return Clock24(there % 1440 // 60, there % 60), day .. (ahead == 0 and ", same time" or ", " .. far .. (ahead > 0 and " ahead" or " behind"))
		end
	end
	return "", ""
end

local Alarms = { Repeats = { "Ring once", "Daily", "Mon to Fri" } }
-- Minutes until it rings. weekday: 1 = Sunday
function Alarms.Wait(alarm, now)
	local wait = (alarm.Hour * 60 + alarm.Minute - now.hour * 60 - now.min - 1) % 1440 + 1
	if alarm.Repeat == 3 then
		local day = now.wday + (now.hour * 60 + now.min + wait >= 1440 and 1 or 0)
		while (day - 1) % 7 == 0 or (day - 1) % 7 == 6 do
			day, wait = day + 1, wait + 1440
		end
	end
	return wait
end
function Alarms.Next()
	local best
	for _, alarm in ipairs(State:Get("Clock.Alarms")) do
		if alarm.On then
			best = math.min(best or math.huge, Alarms.Wait(alarm, os.date("*t")))
		end
	end
	if not best then
		return "All alarms turned off"
	end
	local text = "Next alarm in"
	for _, unit in ipairs({ { "day", 1440, 99 }, { "hour", 60, 24 }, { "minute", 1, 60 } }) do
		local count = best // unit[2] % unit[3]
		if count > 0 then
			text = text .. " " .. count .. " " .. unit[1] .. (count == 1 and "" or "s")
		end
	end
	return text
end
function Alarms.Change(change) -- change(list) works on a copy; then the copy counts
	local list = {}
	for index, alarm in ipairs(State:Get("Clock.Alarms")) do
		list[index] = table.clone(alarm)
	end
	change(list)
	table.sort(list, function(a, b) return a.Hour * 60 + a.Minute < b.Hour * 60 + b.Minute end)
	State:Set("Clock.Alarms", list)
end

local lastAlarm
EverySecond(function()
	if not State:Get("Power.IsPoweredOn") or State:Get("Power.IsBooting") then
		return
	end
	if Timer.Ends and os.clock() >= Timer.Ends then
		Timer.Stop()
		Ring("Time's up", "Timer")
	end
	local now = os.date("*t")
	local minute = now.yday .. ":" .. now.hour .. ":" .. now.min
	if lastAlarm == minute then
		return
	end
	for index, alarm in ipairs(State:Get("Clock.Alarms")) do
		local today = alarm.Repeat ~= 3 or now.wday > 1 and now.wday < 7
		if alarm.On and today and now.hour == alarm.Hour and now.min == alarm.Minute then
			lastAlarm = minute
			if alarm.Repeat == 1 then
				Alarms.Change(function(list) list[index].On = false end)
			end
			Ring("Alarm", Clock24(now.hour, now.min))
			return
		end
	end
end)

-- The whole app is drawn in dp like the original, 360 wide. Sizes and colours are from its files.
Views["Clock"] = function()
	local BACK, TEXT, SECOND, PALE = RGB(240, 241, 242), RGB(24, 24, 25), RGB(110, 111, 112), RGB(226, 227, 229)
	local BLUE, RED = RGB(0, 128, 255), RGB(235, 59, 47)
	local DP = SCREEN_W / 360
	local TALL = SCREEN_H / DP
	SetAppTheme(false, BACK)
	HeaderBar.Visible = false
	Keep(function()
		HeaderBar.Visible = true
	end)
	local App = New("Frame", Stage, {
		Name = "ClockApp", Size = UDim2.new(0, 360, 0, TALL), BackgroundTransparency = 1, ZIndex = 36,
	})
	Keep(App)
	New("UIScale", App, { Scale = DP })

	local function Box(parent, name, x, y, w, h, color, radius)
		local box = New("Frame", parent, {
			Name = name, Size = UDim2.new(0, w, 0, h), Position = UDim2.new(0, x, 0, y), BackgroundColor3 = color or WHITE,
			BackgroundTransparency = color and 0 or 1, ZIndex = parent.ZIndex + 1,
		})
		if radius then
			Round(box, radius)
		end
		return box
	end
	local function Text(parent, name, x, y, w, h, text, size, color, weight, side)
		local label = Label(parent, text, size, color, weight, UDim2.new(0, w, 0, h), UDim2.new(0, x, 0, y), side)
		label.Name = name
		return label
	end
	-- A round button with a picture. x, y: its middle
	local function RoundButton(parent, name, x, y, size, picture, back, color)
		local button = TextBtn(parent, name, "", UDim2.new(0, size, 0, size), UDim2.new(0, x, 0, y), back)
		button.AnchorPoint = Vector2.new(0.5, 0.5)
		button.ZIndex = 44
		local icon = New("ImageLabel", button, {
			Name = "Picture", Size = UDim2.new(0, size > 50 and 32 or 24, 0, size > 50 and 32 or 24), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Image = picture and Glyph(picture) or "", ImageColor3 = color or WHITE, ZIndex = 45,
		})
		if not picture then -- a plus
			for turn = 0, 1 do
				Round(New("Frame", button, {
					Name = "Plus", Size = UDim2.new(0, 20, 0, 2.4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0),
					Rotation = turn * 90, BackgroundColor3 = color or WHITE, ZIndex = 45,
				}))
			end
		end
		Pressable(button, button)
		return button, icon
	end
	local MAIN_Y, SIDE = TALL - 136, 100 -- the round main button, and how far beside it the small ones are

	-- TABS: a bar that floats above the bottom edge
	local pages, tabs, show = {}, {}, {}
	local NAMES = { "Alarm", "Clock", "Stopwatch", "Timer" }
	local TITLES = { Clock = "World clock" }
	local PICTURES = { Alarm = "ck_tab_alarm", Clock = "ck_tab_world_time", Stopwatch = "ck_tab_stopwatch", Timer = "ck_tab_timer" }
	local Bar = Box(App, "ClockTabs", 24, TALL - 84, 312, 56, RGB(250, 250, 251), 28)
	Bar.ZIndex = 46
	Stroke(Bar, RGB(0, 0, 0), 1, 0.94)
	local Marker = Box(Bar, "Marker", 4, 4, 70, 48, RGB(0, 0, 0), 24)
	Marker.BackgroundTransparency, Marker.ZIndex = 0.92, 47
	local MarkerSpring = Spring.new(0, Motion.Pages, function(at)
		Marker.Position = UDim2.new((4 + at * 78) / 312, 0, 0, 4)
	end)
	local PageSpring = Spring.new(1, Motion.ClockPage, function(p)
		local page = pages[clockTab]
		if page then
			page.GroupTransparency = 1 - math.clamp(p, 0, 1)
			page.Position = UDim2.new((1 - p) * (show.From or 0) / 360, 0, 0, 0)
		end
	end)
	local editing = false
	local EditButton
	local function SetEditing(on)
		editing = on
		EditButton.Text = on and "Done" or "Edit"
		show.Alarms()
		show.Cities()
	end
	local function ShowTab(name, quick)
		local before, after = table.find(NAMES, clockTab), table.find(NAMES, name)
		show.From = after > before and 15 or -15
		if name ~= clockTab and not quick then
			PageSpring:SnapTo(0)
		end
		clockTab = name
		for key, page in pairs(pages) do
			page.Visible = key == name
			tabs[key].Title.TextTransparency = key == name and 0 or 0.45
			tabs[key].Picture.ImageTransparency = key == name and 0 or 0.45
		end
		EditButton.Visible = name == "Alarm" or name == "Clock"
		if editing then
			SetEditing(false)
		end
		MarkerSpring:SetTarget(after - 1)
		PageSpring:SetTarget(1)
	end
	EditButton = TextBtn(App, "ClockEdit", "Edit", UDim2.new(0, 64, 0, 32), UDim2.new(0, 280, 0, 49), PALE, TEXT)
	EditButton.ZIndex, EditButton.TextSize, EditButton.BackgroundTransparency = 44, 14, 1
	OnClick(EditButton, function() SetEditing(not editing) end)
	for index, name in ipairs(NAMES) do
		pages[name] = New("CanvasGroup", App, {
			Name = "Page" .. name, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 37, Visible = false,
		})
		local tab = TextBtn(Bar, "Tab" .. name, "", UDim2.new(0, 70, 0, 48), UDim2.new(0, 4 + (index - 1) * 78, 0, 4), WHITE, TEXT)
		tab.BackgroundTransparency, tab.ZIndex = 1, 48
		Text(tab, "Title", -4, 30, 78, 14, TITLES[name] or name, 10, TEXT, "Medium")
		New("ImageLabel", tab, {
			Name = "Picture", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0.5, -12, 0, 4), BackgroundTransparency = 1,
			Image = Glyph(PICTURES[name]), ImageColor3 = TEXT, ZIndex = 49,
		})
		tabs[name] = tab
		OnClick(tab, function() ShowTab(name) end)
	end

	-- A DIAL, 276 wide like the original. ticks: how long the marks are. Returns its frame and the marks.
	local function Dial(parent, name, y, long, short)
		local dial = Box(parent, name, 42, y, 276, 276, WHITE, 138)
		Stroke(dial, RGB(214, 218, 225), 1, 0.2)
		local marks = {}
		for index = 0, 59 do
			local size, angle = index % 5 == 0 and long or short, math.rad(index * 6)
			local far = (119 - size / 2) / 276
			local mark = New("Frame", dial, {
				Name = "Tick", Size = UDim2.new(0, 2, 0, size), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = index * 6, BackgroundColor3 = RGB(0, 0, 0),
				Position = UDim2.new(0.5 + math.sin(angle) * far, 0, 0.5 - math.cos(angle) * far, 0), BackgroundTransparency = 0.84, BorderSizePixel = 0,
				ZIndex = dial.ZIndex + 1,
			})
			marks[index] = mark
		end
		return dial, marks
	end
	-- A bar that turns around the middle of a dial, from -tail to its tip
	local function Hand(dial, name, tail, tip, thick, color, z, x, y)
		local arm = New("Frame", dial, {
			Name = name, Size = UDim2.new(0, thick, 0, tip * 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x or 0, 0.5, y or 0),
			BackgroundTransparency = 1, ZIndex = dial.ZIndex + z,
		})
		local bar = New("Frame", arm, { Name = "Bar", Size = UDim2.new(1, 0, 0, tip + tail), BackgroundColor3 = color, ZIndex = dial.ZIndex + z })
		Round(bar)
		return arm
	end
	local function Dot(dial, size, color, z, x, y)
		Round(New("Frame", dial, {
			Name = "Middle", Size = UDim2.new(0, size, 0, size), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x or 0, 0.5, y or 0),
			BackgroundColor3 = color, ZIndex = dial.ZIndex + z,
		}))
	end
	-- The marks behind the second hand are darker and fade out
	local function Trail(marks, second)
		for index = 0, 59 do
			local behind = (second - index) % 60
			marks[index].BackgroundTransparency = Lerp(0, 0.84, math.clamp(behind / 9, 0, 1))
		end
	end

	-- NUMBER WHEELS: go around endlessly, roll on after a push, can be caught, and always stop on a number
	local function Wheel(parent, name, x, y, w, row, count, textSize, onChange)
		local wheel = New("TextButton", parent, {
			Name = name, Size = UDim2.new(0, w, 0, row * 3), Position = UDim2.new(0, x, 0, y), BackgroundTransparency = 1, Text = "",
			AutoButtonColor = false, ClipsDescendants = true, ZIndex = parent.ZIndex + 1,
		})
		local rows = {}
		for index = 0, 4 do
			rows[index] = Label(wheel, "", textSize, TEXT, "Bold", UDim2.new(1, 0, 0, row), UDim2.new(0, 0, 0, 0))
			rows[index].Name, rows[index].AnchorPoint = "Row" .. index, Vector2.new(0, 0.5)
		end
		local number
		local spring = Spring.new(0, Motion.Wheel, function(at)
			local middle = math.floor(at + 0.5)
			for index = 0, 4 do
				local value = middle - 2 + (index - (middle - 2)) % 5 -- a label keeps its number while it moves
				local off = value - at
				local label, far = rows[index], math.clamp(math.abs(off), 0, 2)
				label.Position = UDim2.new(0, 0, 0.5 + off * (1 - 0.06 * far) / 3, 0)
				label.TextSize = textSize * (1 - 0.32 * math.min(far, 1))
				label.TextTransparency = math.clamp(far * 0.75, 0, 1)
				local text = string.format("%02d", value % count)
				if label.Text ~= text then
					label.Text = text
				end
			end
			if number ~= middle % count then
				number = middle % count
				onChange(number)
			end
		end)
		local from, perRow = 0, 1
		Drag(wheel, {
			Begin = function()
				from, perRow = spring:Catch(), math.max(wheel.AbsoluteSize.Y / 3 / PhoneScale, 1)
			end,
			Move = function(delta) spring:Hold(from - delta.Y / perRow) end,
			End = function(moved)
				local speed = math.clamp(spring:HandSpeed(moved), -60, 60)
				spring:SetTarget(math.floor(spring.Value + speed * Motion.WheelRoll + 0.5), speed)
			end,
		})
		return {
			Frame = wheel,
			Set = function(value)
				number = value
				spring:SnapTo(value)
				spring:SetTarget(value, 0)
			end,
		}
	end

	-- SHEETS that come up from the bottom. Pull them down to close.
	local open -- the sheet that is up
	local Shade = New("TextButton", App, {
		Name = "SheetShade", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(0, 0, 0), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = 50, Visible = false,
	})
	local function Sheet(name, height, title)
		local sheet = New("TextButton", App, {
			Name = name, Size = UDim2.new(1, 0, 0, height + 60), BackgroundColor3 = RGB(250, 250, 251), Text = "", AutoButtonColor = false, ZIndex = 51,
			Visible = false,
		})
		Round(sheet, 28)
		Box(sheet, "Grip", 162, 8, 36, 4, RGB(205, 206, 209), 2)
		Text(sheet, "SheetTitle", 80, 22, 200, 28, title, 17, TEXT, "Bold")
		local spring = Spring.new(0, Motion.ClockSheet, function(p)
			sheet.Visible = p > 0.002
			sheet.Position = UDim2.new(0, 0, (TALL - height * p) / TALL, 0)
			Shade.Visible = sheet.Visible
			Shade.BackgroundTransparency = 1 - 0.4 * math.clamp(p, 0, 1)
		end)
		local self = {}
		function self.SetOpen(on, speed)
			open = on and self or nil
			spring:SetTarget(on and 1 or 0, speed)
		end
		local from = 0
		Drag(sheet, {
			Begin = function() from = spring:Catch() end,
			Move = function(delta)
				local p = from - delta.Y / DP / height
				spring:Hold(p > 1 and 1 + (p - 1) * 0.15 or math.max(p, 0))
			end,
			End = function(moved)
				local speed = spring:HandSpeed(moved)
				self.SetOpen(spring.Value + speed * 0.15 > 0.6, speed)
			end,
		})
		return sheet, self
	end
	OnClick(Shade, function()
		if open then
			open.SetOpen(false)
		end
	end)
	AppBack = function()
		if open then
			open.SetOpen(false)
			return true
		elseif editing then
			SetEditing(false)
			return true
		end
		return false
	end

	local function List(page, name, y)
		local list = New("ScrollingFrame", page, {
			Name = name, Size = UDim2.new(1, 0, 1, -y), Position = UDim2.new(0, 0, 0, y), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 0, CanvasSize = UDim2.new(0, 0, 0, 0), ZIndex = page.ZIndex + 1,
		})
		return list
	end
	local function DeleteButton(row, onClick)
		local button = TextBtn(row, "Delete", "", UDim2.new(0, 26, 0, 26), UDim2.new(1, -16, 0.5, 0), RED)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.ZIndex = row.ZIndex + 3
		Box(button, "Minus", 7, 12, 12, 2, WHITE, 1)
		Pressable(button, button)
		OnClick(button, onClick)
	end

	-- ALARM
	local AlarmNext = Text(pages.Alarm, "AlarmNext", 24, 92, 312, 30, "", 20, TEXT, "Bold", "Left")
	local AlarmList = List(pages.Alarm, "AlarmList", 136)
	local NoAlarms = Text(pages.Alarm, "NoAlarms", 0, 340, 360, 24, "No alarms", 16, SECOND, "Regular")
	local AlarmSheet, AlarmPanel = Sheet("AlarmSheet", 430, "New alarm")
	local draft = { Hour = 7, Minute = 0, Repeat = 1 }
	local editIndex
	Box(AlarmSheet, "WheelBack", 16, 138, 328, 60, RGB(238, 239, 241), 16)
	local HourWheel = Wheel(AlarmSheet, "HourWheel", 60, 78, 110, 60, 24, 34, function(value) draft.Hour = value end)
	local MinuteWheel = Wheel(AlarmSheet, "MinuteWheel", 190, 78, 110, 60, 60, 34, function(value) draft.Minute = value end)
	Text(AlarmSheet, "Colon", 170, 138, 20, 56, ":", 30, TEXT, "Bold")
	local RepeatRow = TextBtn(AlarmSheet, "SheetRepeat", "", UDim2.new(0, 328, 0, 56), UDim2.new(0, 16, 0, 282), RGB(238, 239, 241), TEXT)
	RepeatRow.UICorner.CornerRadius = UDim.new(0, 16)
	Text(RepeatRow, "RepeatTitle", 16, 16, 120, 24, "Repeat", 16, TEXT, "Medium", "Left")
	local RepeatText = Text(RepeatRow, "RepeatText", 162, 16, 150, 24, "", 14, SECOND, "Regular", "Right")
	OnClick(RepeatRow, function()
		draft.Repeat = draft.Repeat % #Alarms.Repeats + 1
		RepeatText.Text = Alarms.Repeats[draft.Repeat]
	end)
	local Cancel = TextBtn(AlarmSheet, "SheetCancel", "Cancel", UDim2.new(0, 158, 0, 44), UDim2.new(0, 16, 0, 358), RGB(232, 233, 236), TEXT)
	local Save = TextBtn(AlarmSheet, "SheetSave", "Save", UDim2.new(0, 158, 0, 44), UDim2.new(0, 186, 0, 358), BLUE)
	Cancel.TextSize, Save.TextSize = 16, 16
	OnClick(Cancel, function() AlarmPanel.SetOpen(false) end)
	OnClick(Save, function()
		AlarmPanel.SetOpen(false)
		local now = os.date("*t")
		lastAlarm = now.yday .. ":" .. now.hour .. ":" .. now.min -- one for this very minute rings tomorrow
		Alarms.Change(function(list)
			list[editIndex or #list + 1] = { Hour = draft.Hour, Minute = draft.Minute, Repeat = draft.Repeat, On = true }
		end)
	end)
	local function EditAlarm(index)
		editIndex = index
		local now = os.date("*t")
		local alarm = index and State:Get("Clock.Alarms")[index] or { Hour = now.hour, Minute = now.min, Repeat = 1 }
		AlarmSheet.SheetTitle.Text = index and "Edit alarm" or "New alarm"
		HourWheel.Set(alarm.Hour)
		MinuteWheel.Set(alarm.Minute)
		draft = { Hour = alarm.Hour, Minute = alarm.Minute, Repeat = alarm.Repeat }
		RepeatText.Text = Alarms.Repeats[draft.Repeat]
		AlarmPanel.SetOpen(true)
	end
	OnClick((RoundButton(pages.Alarm, "AlarmAdd", 180, MAIN_Y, 56, nil, BLUE)), function() EditAlarm(nil) end)
	local alarmScope = {}
	Keep(function() Undo(alarmScope) end)
	function show.Alarms()
		AlarmList:ClearAllChildren()
		local list = State:Get("Clock.Alarms")
		NoAlarms.Visible = #list == 0
		AlarmNext.Visible = #list > 0
		AlarmNext.Text = Alarms.Next()
		for index, alarm in ipairs(list) do
			local row = New("TextButton", AlarmList, {
				Name = "Alarm" .. index, Size = UDim2.new(0, 328, 0, 86), Position = UDim2.new(0, 16, 0, (index - 1) * 98), BackgroundColor3 = WHITE, Text = "",
				AutoButtonColor = false, ZIndex = 39,
			})
			Round(row, 16)
			local color = alarm.On and TEXT or RGB(165, 166, 168)
			Text(row, "AlarmTime", 16, 12, 160, 38, Clock24(alarm.Hour, alarm.Minute), 30, color, "Bold", "Left")
			Text(row, "AlarmNote", 16, 52, 220, 20, "Alarm  |  " .. Alarms.Repeats[alarm.Repeat], 14, alarm.On and SECOND or color, "Regular", "Left")
			OnClick(row, function()
				if not editing then
					EditAlarm(index)
				end
			end)
			if editing then
				DeleteButton(row, function() Alarms.Change(function(all) table.remove(all, index) end) end)
			else
				CreateSwitch(row, alarm.On, function(on)
					Alarms.Change(function(all) all[index].On = on end)
				end)
			end
		end
		AlarmList.CanvasSize = UDim2.new(0, 0, 0, #list * 98 + 190)
	end

	-- WORLD CLOCK
	local WorldList = List(pages.Clock, "WorldList", 88)
	local World, worldMarks = Dial(WorldList, "WorldDial", 40, 10, 5)
	for hour = 1, 12 do
		local angle = math.rad(hour * 30)
		local number = Text(World, "Hour" .. hour, 138 + math.sin(angle) * 97 - 15, 138 - math.cos(angle) * 97 - 10, 30, 20, tostring(hour), 15, TEXT, "Medium")
		number.ZIndex = World.ZIndex + 1
	end
	local HourHand = Hand(World, "HourHand", 9, 58, 7, TEXT, 2)
	local MinuteHand = Hand(World, "MinuteHand", 9, 84, 5, TEXT, 3)
	local SecondHand = Hand(World, "SecondHand", 31, 112, 2, BLUE, 4)
	Dot(World, 12, BLUE, 5)
	Dot(World, 5, WHITE, 6)
	local TimeLabel = Text(WorldList, "WorldTime", 0, 334, 360, 26, "", 14, SECOND, "Medium")
	local cityRows = {}
	local CitySheet, CityPanel = Sheet("CitySheet", 560, "Add city")
	local CityPicks = List(CitySheet, "CityPicks", 64)
	CityPicks.Size = UDim2.new(1, 0, 0, 480)
	CityPicks.CanvasSize = UDim2.new(0, 0, 0, #Cities.List * 56 + 20)
	for index, city in ipairs(Cities.List) do
		local pick = TextBtn(CityPicks, "Pick_" .. city[1], city[1], UDim2.new(0, 312, 0, 56), UDim2.new(0, 24, 0, (index - 1) * 56), WHITE, TEXT)
		pick.BackgroundTransparency, pick.TextSize, pick.TextXAlignment = 1, 16, Enum.TextXAlignment.Left
		Text(pick, "Now", 212, 18, 100, 20, "", 14, SECOND, "Regular", "Right")
		OnClick(pick, function()
			CityPanel.SetOpen(false)
			local list = table.clone(State:Get("Clock.Cities"))
			if table.find(list, city[1]) then
				Toast("City already added")
			elseif #list >= 10 then
				Toast("The maximum is 10 cities")
			else
				table.insert(list, city[1])
				State:Set("Clock.Cities", list)
			end
		end)
	end
	OnClick((RoundButton(pages.Clock, "CityAdd", 180, MAIN_Y, 56, nil, BLUE)), function()
		for _, city in ipairs(Cities.List) do
			CityPicks["Pick_" .. city[1]].Now.Text = Cities.Show(city[1])
		end
		CityPanel.SetOpen(true)
	end)
	function show.Cities()
		for _, row in pairs(cityRows) do
			row:Destroy()
		end
		table.clear(cityRows)
		local list = State:Get("Clock.Cities")
		for index, name in ipairs(list) do
			local row = Box(WorldList, "City_" .. name, 16, 376 + (index - 1) * 84, 328, 72, WHITE, 16)
			cityRows[name] = row
			local time, note = Cities.Show(name)
			Text(row, "CityName", 16, 13, 180, 26, name, 20, TEXT, "SemiBold", "Left")
			Text(row, "CityNote", 16, 39, 200, 20, note, 14, SECOND, "Regular", "Left")
			Text(row, "CityTime", 212, 18, 100, 36, time, 28, TEXT, "Medium", "Right").Visible = not editing
			if editing then
				DeleteButton(row, function()
					local rest = table.clone(State:Get("Clock.Cities"))
					table.remove(rest, index)
					State:Set("Clock.Cities", rest)
				end)
			end
		end
		WorldList.CanvasSize = UDim2.new(0, 0, 0, 376 + #list * 84 + 190)
	end

	-- the second hand glides; the clock of the computer only gives whole seconds, so it is steered gently
	local ahead = os.date("*t").sec - os.clock()
	local function Second()
		return os.clock() + ahead
	end
	EverySecond(function()
		local now = os.date("*t")
		local off = (now.sec - math.floor(Second()) + 30) % 60 - 30
		if math.abs(off) > 1 or off == 1 then
			ahead = ahead + (off > 1 and off or off < -1 and off or now.sec - Second() % 60)
		elseif off == -1 then
			ahead = ahead - Second() % 1 - 0.001
		end
		MinuteHand.Rotation = now.min * 6 + now.sec / 10
		HourHand.Rotation = now.hour % 12 * 30 + now.min / 2
		TimeLabel.Text = os.date("%a, %b %d") .. "  |  " .. Clock24(now.hour, now.min)
		AlarmNext.Text = Alarms.Next()
		for name, row in pairs(cityRows) do
			row.CityTime.Text, row.CityNote.Text = Cities.Show(name)
		end
	end)

	-- TIMER
	local Picker = Box(pages.Timer, "TimerPicker", 0, 0, 360, TALL)
	local Count = Box(pages.Timer, "TimerCount", 0, 0, 360, TALL)
	local picked = { Timer.Length // 3600, Timer.Length // 60 % 60, Timer.Length % 60 }
	local TimerDial, timerMarks = Dial(Count, "TimerDial", 154, 10, 10)
	Text(TimerDial, "TimerName", 58, 76, 160, 24, "Timer", 16, SECOND, "Medium")
	local TimerTime = Text(TimerDial, "TimerTime", 20, 104, 236, 64, "", 46, TEXT, "Bold")
	local TimerEnds = Text(TimerDial, "TimerEnds", 48, 172, 180, 22, "", 14, SECOND, "Medium")
	local TimerGo, GoPicture = RoundButton(pages.Timer, "TimerGo", 180, MAIN_Y, 56, "ck_button_start", BLUE)
	local TimerReset = RoundButton(pages.Timer, "TimerReset", 180 - SIDE, MAIN_Y, 48, "ck_clock_abolish", PALE, TEXT)
	local function Busy()
		return Timer.Ends ~= nil or Timer.Left < Timer.Length
	end
	local function ShowTimer()
		local busy = Busy()
		Picker.Visible, Count.Visible, TimerReset.Visible = not busy, busy, busy
		GoPicture.Image = Glyph(Timer.Ends and "ck_button_pause" or "ck_button_start")
		if not busy then
			TimerGo.BackgroundTransparency = Timer.Length > 0 and 0 or 0.6
			return
		end
		local exact = math.max(Timer.Ends and Timer.Ends - os.clock() or Timer.Left, 0)
		local left = math.ceil(exact)
		local text = Timer.Text(left)
		if TimerTime.Text ~= text then
			TimerTime.Text = text
			TimerTime.TextSize = left >= 3600 and 40 or 46
			local now = os.date("*t")
			local at = now.hour * 3600 + now.min * 60 + now.sec + left
			TimerEnds.Text = Timer.Ends and "Rings at " .. Clock24(at // 3600 % 24, at // 60 % 60) or "Paused"
		end
		local full = math.ceil(exact / Timer.Length * 60)
		for index = 0, 59 do -- the ring empties clockwise
			local on = index >= 60 - full
			local mark = timerMarks[index]
			mark.BackgroundColor3 = on and BLUE or RGB(0, 0, 0)
			mark.BackgroundTransparency = on and 0 or 0.84
		end
	end
	local wheels = {}
	local function Pick()
		if not Busy() then
			Timer.Length = picked[1] * 3600 + picked[2] * 60 + picked[3]
			Timer.Left = Timer.Length
			ShowTimer()
		end
	end
	for index, part in ipairs({ { "TimerHours", 24, "h" }, { "TimerMinutes", 60, "min" }, { "TimerSeconds", 60, "s" } }) do
		wheels[index] = Wheel(Picker, part[1], 18 + (index - 1) * 108, 160, 76, 76, part[2], 38, function(value)
			picked[index] = value
			Pick()
		end)
		wheels[index].Set(picked[index])
		Text(Picker, "Unit", 94 + (index - 1) * 108, 262, 32, 24, part[3], 14, SECOND, "Medium", "Left")
	end
	Text(Picker, "OftenTitle", 24, 428, 312, 24, "Frequently used timers", 16, TEXT, "Bold", "Left")
	for index, minutes in ipairs({ 1, 3, 5, 10 }) do
		local preset = TextBtn(Picker, "Preset" .. minutes, "", UDim2.new(0, 72, 0, 72), UDim2.new(0, 18 + (index - 1) * 84 + 36, 0, 504), WHITE)
		preset.AnchorPoint = Vector2.new(0.5, 0.5)
		Text(preset, "Number", 0, 14, 72, 26, tostring(minutes), 20, TEXT, "Bold")
		Text(preset, "Unit", 0, 39, 72, 16, "min", 12, SECOND, "Medium")
		Pressable(preset, preset)
		OnClick(preset, function()
			if not Busy() then
				Timer.Length, Timer.Left = minutes * 60, minutes * 60
				Timer.Toggle()
				ShowTimer()
			end
		end)
	end
	OnClick(TimerGo, function()
		if Timer.Length > 0 then
			Timer.Toggle()
			ShowTimer()
		end
	end)
	OnClick(TimerReset, function()
		Timer.Stop()
		for index, value in ipairs({ Timer.Length // 3600, Timer.Length // 60 % 60, Timer.Length % 60 }) do
			picked[index] = value
			wheels[index].Set(value)
		end
		ShowTimer()
	end)
	ShowTimer()

	-- STOPWATCH
	local WatchDial, watchMarks = Dial(pages.Stopwatch, "WatchDial", 90, 10, 5)
	for number = 5, 60, 5 do
		local angle = math.rad(number * 6)
		Text(WatchDial, "Number", 138 + math.sin(angle) * 97 - 15, 138 - math.cos(angle) * 97 - 10, 30, 20, tostring(number), 15, TEXT, "Medium")
	end
	for index = 0, 11 do -- the small dial for the minutes
		local angle = math.rad(index * 30)
		New("Frame", WatchDial, {
			Name = "SmallTick", Size = UDim2.new(0, 1.4, 0, 5), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = index * 30, BackgroundColor3 = RGB(117, 119, 122),
			Position = UDim2.new(0, 138 + math.sin(angle) * 29, 0, 94 - math.cos(angle) * 29), BackgroundTransparency = 0.4, BorderSizePixel = 0, ZIndex = WatchDial.ZIndex + 1,
		})
	end
	local WatchMinute = Hand(WatchDial, "WatchMinute", 5, 22, 2, TEXT, 2, 0, -44)
	Dot(WatchDial, 6, TEXT, 3, 0, -44)
	local WatchTime = Text(WatchDial, "WatchTime", 38, 160, 200, 40, "", 30, TEXT, "Bold")
	local WatchHand = Hand(WatchDial, "WatchHand", 31, 112, 2, BLUE, 4)
	Dot(WatchDial, 12, BLUE, 5)
	Dot(WatchDial, 5, WHITE, 6)
	local Laps = List(pages.Stopwatch, "Laps", 416)
	local LapHead = Box(pages.Stopwatch, "LapHead", 0, 384, 360, 30)
	for _, part in ipairs({ { "Lap", 36, "Left" }, { "Lap time", 130, "Center" }, { "Total", 224, "Right" } }) do
		Text(LapHead, part[1], part[2], 5, 100, 20, part[1], 14, SECOND, "Regular", part[3])
	end
	local WatchGo, WatchPicture = RoundButton(pages.Stopwatch, "WatchGo", 180, MAIN_Y, 56, "ck_button_start", BLUE)
	local WatchLap = RoundButton(pages.Stopwatch, "WatchLap", 180 - SIDE, MAIN_Y, 48, "ck_clock_banner", PALE, TEXT)
	local WatchReset = RoundButton(pages.Stopwatch, "WatchReset", 180 + SIDE, MAIN_Y, 48, "ck_clock_reset", PALE, TEXT)
	local function Exact(time)
		return string.format("%02d:%02d.%02d", time // 60, time % 60 // 1, time * 100 % 100 // 1)
	end
	local function ShowLaps()
		Laps:ClearAllChildren()
		LapHead.Visible = #Stopwatch.Laps > 0
		local fast, slow
		for index, total in ipairs(Stopwatch.Laps) do
			local long = total - (Stopwatch.Laps[index - 1] or 0)
			fast, slow = math.min(fast or long, long), math.max(slow or long, long)
		end
		for index, total in ipairs(Stopwatch.Laps) do
			local long = total - (Stopwatch.Laps[index - 1] or 0)
			local row = Box(Laps, "Lap" .. index, 0, (#Stopwatch.Laps - index) * 48, 360, 48)
			local color = #Stopwatch.Laps > 1 and (long == fast and RGB(0, 102, 255) or long == slow and RGB(219, 56, 44)) or TEXT
			Text(row, "LapNumber", 36, 12, 60, 24, string.format("%02d", index), 16, TEXT, "Bold", "Left")
			Text(row, "LapTime", 130, 12, 100, 24, Exact(long), 16, color, "Bold")
			Text(row, "LapTotal", 224, 12, 100, 24, Exact(total), 16, TEXT, "Bold", "Right")
		end
		Laps.CanvasSize = UDim2.new(0, 0, 0, #Stopwatch.Laps * 48 + 200)
	end
	local function ShowWatch()
		local time = Stopwatch.Time()
		local busy = Stopwatch.Started ~= nil or Stopwatch.Before > 0
		WatchTime.Text = Exact(time)
		WatchHand.Rotation, WatchMinute.Rotation = time % 60 * 6, time / 60 % 60 * 6
		if busy then
			Trail(watchMarks, time % 60)
		elseif watchMarks.Busy then
			for index = 0, 59 do
				watchMarks[index].BackgroundTransparency = 0.84
			end
		end
		watchMarks.Busy = busy
		WatchLap.Visible, WatchReset.Visible = busy, busy
		WatchLap.Picture.ImageTransparency = Stopwatch.Started and 0 or 0.6
		WatchPicture.Image = Glyph(Stopwatch.Started and "ck_button_pause" or "ck_button_start")
	end
	OnClick(WatchGo, function()
		Stopwatch.Toggle()
		ShowWatch()
	end)
	OnClick(WatchLap, function()
		Stopwatch.Lap()
		ShowLaps()
	end)
	OnClick(WatchReset, function()
		Stopwatch.Stop()
		ShowLaps()
		ShowWatch()
	end)
	ShowWatch()
	ShowLaps()

	EveryFrame(function()
		if clockTab == "Stopwatch" and (Stopwatch.Started or watchMarks.Busy) then
			ShowWatch()
		elseif clockTab == "Timer" then
			ShowTimer()
		elseif clockTab == "Clock" then
			SecondHand.Rotation = Second() % 60 * 6
			Trail(worldMarks, Second() % 60)
		end
	end)
	State:Bind("Clock.Alarms", show.Alarms)
	State:Bind("Clock.Cities", show.Cities)
	ShowTab(clockTab, true)
	MarkerSpring:SnapTo(MarkerSpring.Target)
	PageSpring:SnapTo(1)
end

-----------------------------------------------------------------------
-- 9. COMPASS (Rotating Dial, GPS, Attitude)
-----------------------------------------------------------------------
Views["Compass"] = function()
	SetAppTheme(true, RGB(15, 15, 20))

	local DegreeLabel = New("TextLabel", ContentFrame, {
		Size = UDim2.new(1, 0, 0, 50), Position = UDim2.new(0, 0, 0, 16), BackgroundTransparency = 1,
		Text = "180° S", TextColor3 = WHITE, TextSize = 36, Weight = "Bold", ZIndex = 38,
	})

	local Dial = New("Frame", ContentFrame, {
		Size = UDim2.new(0, 220, 0, 220), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, -20), BackgroundColor3 = RGB(24, 26, 32), ZIndex = 38,
	})
	Round(Dial)

	Stroke(Dial, RGB(240, 100, 20), 2, 0.5)

	for letter, at in pairs({ N = { 0.5, 0.08 }, E = { 0.92, 0.5 }, S = { 0.5, 0.92 }, W = { 0.08, 0.5 } }) do
		New("TextLabel", Dial, {
			Name = letter, Size = UDim2.new(0, 20, 0, 20), AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(at[1], 0, at[2], 0), BackgroundTransparency = 1, Text = letter, TextSize = 15,
			TextColor3 = letter == "N" and RGB(240, 100, 20) or WHITE, Weight = "Bold", ZIndex = 39,
		})
	end

	-- Follows the game camera. In Roblox north is -Z and east is +X.
	EveryFrame(function()
		local camera = workspace.CurrentCamera
		if camera then
			local look = camera.CFrame.LookVector
			local degrees = math.floor(math.deg(math.atan2(look.X, -look.Z)) + 0.5) % 360
			Dial.Rotation = -degrees
			DegreeLabel.Text = string.format("%d° %s", degrees, ({ "N", "E", "S", "W" })[math.floor((degrees + 45) / 90) % 4 + 1])
		end
	end)
end

-----------------------------------------------------------------------
-- 11. GENERIC / FALLBACK APP VIEW (My Files, Documents, Videos, Games, etc.)
-----------------------------------------------------------------------
local function GenericView(name, desc)
	SetAppTheme(false, RGB(246, 247, 250))
	local Card = CreateCard(ContentFrame, UDim2.new(1, -32, 0, 240), UDim2.new(0, 16, 0, 16), WHITE, 0)

	local icon = AssetEngine.CreateIcon(name, 64, Card)
	icon.Position = UDim2.new(0.5, -32, 0, 24)

	New("TextLabel", Card, {
		Size = UDim2.new(1, -32, 0, 26), Position = UDim2.new(0, 16, 0, 104), BackgroundTransparency = 1,
		Text = name, TextColor3 = RGB(20, 20, 25), TextSize = 18, Weight = "Bold", ZIndex = Card.ZIndex + 1,
	})

	New("TextLabel", Card, {
		Size = UDim2.new(1, -40, 0, 40), Position = UDim2.new(0, 20, 0, 134), BackgroundTransparency = 1,
		Text = desc or "ColorOS 17 system application running smoothly on Snapdragon 8 Elite.",
		TextColor3 = RGB(120, 120, 130), TextSize = 12, TextWrapped = true, Weight = "Regular",
		ZIndex = Card.ZIndex + 1,
	})

	local okBtn = New("TextButton", Card, {
		Size = UDim2.new(0, 120, 0, 36), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16),
		BackgroundColor3 = RGB(0, 198, 105), Text = "Return Home", TextColor3 = WHITE,
		TextSize = 12, Weight = "Bold", ZIndex = Card.ZIndex + 1,
	})
	Round(okBtn)

	okBtn.MouseButton1Click:Connect(function()
		ApplicationsManager.CloseApp()
	end)
end

Views["Documents"] = function() GenericView("Documents", "ColorOS Document Hub • PDF, Word, Excel, and Presentation reader.") end
Views["Videos"] = function() Gallery.Album(true) end
Views["Game Assistant"] = function()
	SetAppTheme(true, RGB(14, 18, 24))

	local Card = CreateCard(ContentFrame, UDim2.new(1, -32, 0, 220), UDim2.new(0, 16, 0, 16), RGB(22, 28, 38), 0)

	New("TextLabel", Card, {
		Size = UDim2.new(1, -32, 0, 24), Position = UDim2.new(0, 16, 0, 16), BackgroundTransparency = 1,
		Text = "HyperBoost Gaming Engine", TextColor3 = RGB(0, 230, 118), TextSize = 16, Weight = "Bold",
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = Card.ZIndex + 1,
	})

	local stats = {
		{ "120 FPS", "Frame Rate" },
		{ "38°C", "GPU Temp" },
		{ "Pro Gamer", "Performance Mode" },
	}

	for i, s in ipairs(stats) do
		local row = New("Frame", Card, {
			Size = UDim2.new(1, -32, 0, 32), Position = UDim2.new(0, 16, 0, 52 + (i - 1) * 36),
			BackgroundTransparency = 1, ZIndex = Card.ZIndex + 1,
		})

		New("TextLabel", row, {
			Size = UDim2.new(0.5, 0, 1, 0), BackgroundTransparency = 1, Text = s[1],
			TextColor3 = WHITE, TextSize = 14, Weight = "Bold",
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = row.ZIndex + 1,
		})

		New("TextLabel", row, {
			Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.new(0.5, 0, 0, 0), BackgroundTransparency = 1,
			Text = s[2], TextColor3 = RGB(140, 150, 165), TextSize = 12, Weight = "Regular",
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = row.ZIndex + 1,
		})
	end
end
Views["App Market"] = function() GenericView("App Market", "Official ColorOS App Store • Explore verified secure applications.") end
Views["Theme Store"] = function() GenericView("Theme Store", "Aquamorphic Wallpapers & ColorOS Official Themes.") end

-----------------------------------------------------------------------
-- MY FILES, PHONE and PHONE MANAGER, with the sizes, colours and pictures of the ColorOS 17 apps
-----------------------------------------------------------------------
do -- in a function: Roblox allows 200 names per function, and in a block: this one's name shall not count either
local function NewApps()
local ACCENT = RGB(0, 189, 19) -- the green of ColorOS 17
local DP = SCREEN_W / 360 -- everything here has the sizes of the real apps, whose screen is 360 wide
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }

local function Icon(parent, name, size, x, y, color)
	return New("ImageLabel", parent, {
		Name = "Icon", Size = UDim2.new(0, size, 0, size), Position = UDim2.new(0, x, 0, y), BackgroundTransparency = 1, Image = Asset("Apps_v6/" .. name .. ".png"),
		ImageColor3 = color or WHITE, ZIndex = parent.ZIndex + 1,
	})
end

-- A button without a look of its own that gets a little darker under the finger
local function Plain(parent, name, x, y, width, height, look, action)
	local button = New("TextButton", parent, {
		Name = name, Size = UDim2.new(0, width, 0, height), Position = UDim2.new(0, x, 0, y), BackgroundColor3 = look.Press, BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, ZIndex = parent.ZIndex + 1,
	})
	Drag(button, {
		Begin = function() button.BackgroundTransparency = 0.94 end,
		End = function() button.BackgroundTransparency = 1 end,
	})
	OnClick(button, action)
	return button
end

local function Text(parent, name, text, size, color, weight, x, y, width, height, side)
	local label = Label(parent, text, size, color, weight, UDim2.new(0, width, 0, height), UDim2.new(0, x, 0, y), side or "Left")
	label.Name, label.TextTruncate = name, Enum.TextTruncate.AtEnd
	return label
end

-- An app with pages that slide in from the right. pages[id] = { Title = text or function(what), Draw = function(page, look, y) return where it ends end }.
-- Bare = true: the page has no title and no list. Small = true: its title is small from the start. tabs = { { id, text, picture }, ... }: the first pages, chosen at the bottom.
local function Book(name, pages, tabs, onTab)
	local BAR, BIG, SMALL = 90, 32, 18
	local book = { Open = {}, Tall = SCREEN_H / DP }
	local open, leaving = book.Open, {}
	HeaderBar.Visible = false
	Keep(function() HeaderBar.Visible = true end)
	local App = New("Frame", Stage, {
		Name = name .. "App", Size = UDim2.new(0, 360, 0, book.Tall), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 36,
	})
	Keep(App)
	New("UIScale", App, { Scale = DP })
	book.App = App

	-- One number for all pages, as in the settings: 0 = the first page is there, 1 = the second one
	local function Place(page, away)
		page.Frame.Visible = away > -0.999 and away < 0.999
		page.Frame.Position = UDim2.new(away < 0 and math.min(-away, 1) or -0.28 * math.min(away, 1), 0, 0, 0)
	end
	local depth = Spring.new(0, Motion.SettingsPage, function(at)
		for index, page in ipairs(open) do
			Place(page, at - (index - 1))
		end
		for index = #leaving, 1, -1 do
			local page = leaving[index]
			Place(page, at - page.Order)
			if not page.Frame.Visible then
				table.remove(leaving, index)
				Undo(page.Scope)
			end
		end
	end)

	local function DrawTabs(page, look)
		local bar = New("Frame", page.Frame, {
			Name = "Tabs", Size = UDim2.new(0, #tabs * 92 + 16, 0, 56), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -28), BackgroundColor3 = look.Card,
			ZIndex = 60, Active = true,
		})
		Round(bar)
		Stroke(bar, look.Press, 1, 0.92)
		for index, tab in ipairs(tabs) do
			local chosen = tab[1] == page.Id
			local color = chosen and (book.Accent or look.Blue) or look.Second
			local button = New("TextButton", bar, {
				Name = "Tab_" .. tab[1], Size = UDim2.new(0, 92, 1, 0), Position = UDim2.new(0, 8 + (index - 1) * 92, 0, 0), BackgroundTransparency = 1, Text = "",
				AutoButtonColor = false, ZIndex = 61,
			})
			Pressable(button, button)
			Icon(button, tab[3], 24, 34, 8, color)
			Text(button, "Name", tab[2], 10, color, "Medium", 0, 34, 92, 14, "Center")
			OnClick(button, function()
				if chosen then
					if onTab then onTab(tab[1]) end
				else
					book.Tab(tab[1])
				end
			end)
		end
	end

	local function DrawPage(page)
		local info, look, before, old, at = pages[page.Id], book.Look, Scope, page.Scope, page.List and page.List.CanvasPosition
		local place, seen = page.Frame and page.Frame.Position, page.Frame and page.Frame.Visible
		page.Scope, page.OnScroll = {}, {}
		Scope = page.Scope
		local frame = New("Frame", App, {
			Name = "Page_" .. page.Id, Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = look.Back, Active = true, ZIndex = 37 + page.Order, Visible = seen or false,
			Position = place or UDim2.new(),
		})
		page.Frame = frame
		Keep(frame)
		-- a button under everything: a tap beside a row must not reach the page below
		New("TextButton", frame, { Name = "Floor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 37 })
		if info.Bare then
			page.List = nil
			info.Draw(page, look)
		else
			local list = New("ScrollingFrame", frame, {
				Name = "List", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ZIndex = 38,
			})
			page.List = list
			local start = New("Frame", list, { Name = "Start", Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1 }) -- shows how far the list is scrolled
			local top = New("Frame", frame, { Name = "TopBar", Size = UDim2.new(1, 0, 0, BAR), BackgroundColor3 = look.Back, ZIndex = 44 })
			local isFirst = page.Order == 0
			if not isFirst then
				local back = Plain(top, "PageBack", 10, 45, 40, 40, look, function() book.Pop() end)
				Round(back)
				New("ImageLabel", back, {
					Name = "Picture", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0.5, -12, 0.5, -12), BackgroundTransparency = 1, ZIndex = 46,
					Image = Asset("Settings_v6/st_back.png"), ImageColor3 = look.Text,
				})
			end
			local words = type(info.Title) == "function" and info.Title(page.What) or info.Title
			local title = Text(top, "BigTitle", words, #words > 18 and 25 or BIG, look.Text, "Medium", 24, 0, 312, 44)
			title.AnchorPoint = Vector2.new(0, 0.5)
			local grown = New("UIScale", title, { Scale = 1 })
			page.Title, page.Top = title, top
			function page.Shift() -- places the title for how far the list is scrolled
				local scale = math.max(list.AbsoluteSize.X / 360, 0.01)
				local scrolled = (list.AbsolutePosition.Y - start.AbsolutePosition.Y) / scale
				local part = info.Small and 1 or math.clamp(scrolled / 56, 0, 1)
				grown.Scale = Lerp(1, SMALL / title.TextSize, part)
				title.Position = UDim2.new(0, Lerp(24, isFirst and 24 or 56, part), 0, Lerp(BAR + 30, 65, part) - math.min(scrolled, 0))
				for _, job in ipairs(page.OnScroll) do
					job(scrolled)
				end
			end
			local ends = info.Draw(page, look, info.Small and BAR or BAR + 62)
			list.CanvasSize = UDim2.new(0, 0, 0, ends + (tabs and isFirst and 100 or 40))
			list.CanvasPosition = at or Vector2.new(0, 0)
			list:GetPropertyChangedSignal("CanvasPosition"):Connect(page.Shift)
			page.Shift()
		end
		if tabs and page.Order == 0 then
			DrawTabs(page, look)
		end
		Scope = before
		if old then
			Undo(old)
		end
	end

	-- Many rows of the same height. Only those near the screen exist; make(index, scope of its own) draws one at y.
	function book.Rows(page, y, count, high, make)
		local made = {}
		local function Show(scrolled)
			local first = math.max(math.floor((scrolled - y) / high) - 2, 1)
			local last = math.min(math.ceil((scrolled + book.Tall - y) / high) + 2, count)
			for index, scope in pairs(made) do
				if index < first or index > last then
					made[index] = nil
					Undo(scope)
				end
			end
			for index = first, last do
				if not made[index] then
					local before = Scope
					Scope = {}
					made[index] = Scope
					Keep(make(index, y + (index - 1) * high))
					Scope = before
				end
			end
		end
		table.insert(page.OnScroll, Show)
		Keep(function()
			for index, scope in pairs(made) do
				made[index] = nil
				Undo(scope)
			end
		end)
		return y + count * high
	end

	function book.Again() -- draws every page anew, each where it is
		for _, page in ipairs(open) do
			DrawPage(page)
		end
	end
	function book.Push(id, what)
		for index = #leaving, 1, -1 do -- a page that still slides out would lie on the same level
			Undo(table.remove(leaving, index).Scope)
		end
		local page = { Id = id, What = what, Order = #open }
		table.insert(open, page)
		DrawPage(page)
		depth:SetTarget(page.Order)
	end
	function book.Pop()
		if #open < 2 then
			return false
		end
		table.insert(leaving, table.remove(open))
		depth:SetTarget(#open - 1)
		return true
	end
	function book.Tab(id) -- another first page, which fades in
		local old = open[1]
		open[1] = { Id = id, Order = 0 }
		DrawPage(open[1])
		open[1].Frame.Visible = true
		Undo(old.Scope)
		local before = Scope
		Scope = open[1].Scope
		local veil = New("Frame", open[1].Frame, { Name = "Veil", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = book.Look.Back, ZIndex = 50 })
		local fade = Spring.new(0, Motion.AppTab, function(p)
			veil.BackgroundTransparency = math.clamp(p, 0, 1)
			veil.Visible = p < 0.99
		end)
		fade:SetTarget(1)
		Scope = before
	end

	AppBack = book.Pop
	Keep(function()
		for _, list in ipairs({ open, leaving }) do
			for _, page in ipairs(list) do
				Undo(page.Scope)
			end
		end
	end)
	-- first: the page to begin with
	function book.Start(first)
		local isDark
		State:Bind("QuickSettings.Toggles", function()
			local now = ControlCenter.IsOn("Dark mode") == true
			if isDark == now then
				return
			end
			isDark = now
			book.IsDark, book.Look = isDark, isDark and ApplicationsManager.Look.Dark or ApplicationsManager.Look.Light
			SetAppTheme(isDark, book.Look.Back)
			if open[1] then
				book.Again()
				if book.OnTheme then book.OnTheme() end
			else
				book.Push(first)
				depth:SnapTo(0)
			end
		end)
	end
	return book
end

-----------------------------------------------------------------------
-- MY FILES: the folder ColorOS17 of your executor's workspace. It only looks: nothing is changed or deleted here.
-----------------------------------------------------------------------
do
local ROOT = "ColorOS17"
local OWN = { ["ColorOS17/Apps"] = true, ["ColorOS17/Assets"] = true, ["ColorOS17/Cache"] = true, ["ColorOS17/System"] = true } -- the phone's own files are not counted as yours
local KINDS = {
	Photos = "png jpg jpeg webp bmp gif heic", Videos = "mp4 webm mkv mov 3gp avi", Audio = "mp3 ogg wav flac m4a aac",
	Documents = "txt md pdf doc docx xls xlsx ppt pptx csv json log lua luau js html css xml", APKs = "apk", Archives = "zip rar 7z gz tar",
}
local PICTURES = {
	png = "t_image", jpg = "t_image", jpeg = "t_image", webp = "t_image", bmp = "t_image", gif = "t_image", mp3 = "t_audio", ogg = "t_audio", wav = "t_audio",
	flac = "t_audio", m4a = "t_audio", apk = "t_apk", txt = "t_txt", log = "t_txt", json = "t_txt", csv = "t_txt", zip = "t_zip", rar = "t_zip", ["7z"] = "t_zip",
	pdf = "t_pdf", doc = "t_doc", docx = "t_doc", js = "t_js", lua = "t_js", luau = "t_js", html = "t_html", md = "t_md",
}
local READABLE = " txt md csv json log lua luau js html css xml "
local KindOf = {}
for kind, endings in pairs(KINDS) do
	for ending in string.gmatch(endings, "%w+") do
		KindOf[ending] = kind
	end
end

-- What is directly in a folder: { Path, Name, IsFolder, Ending, Kind }, folders first
local function ReadFolder(folder)
	local ok, paths = pcall(listfiles, folder)
	local list = {}
	for _, path in ipairs(ok and type(paths) == "table" and paths or {}) do
		path = string.match(string.gsub(path, "\\", "/"), ROOT .. "/.+$") or "" -- some executors give the whole path of the computer
		if string.sub(path, 1, #folder + 1) == folder .. "/" and not string.find(path, "/", #folder + 2, true) then
			local name = string.sub(path, #folder + 2)
			local good, isFolder = pcall(isfolder, path)
			local entry = { Path = path, Name = name, IsFolder = good and isFolder == true, Folder = string.match(folder, "[^/]+$") }
			if not entry.IsFolder then
				entry.Ending = string.lower(string.match(name, "%.(%w+)$") or "")
				entry.Kind = KindOf[entry.Ending]
				local year, month, day, hour, minute = string.match(name, "(20%d%d)(%d%d)(%d%d)_(%d%d)(%d%d)") -- Roblox doesn't tell a file's date, but photos have it in the name
				if year and MONTHS[tonumber(month)] then
					entry.Day, entry.Time = year .. month .. day, hour .. ":" .. minute
					entry.Date = tonumber(day) .. " " .. MONTHS[tonumber(month)] .. " " .. year
				end
			end
			table.insert(list, entry)
		end
	end
	table.sort(list, function(a, b)
		if a.IsFolder ~= b.IsFolder then
			return a.IsFolder
		end
		return string.lower(a.Name) < string.lower(b.Name)
	end)
	return list
end

local function ReadAll()
	local all, folders = {}, { ROOT }
	while #folders > 0 and #all < 3000 do
		for _, entry in ipairs(ReadFolder(table.remove(folders))) do
			if not entry.IsFolder then
				table.insert(all, entry)
			elseif not OWN[entry.Path] then
				table.insert(folders, entry.Path)
			end
		end
	end
	table.sort(all, function(a, b) -- newest first, and the ones without a date after them
		local one, two = (a.Day or "0") .. (a.Time or ""), (b.Day or "0") .. (b.Time or "")
		return one == two and a.Name < b.Name or one > two
	end)
	return all
end

Views["My Files"] = function()
	local all = ReadAll()
	local book

	local function OpenFile(entry)
		if entry.IsFolder then
			book.Push("Folder", entry.Path)
			return
		end
		for _, photo in ipairs(Gallery.List) do
			if photo.File == entry.Path then
				Gallery.Wanted = photo
				ApplicationsManager.OpenApp(photo.Video and "Videos" or "Photos")
				return
			end
		end
		if PICTURES[entry.Ending] == "t_image" then
			book.Push("Picture", entry)
		elseif string.find(READABLE, " " .. entry.Ending .. " ", 1, true) then
			book.Push("Text", entry)
		else
			Toast(entry.Ending == "" and "No app on this phone opens this file" or "No app on this phone opens ." .. entry.Ending .. " files")
		end
	end

	local pictures = {} -- path -> what Roblox calls it
	local function Rows(page, look, y, list)
		return book.Rows(page, y, #list, 68, function(index, top)
			local entry = list[index]
			local row = Plain(page.List, "Row_" .. index, 0, top, 360, 68, look, function() OpenFile(entry) end)
			if PICTURES[entry.Ending] == "t_image" and pictures[entry.Path] == nil then
				local ok, id = pcall(getcustomasset, entry.Path)
				pictures[entry.Path] = ok and id or false
			end
			if entry.Ending and pictures[entry.Path] then
				local small = New("ImageLabel", row, {
					Name = "Small", Size = UDim2.new(0, 42, 0, 42), Position = UDim2.new(0, 20, 0, 13), BackgroundColor3 = look.Off, Image = pictures[entry.Path],
					ScaleType = Enum.ScaleType.Crop, ZIndex = row.ZIndex + 1,
				})
				Round(small, 8)
			else
				Icon(row, entry.IsFolder and "f_folder" or PICTURES[entry.Ending] or "t_other", 42, 20, 13)
			end
			Text(row, "Name", entry.Name, 16, look.Text, "Medium", 78, 13, 230, 22)
			local note = entry.IsFolder and "Folder" or entry.Date and entry.Date .. "  " .. entry.Time or entry.Folder == ROOT and "ColorOS17" or entry.Folder
			Text(row, "Note", note, 13, look.Second, "Regular", 78, 36, 230, 18)
			if entry.IsFolder then
				New("ImageLabel", row, {
					Name = "Arrow", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, -36, 0.5, -12), BackgroundTransparency = 1, Image = Asset("Settings_v6/st_next.png"),
					ImageColor3 = look.Pale, ZIndex = row.ZIndex + 1,
				})
			end
			return row
		end)
	end
	local function Nothing(page, look, note)
		Icon(page.List, "f_folder", 72, 144, 290).ImageTransparency = 0.5
		Text(page.List, "Empty", "No files", 16, look.Second, "Medium", 0, 372, 360, 22, "Center")
		if note then
			local more = Text(page.List, "Hint", note, 12, look.Second, "Regular", 40, 398, 280, 36, "Center")
			more.TextWrapped = true
		end
		return 440
	end

	local function DrawFiles(page, look, y)
		-- six kinds of files
		for index, kind in ipairs({ "Photos", "Videos", "Audio", "Documents", "APKs", "Archives" }) do
			local count = 0
			for _, entry in ipairs(all) do
				count = count + (entry.Kind == kind and 1 or 0)
			end
			local wide = (328 - 20) / 3
			local tile = New("TextButton", page.List, {
				Name = "Kind_" .. kind, Size = UDim2.new(0, wide, 0, 100), Position = UDim2.new(0, 16 + (index - 1) % 3 * (wide + 10), 0, y + (index - 1) // 3 * 110),
				BackgroundColor3 = look.Card, Text = "", AutoButtonColor = false, ZIndex = 39,
			})
			Round(tile, 20)
			Pressable(tile, tile)
			Icon(tile, "f_" .. string.lower(kind == "Documents" and "docs" or kind), 44, wide / 2 - 22, 9)
			Text(tile, "Name", kind, 14, look.Text, "Medium", 4, 54, wide - 8, 18, "Center")
			Text(tile, "Count", tostring(count), 12, look.Second, "Regular", 4, 73, wide - 8, 16, "Center")
			OnClick(tile, function() book.Push("Kind", kind) end)
		end
		y = y + 226

		-- storage, and two places a real phone has
		local card = New("TextButton", page.List, {
			Name = "AllFiles", Size = UDim2.new(0, 194, 0, 152), Position = UDim2.new(0, 16, 0, y), BackgroundColor3 = look.Card, Text = "", AutoButtonColor = false, ZIndex = 39,
		})
		Round(card, 20)
		Pressable(card, card)
		OnClick(card, function() book.Push("Folder", ROOT) end)
		Text(card, "Name", "All files", 16, look.Text, "Medium", 16, 16, 120, 22)
		Text(card, "Used", "187 GB", 28, look.Text, "Medium", 16, 58, 160, 34)
		Text(card, "Free", "325 GB free of 512 GB", 12, look.Second, "Regular", 16, 94, 170, 16)
		local rail = New("Frame", card, { Name = "Rail", Size = UDim2.new(1, -32, 0, 8), Position = UDim2.new(0, 16, 1, -26), BackgroundColor3 = look.Off, ZIndex = 40 })
		Round(rail)
		Round(New("Frame", rail, { Name = "Fill", Size = UDim2.new(187 / 512, 0, 1, 0), BackgroundColor3 = look.Blue, ZIndex = 41 }))
		local clean = Plain(card, "CleanUp", 148, 16, 30, 30, look, function() ApplicationsManager.OpenApp("Phone Manager") end)
		Round(clean)
		Icon(clean, "f_clear", 30, 0, 0)
		for index, place in ipairs({
			{ "Cloud drive", "Safe & secure storage", "f_cloud", "The cloud needs an OPPO account" }, { "Private Safe", "Chip-level encryption", "f_safe", "Private Safe isn't on this phone" },
		}) do
			local small = New("TextButton", page.List, {
				Name = place[1], Size = UDim2.new(0, 126, 0, 72), Position = UDim2.new(0, 218, 0, y + (index - 1) * 80), BackgroundColor3 = look.Card, Text = "",
				AutoButtonColor = false, ZIndex = 39,
			})
			Round(small, 20)
			Pressable(small, small)
			Icon(small, place[3], 24, 12, 10)
			Text(small, "Name", place[1], 14, look.Text, "Medium", 42, 12, 80, 20)
			local note = Text(small, "Note", place[2], 10, look.Second, "Regular", 12, 40, 108, 24)
			note.TextWrapped, note.TextYAlignment = true, Enum.TextYAlignment.Top
			OnClick(small, function() Toast(place[4]) end)
		end
		y = y + 164

		-- where files come from
		Text(page.List, "Sources", "Sources", 14, look.Second, "Medium", 32, y, 200, 28)
		local group = New("Frame", page.List, { Name = "Card", Size = UDim2.new(0, 328, 0, 208), Position = UDim2.new(0, 16, 0, y + 30), BackgroundColor3 = look.Card, ZIndex = 39 })
		Round(group, 16)
		for index, source in ipairs({
			{ "Downloads", "f_download", "Download", "Files in the folder ColorOS17/Download show up here" }, { "Bluetooth", "f_bluetooth", "Bluetooth", "Nothing has come in by Bluetooth" },
			{ "OPPO Share", "f_share", "OPPO Share", "Nothing has come in by OPPO Share" }, { "Recently deleted", "f_recents", "Recently deleted", "Deleted photos are gone at once on this phone" },
		}) do
			local row = Plain(group, "Row_" .. source[1], 0, (index - 1) * 52, 328, 52, look, function() book.Push("Folder", ROOT .. "/" .. source[3]) end)
			Round(row, 16)
			Icon(row, source[2], 24, 16, 14, source[2] == "f_recents" and look.Second or nil)
			Text(row, "Name", source[1], 16, look.Text, "Medium", 56, 0, 220, 52)
			New("ImageLabel", row, {
				Name = "Arrow", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, -34, 0.5, -12), BackgroundTransparency = 1, Image = Asset("Settings_v6/st_next.png"),
				ImageColor3 = look.Pale, ZIndex = row.ZIndex + 1,
			})
			if index < 4 then
				New("Frame", row, { Name = "Line", Size = UDim2.new(1, -72, 0, 1), Position = UDim2.new(0, 56, 1, -1), BackgroundColor3 = look.Line, ZIndex = row.ZIndex + 1 })
			end
		end
		return y + 30 + 208
	end

	local HINTS = {
		Download = "Files in the folder ColorOS17/Download show up here", Bluetooth = "Nothing has come in by Bluetooth", ["OPPO Share"] = "Nothing has come in by OPPO Share",
		["Recently deleted"] = "Deleted photos are gone at once on this phone",
	}
	book = Book("My Files", {
		Files = { Title = "Files", Draw = DrawFiles },
		Recents = { Title = "Recents", Draw = function(page, look, y)
			if #all == 0 then
				return Nothing(page, look)
			end
			local groups, today = {}, os.date("%Y%m%d")
			for _, entry in ipairs(all) do
				local name = entry.Day == today and "Today" or entry.Date or "Other files"
				if not groups[#groups] or groups[#groups].Name ~= name then
					table.insert(groups, { Name = name })
				end
				table.insert(groups[#groups], entry)
			end
			for _, group in ipairs(groups) do
				Text(page.List, "Day", group.Name, 14, look.Second, "Medium", 24, y, 300, 36)
				y = Rows(page, look, y + 36, group)
			end
			return y
		end },
		Kind = { Title = function(kind) return kind end, Draw = function(page, look, y)
			local list = {}
			for _, entry in ipairs(all) do
				if entry.Kind == page.What then
					table.insert(list, entry)
				end
			end
			return #list == 0 and Nothing(page, look) or Rows(page, look, y, list)
		end },
		Folder = { Title = function(path) return path == ROOT and "All files" or string.match(path, "[^/]+$") end, Draw = function(page, look, y)
			local list = ReadFolder(page.What)
			if #list == 0 then
				return Nothing(page, look, HINTS[string.match(page.What, "[^/]+$")])
			end
			local way = Text(page.List, "Way", "All files" .. string.gsub(string.sub(page.What, #ROOT + 1), "/", "  ›  "), 13, look.Second, "Regular", 24, y - 6, 312, 20)
			way.TextTruncate = Enum.TextTruncate.AtEnd
			return Rows(page, look, y + 22, list)
		end },
		Text = { Title = function(entry) return entry.Name end, Draw = function(page, look, y)
			local ok, text = pcall(readfile, page.What.Path)
			text = ok and type(text) == "string" and text or "This file can't be read."
			local tooLong = #text > 40000
			text = string.gsub(string.sub(text, 1, 40000), "\r", "")
			local service = game:GetService("TextService")
			while #text > 0 do -- in pieces: one label can't be endlessly high
				local cut = #text > 1500 and (string.find(text, "\n", 1500, true) or 4000) or #text
				local piece = string.gsub(string.sub(text, 1, cut), "\n$", "")
				text = string.sub(text, cut + 1)
				local tall = service:GetTextSize(piece, 14, Enum.Font.Roboto, Vector2.new(312, 100000)).Y
				New("TextLabel", page.List, {
					Name = "Piece", Text = piece, TextSize = 14, Font = Enum.Font.Roboto, TextColor3 = look.Text, TextWrapped = true, BackgroundTransparency = 1,
					Size = UDim2.new(0, 312, 0, tall), Position = UDim2.new(0, 24, 0, y), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 39,
				})
				y = y + tall
			end
			if tooLong then
				Text(page.List, "Rest", "The rest of this long file is not shown", 12, look.Second, "Regular", 24, y + 8, 312, 20)
				y = y + 30
			end
			return y
		end },
		Picture = { Title = function(entry) return entry.Name end, Draw = function(page, look, y)
			New("ImageLabel", page.List, {
				Name = "Picture", Size = UDim2.new(0, 328, 0, 480), Position = UDim2.new(0, 16, 0, y), BackgroundTransparency = 1, Image = pictures[page.What.Path] or "",
				ScaleType = Enum.ScaleType.Fit, ZIndex = 39,
			})
			return y + 480
		end },
	}, { { "Recents", "Recents", "f_recents" }, { "Files", "Files", "f_files" } })
	AddJob(Gallery.Views, function() -- a photo came or went
		all = ReadAll()
		book.Again()
	end)
	book.Start("Files")
end
end
-----------------------------------------------------------------------
-- PHONE: dial pad, call list, contacts and the call screen. Nobody is really called: Roblox can't do that.
-----------------------------------------------------------------------
do
local PEOPLE = { -- made-up numbers
	{ Name = "Alex Rivera", Number = "555-0134", Color = RGB(255, 151, 77) }, { Name = "David Kim", Number = "555-0178", Color = RGB(77, 163, 255) },
	{ Name = "OPPO Service", Number = "800-555-0199", Color = RGB(0, 189, 19) }, { Name = "Sarah Chen", Number = "555-0112", Color = RGB(242, 110, 142) },
}
local GREY_FACE = RGB(160, 165, 172)
local function Digits(number)
	return (string.gsub(number, "[^%d+*#]", ""))
end
local function Person(number)
	for _, person in ipairs(PEOPLE) do
		if Digits(person.Number) == Digits(number) then
			return person
		end
	end
end
local function Face(parent, person, size, x, y)
	local face = New("Frame", parent, {
		Name = "Face", Size = UDim2.new(0, size, 0, size), Position = UDim2.new(0, x, 0, y), BackgroundColor3 = person and person.Color or GREY_FACE, ZIndex = parent.ZIndex + 1,
	})
	Round(face)
	if person then
		local letters = string.gsub(person.Name, "(%w)%w*%s*", "%1")
		Text(face, "Letters", string.sub(letters, 1, 2), size * 0.38, WHITE, "Medium", 0, 0, size, size, "Center")
	else
		Icon(face, "c_contacts", size * 0.55, size * 0.225, size * 0.225)
	end
	return face
end
local function When(at)
	local day = os.date("%Y%m%d", at)
	if day == os.date("%Y%m%d") then
		return os.date("%H:%M", at)
	elseif day == os.date("%Y%m%d", os.time() - 86400) then
		return "Yesterday"
	end
	return tonumber(os.date("%d", at)) .. " " .. string.sub(MONTHS[tonumber(os.date("%m", at))], 1, 3)
end
local function HowLong(call)
	return call.Long == 0 and "Not answered" or call.Long < 60 and call.Long .. " s" or call.Long // 60 .. " min " .. call.Long % 60 .. " s"
end

-- The call lives here and not in the app, so it goes on when you leave the app.
local Call = { Now = nil, Views = {} } -- Now: { Number, Name, Answers = when it is picked up, Ended, On = { Mute = true, ... } }
ApplicationsManager.Call = Call
local function Tell()
	for _, view in ipairs(table.clone(Call.Views)) do
		Guard(view)
	end
end
function Call.Dial(number)
	if Call.Now then
		return
	end
	local person = Person(number)
	Call.Now = { Number = person and person.Number or number, Name = person and person.Name or number, Person = person, Answers = os.clock() + Motion.CallRings, On = {}, Tones = "" }
	Tell()
end
function Call.Seconds()
	local now = Call.Now
	return now and math.max(math.floor((now.Ended or os.clock()) - now.Answers), -1) or -1
end
function Call.End()
	local now = Call.Now
	if not now or now.Ended then
		return
	end
	local long = math.max(Call.Seconds(), 0)
	now.Ended = os.clock()
	local calls = table.clone(State:Get("Phone.Calls"))
	table.insert(calls, 1, { Number = now.Number, At = os.time(), Long = long })
	calls[51] = nil
	State:Set("Phone.Calls", calls)
	Tell()
	task.delay(Motion.CallEnds, function() -- "Call ended" can be read for a moment
		if Call.Now == now then
			Call.Now = nil
			Tell()
		end
	end)
end
State:Bind("Power.IsPoweredOn", function(on)
	if not on then
		Call.End()
	end
end)

local KEYS = { { "1", "" }, { "2", "ABC" }, { "3", "DEF" }, { "4", "GHI" }, { "5", "JKL" }, { "6", "MNO" }, { "7", "PQRS" }, { "8", "TUV" }, { "9", "WXYZ" }, { "*", "" }, { "0", "+" }, { "#", "" } }
local function KeySound(key)
	Beep(1 + (string.find("123456789*0#", key, 1, true) or 1) * 0.04)
end

-- The dark screen over the whole app while a call runs
local function CallScreen(book)
	local App, TALL = book.App, book.Tall
	local screen = New("Frame", App, { Name = "CallScreen", Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE, Active = true, Visible = false, ZIndex = 80 })
	New("UIGradient", screen, { Rotation = 90, Color = ColorSequence.new(RGB(44, 58, 72), RGB(12, 14, 18)) })
	New("TextButton", screen, { Name = "Floor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 80 })
	local FAINT = RGB(175, 180, 186)
	local face
	local name = Text(screen, "CallName", "", 32, WHITE, "Medium", 24, 172, 312, 42, "Center")
	local number = Text(screen, "CallNumber", "", 16, FAINT, "Regular", 24, 214, 312, 22, "Center")
	local status = Text(screen, "CallStatus", "", 14, FAINT, "Regular", 24, 242, 312, 20, "Center")

	local buttons = New("CanvasGroup", screen, { Name = "Buttons", Size = UDim2.new(1, 0, 0, 230), Position = UDim2.new(0, 0, 0, TALL - 350), BackgroundTransparency = 1, ZIndex = 82 })
	local pad = New("CanvasGroup", screen, { Name = "CallPad", Size = UDim2.new(1, 0, 0, 380), Position = UDim2.new(0, 0, 0, TALL - 500), BackgroundTransparency = 1, Visible = false, ZIndex = 83 })
	local padSpring = Spring.new(0, Motion.Menu, function(p)
		p = math.clamp(p, 0, 1)
		pad.GroupTransparency, buttons.GroupTransparency = 1 - p, p
		pad.Visible, buttons.Visible = p > 0.02, p < 0.98
	end)
	local tones = Text(pad, "Tones", "", 26, WHITE, "Medium", 24, 0, 312, 34, "Center")
	for index, key in ipairs(KEYS) do
		local button = New("TextButton", pad, {
			Name = "CallKey_" .. key[1], Size = UDim2.new(0, 70, 0, 70), Position = UDim2.new(0, 49 + (index - 1) % 3 * 96, 0, 44 + (index - 1) // 3 * 82), BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.84, Text = "", AutoButtonColor = false, ZIndex = 84,
		})
		Round(button)
		Pressable(button, button)
		Text(button, "Digit", key[1], 28, WHITE, "Medium", 0, key[2] == "" and 0 or 8, 70, key[2] == "" and 70 or 34, "Center")
		Text(button, "Under", key[2], 10, FAINT, "Medium", 0, 44, 70, 14, "Center")
		OnClick(button, function()
			if Call.Now then
				Call.Now.Tones = string.sub(Call.Now.Tones .. key[1], -18)
				tones.Text = Call.Now.Tones
				KeySound(key[1])
			end
		end)
	end

	local lit = {}
	for index, item in ipairs({ { "Record", "c_record" }, { "Hold", "c_hold" }, { "Add call", "c_add" }, { "Mute", "c_mute", "c_mute_on" }, { "Dialpad", "c_dialpad" }, { "Speaker", "c_speaker", "c_speaker_on" } }) do
		local id = item[1]
		local button = New("TextButton", buttons, {
			Name = "Call_" .. id, Size = UDim2.new(0, 104, 0, 96), Position = UDim2.new(0, 24 + (index - 1) % 3 * 104, 0, (index - 1) // 3 * 112), BackgroundTransparency = 1, Text = "",
			AutoButtonColor = false, ZIndex = 83,
		})
		local round = New("Frame", button, { Name = "Face", Size = UDim2.new(0, 66, 0, 66), Position = UDim2.new(0, 19, 0, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.84, ZIndex = 84 })
		Round(round)
		Pressable(button, round)
		local picture = Icon(round, item[2], 30, 18, 18)
		Text(button, "Label", id, 12, WHITE, "Regular", 0, 72, 104, 16, "Center")
		local spring = Spring.new(0, Motion.Switch, function(p)
			p = math.clamp(p, 0, 1)
			round.BackgroundTransparency = Lerp(0.84, 0, p)
			picture.Image = Asset("Apps_v6/" .. (p > 0.5 and item[3] or item[2]) .. ".png")
			picture.ImageColor3 = item[3] and WHITE or WHITE:Lerp(RGB(0, 0, 0), p)
		end)
		lit[id] = spring
		OnClick(button, function()
			local now = Call.Now
			if not now or now.Ended then
				return
			elseif id == "Dialpad" then
				padSpring:SetTarget(1)
			elseif id == "Add call" then
				Toast("One call at a time on this phone")
			else
				now.On[id] = not now.On[id]
				spring:SetTarget(now.On[id] and 1 or 0)
				if id == "Hold" then -- the time stands still while it waits
					if now.On.Hold then
						now.HeldAt = os.clock()
					else
						now.Answers = now.Answers + os.clock() - now.HeldAt
					end
				end
			end
		end)
	end
	local stop = New("ImageButton", screen, {
		Name = "EndCall", Size = UDim2.new(0, 70, 0, 70), Position = UDim2.new(0, 145, 0, TALL - 114), BackgroundTransparency = 1, AutoButtonColor = false, Image = Asset("Apps_v6/c_reject.png"), ZIndex = 85,
	})
	Pressable(stop, stop)
	OnClick(stop, Call.End)

	local dark
	local spring = Spring.new(0, Motion.CallScreen, function(p)
		screen.Position = UDim2.new(0, 0, 1 - math.clamp(p, 0, 1), 0)
		screen.Visible = p > 0.002
		if dark ~= (p > 0.9) then -- the clock and the battery turn white with it
			dark = p > 0.9
			SetAppTheme(dark or book.IsDark, dark and RGB(12, 14, 18) or book.Look.Back)
		end
	end)
	local shownCall
	local function Status()
		local now = Call.Now
		if now then
			local seconds = now.On.Hold and math.floor(now.HeldAt - now.Answers) or Call.Seconds()
			status.Text = now.Ended and "Call ended" or now.On.Hold and "On hold" or seconds < 0 and "Calling..." or string.format("%02d:%02d", seconds // 60, seconds % 60)
		end
	end
	local function Show()
		local now = Call.Now
		if now and now ~= shownCall then
			shownCall = now
			name.Text, number.Text, tones.Text = now.Name, now.Name == now.Number and "Unknown number" or now.Number, now.Tones
			if face then face:Destroy() end
			face = Face(screen, now.Person, 70, 145, 90)
			for id, one in pairs(lit) do
				one:SnapTo(now.On[id] and 1 or 0)
			end
			padSpring:SnapTo(0)
		end
		spring:SetTarget(now and 1 or 0)
		Status()
	end
	EveryFrame(Status)
	AddJob(Call.Views, Show)
	Show()
	if Call.Now then
		spring:SnapTo(1)
	end
	function book.ThemeAgain() -- after a change of dark mode
		dark = nil
		spring:SnapTo(spring.Value)
		spring:SetTarget(Call.Now and 1 or 0)
	end
	return function() -- back: closes the pad, otherwise the app goes home and the call goes on
		if padSpring.Target == 1 then
			padSpring:SetTarget(0)
			return true
		end
		return false
	end
end

Views["Phone"] = function()
	local book, panelSpring
	local typed = ""

	local function CallRow(page, look, y, call, count)
		local person = Person(call.Number)
		local row = Plain(page.List, "Row_" .. count, 0, y, 360, 70, look, function() Call.Dial(call.Number) end)
		Text(row, "Name", (person and person.Name or call.Number) .. (call.Times > 1 and " (" .. call.Times .. ")" or ""), 16, look.Text, "Medium", 24, 13, 200, 22)
		Icon(row, "p_out", 14, 24, 39, look.Second)
		Text(row, "Note", (person and person.Number or "Unknown") .. "  ·  " .. HowLong(call), 13, look.Second, "Regular", 42, 37, 200, 18)
		Text(row, "Time", When(call.At), 13, look.Second, "Regular", 220, 0, 88, 70, "Right")
		local detail = Plain(row, "Detail", 314, 15, 40, 40, look, function() book.Push("Person", { Number = call.Number }) end)
		Round(detail)
		Icon(detail, "p_detail", 24, 8, 8, look.Second)
	end
	local function PersonRow(page, look, y, person)
		local row = Plain(page.List, "Person_" .. person.Name, 0, y, 360, 60, look, function()
			if page.Id == "Contacts" then
				book.Push("Person", { Number = person.Number })
			else
				Call.Dial(person.Number)
			end
		end)
		Face(row, person, 40, 16, 10)
		Text(row, "Name", person.Name, 16, look.Text, "Medium", 68, page.Id == "Contacts" and 0 or 9, 240, page.Id == "Contacts" and 60 or 22)
		if page.Id ~= "Contacts" then
			Text(row, "Note", person.Number, 13, look.Second, "Regular", 68, 32, 240, 18)
		end
	end

	-- Under the pad: the calls, or whom the typed digits fit
	local function FillList(page, look, top, lines) -- lines: what the last call made
		Undo(lines)
		local before = Scope
		Scope = lines
		local holder = { List = New("Frame", page.List, { Name = "Lines", Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, ZIndex = 38 }), Id = page.Id }
		Keep(holder.List)
		local y, count = top, 0
		local wanted = Digits(typed)
		if wanted ~= "" then
			for _, person in ipairs(PEOPLE) do
				if string.find(Digits(person.Number), wanted, 1, true) then
					PersonRow(holder, look, y, person)
					y, count = y + 60, count + 1
				end
			end
		else
			local lines = {}
			for _, call in ipairs(State:Get("Phone.Calls")) do
				local last = lines[#lines]
				if last and last.Number == call.Number then
					last.Times = last.Times + 1
				else
					table.insert(lines, { Number = call.Number, At = call.At, Long = call.Long, Times = 1 })
				end
			end
			for index, call in ipairs(lines) do
				CallRow(holder, look, y, call, index)
				y, count = y + 70, count + 1
			end
		end
		if count == 0 then
			Text(holder.List, "Empty", wanted == "" and "No calls yet" or "No contacts", 15, look.Second, "Medium", 0, top + 60, 360, 22, "Center")
		end
		page.List.CanvasSize = UDim2.new(0, 0, 0, y + 400) -- the last ones can be moved above the pad
		Scope = before
	end

	local function DialPanel(page, look, changed)
		local HIGH = 390
		local panel = New("Frame", page.Frame, {
			Name = "DialPanel", Size = UDim2.new(1, 0, 0, HIGH + 60), BackgroundColor3 = book.IsDark and RGB(18, 18, 18) or RGB(248, 249, 250), Active = true, ZIndex = 52,
		})
		Round(panel, 24)
		Stroke(panel, look.Press, 1, 0.92)
		local handle = New("TextButton", panel, { Name = "PadHandle", Size = UDim2.new(1, 0, 0, 21), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 53 })
		Round(New("Frame", handle, { Name = "Bar", Size = UDim2.new(0, 36, 0, 4), Position = UDim2.new(0.5, -18, 0, 9), BackgroundColor3 = look.Pale, ZIndex = 54 }))
		local show = New("TextButton", page.Frame, {
			Name = "ShowPad", Size = UDim2.new(0, 56, 0, 56), Position = UDim2.new(0, 288, 0, book.Tall - 156), BackgroundColor3 = ACCENT, Text = "", AutoButtonColor = false, ZIndex = 51,
		})
		Round(show)
		Pressable(show, show)
		Icon(show, "c_dialpad", 28, 14, 14)
		local start = panelSpring and panelSpring.Target or 1
		panelSpring = Spring.new(start, Motion.DialPad, function(p) -- 1 = the pad is there, 0 = below the screen
			panel.Position = UDim2.new(0, 0, 0, book.Tall - HIGH * p)
			panel.Visible = p > 0.005
			show.Visible = p < 0.4
		end)
		panelSpring:SnapTo(start)
		OnClick(show, function() panelSpring:SetTarget(1) end)
		local from
		Drag(handle, {
			Begin = function() from = panelSpring:Catch() end,
			Move = function(delta) panelSpring:Hold(math.clamp(from - delta.Y / (HIGH * DP), 0, 1.03)) end,
			End = function(moved) panelSpring:Release(moved and (panelSpring:Aim(moved) > 0.5 and 1 or 0) or panelSpring.Target > 0.5 and 1 or 0, moved) end,
		})
		local pressedAt = 0
		local function Held() -- was the finger down for a while?
			return os.clock() - pressedAt > 0.5
		end
		local function Key(name, column, y, color)
			local button = New("TextButton", panel, {
				Name = name, Size = UDim2.new(0, 104, 0, 48), Position = UDim2.new(0, 16 + column * 112, 0, y), BackgroundColor3 = color, Text = "", AutoButtonColor = false, ZIndex = 53,
			})
			Round(button)
			Pressable(button, button)
			Drag(button, { Begin = function() pressedAt = os.clock() end })
			return button
		end
		for index, key in ipairs(KEYS) do
			local button = Key("Key_" .. key[1], (index - 1) % 3, 21 + (index - 1) // 3 * 58, look.Card)
			Text(button, "Digit", key[1], 26, look.Text, "Medium", 0, key[2] == "" and 0 or 3, 104, key[2] == "" and 48 or 30, "Center")
			Text(button, "Under", key[2], 10, look.Second, "Medium", 0, 32, 104, 12, "Center")
			OnClick(button, function()
				if #typed < 20 then
					typed = typed .. (key[1] == "0" and Held() and "+" or key[1])
					KeySound(key[1])
					changed()
				end
			end)
		end
		local hide = Key("HidePad", 0, 253, look.Card)
		hide.BackgroundTransparency = 1
		Icon(hide, "p_hide", 26, 39, 11, look.Text)
		OnClick(hide, function() panelSpring:SetTarget(0) end)
		local green = Key("CallButton", 1, 253, ACCENT)
		Icon(green, "p_call", 26, 39, 11)
		OnClick(green, function()
			local last = State:Get("Phone.Calls")[1]
			if typed ~= "" then
				local number = typed
				typed = ""
				changed()
				Call.Dial(number)
			elseif last then -- like on a real phone: first it brings the last number back
				typed = last.Number
				changed()
			else
				Toast("Type a number first")
			end
		end)
		local delete = Key("DeleteDigit", 2, 253, look.Card)
		delete.BackgroundTransparency = 1
		local picture = Icon(delete, "p_delete", 26, 39, 11, look.Text)
		OnClick(delete, function()
			typed = Held() and "" or string.sub(typed, 1, -2)
			changed()
		end)
		return picture
	end

	book = Book("Phone", {
		Phone = { Title = "Phone", Draw = function(page, look, y)
			local number = Text(page.Frame, "Typed", "", 32, look.Text, "Medium", 24, 96, 312, 48, "Center")
			number.ZIndex, number.TextTruncate, number.TextScaled = 46, Enum.TextTruncate.None, false
			local picture
			local lines = {}
			local function Changed()
				number.Text, page.Title.Visible = typed, typed == ""
				number.TextSize = #typed > 14 and 24 or 32
				picture.ImageTransparency = typed == "" and 0.7 or 0
				page.List.CanvasPosition = Vector2.new(0, 0)
				FillList(page, look, y, lines)
			end
			picture = DialPanel(page, look, Changed)
			Changed()
			State:Bind("Phone.Calls", function() FillList(page, look, y, lines) end)
			Keep(function() Undo(lines) end)
			return y + 640
		end },
		Contacts = { Title = "Contacts", Draw = function(page, look, y)
			local own = New("Frame", page.List, { Name = "Me", Size = UDim2.new(0, 328, 0, 76), Position = UDim2.new(0, 16, 0, y), BackgroundColor3 = look.Card, ZIndex = 39 })
			Round(own, 16)
			Round(New("ImageLabel", own, {
				Name = "Face", Size = UDim2.new(0, 48, 0, 48), Position = UDim2.new(0, 16, 0, 14), BackgroundColor3 = look.Off, ZIndex = 40,
				Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150",
			}))
			Text(own, "Name", LocalPlayer.DisplayName, 16, look.Text, "Medium", 76, 16, 230, 22)
			Text(own, "Note", "My card", 13, look.Second, "Regular", 76, 40, 230, 18)
			y = y + 88
			local letter
			for _, person in ipairs(PEOPLE) do
				local first = string.sub(person.Name, 1, 1)
				if first ~= letter then
					letter = first
					Text(page.List, "Letter", letter, 14, look.Second, "Medium", 24, y, 100, 32)
					y = y + 32
				end
				PersonRow(page, look, y, person)
				y = y + 60
			end
			Text(page.List, "Count", #PEOPLE .. " contacts", 13, look.Second, "Regular", 0, y + 10, 360, 20, "Center")
			return y + 40
		end },
		Person = { Title = "Contact", Draw = function(page, look, y)
			local number = page.What.Number
			local person = Person(number)
			Face(page.List, person, 84, 138, y)
			Text(page.List, "Who", person and person.Name or number, 24, look.Text, "Medium", 24, y + 96, 312, 34, "Center")
			local card = New("Frame", page.List, { Name = "Card", Size = UDim2.new(0, 328, 0, 68), Position = UDim2.new(0, 16, 0, y + 148), BackgroundColor3 = look.Card, ZIndex = 39 })
			Round(card, 16)
			Text(card, "Number", number, 16, look.Text, "Medium", 16, 13, 200, 22)
			Text(card, "Kind", person and "Mobile" or "Unknown number", 13, look.Second, "Regular", 16, 36, 200, 18)
			for index, action in ipairs({ { "CallThis", "p_ring", function() Call.Dial(number) end }, { "WriteThis", "p_sms", function() ApplicationsManager.OpenApp("Messages") end } }) do
				local button = New("TextButton", card, {
					Name = action[1], Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0, 324 - index * 52, 0, 14), BackgroundColor3 = index == 1 and ACCENT or look.Off, Text = "",
					AutoButtonColor = false, ZIndex = 40,
				})
				Round(button)
				Pressable(button, button)
				Icon(button, action[2], 22, 9, 9, index == 1 and WHITE or look.Text)
				OnClick(button, action[3])
			end
			y = y + 232
			Text(page.List, "Head", "Calls", 14, look.Second, "Medium", 32, y, 200, 28)
			y = y + 30
			local lines = New("Frame", page.List, { Name = "Lines", Size = UDim2.new(1, 0, 0, 0), Position = UDim2.new(0, 0, 0, y), BackgroundTransparency = 1, ZIndex = 39 })
			State:Bind("Phone.Calls", function(calls)
				lines:ClearAllChildren()
				local count = 0
				for _, call in ipairs(calls) do
					if Digits(call.Number) == Digits(number) and count < 20 then
						Icon(lines, "p_out", 16, 32, count * 52 + 18, look.Second)
						Text(lines, "When", (tonumber(os.date("%d", call.At))) .. " " .. MONTHS[tonumber(os.date("%m", call.At))] .. "  " .. os.date("%H:%M", call.At), 15, look.Text, "Medium", 58, count * 52, 190, 52)
						Text(lines, "Long", HowLong(call), 13, look.Second, "Regular", 220, count * 52, 108, 52, "Right")
						count = count + 1
					end
				end
				if count == 0 then
					Text(lines, "None", "No calls yet", 14, look.Second, "Regular", 32, 0, 296, 40)
				end
				page.List.CanvasSize = UDim2.new(0, 0, 0, y + count * 52 + 60)
			end)
			return y + 60
		end },
	}, { { "Phone", "Phone", "p_phone" }, { "Contacts", "Contacts", "p_contacts" } }, function(tab)
		if tab == "Phone" then
			panelSpring:SetTarget(panelSpring.Target == 1 and 0 or 1)
		end
	end)
	book.Accent = ACCENT
	book.Start("Phone")
	local InCall = CallScreen(book)
	book.OnTheme = book.ThemeAgain
	AppBack = function()
		return InCall() or not Call.Now and book.Pop()
	end
end
end

-----------------------------------------------------------------------
-- PHONE MANAGER. Its points are about this phone: every app that stays open in recent apps costs some, and so does a game that runs slowly.
-----------------------------------------------------------------------
do
local function FrameRate()
	local ok, rate = pcall(function() return math.round(1 / game:GetService("Stats").FrameTime) end)
	return ok and rate == rate and math.clamp(rate, 0, 999) or nil
end
local function Memory()
	local ok, used = pcall(function() return math.round(game:GetService("Stats"):GetTotalMemoryUsageMb()) end)
	return ok and used or nil
end
local function OpenApps()
	local names = {}
	for _, name in ipairs(ApplicationsManager.Recents.Names) do
		if name ~= "Phone Manager" then
			table.insert(names, name)
		end
	end
	return names
end
local function Points()
	local rate = FrameRate()
	return math.max(100 - math.min(#OpenApps() * 4, 32) - (rate and rate < 45 and 6 or 0), 0)
end

Views["Phone Manager"] = function()
	local book, Optimize
	local busy, done = true, nil -- busy: it is looking or cleaning
	local score = 0
	local function Settings(page)
		ApplicationsManager.SettingsPage = page
		ApplicationsManager.OpenApp("Settings")
	end
	local ACTIONS = {
		{ "Storage cleanup", "m_clear", "187 GB of 512 GB used", function() ApplicationsManager.OpenApp("My Files") end, Ink = true },
		{ "App management", "m_apps", "See and stop your apps", function() Settings("AppList") end, Ink = true },
		{ "Viruses & risks", "m_virus", "No risky apps", function() Toast("No risky apps") end, Ink = true },
		{ "Privacy", "m_privacy", "Password and permissions", function() Settings("Privacy") end },
		{ "System boost", "m_boost", "Boost your system", function() Optimize() end },
		{ "Battery", "m_battery", "", function() Settings("Battery") end }, { "Data usage", "m_data", "", function() Settings("Mobile") end },
		{ "Photo cleanup", "m_photo", "", function() ApplicationsManager.OpenApp("Photos") end }, { "App lock", "m_lock", "", function() Settings("Password") end },
		{ "Emergency SOS", "m_sos", "", function() Settings("Emergency") end },
	}

	local scoreSpring, turn
	local function DrawHome(page, look, y)
		local good, bad = book.IsDark and RGB(16, 40, 14) or RGB(235, 248, 226), book.IsDark and RGB(52, 28, 12) or RGB(249, 231, 222)
		page.Frame.BackgroundColor3, page.Top.BackgroundColor3 = WHITE, WHITE
		local shade, topShade = New("UIGradient", page.Frame, { Rotation = 90 }), New("UIGradient", page.Top, { Rotation = 90 })
		local ring = New("ImageLabel", page.List, {
			Name = "Ring", Size = UDim2.new(0, 260, 0, 260), Position = UDim2.new(0, 50, 0, y + 4), BackgroundTransparency = 1, Image = Asset("Apps_v6/r_snap.png"), ZIndex = 39,
		})
		local ringBad = New("ImageLabel", page.List, {
			Name = "RingBad", Size = ring.Size, Position = ring.Position, BackgroundTransparency = 1, Image = Asset("Apps_v6/r_bad.png"), ZIndex = 40,
		})
		local halo = New("ImageLabel", page.List, {
			Name = "Halo", Size = UDim2.new(0, 268, 0, 268), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 180, 0, y + 134), BackgroundTransparency = 1, Image = Asset("Apps_v6/r_halo.png"), ZIndex = 41,
		})
		local number = Text(page.List, "Score", "0", 48, RGB(26, 26, 26), "SemiBold", 110, y + 100, 140, 56, "Center")
		local unit = Text(page.List, "Points", "pts", 13, RGB(90, 90, 90), "Regular", 110, y + 154, 140, 18, "Center")
		number.ZIndex, unit.ZIndex = 42, 42
		local state = Text(page.List, "State", "", 16, look.Text, "Medium", 24, y + 276, 312, 24, "Center")
		local button = New("TextButton", page.List, {
			Name = "Optimize", Size = UDim2.new(0, 240, 0, 44), Position = UDim2.new(0, 60, 0, y + 320), BackgroundColor3 = ACCENT, Text = "", AutoButtonColor = false, ZIndex = 39,
		})
		Round(button)
		Pressable(button, button)
		Text(button, "Label", "Optimize", 16, WHITE, "Medium", 0, 0, 240, 44, "Center")
		OnClick(button, function() Optimize() end)

		-- all that depends on the points and on what it is doing
		function page.Paint(value)
			local ill = math.clamp((84 - value) / 8, 0, 1) -- green above, orange below about 80
			if busy == "looks" then
				ill = 0
			end
			ringBad.ImageTransparency, ring.ImageTransparency = 1 - ill, ill * 0.9
			local tint = good:Lerp(bad, ill)
			shade.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, tint), ColorSequenceKeypoint.new(0.45, look.Back), ColorSequenceKeypoint.new(1, look.Back) })
			topShade.Color = ColorSequence.new(tint, tint:Lerp(look.Back, page.Top.Size.Y.Offset / book.Tall / 0.45)) -- the same colours as the page behind it
			number.Text = tostring(math.round(value))
			halo.Visible = busy ~= false
			button.Visible = busy == false and score < 100
			button.BackgroundColor3 = ACCENT:Lerp(RGB(255, 119, 0), ill)
			state.Text = busy == "looks" and "Checking your phone" or busy and "Optimizing" or done and done .. (done == 1 and " item optimized" or " items optimized")
				or score >= 100 and "Your system is in optimal condition." or score >= 80 and "Your system is in good condition." or #OpenApps() .. " apps are still open"
		end
		page.Halo = halo
		y = y + 384
		local card = New("Frame", page.List, { Name = "Card", Size = UDim2.new(0, 328, 0, 5 * 68), Position = UDim2.new(0, 16, 0, y), BackgroundColor3 = look.Card, ZIndex = 39 })
		Round(card, 16)
		for index = 1, 5 do
			local action = ACTIONS[index]
			local row = Plain(card, "Tool_" .. action[1], 0, (index - 1) * 68, 328, 68, look, action[4])
			Round(row, 16)
			Icon(row, action[2], 28, 16, 20, action.Ink and look.Text or nil)
			Text(row, "Name", action[1], 16, look.Text, "Medium", 60, 13, 220, 22)
			Text(row, "Note", action[3], 13, look.Second, "Regular", 60, 36, 220, 18)
			New("ImageLabel", row, {
				Name = "Arrow", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, -34, 0.5, -12), BackgroundTransparency = 1, Image = Asset("Settings_v6/st_next.png"), ImageColor3 = look.Pale, ZIndex = row.ZIndex + 1,
			})
			if index < 5 then
				New("Frame", row, { Name = "Line", Size = UDim2.new(1, -76, 0, 1), Position = UDim2.new(0, 60, 1, -1), BackgroundColor3 = look.Line, ZIndex = row.ZIndex + 1 })
			end
		end
		page.Paint(scoreSpring and scoreSpring.Value or 0)
		return y + 5 * 68
	end

	local function DrawTools(page, look, y)
		-- how the phone runs, read from Roblox every second
		local card = New("Frame", page.List, { Name = "Now", Size = UDim2.new(0, 328, 0, 92), Position = UDim2.new(0, 16, 0, y), BackgroundColor3 = look.Card, ZIndex = 39 })
		Round(card, 20)
		local values = {}
		for index, name in ipairs({ "Frame rate", "Memory of the game", "Open apps" }) do
			values[index] = Text(card, "Value", "", 20, look.Text, "Medium", (index - 1) * 109, 20, 109, 28, "Center")
			Text(card, "Name", name, 11, look.Second, "Regular", (index - 1) * 109, 52, 109, 18, "Center")
		end
		EverySecond(function()
			local rate, used = FrameRate(), Memory()
			values[1].Text, values[2].Text, values[3].Text = rate and rate .. " FPS" or "?", used and (used >= 1024 and string.format("%.1f GB", used / 1024) or used .. " MB") or "?", tostring(#OpenApps())
		end)
		y = y + 108
		Text(page.List, "Head", "All tools", 14, look.Second, "Medium", 24, y, 200, 28)
		y = y + 32
		for index, action in ipairs(ACTIONS) do
			local tile = New("TextButton", page.List, {
				Name = "Tool_" .. action[1], Size = UDim2.new(0, 82, 0, 86), Position = UDim2.new(0, 16 + (index - 1) % 4 * 82, 0, y + (index - 1) // 4 * 94), BackgroundTransparency = 1, Text = "",
				AutoButtonColor = false, ZIndex = 39,
			})
			Pressable(tile, tile)
			local back = New("Frame", tile, { Name = "Back", Size = UDim2.new(0, 48, 0, 48), Position = UDim2.new(0, 17, 0, 0), BackgroundColor3 = look.Card, ZIndex = 40 })
			Round(back, 16)
			Icon(back, action[2], 26, 11, 11, action.Ink and look.Text or nil)
			local name = Text(tile, "Name", action[1], 11, look.Text, "Regular", 2, 53, 78, 28, "Center")
			name.TextWrapped, name.TextYAlignment = true, Enum.TextYAlignment.Top
			OnClick(tile, action[4])
		end
		return y + 3 * 94
	end

	book = Book("Phone Manager", {
		Home = { Title = "Phone Manager", Small = true, Draw = DrawHome },
		Tools = { Title = "Tools", Draw = DrawTools },
	}, { { "Home", "Home", "m_home" }, { "Tools", "Tools", "m_tools" } })
	book.Accent = ACCENT

	local function Paint(value)
		local page = book.Open[1]
		if page and page.Paint and page.Id == "Home" then
			page.Paint(value)
		end
	end
	scoreSpring = Spring.new(0, Motion.Score, Paint)
	local work = 0 -- goes up when something new begins, so that what waited before stops
	Keep(function() work = work + 1 end)
	local function Finish()
		busy, score = false, Points()
		scoreSpring:SetTarget(score)
		Paint(scoreSpring.Value)
	end
	function Optimize()
		if busy then
			return
		end
		if book.Open[1].Id ~= "Home" then
			book.Tab("Home")
		end
		work = work + 1
		local mine, names = work, OpenApps()
		busy, done = "cleans", #names
		Paint(scoreSpring.Value)
		task.spawn(function()
			task.wait(Motion.ScoreLooks * 0.5)
			for _, name in ipairs(names) do -- one after the other, and the points go up with each
				if mine ~= work then
					return
				end
				ApplicationsManager.Recents.Forget(name)
				scoreSpring:SetTarget(Points())
				task.wait(Motion.ScoreEach)
			end
			ApplicationsManager.Recents.Refresh()
			if mine == work then
				Finish()
			end
		end)
	end
	EveryFrame(function()
		local page = book.Open[1]
		if busy and page and page.Id == "Home" and page.Halo.Parent then
			page.Halo.Rotation = os.clock() * 220 % 360
		end
	end)
	busy = "looks"
	book.Start("Home")
	scoreSpring:SetTarget(Points())
	task.delay(Motion.ScoreLooks, function()
		if work == 0 then
			Finish()
		end
	end)
end
end
end
NewApps()
end

-----------------------------------------------------------------------
-- CHROME. With the helper on the PC it shows the real websites, see REAL WEBSITES. Without it the phone reads web pages by itself: Download gets a page, Read makes a list of blocks from it (text, pictures, code, ...)
-- and MakePage draws the blocks that are near the screen. Scripts and style sheets of a page are left out: that makes it quick.
-- GitHub's folders, files and releases have a reader of their own, and so has YouTube. While you read, a page is asked now and then whether something is new,
-- and only what changed is put in its place (see LIVE).
-----------------------------------------------------------------------
do
local TextService = game:GetService("TextService")
local BAR, BAR_TOP = 56, 40 -- [Chromium] height of the bar with the address, and where it starts: under the clock and the battery
local MOBILE = "Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36"
local DESKTOP = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36"

local Browser = {
	Tabs = {}, -- { Url, Title, History, AtHome = shows the new tab page, Loading, Progress, Error, Desktop, Reading }
	At = 1, -- the tab you see
	Page = nil, -- the living page of the tab you see, see MakePage. Each tab has its own as Tab.Page
	Living = {}, -- all living pages, the one you saw last is the last
	InPixels = true, -- how Roblox counts the place of a scrolled list, see Measure
	Cookies = {}, -- site -> name -> value. Only in memory: a file could be read by every other script
	Kept = {}, KeptSize = 0, -- files and pictures that were downloaded a moment ago
	Budget = 0.006, -- seconds of work per frame, changes with what the phone does
	Pictures = {}, -- files in Cache/Web
	Running = 0,
	Visit = 1, -- a new number is a browser without cookies
	Secret = 1, -- the same for incognito tabs
	Closed = {}, -- tabs you closed, for Recent tabs
	Engines = {
		{ "DuckDuckGo", "https://html.duckduckgo.com/html/?q=" }, { "Bing", "https://www.bing.com/search?q=" },
		{ "Brave", "https://search.brave.com/search?q=" }, { "Wikipedia", "https://en.wikipedia.org/w/index.php?search=" },
	},
	Sites = {
		{ "YouTube", "https://m.youtube.com/", RGB(255, 0, 51) }, { "Wikipedia", "https://en.wikipedia.org/wiki/Main_Page", RGB(99, 100, 102) }, { "Hacker News", "https://news.ycombinator.com/", RGB(255, 102, 0) },
		{ "Roblox", "https://en.wikipedia.org/wiki/Roblox", RGB(0, 120, 212) }, { "GitHub", "https://github.com/luau-lang/luau", RGB(36, 41, 47) },
		{ "MDN", "https://developer.mozilla.org/en-US/", RGB(21, 101, 192) }, { "Lua", "https://www.lua.org/", RGB(0, 0, 128) },
		{ "DuckDuckGo", "https://html.duckduckgo.com/html/", RGB(222, 88, 51) }, { "Example", "https://example.com/", RGB(52, 121, 78) },
	},
	Tell = nil, -- the open app listens here: Tell(what, tab, value)
}
ApplicationsManager.Browser = Browser

-- NETWORK -------------------------------------------------------------

-- Pages come from strangers. Without this rule their scripts could talk to your router, your PC and programs that run on it.
-- An executor follows redirects by itself, and a public name can lead anywhere, so this stops addresses, not every trick.
function Browser.IsPrivate(url)
	local scheme, host = string.match(string.lower(url), "^(%a+)://([^/?#\\]*)")
	if scheme ~= "http" and scheme ~= "https" then
		return true
	end
	host = string.match(host, "[^@]*$")
	host = string.gsub(host, ":%d*$", "")
	host = string.gsub(host, "%.+$", "")
	if string.find(host, "[%[%]%%:]") or not string.find(host, ".", 1, true) then -- IPv6, hidden letters, names of your own network
		return true
	end
	local ending = string.match(host, "[^.]*$")
	if table.find({ "localhost", "local", "internal", "lan", "home", "arpa", "intranet", "corp" }, ending) then
		return true
	end
	if string.match(ending, "^%d+$") or string.match(ending, "^0x%x*$") then -- a number: only a plain, public a.b.c.d is fine
		local parts = { string.match(host, "^(%d+)%.(%d+)%.(%d+)%.(%d+)$") }
		if #parts ~= 4 then
			return true
		end
		for index, part in ipairs(parts) do
			if #part > 1 and string.sub(part, 1, 1) == "0" or tonumber(part) > 255 then
				return true
			end
			parts[index] = tonumber(part)
		end
		local a, b = parts[1], parts[2]
		return a == 0 or a == 10 or a == 127 or a >= 224 or a == 169 and b == 254 or a == 172 and b >= 16 and b <= 31
			or a == 192 and b == 168 or a == 100 and b >= 64 and b <= 127
	end
	return false
end

-- Cookies of an answer. Headers has each name once, so the raw text is better where an executor has it.
local function CookieLines(answer)
	local lines = {}
	for line in string.gmatch(type(answer.RawHeaders) == "string" and answer.RawHeaders or "", "[^\r\n]+") do
		local name, value = string.match(line, "^([^:]+):%s*(.*)$")
		if name and string.lower(name) == "set-cookie" then
			table.insert(lines, value)
		end
	end
	if #lines == 0 then
		for name, value in pairs(type(answer.Headers) == "table" and answer.Headers or {}) do
			if string.lower(name) == "set-cookie" then
				for _, one in ipairs(type(value) == "table" and value or { value }) do
					table.insert(lines, tostring(one))
				end
			end
		end
	end
	return lines
end

-- Eight letters and digits that stand for a long text. Windows allows about 260 characters for the place of a file, and the executor
-- copies pictures into a folder whose own name takes most of them. In the game a name in here with more than 47 did not load.
function Browser.ShortName(text)
	local number = 5381
	for index = 1, #text do
		number = (number * 33 + string.byte(text, index)) % 4294967296
	end
	return string.format("%08x", number)
end

local function Tell(what, tab, value)
	if Browser.Tell then
		Guard(Browser.Tell, what, tab, value)
	end
end

local MakePage, NewHistory, Address, ForgetPictures
local function Reader() -- a function of its own, because Luau allows 200 names per function
-- One request. want = { Url, Method, Body, Accept, Tab, From, Keep = remember the answer for a while }
-- Returns { Url, Type, Body }, or nil and what went wrong.
local function Download(want)
	local url, method = want.Url, want.Method or "GET"
	if Browser.IsPrivate(url) then
		return nil, "The phone only opens public web pages, nothing on your computer or in your own network."
	end
	local kept = Browser.Kept[url]
	if want.Keep and kept and os.clock() - kept.At < 600 then
		return kept.Answer
	end
	local send = request or http_request or type(http) == "table" and http.request
	if type(send) ~= "function" then
		return nil, "This executor has no 'request', so it cannot open web pages."
	end
	local headers = {
		["User-Agent"] = want.Tab and want.Tab.Desktop and DESKTOP or MOBILE, ["Accept-Language"] = "en-US,en;q=0.9",
		Accept = want.Accept or "text/html,application/xhtml+xml,text/plain;q=0.9,*/*;q=0.8",
	}
	if want.Live then -- looks again: the site may answer that nothing is new
		headers["Cache-Control"], headers["If-None-Match"] = "no-cache", want.Live.Tag
	end
	if want.From and not Browser.IsPrivate(want.From) then
		headers.Referer = string.match(want.From, "^[^#]*")
	end
	if method == "POST" then
		headers["Content-Type"] = "application/x-www-form-urlencoded"
	end
	-- Cookies go back only to the very site they came from
	local who = want.Tab and want.Tab.Secret and "secret" .. Browser.Secret or "visit" .. Browser.Visit
	local site = who .. " " .. string.lower(string.match(url, "^%a+://[^/?#]*"))
	local cookies = Browser.Cookies[site]
	if cookies and next(cookies) then
		local list = {}
		for name, value in pairs(cookies) do
			table.insert(list, name .. "=" .. value)
		end
		headers.Cookie = table.concat(list, "; ") -- executors take them in one of these two ways
	else
		cookies = nil
	end

	while Browser.Running >= Motion.WebAtOnce do
		task.wait()
	end
	Browser.Running = Browser.Running + 1
	local done, answer
	task.spawn(function()
		local ok, result = pcall(send, { Url = url, Method = method, Headers = headers, Cookies = cookies, Body = method == "POST" and want.Body or nil })
		answer = ok and result or tostring(result)
		done = true
	end)
	local ends = os.clock() + Motion.WebPatience
	while not done and os.clock() < ends do
		task.wait()
	end
	Browser.Running = Browser.Running - 1
	if not done then
		return nil, "The site took too long to answer."
	elseif type(answer) ~= "table" or (tonumber(answer.StatusCode) or 0) == 0 then
		return nil, type(answer) == "string" and answer or "The site can't be reached."
	end
	local final = type(answer.Url) == "string" and answer.Url ~= "" and answer.Url or url
	if Browser.IsPrivate(final) then
		return nil, "The site wanted to send the phone into your own network."
	end
	for _, line in ipairs(CookieLines(answer)) do
		local name, value = string.match(line, "^%s*([^=;%s]+)=([^;]*)")
		if name then
			Browser.Cookies[site] = Browser.Cookies[site] or {}
			Browser.Cookies[site][name] = value
		end
	end
	local kind, tag = "", nil
	for name, value in pairs(type(answer.Headers) == "table" and answer.Headers or {}) do
		value = type(value) == "table" and tostring(value[1]) or tostring(value)
		if string.lower(name) == "content-type" then
			kind = string.lower(value)
		elseif string.lower(name) == "etag" then
			tag = value
		end
	end
	local result = { Tag = tag, Url = final, Status = tonumber(answer.StatusCode), Type = kind, Body = type(answer.Body) == "string" and answer.Body or "" }
	if want.Keep and result.Status == 200 then
		if Browser.KeptSize + #result.Body > Motion.WebKeeps then
			Browser.Kept, Browser.KeptSize = {}, 0
		end
		Browser.Kept[url] = { At = os.clock(), Answer = result }
		Browser.KeptSize = Browser.KeptSize + #result.Body
	end
	return result
end

function ForgetPictures()
	for path in pairs(Browser.Pictures) do
		pcall(delfile, path)
	end
	Browser.Pictures = {}
end

-- Width and height of a PNG or JPEG, the two kinds Roblox can show
local function PictureSize(data)
	local ok, width, height = pcall(function()
		if string.sub(data, 1, 4) == "\137PNG" then
			return string.unpack(">I4", data, 17), (string.unpack(">I4", data, 21))
		elseif string.sub(data, 1, 2) == "\255\216" then
			local at = 3
			while string.byte(data, at) == 0xFF do
				local kind = string.byte(data, at + 1)
				if kind >= 0xC0 and kind <= 0xC3 then
					return string.unpack(">I2", data, at + 7), (string.unpack(">I2", data, at + 5))
				end
				at = at + 2 + string.unpack(">I2", data, at + 2)
			end
		end
	end)
	if ok and width and height and width > 0 and height > 0 then
		return width, height
	end
end

-- ADDRESSES -------------------------------------------------------------

local function Encode(text)
	return (string.gsub(text, "[^%w%-_%.~]", function(letter) return string.format("%%%02X", string.byte(letter)) end))
end

-- The whole address of a link on the page base
local function Join(base, link)
	link = string.gsub(string.gsub(link, "^%s+", ""), "%s+$", "")
	link = string.gsub(string.gsub(link, "[\r\n\t]", ""), " ", "%%20")
	if string.find(link, "^%a[%w+.%-]*:") then
		return string.find(link, "^%a+://[^/?#]+[?#]") and string.gsub(link, "^(%a+://[^/?#]+)", "%1/") or string.find(link, "^%a+://[^/?#]+$") and link .. "/" or link
	end
	local scheme, host, path = string.match(base, "^(%a+)://([^/?#]*)([^?#]*)")
	if not scheme then
		return link
	elseif string.sub(link, 1, 2) == "//" then
		return scheme .. ":" .. link
	elseif link == "" or string.sub(link, 1, 1) == "#" then
		return string.match(base, "^[^#]*") .. link
	elseif string.sub(link, 1, 1) == "?" then
		return scheme .. "://" .. host .. (path == "" and "/" or path) .. link
	end
	local way, rest = string.match(link, "^([^?#]*)(.*)$")
	if string.sub(way, 1, 1) ~= "/" then
		way = (string.match(path, "^(.*/)") or "/") .. way
	end
	local parts = {}
	for part in string.gmatch(way, "[^/]+") do
		if part == ".." then
			table.remove(parts)
		elseif part ~= "." then
			table.insert(parts, part)
		end
	end
	local ends = (string.sub(way, -1) == "/" or string.find(way, "/%.%.?$")) and #parts > 0 and "/" or ""
	return scheme .. "://" .. host .. "/" .. table.concat(parts, "/") .. ends .. rest
end
Browser.Join = Join

local function SearchAddress()
	for _, engine in ipairs(Browser.Engines) do
		if engine[1] == State:Get("Chrome.Engine") then
			return engine[2]
		end
	end
	return Browser.Engines[1][2]
end

local function Whole(url) -- https://a.b?c is https://a.b/?c
	return (string.gsub(url, "^(%a[%w+.%-]*://[^/?#]+)([?#]?)", function(host, sign)
		return string.sub(url, #host + 1, #host + 1) ~= "/" and host .. "/" .. sign or nil
	end))
end

-- What was typed: an address, or words to search for
function Address(typed)
	typed = string.match(typed, "^%s*(.-)%s*$")
	if string.find(typed, "^%a[%w+.%-]*://") then
		return Whole(typed)
	elseif not string.find(typed, "%s") and (string.find(typed, "^[%w%-]+%.[%w%-.]+[:/?#]?") or string.find(typed, "^localhost") or string.find(typed, "^%[")) then
		return Whole("https://" .. typed)
	end
	return SearchAddress() .. Encode(typed)
end

-- READING A PAGE ----------------------------------------------------------
-- A page becomes a list of blocks, from top to bottom: { Kind = "text", "code", "picture", "input", "button", "row" or "line", ... }.
-- Its scripts and its style sheets are left out: that is what makes it quick. What only scripts can show is missing.

local ENTITIES = {
	amp = "&", lt = "<", gt = ">", quot = '"', apos = "'", nbsp = "\194\160", copy = "©", reg = "®", trade = "™", hellip = "…", mdash = "—", ndash = "–", minus = "−",
	lsquo = "‘", rsquo = "’", sbquo = "‚", ldquo = "“", rdquo = "”", laquo = "«", raquo = "»", lsaquo = "‹", rsaquo = "›", bull = "•", middot = "·", times = "×", divide = "÷",
	deg = "°", plusmn = "±", frac12 = "½", frac14 = "¼", sup2 = "²", sup3 = "³", micro = "µ", para = "¶", sect = "§", euro = "€", pound = "£", yen = "¥", cent = "¢",
	larr = "←", rarr = "→", uarr = "↑", darr = "↓", harr = "↔", eacute = "é", egrave = "è", agrave = "à", aacute = "á", ccedil = "ç", ouml = "ö", uuml = "ü", auml = "ä", szlig = "ß",
	Ouml = "Ö", Uuml = "Ü", Auml = "Ä", ntilde = "ñ", oacute = "ó", iacute = "í", aring = "å", oslash = "ø", ensp = " ", emsp = " ", thinsp = " ", zwnj = "", zwj = "", shy = "",
	hearts = "♥", check = "✓", star = "★", infin = "∞", ne = "≠", le = "≤", ge = "≥", pi = "π",
}
local function Decode(text)
	if not string.find(text, "&", 1, true) then
		return text
	end
	return (string.gsub(text, "&(#?)(%w+);", function(mark, name)
		if mark == "" then
			return ENTITIES[name]
		end
		local hex = string.match(name, "^[xX](%x+)$")
		local number = hex and tonumber(hex, 16) or tonumber(name)
		return number and number > 0 and number < 0x110000 and (number < 0xD800 or number > 0xDFFF) and utf8.char(number) or nil
	end))
end

local RICH = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }
local function Escape(text)
	return (string.gsub(text, "[&<>\"']", RICH))
end

local function Attributes(text)
	local found, at = {}, 1
	while true do
		local first, last, name = string.find(text, "([^%s=/>\"']+)", at)
		if not first then
			return found
		end
		at = last + 1
		local value = ""
		local _, equals = string.find(text, "^%s*=%s*", at)
		if equals then
			local quote = string.sub(text, equals + 1, equals + 1)
			if quote == '"' or quote == "'" then
				local close = string.find(text, quote, equals + 2, true) or #text + 1
				value, at = string.sub(text, equals + 2, close - 1), close + 1
			else
				_, last, value = string.find(text, "^([^%s>]*)", equals + 1)
				at = last + 1
			end
		end
		name = string.lower(name)
		found[name] = found[name] or Decode(value)
	end
end

local function Words(list)
	local set = {}
	for word in string.gmatch(list, "%S+") do
		set[word] = true
	end
	return set
end
local EMPTY = Words("area base br col embed hr img input link meta param source track wbr")
local RAW = Words("script style svg noscript template math iframe object canvas video audio title textarea select button pre") -- taken as one piece
local BLOCK = Words("address article aside blockquote body center dd details dialog div dl dt fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6 header html legend li main menu nav ol p "
	.. "section summary table tbody thead tfoot tr ul caption")
local SPACE = { p = 12, h1 = 18, h2 = 22, h3 = 18, h4 = 14, h5 = 12, h6 = 12, ul = 8, ol = 8, dl = 8, table = 12, blockquote = 12, li = 5, tr = 6, dt = 8, dd = 3, figure = 12, form = 10, article = 10, section = 6, main = 10 }
local HEADS = { h1 = 26, h2 = 21, h3 = 18, h4 = 16, h5 = 15, h6 = 14 }
local AWAY = { "sr-only", "visually-hidden", "visuallyhidden", "screen-reader", "mw-editsection", "mw-jump-link", "navbox", "noprint", "skip-link" } -- classes of things nobody shall see

-- Work goes in slices, so the phone stays fluent while a long page is read
local function Slice()
	local since = os.clock()
	return function()
		if os.clock() - since > Browser.Budget then
			task.wait()
			since = os.clock()
		end
	end
end

-- Html to { Title, Blocks, Anchors, Letters }. pictures: where the pictures without a whole address are, if that isn't base.
local function Read(html, base, pictures)
	if not utf8.len(html) then -- an old page in another alphabet: every byte is a letter
		html = string.gsub(html, "[\128-\255]", function(byte) return utf8.char(string.byte(byte)) end)
	end
	local low, rest = string.lower(html), Slice()
	local doc = { Title = "", Blocks = {}, Anchors = {}, Letters = 0, MainLetters = 0, Base = base }
	doc.Scripts = string.find(low, "<script", 1, true) ~= nil
	local blocks = doc.Blocks
	local stack = {} -- the open tags
	local bold, italic, mono, small, away, extra, main, quote = 0, 0, 0, 0, 0, 0, 0, 0
	local link, form, cells = nil, nil, 0 -- cells: how many table cells we are in
	local lists, head = {}, nil
	local rich, plain, length, links, space, bullet, gap = {}, {}, 0, {}, false, nil, 0

	local function Tagged(block) -- where a new block belongs
		block.Main, block.Extra = main > 0, extra > 0
		block.Gap, gap = math.max(block.Gap or 0, gap), 0
		block.Indent = math.min(#lists, 5) * 18 + quote * 14
		block.Quote = quote > 0
		table.insert(blocks, block)
		return block
	end
	local function Flush()
		while #plain > 0 and string.find(plain[#plain], "^[\n ]+$") do
			length = length - #table.remove(plain)
			table.remove(rich)
		end
		if length > 0 then
			local text = table.concat(plain)
			if string.find(text, "[^%s\194\160]") then
				doc.Letters = doc.Letters + #text
				if main > 0 and extra == 0 then
					doc.MainLetters = doc.MainLetters + #text
				end
				Tagged({ Kind = "text", Plain = text, Rich = table.concat(rich), Links = links, Size = head and HEADS[head] or small > 0 and 13 or 16, Bold = head ~= nil, Bullet = bullet })
				bullet = nil
			end
			rich, plain, length, links = {}, {}, 0, {}
		end
		space = false
	end
	local function Put(text)
		if away > 0 or text == "" then
			return
		end
		text = string.gsub(text, "[ \t\r\n\f]+", " ")
		if string.sub(text, 1, 1) == " " then
			space = true
			text = string.sub(text, 2)
		end
		if text == "" then
			return
		end
		local last = links[#links]
		if (space or link and last and last.Of ~= link and last.To == length) and length > 0 then
			if string.sub(plain[#plain], -1) ~= "\n" then
				text = " " .. text
			end
		end
		space = string.sub(text, -1) == " "
		if space then
			text = string.sub(text, 1, -2)
		end
		local styled = Escape(text)
		if bold > 0 and not head then styled = "<b>" .. styled .. "</b>" end
		if italic > 0 then styled = "<i>" .. styled .. "</i>" end
		if mono > 0 then styled = "<font face=\"RobotoMono\">" .. styled .. "</font>" end
		if link then
			styled = "<font color=\"#0B57D0\">" .. styled .. "</font>"
			local last = links[#links]
			if last and last.Of == link then
				last.To = length + #text
			else
				table.insert(links, { From = length + (string.sub(text, 1, 1) == " " and 2 or 1), To = length + #text, Url = link.Url, New = link.New, Of = link })
			end
		end
		table.insert(rich, styled)
		table.insert(plain, text)
		length = length + #text
	end
	local function Newline()
		if length > 0 and away == 0 and not (#plain > 1 and plain[#plain] == "\n" and plain[#plain - 1] == "\n") then
			table.insert(rich, "\n")
			table.insert(plain, "\n")
			length, space = length + 1, false
		end
	end
	local function Break(name)
		if cells > 0 and length < 80 and (name == "div" or name == "center") then
			space = length > 0 -- a small box in a table: what is in it stays on this line
			return
		end
		Flush()
		gap = math.max(gap, SPACE[name] or 0)
	end
	local function Bare(piece) -- the text of a piece of html
		return Decode((string.gsub(string.gsub(piece, "<[bB][rR]%s*/?>", "\n"), "<[^>]*>", "")))
	end
	local function Code(text)
		text = string.gsub(string.gsub(string.gsub(text, "\r\n?", "\n"), "^\n", ""), "%s+$", "")
		if away == 0 and text ~= "" then
			doc.Letters = doc.Letters + #text
			if main > 0 then
				doc.MainLetters = doc.MainLetters + #text
			end
			local strip = { X = 0 }
			for _, part in ipairs(Browser.CodeParts(text)) do
				gap = part.First == 1 and math.max(gap, 12) or 0
				Tagged({ Kind = "code", Plain = part.Text, Lines = part.Lines, Strip = strip })
				strip.Longest = math.max(strip.Longest or 0, part.Longest)
			end
			blocks[#blocks].Last, gap = true, 12
		end
	end
	local function Close(entry)
		local name = entry.Name
		if BLOCK[name] and away == 0 then
			Break(name)
		end
		if name == "li" then bullet = nil end
		if entry.Cell then cells = cells - 1 end
		if entry.Bold then bold = bold - 1 end
		if entry.Italic then italic = italic - 1 end
		if entry.Mono then mono = mono - 1 end
		if entry.Small then small = small - 1 end
		if entry.Away then away = away - 1 end
		if entry.Extra then extra = extra - 1 end
		if entry.Main then main = main - 1 end
		if entry.Quote then quote = quote - 1 end
		if entry.List then table.remove(lists) end
		if entry.Head then head = nil end
		if entry.Link then link = nil end
		if entry.Form then form = nil end
	end

	local at, size = 1, #html
	while at <= size do
		rest()
		local open = string.find(html, "<", at, true) or size + 1
		if open > at then
			Put(Decode(string.sub(html, at, open - 1)))
		end
		if open > size then
			break
		end
		local slash, name = string.match(low, "^(/?)([%a][%w:%-]*)", open + 1)
		if not name then
			if string.sub(html, open, open + 3) == "<!--" then
				local _, last = string.find(html, "-->", open + 4, true)
				at = (last or size) + 1
			elseif string.find(html, "^[!?/]", open + 1) then
				at = (string.find(html, ">", open, true) or size) + 1
			else
				Put("<") -- just a sign in the text
				at = open + 1
			end
			continue
		end
		-- the end of the tag: a > that is not inside quotes
		local from = open + 1 + #slash + #name
		local stop = from
		while true do
			local spot = string.find(html, "[\"'>]", stop)
			if not spot then
				stop = string.find(html, ">", from, true) or size
				break
			end
			local sign = string.sub(html, spot, spot)
			if sign == ">" then
				stop = spot
				break
			end
			local close = string.find(html, sign, spot + 1, true)
			if not close then
				stop = string.find(html, ">", from, true) or size
				break
			end
			stop = close + 1
		end
		at = stop + 1

		if slash == "/" then
			for index = #stack, math.max(#stack - 40, 1), -1 do
				if stack[index].Name == name then
					for last = #stack, index, -1 do
						Close(table.remove(stack))
					end
					break
				end
			end
			continue
		end

		local has = stop > from and Attributes(string.sub(html, from, stop - 1)) or {}
		if has.id and has.id ~= "" then
			doc.Anchors[has.id] = #blocks + 1
		elseif name == "a" and has.name then
			doc.Anchors[has.name] = #blocks + 1
		end
		local hides = has.hidden ~= nil or has["aria-hidden"] == "true" or has.style ~= nil and string.find(string.gsub(string.lower(has.style), "%s", ""), "display:none", 1, true) ~= nil
		if has.class and not hides then
			for _, class in ipairs(AWAY) do
				hides = hides or string.find(has.class, class, 1, true) ~= nil
			end
		end

		if RAW[name] then
			local first, last = string.find(low, "</" .. name, at, true)
			local inner = string.sub(html, at, (first or size + 1) - 1)
			at = last and (string.find(html, ">", last, true) or size) + 1 or size + 1
			if name == "title" then
				if doc.Title == "" and #stack < 4 then
					doc.Title = string.match(string.gsub(Decode(inner), "%s+", " "), "^%s*(.-)%s*$")
				end
			elseif hides or away > 0 then
				continue
			elseif name == "pre" then
				Flush()
				Code(Bare(inner))
			elseif name == "textarea" and form and has.name then
				Flush()
				Tagged({ Kind = "input", Form = form, Field = has.name, Value = Decode(inner), Hint = has.placeholder or "", Gap = 8 })
			elseif name == "select" and form and has.name then
				local chosen = string.match(inner, "<[^>]-%f[%w]selected%f[%W][^>]*>") or string.match(inner, "<[oO][pP][^>]*>") or ""
				table.insert(form.Fields, { has.name, Attributes(string.match(chosen, "^<%S+(.-)>$") or "").value or "" })
			elseif name == "button" and form and (has.type or "submit") == "submit" then
				local label = string.match(string.gsub(Bare(inner), "%s+", " "), "^%s*(.-)%s*$")
				Flush()
				Tagged({ Kind = "button", Form = form, Label = label ~= "" and label or has["aria-label"] or "Go", Field = has.name, Value = has.value or "", Gap = 8 })
			end
			continue
		end

		if name == "br" then
			Newline()
		elseif name == "hr" then
			Flush()
			if away == 0 then
				Tagged({ Kind = "line", Gap = 10 })
				gap = 10
			end
		elseif name == "base" and has.href then
			base = Join(base, has.href)
			doc.Base = base
		elseif name == "img" and away == 0 and not hides then
			local source = has.src or ""
			if source == "" or string.sub(source, 1, 5) == "data:" then
				source = has["data-src"] or has["data-original"] or string.match(has.srcset or has["data-srcset"] or "", "^%s*(%S+)") or ""
			end
			local width, height = tonumber(string.match(has.width or "", "^%d+")), tonumber(string.match(has.height or "", "^%d+"))
			local tiny = width and width <= 40 or height and height <= 24
			if source ~= "" and string.sub(source, 1, 5) ~= "data:" and not tiny then
				local url = Join(pictures or base, source)
				if string.find(string.lower(url), "%.svg") or string.find(url, "shields.io", 1, true) then -- Roblox can't draw those: their name instead
					if has.alt and has.alt ~= "" then
						Put(" " .. has.alt .. " ")
					end
				else
					Flush()
					Tagged({ Kind = "picture", Url = url, Width = width, Height = height, Alt = has.alt or "", Link = link, Gap = 8 })
					gap = 8
				end
			elseif tiny and link and has.alt then
				Put(has.alt)
			end
		elseif name == "input" and form and away == 0 then
			local kind = string.lower(has.type or "text")
			if kind == "hidden" or (kind == "checkbox" or kind == "radio") and has.checked then
				if has.name then
					table.insert(form.Fields, { has.name, has.value or (kind == "hidden" and "" or "on") })
				end
			elseif kind == "submit" or kind == "image" then
				if not hides then
					Flush()
					Tagged({ Kind = "button", Form = form, Label = has.value ~= "" and has.value or has.alt or "Go", Field = has.name, Value = has.value or "", Gap = 8 })
				end
			elseif kind == "password" then -- nobody shall type one here: everything goes through the executor
				Flush()
				Tagged({ Kind = "text", Plain = "The field for a password is left out.", Rich = "The field for a password is left out.", Links = {}, Size = 13, Gap = 8 })
			elseif not hides and table.find({ "text", "search", "email", "url", "tel", "number" }, kind) and has.name and not string.find(string.lower(has.name), "hidden", 1, true) then
				Flush()
				Tagged({ Kind = "input", Form = form, Field = has.name, Value = has.value or "", Hint = has.placeholder or has["aria-label"] or "", Gap = 8 })
			end
		elseif not EMPTY[name] then
			-- these end by themselves when the next one starts
			local ended = name == "li" and "li" or (name == "td" or name == "th") and "td th" or name == "tr" and "tr" or (name == "dt" or name == "dd") and "dt dd" or BLOCK[name] and "p" or name == "option" and "option"
			if ended then
				local set, edge = Words(ended), Words("ul ol dl table tr div section article main body")
				for index = #stack, math.max(#stack - 12, 1), -1 do
					if set[stack[index].Name] then
						for last = #stack, index, -1 do
							Close(table.remove(stack))
						end
						break
					elseif edge[stack[index].Name] and stack[index].Name ~= name then
						break
					end
				end
			end
			local entry = { Name = name }
			if has.src and (name == "include-fragment" or name == "turbo-frame" and has.loading == "lazy") then -- the site's scripts would fetch this part later
				if away == 0 and not hides and has.accept ~= "text/fragment+html" then
					Flush()
					Tagged({ Kind = "late", Url = Join(base, has.src), Base = base })
				end
				hides = true
			end
			if hides then entry.Away, away = true, away + 1 end
			if BLOCK[name] and away == 0 then
				Break(name)
			end
			if name == "td" or name == "th" then entry.Cell, cells = true, cells + 1 end
			if name == "b" or name == "strong" or name == "th" or name == "dt" or name == "summary" then entry.Bold, bold = true, bold + 1 end
			if name == "i" or name == "em" or name == "cite" then entry.Italic, italic = true, italic + 1 end
			if name == "code" or name == "kbd" or name == "samp" or name == "tt" then entry.Mono, mono = true, mono + 1 end
			if name == "small" or name == "figcaption" then entry.Small, small = true, small + 1 end
			if name == "nav" or name == "footer" or name == "aside" or name == "dialog" or has.role == "navigation" then entry.Extra, extra = true, extra + 1 end
			if name == "main" or name == "article" or has.role == "main" then entry.Main, main = true, main + 1 end
			if name == "blockquote" then entry.Quote, quote = true, quote + 1 end
			if name == "ul" or name == "ol" or name == "menu" then
				entry.List = true
				table.insert(lists, { Number = name == "ol" and (tonumber(has.start) or 1) or nil })
			elseif name == "li" and away == 0 then
				local list = lists[#lists]
				bullet = list and list.Number and list.Number .. "." or "•"
				if list and list.Number then
					list.Number = list.Number + 1
				end
			elseif HEADS[name] then
				entry.Head, head = true, name
			elseif name == "a" and has.href then
				entry.Link, link = true, { Url = Join(base, has.href), New = has.target == "_blank" }
			elseif name == "form" then
				entry.Form, form = true, { Url = Join(base, has.action or ""), Post = string.lower(has.method or "") == "post", Fields = {}, From = base }
			elseif (name == "td" or name == "th") and length > 0 and away == 0 and string.sub(plain[#plain], -1) ~= " " and string.sub(plain[#plain], -1) ~= "\n" then
				table.insert(rich, "  ")
				table.insert(plain, "  ")
				length, space = length + 2, false
			end
			if string.sub(html, stop - 1, stop - 1) == "/" and not BLOCK[name] and name ~= "a" then
				Close(entry) -- <x/>
			else
				table.insert(stack, entry)
			end
		end
	end
	Flush()
	return doc
end

-- Long text in pieces of some lines each: only the ones near the screen are drawn
function Browser.CodeParts(text)
	local parts, lines, longest, number, first = {}, {}, 0, 0, 1
	local function Done()
		if #lines > 0 then
			table.insert(parts, { Text = table.concat(lines, "\n"), Lines = #lines, Longest = longest, First = first })
			lines, longest, first = {}, 0, number + 1
		end
	end
	for line in string.gmatch(text .. "\n", "(.-)\n") do
		number = number + 1
		line = string.gsub(string.gsub(line, "\r$", ""), "\t", "    ")
		if #line > 2000 then -- a program squeezed into one line
			line = string.sub(line, 1, 2000) .. " …"
		end
		longest = math.max(longest, utf8.len(line) or #line)
		table.insert(lines, line)
		if #lines == 30 then
			Done()
		end
	end
	Done()
	return parts
end

-- MARKDOWN: the text files of GitHub, made into html ------------------------

local function MarkdownLine(text)
	local kept = {}
	local function Hold(html) -- finished pieces wait outside, so the rules below don't touch them
		table.insert(kept, html)
		return "\1" .. #kept .. "\2"
	end
	text = string.gsub(text, "`([^`]+)`", function(code) return Hold("<code>" .. Escape(code) .. "</code>") end)
	text = string.gsub(text, "\\([%p])", function(sign) return Hold(Escape(sign)) end)
	text = string.gsub(text, "!%[([^%]]*)%]%(<?([^%s%)>]+)>?[^%)]*%)", function(alt, url) return Hold('<img alt="' .. Escape(alt) .. '" src="' .. Escape(url) .. '">') end)
	text = string.gsub(text, "%[([^%]]*)%]%(<?([^%s%)>]+)>?[^%)]*%)", function(label, url) return Hold('<a href="' .. Escape(url) .. '">') .. label .. Hold("</a>") end)
	text = string.gsub(text, "<(https?://[^>%s]+)>", function(url) return Hold('<a href="' .. Escape(url) .. '">' .. Escape(url) .. "</a>") end)
	text = string.gsub(text, "<(/?%a[^>]*)>", function(tag) return Hold("<" .. tag .. ">") end)
	text = string.gsub(text, "%*%*(.-)%*%*", "<b>%1</b>")
	text = string.gsub(text, "__(.-)__", "<b>%1</b>")
	text = string.gsub(text, "%*([^%s%*][^%*]*)%*", "<i>%1</i>")
	text = string.gsub(text, "%f[%w_]_([^%s_][^_]*)_%f[^%w_]", "<i>%1</i>")
	for _ = 1, 3 do -- a kept piece may lie inside another one
		text = string.gsub(text, "\1(%d+)\2", function(number) return kept[tonumber(number)] end)
	end
	return text
end

local function Markdown(text)
	local out, waiting, fence, depth = {}, {}, nil, 0
	local function Done()
		if #waiting > 0 then
			table.insert(out, "<p>" .. MarkdownLine(table.concat(waiting, "\n")) .. "</p>")
			waiting = {}
		end
	end
	local function Lists(wanted, kind)
		while depth > wanted do
			table.insert(out, "</ul>")
			depth = depth - 1
		end
		while depth < wanted do
			table.insert(out, kind == "ol" and "<ol>" or "<ul>")
			depth = depth + 1
		end
	end
	for line in string.gmatch(string.gsub(text, "\r\n?", "\n") .. "\n", "(.-)\n") do
		local mark = string.match(line, "^%s*(```+)") or string.match(line, "^%s*(~~~+)")
		if fence then
			if mark and string.sub(mark, 1, 3) == fence then
				fence = nil
				table.insert(out, "</pre>")
			else
				table.insert(out, Escape(line) .. "\n")
			end
			continue
		elseif mark then
			Done()
			fence = string.sub(mark, 1, 3)
			table.insert(out, "<pre>")
			continue
		end
		local level, title = string.match(line, "^%s?%s?%s?(#+)%s+(.-)%s*#*%s*$")
		local room, item = string.match(line, "^(%s*)[%-%*%+]%s+(.*)$")
		local kind = "ul"
		if not item then
			room, item = string.match(line, "^(%s*)%d+[%.%)]%s+(.*)$")
			kind = "ol"
		end
		if string.find(line, "^%s*$") then
			Done()
		elseif level and #level <= 6 then
			Done()
			Lists(0)
			table.insert(out, "<h" .. #level .. ">" .. MarkdownLine(title) .. "</h" .. #level .. ">")
		elseif #waiting > 0 and depth == 0 and string.find(line, "^%s*[=%-][=%-]+%s*$") then
			local size = string.find(line, "=", 1, true) and "1" or "2"
			table.insert(out, "<h" .. size .. ">" .. MarkdownLine(table.concat(waiting, " ")) .. "</h" .. size .. ">")
			waiting = {}
		elseif string.find(string.gsub(line, "%s", ""), "^%-%-%-+$") or string.find(string.gsub(line, "%s", ""), "^%*%*%*+$") then
			Done()
			Lists(0)
			table.insert(out, "<hr>")
		elseif item then
			Done()
			Lists(math.min(#string.gsub(room, "\t", "    ") // 2 + 1, depth + 1, 5), kind)
			table.insert(out, "<li>")
			table.insert(waiting, (string.gsub(string.gsub(item, "^%[ %]", "☐"), "^%[[xX]%]", "☑")))
			table.insert(out, MarkdownLine(table.remove(waiting)))
		elseif string.find(line, "^%s*|") then
			Done()
			if not string.find(line, "^[%s|:%-]+$") then
				table.insert(out, "<div>" .. MarkdownLine((string.gsub(string.gsub(string.gsub(line, "^%s*|%s*", ""), "%s*|%s*$", ""), "%s*|%s*", "   "))) .. "</div>")
			end
		elseif string.find(line, "^%s*>") then
			Done()
			table.insert(out, "<blockquote>" .. MarkdownLine((string.gsub(line, "^%s*>%s?", ""))) .. "</blockquote>")
		elseif depth > 0 and #waiting == 0 and string.find(line, "^%s%s+%S") then
			table.insert(out, " " .. MarkdownLine(line)) -- the list item goes on
		else
			if depth > 0 and #waiting == 0 then
				Lists(0)
			end
			table.insert(waiting, line)
		end
	end
	Done()
	Lists(0)
	if fence then
		table.insert(out, "</pre>")
	end
	return table.concat(out)
end

-- GITHUB. Its pages are put together by scripts, but everything is in them as data, and files can be loaded alone: much faster.

local function LinkText(parts) -- a line of text with links: { { "text", url }, "text" }
	local block = { Kind = "text", Plain = "", Rich = "", Links = {}, Size = 16, Gap = 4, Main = true }
	for _, part in ipairs(parts) do
		local text, url = type(part) == "table" and part[1] or part, type(part) == "table" and part[2] or nil
		if url then
			table.insert(block.Links, { From = #block.Plain + 1, To = #block.Plain + #text, Url = url })
			block.Rich = block.Rich .. "<font color=\"#0B57D0\">" .. Escape(text) .. "</font>"
		else
			block.Rich = block.Rich .. Escape(text)
		end
		block.Plain = block.Plain .. text
	end
	return block
end

local function Way(owner, repo, ref, path) -- owner / repo / folder / file
	local home = "https://github.com/" .. owner .. "/" .. repo
	local parts, so_far = { { owner, "https://github.com/" .. owner }, " / ", { repo, home } }, ""
	local names = string.split(path, "/")
	for index, name in ipairs(names) do
		if name ~= "" then
			so_far = so_far .. "/" .. name
			table.insert(parts, " / ")
			table.insert(parts, index == #names and Browser.Plain(name) or { Browser.Plain(name), home .. "/tree/" .. ref .. so_far })
		end
	end
	return LinkText(parts)
end
function Browser.Plain(text) -- %20 as a space
	return (string.gsub(text, "%%(%x%x)", function(hex) return string.char(tonumber(hex, 16)) end))
end

local function Bytes(count)
	return count < 1024 and count .. " bytes" or count < 1048576 and string.format("%.1f KB", count / 1024) or string.format("%.1f MB", count / 1048576)
end

local function SaveFile(body, name)
	name = string.sub(string.gsub(name, "[^%w%-_%. ]", "_"), -80)
	local start, ending = string.match(name, "^(.+)(%.%w+)$")
	local path, number = "ColorOS17/Download/" .. name, 1
	local ok = pcall(function()
		if not isfolder("ColorOS17/Download") then
			makefolder("ColorOS17/Download")
		end
		while isfile(path) do
			number = number + 1
			path = "ColorOS17/Download/" .. (start or name) .. " (" .. number .. ")" .. (ending or "")
		end
		writefile(path, body)
	end)
	Toast(ok and "Saved " .. string.match(path, "[^/]+$") .. " in My Files" or "Your executor doesn't allow " .. (ending or "such") .. " files")
end

-- A file that is no web page: text with numbered lines, a picture, or a note that it can't be shown
local function ReadFile(answer, title)
	local doc = { Title = title, Blocks = {}, Anchors = {}, Letters = #answer.Body, MainLetters = 0, Base = answer.Url }
	local body = answer.Body
	if PictureSize(body) then
		table.insert(doc.Blocks, { Kind = "picture", Url = answer.Url, Alt = title, Gap = 8 })
		table.insert(doc.Blocks, { Kind = "button", Label = "Save in My Files", Gap = 12, Act = function() SaveFile(body, title) end })
	elseif string.find(string.sub(body, 1, 8000), "%z") or not utf8.len(string.sub(body, 1, 200)) and string.find(string.sub(body, 1, 200), "[\1-\8]") then
		table.insert(doc.Blocks, LinkText({ title .. " (" .. Bytes(#body) .. ") can't be shown here." }))
		table.insert(doc.Blocks, { Kind = "button", Label = "Save in My Files", Gap = 12, Act = function() SaveFile(body, title) end })
	else
		if string.find(answer.Type, "json", 1, true) and not string.find(body, "\n", 1, true) and #body < 200000 then
			body = string.gsub(string.gsub(body, "([{,%[])([\"{])", "%1\n%2"), "([}%]])([}%]])", "%1\n%2") -- one endless line is hard to read
		end
		local strip, parts = { X = 0, Longest = 0 }, Browser.CodeParts((string.gsub(body, "%s+$", "")))
		for index, part in ipairs(parts) do
			strip.Longest = math.max(strip.Longest, part.Longest)
			table.insert(doc.Blocks, { Kind = "code", Plain = part.Text, Lines = part.Lines, From = part.First, Strip = strip, Gap = index == 1 and 8 or 0, Last = index == #parts })
		end
		strip.Digits = #tostring(#parts * 30)
		if #parts == 0 then
			table.insert(doc.Blocks, LinkText({ "This file is empty." }))
		end
	end
	return doc
end

local function GitHubPage(answer, owner, repo)
	local first, last = string.find(answer.Body, 'data-target="react-app.embeddedData">', 1, true)
	local stop = last and string.find(answer.Body, "</script>", last, true)
	local ok, data = pcall(function() return HttpService:JSONDecode(string.sub(answer.Body, last + 1, stop - 1)) end)
	local payload = ok and type(data) == "table" and type(data.payload) == "table" and data.payload or {}
	local route = payload.codeViewRepoRoute or payload.codeViewTreeRoute or payload
	local items = type(route) == "table" and type(route.tree) == "table" and route.tree.items
	if not first or type(items) ~= "table" then
		return nil
	end
	local ref = type(route.refInfo) == "table" and route.refInfo.name or "HEAD"
	local path = type(route.path) == "string" and route.path ~= "/" and route.path or ""
	local home = "https://github.com/" .. owner .. "/" .. repo
	local doc = { Title = path == "" and owner .. "/" .. repo or path .. " · " .. owner .. "/" .. repo, Blocks = {}, Anchors = {}, Letters = 1000, MainLetters = 0, Base = answer.Url }
	table.insert(doc.Blocks, Way(owner, repo, ref, path))
	local overview = type(route.overview) == "table" and route.overview or {}
	local about = type(overview.sidebarAboutData) == "table" and overview.sidebarAboutData or {}
	if type(about.description) == "string" and about.description ~= "" then
		table.insert(doc.Blocks, LinkText({ about.description }))
	end
	if path == "" then
		local count = tonumber(about.stargazerCount)
		local note = LinkText({ "Branch " .. ref .. (count and "   ★ " .. count or "") .. "   ", { "Releases", home .. "/releases" }, "   ", { "Issues", home .. "/issues" } })
		note.Size = 14
		table.insert(doc.Blocks, note)
	end
	local rows = {}
	if path ~= "" then
		table.insert(rows, { Name = "..", Folder = true, Url = home .. (string.find(path, "/") and "/tree/" .. ref .. "/" .. string.match(path, "^(.*)/") or "") })
	end
	for _, item in ipairs(items) do
		if type(item) == "table" and type(item.name) == "string" and type(item.path) == "string" then
			local folder = item.contentType == "directory"
			table.insert(rows, { Name = item.name, Folder = folder, Url = home .. (folder and "/tree/" or "/blob/") .. ref .. "/" .. string.gsub(item.path, "[^%w%-_%.~/]", function(letter)
				return string.format("%%%02X", string.byte(letter))
			end) })
		end
	end
	for index, row in ipairs(rows) do
		table.insert(doc.Blocks, { Kind = "row", Plain = row.Name, Folder = row.Folder, Url = row.Url, Gap = index == 1 and 12 or 0, First = index == 1, Last = index == #rows })
	end
	local readme = type(overview.overviewFiles) == "table" and overview.overviewFiles[1] or type(route.tree.readme) == "table" and route.tree.readme
	if type(readme) == "table" and type(readme.richText) == "string" then
		local text = Read(readme.richText, home .. "/blob/" .. ref .. "/" .. (path ~= "" and path .. "/" or ""))
		local title = LinkText({ readme.displayName or "README" })
		title.Size, title.Bold, title.Gap = 16, true, 20
		table.insert(doc.Blocks, title)
		for id, spot in pairs(text.Anchors) do
			doc.Anchors[string.gsub(id, "^user%-content%-", "")] = spot + #doc.Blocks
		end
		for _, block in ipairs(text.Blocks) do
			table.insert(doc.Blocks, block)
		end
	end
	return doc
end

-- The files of a release, which GitHub sends separately
local function GitHubAssets(answer)
	local rows = {}
	for item in string.gmatch(answer.Body, "<li.-</li>") do
		local link, name = string.match(item, "<a[^>]-href=\"([^\"]+)\"[^>]*>(.-)</a>")
		if link and not string.find(link, "attestations", 1, true) then
			name = string.match(string.gsub(Decode((string.gsub(name, "<[^>]*>", ""))), "%s+", " "), "^%s*(.-)%s*$")
			table.insert(rows, { Kind = "row", Plain = name, Note = string.match(item, ">%s*([%d%.]+ [KMG]?i?[Bb]%a*)%s*<") or "", Picture = string.find(name, "%.js") and "t_js" or "t_zip", Url = Join("https://github.com/", Decode(link)), Gap = 0 })
		end
	end
	if rows[1] then
		rows[1].First, rows[#rows].Last = true, true
	end
	return rows
end
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }

local function GitHubReleases(answer, owner, repo)
	local body, home = answer.Body, "https://github.com/" .. owner .. "/" .. repo
	local doc = { Title = "Releases · " .. owner .. "/" .. repo, Blocks = {}, Anchors = {}, Letters = 1000, MainLetters = 0, Base = answer.Url }
	local function Add(block)
		table.insert(doc.Blocks, block)
		return block
	end
	Add(LinkText({ { owner, "https://github.com/" .. owner }, " / ", { repo, home }, " / ", { "Releases", home .. "/releases" } }))
	local at, count = 1, 0
	while true do
		local spot, last, tag = string.find(body, "releases/expanded_assets/([^\"?]+)\"", at)
		if not spot then
			break
		end
		local piece = string.sub(body, at, spot)
		at, count = last, count + 1
		local title = string.match(piece, "<a href=\"[^\"]*/releases/tag/[^\"]*\"[^>]*Link%-%-primary[^>]*>(.-)</a>") or string.match(piece, "<h1[^>]*d%-inline[^>]*>(.-)</h1>") or Browser.Plain(tag)
		title = string.match(string.gsub(Decode((string.gsub(title, "<[^>]*>", ""))), "%s+", " "), "^%s*(.-)%s*$")
		if count > 1 then
			Add({ Kind = "line", Gap = 24 })
		end
		doc.Anchors["release-" .. tag] = #doc.Blocks + 1
		local name = Add(LinkText({ { title, home .. "/releases/tag/" .. tag } }))
		name.Size, name.Bold, name.Gap = 22, true, 14
		local year, month, day = string.match(piece, "<relative%-time[^>]-datetime=\"(%d+)-(%d+)-(%d+)")
		local note = LinkText({ (string.find(piece, ">%s*Latest%s*<") and "Latest  ·  " or string.find(piece, ">%s*Pre%-release%s*<") and "Pre-release  ·  " or "")
			.. (year and tonumber(day) .. " " .. (MONTHS[tonumber(month)] or "") .. " " .. year or Browser.Plain(tag)) })
		note.Size = 13
		Add(note)
		-- the notes: from their box to its end
		local from, inside = string.find(piece, "<div[^>]-markdown%-body[^>]*>")
		if from then
			local deep, stop = 1, inside + 1
			while deep > 0 do
				local tagAt, tagEnd, slash = string.find(piece, "<(/?)div%f[%A]", stop)
				if not tagAt then
					stop = #piece + 1
					break
				end
				deep, stop = deep + (slash == "/" and -1 or 1), deep == 1 and slash == "/" and tagAt or tagEnd + 1
			end
			for _, block in ipairs(Read(string.sub(piece, inside + 1, stop - 1), home .. "/releases/").Blocks) do
				Add(block)
			end
		end
		local head = Add(LinkText({ "Assets" }))
		head.Bold, head.Gap = true, 16
		Add({ Kind = "late", Url = home .. "/releases/expanded_assets/" .. tag, Make = GitHubAssets, Gap = 4 })
	end
	if count == 0 then
		return nil
	end
	local newer, older
	for link in string.gmatch(body, "<a[^>]*>") do
		local has = string.find(link, "rel=\"", 1, true) and Attributes(string.sub(link, 3, -2)) or {}
		if has.href and has.rel == "next" then
			older = Join(home, has.href)
		elseif has.href and has.rel == "prev" then
			newer = Join(home, has.href)
		end
	end
	if newer or older then
		Add({ Kind = "line", Gap = 24 })
		Add(LinkText(newer and older and { { "Newer releases", newer }, "          ", { "Older releases", older } } or { newer and { "Newer releases", newer } or { "Older releases", older } })).Gap = 14
	end
	return doc
end

local function GitHubFile(tab, url, owner, repo, rest, live)
	local clean = string.match(rest, "^[^?#]*")
	local raw = "https://raw.githubusercontent.com/" .. owner .. "/" .. repo .. "/" .. clean
	local answer = Download({ Url = raw, Tab = tab, Keep = not live, Live = live })
	if answer and answer.Status == 304 then
		return "same"
	elseif not answer or answer.Status ~= 200 then
		return nil -- then the page itself, maybe it says why
	end
	local ref, path = string.match(clean, "^([^/]+)/(.*)$")
	local name = Browser.Plain(string.match(clean, "[^/]*$"))
	local title = name .. " · " .. owner .. "/" .. repo
	local isText = string.find(string.lower(name), "%.md$") or string.find(string.lower(name), "%.markdown$")
	local whole = "https://github.com/" .. owner .. "/" .. repo .. "/blob/" .. clean
	local head, doc = { Way(owner, repo, ref, path) }, nil
	local _, breaks = string.gsub(answer.Body, "\n", "")
	local note = LinkText({ breaks + 1 .. " lines · " .. Bytes(#answer.Body) })
	if isText and not string.find(rest, "plain=1", 1, true) then
		doc = Read(Markdown(answer.Body), whole, raw)
		doc.Title = title
		note = LinkText({ Bytes(#answer.Body) .. "   ", { "View code", whole .. "?plain=1" } })
	else
		doc = ReadFile(answer, title)
		if isText then
			note = LinkText({ breaks + 1 .. " lines   ", { "View as page", whole } })
		elseif #doc.Blocks > 0 and doc.Blocks[1].Kind ~= "code" then
			note = LinkText({ Bytes(#answer.Body) })
		end
	end
	note.Size = 13
	table.insert(head, note)
	table.move(doc.Blocks, 1, #doc.Blocks, #head + 1, head)
	for id, spot in pairs(doc.Anchors) do
		doc.Anchors[id] = spot + 2
	end
	doc.Blocks, doc.Tag = head, answer.Tag
	return doc
end

-- YOUTUBE without the helper. Scripts put its pages together, but what they show is in the page as data: search, channels, lists, and
-- everything about a video. The video itself is only given to a real browser, so playing needs the helper.
local YouTube = { Home = "https://m.youtube.com/" }
do
	local function At(node, ...) -- node.a.b.c, or nil: what is in there comes from outside
		for _, key in ipairs({ ... }) do
			if type(node) ~= "table" then
				return nil
			end
			node = node[key]
		end
		return node
	end
	local function Say(value) -- YouTube writes a text in four ways
		local text = type(value) == "table" and (value.simpleText or value.content) or value
		if type(text) == "string" then
			return text
		end
		local parts = {}
		for _, run in ipairs(type(At(value, "runs")) == "table" and value.runs or {}) do
			table.insert(parts, type(At(run, "text")) == "string" and run.text or "")
		end
		return table.concat(parts)
	end
	local function Together(...) -- "a · b · c" without the empty ones
		local parts = {}
		for _, part in ipairs({ ... }) do
			if part ~= "" then
				table.insert(parts, part)
			end
		end
		return table.concat(parts, " · ")
	end
	local function Find(node, name) -- the first thing with this name, however deep
		if type(node) ~= "table" then
			return nil
		elseif node[name] ~= nil then
			return node[name]
		end
		for _, child in pairs(node) do
			local found = Find(child, name)
			if found ~= nil then
				return found
			end
		end
		return nil
	end

	-- The address the phone really asks for, or nil if it isn't YouTube
	function YouTube.Address(url)
		local host, rest = string.match(url, "^https?://([^/?#]+)([^#]*)")
		host = string.lower(host or "")
		local id = host == "youtu.be" and string.match(rest, "^/([%w_%-]+)") or string.match(rest or "", "^/shorts/([%w_%-]+)")
		if host ~= "youtu.be" and host ~= "youtube.com" and host ~= "www.youtube.com" and host ~= "m.youtube.com" then
			return nil
		end
		return "https://m.youtube.com" .. (id and "/watch?v=" .. id or string.sub(rest, 1, 1) == "/" and rest or "/" .. rest)
	end

	-- The data is a text for a script: '\x7b\x22a\x22...'
	local SIGNS = {}
	for byte = 0, 255 do
		SIGNS[string.format("%02x", byte)], SIGNS[string.format("%02X", byte)] = string.char(byte), string.char(byte)
	end
	local function Data(body)
		local _, from = string.find(body, "ytInitialData = '", 1, true)
		local stop = from and string.find(body, "';", from + 1, true)
		if not stop then
			return nil
		end
		local text = string.gsub(string.sub(body, from + 1, stop - 1), "\\\\", "\1") -- a real \ waits as \1, so it isn't taken for the start of a sign
		text = string.gsub(text, "\\x(%x%x)", SIGNS)
		text = string.gsub(string.gsub(text, "\\(['/])", "%1"), "\1", "\\")
		local ok, data = pcall(function() return HttpService:JSONDecode(text) end)
		return ok and type(data) == "table" and data or nil
	end

	local function Video(id, title, note, badge, pictures, live)
		if type(id) ~= "string" or not string.match(id, "^[%w_%-]+$") or title == "" then
			return nil
		end
		local picture = "https://i.ytimg.com/vi/" .. id .. "/mqdefault.jpg"
		for _, one in ipairs(type(pictures) == "table" and pictures or {}) do
			local url, w, h = At(one, "url"), tonumber(At(one, "width")), tonumber(At(one, "height"))
			if type(url) == "string" and w and h and w > 600 and w > h * 1.7 and string.find(url, "^https://i%.ytimg%.com/.*%.jpg") then
				picture = url
			end
		end
		return { Kind = "video", Url = "https://m.youtube.com/watch?v=" .. id, Image = picture, Plain = title, Note = note, Badge = badge, Live = live, Gap = 14 }
	end
	local function Classic(data) -- how most lists have it
		local badge, live = Say(data.lengthText), false
		for _, over in ipairs(type(data.thumbnailOverlays) == "table" and data.thumbnailOverlays or {}) do
			local status = At(over, "thumbnailOverlayTimeStatusRenderer")
			if status then
				badge, live = Say(At(status, "text")), At(status, "style") == "LIVE"
			end
		end
		local function One(...)
			for _, name in ipairs({ ... }) do
				if data[name] then
					return Say(data[name])
				end
			end
			return ""
		end
		return Video(data.videoId, One("headline", "title"), Together(One("shortBylineText", "longBylineText", "ownerText"), One("shortViewCountText", "viewCountText"), One("publishedTimeText")),
			badge, At(data, "thumbnail", "thumbnails"), live)
	end
	local KINDS = {
		videoWithContextRenderer = Classic, compactVideoRenderer = Classic, videoRenderer = Classic, playlistVideoRenderer = Classic,
		lockupViewModel = function(data)
			if data.contentType ~= "LOCKUP_CONTENT_TYPE_VIDEO" then
				return nil
			end
			local about, notes = At(data, "metadata", "lockupMetadataViewModel"), {}
			for _, row in ipairs(At(about, "metadata", "contentMetadataViewModel", "metadataRows") or {}) do
				for _, part in ipairs(At(row, "metadataParts") or {}) do
					table.insert(notes, Say(At(part, "text")))
				end
			end
			return Video(data.contentId, Say(At(about, "title")), Together(unpack(notes)), Say(At(Find(data.contentImage, "thumbnailBadgeViewModel"), "text")), At(data, "contentImage", "thumbnailViewModel", "image", "sources"))
		end,
		shortsLockupViewModel = function(data)
			local over = data.overlayMetadata
			return Video(At(Find(data.onTap, "reelWatchEndpoint"), "videoId"), Say(At(over, "primaryText")), Say(At(over, "secondaryText")), "Shorts")
		end,
	}
	local function Head(text, size)
		local block = LinkText({ text })
		block.Size, block.Bold, block.Gap = size or 18, true, 20
		return block
	end
	local function Collect(node, out, most) -- all videos below a node, in their order
		if type(node) ~= "table" or #out >= most then
			return
		end
		for name, make in pairs(KINDS) do
			if type(node[name]) == "table" then
				table.insert(out, make(node[name]))
				return
			end
		end
		local shelf, grid = node.shelfRenderer, node.gridShelfViewModel
		if type(shelf) == "table" or type(grid) == "table" then
			local list = {}
			Collect(shelf and shelf.content or At(grid, "contents"), list, shelf and 12 or 4) -- Shorts come in long rows: some are enough
			if list[1] then
				table.insert(out, Head(shelf and Say(shelf.title) or "Shorts"))
				table.move(list, 1, #list, #out + 1, out)
			end
		elseif node[1] then
			for _, child in ipairs(node) do
				Collect(child, out, most)
			end
		else
			for _, child in pairs(node) do
				Collect(child, out, most)
			end
		end
	end

	local function About(doc, text) -- the description: its start, and the rest after a tap
		local function Block(words)
			local block = LinkText({ words })
			block.Size, block.Gap = 14, 12
			return block
		end
		if #text <= 220 then
			table.insert(doc.Blocks, text ~= "" and Block(text) or nil)
			return
		end
		local cut = 180
		while cut > 1 and string.byte(text, cut + 1) // 64 == 2 do -- not in the middle of a letter
			cut = cut - 1
		end
		local short = Block(string.gsub(string.sub(text, 1, cut), "%s+$", "") .. "...")
		local more = { Kind = "button", Label = "Show more", Gap = 8 }
		more.Act = function()
			local index = table.find(doc.Blocks, short)
			if index then
				doc.Blocks[index] = Block(text)
				table.remove(doc.Blocks, index + 1)
				Browser.Page.Layout()
				Browser.Page.Shift(0)
			end
		end
		table.insert(doc.Blocks, short)
		table.insert(doc.Blocks, more)
	end

	function YouTube.Read(answer, url)
		local data = Data(answer.Body)
		if not data then
			return nil
		end
		local doc = { Title = "YouTube", Blocks = {}, Anchors = {}, Letters = 1000, MainLetters = 0, Base = url, Fixed = true } -- Fixed: YouTube isn't asked again and again
		local function Add(block)
			table.insert(doc.Blocks, block)
			return block
		end
		local path = string.match(url, "^https://m%.youtube%.com([^?]*)")
		local words = path == "/results" and string.match(url, "[?&]search_query=([^&]*)")
		local name = Add(LinkText({ { "YouTube", YouTube.Home } }))
		name.Size, name.Bold = 20, true
		Add({ Kind = "input", Form = { Url = "https://m.youtube.com/results", Fields = {}, From = url }, Field = "search_query", Value = words and Browser.Plain((string.gsub(words, "%+", " "))) or "", Hint = "Search YouTube", Gap = 8 })

		local id, list = path == "/watch" and string.match(url, "[?&]v=([%w_%-]+)"), {}
		if id then
			local title = Say(At(Find(data.contents, "videoMetadataViewModel"), "title"))
			local about = Find(data.engagementPanels, "videoDescriptionHeaderRenderer")
			title = title ~= "" and title or Say(At(about, "title"))
			if title == "" then
				return nil
			end
			doc.Title = title .. " - YouTube"
			local player = Add(Video(id, title, "", "", nil))
			player.Image, player.Player = "https://i.ytimg.com/vi/" .. id .. "/hqdefault.jpg", true
			player.Act = function() Toast("Videos play with the web helper on your PC") end
			Add(Head(title)).Gap = 12
			local channel, link = Say(At(about, "channel")), At(about, "channelNavigationEndpoint", "commandMetadata", "webCommandMetadata", "url")
			if channel ~= "" then
				Add(LinkText({ type(link) == "string" and { channel, Join(YouTube.Home, link) } or channel }))
			end
			local note = Together(Say(At(about, "views")), Say(At(about, "publishDate")))
			if note ~= "" then
				Add(LinkText({ note })).Size = 14
			end
			About(doc, Say(At(Find(data.engagementPanels, "expandableVideoDescriptionBodyRenderer"), "attributedDescriptionBodyText")))
			Collect(data.contents, list, 40)
			if list[1] then
				Add(Head("More videos"))
			end
		else
			Collect(data.contents, list, 60)
			local channel = At(data, "metadata", "channelMetadataRenderer")
			if channel then
				local home = "https://m.youtube.com/channel/" .. tostring(channel.externalId)
				home = YouTube.Address(tostring(channel.vanityChannelUrl)) or home
				doc.Title = Say(channel.title) .. " - YouTube"
				Add(Head(Say(channel.title), 24))
				Add(LinkText({ { "Videos", home .. "/videos" }, "      ", { "Shorts", home .. "/shorts" }, "      ", { "Live", home .. "/streams" } })).Gap = 8
				About(doc, (string.gsub(Say(channel.description), "%s+$", "")))
			elseif words then
				doc.Title = doc.Blocks[2].Value .. " - YouTube"
			end
			if not list[1] and path == "/" then -- YouTube shows nothing here until it knows you
				Add(LinkText({ "Search for something, or start with one of these:" })).Gap = 18
				for index, topic in ipairs({ "Music", "Gaming", "News", "Sports", "Roblox" }) do
					Add({ Kind = "row", Plain = topic, Picture = "f_videos", Url = "https://m.youtube.com/results?search_query=" .. string.lower(topic), Gap = index == 1 and 8 or 0, Last = index == 5 })
				end
			elseif not list[1] and not words and not channel then
				return nil
			elseif not list[1] then
				Add(LinkText({ "Nothing found." })).Gap = 18
			end
		end
		for _, block in ipairs(list) do
			Add(block)
		end
		return doc
	end
end

-- Loads an address and reads it. Returns the page, or nil and what went wrong. want.Live = the page as it is now: then "same" when nothing is new.
local function Open(tab, want)
	local tube = not want.Method and YouTube.Address(want.Url)
	if tube then
		want.Url = tube
	end
	local owner, repo, rest = string.match(want.Url, "^https?://github%.com/([%w%-_.]+)/([%w%-_.]+)/?([^#]*)")
	if owner and not want.Method then
		local file = string.match(rest, "^blob/(.+)$") or string.match(rest, "^raw/(.+)$")
		local doc = file and string.find(file, "/", 1, true) and GitHubFile(tab, want.Url, owner, repo, file, want.Live)
		if doc then
			return doc, want.Url
		end
	end
	local answer, problem = Download({ Url = string.match(want.Url, "^[^#]*"), Method = want.Method, Body = want.Body, Tab = tab, From = want.From, Live = want.Live })
	if not answer then
		return nil, problem
	elseif want.Live and answer.Status ~= 200 then
		return answer.Status == 304 and "same" or nil, "The site answered " .. answer.Status
	end
	local isSearch = false -- asking a search engine again and again would look like a robot
	for _, engine in ipairs(Browser.Engines) do
		isSearch = isSearch or string.sub(answer.Url, 1, #engine[2]) == engine[2]
	end
	local function Finished(doc)
		doc.Tag, doc.Fixed = answer.Tag, isSearch or want.Method ~= nil or answer.Status ~= 200
		return doc, answer.Url
	end
	local film = tube and answer.Status == 200 and YouTube.Read(answer, tube)
	if film then
		return film, tube
	end
	if owner and string.sub(rest, 1, 8) == "releases" and answer.Status == 200 then
		local doc = GitHubReleases(answer, owner, repo)
		if doc then
			return Finished(doc)
		end
	end
	if owner and (rest == "" or string.sub(rest, 1, 1) == "?" or string.sub(rest, 1, 5) == "tree/") then
		local doc = GitHubPage(answer, owner, repo)
		if doc then
			return Finished(doc)
		end
	end
	local start = string.lower(string.sub(answer.Body, 1, 600))
	if string.find(answer.Type, "html", 1, true) or answer.Type == "" and string.find(start, "<", 1, true) or string.find(start, "<!doctype html", 1, true) or string.find(start, "<html", 1, true) then
		return Finished(Read(answer.Body, answer.Url))
	end
	return Finished(ReadFile(answer, type(tab.Plain) == "string" and tab.Plain or Browser.Plain(string.match(string.match(want.Url, "^[^?#]*"), "([^/]+)/*$") or want.Url)))
end

-- DRAWING ----------------------------------------------------------------

local TEXT, CODE = Enum.Font.Roboto, Enum.Font.RobotoMono
local CODE_SIZE, EDGE = 14, 16 -- EDGE: empty space at the left and the right of a page
local INKS = { Text = RGB(32, 33, 36), Second = RGB(95, 99, 104), Line = RGB(218, 220, 224), Code = RGB(246, 248, 250), Blue = RGB(11, 87, 208), Found = RGB(255, 235, 130), Here = RGB(255, 160, 60) }
local Widths = {} -- words that were measured: font and size -> word -> width

local function Extent(text, size, font, width)
	return TextService:GetTextSize(text, size, font, Vector2.new(width or 100000, 1000000))
end
local function WordWidth(word, size, font)
	local key = size .. font.Name
	local known = Widths[key]
	if not known or known.Count > 6000 then
		known = { Count = 0, Of = {} }
		Widths[key] = known
	end
	if not known.Of[word] then
		known.Of[word], known.Count = Extent(word, size, font).X, known.Count + 1
	end
	return known.Of[word]
end

-- Where the letters from..to of a text block are: a list of { X, Y, Width, Height } inside the block. Breaks the lines like Roblox does.
local function Rects(block, from, to)
	local rects = {}
	if block.Kind == "code" then
		local at, line = 1, 0
		local one = WordWidth("M", CODE_SIZE, CODE)
		for text in string.gmatch(block.Plain .. "\n", "(.-)\n") do
			local a, b = math.max(from, at), math.min(to, at + #text - 1)
			if a <= b then
				table.insert(rects, { X = block.CodeX + ((utf8.len(text, 1, a - at) or a - at) * one) - block.Strip.X, Y = (block.Gap > 0 and 8 or 0) + line * block.LineH, Width = (b - a + 1) * one, Height = block.LineH })
			end
			at, line = at + #text + 1, line + 1
		end
		return rects
	elseif block.Kind ~= "text" then
		return { { X = 0, Y = 0, Width = block.W, Height = block.H } }
	end
	local wide = block.Bold and 1.05 or 1
	local blank = WordWidth("a a", block.Px, TEXT) - 2 * WordWidth("a", block.Px, TEXT)
	local x, line, lines = 0, 0, {}
	for first, gapped, word, after in string.gmatch(block.Plain, "()([ ]*)([^ \n]*)()") do
		if word ~= "" then
			local width, lead = WordWidth(word, block.Px, TEXT) * wide, #gapped * blank
			if x > 0 and x + lead + width > block.W then
				x, lead, line = 0, 0, line + 1
			end
			local start = first + #gapped
			local a, b = math.max(from, start), math.min(to, after - 1)
			if a <= b then
				local left = x + lead + (a > start and WordWidth(string.sub(word, 1, a - start), block.Px, TEXT) * wide or 0)
				local right = b == after - 1 and x + lead + width or x + lead + WordWidth(string.sub(word, 1, b - start + 1), block.Px, TEXT) * wide
				local last = rects[#rects]
				if last and last.Line == line then
					last.Width = right - last.X
				else
					table.insert(rects, { X = left, Width = right - left, Line = line })
				end
			end
			x = x + lead + width
		end
		if string.sub(block.Plain, after, after) == "\n" then
			x, line = 0, line + 1
		end
	end
	local tall = block.H / math.max(line + 1, 1)
	for _, rect in ipairs(rects) do
		rect.Y, rect.Height = rect.Line * tall, tall
	end
	return rects
end

-- How high a block is. width: the page
local function Measure(block, width, big)
	local kind = block.Kind
	block.X = EDGE + (block.Indent or 0)
	block.W = width - EDGE - block.X
	if kind == "text" then
		if block.Bullet then
			block.X, block.W = block.X + 4, block.W - 4
		end
		block.Px = math.floor(block.Size * 1.15 * big) -- the text size of Roblox is the height of a line, the one of a page that of the letters
		block.H = math.ceil(Extent(block.Plain, block.Px, TEXT, block.W * (block.Bold and 0.93 or 0.98)).Y * 1.16) + (block.More or 0)
	elseif kind == "code" then
		block.X, block.W = 0, width
		block.LineH = Extent(string.rep("M\n", 29) .. "M", CODE_SIZE, CODE).Y / 30
		block.CodeX = block.From and 22 + block.Strip.Digits * 9 or EDGE
		block.H = math.round(block.Lines * block.LineH) + (block.Last and 16 or 0) + (block.Gap > 0 and 8 or 0)
	elseif kind == "picture" then
		local w, h = block.Width, block.Height
		if not w or not h then
			w, h = block.Failed and block.W or w or block.W, block.Failed and 40 or h or 180
		end
		local scale = math.min(block.W / w, 1)
		block.W, block.H = w * scale, h * scale
		if block.Failed then
			block.H = block.Alt ~= "" and math.min(block.H, 40) or 0
			block.Gap = block.H > 0 and block.Gap or 0
		end
	elseif kind == "video" then -- as wide as the screen, like in the app
		block.X, block.W = 0, math.min(width, 480)
		block.PicH = math.round(block.W * 9 / 16)
		block.Px = math.floor(18 * big)
		local line = Extent("M", block.Px, TEXT).Y
		block.TitleH = math.ceil(math.min(Extent(block.Plain, block.Px, TEXT, block.W - 2 * EDGE - 6).Y, line * 2.5) + 2) -- at most two lines
		block.H = block.PicH + (block.Player and 0 or 8 + block.TitleH + (block.Note ~= "" and 20 or 0))
	else
		block.H = kind == "row" and 48 or kind == "line" and 1 or kind == "late" and 28 or 44
	end
	return block.H
end

-- Puts blocks into a page in place of one of its blocks
local function Swap(doc, block, pieces)
	local index = table.find(doc.Blocks, block)
	if not index then
		return
	end
	table.remove(doc.Blocks, index)
	for number, piece in ipairs(pieces) do
		table.insert(doc.Blocks, index + number - 1, piece)
	end
	for id, spot in pairs(doc.Anchors) do
		doc.Anchors[id] = spot > index and spot + #pieces - 1 or spot
	end
end

-- LIVE: the same page read twice. Blocks that are still the same are taken over from old, so they stay as they are. Returns whether anything is new.
local function Merge(old, new)
	local function Key(block)
		local parts = { block.Kind, block.Plain or block.Label or "", block.Url or "", block.Field or "", block.Size or 0, block.From or 0, block.Bullet or "", block.Indent or 0, tostring(block.Last), block.Note or "" }
		for _, link in ipairs(block.Links or {}) do
			table.insert(parts, link.Url)
		end
		return table.concat(parts, "\0")
	end
	new.Late, new.Whole = old.Late, old.Whole
	for _, block in ipairs(table.clone(new.Blocks)) do
		if block.Kind == "late" and old.Late and old.Late[block.Url] then -- this part is here already
			Swap(new, block, old.Late[block.Url])
		end
	end
	local known, changed = {}, #old.Blocks ~= #new.Blocks
	for index = #old.Blocks, 1, -1 do
		local key = Key(old.Blocks[index])
		known[key] = known[key] or {}
		table.insert(known[key], old.Blocks[index])
	end
	for index, block in ipairs(new.Blocks) do
		local list = known[Key(block)]
		local same = list and table.remove(list)
		if same then
			if same.Gap ~= block.Gap then
				same.Gap, same.Sized = block.Gap, nil
			end
			same.Main, same.Extra, same.Form = block.Main, block.Extra, block.Form
			if same.Strip and block.Strip then
				block.Strip.X, same.Strip = same.Strip.X, block.Strip
			end
			new.Blocks[index] = same
		end
		changed = changed or new.Blocks[index] ~= old.Blocks[index]
	end
	return changed
end

-- Makes the living page of a tab: { Tab, Frame, Paper, Width, Tall, Y, Shown = its blocks }
function MakePage(tab)
	local width = tab.Desktop and 980 or 360
	local page = {
		Tab = tab, Width = width, View = (SCREEN_H / SCREEN_W * 360 - BAR_TOP - BAR) * width / 360, Y = 0, Tall = 0, Shown = {}, Drawn = {}, Links = {}, Marks = {}, Values = {},
		Number = 0, From = 0,
	}
	page.Frame = New("Frame", nil, { Name = "PageFrame", Size = UDim2.new(0, width, 0, page.View), BackgroundColor3 = WHITE, ZIndex = 1 })
	New("UIScale", page.Frame, { Scale = 360 / width })
	page.Paper = New("Frame", page.Frame, { Name = "Paper", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true, Active = true, ZIndex = 1 })
	local sheet = New("Frame", page.Paper, { Name = "PaperSheet", Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1, ZIndex = 1 })
	page.Bar = New("Frame", page.Frame, { Name = "PageBar", BackgroundColor3 = RGB(120, 120, 120), BackgroundTransparency = 1, Size = UDim2.new(0, 3, 0, 0), ZIndex = 9 })
	Round(page.Bar, 2)

	local function Room()
		return math.max(page.Tall - page.View, 0)
	end
	local function Scale()
		return math.max(page.Paper.AbsoluteSize.X / width, 0.01)
	end

	-- One block as Roblox objects
	local function DrawBlock(block)
		local kind = block.Kind
		local frame = New("Frame", nil, {
			Name = "Block", Size = UDim2.new(0, block.W, 0, block.H), Position = UDim2.new(0, block.X, 0, block.Y), BackgroundTransparency = 1, ZIndex = 1,
		})
		if block.Quote then
			New("Frame", frame, { Name = "Quote", Size = UDim2.new(0, 3, 1, 0), Position = UDim2.new(0, -12, 0, 0), BackgroundColor3 = INKS.Line, ZIndex = 1 })
		end
		if kind == "text" then
			if block.Bullet then
				New("TextLabel", frame, {
					Name = "Bullet", Size = UDim2.new(0, 30, 0, 20), Position = UDim2.new(0, -37, 0, 0), BackgroundTransparency = 1, Text = block.Bullet, TextSize = block.Px, Font = TEXT,
					TextColor3 = INKS.Text, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2,
				})
			end
			local label = New("TextLabel", frame, {
				Name = "Text", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, RichText = true, Text = block.Bold and "<b>" .. block.Rich .. "</b>" or block.Rich, TextSize = block.Px,
				Font = TEXT, TextColor3 = INKS.Text, TextWrapped = true, LineHeight = 1.16, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2,
			})
			block.Label = label
		elseif kind == "code" then
			frame.BackgroundColor3, frame.BackgroundTransparency, frame.ClipsDescendants = INKS.Code, 0, true
			local top = block.Gap > 0 and 8 or 0
			local label = New("TextLabel", frame, {
				Name = "Code", Size = UDim2.new(0, 20000, 1, -top), Position = UDim2.new(0, block.CodeX - block.Strip.X, 0, top), BackgroundTransparency = 1, Text = block.Plain, TextSize = CODE_SIZE,
				Font = CODE, TextColor3 = INKS.Text, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 1,
			})
			block.CodeLabel, block.Top = label, top
			if block.From then
				local numbers = {}
				for line = block.From, block.From + block.Lines - 1 do
					table.insert(numbers, line)
				end
				New("TextLabel", frame, {
					Name = "Numbers", Size = UDim2.new(0, block.CodeX - 8, 1, 0), BackgroundColor3 = INKS.Code, Text = "", ZIndex = 2,
				})
				New("TextLabel", frame, {
					Name = "NumberText", Size = UDim2.new(0, block.CodeX - 14, 1, -top), Position = UDim2.new(0, 0, 0, top), BackgroundTransparency = 1, Text = table.concat(numbers, "\n"),
					TextSize = CODE_SIZE, Font = CODE, TextColor3 = INKS.Second, TextXAlignment = Enum.TextXAlignment.Right, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 3,
				})
			end
		elseif kind == "picture" then
			frame.BackgroundColor3, frame.BackgroundTransparency = INKS.Code, block.Asset and 1 or 0
			if block.Asset then
				New("ImageLabel", frame, { Name = "Picture", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = block.Asset, ZIndex = 2 })
			elseif block.Alt ~= "" then
				New("TextLabel", frame, {
					Name = "Text", Size = UDim2.new(1, -16, 1, 0), Position = UDim2.new(0, 8, 0, 0), BackgroundTransparency = 1, Text = block.Alt, TextSize = 13, Font = TEXT, TextColor3 = INKS.Second,
					TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2,
				})
			end
		elseif kind == "video" then
			local back = New("Frame", frame, { Name = "VideoPicture", Size = UDim2.new(1, 0, 0, block.PicH), BackgroundColor3 = INKS.Line, ZIndex = 1 })
			if block.Asset then
				New("ImageLabel", back, { Name = "Picture", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = block.Asset, ScaleType = Enum.ScaleType.Crop, ZIndex = 2 })
			end
			if block.Player then
				local mark = New("Frame", back, { Name = "PlayMark", Size = UDim2.new(0, 64, 0, 44), Position = UDim2.new(0.5, -32, 0.5, -22), BackgroundColor3 = RGB(255, 0, 51), ZIndex = 3 })
				Round(mark, 12)
				New("ImageLabel", mark, { Name = "Play", Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(0.5, -12, 0.5, -13), BackgroundTransparency = 1, Image = Glyph("play"), ImageColor3 = WHITE, ZIndex = 4 })
			else
				if block.Badge ~= "" then
					local wide = WordWidth(block.Badge, 13, TEXT) + 10
					local badge = New("TextLabel", back, {
						Name = "Badge", Size = UDim2.new(0, wide, 0, 18), Position = UDim2.new(1, -wide - 8, 1, -26), BackgroundColor3 = block.Live and RGB(204, 0, 0) or RGB(15, 15, 15), BackgroundTransparency = block.Live and 0 or 0.2,
						Text = block.Badge, TextSize = 13, Font = TEXT, TextColor3 = WHITE, ZIndex = 3,
					})
					Round(badge, 4)
				end
				New("TextLabel", frame, {
					Name = "Text", Size = UDim2.new(1, -2 * EDGE, 0, block.TitleH), Position = UDim2.new(0, EDGE, 0, block.PicH + 8), BackgroundTransparency = 1, Text = block.Plain, TextSize = block.Px, Font = TEXT,
					TextColor3 = INKS.Text, TextWrapped = true, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2,
				})
				New("TextLabel", frame, {
					Name = "Note", Size = UDim2.new(1, -2 * EDGE, 0, 18), Position = UDim2.new(0, EDGE, 0, block.PicH + 10 + block.TitleH), BackgroundTransparency = 1, Text = block.Note, TextSize = 14, Font = TEXT,
					TextColor3 = INKS.Second, TextTruncate = Enum.TextTruncate.AtEnd, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
				})
			end
		elseif kind == "row" then
			frame.BackgroundTransparency = 1
			New("ImageLabel", frame, {
				Name = "Icon", Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(0, 2, 0.5, -13), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 2,
				Image = Asset("Apps_v6/" .. (block.Folder and "f_folder" or block.Picture or "t_txt") .. ".png"),
			})
			if block.Note and block.Note ~= "" then
				New("TextLabel", frame, {
					Name = "Note", Size = UDim2.new(0, 80, 1, 0), Position = UDim2.new(1, -80, 0, 0), BackgroundTransparency = 1, Text = block.Note, TextSize = 14, Font = TEXT, TextColor3 = INKS.Second,
					TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
				})
			end
			New("TextLabel", frame, {
				Name = "Text", Size = UDim2.new(1, block.Note and block.Note ~= "" and -128 or -44, 1, 0), Position = UDim2.new(0, 40, 0, 0), BackgroundTransparency = 1, Text = block.Plain, TextSize = 16, Font = TEXT, TextColor3 = INKS.Text,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2,
			})
			if not block.Last then
				New("Frame", frame, { Name = "Line", Size = UDim2.new(1, -40, 0, 1), Position = UDim2.new(0, 40, 1, -1), BackgroundColor3 = INKS.Line, ZIndex = 2 })
			end
		elseif kind == "line" then
			frame.BackgroundColor3, frame.BackgroundTransparency = INKS.Line, 0
		elseif kind == "late" then
			New("TextLabel", frame, {
				Name = "Text", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "Loading...", TextSize = 14, Font = TEXT, TextColor3 = INKS.Second,
				TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
			})
		elseif kind == "input" then
			Round(frame, 8)
			Stroke(frame, INKS.Line, 1, 0)
			local box = New("TextBox", frame, {
				Name = "Input", Size = UDim2.new(1, -24, 1, 0), Position = UDim2.new(0, 12, 0, 0), BackgroundTransparency = 1, Text = page.Values[block] or block.Value, PlaceholderText = block.Hint,
				PlaceholderColor3 = INKS.Second, TextColor3 = INKS.Text, TextSize = 16, Font = TEXT, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ClipsDescendants = true,
				Active = false, ZIndex = 2,
			})
			block.Box = box
			box:GetPropertyChangedSignal("Text"):Connect(function() page.Values[block] = box.Text end)
			box.FocusLost:Connect(function(enter)
				if enter then
					page.Submit(block.Form)
				end
			end)
		elseif kind == "button" then
			frame.BackgroundColor3, frame.BackgroundTransparency = RGB(232, 240, 254), 0
			Round(frame, 8)
			New("TextLabel", frame, {
				Name = "Text", Size = UDim2.new(1, -16, 1, 0), Position = UDim2.new(0, 8, 0, 0), BackgroundTransparency = 1, Text = block.Label, TextSize = 15, Font = TEXT, TextColor3 = INKS.Blue,
				TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2,
			})
		end
		frame.Parent = sheet
		block.Object = frame
		page.Drawn[block] = true
		if kind == "picture" or kind == "video" then
			task.defer(page.LoadPicture, block) -- it may be there at once, so only when this drawing is finished
		elseif kind == "late" then
			task.defer(page.LoadLate, block)
		end
	end
	local function Wipe(block)
		if block.Object then
			block.Object:Destroy()
			block.Object, block.Label, block.CodeLabel, block.Box = nil, nil, nil, nil
		end
		page.Drawn[block] = nil
	end

	local function First(y) -- the first block that ends below y
		local low, high = 1, #page.Shown + 1
		while low < high do
			local middle = (low + high) // 2
			if page.Shown[middle].Y + page.Shown[middle].H > y then
				high = middle
			else
				low = middle + 1
			end
		end
		return low
	end

	local function Sized(block) -- its size, worked out only when something about it is different
		local key = width .. (tab.Reading and "r" or "") .. (block.More or 0)
		if block.Sized ~= key then
			Measure(block, width, tab.Reading and 1.2 or 1)
			block.Sized = key
		end
		return block.H
	end
	-- Puts all blocks from number on below each other. What you read stays under your eyes: reading = that block, was = where it was.
	local function Stack(number, reading, was)
		if reading == nil then
			reading = page.Y > 0 and page.Shown[First(page.Y)]
			was = reading and reading.Y
		end
		local y = number > 1 and page.Shown[number - 1].Y + page.Shown[number - 1].H or 8
		for index = number, #page.Shown do
			local block = page.Shown[index]
			y = y + block.Gap
			block.Y = y
			y = y + Sized(block)
			if block.Object then
				block.Object.Position = UDim2.new(0, block.X, 0, block.Y)
				block.Object.Size = UDim2.new(0, block.W, 0, block.H)
			end
		end
		page.Tall = y + 40
		sheet.Size = UDim2.new(1, 0, 0, page.Tall)
		if reading and reading.Y ~= was and page.Glide then
			page.Shift(reading.Y - was)
		end
	end

	-- Draws what is near the screen. all: also what will be needed soon
	local function DrawNear(all, budget)
		local since = os.clock()
		local ahead = all and Motion.WebAhead * page.View or 0
		local again
		for index = First(page.Y - ahead), #page.Shown do
			local block = page.Shown[index]
			if block.Y > page.Y + page.View + ahead then
				break
			elseif not block.Object then
				if budget and os.clock() - since > budget then
					break
				end
				DrawBlock(block)
				if block.Label and block.Label.TextFits == false and (block.More or 0) < 200 then -- bold letters are wider: it needs one more line
					block.More = (block.More or 0) + math.ceil(block.Px * 1.4)
					again = math.min(again or index, index)
				end
			end
		end
		if again then
			Stack(again)
		end
		if all then
			for block in pairs(page.Drawn) do
				if block.Y > page.Y + page.View + ahead * 2 or block.Y + block.H < page.Y - ahead * 2 then
					if not (block.Box and block.Box:IsFocused()) then
						Wipe(block)
					end
				end
			end
		end
	end

	local function Put()
		sheet.Position = UDim2.new(0, 0, 0, -page.Y)
		local size = math.clamp(page.View / math.max(page.Tall, 1), 0.06, 1)
		page.Bar.Size = UDim2.new(0, 3, size, -6)
		page.Bar.Position = UDim2.new(1, -5, (1 - size) * page.Y / math.max(Room(), 1), 3)
		DrawNear()
	end
	page.Glide = Spring.new(0, Motion.WebGlide, function(y)
		local inside = math.clamp(y, 0, Room())
		page.Y = inside
		if inside ~= y then -- the end of the page: it stops there
			page.Glide.Value, page.Glide.Target, page.Glide.Velocity, page.Glide.IsActive = inside, inside, 0, false
		end
		Put()
	end)
	function page.Shift(by) -- moves the page without anybody noticing, also while it glides or a finger holds it
		local glide = page.Glide
		page.From = page.From + by
		glide.Value, glide.Target = glide.Value + by, glide.Target + by
		glide.OnUpdate(glide.Value)
	end
	local function ShowBar()
		page.Bar.BackgroundTransparency = Room() > 1 and 0.4 or 1
		page.Seen = os.clock()
	end

	-- Pictures come when they are near the screen
	function page.LoadPicture(block)
		if block.Asked or not State:Get("Chrome.Images") then
			return
		end
		block.Asked = true
		task.spawn(function()
			local answer = Download({ Url = block.Image or block.Url, Tab = tab, From = page.Doc and page.Doc.Base, Accept = "image/png,image/jpeg;q=0.9", Keep = true })
			if page.Gone then
				return
			end
			local w, h = PictureSize(answer and answer.Body or "")
			if w then
				local path = "ColorOS17/Cache/Web/" .. Browser.Visit .. "_" .. Browser.ShortName((block.Image or block.Url) .. #answer.Body) .. (string.sub(answer.Body, 1, 1) == "\137" and ".png" or ".jpg")
				pcall(function()
					if not Browser.Pictures[path] then
						writefile(path, answer.Body)
						local ok, id = pcall(getcustomasset, path)
						if ok then
							Browser.Pictures[path] = id
						else
							delfile(path)
						end
					end
				end)
				block.Asset = Browser.Pictures[path]
				if block.Width and not block.Height then
					block.Height = block.Width * h / w
				elseif block.Height and not block.Width then
					block.Width = block.Height * w / h
				elseif not block.Width then
					block.Width, block.Height = w, h
				end
			end
			block.Failed, block.Sized = not block.Asset, nil
			local index = table.find(page.Shown, block)
			if index then
				Wipe(block)
				Stack(index)
				if page.Frame.Parent then
					Put()
				end
			end
		end)
	end

	-- Parts that a site sends separately come when they are near the screen, and take the place that was kept for them
	local function Replace(block, pieces)
		for _, piece in ipairs(pieces) do
			piece.Main, piece.Extra, piece.Indent = block.Main, block.Extra, (piece.Indent or 0) + (block.Indent or 0)
			piece.Gap = piece.Gap or 0
		end
		if pieces[1] then
			pieces[1].Gap = math.max(pieces[1].Gap, block.Gap or 0)
		end
		for _, entry in ipairs(tab.History.List) do
			if entry.Doc then
				Swap(entry.Doc, block, pieces)
			end
		end
		local index = table.find(page.Shown, block)
		if index then
			local reading = page.Y > 0 and page.Shown[First(page.Y)]
			reading = reading and reading ~= block and reading or false
			local was = reading and reading.Y
			Wipe(block)
			table.remove(page.Shown, index)
			for number, piece in ipairs(pieces) do
				table.insert(page.Shown, index + number - 1, piece)
			end
			Stack(1, reading, was)
			if page.Frame.Parent then
				Put()
			end
		end
	end
	function page.LoadLate(block)
		if block.Asked then
			return
		end
		block.Asked = true
		task.spawn(function()
			local answer = Download({ Url = block.Url, Tab = tab, From = page.Doc and page.Doc.Base, Accept = "text/fragment+html, text/html;q=0.9, */*;q=0.8", Keep = true })
			local ok, pieces = false, nil
			if answer and answer.Status == 200 then
				ok, pieces = pcall(function()
					return block.Make and block.Make(answer) or Read(answer.Body, block.Base or answer.Url).Blocks
				end)
			end
			if page.Gone then
				return
			end
			if ok then
				for _, entry in ipairs(tab.History.List) do
					if entry.Doc and table.find(entry.Doc.Blocks, block) then
						entry.Doc.Late = entry.Doc.Late or {}
						entry.Doc.Late[block.Url] = pieces
					end
				end
				Replace(block, pieces)
			else
				local again = { Kind = "button", Label = "This part didn't load. Try again" }
				again.Act = function()
					Replace(again, { { Kind = "late", Url = block.Url, Base = block.Base, Make = block.Make } })
				end
				Replace(block, { again })
			end
		end)
	end

	function page.Submit(form, button)
		local fields = {}
		for _, field in ipairs(form.Fields) do
			table.insert(fields, Encode(field[1]) .. "=" .. Encode(field[2]))
		end
		for _, block in ipairs(page.Doc.Blocks) do
			if block.Kind == "input" and block.Form == form then
				table.insert(fields, Encode(block.Field) .. "=" .. Encode(page.Values[block] or block.Value))
			end
		end
		if button and button.Field then
			table.insert(fields, Encode(button.Field) .. "=" .. Encode(button.Value))
		end
		local text = table.concat(fields, "&")
		if form.Post then
			page.Load({ Url = form.Url, Method = "POST", Body = text, From = form.From })
		else
			page.Load({ Url = string.match(form.Url, "^[^?#]*") .. "?" .. text, From = form.From })
		end
	end

	function page.Follow(link)
		local url = link.Url
		local scheme = string.lower(string.match(url, "^(%a[%w+.%-]*):") or "")
		if scheme == "javascript" then
			Tell("Scripts", tab)
		elseif scheme ~= "http" and scheme ~= "https" then -- mailto:, tel:, links into other apps
			Tell("External", tab)
		else
			local real = string.match(url, "^https?://duckduckgo%.com/l/%?.-uddg=([^&]+)") -- its results go through a page that only sends you on
			url = real and Browser.Plain(real) or url
			if link.New then
				Tell("Open", tab, url)
			else
				page.Load({ Url = url, From = page.Doc.Base })
			end
		end
	end

	local function Flash(block, rects) -- what you tapped lights up
		for _, rect in ipairs(rects) do
			local light = New("Frame", block.Object, {
				Name = "TapLight", Size = UDim2.new(0, rect.Width + 6, 0, rect.Height + 2), Position = UDim2.new(0, rect.X - 3, 0, rect.Y - 1), BackgroundColor3 = INKS.Blue,
				BackgroundTransparency = 0.8, ZIndex = 1,
			})
			Round(light, 4)
			task.delay(0.25, function() light:Destroy() end)
		end
	end
	function page.Tap(point) -- point: on the screen
		local at = (point - page.Paper.AbsolutePosition) / Scale()
		local x, y = at.X, at.Y + page.Y
		local best, least, where = nil, 14, nil -- a finger is not exact: the nearest thing within 14 pixels
		for index = First(y - 20), #page.Shown do
			local block = page.Shown[index]
			if block.Y > y + 20 then
				break
			end
			local targets = block.Links or { block.Kind == "picture" and block.Link or (block.Kind == "row" or block.Kind == "video" or block.Kind == "input" or block.Kind == "button") and block or nil }
			for _, target in ipairs(targets) do
				local rects = Rects(block, target.From or 1, target.To or 1)
				for _, rect in ipairs(rects) do
					local dx = math.max(block.X + rect.X - x, x - block.X - rect.X - rect.Width, 0)
					local dy = math.max(block.Y + rect.Y - y, y - block.Y - rect.Y - rect.Height, 0)
					if dx + dy < least then
						best, least, where = target, dx + dy, { block, rects }
					end
				end
			end
		end
		if not best then
			return
		end
		local block = where[1]
		if block.Object then
			Flash(block, where[2])
		end
		if best.Kind == "input" then
			if block.Box then
				block.Box:CaptureFocus()
			end
		elseif best.Kind == "button" then
			if best.Act then
				best.Act()
			else
				page.Submit(best.Form, best)
			end
		elseif best.Act then
			best.Act()
		else
			page.Follow(best)
		end
	end

	-- Chooses what is shown of a page and puts it on the paper. The old page stays until the new one is measured, which may take some frames.
	-- fresh: another page, which starts at the top. Otherwise what is still there stays where you see it.
	function page.Layout(rest, fresh)
		local doc, shown, mine = page.Doc, {}, page.Number
		-- Menus and lists beside the text are left out, if the page says which part is the text
		local onlyMain = doc.MainLetters >= 300 and not doc.Whole
		for _, block in ipairs(doc.Blocks) do
			if doc.Whole or not block.Extra and (block.Main or not onlyMain) then
				table.insert(shown, block)
			end
		end
		if #shown == 0 then
			shown = table.clone(doc.Blocks)
		end
		if doc.Letters < 60 and doc.Scripts then
			table.insert(shown, { Kind = "text", Plain = "This page is empty without its scripts. Start the web helper on your PC to see it.", Links = {}, Size = 14, Gap = 24,
				Rich = "This page is empty without its scripts. Start the web helper on your PC to see it." })
		elseif #shown < #doc.Blocks then
			table.insert(shown, { Kind = "button", Label = "Show the menus of this page too", Gap = 24, Act = function()
				doc.Whole = true
				page.Layout()
				Put()
			end })
		end
		local stays = {}
		for _, block in ipairs(shown) do
			block.Gap = block.Gap or 0
			stays[block] = true
			Sized(block)
			if rest then
				rest()
			end
		end
		if mine ~= page.Number or page.Gone or page.Doc ~= doc then
			return
		end
		local reading, was = false, nil
		if fresh then
			for block in pairs(table.clone(page.Drawn)) do
				Wipe(block)
			end
			page.Shown, page.Tall = {}, 0
			page.Glide:SnapTo(0)
		elseif page.Y > 0 then
			for index = First(page.Y), #page.Shown do
				if stays[page.Shown[index]] then
					reading, was = page.Shown[index], page.Shown[index].Y
					break
				end
			end
		end
		for block in pairs(table.clone(page.Drawn)) do
			if not stays[block] then
				Wipe(block)
			end
		end
		page.Shown = shown
		Stack(1, reading, was)
	end

	-- LIVE. Asks the site for the page again, without anybody noticing, and puts only what is different in its place.
	function page.Quiet() -- nobody holds the page, types on it or searches in it
		if page.Held or page.Glide.IsActive or tab.Loading or not page.Doc or page.Doc.Fixed or #page.Marks > 0 then
			return false
		end
		for block, text in pairs(page.Values) do
			if text ~= block.Value and table.find(page.Shown, block) then
				return false
			end
		end
		for block in pairs(page.Drawn) do
			if block.Box and block.Box:IsFocused() then
				return false
			end
		end
		return true
	end
	function page.Look()
		local entry, old, mine = tab.History.List[tab.History.At], page.Doc, page.Number
		if page.Looking or not entry then
			return
		end
		page.Looking = true
		task.spawn(function()
			local ok, doc = pcall(Open, tab, { Url = entry.Url, Live = old })
			page.Looking = false
			if mine ~= page.Number or page.Gone or page.Doc ~= old then
				return
			end
			local isPage = ok and type(doc) == "table" and doc.Letters >= old.Letters * 0.3 -- much less than before: more likely a message than the page
			if isPage and not page.Quiet() then
				page.NextLook = os.clock() + 2 -- you are busy with the page: a little later
				return
			end
			local changed = isPage and Merge(old, doc)
			page.Pause = changed and Motion.WebLive or math.min(page.Pause * 1.5, Motion.WebLiveSlow)
			page.NextLook = os.clock() + page.Pause
			if isPage and not changed then
				old.Tag = doc.Tag
			elseif changed then
				page.Doc, entry.Doc = doc, doc
				page.Layout(Slice())
				if page.Frame.Parent then
					Put()
				end
				if doc.Title ~= "" and doc.Title ~= tab.Title then
					tab.Title, entry.Title = doc.Title, doc.Title
					Tell("Title", tab)
				end
			end
		end)
	end

	local function GoTo(part) -- the place of a page after the #
		local spot = part and (page.Doc.Anchors[part] or page.Doc.Anchors[Browser.Plain(part)])
		if not spot then
			return
		end
		for index = spot, #page.Doc.Blocks do
			local place = table.find(page.Shown, page.Doc.Blocks[index])
			if place then
				page.Glide:SnapTo(math.min(page.Shown[place].Y - 8, Room()))
				return
			end
		end
	end

	-- want = { Url, Method, Body, From }, or with Entry = a place in the history to go back to. stay = loaded again
	function page.Load(want, stay)
		local url = want.Url
		page.Number = page.Number + 1
		local mine, history = page.Number, tab.History
		local now = history.List[history.At]
		if now then
			now.Y = page.Y
		end
		local address, part = string.match(url, "^[^#]*"), string.match(url, "#(.*)$")
		if page.Doc and part and not stay and not want.Entry and not want.Method and now and string.match(now.Url, "^[^#]*") == address then -- only another place on this page
			history.Add({ Url = url, Doc = page.Doc })
			tab.Url = url
			GoTo(part)
			Tell("Url", tab)
			return
		end
		tab.Loading, tab.Progress, tab.Error, tab.Url = true, 0.15, nil, url
		Tell("Loading", tab)
		task.spawn(function()
			local doc, final = want.Entry and want.Entry.Doc, url
			if not doc then
				local ok
				ok, doc, final = pcall(Open, tab, want)
				if not ok then
					Guard(error, doc) -- into the console, and the page says that it went wrong
					doc, final = nil, "Chrome could not read this page."
				end
			end
			if mine ~= page.Number or page.Gone then
				return
			end
			if not doc then
				tab.Loading, tab.Error = false, final
				if not want.Entry and not stay then
					history.Add({ Url = url })
				end
				page.Doc = nil
				Tell("Error", tab)
				return
			end
			tab.Progress = 0.9
			Tell("Progress", tab)
			if want.Entry then
				history.At = table.find(history.List, want.Entry) or history.At
				want.Entry.Doc = doc
			elseif stay and now then
				now.Doc = doc
			else
				history.Add({ Url = final .. (part and not string.find(final, "#", 1, true) and "#" .. part or ""), Doc = doc })
			end
			history.Forget()
			local y = stay and page.Y or want.Entry and want.Entry.Y or 0
			page.Doc, page.Marks = doc, {}
			page.Layout(Slice(), true)
			if mine ~= page.Number or page.Gone then
				return
			end
			if part and not stay and not want.Entry then
				page.Glide:SnapTo(0)
				GoTo(part)
			else
				page.Glide:SnapTo(math.min(y, Room()))
			end
			page.Pause = Motion.WebLive
			page.NextLook = os.clock() + page.Pause
			tab.Loading, tab.Url = false, history.List[history.At].Url
			tab.Title = doc.Title ~= "" and doc.Title or tab.Url
			history.List[history.At].Title = tab.Title
			Browser.Remember(tab, tab.Url, tab.Title)
			Tell("Loading", tab)
		end)
	end
	function page.Stop()
		page.Number = page.Number + 1
		tab.Loading = false
		if not page.Doc then
			tab.Error = "You stopped this page."
		end
		Tell("Loading", tab)
	end
	function page.Travel(by) -- one page back or forward: at once, nothing is loaded again
		local entry = tab.History.List[tab.History.At + by]
		if entry then
			page.Load({ Url = entry.Url, Entry = entry })
		end
	end
	function page.SetReading()
		if page.Doc then
			page.Doc.Whole = nil
			page.Layout()
			page.Glide:SnapTo(math.min(page.Y, Room()))
		end
	end

	-- Find in page
	local found, here = {}, 0
	local function Unmark()
		for _, mark in ipairs(page.Marks) do
			mark:Destroy()
		end
		page.Marks = {}
	end
	function page.Find(text, backwards)
		text = string.lower(text)
		if text ~= page.Sought or #found == 0 then
			page.Sought, found, here = text, {}, 0
			for _, block in ipairs(text ~= "" and page.Shown or {}) do
				local small, from = string.lower(block.Plain or ""), 1
				while #found < 500 do
					local first, last = string.find(small, text, from, true)
					if not first then
						break
					end
					table.insert(found, { block, first, last })
					from = last + 1
				end
			end
		end
		if #found > 0 then
			here = (here - 1 + (here == 0 and 1 or backwards and -1 or 1)) % #found + 1
			local block = found[here][1]
			page.Glide:SnapTo(math.clamp(block.Y + Rects(block, found[here][2], found[here][3])[1].Y - page.View * 0.4, 0, Room()))
		end
		page.Mark()
		Tell("Found", tab, { index = here, count = #found })
	end
	function page.Mark()
		Unmark()
		for index, hit in ipairs(found) do
			local block = hit[1]
			if block.Object and block.Y < page.Y + page.View * 2 and block.Y + block.H > page.Y - page.View then
				for _, rect in ipairs(Rects(block, hit[2], hit[3])) do
					table.insert(page.Marks, New("Frame", block.Object, {
						Name = "FindMark", Size = UDim2.new(0, rect.Width, 0, rect.Height), Position = UDim2.new(0, rect.X, 0, rect.Y), BackgroundColor3 = index == here and INKS.Here or INKS.Found,
						ZIndex = 1,
					}))
				end
			end
		end
	end

	-- THE FINGER: up and down moves the page, sideways a wide piece of code. The page glides on, and a touch stops it.
	local before = Scope
	Scope = page.Links
	local start, slack, way, strip, stripFrom, stopped
	Drag(page.Paper, {
		Begin = function(point)
			stopped = page.Glide.IsActive
			start, way, strip = point, nil, nil
			page.From, page.Held = page.Glide:Catch(), true
		end,
		Move = function(delta, _, moved)
			if not moved then
				return
			end
			local unit = width / SCREEN_W
			if not way then -- it stays with the way the finger went first
				way, slack = math.abs(delta.X) > math.abs(delta.Y) and "X" or "Y", delta
				local block = page.Shown[First((start.Y - page.Paper.AbsolutePosition.Y) / Scale() + page.Y)]
				strip = way == "X" and block and block.Strip or nil
				stripFrom = strip and strip.X
			end
			if strip then
				local wide = strip.Longest * WordWidth("M", CODE_SIZE, CODE) + 60
				strip.X = math.clamp(stripFrom - (delta.X - slack.X) * unit, 0, math.max(wide - width, 0))
				for block in pairs(page.Drawn) do
					if block.Strip == strip and block.CodeLabel then
						block.CodeLabel.Position = UDim2.new(0, block.CodeX - strip.X, 0, block.Top)
					end
				end
			elseif way == "Y" then
				page.Glide:Hold(math.clamp(page.From - (delta.Y - slack.Y) * unit, 0, Room()))
				ShowBar()
			end
		end,
		End = function(moved)
			page.Held = false
			if way == "Y" then
				local speed = page.Glide:HandSpeed(moved)
				page.Glide:SetTarget(math.clamp(page.Y + speed / (2 * math.pi * Motion.WebGlide.Frequency), 0, Room()), speed)
			elseif not moved and not stopped then
				page.Tap(start)
			end
		end,
	})
	Keep(page.Paper.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local glide = page.Glide
			glide:SetTarget(math.clamp((glide.IsActive and glide.Target or page.Y) - input.Position.Z * 120, 0, Room()))
		end
	end))
	EveryFrame(function()
		if not page.Frame.Parent then
			return
		end
		DrawNear(true, Browser.Budget)
		if page.Glide.IsActive then
			ShowBar()
		elseif page.Seen then
			local faded = math.clamp((os.clock() - page.Seen - 0.6) / 0.3, 0, 1)
			page.Bar.BackgroundTransparency = math.max(page.Bar.BackgroundTransparency, Lerp(0.4, 1, faded))
			if faded == 1 then
				page.Seen = nil
			end
		end
	end)
	Scope = before
	return page
end

-- The way back and forward of a tab. The last pages are kept whole, so going back takes no time.
function NewHistory()
	local history = { List = {}, At = 0 }
	function history.Add(entry)
		for index = #history.List, history.At + 1, -1 do
			history.List[index] = nil
		end
		table.insert(history.List, entry)
		if #history.List > 50 then
			table.remove(history.List, 1)
		end
		history.At = #history.List
	end
	function history.Forget()
		for index, entry in ipairs(history.List) do
			if math.abs(index - history.At) > Motion.WebBack then
				entry.Doc = nil
			end
		end
	end
	return history
end
end
Reader()

-- Roblox doesn't say whether CanvasPosition counts pixels of the screen or of the scaled list. Scroll one a bit and look.
function Browser.Measure(app)
	local probe = New("ScrollingFrame", app, {
		Name = "Probe", Size = UDim2.new(0, 100, 0, 100), CanvasSize = UDim2.new(0, 0, 0, 2000), BackgroundTransparency = 1, ScrollBarImageTransparency = 1,
	})
	New("UIScale", probe, { Scale = 3 * 360 / math.max(app.AbsoluteSize.X, 1) })
	local child = New("Frame", probe, { Size = UDim2.new(0, 1, 0, 1), BackgroundTransparency = 1 })
	probe.CanvasPosition = Vector2.new(0, 30)
	task.delay(0.1, function()
		if probe.Parent then
			local moved, scale = probe.AbsolutePosition.Y - child.AbsolutePosition.Y, probe.AbsoluteSize.X / 100
			if moved > 1 and math.abs(scale - 1) > 0.2 then
				Browser.InPixels = math.abs(moved - 30) < math.abs(moved - 30 * scale)
			end
			probe:Destroy()
		end
	end)
end

-- REAL WEBSITES -------------------------------------------------------
-- Many websites are programs, and only a real browser can run them. Roblox has none, but the PC does: the small program in the folder
-- web-helper opens the page in a hidden Microsoft Edge. It sends pictures of the page, and the phone sends back touches and keys.
-- Without the helper (on a mobile phone, or when it isn't started) the phone reads pages by itself, see MakePage.
local Helper = {
	Address = "ws://localhost:17317/", Version = 1,
	Pages = {}, -- number -> page, see MakeRealPage
	Number = 0, Next = 0,
	Shot = 0, Shots = {}, -- number -> the photo or video as a file, false if there is none, see Gallery.FromPC
	Parts = {}, -- number -> the pieces of a video that have come so far
	Ready = false, -- it answers, and the executor can show its pictures
}
Browser.Helper = Helper
local AssetService = game:GetService("AssetService")

function Browser.IsReal(tab) -- is this tab shown by the helper?
	return Helper.Ready and State:Get("Chrome.Real") and not tab.Reading and not tab.Plain
end
function Helper.IsWanted() -- is an app open that shows websites or saves photos?
	return table.find({ "Chrome", "TikTok", "Roblox", "Camera", "Photos", "Videos" }, ApplicationsManager.Current) ~= nil
end
function Helper.Send(message)
	if Helper.Socket then
		pcall(function() Helper.Socket:Send(HttpService:JSONEncode(message)) end)
	end
end
function Helper.SetVolume() -- the volume bar and buttons also count for websites
	if Helper.Ready then
		Helper.Send({ t = "volume", level = State:Get("Audio.MediaVolume") ^ Motion.WebLoudness })
	end
end
State:Bind("Audio.MediaVolume", Helper.SetVolume)
function Helper.Hear(text)
	if string.byte(text, 1) == 80 and string.byte(text, 2) == 0 then -- "P": a picture. Everything else is JSON
		local page = Helper.Pages[string.unpack("<I2", text, 3)]
		if page then
			Guard(page.Draw, text)
			Helper.Send({ t = "got", tab = page.Id })
		end
		return
	elseif string.byte(text, 1) == 70 and string.byte(text, 2) == 0 then -- "F": a photo as a PNG file
		Helper.Shots[string.unpack("<I2", text, 3)] = string.sub(text, 5)
		return
	elseif string.byte(text, 1) == 86 and string.byte(text, 2) == 0 then -- "V": a piece of a video, in order
		local id, at, all = string.unpack("<I2I4I4", text, 3)
		local parts = Helper.Parts[id]
		if parts then
			table.insert(parts, string.sub(text, 13))
			if at + #text - 12 >= all then
				Helper.Shots[id] = table.concat(parts)
			end
		end
		return
	end
	local message = HttpService:JSONDecode(text)
	if message.t == "hello" and not Helper.Ready then
		local can, picture = pcall(function() return AssetService:CreateEditableImage({ Size = Vector2.new(8, 8) }) end)
		Helper.Ready = can and picture ~= nil and message.version == Helper.Version
		Helper.Games = message.games == true -- an older helper can't run games
		Helper.Photos = message.photos == true -- or save photos
		Helper.Videos = message.videos == true -- or videos
		Helper.SetVolume()
		if Helper.Ready and ApplicationsManager.Current == "Chrome" and Browser.Page then
			Toast("Web helper connected. Reload to see the real page")
		end
	elseif message.t == "photo" then
		Helper.Shots[message.id] = false
	elseif message.tab and Helper.Pages[message.tab] then
		Helper.Pages[message.tab].Hear(message)
	end
end

-- PHOTOS AND VIDEOS. Roblox doesn't let scripts read them, but it puts every one in a folder of its own on the PC. The helper finds it there by
-- its time, cuts it to what the viewfinder showed and sends it. Returns true when it is a file in the photo folder.
function Gallery.FromPC(photo)
	local cut = photo.Cut
	if not (Helper.Socket and (photo.Video and Helper.Videos or not photo.Video and Helper.Photos) and cut and photo.At) then
		return false
	end
	Helper.Shot = Helper.Shot % 60000 + 1
	local id, socket, stop = Helper.Shot, Helper.Socket, os.clock() + (photo.Video and Motion.VideoWait or Motion.PhotoWait)
	Helper.Shots[id], Helper.Parts[id] = nil, photo.Video and {} or nil
	Helper.Send({
		t = photo.Video and "video" or "photo", id = id, at = photo.At,
		x = cut.X / cut.FullWidth, y = cut.Y / cut.FullHeight, w = cut.Width / cut.FullWidth, h = cut.Height / cut.FullHeight,
	})
	while Helper.Shots[id] == nil and Running and Helper.Socket == socket and os.clock() < stop do
		task.wait()
	end
	local data = Helper.Shots[id]
	Helper.Shots[id], Helper.Parts[id] = nil, nil
	return data and not photo.Gone and pcall(function()
		local path = Gallery.NewFile(photo.Video)
		if photo.Video then -- length of the small picture, the small picture, the video
			local from = 5 + string.unpack("<I4", data)
			writefile(path, string.sub(data, from))
			local poster = Gallery.PosterOf(path)
			pcall(writefile, poster, string.sub(data, 5, from - 1))
			photo.Poster = poster
			local lengths = State:Get("Session.VideoLengths")
			lengths[path] = photo.Length
			State:Set("Session.VideoLengths", lengths)
		else
			writefile(path, data)
		end
		photo.File = path
	end) or false
end
function Helper.Connect()
	Helper.Next = os.clock() + Motion.WebHelperWait
	if Helper.Busy or Helper.Socket or Helper.Gone or not (WebSocket and WebSocket.connect) then
		return
	end
	Helper.Busy = true
	task.spawn(function()
		local ok, socket = pcall(WebSocket.connect, Helper.Address)
		Helper.Busy = false
		if not ok or not socket then
			return
		elseif Helper.Gone then
			socket:Close()
			return
		end
		Helper.Socket = socket
		socket.OnMessage:Connect(function(text) Guard(Helper.Hear, text) end)
		socket.OnClose:Connect(function()
			if Helper.Socket == socket then
				Helper.Socket, Helper.Ready = nil, false
				for _, page in pairs(table.clone(Helper.Pages)) do
					page.Lost()
				end
			end
		end)
		Helper.Send({ t = "hello" })
	end)
end
Keep(function()
	Helper.Gone = true
	if Helper.Socket then
		pcall(function() Helper.Socket:Close() end)
	end
end)
EverySecond(function()
	if not Helper.Socket and Helper.IsWanted() and os.clock() >= Helper.Next then
		Helper.Connect()
	end
end)

local WRONG = {
	NAME_NOT_RESOLVED = "The address was not found. Check it for mistakes.", INTERNET_DISCONNECTED = "Your PC is not connected to the internet.",
	CONNECTION_TIMED_OUT = "The site took too long to answer.", CONNECTION_REFUSED = "The site refused to connect.",
}

-- The living page of a tab, run by the helper. For the rest of Chrome it is the same kind of thing as MakePage gives.
-- KEYS AND MOUSE FOR A GAME. After a click on it the keys go to the game and no longer to your own character, a click beside it gives them back.
-- name in Roblox -> name in a browser, what it writes, what it writes with Shift, number in Windows
Browser.Keys = {
	Space = { "Space", " ", " ", 32 }, Return = { "Enter", "Enter", "Enter", 13 }, Backspace = { "Backspace", "Backspace", "Backspace", 8 }, Tab = { "Tab", "Tab", "Tab", 9 },
	LeftShift = { "ShiftLeft", "Shift", "Shift", 16 }, LeftControl = { "ControlLeft", "Control", "Control", 17 },
	Left = { "ArrowLeft", "ArrowLeft", "ArrowLeft", 37 }, Up = { "ArrowUp", "ArrowUp", "ArrowUp", 38 },
	Right = { "ArrowRight", "ArrowRight", "ArrowRight", 39 }, Down = { "ArrowDown", "ArrowDown", "ArrowDown", 40 },
	Slash = { "Slash", "/", "?", 191 }, Period = { "Period", ".", ">", 190 }, Comma = { "Comma", ",", "<", 188 }, Minus = { "Minus", "-", "_", 189 },
	Equals = { "Equal", "=", "+", 187 }, Quote = { "Quote", "'", '"', 222 }, Semicolon = { "Semicolon", ";", ":", 186 },
}
for index, name in ipairs({ "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }) do
	Browser.Keys[name] = { "Digit" .. index - 1, tostring(index - 1), string.sub(")!@#$%^&*(", index, index), 47 + index }
end
for code = 65, 90 do
	local letter = string.char(code)
	Browser.Keys[letter] = { "Key" .. letter, string.lower(letter), letter, code }
end
function Browser.Play(page, IsSeen)
	local service, name = game:GetService("ContextActionService"), "ColorOS17_Game"
	local BUTTONS = { MouseButton1 = "left", MouseButton2 = "right" }
	local has, down, held, moving = false, {}, {}, nil -- has it the keys? keys and mouse buttons that are down, where the mouse went
	local function Press(key, on)
		if key and (on or down[key[1]]) then
			down[key[1]] = on and key or nil
			Helper.Send({ t = "key", tab = page.Id, code = key[1], key = key[down.ShiftLeft and 3 or 2], vk = key[4], down = on })
		end
	end
	local function Mouse(kind, button, point)
		local place = (point - page.Paper.AbsolutePosition) * (page.Width / math.max(page.Paper.AbsoluteSize.X, 1))
		Helper.Send({
			t = "mouse", tab = page.Id, kind = kind, button = button, x = place.X, y = place.Y, buttons = (held.left and 1 or 0) + (held.right and 2 or 0),
		})
	end
	local last = Vector2.zero
	local function Follow()
		if moving then
			last, moving = moving, nil
			Mouse("mouseMoved", held.right and "right" or held.left and "left" or "none", last)
		end
	end
	local function Lift(button)
		if held[button] then
			Follow()
			held[button] = nil
			Mouse("mouseReleased", button, last)
		end
	end
	local function Take(on)
		if on == has then
			return
		end
		has = on
		if on then
			local codes = {}
			for key in pairs(Browser.Keys) do
				table.insert(codes, Enum.KeyCode[key])
			end
			service:BindActionAtPriority(name, function(_, state, input)
				Press(Browser.Keys[input.KeyCode.Name], state == Enum.UserInputState.Begin)
				return Enum.ContextActionResult.Sink
			end, false, 3000, table.unpack(codes))
		else
			service:UnbindAction(name)
			for _, key in pairs(table.clone(down)) do
				Press(key, false)
			end
			Lift("left")
			Lift("right")
		end
	end
	local function Point(input)
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	Keep(page.Paper.InputBegan:Connect(function(input)
		local button = BUTTONS[input.UserInputType.Name]
		if button and page.Id then
			Take(true)
			last, moving, held[button] = Point(input), nil, true
			Mouse("mousePressed", button, last)
		end
	end))
	Keep(UserInputService.InputBegan:Connect(function(input)
		if has and BUTTONS[input.UserInputType.Name] then
			-- by its place: Roblox uses the same input object for every click
			local point, corner, size = Point(input), page.Paper.AbsolutePosition, page.Paper.AbsoluteSize
			if point.X < corner.X or point.Y < corner.Y or point.X > corner.X + size.X or point.Y > corner.Y + size.Y then
				Take(false)
			end
		end
	end))
	Keep(UserInputService.InputChanged:Connect(function(input)
		if has and input.UserInputType == Enum.UserInputType.MouseMovement then
			moving = Point(input)
		end
	end))
	Keep(UserInputService.InputEnded:Connect(function(input)
		local button = BUTTONS[input.UserInputType.Name]
		if button then
			Lift(button)
		end
	end))
	EveryFrame(function()
		Follow()
		if has and not (page.Id and IsSeen()) then
			Take(false)
		end
	end)
	Keep(function() Take(false) end)
end

-- tab.App: the page belongs to another app, like TikTok. Name, Width and View (its size), Shown (how much of the width you see), IsFeed and Step (for the mouse wheel).
-- With IsGame it runs in Chrome and gets keys and a mouse instead of a finger, see Browser.Play.
local function MakeRealPage(tab)
	local app = tab.App
	local width = app and app.Width or tab.Desktop and 980 or 360
	local tall = app and app.View or (SCREEN_H / SCREEN_W * 360 - BAR_TOP - BAR) * width / 360
	local shown = app and app.Shown or width
	local page = {
		Tab = tab, Real = true, Width = width, View = app and tall or tall - 20 * width / 360, Y = 0, Links = {}, Glide = {}, -- it ends above the line you swipe
		Before = {}, -- the pages of the tab from before the helper had it
	}
	page.Frame = New("Frame", nil, { Name = "PageFrame", Size = UDim2.new(0, width, 0, tall), BackgroundColor3 = WHITE, BackgroundTransparency = app and 1 or 0, ZIndex = 1 })
	New("UIScale", page.Frame, { Scale = 360 / shown })
	page.Paper = New("Frame", page.Frame, { Name = "Paper", Size = UDim2.new(1, 0, 0, page.View), BackgroundTransparency = 1, ClipsDescendants = true, Active = true, ZIndex = 1 })
	local screen = New("ImageLabel", page.Paper, { Name = "RealPage", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 1 })
	local picture

	-- A picture, or the rows of it that changed. What is in the text: see Pack in WebHelper.cs
	function page.Draw(text)
		local w, h, count = string.unpack("<I2I2I2", text, 5)
		page.Drawn = true
		if not picture or picture.Size.X ~= w or picture.Size.Y ~= h then
			picture = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
			screen.ImageContent = Content.fromObject(picture)
		end
		-- New pixels alone don't make Roblox draw the window of the app again (seen in the game: it kept an old picture for seconds).
		-- A changed property does, so this one goes back and forth by an amount nobody can see.
		screen.ImageTransparency = screen.ImageTransparency == 0 and 0.001 or 0
		local data, at = buffer.fromstring(text), 12 + count * 4
		for index = 0, count - 1 do
			local y, rows = string.unpack("<I2I2", text, 13 + index * 4)
			local piece = buffer.create(rows * w * 4)
			buffer.copy(piece, 0, data, at, rows * w * 4)
			picture:WritePixelsBuffer(Vector2.new(0, y), Vector2.new(w, rows), piece)
			at = at + rows * w * 4
			if y + rows == h then -- the room under the page: like its last row if that has one colour
				local function Color(part)
					local spot = at - w * 4 + math.floor(w * part) * 4
					return RGB(buffer.readu8(data, spot), buffer.readu8(data, spot + 1), buffer.readu8(data, spot + 2))
				end
				local color = Color(0.5)
				page.Frame.BackgroundColor3 = color == Color(0.1) and color == Color(0.9) and color or page.Dark and RGB(18, 18, 18) or WHITE
			end
		end
	end

	-- More pixels than the phone has on your screen: letters look crisper. Roblox takes at most 1024 in a row.
	local function Sharpness()
		return math.min(math.ceil(math.max(Display.AbsoluteSize.X * Motion.WebSharp / shown, 0.3) * 20) / 20, 1024 / math.max(width, page.View))
	end
	local function IsDark()
		return app ~= nil or ControlCenter.IsOn("Dark mode") == true
	end
	local function IsSeen()
		return (app or Browser.Page == page) and ApplicationsManager.Current == (app and app.Name or "Chrome") and State:Get("Session.Route") == "App" and State:Get("Power.ScreenAwake") == true
	end
	local function Leave()
		if page.Id then
			Helper.Send({ t = "close", tab = page.Id })
			Helper.Pages[page.Id] = nil
			page.Id = nil
		end
	end
	page.End = Leave
	local function Start(url)
		Leave()
		Helper.Number = Helper.Number % 60000 + 1
		page.Id, page.Scale, page.Dark, page.Seen = Helper.Number, Sharpness(), IsDark(), true
		Helper.Pages[page.Id] = page
		Helper.Send({
			t = "open", tab = page.Id, url = url, film = app and app.IsFilm or nil, w = width, h = math.floor(page.View), scale = page.Scale, desktop = app ~= nil or tab.Desktop == true, secret = tab.Secret == true, dark = page.Dark, game = app and app.IsGame,
		})
	end

	function page.Load(want, stay)
		local url, history = want.Url, tab.History
		local index = want.Entry and table.find(history.List, want.Entry)
		if index and index == history.At and page.Id then -- it is here already
			return
		end
		tab.Url, tab.Error, tab.Loading, tab.Progress = url, nil, true, 0.15
		if not (app and app.IsFilm) and Browser.IsPrivate(url) then
			tab.Loading, tab.Error = false, "This address belongs to your own network or computer."
		elseif page.Id and stay then
			Helper.Send({ t = "reload", tab = page.Id })
		elseif page.Id and not index then
			Helper.Send({ t = "go", tab = page.Id, url = url })
		else
			page.Before = {}
			for number = 1, (index or stay and history.At or history.At + 1) - 1 do
				table.insert(page.Before, history.List[number])
			end
			history.List = table.clone(page.Before)
			history.Add({ Url = url, Title = want.Entry and want.Entry.Title })
			Start(url)
		end
		Tell("Loading", tab)
	end
	function page.Stop()
		Helper.Send({ t = "stop", tab = page.Id })
		tab.Loading = false
		Tell("Loading", tab)
	end
	function page.Travel(by)
		local history = tab.History
		local entry = history.List[history.At + by]
		if entry and history.At + by <= #page.Before then
			page.Load({ Url = entry.Url, Entry = entry })
		elseif entry then
			Helper.Send({ t = "travel", tab = page.Id, by = by })
		end
	end
	function page.Find(text, backwards)
		if text ~= "" then
			Helper.Send({ t = "find", tab = page.Id, text = text, back = backwards == true })
		end
	end

	-- THE KEYBOARD: a text field nobody sees. What changes in it is typed into the page.
	local keys = New("TextBox", page.Frame, {
		Name = "PageKeys", Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 1, -30), BackgroundTransparency = 1, TextTransparency = 1, Text = "", ClearTextOnFocus = false,
		Active = false, Visible = false, ZIndex = 1,
	})
	local typed, lines = "", false
	page.Links[1] = keys:GetPropertyChangedSignal("Text"):Connect(function()
		local text = keys.Text
		local same = 0
		while same < math.min(#text, #typed) and string.byte(text, same + 1) == string.byte(typed, same + 1) do
			same = same + 1
		end
		while same > 0 and (string.byte(text, same + 1) or 0) // 64 == 2 or same > 0 and (string.byte(typed, same + 1) or 0) // 64 == 2 do -- not in the middle of a letter
			same = same - 1
		end
		local gone, new = string.sub(typed, same + 1), string.sub(text, same + 1)
		typed = text
		if gone ~= "" or new ~= "" then
			Helper.Send({ t = "type", tab = page.Id, back = utf8.len(gone) or #gone, text = new })
		end
	end)
	page.Links[2] = keys.FocusLost:Connect(function(enter)
		keys.Visible = false
		if enter and not lines then
			Helper.Send({ t = "enter", tab = page.Id })
		end
	end)

	function page.Hear(message)
		local kind = message.t
		if kind == "state" then
			local history, list = tab.History, table.clone(page.Before)
			for _, entry in ipairs(message.list) do
				table.insert(list, entry)
			end
			history.List, history.At = list, #page.Before + message.at
			local now = list[history.At]
			local code = type(message.error) == "string" and string.gsub(message.error, "^net::ERR_", "") or nil
			tab.Url, tab.Title = now.Url, now.Title ~= "" and now.Title or now.Url
			tab.Loading, tab.Progress = message.loading == true, 0.6
			tab.Error = code and (WRONG[code] or "The page could not be loaded (" .. code .. ").") or nil
			if not tab.Loading and not code and page.Known ~= tab.Url .. tab.Title then
				page.Known = tab.Url .. tab.Title
				Browser.Remember(tab, tab.Url, tab.Title)
			end
			page.Under = message.under == true -- the page opened a game in a tab of its own, and is still there under it
			Tell("Loading", tab)
		elseif kind == "trouble" then
			Leave()
			tab.Loading, tab.Error = false, message.text
			Tell("Error", tab)
		elseif kind == "typing" and message.on and IsSeen() then
			typed, lines = message.text or "", message.lines == true
			keys.MultiLine, keys.Text, keys.Visible = lines, typed, true
			keys:CaptureFocus()
			keys.CursorPosition = #typed + 1
			if message.secret then
				Toast("Careful: other scripts in Roblox can read what you type")
			end
		elseif kind == "typing" and not message.on and keys.Visible then
			keys:ReleaseFocus()
		elseif kind == "newtab" and IsSeen() then
			Tell("Open", tab, message.url)
		elseif kind == "file" then
			Tell("File", tab, message)
		elseif kind == "says" and IsSeen() then
			Toast(string.sub(message.text or "", 1, 160))
		end
	end
	function page.Lost()
		Helper.Pages[page.Id], page.Id = nil, nil
		tab.Loading, tab.Error = false, "The web helper on your PC has ended. Start it again, or tap Reload to see a simple version of the page."
		Tell("Error", tab)
	end

	-- THE FINGER goes to the page as it is: Edge does the scrolling
	local before = Scope
	Scope = page.Links
	local moving -- where the finger is, sent once per frame
	local function Touch(kind, point)
		local place = point and (point - page.Paper.AbsolutePosition) * (width / math.max(page.Paper.AbsoluteSize.X, 1))
		Helper.Send({ t = "touch", tab = page.Id, kind = kind, x = place and place.X, y = place and place.Y })
	end
	local function Follow()
		if moving then
			Touch("touchMove", moving)
			moving = nil
		end
	end
	if app and app.IsGame then
		Browser.Play(page, IsSeen)
	else
		Drag(page.Paper, {
			Begin = function(point) Touch("touchStart", point) end,
			Move = function(_, point) moving = point end,
			End = function()
				Follow()
				Touch("touchEnd")
				if page.Lifted then
					page.Lifted()
				end
			end,
		})
	end
	Keep(page.Paper.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			local place = (Vector2.new(input.Position.X, input.Position.Y) - page.Paper.AbsolutePosition) * (width / math.max(page.Paper.AbsoluteSize.X, 1))
			local step = app and app.IsFeed(tab.Url) and app.Step or 120
			Helper.Send({ t = "wheel", tab = page.Id, x = place.X, y = place.Y, by = -input.Position.Z * step })
		end
	end))
	EveryFrame(function()
		Follow()
		if page.Id and IsSeen() ~= page.Seen then -- nobody looks: no pictures, and videos pause
			page.Seen = not page.Seen
			Helper.Send({ t = "show", tab = page.Id, on = page.Seen })
		end
	end)
	EverySecond(function()
		if page.Id and page.Seen then
			local scale = Sharpness()
			if scale ~= page.Scale then
				page.Scale = scale
				Helper.Send({ t = "size", tab = page.Id, w = width, h = math.floor(page.View), scale = scale })
			end
		end
	end)
	State:Bind("QuickSettings.Toggles", function()
		if page.Id and IsDark() ~= page.Dark then
			page.Dark = not page.Dark
			Helper.Send({ t = "look", tab = page.Id, dark = page.Dark })
		end
	end)
	Scope = before
	return page
end

-- TABS ----------------------------------------------------------------

function Browser.End(page)
	page.Gone = true
	if page.End then
		page.End()
	end
	Undo(page.Links)
	page.Glide.IsActive = false
	page.Frame:Destroy()
end

-- Ends the living page of a tab, or of all tabs. The tab keeps its address and the way back.
function Browser.Drop(tab)
	for _, page in ipairs(table.clone(Browser.Living)) do
		if not tab or page.Tab == tab then
			table.remove(Browser.Living, table.find(Browser.Living, page))
			Browser.End(page)
			page.Tab.Page, page.Tab.Loading = nil, false
			local entry = page.Tab.History.List[page.Tab.History.At]
			if entry then
				entry.Y = page.Y
			end
			for _, old in ipairs(page.Tab.History.List) do
				old.Doc = nil
			end
		end
	end
	if not tab or Browser.Page and Browser.Page.Tab == tab then
		Browser.Page = nil
	end
end

-- Wakes the page of the tab you see. The others wait without being drawn; the ones you haven't seen for longest are given up.
local function Wake()
	local tab = Browser.Tabs[Browser.At]
	local mine = tab and not tab.AtHome and tab.Page or nil
	Browser.Page = mine
	if mine then
		table.insert(Browser.Living, table.remove(Browser.Living, table.find(Browser.Living, mine)))
	end
	while #Browser.Living > Motion.WebLiving do
		Browser.Drop(Browser.Living[1].Tab)
	end
	for _, page in ipairs(Browser.Living) do
		if page ~= mine then
			page.Frame.Parent = nil
		end
	end
end

function Browser.Remember(tab, url, title)
	if tab.Secret or tab.App then
		return
	end
	local list = State:Get("Chrome.History")
	for index, entry in ipairs(list) do
		if entry.Url == url then
			table.remove(list, index)
			break
		end
	end
	table.insert(list, 1, { Url = url, Title = title ~= "" and title or url })
	list[101] = nil
	State:Set("Chrome.History", list)
end

-- Opens what was typed, or an address, in the tab you see. Nothing given: shows the page of the tab again, again = loads it anew.
function Browser.Go(input, again)
	local tab = Browser.Tabs[Browser.At]
	tab.AtHome = false
	tab.History = tab.History or NewHistory()
	if input and tab.Page then
		tab.Plain = nil
	end
	if tab.Page and (input or again) and (tab.Page.Real == true) ~= Browser.IsReal(tab) then
		Browser.Drop(tab)
	end
	if not tab.Page then
		tab.Page = (Browser.IsReal(tab) and MakeRealPage or MakePage)(tab)
		table.insert(Browser.Living, tab.Page)
	end
	Wake()
	Tell("Page", tab)
	local entry = tab.History.List[tab.History.At]
	if input then
		tab.Page.Load({ Url = Address(input) })
	elseif again or not entry then
		tab.Page.Load({ Url = tab.Url }, entry ~= nil)
	else
		tab.Page.Load({ Url = entry.Url, Entry = entry })
	end
end

function Browser.NewTab(url, secret, plain) -- secret: an incognito tab. plain: the phone reads it by itself, also when the helper is there; true or the name of a file
	table.insert(Browser.Tabs, { Title = secret and "New Incognito tab" or "New tab", AtHome = true, Secret = secret == true, Plain = plain })
	Browser.At = #Browser.Tabs
	Wake()
	if url then
		Browser.Go(url)
	end
end

-- Goes to another tab. Its page is loaded again only if it was given up.
function Browser.Switch(index)
	Browser.At = index
	Wake()
	if not Browser.Tabs[index].AtHome and not Browser.Page then
		Browser.Go()
	end
	Tell("Page", Browser.Tabs[index])
end

function Browser.CloseTab(index)
	local tab = table.remove(Browser.Tabs, index)
	Browser.Drop(tab)
	if tab.Url and not tab.Secret then
		table.insert(Browser.Closed, 1, { Title = tab.Title or tab.Url, Url = tab.Url })
		Browser.Closed[11] = nil
	end
	local left = false
	for _, other in ipairs(Browser.Tabs) do
		left = left or other.Secret
	end
	if tab.Secret and not left then -- the last incognito tab takes its cookies with it
		Browser.Secret = Browser.Secret + 1
		Helper.Send({ t = "secretend" })
	end
	if #Browser.Tabs == 0 then
		Browser.NewTab()
	elseif index < Browser.At or Browser.At > #Browser.Tabs then
		Browser.At = Browser.At - 1
	end
	Browser.Switch(Browser.At)
end

function Browser.Clear() -- Delete browsing data
	Browser.Drop()
	Browser.Visit = Browser.Visit + 1
	local sites, seen = {}, {}
	for _, entry in ipairs(State:Get("Chrome.History")) do
		local site = string.match(entry.Url, "^%a+://[^/?#]+")
		if site and not seen[site] then
			seen[site] = true
			table.insert(sites, site)
		end
	end
	Helper.Send({ t = "clear", sites = sites })
	Browser.Cookies, Browser.Kept, Browser.KeptSize, Browser.Closed = {}, {}, 0, {}
	ForgetPictures()
	State:Set("Chrome.History", {})
	for _, tab in ipairs(Browser.Tabs) do
		tab.History, tab.Url, tab.Title, tab.AtHome, tab.Error = nil, nil, tab.Secret and "New Incognito tab" or "New tab", true, nil
	end
end

function Browser.BookmarkOf(url)
	for index, entry in ipairs(State:Get("Chrome.Bookmarks")) do
		if entry.Url == url then
			return index
		end
	end
end

pcall(function()
	if not isfolder("ColorOS17/Cache/Web") then
		makefolder("ColorOS17/Cache/Web")
	end
	for _, path in ipairs(listfiles("ColorOS17/Cache/Web") or {}) do -- left over from a game that ended suddenly
		if string.find(path, "Cache[/\\]Web[/\\]") then
			delfile(path)
		end
	end
end)
Keep(function()
	Browser.Drop()
	ForgetPictures()
end)
EverySecond(function() -- the page you read is looked at again now and then
	local page = Browser.Page
	if page and page.NextLook and os.clock() >= page.NextLook and State:Get("Chrome.Live") and ApplicationsManager.Current == "Chrome" and State:Get("Session.Route") == "App"
		and State:Get("Power.ScreenAwake") and page.Quiet() then
		page.Look()
	end
end)
EveryFrame(function() -- what moves comes first, pages get the time that is left
	if #Browser.Living == 0 then
		return
	end
	local moves = false
	for _, spring in ipairs(MovingSprings) do
		moves = moves or spring.Config ~= Motion.ChromeProgress and spring.Config ~= Motion.WebGlide
	end
	local loads = Browser.Page and Browser.Page.Tab.Loading
	Browser.Budget = moves and Motion.WebWorkMoving or loads and Motion.WebWorkLoading or Motion.WebWork
end)

-- WHAT YOU SEE --------------------------------------------------------

local LOOK = { -- [Chromium] its light and dark colors
	Light = {
		Back = WHITE, Pill = RGB(233, 238, 246), Text = RGB(31, 31, 31), Second = RGB(95, 99, 104), Icon = RGB(71, 71, 71), Blue = RGB(11, 87, 208), OnBlue = WHITE,
		Menu = RGB(240, 244, 249), Line = RGB(225, 227, 225), Grid = RGB(240, 244, 249), Card = RGB(221, 227, 234), Mine = RGB(11, 87, 208),
		Page = RGB(240, 244, 249), Paper = WHITE, -- new tab page and suggestions: white cards on grey
	},
	Dark = {
		Back = RGB(19, 19, 20), Pill = RGB(40, 42, 44), Text = RGB(227, 227, 227), Second = RGB(154, 160, 166), Icon = RGB(196, 199, 197), Blue = RGB(168, 199, 250),
		OnBlue = RGB(6, 46, 111), Menu = RGB(40, 42, 44), Line = RGB(68, 71, 70), Grid = RGB(27, 27, 27), Card = RGB(51, 53, 55), Mine = RGB(168, 199, 250),
		Page = RGB(19, 19, 20), Paper = RGB(40, 42, 44),
	},
}

local function Site(url) -- the part of an address that matters: whose page it is
	local host = string.match(url or "", "^%a+://([^/?#]*)") or url or ""
	return (string.gsub(string.gsub(host, "^[^@]*@", ""), "^www%.", ""))
end

Views["Chrome"] = function()
	local DP = SCREEN_W / 360
	local TALL = SCREEN_H / DP
	local PAGE_TOP = BAR_TOP + BAR
	HeaderBar.Visible = false
	Keep(function() HeaderBar.Visible = true end)
	if #Browser.Tabs == 0 then
		Browser.NewTab()
	end
	local back -- what the back gesture does here; every new drawing sets it
	AppBack = function() return back() end

	local isSecret = false -- drawn for an incognito tab
	local Paint
	local function Draw(look)
		local App = New("Frame", Stage, {
			Name = "ChromeApp", Size = UDim2.new(0, 360, 0, TALL), BackgroundColor3 = look.Grid, ClipsDescendants = true, ZIndex = 36,
		})
		Keep(App)
		New("UIScale", App, { Scale = DP })
		Browser.Measure(App)

		local function Box(parent, name, x, y, w, h, color, radius, class)
			local box = New(class or "Frame", parent, {
				Name = name, Size = UDim2.new(0, w, 0, h), Position = UDim2.new(0, x, 0, y), BackgroundColor3 = color or WHITE,
				BackgroundTransparency = color and 0 or 1, ZIndex = parent.ZIndex + 1,
			})
			if box:IsA("TextButton") then
				box.Text, box.AutoButtonColor = "", false
			end
			if radius then
				Round(box, radius)
			end
			return box
		end
		local function Text(parent, name, x, y, w, h, text, size, color, weight, side)
			local label = Label(parent, text, size, color, weight or "Regular", UDim2.new(0, w, 0, h), UDim2.new(0, x, 0, y), side or "Left")
			label.Name, label.TextTruncate = name, Enum.TextTruncate.AtEnd
			return label
		end
		local function Icon(parent, picture, x, y, size, color)
			return New("ImageLabel", parent, {
				Name = "Icon", Size = UDim2.new(0, size, 0, size), Position = UDim2.new(0, x, 0, y), BackgroundTransparency = 1,
				Image = Asset("Chrome/cr_" .. picture .. ".png"), ImageColor3 = color or look.Icon, ZIndex = parent.ZIndex + 1,
			})
		end
		local function IconButton(parent, name, picture, x, y, act)
			local button = Box(parent, name, x, y, 40, 40, nil, 20, "TextButton")
			local icon = picture and Icon(button, picture, 8, 8, 24)
			Pressable(button, button)
			OnClick(button, act)
			return button, icon
		end
		local function Letter(parent, name, x, y, size, color) -- a round sign with the first letter, for sites without a picture
			local round = Box(parent, "Sign", x, y, size, size, color or look.Pill, size / 2)
			Text(round, "Letter", 0, 0, size, size, string.upper(string.sub(name, 1, 1)), size * 0.45, color and WHITE or look.Text, "Medium", "Center")
			return round
		end
		local function Tab()
			return Browser.Tabs[Browser.At]
		end
		local Refresh

		-- ALL TABS: under the window of the page, which shrinks into its card
		local Grid = Box(App, "TabGrid", 0, 0, 360, TALL, look.Grid)
		Grid.Visible = false
		local GridList = New("ScrollingFrame", Grid, {
			Name = "GridList", Size = UDim2.new(1, 0, 1, -PAGE_TOP), Position = UDim2.new(0, 0, 0, PAGE_TOP), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 0, ZIndex = 38,
		})
		local Window = Box(App, "ChromeWindow", 0, 0, 360, TALL, look.Back)
		Window.ClipsDescendants, Window.ZIndex = true, 40
		local WindowCorner = Round(Window, 0)
		local Inside = Box(Window, "Inside", 0, 0, 360, TALL)
		local InsideScale = New("UIScale", Inside, { Scale = 1 })
		local card = { X = 0, Y = 0 } -- where the window goes

		local GridSpring = Spring.new(0, Motion.ChromeTabs, function(p)
			local width = Lerp(360, 156, p)
			InsideScale.Scale = width / 360
			Inside.Position = UDim2.new(0, 0, 0, -PAGE_TOP * p * width / 360)
			Window.Size = UDim2.new(0, width, 0, Lerp(TALL, 186, p))
			Window.Position = UDim2.new(0, Lerp(0, card.X, p), 0, Lerp(0, card.Y, p))
			WindowCorner.CornerRadius = UDim.new(0, 12 * math.clamp(p, 0, 1))
			Window.Visible = p < 0.999
			Grid.Visible = p > 0.001
		end)

		local PageHost = Box(Inside, "PageHost", 0, PAGE_TOP, 360, TALL - PAGE_TOP, WHITE)
		PageHost.ClipsDescendants = true
		New("TextButton", PageHost, { Name = "Floor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 1 })
		Keep(function() -- the page outlives the app for a while
			for _, page in ipairs(Browser.Living) do
				page.Frame.Parent = nil
			end
		end)

		local OpenGrid
		local pane = Tab().Secret -- which tabs the overview shows: the normal ones or the incognito ones
		local ShowPane
		local function DrawGrid()
			for _, tab in ipairs(Browser.Tabs) do
				if tab.Picture then
					tab.Picture.Parent = nil -- or it would be destroyed with its old card
				end
			end
			GridList:ClearAllChildren()
			local shown = 0
			for index, tab in ipairs(Browser.Tabs) do
				if tab.Secret ~= pane then
					continue
				end
				shown = shown + 1
				local isMine = index == Browser.At
				local x, y = 12 + (shown - 1) % 2 * 172, 8 + math.floor((shown - 1) / 2) * 238
				local face = Box(GridList, "TabCard_" .. index, x, y, 164, 226, isMine and look.Mine or look.Card, 16, "TextButton")
				local ink = isMine and look.OnBlue or look.Text
				Icon(face, "globe", 10, 10, 16, ink)
				Text(face, "Title", 32, 8, 96, 20, tab.Title or "New tab", 12, ink, "Medium")
				local shut = Box(face, "TabClose_" .. index, 130, 2, 32, 32, nil, 16, "TextButton")
				Icon(shut, "close", 7, 7, 18, ink)
				local picture = Box(face, "Picture", 4, 36, 156, 186, look.Back, 12)
				picture.ClipsDescendants = true
				if tab.Picture then
					tab.Picture.Parent = picture
				else
					Letter(picture, tab.AtHome and "C" or Site(tab.Url), 54, 60, 48)
					Text(picture, "Site", 8, 116, 140, 18, tab.AtHome and "New tab" or Site(tab.Url), 12, look.Second, "Regular", "Center")
				end
				OnClick(face, function()
					card.X, card.Y = x + 4, y + 36 + PAGE_TOP - (GridList.AbsolutePosition.Y - face.AbsolutePosition.Y + y * Grid.AbsoluteSize.X / 360) / (Grid.AbsoluteSize.X / 360)
					OpenGrid(false)
					if index ~= Browser.At then
						Browser.Switch(index)
					end
					Refresh()
				end)
				OnClick(shut, function()
					if tab.Picture then
						tab.Picture:Destroy()
						tab.Picture = nil
					end
					local wasLast = #Browser.Tabs == 1
					Browser.CloseTab(index)
					pane = Tab().Secret
					if wasLast then
						OpenGrid(false)
					else
						DrawGrid()
					end
					Refresh()
				end)
				if isMine then
					card.X, card.Y = x + 4, y + 36 + PAGE_TOP
				end
			end
			if shown == 0 then
				Text(GridList, "Empty", 0, 200, 360, 24, "No Incognito tabs", 15, look.Second, "Regular", "Center")
			end
			GridList.CanvasSize = UDim2.new(0, 0, 0, 8 + math.ceil(shown / 2) * 238 + 30)
			ShowPane()
		end
		-- a still picture of what a tab shows, for its card
		local function TakePicture()
			local tab = Tab()
			if tab.Picture then
				tab.Picture:Destroy()
			end
			local holder = New("Frame", nil, { Name = "Still", Size = UDim2.new(0, 360, 0, TALL), Position = UDim2.new(0, 0, 0, -PAGE_TOP * 156 / 360), BackgroundTransparency = 1 })
			New("UIScale", holder, { Scale = 156 / 360 })
			for _, part in ipairs(Inside:GetChildren()) do
				if part:IsA("GuiObject") and part.Visible and part.Name ~= "ChromeBar" then
					local copy = part:Clone()
					copy.Name = "Still_" .. part.Name
					copy.Parent = holder
				end
			end
			tab.Picture = holder
		end
		function OpenGrid(on)
			if on then
				pane = Tab().Secret
				TakePicture()
				DrawGrid()
				GridList.CanvasPosition = Vector2.new(0, 0)
				if card.Y > TALL - 200 then -- far down: scroll so that the card can be seen
					local down = card.Y - TALL / 2
					GridList.CanvasPosition = Vector2.new(0, down * (Browser.InPixels and Grid.AbsoluteSize.X / 360 or 1))
					card.Y = card.Y - down
				end
			end
			GridSpring:SetTarget(on and 1 or 0)
		end
		Keep(function()
			for _, tab in ipairs(Browser.Tabs) do
				tab.Picture = nil -- they go with the app
			end
		end)
		local gridTop = Box(Grid, "GridTop", 0, 0, 360, PAGE_TOP, look.Grid)
		gridTop.ZIndex = 39
		IconButton(gridTop, "GridNewTab", "add", 8, BAR_TOP + 8, function()
			Browser.NewTab(nil, pane)
			DrawGrid()
			OpenGrid(false)
			Refresh()
		end)
		-- the switch in the middle: normal tabs, incognito tabs
		local switch = Box(gridTop, "PaneSwitch", 124, BAR_TOP + 8, 112, 40, look.Card, 20)
		local paneMark = Box(switch, "Mark", 4, 4, 52, 32, look.Blue, 16)
		local paneTabs, paneSecret = Box(switch, "PaneTabs", 0, 0, 56, 40, nil, nil, "TextButton"), Box(switch, "PaneSecret", 56, 0, 56, 40, nil, nil, "TextButton")
		paneTabs.ZIndex, paneSecret.ZIndex = switch.ZIndex + 3, switch.ZIndex + 3
		local paneSquare = Box(paneTabs, "Square", 20, 11, 18, 18, nil, 4)
		local paneLine = Stroke(paneSquare, look.Icon, 2, 0)
		local gridCount = Text(paneSquare, "GridCount", -4, 0, 26, 18, "", 11, look.Icon, "Bold", "Center")
		local paneHat = Icon(paneSecret, "incognito", 14, 8, 24)
		function ShowPane()
			paneMark.Position = UDim2.new(0, pane and 56 or 4, 0, 4)
			paneLine.Color, gridCount.TextColor3 = pane and look.Icon or look.OnBlue, pane and look.Icon or look.OnBlue
			paneHat.ImageColor3 = pane and look.OnBlue or look.Icon
		end
		for button, secret in pairs({ [paneTabs] = false, [paneSecret] = true }) do
			OnClick(button, function()
				pane = secret
				DrawGrid()
			end)
		end

		-- THE BAR
		local Bar = Box(Inside, "ChromeBar", 0, BAR_TOP, 360, BAR, look.Back)
		Bar.ZIndex = 46
		local Buttons = Box(Bar, "Buttons", 0, 0, 360, BAR)
		local Pill = Box(Bar, "UrlPill", 48, 8, 180, 40, look.Pill, 20, "TextButton")
		Pill.ClipsDescendants = true
		local safe = Icon(Pill, "tune", 10, 11, 18)
		local urlText = Text(Pill, "UrlText", 36, 0, 138, 40, "", 15, look.Text)
		local glass = Icon(Pill, "tune", 14, 10, 20)
		glass.Image, glass.Name, glass.Visible = Asset("Settings_v6/st_search.png"), "Magnifier", false
		local urlBox = New("TextBox", Pill, {
			Name = "UrlBox", Size = UDim2.new(1, -90, 1, 0), Position = UDim2.new(0, 46, 0, 0), BackgroundTransparency = 1, Text = "", TextColor3 = look.Text, TextSize = 15,
			Weight = "Regular", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, Visible = false, ZIndex = 49,
			PlaceholderText = "Search or type URL", PlaceholderColor3 = look.Second, ClipsDescendants = true,
		})
		local progress = Box(Inside, "ProgressBar", 0, PAGE_TOP - 3, 360, 3, look.Line)
		progress.ZIndex, progress.Visible = 47, false
		local progressFill = Box(progress, "Fill", 0, 0, 0, 3, look.Blue)
		local ProgressSpring = Spring.new(0, Motion.ChromeProgress, function(part)
			progressFill.Size = UDim2.new(math.clamp(part, 0, 1), 0, 1, 0)
		end)
		local barLine = New("Frame", Bar, { Name = "Line", Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = look.Line, ZIndex = 47 })

		local homeButton = IconButton(Buttons, "HomeButton", "home", 4, 8, function()
			Tab().AtHome = true
			Refresh()
		end)
		local function AddTab(secret)
			TakePicture()
			Browser.NewTab(nil, secret == true)
			Refresh()
		end
		local addButton = IconButton(Buttons, "NewTabButton", "add", 232, 8, function() AddTab(Tab().Secret) end)
		local avatar = Box(Buttons, "Avatar", 232, 8, 40, 40, nil, 20, "TextButton") -- you, only on the new tab page
		Letter(avatar, LocalPlayer.Name, 5, 5, 30, RGB(103, 80, 164))
		local tabsButton = IconButton(Buttons, "TabsButton", nil, 274, 8, function() OpenGrid(true) end)
		local square = Box(tabsButton, "Square", 11, 11, 18, 18, nil, 4)
		Stroke(square, look.Icon, 2, 0)
		local count = Text(square, "TabsCount", -4, 0, 26, 18, "1", 11, look.Icon, "Bold", "Center")

		-- NEW TAB PAGE
		local editing = false
		local Edit
		local Home = Box(Inside, "NewTabPage", 0, PAGE_TOP, 360, TALL - PAGE_TOP, look.Back)
		Home.ZIndex = 44
		New("TextButton", Home, { Name = "Floor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 44 })
		local wordmark = Box(Home, "Logo", 0, 36, 360, 72)
		local letterX = 0
		for index, letter in ipairs({ { "G", 41 }, { "o", 32 }, { "o", 32 }, { "g", 32 }, { "l", 15 }, { "e", 31 } }) do
			local color = ({ RGB(66, 133, 244), RGB(234, 67, 53), RGB(251, 188, 5), RGB(66, 133, 244), RGB(52, 168, 83), RGB(234, 67, 53) })[index]
			Text(wordmark, "Letter", 88 + letterX, 0, letter[2] + 6, 72, letter[1], 56, look == LOOK.Dark and WHITE or color, "Medium", "Left").TextTruncate = Enum.TextTruncate.None
			letterX = letterX + letter[2]
		end
		local ntp = Box(Home, "NtpBox", 16, 128, 328, 56, look.Paper, 28, "TextButton")
		New("ImageLabel", ntp, {
			Name = "Magnifier", Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(0, 18, 0, 17), BackgroundTransparency = 1, Image = Asset("Settings_v6/st_search.png"),
			ImageColor3 = look.Icon, ZIndex = 46,
		})
		Text(ntp, "Hint", 52, 0, 220, 56, "Search or type URL", 16, look.Second)
		local mic = Box(ntp, "Mic", 280, 8, 40, 40, nil, 20, "TextButton")
		Icon(mic, "mic", 9, 9, 22)
		OnClick(mic, function() Toast("Voice search needs a microphone, and Roblox gives scripts none") end)
		OnClick(ntp, function() Edit(true) end)
		-- your sites: one row in a card, swiped sideways
		local tiles = Box(Home, "Tiles", 16, 204, 328, 112, look.Paper, 24)
		tiles.ClipsDescendants = true
		local tileList = New("ScrollingFrame", tiles, {
			Name = "TileList", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ZIndex = 46,
			ScrollingDirection = Enum.ScrollingDirection.X, CanvasSize = UDim2.new(0, 16 + #Browser.Sites * 76, 0, 0),
		})
		for index, site in ipairs(Browser.Sites) do
			local tile = Box(tileList, "Site_" .. site[1], 8 + (index - 1) * 76, 8, 76, 96, nil, nil, "TextButton")
			local round = Box(tile, "Round", 14, 8, 48, 48, look.Page, 24)
			Letter(round, site[1], 12, 12, 24, site[3])
			Text(tile, "Name", 2, 64, 72, 18, site[1], 12, look.Text, "Medium", "Center")
			Pressable(tile, tile)
			OnClick(tile, function() Browser.Go(site[2]) end)
		end
		-- the page you saw last
		local resume = Box(Home, "Resume", 16, 332, 328, 116, look.Paper, 24, "TextButton")
		Text(resume, "Head", 16, 12, 296, 20, "Continue with this tab", 14, look.Text, "Medium")
		local resumeSign = Box(resume, "Sign", 16, 44, 56, 56, look.Page, 12)
		Icon(resumeSign, "globe", 16, 16, 24)
		local resumeTitle = Text(resume, "Title", 84, 50, 228, 20, "", 14, look.Text)
		local resumeSite = Text(resume, "Address", 84, 74, 228, 18, "", 12, look.Second)
		OnClick(resume, function()
			local last = State:Get("Chrome.History")[1]
			if last then
				Browser.Go(last.Url)
			end
		end)
		-- incognito has a page of its own instead
		local secretPage = Box(Home, "SecretPage", 0, 0, 360, TALL - PAGE_TOP, look.Page)
		secretPage.ZIndex = 47
		New("TextButton", secretPage, { Name = "Floor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 47 })
		Icon(secretPage, "incognito", 156, 48, 48)
		Text(secretPage, "Head", 24, 116, 312, 34, "You've gone Incognito", 24, look.Text, "Regular", "Center")
		local secretText = Text(secretPage, "What", 32, 166, 296, 150, "Pages you open here don't show up in your history, and their cookies are gone once you close all Incognito tabs.\n\n"
			.. "Bookmarks stay. Websites, your internet provider and your executor can still see what you open.", 14, look.Second)
		secretText.TextWrapped, secretText.TextYAlignment = true, Enum.TextYAlignment.Top

		-- WHAT WENT WRONG
		local Problem = Box(Inside, "ErrorPage", 0, PAGE_TOP, 360, TALL - PAGE_TOP, look.Back)
		Problem.ZIndex, Problem.Visible = 43, false
		New("TextButton", Problem, { Name = "Floor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 43 })
		Icon(Problem, "dino", 24, 120, 60, look.Second)
		Text(Problem, "Headline", 24, 200, 312, 30, "This site can't be reached", 21, look.Text, "Medium")
		local problemText = Text(Problem, "ErrorText", 24, 238, 312, 90, "", 14, look.Second)
		problemText.TextWrapped, problemText.TextYAlignment = true, Enum.TextYAlignment.Top
		local again = Box(Problem, "ErrorReload", 24, 340, 96, 40, look.Blue, 20, "TextButton")
		Text(again, "Word", 0, 0, 96, 40, "Reload", 14, look.OnBlue, "Medium", "Center")
		OnClick(again, function() Browser.Go(nil, Browser.Page ~= nil) end)

		-- TYPING AN ADDRESS: the pill takes the whole bar, suggestions cover the page
		local Suggest = New("ScrollingFrame", Inside, {
			Name = "SuggestList", Size = UDim2.new(0, 360, 0, TALL - PAGE_TOP), Position = UDim2.new(0, 0, 0, PAGE_TOP), BackgroundColor3 = look.Page, BorderSizePixel = 0,
			ScrollBarThickness = 0, Visible = false, ZIndex = 45, Active = true,
		})
		local EditSpring = Spring.new(0, Motion.ChromeBar, function(p)
			local atHome = Tab().AtHome -- there it grows out of the search box in the middle of the page
			local secret = atHome and Tab().Secret
			Pill.Position = UDim2.new(0, Lerp(atHome and not secret and 16 or 48, 8, p), 0, Lerp(atHome and not secret and BAR + 128 or 8, 8, p))
			Pill.Size = UDim2.new(0, Lerp(atHome and not secret and 328 or 180, 344, p), 0, Lerp(atHome and not secret and 56 or 40, 40, p))
			Pill.Visible = secret or not atHome or editing or p > 0.01
			ntp.Visible = not Pill.Visible
			Pill.BackgroundColor3 = look.Pill:Lerp(look.Paper, atHome and not secret and 1 or math.clamp(p, 0, 1))
			Buttons.Visible = p < 0.5
		end)
		local clear = Box(Pill, "UrlClear", 304, 0, 40, 40, nil, nil, "TextButton")
		Icon(clear, "close", 10, 10, 20)
		clear.Visible = false
		OnClick(clear, function()
			urlBox.Text = ""
			urlBox:CaptureFocus()
		end)
		local function Rows(parent, list, name, act, y) -- links with title and address, in a card
			if #list > 0 then
				Box(parent, "Card", 12, y, 336, #list * 56, look.Paper, 20)
			end
			for index, entry in ipairs(list) do
				local row = Box(parent, name .. index, 12, y, 336, 56, nil, nil, "TextButton")
				row.ZIndex = row.ZIndex + 1
				Icon(row, entry.Icon or "globe", 16, 17, 22)
				Text(row, "Title", 54, entry.Url and 9 or 0, 266, entry.Url and 20 or 56, entry.Title, 15, look.Text)
				if entry.Url then
					Text(row, "Address", 54, 30, 266, 16, Site(entry.Url), 12, look.Blue)
				end
				OnClick(row, function() act(entry) end)
				y = y + 56
			end
			parent.CanvasSize = UDim2.new(0, 0, 0, y + 40)
			return y
		end
		local function CopyLink()
			local copy = setclipboard or toclipboard
			Toast(type(copy) == "function" and pcall(copy, Tab().Url) and "Link copied" or "This executor cannot copy")
		end
		local function Offer()
			Suggest:ClearAllChildren()
			New("TextButton", Suggest, { Name = "Floor", Size = UDim2.new(1, 0, 0, TALL * 2), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 45 })
			local typed = string.match(urlBox.Text, "^%s*(.-)%s*$")
			local wanted, list, top = string.lower(typed), {}, 8
			if typed == "" and not Tab().AtHome and Tab().Url then -- the page you are on: tap it to stay, copy or change its address
				local here = Box(Suggest, "Current", 12, 8, 336, 64, look.Paper, 20, "TextButton")
				Icon(here, "globe", 16, 21, 22)
				Text(here, "Title", 54, 12, 190, 20, Tab().Title or Tab().Url, 15, look.Text)
				Text(here, "Address", 54, 34, 190, 16, Site(Tab().Url), 12, look.Blue)
				OnClick(here, function() Edit(false) end)
				IconButton(here, "CurrentCopy", "copy", 248, 12, function() CopyLink() end)
				IconButton(here, "CurrentEdit", "edit", 290, 12, function()
					urlBox.Text = Tab().Url
					urlBox:CaptureFocus()
				end)
				top = 80
			end
			if typed ~= "" and typed ~= Tab().Url then
				table.insert(list, { Title = typed, Icon = "chrome", Typed = typed })
			else
				wanted = ""
			end
			for _, place in ipairs({ "Chrome.Bookmarks", "Chrome.History" }) do
				for _, entry in ipairs(State:Get(place)) do
					local isIn = false
					for _, other in ipairs(list) do
						isIn = isIn or other.Url == entry.Url
					end
					if #list < 9 and not isIn and string.find(string.lower(entry.Title .. " " .. entry.Url), wanted, 1, true) then
						table.insert(list, { Title = entry.Title, Url = entry.Url, Icon = place == "Chrome.History" and "history" or "star" })
					end
				end
			end
			Rows(Suggest, list, "Suggest_", function(entry)
				Edit(false)
				Browser.Go(entry.Url or entry.Typed)
			end, top)
		end
		function Edit(on)
			if on == editing then
				return
			end
			editing = on
			urlBox.Visible, urlText.Visible, safe.Visible, clear.Visible, Suggest.Visible = on, not on, not on, false, on
			glass.Visible = on
			EditSpring:SetTarget(on and 1 or 0)
			if on then
				urlBox.Text = ""
				Offer()
				Refresh()
				urlBox:CaptureFocus()
			else
				urlBox:ReleaseFocus()
				Refresh()
			end
		end
		OnClick(Pill, function() Edit(true) end)
		urlBox:GetPropertyChangedSignal("Text"):Connect(function()
			if editing then
				clear.Visible = urlBox.Text ~= ""
				Offer()
			end
		end)
		urlBox.FocusLost:Connect(function(enter)
			local typed = string.match(urlBox.Text, "^%s*(.-)%s*$")
			if enter and editing and typed ~= "" then
				Edit(false)
				Browser.Go(typed)
			end
		end)

		-- FIND IN PAGE
		local FindBar = Box(Inside, "FindBar", 0, BAR_TOP, 360, BAR, look.Back)
		FindBar.ZIndex, FindBar.Visible = 52, false
		local findBox = New("TextBox", FindBar, {
			Name = "FindBox", Size = UDim2.new(0, 170, 0, 40), Position = UDim2.new(0, 16, 0, 8), BackgroundTransparency = 1, Text = "", TextColor3 = look.Text, TextSize = 16,
			Weight = "Regular", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, PlaceholderText = "Find in page", PlaceholderColor3 = look.Second, ZIndex = 53,
			ClipsDescendants = true,
		})
		local findCount = Text(FindBar, "FindCount", 180, 8, 48, 40, "", 13, look.Second, "Regular", "Right")
		local function Find(backwards)
			if Browser.Page then
				Browser.Page.Find(findBox.Text, backwards == true)
			end
		end
		findBox:GetPropertyChangedSignal("Text"):Connect(function() Find() end)
		local function ShowFind(on)
			FindBar.Visible = on
			findBox.Text = ""
			if on then findBox:CaptureFocus() else findBox:ReleaseFocus() end
		end
		local _, up = IconButton(FindBar, "FindBefore", "forward", 232, 8, function() Find(true) end)
		local _, down = IconButton(FindBar, "FindNext", "forward", 272, 8, function() Find() end)
		up.Rotation, down.Rotation = -90, 90
		IconButton(FindBar, "FindClose", "close", 314, 8, function() ShowFind(false) end)

		-- PAGES OF CHROME ITSELF: history, bookmarks, settings
		local Sheet = Box(App, "Sheet", 360, 0, 360, TALL, look.Page)
		Sheet.ZIndex, Sheet.Visible = 60, false
		local sheetOpen = false
		local sheetScope = {}
		Keep(function() Undo(sheetScope) end)
		local sheetGone -- what to do when it closes
		local sheetUp -- the page above this one
		local SheetSpring = Spring.new(0, Motion.SettingsPage, function(p)
			Sheet.Position = UDim2.new(1 - math.clamp(p, 0, 1), 0, 0, 0)
			Sheet.Visible = p > 0.001
		end)
		local function CloseSheet()
			sheetOpen, sheetUp = false, nil
			SheetSpring:SetTarget(0)
			if sheetGone then
				sheetGone()
				sheetGone = nil
			end
		end
		local function SheetBack()
			if sheetUp then sheetUp() else CloseSheet() end
		end
		local function OpenSheet(title, up)
			Undo(sheetScope) -- what the page before had tied to the settings
			Sheet:ClearAllChildren()
			sheetUp = up
			New("TextButton", Sheet, { Name = "Floor", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 60 })
			IconButton(Sheet, "SheetBack", "back", 8, BAR_TOP + 8, SheetBack)
			Text(Sheet, "SheetTitle", 60, BAR_TOP + 8, 280, 40, title, 20, look.Text, "Medium")
			local list = New("ScrollingFrame", Sheet, {
				Name = "SheetList", Size = UDim2.new(1, 0, 1, -PAGE_TOP), Position = UDim2.new(0, 0, 0, PAGE_TOP), BackgroundTransparency = 1, BorderSizePixel = 0,
				ScrollBarThickness = 0, ZIndex = 61,
			})
			sheetOpen = true
			SheetSpring:SetTarget(1)
			return list
		end
		local function Links(title, entries, empty)
			local list = OpenSheet(title)
			if #entries == 0 then
				Text(list, "Empty", 0, 200, 360, 24, empty, 15, look.Second, "Regular", "Center")
			end
			Rows(list, entries, "Link_", function(entry)
				CloseSheet()
				Browser.Go(entry.Url)
			end, 4)
		end
		local function ClearData(up)
			local list = OpenSheet("Delete browsing data", up)
			local text = Text(list, "What", 24, 8, 312, 60, "History, cookies and saved files of all sites. Your bookmarks stay. All tabs go back to the start.", 14, look.Second)
			text.TextWrapped = true
			local go = Box(list, "ClearNow", 24, 84, 312, 44, look.Blue, 22, "TextButton")
			Text(go, "Word", 0, 0, 312, 44, "Delete data", 15, look.OnBlue, "Medium", "Center")
			OnClick(go, function()
				CloseSheet()
				Browser.Clear()
				Refresh()
				Toast("Browsing data deleted")
			end)
		end
		-- Settings: a list of pages like in the real app, with everything that does something here
		local function ChromeSettings()
			local before, real = State:Get("Chrome.Images"), State:Get("Chrome.Real")
			local Root
			local function Page(title) -- a page below the first one; what it ties to a setting goes with it
				local outer = Scope
				local list = OpenSheet(title, Root)
				Scope = sheetScope
				return list, function() Scope = outer end
			end
			local function Engines()
				local list, done = Page("Search engine")
				Box(list, "Card", 12, 4, 336, #Browser.Engines * 56, look.Paper, 20)
				for index, engine in ipairs(Browser.Engines) do
					local row = Box(list, "Engine_" .. engine[1], 12, 4 + (index - 1) * 56, 336, 56, nil, nil, "TextButton")
					row.ZIndex = row.ZIndex + 1
					local ring = Box(row, "Ring", 18, 18, 20, 20, nil, 10)
					local line = Stroke(ring, look.Second, 2, 0)
					local dot = Box(ring, "Dot", 5, 5, 10, 10, look.Blue, 5)
					Text(row, "Title", 56, 0, 260, 56, engine[1], 16, look.Text)
					State:Bind("Chrome.Engine", function(name)
						dot.Visible = name == engine[1]
						line.Color = name == engine[1] and look.Blue or look.Second
					end)
					OnClick(row, function() State:Set("Chrome.Engine", engine[1]) end)
				end
				done()
			end
			local function SiteSettings()
				local list, done = Page("Site settings")
				Box(list, "Card", 12, 4, 336, 204, look.Paper, 20)
				for index, option in ipairs({
					{ "Images", "Chrome.Images", "Off: saves time and memory", true, false },
					{ "Live pages", "Chrome.Live", "Shows what is new while you read", true, false },
					{ "Real websites", "Chrome.Real", Helper.Ready and "The web helper on your PC runs them" or "Needs the web helper on your PC", true, false },
				}) do
					local row = Box(list, "Option_" .. option[1], 12, 4 + (index - 1) * 68, 336, 68)
					row.ZIndex = row.ZIndex + 1
					Text(row, "Title", 16, 12, 250, 22, option[1], 16, look.Text)
					Text(row, "Note", 16, 36, 258, 18, option[3], 12, look.Second)
					local path = option[2]
					local function Is(value)
						return value == option[4]
					end
					CreateSwitch(row, {
						On = look.Blue, Off = look.Line,
						Get = function() return Is(State:Get(path)) end, Set = function(on) State:Set(path, on and option[4] or not on and option[5]) end,
						Bind = function(callback) State:Bind(path, function(value) callback(Is(value)) end) end,
					})
				end
				done()
			end
			local function About()
				local list = OpenSheet("About Chrome", Root)
				local note = Text(list, "About", 24, 8, 312, 220, "With the web helper on your PC you see the real websites, scripts and videos included: a hidden Microsoft Edge runs them. Without it the phone reads pages by itself, and they look simple.\n\n"
					.. "Don't sign in anywhere and don't type passwords or card numbers: other scripts in Roblox can read along.", 14, look.Second)
				note.TextWrapped, note.TextYAlignment = true, Enum.TextYAlignment.Top
			end
			function Root()
				local list = OpenSheet("Settings")
				local y = 0
				for _, group in ipairs({
					{ "Basics", { "Engine", "Search engine", State:Get("Chrome.Engine"), Engines }, { "Privacy", "Delete browsing data", "History, cookies, saved files", function() ClearData(Root) end } },
					{ "Advanced", { "Sites", "Site settings", "Images", SiteSettings }, { "About", "About Chrome", nil, About } },
				}) do
					Text(list, "Head", 28, y + 8, 300, 28, group[1], 14, look.Blue, "Medium")
					y = y + 40
					Box(list, "Card", 12, y, 336, (#group - 1) * 64, look.Paper, 20)
					for index = 2, #group do
						local entry = group[index]
						local row = Box(list, "Set_" .. entry[1], 12, y, 336, 64, nil, nil, "TextButton")
						row.ZIndex = row.ZIndex + 1
						Text(row, "Title", 16, entry[3] and 11 or 0, 290, entry[3] and 22 or 64, entry[2], 16, look.Text)
						if entry[3] then
							Text(row, "Note", 16, 34, 290, 18, entry[3], 13, look.Second)
						end
						OnClick(row, entry[4])
						y = y + 64
					end
					y = y + 8
				end
				list.CanvasSize = UDim2.new(0, 0, 0, y + 30)
			end
			Root()
			sheetGone = function()
				if before ~= State:Get("Chrome.Images") or real ~= State:Get("Chrome.Real") then
					Browser.Drop()
					Browser.Switch(Browser.At)
				end
			end
		end

		-- THE MENU of the three dots
		local Away = Box(App, "MenuAway", 0, 0, 360, TALL, nil, nil, "TextButton")
		Away.ZIndex, Away.Visible = 55, false
		local Menu = New("CanvasGroup", App, {
			Name = "ChromeMenu", Size = UDim2.new(0, 256, 0, 10), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0, 352, 0, BAR_TOP + 6), BackgroundColor3 = look.Menu,
			ZIndex = 56, Visible = false,
		})
		Round(Menu, 16)
		local menuScale = New("UIScale", Menu, { Scale = 1 })
		local menuOpen = false
		local MenuSpring = Spring.new(0, Motion.Menu, function(p)
			menuScale.Scale = Lerp(0.7, 1, p)
			Menu.GroupTransparency = 1 - math.clamp(p, 0, 1)
			Menu.Visible = p > 0.01
		end)
		local function ShowMenu(on)
			menuOpen = on
			Away.Visible = on
			MenuSpring:SetTarget(on and 1 or 0)
		end
		OnClick(Away, function() ShowMenu(false) end)
		local function OpenMenu()
			for _, part in ipairs(Menu:GetChildren()) do
				if part:IsA("GuiObject") then
					part:Destroy()
				end
			end
			local tab = Tab()
			local hasPage = not tab.AtHome and Browser.Page ~= nil
			local saved = tab.Url and Browser.BookmarkOf(tab.Url)
			local function Entry(name, button, act, works)
				button.Name = "Menu_" .. name
				OnClick(button, function()
					if works then
						ShowMenu(false)
						act()
					end
				end)
			end
			for index, top in ipairs({
				{ "Forward", "forward", tab.AtHome and tab.Url ~= nil or hasPage and tab.History.List[tab.History.At + 1] ~= nil, function()
					if tab.AtHome then
						tab.AtHome = false
						Browser.Switch(Browser.At)
						Refresh()
					else
						Browser.Page.Travel(1)
					end
				end },
				{ "Bookmark", saved and "starred" or "star", hasPage, function()
					local list = State:Get("Chrome.Bookmarks")
					if saved then table.remove(list, saved) else table.insert(list, 1, { Url = tab.Url, Title = tab.Title or tab.Url }) end
					State:Set("Chrome.Bookmarks", list)
					Toast(saved and "Bookmark removed" or "Bookmarked")
				end },
				{ "Download", "download", false, function() end },
				{ "Info", "info", hasPage, function()
					Toast(Site(tab.Url) .. (string.sub(tab.Url, 1, 6) == "https:" and ": connection is secure" or ": connection is NOT secure"))
				end },
				tab.Loading and { "Stop", "close", hasPage, function() Browser.Page.Stop() end } or { "Reload", "reload", hasPage, function() Browser.Go(nil, true) end },
			}) do
				local button = Box(Menu, "Top", 8 + (index - 1) * 48, 4, 48, 48, nil, nil, "TextButton")
				Icon(button, top[2], 12, 12, 24, saved and index == 2 and look.Blue).ImageTransparency = top[3] and 0 or 0.65
				Entry(top[1], button, top[4], top[3])
			end
			Box(Menu, "Line", 0, 55, 256, 1, look.Line)
			local y = 60
			for _, item in ipairs({
				{ "NewTab", "New tab", "window", true, function() AddTab() end },
				{ "NewSecret", "New Incognito tab", "incognito", true, function() AddTab(true) end },
				"line",
				{ "History", "History", "history", true, function() Links("History", State:Get("Chrome.History"), "Pages you visit show up here") end },
				{ "Clear", "Delete browsing data", "delete", true, function() ClearData() end },
				"line",
				{ "Bookmarks", "Bookmarks", "starred", true, function() Links("Bookmarks", State:Get("Chrome.Bookmarks"), "Tap the star in the menu to keep a page") end },
				{ "Recent", "Recent tabs", "recent", true, function() Links("Recent tabs", Browser.Closed, "Tabs you close show up here") end },
				"line",
				{ "Share", "Share...", "share", hasPage, CopyLink },
				{ "Find", "Find in page", "find", hasPage, function() ShowFind(true) end },
				{ "Reading", "Reading mode", "bookmarks", hasPage, function()
					tab.Reading = not tab.Reading
					if Browser.Page.SetReading and not Browser.IsReal(tab) then
						Browser.Page.SetReading()
					else -- the real page has none: the phone reads it by itself then
						Browser.Drop(tab)
						Browser.Go()
					end
				end, tab.Reading == true },
				{ "Desktop", "Desktop site", "desktop", hasPage, function()
					tab.Desktop = not tab.Desktop
					Browser.Drop(tab)
					Browser.Go()
				end, tab.Desktop == true },
				"line",
				{ "Settings", "Settings", "settings", true, ChromeSettings },
			}) do
				if item == "line" then
					Box(Menu, "Line", 0, y + 4, 256, 1, look.Line)
					y = y + 9
				else
					local row = Box(Menu, "Item", 0, y, 256, 46, nil, nil, "TextButton")
					Icon(row, item[3], 16, 12, 22).ImageTransparency = item[4] and 0 or 0.65
					Text(row, "Title", 54, 0, 150, 46, item[2], 15, look.Text).TextTransparency = item[4] and 0 or 0.6
					if item[6] ~= nil then -- a box to tick
						local tick = Box(row, "Tick", 220, 14, 18, 18, item[6] and look.Blue or nil, 3)
						Stroke(tick, item[6] and look.Blue or look.Second, 2, item[4] and 0 or 0.6)
						if item[6] then
							Icon(tick, "check", 0, 0, 18, look.OnBlue)
						end
					end
					Entry(item[1], row, item[5], item[4])
					y = y + 46
				end
			end
			Menu.Size = UDim2.new(0, 256, 0, y + 6)
			ShowMenu(true)
		end
		local menuButton = IconButton(Buttons, "MenuButton", nil, 314, 8, OpenMenu)
		for dot = 0, 2 do
			Box(menuButton, "Dot", 18, 12 + dot * 6, 4, 4, look.Icon, 2)
		end

		-- Everything that depends on the tab
		function Refresh()
			local tab = Tab()
			Wake()
			if Browser.Page then
				Browser.Page.Frame.Parent = PageHost
			end
			local ground = (tab.AtHome or editing) and look.Page or look.Back
			Window.BackgroundColor3, Bar.BackgroundColor3, Home.BackgroundColor3 = ground, ground, look.Page
			barLine.Visible = not tab.AtHome and not editing
			homeButton.Visible, addButton.Visible, avatar.Visible = not tab.AtHome, not tab.AtHome, tab.AtHome and not tab.Secret
			secretPage.Visible = tab.Secret == true
			local last = State:Get("Chrome.History")[1]
			resume.Visible = last ~= nil
			resumeTitle.Text, resumeSite.Text = last and last.Title or "", last and Site(last.Url) or ""
			EditSpring.OnUpdate(EditSpring.Value)
			Home.Visible = tab.AtHome == true
			Problem.Visible = not tab.AtHome and tab.Error ~= nil
			problemText.Text = Site(tab.Url) .. "\n" .. (tab.Error or "")
			progress.Visible = not tab.AtHome and tab.Loading == true
			if progress.Visible then
				ProgressSpring:SetTarget(tab.Progress or 0)
			else
				ProgressSpring:SnapTo(0)
			end
			urlText.Text = tab.AtHome and "Search or type URL" or Site(tab.Url)
			urlText.TextColor3 = tab.AtHome and look.Second or look.Text
			safe.Visible = not editing
			safe.Image = Asset("Chrome/cr_" .. (tab.Secret and tab.AtHome and "incognito" or string.sub(tab.Url or "", 1, 5) == "http:" and "unsafe" or "tune") .. ".png")
			local normal = 0
			for _, other in ipairs(Browser.Tabs) do
				normal = normal + (other.Secret and 0 or 1)
			end
			gridCount.Text = tostring(normal)
			count.Text = tostring(tab.Secret and #Browser.Tabs - normal or normal)
			if (tab.Secret == true) ~= isSecret then -- incognito is dark: everything is drawn again
				task.delay(0, Paint)
			end
		end
		Browser.Tell = function(what, tab, value)
			if tab ~= Tab() then
				return
			elseif what == "Open" then
				TakePicture()
				Browser.NewTab(value, tab.Secret)
			elseif what == "File" then
				TakePicture()
				Browser.NewTab(value.url, tab.Secret, value.name or true)
			elseif what == "External" then
				Toast("This link needs another app")
			elseif what == "Scripts" then
				Toast("This button needs a script. Start the web helper on your PC for that")
			elseif what == "Found" then
				findCount.Text = findBox.Text == "" and "" or value.index .. "/" .. value.count
				return
			end
			Refresh()
		end
		Keep(function() Browser.Tell = nil end)
		Refresh()

		back = function()
			local tab = Tab()
			if menuOpen then
				ShowMenu(false)
			elseif sheetOpen then
				SheetBack()
			elseif editing then
				Edit(false)
			elseif FindBar.Visible then
				ShowFind(false)
			elseif GridSpring.Target == 1 then
				OpenGrid(false)
			elseif tab.AtHome then
				return false
			elseif Browser.Page and tab.History.At > 1 then
				Browser.Page.Travel(-1)
			else
				tab.AtHome = true
				Refresh()
			end
			return true
		end
	end

	-- Drawn again when dark mode changes; the page itself moves over
	local mine, isDark, gone = {}, nil, false
	function Paint()
		local secret = Browser.Tabs[Browser.At].Secret == true
		local dark = secret or ControlCenter.IsOn("Dark mode") == true
		if dark == isDark and secret == isSecret or gone then
			return
		end
		isDark, isSecret = dark, secret
		local look = dark and LOOK.Dark or LOOK.Light
		SetAppTheme(dark, look.Back)
		Undo(mine)
		local before = Scope
		Scope = mine
		Draw(look)
		Scope = before
	end
	State:Bind("QuickSettings.Toggles", Paint)
	Keep(function()
		gone = true
		Undo(mine)
	end)

	-- the page stays alive for a while after you leave
	Browser.Left = nil
	Keep(function()
		local left = {}
		Browser.Left = left
		task.delay(Motion.ChromeStays, function()
			if Browser.Left == left then
				Browser.Drop()
			end
		end)
	end)
	if not Browser.Tabs[Browser.At].AtHome and not Browser.Page then
		Browser.Go()
	end
end

-- TIKTOK --------------------------------------------------------------
-- The real TikTok, run by the web helper. Its page for phones sends you to the app store after a few videos, its page for computers
-- doesn't. That one has a menu on the left, 80 wide, and a video the shape of a phone: so the video fills the screen and the menu waits outside.
do
	local LEFT, TOP, SHOWN, FEED = 80, 8, 412, "https://www.tiktok.com/foryou"
	local BLACK = RGB(0, 0, 0)
	local TALL = SCREEN_H / SCREEN_W * 360
	local ROOM = TALL - BAR_TOP - 20 -- between the clock and the line you swipe
	local KIND = { Name = "TikTok", Width = 500, View = math.floor(ROOM * SHOWN / 360 + 2 * TOP + 0.5), Shown = SHOWN }
	KIND.Step = 600 -- one step of the mouse wheel: the next video. With less the page jumps back to the same one
	function KIND.IsFeed(url)
		return string.find(url, "tiktok%.com/foryou") ~= nil or string.find(url, "tiktok%.com/following") ~= nil or string.find(url, "/video/", 1, true) ~= nil
	end
	local tab, left -- its page, and the last time you left it
	local function End()
		if tab then
			Browser.End(tab.Page)
			tab = nil
		end
	end
	Keep(End)

	Views["TikTok"] = function()
		HeaderBar.Visible = false
		Keep(function() HeaderBar.Visible = true end)
		SetAppTheme(true, BLACK)
		local App = Keep(New("Frame", Stage, {
			Name = "TikTokApp", Size = UDim2.new(0, 360, 0, TALL), BackgroundColor3 = BLACK, ClipsDescendants = true, ZIndex = 36,
		}))
		New("UIScale", App, { Scale = SCREEN_W / 360 })

		-- What you see while there is no video: the sign of TikTok, what is wrong and a button
		local Note = New("Frame", App, { Name = "TikTokNote", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 37 })
		local sign = AssetEngine.CreateIcon("TikTok", 72, Note)
		sign.AnchorPoint, sign.Position, sign.ZIndex = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 270), 38
		local text = Label(Note, "", 14, RGB(170, 170, 175), "Regular", UDim2.new(0, 280, 0, 100), UDim2.new(0, 40, 0, 366), "Center")
		text.Name, text.TextWrapped, text.TextYAlignment = "NoteText", true, Enum.TextYAlignment.Top
		local again = New("TextButton", Note, {
			Name = "NoteButton", Size = UDim2.new(0, 120, 0, 38), Position = UDim2.new(0, 120, 0, 480), BackgroundColor3 = RGB(254, 44, 85), Text = "Try again",
			TextColor3 = WHITE, TextSize = 14, Weight = "SemiBold", AutoButtonColor = false, ZIndex = 38,
		})
		Round(again, 6)
		Pressable(again, again)

		local Screen = New("Frame", App, {
			Name = "TikTokScreen", Size = UDim2.new(1, 0, 0, ROOM), Position = UDim2.new(0, 0, 0, BAR_TOP), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 39,
		})
		local Holder = New("Frame", Screen, { Name = "Holder", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 1 })
		local beside = New("TextButton", Screen, { -- a tap on the video puts the menu back
			Name = "TikTokBeside", Size = UDim2.new(1, 0, 1, 0), Position = UDim2.new(0, 72 * 360 / SHOWN, 0, 0), BackgroundTransparency = 1, Text = "",
			AutoButtonColor = false, Visible = false, ZIndex = 5,
		})
		local menu = New("TextButton", Screen, {
			Name = "TikTokMenu", Size = UDim2.new(0, 36, 0, 36), Position = UDim2.new(1, -46, 0, 8), BackgroundColor3 = BLACK, BackgroundTransparency = 0.65, Text = "", -- on the right: search opens on the left
			AutoButtonColor = false, ZIndex = 6,
		})
		Round(menu)
		Pressable(menu, menu)
		for line = 0, 2 do
			Round(New("Frame", menu, {
				Name = "Line", Size = UDim2.new(0, 16, 0, 2), Position = UDim2.new(0, 10, 0, 11 + line * 6), BackgroundColor3 = WHITE, ZIndex = 7,
			}))
		end
		local MenuSpring = Spring.new(0, Motion.TikTokMenu, function(out) -- 0 = the video fills the screen, 1 = the menu of the page is there
			Holder.Position = UDim2.new(0, -LEFT * (1 - out) * 360 / SHOWN, 0, -TOP * 360 / SHOWN)
		end)
		MenuSpring:SnapTo(0)
		local function ShowMenu(on)
			MenuSpring:SetTarget(on and 1 or 0)
			beside.Visible, menu.Visible = on, not on
		end
		OnClick(menu, function() ShowMenu(true) end)
		OnClick(beside, function() ShowMenu(false) end)

		local opened = os.clock()
		local function Refresh()
			local problem = tab and tab.Error
			local wrong = not Helper.Ready or problem ~= nil
			Note.Visible = wrong or not tab or not tab.Page.Drawn
			Screen.Visible = tab ~= nil and not wrong
			again.Visible = Helper.Ready and wrong
			if Helper.Ready then
				text.Text = problem or ""
			elseif os.clock() - opened < 2 then
				text.Text = "Looking for the web helper..."
			else
				text.Text = "TikTok runs on your PC, in the web helper. Start StartWebHelper.cmd there and TikTok opens by itself. On a mobile phone it can't run."
			end
		end
		local function Start() -- the page, or the page again after the helper was gone
			if not Helper.Ready then
				return
			elseif not tab then
				tab = { App = KIND, History = NewHistory() }
				tab.Page = MakeRealPage(tab)
				tab.Page.Load({ Url = FEED })
			elseif not tab.Page.Id then
				tab.Page.Load({ Url = tab.Url }, true)
			end
			tab.Page.Frame.Parent = Holder
			tab.Page.Lifted = function()
				if MenuSpring.Target == 1 then
					ShowMenu(false)
				end
			end
		end
		OnClick(again, function() tab.Page.Load({ Url = tab.Url }, true) end)
		Browser.Tell = function(what, whose, value)
			if whose ~= tab then
				return
			elseif what == "Open" and string.find(value .. "/", "^https://[%w%-%.]*%f[%w]tiktok%.com/") then
				tab.Page.Load({ Url = value })
			elseif what == "Open" or what == "File" then
				Browser.NewTab(what == "File" and value.url or value, false, what == "File" and (value.name or true) or nil)
				ApplicationsManager.OpenApp("Chrome")
				return
			end
			Refresh()
		end
		Keep(function() Browser.Tell = nil end)
		AppBack = function()
			if MenuSpring.Target == 1 then
				ShowMenu(false)
			elseif tab and Helper.Ready and not tab.Error and tab.History.At > 1 then
				tab.Page.Travel(-1)
			else
				return false
			end
			return true
		end

		left = nil
		Keep(function()
			if tab then
				tab.Page.Frame.Parent, tab.Page.Lifted = nil, nil
			end
			local now = {}
			left = now
			task.delay(Motion.ChromeStays, function()
				if left == now then
					End()
				end
			end)
		end)
		Start()
		Refresh()
		EverySecond(function()
			Start()
			Refresh()
		end)
	end
end

-- SAVED VIDEOS --------------------------------------------------------
-- Roblox can only play a video that it still holds itself, not a file. So the helper gets the file and plays it on a page.
-- Returns a function that ends it, or nil when it can't be played.
function Gallery.PlayFile(photo, parent, height)
	if not (Helper.Ready and Helper.Videos) then
		Toast("Roblox can't play video files. Start the web helper on your PC to see this one")
		return nil
	end
	local ok, data = pcall(readfile, photo.File)
	if not ok or not data then
		Toast("The file is gone")
		return nil
	end
	local encode, PIECE = base64_encode or crypt and crypt.base64encode, 1500000
	if not encode then
		Toast("This executor can't hand videos to the web helper")
		return nil
	end
	for at = 0, #data - 1, PIECE do
		Helper.Send({ t = "film", at = at, data = encode(string.sub(data, at + 1, at + PIECE)) })
	end
	local tab = {
		App = { Name = ApplicationsManager.Current, IsFilm = true, Width = 360, View = math.floor(height * 360 / SCREEN_W), Shown = 360, IsFeed = function() return false end },
		History = NewHistory(),
	}
	tab.Page = MakeRealPage(tab)
	local holder = New("Frame", parent, { Name = "Holder", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 59 })
	New("UIScale", holder, { Scale = SCREEN_W / 360 })
	tab.Page.Frame.Parent = holder
	tab.Page.Load({ Url = "film" })
	return function()
		Browser.End(tab.Page)
		holder:Destroy()
	end
end

-- ROBLOX --------------------------------------------------------------
-- A test: real games of Roblox, in the version for browsers ("Web Play"). The web helper runs them in a Chrome of its own.
do
	local BLACK, HOME = RGB(0, 0, 0), "https://www.roblox.com/home"
	local TALL = SCREEN_H / SCREEN_W * 360
	local ROOM = TALL - BAR_TOP - 20 -- between the clock and the line you swipe
	local KIND = { Name = "Roblox", IsGame = true, Width = 480, View = math.floor(ROOM * 480 / 360), IsFeed = function() return false end }
	local tab, left, signedOut
	local function End()
		if tab then
			Browser.End(tab.Page)
			tab = nil
		end
	end
	Keep(End)

	Views["Roblox"] = function()
		HeaderBar.Visible = false
		Keep(function() HeaderBar.Visible = true end)
		SetAppTheme(true, BLACK)
		local App = Keep(New("Frame", Stage, {
			Name = "RobloxApp", Size = UDim2.new(0, 360, 0, TALL), BackgroundColor3 = BLACK, ClipsDescendants = true, ZIndex = 36,
		}))
		New("UIScale", App, { Scale = SCREEN_W / 360 })
		local Note = New("Frame", App, { Name = "RobloxNote", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 37 })
		local sign = AssetEngine.CreateIcon("Roblox", 72, Note)
		sign.AnchorPoint, sign.Position, sign.ZIndex = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 250), 38
		local text = Label(Note, "", 14, RGB(170, 170, 175), "Regular", UDim2.new(0, 290, 0, 130), UDim2.new(0, 35, 0, 346), "Center")
		text.Name, text.TextWrapped, text.TextYAlignment = "NoteText", true, Enum.TextYAlignment.Top
		local again = New("TextButton", Note, {
			Name = "NoteButton", Size = UDim2.new(0, 120, 0, 38), Position = UDim2.new(0, 120, 0, 490), BackgroundColor3 = RGB(51, 95, 255), Text = "Try again",
			TextColor3 = WHITE, TextSize = 14, Weight = "SemiBold", AutoButtonColor = false, ZIndex = 38,
		})
		Round(again, 6)
		Pressable(again, again)
		local Screen = New("Frame", App, {
			Name = "RobloxScreen", Size = UDim2.new(1, 0, 0, ROOM), Position = UDim2.new(0, 0, 0, BAR_TOP), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 39,
		})

		local opened = os.clock()
		local function Refresh()
			local ready = Helper.Ready and Helper.Games
			local problem = signedOut and "You are not signed in. On your PC, double-click RobloxSignIn.cmd in the folder web-helper, sign in there and close that window. Then tap Try again."
				or tab and tab.Error
			local wrong = not ready or problem ~= nil and problem ~= false
			Note.Visible = wrong or not tab or not tab.Page.Drawn
			Screen.Visible = tab ~= nil and not wrong
			again.Visible = ready and wrong
			if ready then
				text.Text = problem or "Starting Chrome..."
			elseif Helper.Ready then
				text.Text = "This web helper can't run games yet. Close its window on your PC and start the new StartWebHelper.cmd."
			elseif os.clock() - opened < 2 then
				text.Text = "Looking for the web helper..."
			else
				text.Text = "Games run on your PC, in the web helper. Start StartWebHelper.cmd there and Roblox opens by itself. On a mobile phone it can't run."
			end
		end
		local function Start()
			if not (Helper.Ready and Helper.Games) or signedOut then
				return
			elseif not tab then
				tab = { App = KIND, History = NewHistory() }
				tab.Page = MakeRealPage(tab)
				tab.Page.Load({ Url = HOME })
			elseif not tab.Page.Id and not tab.Error then
				tab.Page.Load({ Url = HOME }, true)
			end
			tab.Page.Frame.Parent = Screen
		end
		OnClick(again, function()
			End()
			signedOut = nil
			Start()
			Refresh()
		end)
		Browser.Tell = function(_, whose)
			if whose ~= tab then
				return
			end
			local place = string.match(tab.Url or "", "^https://www%.roblox%.com(/[^?#]*)")
			if place and (place == "/" or string.find(string.lower(place), "^/login") or string.find(string.lower(place), "^/createaccount")) then
				signedOut = true
				task.defer(function() -- Chrome ends, so the window where you sign in can use its folder
					End()
					Refresh()
				end)
			end
			Refresh()
		end
		Keep(function() Browser.Tell = nil end)
		AppBack = function()
			if tab and tab.Page.Id and not tab.Error and (tab.Page.Under or tab.History.At > 1) then
				Helper.Send({ t = "travel", tab = tab.Page.Id, by = -1 })
				return true
			end
			return false
		end
		left = nil
		Keep(function()
			if tab then
				tab.Page.Frame.Parent = nil
			end
			local now = {}
			left = now
			task.delay(Motion.RobloxStays, function()
				if left == now then
					End()
				end
			end)
		end)
		Start()
		Refresh()
		EverySecond(function()
			Start()
			Refresh()
		end)
	end
end
end

--=====================================================================
-- OPENING AND CLOSING
--=====================================================================

local shown -- app inside the window, also while it is still closing
-- where the window is going: "full", "icon", "away" (no icon here), "pill" (its live alert), "card" (recent apps) or "gone" (thrown away)
local goal = "icon"
Window.Homeward = { icon = true, away = true, pill = true }
local MIDDLE = Vector2.new(SCREEN_W / 2, SCREEN_H / 2)

-- Where the icon of an app is once the home screen is back to full size, and whether it can be seen on this page.
-- Nothing for apps without an icon.
local function FindIcon(name)
	local center = Chassis2D.IconPlace(name)
	return center, center ~= nil and center.X > 0 and center.X < SCREEN_W
end

-- An app that opens out of a live alert or a button while another app is open: a picture of the old one stays behind it
function Window.KeepUnder()
	Window.DropUnder()
	Window.Under = New("CanvasGroup", Display, {
		Name = "AppUnder", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Host.BackgroundColor3, ZIndex = 34,
	})
	Stage:Clone().Parent = Window.Under
end
function Window.DropUnder(slowly)
	local under = Window.Under
	Window.Under = nil
	if under and slowly then
		Fade(under, 0.2, { GroupTransparency = 1 })
		task.delay(0.25, function() under:Destroy() end)
	elseif under then
		under:Destroy()
	end
end

-- Two springs move the window: its size (0 = icon, 1 = full screen) and where its middle is.
-- A finger holds both, so the window can be carried anywhere and thrown from there.
-- Two more follow by themselves: the round corners and the shape.
local WindowSpring, PlaceSpring, DrawWindow

-- shape 0: square like the icon when small, taller as it grows. shape 1: always as tall as the screen would be.
-- Below 0: flatter than that, for the live alert.
local function WindowSize(p, shape)
	local width = math.max(Lerp(ICON_SIZE, SCREEN_W, p), Lerp(ICON_SIZE * 0.94, 10, math.clamp(shape, 0, 1)))
	local tall = SCREEN_H / SCREEN_W
	return width, width * math.max(Lerp(Lerp(1, tall, p), tall, shape), 0.2)
end
function Window.Flat(width, height) -- the other way round: size and shape of a window with these sides
	local p, tall = (width - ICON_SIZE) / (SCREEN_W - ICON_SIZE), SCREEN_H / SCREEN_W
	local own = Lerp(1, tall, p)
	return p, (height / width - own) / (tall - own)
end
local AWAY = {
	Size = (Motion.AwaySize * SCREEN_W - ICON_SIZE) / (SCREEN_W - ICON_SIZE), -- smaller than an icon, so below 0
	Place = Vector2.new(MIDDLE.X, SCREEN_H * Motion.AwayY),
}
local function WindowCorner(p)
	return Lerp(ICON_SIZE * ICON_CORNER, 38, math.clamp(p, 0, 1))
end

local CornerSpring = Spring.new(0, Motion.CornersClose, function(p)
	Window.Corner.CornerRadius = UDim.new(0, WindowCorner(p))
end)
local ShapeSpring = Spring.new(0, Motion.Shape, function()
	if WindowSpring then
		DrawWindow(WindowSpring.Value)
	end
end)
local Finish -- the window has arrived
local AwaySpring = Spring.new(0, Motion.Away, function() -- 1 = it is going away, or was
	if WindowSpring then
		DrawWindow(WindowSpring.Value)
	end
end)
local function Follow(spring, target, config)
	spring.Config = config
	if spring.Target ~= target then
		spring:SetTarget(target)
	end
end

-- The home screen behind the apps: 0 = there, 1 = small, and melted into the blurred wallpaper.
-- Roblox cannot blur what is on the screen, so the blur is a row of finished pictures that fade into each other:
-- the wallpaper has four levels, every icon and clock digit has two soft copies (Assets/Blur_v6).
local HomeSpring
do
	local Veils = {}
	Chassis2D.HomeVeils = Veils
	for index = 1, #Motion.HomeBlur do
		Veils[index] = New("ImageLabel", Chassis2D.HomeScreen, {
			Name = "HomeVeil" .. index, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ImageTransparency = 1, ZIndex = 13,
			ScaleType = Enum.ScaleType.Stretch, Visible = false,
		})
	end
	BlurEngine.Subscribe(function(ok)
		for index, veil in ipairs(Veils) do
			veil.Image = ok and BlurEngine.Images[({ 1, 2, 3, 5 })[index]] or ""
		end
	end)

	local SoftLayer = New("Frame", Chassis2D.HomeScreen, {
		Name = "HomeSoft", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 16, Visible = false,
	})
	local Softs = {}
	local function AddSoft(source, name, room) -- room: empty space around the picture in its file, as parts of its own size
		local little, lot = Asset("Blur_v6/" .. name .. "_1.png"), Asset("Blur_v6/" .. name .. "_2.png")
		if little == "" or lot == "" then
			return
		end
		local box = New("Frame", SoftLayer, { Name = "Soft_" .. name, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 })
		local soft = { Source = source, Box = box, Room = room }
		for key, image in pairs({ Little = little, Lot = lot }) do
			soft[key] = New("ImageLabel", box, {
				Name = key, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ImageTransparency = 1, Image = image,
				ScaleType = Enum.ScaleType.Stretch,
			})
			local glass = source:FindFirstChildOfClass("UIGradient")
			if glass then
				glass:Clone().Parent = soft[key]
			end
		end
		Softs[#Softs + 1] = soft
		return soft
	end
	for name, icon in pairs(AppIcons) do
		local key = string.gsub(string.lower(name), "%s+", "")
		AddSoft(icon, ICON_ALIASES[key] or ICON_FILES[key] or key, Vector2.new(3, 3))
	end
	for index = 1, 4 do
		local digit = Chassis2D.HomeContent:FindFirstChild("CenteredClock", true):FindFirstChild("Digit" .. index)
		local soft = AddSoft(digit, "home_0", Vector2.new(156 / 60, 267 / 171))
		if soft then
			local function Follow()
				local number = string.match(digit.Fallback.Text, "%d") or "0"
				soft.Little.Image = Asset("Blur_v6/home_" .. number .. "_1.png")
				soft.Lot.Image = Asset("Blur_v6/home_" .. number .. "_2.png")
			end
			Keep(digit.Fallback:GetPropertyChangedSignal("Text"):Connect(Follow))
			Follow()
		end
	end

	-- The blur that grows with the pull
	do
		local Haze = New("CanvasGroup", Display, {
			Name = "Haze", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 36, Visible = false,
		})
		local copies = {}
		local function Drop()
			Haze.Visible = false
			for _, copy in pairs(copies) do
				copy:Destroy()
			end
			table.clear(copies)
		end
		-- takes everything out of a copy that cannot be seen in the original
		local function Thin(copy, original, screen)
			local parts, originals = copy:GetChildren(), original:GetChildren()
			if #parts ~= #originals or original:FindFirstChildOfClass("UIListLayout") or original:FindFirstChildOfClass("UIGridLayout") then
				return
			end
			for index, part in ipairs(originals) do
				if part:IsA("GuiObject") then
					local at, size = part.AbsolutePosition - screen.AbsolutePosition, part.AbsoluteSize
					local inside = at.X < screen.AbsoluteSize.X and at.Y < screen.AbsoluteSize.Y and at.X + size.X > 0 and at.Y + size.Y > 0
					if part.Visible and (inside or not part.ClipsDescendants and #part:GetChildren() > 0) then
						if part:IsA("ScrollingFrame") then
							parts[index].ScrollingEnabled = false
						end
						Thin(parts[index], part, part.ClipsDescendants and size.X > 0 and part or screen)
					else
						parts[index]:Destroy()
					end
				end
			end
		end
		Window.Thin = Thin
		local function Take()
			if Stage:FindFirstChildWhichIsA("ViewportFrame", true) then
				return -- the camera's picture of the game is far too much to copy
			end
			local first = New("CanvasGroup", nil, {
				Name = "Copy1", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Host.BackgroundColor3, BackgroundTransparency = Host.BackgroundTransparency,
			})
			local page = Stage:Clone()
			Thin(page, Stage, Display)
			page.Parent = first
			local count = math.min(Motion.HazeCopies, math.floor(Motion.HazeParts / #first:GetDescendants()))
			if count < 3 then
				first:Destroy()
				return
			end
			for index = 1, count do
				local copy = index == 1 and first or first:Clone()
				copy.Name = "Copy" .. index
				copy.GroupTransparency = 1 - 1 / index -- so that each of them counts the same
				copy.ZIndex = index
				copy.Parent = Haze
				copies[index] = copy
			end
		end
		-- on: an app is behind the panel. Returns whether the copies can be seen.
		function Chassis2D.Haze(on, p)
			local ends = Motion.HazeEnds
			if not on or p <= 0.002 or p >= ends[2] or Motion.HazeCopies < 2 then
				if copies[1] then
					Drop()
				end
				return false
			end
			if not copies[1] then
				Take()
				if not copies[1] then
					return false
				end
			end
			Haze.Visible = true
			Haze.GroupTransparency = math.clamp((p - ends[1]) / (ends[2] - ends[1]), 0, 1)
			local spread = Motion.HazeSpread * p / ends[2]
			for index, copy in ipairs(copies) do
				local far, way = spread * math.sqrt((index - 0.5) / #copies), index * 2.4 -- like the seeds of a sunflower
				copy.Position = UDim2.new(math.cos(way) * far / SCREEN_W, 0, math.sin(way) * far / SCREEN_H, 0)
			end
			return true
		end
	end

	-- Roblox puts a picture on the screen one or more frames after it is shown for the first time, and then it is missing for a
	-- moment. So the soft pictures are always there, as dots behind the wallpaper. Returns their frame.
	local Dots = New("Frame", Chassis2D.HomeScreen, {
		Name = "Dots", Size = UDim2.new(0, 2, 0, 2), Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, ZIndex = -1,
	})
	function Chassis2D.Warm(pictures, done)
		local frame = New("Frame", Dots, { Name = "Warm", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 })
		local dots = {}
		for index, picture in ipairs(pictures) do
			dots[index] = New("ImageLabel", frame, { Name = "Dot", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Image = picture.Image })
			if not done then -- the hands of the clock icon move
				Keep(picture:GetPropertyChangedSignal("Image"):Connect(function() dots[index].Image = picture.Image end))
			end
		end
		task.spawn(function()
			pcall(function() game:GetService("ContentProvider"):PreloadAsync(dots) end)
			local stop = os.clock() + 3
			while done and Running and os.clock() < stop do
				local ready = true
				pcall(function()
					for _, dot in ipairs(dots) do
						ready = ready and dot.IsLoaded
					end
				end)
				if ready then
					break
				end
				task.wait(0.05)
			end
			if done and Running then
				done()
			end
		end)
		return frame
	end

	local function ShowHome()
		local away = math.clamp(HomeSpring.Value, 0, 1)
		Chassis2D.HomeScale.Scale = Lerp(1, Motion.HomeSize, away)
		local steps, before, level = Motion.HomeBlur, 0, {}
		for index, veil in ipairs(Veils) do
			level[index] = math.clamp((away - before) / (steps[index] - before), 0, 1)
			before = steps[index]
			veil.ImageTransparency = 1 - level[index]
			veil.Visible = level[index] > 0 and Chassis2D.HomeScreen.OfficialWallpaperFrame.Visible -- hidden while the camera opens
		end
		-- sharp, then a little soft, then very soft, then gone
		Chassis2D.FadeHome("App", Softs[1] and level[1] or away)
		local little, lot = level[1] - level[2], level[2] - level[4]
		SoftLayer.Visible = Softs[1] ~= nil and (little > 0 or lot > 0)
		if not SoftLayer.Visible then
			return
		end
		local corner = Display.AbsolutePosition
		for _, soft in ipairs(Softs) do
			local size = soft.Source.AbsoluteSize / PhoneScale
			local at = (soft.Source.AbsolutePosition - corner) / PhoneScale + size / 2
			soft.Box.Visible = soft.Source.Visible and at.X > -SCREEN_W / 4 and at.X < SCREEN_W * 1.25
			local hole, seen = Chassis2D.Hole, 1
			if hole then -- the camera's window lies over it: it is gone once that has reached its middle
				local reach = size.X / 2
				seen = 1 - math.clamp((math.min(at.X - hole[1], hole[3] - at.X, at.Y - hole[2], hole[4] - at.Y) + reach) / reach, 0, 1)
				soft.Box.Visible = soft.Box.Visible and seen > 0
			end
			if soft.Box.Visible then
				soft.Box.Position = UDim2.new(at.X / SCREEN_W, 0, at.Y / SCREEN_H, 0)
				soft.Box.Size = UDim2.new(size.X * soft.Room.X / SCREEN_W, 0, size.Y * soft.Room.Y / SCREEN_H, 0)
				soft.Little.ImageTransparency, soft.Little.Visible = 1 - little * seen, little > 0
				soft.Lot.ImageTransparency, soft.Lot.Visible = 1 - lot * seen, lot > 0
			end
		end
	end

	-- Behind the panel that comes down from the top, until the pixel blur of the page is ready (or if it is switched off):
	-- two soft pictures of the home screen that grow over it one after the other. The home screen itself never fades, so nothing
	-- flickers when it comes back. The icons in them are where the real ones are, also while the page still turns.
	if Softs[1] then
		local Shade = New("Frame", Chassis2D.HomeScreen, {
			Name = "HomeShade", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 17, Visible = false,
		})
		local veils, copies, shade = {}, {}, 0
		for index = 1, 2 do
			veils[index] = New("ImageLabel", Shade, {
				Name = "Veil" .. index, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ImageTransparency = 1, ZIndex = index * 2 - 1,
				ScaleType = Enum.ScaleType.Stretch,
			})
			for number, soft in ipairs(Softs) do
				copies[number] = copies[number] or {}
				local box = copies[number].Box or New("Frame", Shade, { Name = soft.Box.Name, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, ZIndex = 2 })
				copies[number].Box = box
			end
		end
		local pictures = {}
		for number, soft in ipairs(Softs) do
			local copy = copies[number]
			copy.Second = copy.Box:Clone()
			copy.Second.Name, copy.Second.ZIndex, copy.Second.Parent = soft.Box.Name .. "_2", 4, Shade
			for key, box in pairs({ Little = copy.Box, Lot = copy.Second }) do
				local picture = soft[key]:Clone()
				picture.Visible, picture.ImageTransparency, picture.Parent = true, 1, box
				copy[key] = picture
				Keep(soft[key]:GetPropertyChangedSignal("Image"):Connect(function() picture.Image = soft[key].Image end)) -- the clock
				table.insert(pictures, picture)
			end
		end
		local warm
		BlurEngine.Subscribe(function(ok)
			for index, veil in ipairs(veils) do
				veil.Image = ok and BlurEngine.Images[index + 1] or ""
				pictures[#Softs * 2 + index] = veil
			end
			if warm then
				warm:Destroy()
			end
			warm = Chassis2D.Warm(pictures)
		end)
		local function Place()
			for number, soft in ipairs(Softs) do
				local size = soft.Source.AbsoluteSize / PhoneScale
				local at = (soft.Source.AbsolutePosition - Display.AbsolutePosition) / PhoneScale + size / 2
				local copy, seen = copies[number], soft.Source.Visible and at.X > -SCREEN_W / 4 and at.X < SCREEN_W * 1.25
				for _, box in ipairs({ copy.Box, copy.Second }) do
					box.Visible = seen
					box.Position = UDim2.new(at.X / SCREEN_W, 0, at.Y / SCREEN_H, 0)
					box.Size = UDim2.new(size.X * soft.Room.X / SCREEN_W, 0, size.Y * soft.Room.Y / SCREEN_H, 0)
				end
			end
		end
		function Chassis2D.ShadeHome(p)
			if shade == p then
				return
			end
			shade = p
			Shade.Visible = p > 0
			if p <= 0 then
				return
			end
			local depth = math.clamp(p / Motion.PixelFull, 0, 1) * 2
			for index, veil in ipairs(veils) do
				-- Both at once would let the wallpaper shine through the icons halfway: they would get weaker and come back.
				-- So the soft icons cover the sharp ones first, and only then the soft wallpaper comes in below them.
				local seen = math.clamp(depth - (index - 1), 0, 1) * 2
				local icon, back = math.min(seen, 1), math.max(seen - 1, 0)
				local covered = index == 1 and depth >= 2 -- by the second one
				veil.ImageTransparency, veil.Visible = 1 - back, back > 0 and not covered
				for _, copy in ipairs(copies) do
					local picture = index == 1 and copy.Little or copy.Lot
					picture.ImageTransparency, picture.Visible = 1 - icon, icon > 0 and not covered
				end
			end
			Place()
		end
		function Chassis2D.ShowSofts() -- the page has moved
			if shade > 0 then
				Place()
			end
		end
	end
	HomeSpring = Spring.new(0, Motion.AppClose, ShowHome)
end

-- What is on the page of the open app, as boxes with a colour, for the blurred copy behind quick settings.
-- Returns the boxes, the colour of the page and how see-through that is.
function ApplicationsManager.Spots(most)
	local spots, paper = {}, Host.BackgroundColor3
	local function Add(x, y, width, height, color, clear)
		if x < SCREEN_W and y < SCREEN_H and x + width > 0 and y + height > 0 and #spots < most then
			spots[#spots + 1] = { X = x, Y = y, Width = width, Height = height, Color = color, Clear = clear }
		end
	end
	local function Look(parent)
		for _, part in ipairs(parent:GetChildren()) do
			if part:IsA("GuiObject") and part.Visible and #spots < most then
				local size, at = part.AbsoluteSize / PhoneScale, (part.AbsolutePosition - Display.AbsolutePosition) / PhoneScale
				if part.BackgroundTransparency < 0.9 then
					if size.X * size.Y > SCREEN_W * SCREEN_H * 0.8 then
						paper = part.BackgroundColor3
					else
						Add(at.X, at.Y, size.X, size.Y, part.BackgroundColor3, part.BackgroundTransparency)
					end
				end
				if part:IsA("ImageLabel") or part:IsA("ImageButton") then
					if part.Image ~= "" and part.ImageTransparency < 0.9 then
						-- nobody can ask Roblox for the colours of a picture: one without a tint counts as grey
						local color = part.ImageColor3 == WHITE and RGB(128, 132, 142) or part.ImageColor3
						Add(at.X, at.Y, size.X, size.Y, color, math.max(part.ImageTransparency, 0.3))
					end
				elseif (part:IsA("TextLabel") or part:IsA("TextButton")) and part.Text ~= "" and part.TextTransparency < 0.9 then
					local width = math.min(#part.Text * part.TextSize * 0.52, size.X)
					local spare = size.X - width
					local x = part.TextXAlignment == Enum.TextXAlignment.Left and 0 or part.TextXAlignment == Enum.TextXAlignment.Right and spare or spare / 2
					Add(at.X + x, at.Y + size.Y / 2 - part.TextSize / 2, width, part.TextSize, part.TextColor3, 0.5)
				end
				Look(part)
			end
		end
	end
	Look(Stage)
	return spots, paper, Host.BackgroundTransparency < 1 and 0 or 0.45
end

-- The real pixel blur of what is on the screen (see Paint). While the screen rests, its pictures are made a little in every
-- frame; when quick settings are pulled down they fade into each other with the finger.
-- The last three screens are kept, so going back to one needs no new work.
do
	local Paint = BlurEngine.Paint
	-- Fresh: the pictures of what is on the screen now. Shown: the ones behind the panel. Looks, Count: how often it looked and painted.
	local Screen = { Sets = {}, Looks = 0, Count = 0, Unsure = 0, Painted = -100, Pause = 0 }
	Paint.Screen = Screen
	local FOLDER = "ColorOS17/Cache/Screen"
	local Box = New("Frame", Display, {
		Name = "PixelBlur", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ZIndex = 36, Visible = false,
	})

	local function Forget(files)
		for _, file in ipairs(files) do
			pcall(delfile, file)
		end
	end
	local function Drop(set)
		table.remove(Screen.Sets, table.find(Screen.Sets, set))
		set.Frame:Destroy()
		set.Dots:Destroy()
		Forget(set.Files)
	end
	pcall(function() -- what an earlier run left behind
		if not isfolder(FOLDER) then
			makefolder(FOLDER)
		end
		Forget(listfiles(FOLDER))
	end)
	Keep(function()
		for _, set in ipairs(Screen.Sets) do
			Forget(set.Files)
		end
	end)

	local function Kind() -- what could be behind the panel now. Nothing while the camera looks into the game.
		local route = State:Get("Session.Route")
		if route == "Home" then
			return "Home"
		end
		return route == "App" and ApplicationsManager.Current and Host.BackgroundTransparency < 0.5 and "App" or nil
	end
	local function Look(kind)
		Screen.Looks = Screen.Looks + 1
		local view = Paint.View(Display.AbsolutePosition, Display.AbsoluteSize, PhoneScale)
		if kind == "Home" then
			Paint.Look(view, Chassis2D.HomeContent)
			Paint.Look(view, Chassis2D.HomeScreen.NavigationPill)
		else
			Paint.Look(view, Host)
		end
		return view
	end
	local function Find(view)
		local best, most = nil, 0
		for _, set in ipairs(Screen.Sets) do
			local same = Paint.Same(view, set)
			if same > most then
				best, most = set, same
			end
		end
		return best, most
	end

	local function Fail(problem) -- says it once, and tries again later
		Screen.Pause = os.clock() + 30
		if Running and not Screen.Told then
			Screen.Told = true
			warn("[ColorOS17 Blur] The screen could not be blurred, so the old blur is used: " .. tostring(problem))
		end
	end
	local function Make(view)
		local set = { Files = {}, Layers = {}, Has = {}, Size = #view.Marks }
		Screen.Named = (Screen.Named or 0) + 1
		local name = string.format("%s/%05x%d_", FOLDER, os.time() % 1048576, Screen.Named) -- short, see Browser.ShortName
		local ok, problem = Paint.Quiet(function()
			local list = Paint.Blur(Paint.All(view))
			for index, picture in ipairs(list) do
				local file = name .. index .. ".png" -- a new name each time: Roblox never loads the same file twice
				set.Files[index] = file
				Paint.Save(picture, file, index / #list)
				set.Layers[index] = getcustomasset(file)
			end
			local last, light = list[#list], 0
			for index = 1, #last.R do
				light = light + last.R[index] * 0.3 + last.G[index] * 0.59 + last.B[index] * 0.11
			end
			set.Light = light / #last.R / 255
		end)
		if not ok or not Running then
			Forget(set.Files)
			Fail(problem)
			return
		end
		for _, mark in ipairs(view.Marks) do
			set.Has[mark] = true
		end
		set.Frame = New("Frame", Box, { Name = "Screen", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false })
		for index, image in ipairs(set.Layers) do
			set.Layers[index] = New("ImageLabel", set.Frame, {
				Name = "Soft" .. index, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ImageTransparency = 1, Image = image,
				ScaleType = Enum.ScaleType.Stretch, ZIndex = index,
			})
		end
		set.Dots = Chassis2D.Warm(set.Layers, function() set.Loaded = true end) -- so they are there at once when they are needed
		-- a picture of nearly the same screen is out of date now
		for _, old in ipairs(table.clone(Screen.Sets)) do
			if old ~= Screen.Shown and Paint.Same(view, old) >= 0.9 then
				Drop(old)
			end
		end
		table.insert(Screen.Sets, set)
		while #Screen.Sets > 3 do
			Drop(Screen.Sets[Screen.Sets[1] == Screen.Shown and 2 or 1])
		end
		Screen.Count, Screen.Painted = Screen.Count + 1, os.clock()
	end

	local function Check()
		local open, now = ControlCenter.Spring.Value, os.clock()
		local kind = Kind()
		local rests = open <= 0.002 or Screen.Shown and open >= 0.98
		if not (kind and rests and now >= Screen.Pause and BlurEngine.Ready and State:Get("Display.RealBlur") and Chassis2D.IsUp and State:Get("Power.ScreenAwake")) then
			Screen.Fresh = nil
			return
		end
		local ok, view = Paint.Quiet(Look, kind)
		if not ok then
			Fail(view)
			return
		end
		local set, same = Find(view)
		Screen.Fresh = same == 1 and set or nil
		if Screen.Fresh then
			Screen.Before, Screen.Unsure = nil, 0
			table.insert(Screen.Sets, table.remove(Screen.Sets, table.find(Screen.Sets, set))) -- the newest is the last
			if Screen.Shown and Screen.Shown ~= set and set.Loaded and ControlCenter.Spring.Value >= 0.98 then
				Screen.Shown = set
				Chassis2D.ShowPixels(1)
			end
			return
		end
		local key = table.concat(view.Marks, "|")
		local still = key == Screen.Before
		Screen.Before, Screen.Unsure = key, still and 0 or Screen.Unsure + 1
		-- it waits until the screen rests. Some never do: then one picture now and then.
		if not still and Screen.Unsure < 6 or (same >= 0.9 or not still) and now - Screen.Painted < Motion.PixelRest then
			return
		end
		Screen.Unsure = 0
		Make(view)
	end
	task.spawn(function()
		while Running do
			task.wait(Motion.PixelCheck)
			if Running then
				Guard(Check)
			end
		end
	end)

	-- When a pull starts. Returns how bright the screen is, or nothing when there is no picture of it (yet).
	function Chassis2D.TakePixels()
		Screen.Shown = nil
		local kind = Kind()
		if not (kind and Screen.Sets[1] and State:Get("Display.RealBlur")) then
			return
		end
		local ok, view = pcall(Look, kind)
		if ok then
			local set, same = Find(view)
			if same >= 0.9 and set.Loaded then
				Screen.Shown = set
				return set.Light
			end
		end
	end
	function Chassis2D.ShowPixels(p) -- p: how far the panel is pulled. Nothing: it is closed.
		local shown = p and Screen.Shown
		if not p then
			Screen.Shown = nil
		end
		Box.Visible = shown ~= nil and p > 0.002
		if not Box.Visible then
			return
		end
		for _, set in ipairs(Screen.Sets) do
			set.Frame.Visible = set == shown
		end
		local depth = math.clamp(p / Motion.PixelFull, 0, 1) * #shown.Layers
		for index, layer in ipairs(shown.Layers) do
			local seen = math.clamp(depth - (index - 1), 0, 1)
			layer.ImageTransparency = 1 - seen
			layer.Visible = seen > 0 and depth < index + 1 -- the next one covers it
		end
	end
end

State:Bind("Session.Route", function(route)
	if route == "App" then
		Follow(HomeSpring, 1, Motion.AppOpen) -- recent apps leave it as it is: they lie on top
	elseif route == "Home" then
		Follow(HomeSpring, 0, Motion.AppClose)
	end
end)

local Recents = {
	Names = {}, -- newest first
	Pictures = {}, -- app name -> copy of how its screen looked last
	Cards = {},
	Most = 8,
	Y = SCREEN_H * 0.504,
	Step = 0, -- finger travel from one card to the next
	Last = 0, -- how far the row can scroll
}
ApplicationsManager.Recents = Recents
local CARD_W, CARD_H = WindowSize(Motion.CardSize, 1)

Window.Flights = {} -- app name -> its window that still flies home while another app uses the real one
local function Clear()
	if shown and goal ~= "gone" then
		if Recents.Pictures[shown] then
			Recents.Pictures[shown]:Destroy()
		end
		local picture = Stage:Clone()
		Window.Thin(picture, Stage, Stage)
		picture.BackgroundColor3 = Host.BackgroundColor3
		picture.BackgroundTransparency = 0
		picture.Visible = true
		Recents.Pictures[shown] = picture
	end
	Undo(AppScope)
	AppBack = nil
	Window.Copy, Window.Lists = nil, nil
	Window.DropMark()
	ContentFrame:ClearAllChildren()
	for _, part in ipairs(Cover:GetChildren()) do
		if part ~= Window.Below then
			part:Destroy()
		end
	end
	if AppIcons[shown] then
		AppIcons[shown].Visible = Window.Flights[shown] == nil
	end
	shown = nil
end

local function Forget(name)
	local index = table.find(Recents.Names, name)
	if index then
		table.remove(Recents.Names, index)
	end
	if Recents.Pictures[name] then
		Recents.Pictures[name]:Destroy()
		Recents.Pictures[name] = nil
	end
end
Recents.Forget = Forget

local function Arrived()
	if WindowSpring.IsActive or PlaceSpring.IsActive or not shown then
		return
	elseif goal == "full" then
		Window.DropUnder()
		return
	end
	if WindowSpring.Value ~= WindowSpring.Target then
		return
	end
	Finish()
end

function Finish()
	local name, was, marked = shown, goal, Window.Mark ~= nil
	Host.Visible = false
	Window.Dim.IsActive = false
	Window.Dim.Value, Window.Dim.Target, Window.Dimmed = 0, 0, 0
	Clear()
	if was == "gone" then
		Forget(name)
		Recents.Refresh()
		Recents.LeaveWhenEmpty()
	elseif was == "pill" then
		FluidCloud.Land(name, marked)
	elseif was == "card" then
		Recents.Refresh() -- the card with its picture takes the window's place
	end
end

-- A list that is scrolled down stays at its place while its window changes size (Roblox counts CanvasPosition in pixels of the screen).
function Window.KeepPlaces(window, scale)
	local last = window.Painted or 1
	if scale == last then
		return
	end
	window.Painted = scale
	if not ApplicationsManager.Browser.InPixels then
		return
	end
	if not window.Lists then
		window.Lists = {}
		for _, part in ipairs(window.Stage:GetDescendants()) do
			if part:IsA("ScrollingFrame") and part.CanvasPosition.Magnitude > 0 then
				window.Lists[part] = part.CanvasPosition / last
			end
		end
	end
	for list, place in pairs(window.Lists) do
		list.CanvasPosition = place * scale
	end
	if scale == 1 then
		window.Lists = nil
	end
end

-- Gives a window the size p; shape and away are explained at their springs
function Window.Paint(window, p, shape, away)
	local width, height = WindowSize(p, shape)
	window.Host.Size = UDim2.new(width / SCREEN_W, 0, height / SCREEN_H, 0) -- fractions, so it glides between pixels
	window.Host.GroupTransparency = math.clamp(math.max(away * (1 - width / SCREEN_W), Window.Homeward[window.Goal or goal] and Window.Melted or 0), 0, 1)
	window.Scale.Scale = width / SCREEN_W
	Window.KeepPlaces(window, width / SCREEN_W)
	local clear = math.clamp((p - Motion.IconWhole) / (Motion.IconGone - Motion.IconWhole), 0, 1)
	local dark = 0
	if window.Alert then
		clear = 1
		dark = math.clamp((Lerp(window.Alert, 1, 0.53) - p) / (0.38 * (1 - window.Alert)), 0, 1)
	end
	dark = math.max(dark, window.Dimmed or 0)
	window.Night.BackgroundTransparency, window.Night.Visible = 1 - dark, dark > 0
	if window.Mark then -- at once and as large as the window, like the icon on an app that goes home to its icon
		window.Mark.GroupTransparency = 1 - (window.Dimmed or 0)
		window.Mark.UIScale.Scale = width / window.Mark.Size.X.Offset
	end
	window.Cover.GroupTransparency = math.clamp(math.max(clear, shape), 0, 1)
	window.Cover.Visible = window.Cover.GroupTransparency < 1
	if window.Copy then
		window.Copy.Size = UDim2.new(1, 0, width / height, 0)
		window.Below.Size = UDim2.new(1, 0, math.max(1 - width / height, 0), 1)
	end
	window.Stage.Visible = window.Cover.GroupTransparency > 0 and dark < 1 -- under the icon nothing of the app can be tapped
end

-- An app that still flies home when a panel is pulled down goes with the rest of the home screen: it melts away behind the panel
Window.Melted = 0
function ApplicationsManager.IsFlying()
	return shown ~= nil and Window.Homeward[goal] ~= nil or next(Window.Flights) ~= nil
end
function ApplicationsManager.Melt(pulled)
	local melted = math.clamp(pulled / Motion.MeltApp, 0, 1)
	if melted == Window.Melted then
		return
	end
	Window.Melted = melted
	if not ApplicationsManager.IsFlying() then
		return
	elseif melted < 1 then
		if shown then
			DrawWindow(WindowSpring.Value)
		end
		for _, flight in pairs(Window.Flights) do
			flight.Draw()
		end
	else -- nobody sees it any more, so its icon is back before the panel closes again
		for name in pairs(table.clone(Window.Flights)) do
			Window.Land(name)
		end
		if shown and Window.Homeward[goal] then
			WindowSpring.IsActive, PlaceSpring.IsActive = false, false
			Finish()
		end
	end
end

function DrawWindow(p)
	if goal == "full" and p >= 0.985 and Window.Alert then -- it came out of a card, but it goes home into the pill
		local pill, width, height = FluidCloud.PillPlace(shown)
		Window.Alert = pill and (Window.Flat(width, height)) or nil
	end
	Window.Paint(Window, p, ShapeSpring.Value, AwaySpring.Value)
	local opening = goal == "full" and WindowSpring.IsActive
	Follow(CornerSpring, WindowSpring.IsActive and WindowSpring.Target or p, opening and Motion.CornersOpen or Motion.CornersClose)
	Shield.Visible = p >= 0.985 and Host.BackgroundTransparency < 1 -- the live camera lets drags through
	local closing = Window.Homeward[goal]
	Grab.Visible = (closing or p < 0.985) and (goal ~= "icon" or p > Motion.IconWhole) and Host.GroupTransparency < 0.6 -- an icon is not a window
	-- the pill takes over as soon as nobody can see a difference, not when the last bit of movement is over
	if goal == "pill" and shown and WindowSpring.IsActive and math.abs(p - WindowSpring.Target) * SCREEN_W < 1.2
		and math.abs(WindowSpring.Velocity) * SCREEN_W < 40 and math.abs(ShapeSpring.Value - ShapeSpring.Target) < 0.02
		and (PlaceSpring.Value - PlaceSpring.Target).Magnitude < 0.8 then
		Finish()
	end
end
WindowSpring = Spring.new(0, Motion.AppClose, DrawWindow, Arrived)
PlaceSpring = Spring.new(MIDDLE, Motion.AppClose, function(at)
	Host.Position = UDim2.new(at.X / SCREEN_W, 0, at.Y / SCREEN_H, 0)
	if PlaceSpring.IsActive then
		if goal == "card" then
			PlaceSpring.Target = Recents.Place(1) -- the card moves when the row is scrolled
		end
	end
end, Arrived)
WindowSpring.Precision, PlaceSpring.Precision = 0.001, 0.2 -- they share one entry of Motion
-- An app with a live alert goes home black, like the pill: it starts to fade as soon as you let go
Window.Dim = Spring.new(0, Motion.AlertFade, function(value)
	Window.Dimmed = math.clamp(value, 0, 1)
	if Window.Dimmed == 0 and goal ~= "pill" then
		Window.DropMark()
	end
	if shown then
		DrawWindow(WindowSpring.Value)
	end
end)
ApplicationsManager.Spring = WindowSpring
ApplicationsManager.PlaceSpring = PlaceSpring

-- TWO APPS AT ONCE. When an app is opened while another one still flies home, that one gets a window and springs of its own.
function Window.Land(name)
	local flight = Window.Flights[name]
	if flight then
		Window.Flights[name] = nil
		for _, spring in ipairs(flight.Springs) do
			spring.IsActive = false
		end
		Undo(flight.Links)
		flight.Window.Host:Destroy()
		if AppIcons[name] and shown ~= name then
			AppIcons[name].Visible = true
		end
	end
end
function Window.TakeOff()
	local name, host = shown, Host:Clone()
	Window.Land(name)
	host.Name, host.ZIndex = "FlyingApp", 33
	local cover = host:FindFirstChild("IconCover")
	local stage, grab = host:FindFirstChild("Stage"), host:FindFirstChild("GrabZone")
	host:FindFirstChild("Shield").Visible = false
	local window = {
		Host = host, Corner = host:FindFirstChildOfClass("UICorner"), Stage = stage, Scale = stage:FindFirstChildOfClass("UIScale"),
		Night = host:FindFirstChild("AlertCover"), Alert = Window.Alert, Cover = cover, Below = cover:FindFirstChild("IconBelow"), Copy = Window.Copy and cover:FindFirstChild(Window.Copy.Name),
		Dimmed = Window.Dimmed, Painted = Window.Painted,
		Mark = host:FindFirstChild("AlertCover"):FindFirstChild("PillMark"),
	}
	local flight = { Window = window, Springs = {}, Links = {}, Goal = goal, IconAt = Window.IconAt }
	window.Goal = goal
	local function Draw()
		if flight.Away then
			local p = flight.Size.Value
			Window.Paint(window, p, flight.Shape.Value, flight.Away.Value)
			grab.Visible = (flight.Goal == "away" or p > Motion.IconWhole) and host.GroupTransparency < 0.6
		end
	end
	local function Done()
		if not flight.Size.IsActive and not flight.Place.IsActive then
			Window.Land(name)
		end
	end
	for key, from in pairs({ Size = WindowSpring, Place = PlaceSpring, Corner = CornerSpring, Shape = ShapeSpring, Away = AwaySpring }) do
		local spring = Spring.new(from.Value, from.Config, Draw)
		spring.Precision = from.Precision
		spring.Target = from.Target
		if from.IsActive then
			spring:SetTarget(from.Target, from.Velocity)
		end
		flight[key] = spring
		table.insert(flight.Springs, spring)
	end
	flight.Size.OnComplete, flight.Place.OnComplete = Done, Done
	flight.Draw = Draw
	flight.Place.OnUpdate = function(at)
		host.Position = UDim2.new(at.X / SCREEN_W, 0, at.Y / SCREEN_H, 0)
	end
	flight.Corner.OnUpdate = function(p)
		window.Corner.CornerRadius = UDim.new(0, WindowCorner(p))
	end
	Window.Flights[name] = flight
	Draw()
	local scope = Scope
	Scope = flight.Links
	Drag(grab, Window.Touch(name))
	Scope = scope
	host.Parent = Display
end

-- When a page of the home screen turns, everything that flies to an icon moves along with it
function Chassis2D.PageMoved()
	if Chassis2D.ShowSofts then
		Chassis2D.ShowSofts()
	end
	local function Ride(name, window, place)
		local now = FindIcon(name)
		if now and window.IconAt then
			local by = now - window.IconAt
			window.IconAt = now
			place.Value, place.Target = place.Value + by, place.Target + by
			place.OnUpdate(place.Value)
		end
	end
	if shown and goal == "icon" and (WindowSpring.IsActive or PlaceSpring.IsActive) then
		Ride(shown, Window, PlaceSpring)
	end
	for name, flight in pairs(Window.Flights) do
		if flight.Goal == "icon" then
			Ride(name, flight, flight.Place)
		end
	end
end

-- Leave the speeds out to keep the ones the window has now
local function MoveWindow(where, speed, placeSpeed)
	local icon, seen = FindIcon(shown)
	local shape = where == "icon" and 0 or 1
	local size = where == "full" and 1 or where == "icon" and 0 or Motion.CardSize
	local place = where == "full" and MIDDLE or where == "icon" and icon or Recents.Place(1)
	if where == "icon" then
		local pill, width, height = FluidCloud.PillPlace(shown)
		if pill and (Window.Alert or WindowSpring.Value > 0.6) then -- [Video] an app with a live alert goes into it
			where, place = "pill", pill
			size, shape = Window.Flat(width, height)
		elseif not seen then
			where, place, size, shape = "away", AWAY.Place, AWAY.Size, 1
		end
	end
	goal, Window.IconAt = where, icon
	if where == "icon" and AppIcons[shown] then
		AppIcons[shown].Visible = false -- the window becomes its icon
	end
	if where ~= "full" then
		Window.DropUnder(true)
		Window.Alert = where == "pill" and size or nil
	end
	if where == "pill" and not Window.Mark then
		Window.Mark = FluidCloud.Mark(shown, Window.Night)
	end
	Window.Dim:SetTarget(where == "pill" and 1 or 0)
	FluidCloud.MakeRoom(where == "pill" and shown or nil)
	if where ~= "pill" then
		FluidCloud.SetInApp(where == "full" and shown or nil)
	end
	if speed and Window.Homeward[where] then
		speed = math.clamp(speed, -Motion.ThrowSize, Motion.ThrowSize)
		if placeSpeed and placeSpeed.Magnitude > Motion.ThrowSpeed then
			placeSpeed = placeSpeed * (Motion.ThrowSpeed / placeSpeed.Magnitude)
		end
	end
	if where == "gone" then
		place = Vector2.new(PlaceSpring.Value.X, -CARD_H)
	end
	local config = where == "full" and Motion.AppOpen or where == "pill" and Motion.AppAlert or where == "card" and Motion.AppToCard
		or where == "gone" and Motion.Card or where == "away" and Motion.AppAway or speed and Motion.AppHome or Motion.AppClose -- a speed means a finger sent it
	WindowSpring.Config, PlaceSpring.Config = config, config
	if where == "away" and WindowSpring.Value >= 0.985 then
		AwaySpring:SnapTo(1) -- makes no difference at full size
	else
		Follow(AwaySpring, where == "away" and 1 or 0, Motion.Away)
	end
	if Window.Homeward[where] and WindowSpring.Value >= 0.985 then
		ShapeSpring:SnapTo(shape) -- makes no difference at full size
	elseif where ~= "full" then
		ShapeSpring:SetTarget(shape)
	end
	WindowSpring:SetTarget(size, speed)
	PlaceSpring:SetTarget(place, placeSpeed)
end

-- Puts an app into the window: at its icon, at its card in recent apps, at its live alert, or where it is still flying home
function Window.Fill(name, fromCard, cardSize, alertShape, button)
	local switching = ApplicationsManager.Current ~= nil -- one app opening another keeps the window
	if switching and alertShape then
		Window.KeepUnder()
	end
	if switching then
		goal = "full"
	elseif shown and Window.Homeward[goal] then
		Window.TakeOff()
	end
	Clear()
	if not switching or alertShape then
		Window.Alert = alertShape and not button and cardSize or nil
	end
	shown, goal = name, "full"
	Recents.Refresh() -- shows the card of an app that was still flying to it
	Scope = AppScope
	HeaderTitle.Text = name
	if not Guard(Views[name] or function() GenericView(name, "ColorOS 17 Application") end) then
		Toast(name .. " had a problem")
	end
	Scope = RootScope
	CoverWithIcon(name)
	local icon, seen = FindIcon(name)
	local flight = Window.Flights[name]
	if flight and not fromCard and not switching then
		Window.Alert = flight.Window.Alert
		for from, to in pairs({ Size = WindowSpring, Place = PlaceSpring, Corner = CornerSpring, Shape = ShapeSpring, Away = AwaySpring }) do
			to:SnapTo(flight[from].Value)
			to.Velocity = flight[from].Velocity
		end
	else
		AwaySpring:SnapTo((fromCard or switching or seen) and 0 or 1)
		if fromCard then
			WindowSpring:SnapTo(cardSize)
			PlaceSpring:SnapTo(fromCard)
			CornerSpring:SnapTo(cardSize)
			ShapeSpring:SnapTo(alertShape or 1)
		elseif not switching then
			local size = seen and 0 or AWAY.Size
			ShapeSpring:SnapTo(seen and 0 or 1)
			WindowSpring:SnapTo(size)
			PlaceSpring:SnapTo(seen and icon or AWAY.Place)
			CornerSpring:SnapTo(size)
		end
	end
	Window.Land(name)
	if AppIcons[name] and not alertShape then
		AppIcons[name].Visible = false
	end
	Host.Visible = true
end

-- fromCard, cardSize: the middle and the size of its card in recent apps. With a height as well: middle, width and height of its live alert.
-- button: it is not a live alert but a button, so the window starts as the icon of the app.
function ApplicationsManager.OpenApp(name, speed, placeSpeed, fromCard, cardSize, height, button)
	if not IsReady() or State:Get("Session.Route") == "Lock" then
		return
	end
	if shown ~= name then
		local alertShape
		if height then
			cardSize, alertShape = Window.Flat(cardSize, height)
		end
		Window.Fill(name, fromCard, cardSize, alertShape, button)
	end
	local index = table.find(Recents.Names, name)
	if index then
		table.remove(Recents.Names, index)
	end
	table.insert(Recents.Names, 1, name)
	if #Recents.Names > Recents.Most then
		Forget(Recents.Names[#Recents.Names])
	end
	ApplicationsManager.Current = name
	Window.FromHome = State:Get("Session.Route") == "Home" and not fromCard
	State:Set("Session.Route", "App")
	MoveWindow("full", speed, placeSpeed)
end

-- Out of a button of quick settings: at is its middle, size how big it is. The window is above the panel until that is closed.
function ApplicationsManager.OpenOver(name, at, size)
	if shown ~= name then
		Host.ZIndex = ControlCenter.Root.ZIndex + 1
	end
	ApplicationsManager.OpenApp(name, nil, nil, at, size, size, true)
end
function ApplicationsManager.Lower()
	Host.ZIndex = 35
end

function ApplicationsManager.CloseApp(speed, placeSpeed)
	if not shown then
		return
	end
	if ApplicationsManager.Current then
		ApplicationsManager.Current = nil
		State:Set("Session.Route", "Home")
	end
	MoveWindow("icon", speed, placeSpeed)
end

-- No animation: used when the phone starts up
function ApplicationsManager.CloseNow()
	ApplicationsManager.Current = nil
	goal = "icon"
	Window.DropUnder()
	FluidCloud.MakeRoom(nil)
	for name in pairs(table.clone(Window.Flights)) do
		Window.Land(name)
	end
	HomeSpring:SnapTo(0)
	ShapeSpring:SnapTo(0)
	AwaySpring:SnapTo(0)
	WindowSpring:SnapTo(0)
	PlaceSpring:SnapTo(MIDDLE)
	Host.Visible = false
	Clear()
end

-- True while an app grows out of its icon on the home screen and its window can be seen already
function ApplicationsManager.IsOpening()
	return goal == "full" and (WindowSpring.IsActive or WindowSpring.Value < 0.985) and Window.FromHome and Window.Cover.GroupTransparency > 0.02 and next(Window.Flights) == nil
		and Chassis2D.RaiseSpring.Value > 0.985 and IsReady() and State:Get("Session.Route") == "App" and ControlCenter.Spring.Value <= 0.002
end
-- True while an app fills the screen and nothing moves or covers it. The camera uses this.
function ApplicationsManager.IsFull()
	return goal == "full" and WindowSpring.Value >= 0.985 and Chassis2D.RaiseSpring.Value > 0.985 and IsReady()
		and State:Get("Session.Route") == "App"
end

--=====================================================================
-- RECENT APPS: a row of cards. Tap one to open it, throw it up to close it.
--=====================================================================

do
	local Layer = New("TextButton", Display, {
		Name = "RecentsLayer", Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = RGB(24, 20, 38), Text = "",
		AutoButtonColor = false, ZIndex = 34, Visible = false,
	})
	local Backdrop = New("ImageLabel", Layer, {
		Name = "Backdrop", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ImageTransparency = 1, ZIndex = 1,
	})
	BlurEngine.Subscribe(function(ok)
		Backdrop.Image = ok and BlurEngine.Images[BlurEngine.BaseLevels] or ""
	end)
	local Empty = New("TextLabel", Layer, {
		Name = "NoRecents", Size = UDim2.new(1, 0, 0, 30), Position = UDim2.new(0, 0, 0.513, -15), BackgroundTransparency = 1,
		Text = "No recent tasks", TextColor3 = WHITE, TextSize = 13, Weight = "Medium", ZIndex = 2,
	})
	local CloseAll = New("TextButton", Layer, {
		Name = "CloseAllButton", Size = UDim2.new(0, 142.7, 0, 40.8), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 1, -62), BackgroundColor3 = WHITE, Text = "Close", TextColor3 = WHITE,
		TextSize = 15, Weight = "Medium", AutoButtonColor = false, ZIndex = 2,
	})
	Round(CloseAll)
	local CloseLine = Stroke(CloseAll, WHITE, 1, 1)

	local Scroll

	local stacked = true
	State:Bind("Display.StackedRecents", function(on)
		stacked = on
		Recents.Step = on and Motion.StackStep or CARD_W + Motion.FlatGap
	end)
	local Shade, Enter
	local fromHome = false -- the front card comes in too; otherwise it is the window that shrinks into its place
	-- Middle and size of a card that is u places from the front: -1 = the one behind it, 1 = pushed aside
	local function Spot(u)
		if not stacked then
			return MIDDLE.X + u * Recents.Step, 1
		end
		return MIDDLE.X + Motion.StackSpread * (math.exp(Motion.StackCurve * u) - 1),
			u < 0 and Motion.StackShrink ^ -u or Lerp(1, Motion.StackGrow, math.min(u, 1))
	end
	local function PlaceCard(card)
		if card.Gone then
			return
		end
		local u = Scroll.Value / Recents.Step - (card.Slot.Value - 1)
		local x, size = Spot(u)
		local solid = math.clamp(Shade.Value, 0, 1)
		if Shade.Target == 0 then
			x = x - (1 - solid) * SCREEN_W * 0.6 -- on the way out they slide to the left and fade first
			solid = math.clamp(solid * 2 - 1, 0, 1)
		elseif card.Slot.Target == 1 and fromHome then
			x, size = Lerp(-SCREEN_W / 2, x, Enter.Value), Lerp(SCREEN_W / CARD_W, size, Enter.Value)
		elseif card.Slot.Target ~= 1 then
			x = x - (1 - math.clamp((Enter.Value - 0.4) / 0.6, 0, 1)) * SCREEN_W * 0.4
		end
		local lift = card.Lift.Value
		local fly = card.FlyPlace and card.FlyPlace.Value or Vector2.new(0, 0) -- it was a window a moment ago
		if Shade.Target == 1 and (Recents.Held or card.FlyPlace and card.FlyPlace.IsActive) then
			solid = 1
		end
		x, size = x + fly.X, size * (card.FlySize and card.FlySize.Value or 1)
		card.Size.Scale = size
		card.Frame.Position = UDim2.new(0, x, 0, Recents.Y + lift + fly.Y)
		card.Frame.GroupTransparency = 1 - solid

		local label = card.Label
		label.Position = UDim2.new(0, x - (CARD_W / 2 - 10) * size, 0, Recents.Y - (CARD_H / 2 + 23.5) * size)
		card.LabelSize.Scale = size
		label.GroupTransparency = 1 - solid * math.clamp(1 + lift / 30, 0, 1)
		label.Visible = card.Name ~= shown and label.GroupTransparency < 1
		label.AppName.TextTransparency = stacked and math.clamp(math.abs(u) * 1.35, 0, 1) or 0
	end
	local function PlaceCards()
		for _, card in ipairs(Recents.Cards) do
			PlaceCard(card)
		end
	end
	Scroll = Spring.new(0, Motion.Recents, PlaceCards)
	Recents.Scroll = Scroll
	Enter = Spring.new(1, Motion.RecentsIn, PlaceCards)

	-- Where the card in this slot is going to be
	function Recents.Place(slot)
		return Vector2.new((Spot(Scroll.Target / Recents.Step - (slot - 1))), Recents.Y)
	end

	local function Destroy(card)
		card.Lift.IsActive, card.Slot.IsActive = false, false
		if card.FlyPlace then
			card.FlyPlace.IsActive, card.FlySize.IsActive = false, false
		end
		card.Gone = true
		card.Frame:Destroy()
		card.Label:Destroy()
	end
	local function RemoveCards()
		for _, card in ipairs(Recents.Cards) do
			if card.Leaving then
				Forget(card.Name)
			end
			if card.Picture then
				card.Picture.Parent = nil -- kept for next time
			end
			Destroy(card)
		end
		Recents.Cards = {}
	end

	local Free = Spring.new(1, Motion.Recents, function() Recents.PaintClose() end) -- 0 = a finger still holds the cards
	function Recents.PaintClose()
		local seen = math.clamp(Shade.Value, 0, 1) * math.clamp(Free.Value, 0, 1)
		CloseAll.TextTransparency = 1 - seen
		CloseAll.BackgroundTransparency = 1 - 0.28 * seen
		CloseLine.Transparency = 1 - 0.2 * seen
	end
	Shade = Spring.new(0, Motion.Recents, function(solid)
		local clear = 1 - math.clamp(solid, 0, 1)
		Layer.Visible = solid > 0.004
		Layer.BackgroundTransparency = clear
		Backdrop.ImageTransparency = clear
		Empty.TextTransparency = clear
		Recents.PaintClose()
		PlaceCards()
	end, function(solid)
		if solid == 0 then
			RemoveCards()
		end
	end)
	Recents.Shade = Shade

	-- Gives every card that stays its place in the row
	local function Reflow()
		local slot = 0
		for index, card in ipairs(Recents.Cards) do
			card.Label.ZIndex = 3 + 2 * (#Recents.Cards - index) -- the newest lies on top
			card.Frame.ZIndex = card.Label.ZIndex + 1
			if not card.Leaving then
				slot = slot + 1
				if card.Slot.Target ~= slot then
					card.Slot:SetTarget(slot)
				end
			end
		end
		Recents.Last = math.max(slot - 1, 0) * Recents.Step
		if Scroll.Target > Recents.Last then
			Scroll:SetTarget(Recents.Last)
		end
		Empty.Visible = slot == 0
		CloseAll.Visible = slot > 0
	end

	local function Leave(card, speed)
		card.Leaving = true
		card.Lift:SetTarget(-Recents.Y - CARD_H, speed)
		Reflow()
	end

	-- Dragging a card sideways scrolls the row, dragging it up lifts it. Both can be caught while they move.
	local function CardDrag(card)
		local axis, scrollFrom, liftFrom, slack = nil, 0, 0, 0
		local own, stopped = card, false -- stopped: this touch stopped a row or a card that was really moving
		return {
			Begin = function(point)
				card = own or Recents.At(point)
				stopped = Scroll.IsActive and (math.abs(Scroll.Value - Scroll.Target) > 12 or math.abs(Scroll.Velocity) > 200)
				axis = card and card.Lift.IsActive and "y" or nil
				slack = 0
				scrollFrom = Harden(Scroll:Catch(), 0, Recents.Last)
				if card then
					liftFrom = card.Lift:Catch()
				end
			end,
			Move = function(delta)
				if not axis and math.max(math.abs(delta.X), math.abs(delta.Y)) > Motion.PageSlop then
					local steep = delta.Y < 0 and Motion.CardSteep or 1
					axis = card and not card.Leaving and math.abs(delta.Y) > steep * math.abs(delta.X) and "y" or "x"
					slack = axis == "y" and delta.Y or delta.X
				end
				if axis == "x" then
					Scroll:Hold(Soften(scrollFrom + delta.X - slack, 0, Recents.Last))
				elseif axis == "y" then
					card.Lift:Hold(math.min(liftFrom + delta.Y - slack, 0))
				end
			end,
			End = function(moved)
				local slot = math.clamp(math.round(Scroll:Aim(moved) / Recents.Step), 0, Recents.Last / Recents.Step)
				Scroll:Release(slot * Recents.Step, moved)
				if card and (axis == "y" or card.Leaving) then
					if card.Lift:Aim(moved) < -CARD_H * Motion.CardThrow then
						Leave(card, card.Lift:HandSpeed(moved))
					else
						card.Leaving = false
						card.Lift:Release(0, moved)
						Reflow()
					end
				end
			end,
		}, function()
			return axis == nil and not stopped
		end
	end
	-- The card in front at this place of the row, also when the finger is above or below it. Beside all of them: nil.
	function Recents.At(point)
		local x, best = (point.X - Display.AbsolutePosition.X) / PhoneScale, nil
		for _, card in ipairs(Recents.Cards) do
			if card.Frame.Visible and not card.Leaving and math.abs(x - card.Frame.Position.X.Offset) < CARD_W / 2 * card.Size.Scale + 12
				and (not best or card.Frame.ZIndex > best.Frame.ZIndex) then
				best = card
			end
		end
		return best
	end

	function Recents.LeaveWhenEmpty()
		if #Recents.Cards == 0 and State:Get("Session.Route") == "Recents" then
			State:Set("Session.Route", "Home")
		end
	end

	local function AddCard(name)
		local frame = New("CanvasGroup", Layer, {
			Name = "Card_" .. name, Size = UDim2.new(0, CARD_W, 0, CARD_H), AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = RGB(20, 20, 26), GroupTransparency = 1 - math.clamp(Shade.Value, 0, 1),
		})
		Round(frame, WindowCorner(Motion.CardSize))
		local label = New("CanvasGroup", Layer, {
			Name = "CardLabel_" .. name, Size = UDim2.new(0, CARD_W, 0, 32), AnchorPoint = Vector2.new(0, 0.5), BackgroundTransparency = 1,
		})
		AssetEngine.CreateIcon(name, 32, label)
		New("TextLabel", label, {
			Name = "AppName", Size = UDim2.new(1, -40, 1, 0), Position = UDim2.new(0, 40, 0, 0), BackgroundTransparency = 1, Text = name,
			TextColor3 = WHITE, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Weight = "Medium",
		})
		local card = {
			Name = name, Frame = frame, Size = New("UIScale", frame, {}), Label = label, LabelSize = New("UIScale", label, {}),
		}
		local cover = New("TextButton", frame, {
			Name = "CardTouch", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "",
			AutoButtonColor = false, ZIndex = 200,
		})
		card.Lift = Spring.new(0, Motion.Card, function() PlaceCard(card) end, function()
			if card.Leaving then
				Forget(card.Name)
				table.remove(Recents.Cards, table.find(Recents.Cards, card))
				Destroy(card)
				Recents.LeaveWhenEmpty()
			end
		end)
		card.Slot = Spring.new(#Recents.Cards + 1, Motion.Recents, function() PlaceCard(card) end)
		table.insert(Recents.Cards, card)
		local drag, isTap = CardDrag(card)
		Drag(cover, drag)
		OnClick(cover, function()
			if isTap() then
				Recents.Open(card)
			end
		end)
		return card
	end
	function Recents.Open(card)
		if card and not card.Leaving and State:Get("Session.Route") == "Recents" then
			local frame = card.Frame
			frame.Visible = false -- the window starts exactly where the card was
			local place = Vector2.new(frame.Position.X.Offset, frame.Position.Y.Offset)
			local size = (CARD_W * card.Size.Scale - ICON_SIZE) / (SCREEN_W - ICON_SIZE)
			ApplicationsManager.OpenApp(card.Name, 0, Vector2.new(0, 0), place, size)
		end
	end
	-- What moves a card away from its place in the row, and back into it
	function Recents.Fly(card, offset, size)
		local function Draw() PlaceCard(card) end
		if card.FlyPlace then
			card.FlyPlace.IsActive, card.FlySize.IsActive = false, false
		end
		card.FlyPlace, card.FlySize = Spring.new(offset, Motion.AppToCard, Draw), Spring.new(size, Motion.AppToCard, Draw)
		card.FlyPlace.Precision = 0.2
	end
	-- [Video] Swiping up on the home screen. The finger holds the whole row: up makes it smaller, sideways moves it.
	-- lift: how far the finger is up, aside: how far to the right. Both in pixels of the phone.
	function Recents.Hold(lift, aside)
		local wasHeld = Recents.Held
		Recents.Held = true
		if not wasHeld then
			Free:SnapTo(0)
			Recents.Show(true)
			Enter:SnapTo(1)
		end
		local size, least = 1 - Motion.HomeShrink * math.max(lift, 0) / SCREEN_H, Motion.HomeLeast
		local soft = least + 0.06 -- from here on it gets smaller more and more slowly
		if size < soft then
			size = least + 0.06 * math.exp((size - soft) / 0.06)
		end
		for index, card in ipairs(Recents.Cards) do
			local x, own = Spot(1 - index)
			local place = Vector2.new(MIDDLE.X + aside - Motion.HomeAside * size * SCREEN_W * index - x, 0)
			local scale = size * SCREEN_W / (CARD_W * own)
			if not wasHeld then
				Recents.Fly(card, place - Vector2.new(SCREEN_W * 0.45, 0), scale)
			end
			card.FlyPlace.Config, card.FlySize.Config = Motion.HomeHand, Motion.HomeHand
			card.FlyPlace:SetTarget(place)
			card.FlySize:SetTarget(scale)
		end
	end
	function Recents.LetGo() -- into the row
		if Recents.Held then
			Recents.Held = false
			Free:SetTarget(1)
			for _, card in ipairs(Recents.Cards) do
				card.FlyPlace.Config, card.FlySize.Config = Motion.AppToCard, Motion.AppToCard
				card.FlyPlace:SetTarget(Vector2.new(0, 0))
				card.FlySize:SetTarget(1)
			end
		end
	end
	-- A finger on a window that still flies to its card: from now on it is that card, which goes on from the same place with the
	-- same speed. So it can only do what cards do: sideways moves the row, up throws it away.
	function Recents.TakeOver()
		local card
		for _, one in ipairs(Recents.Cards) do
			card = one.Name == shown and one or card
		end
		if goal ~= "card" or not card then
			return false
		end
		local width, at = WindowSize(WindowSpring.Value, ShapeSpring.Value), PlaceSpring.Value
		local grows, speed = WindowSpring.Velocity * (SCREEN_W - ICON_SIZE), PlaceSpring.Velocity
		WindowSpring.IsActive, PlaceSpring.IsActive = false, false
		Finish()
		local own = CARD_W * card.Size.Scale
		local place = Vector2.new(card.Frame.Position.X.Offset, card.Frame.Position.Y.Offset)
		Recents.Fly(card, at - place, width / own)
		card.FlyPlace:SetTarget(Vector2.new(0, 0), speed)
		card.FlySize:SetTarget(1, grows / own)
		PlaceCard(card)
		return true
	end
	local layerDrag, layerTap = CardDrag(nil)
	Drag(Layer, layerDrag)
	Recents.Touch, Recents.IsTap = CardDrag(nil) -- for the edges of the screen, where the back swipe starts, and for windows

	-- Puts the newest pictures on the cards and hides the card whose window is still open
	function Recents.Refresh()
		if Shade.Target == 0 then
			return
		end
		for index = #Recents.Cards, 1, -1 do
			local card = Recents.Cards[index]
			if not table.find(Recents.Names, card.Name) then
				table.remove(Recents.Cards, index)
				Destroy(card)
			else
				local picture = Recents.Pictures[card.Name]
				if picture and card.Name ~= shown and card.Picture ~= picture then
					card.Picture = picture
					picture:FindFirstChildOfClass("UIScale").Scale = CARD_W / SCREEN_W
					picture.Parent = card.Frame
				end
				card.Frame.Visible = card.Name ~= shown
				PlaceCard(card)
			end
		end
		Reflow()
	end

	function Recents.Show(on)
		if on == (Shade.Target == 1) then
			return
		end
		if on then
			if not Recents.Held then
				Free:SnapTo(1)
			end
			RemoveCards()
			Scroll:SnapTo(0)
			for _, name in ipairs(Recents.Names) do
				AddCard(name)
			end
			Shade.Target = 1
			fromHome = shown == nil
			Enter:SnapTo(0)
			Enter:SetTarget(1)
			Recents.Refresh()
		end
		Shade:SetTarget(on and 1 or 0)
	end

	function ApplicationsManager.OpenRecents(speed, placeSpeed)
		if not IsReady() or State:Get("Session.Route") == "Lock" then
			return
		end
		ApplicationsManager.Current = nil
		State:Set("Session.Route", "Recents")
		Recents.Show(true)
		if shown then
			MoveWindow("card", speed, placeSpeed)
		end
	end

	OnClick(CloseAll, function()
		for _, card in ipairs(table.clone(Recents.Cards)) do
			if card.Name ~= shown then
				Leave(card, 0)
			end
		end
		if shown then
			MoveWindow("gone")
		end
	end)
	OnClick(Layer, function()
		if layerTap() then
			ApplicationsManager.GoHome()
		end
	end)

	-- Leaving recent apps for any reason: the cards fade, a window on its way to a card turns back to its icon
	State:Bind("Session.Route", function(route)
		if route ~= "Recents" and Shade.Target == 1 then
			if Shade.Value > 0.98 then
				HomeSpring:SnapTo(route == "App" and 1 or 0) -- nobody sees it under the cards
			end
			Recents.Show(false)
			if goal == "card" and shown and route ~= "App" then
				MoveWindow("icon")
			end
		end
	end)
	Keep(function()
		for _, picture in pairs(Recents.Pictures) do
			picture:Destroy()
		end
	end)
end

--=====================================================================
-- SWIPES: up from the bottom = home, up and hold = recent apps, in from a side = back
--=====================================================================

do
	-- A finger holds the window. The spot under the finger stays under the finger;
	-- up makes the window smaller, down makes it bigger.
	local grabP, grabAt, grabSpot = 0, MIDDLE, Vector2.new(0, 0)
	local caught -- the app that is being carried
	local carryFrom = Vector2.new(0, 0) -- how far the finger had moved when it caught the window
	local chase = false -- the window was still opening when the finger took it: it grows by itself until it has caught up with the finger
	local raw, rawHand = 0, nil -- the size the finger asks for, and its speed: the window itself stops shrinking earlier

	local CarryMove
	local function CarryBegin(point, delta, opening)
		caught, carryFrom, chase = shown, delta or Vector2.new(0, 0), opening
		grabP = WindowSpring:Catch()
		local middle = PlaceSpring:Catch()
		if chase then
			grabP, middle = 1, MIDDLE -- where it was going
			WindowSpring.Config, PlaceSpring.Config = Motion.AppOpen, Motion.AppOpen
		end
		raw, rawHand = grabP, VelocityTracker.new()
		rawHand:AddSample(raw)
		if chase or ShapeSpring.Value < 0 then
			ShapeSpring:SetTarget(1)
		else
			ShapeSpring:SnapTo(grabP >= 0.985 and 1 or ShapeSpring.Value)
		end
		local width, height = WindowSize(grabP, ShapeSpring.Value)
		grabAt = (point - Display.AbsolutePosition) / PhoneScale
		grabSpot = Vector2.new((grabAt.X - middle.X) / width, (grabAt.Y - middle.Y) / height)
		if chase then
			WindowSpring.Target = 1 -- so the first move does not count as "caught up"
			CarryMove(carryFrom)
		end
	end
	function CarryMove(delta)
		if caught ~= shown then
			return
		end
		delta = delta - carryFrom
		raw = grabP + delta.Y / Motion.AppDrag
		rawHand:AddSample(raw)
		local p, least = math.min(raw, 1), math.min(grabP, Motion.CarryLeast)
		if p < least then
			local room = math.max(least - Motion.IconWhole, 0) -- shrinks slower and slower, but never becomes the icon
			p = least - room * (least - p) / (least - p + room)
		end
		local width, height = WindowSize(p, chase and 1 or ShapeSpring.Value)
		local place = grabAt + delta - Vector2.new(grabSpot.X * width, grabSpot.Y * height)
		if chase and math.abs(WindowSpring.Value - WindowSpring.Target) < 0.01 and (PlaceSpring.Value - PlaceSpring.Target).Magnitude < 4 then
			chase = false
		end
		if chase then
			WindowSpring:SetTarget(p)
			PlaceSpring:SetTarget(place)
		else
			WindowSpring:Hold(p)
			PlaceSpring:Hold(place)
		end
	end
	local function CarrySpeed(moved) -- the speeds it goes on with
		if chase then
			chase = false
			return WindowSpring.Velocity, PlaceSpring.Velocity
		end
		return WindowSpring:HandSpeed(moved), PlaceSpring:HandSpeed(moved)
	end

	-- Letting go of a window that was caught
	local function LetGo(moved)
		local mine = caught == shown and shown
		caught = nil
		if not mine then
			return
		end
		local speed, placeSpeed = CarrySpeed(moved)
		if State:Get("Session.Route") == "Recents" and moved then
			local place = PlaceSpring:Aim(moved)
			if place.Y < Recents.Y - CARD_H * 0.4 then
				MoveWindow("gone", speed, placeSpeed)
			elseif WindowSpring:Aim(moved) > 0.8 then
				ApplicationsManager.OpenApp(shown, speed, placeSpeed)
			else
				local slot = math.round((Recents.Scroll.Target + place.X - Recents.Place(1).X) / Recents.Step)
				Recents.Scroll:SetTarget(math.clamp(slot, 0, Recents.Last / Recents.Step) * Recents.Step)
				MoveWindow("card", speed, placeSpeed)
			end
		elseif not moved or raw + rawHand:GetVelocity() * Motion.FlickTime > 0.5 then
			ApplicationsManager.OpenApp(shown, speed, placeSpeed)
		else
			ApplicationsManager.CloseApp(speed, placeSpeed)
		end
	end

	-- A finger on a moving window. One that opens is caught at once. One that flies home does not block the home screen:
	-- a tap counts for the icon behind it and a sideways swipe turns the page; only a pull down catches it.
	-- flying: the app that flies home under another one, or nil for the app in the real window
	function Window.Touch(flying)
		local way -- "Carry", "Home" (not decided yet, or for the home screen), "Card" (recent apps) or nil
		local spot
		local name
		local function CanCatch()
			if ApplicationsManager.Current or caught then
				return false
			elseif flying then
				return Window.Flights[name] ~= nil and Window.Flights[name].Size.Value > Motion.IconWhole
			end
			return shown == name and Host.Visible and Grab.Visible
		end
		return {
			Begin = function(point)
				if caught or not flying and Host.GroupTransparency > 0.6 then
					return false -- another finger has it, or it has almost faded away
				end
				name = flying or shown
				if not flying and Recents.TakeOver() then
					way, spot = "Card", point
					Recents.Touch.Begin(point)
				elseif flying or Window.Homeward[goal] then
					way = "Home"
					Chassis2D.HomeTouch.Begin((point - Display.AbsolutePosition) / PhoneScale)
				else
					way = "Carry"
					CarryBegin(point)
				end
			end,
			Move = function(delta, point, moved)
				-- only a pull down brings it back. Swiping up means "home", and it is going there.
				if way == "Home" and moved and delta.Y > math.abs(delta.X) and not Chassis2D.HomeTouch.Turning() and CanCatch() then
					Chassis2D.HomeTouch.End(false)
					if flying then
						Window.Fill(name)
						goal = "icon"
					end
					way = "Carry"
					CarryBegin(point, delta)
				end
				if way == "Card" then
					Recents.Touch.Move(delta)
				elseif way == "Carry" then
					CarryMove(delta)
				else
					Chassis2D.HomeTouch.Move(delta, point, moved)
				end
			end,
			End = function(moved)
				if way == "Card" then
					Recents.Touch.End(moved)
					if not moved and Recents.IsTap() then
						Recents.Open(Recents.At(spot))
					end
				elseif way == "Carry" then
					LetGo(moved)
				else
					Chassis2D.HomeTouch.End(moved, not moved)
				end
			end,
		}
	end
	Drag(Grab, Window.Touch())

	function ApplicationsManager.GoHome(speed, placeSpeed)
		if State:Get("Session.Route") == "Recents" then
			State:Set("Session.Route", "Home")
		elseif ApplicationsManager.Current then
			ApplicationsManager.CloseApp(speed, placeSpeed)
		elseif IsReady() and State:Get("Session.Route") == "Home" then
			Chassis2D.FirstPage()
		end
	end

	-- One step back: quick settings, recent apps, a page inside the app, then the app itself
	function ApplicationsManager.Back()
		if ControlCenter.IsOpen then
			if not ControlCenter.CloseWindow() then
				ControlCenter.SetOpen(false)
			end
		elseif State:Get("Session.Route") == "Recents" then
			ApplicationsManager.GoHome()
		elseif ApplicationsManager.Current and not (AppBack and AppBack()) then
			ApplicationsManager.CloseApp()
		end
	end
	OnClick(BackBtn, ApplicationsManager.Back)

	-- Home bar at the bottom edge
	local NavZone = New("TextButton", Display, {
		Name = "HomeSwipeZone", Size = UDim2.new(1, 0, 0, 24), AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 43,
		Visible = false,
	})
	local hand, lift, carrying -- the finger on the home bar: its speed, how far up it is, whether it has a window
	local preview = false -- recent apps show already, the finger is still down
	local Edges = {} -- everything a swipe can start from, besides the home bar
	Edges.HomeSwipe = {
		Begin = function(point)
			if caught or not IsReady() then
				return false
			end
			hand, lift, preview = VelocityTracker.new(), 0, false
			hand:AddSample(Vector2.new(0, 0))
			-- an app that closes is on its way home already: this swipe is not for that app
			carrying = shown ~= nil and ApplicationsManager.Current ~= nil
			if carrying then
				CarryBegin(point, nil, goal == "full" and WindowSpring.Value < 0.985)
			end
		end,
		Move = function(delta)
			hand:AddSample(delta)
			lift = -delta.Y
			if carrying then
				CarryMove(delta)
			elseif State:Get("Session.Route") == "Home" and (Recents.Held or lift > Motion.HomeLift and not ApplicationsManager.IsFlying()) then
				preview = true
				Recents.Hold(lift, delta.X)
			end
		end,
		End = function(moved)
			local speed = hand:GetVelocity().Y
			local wasPreview, mine = preview, carrying and caught == shown and shown ~= nil
			hand, preview = nil, false
			if carrying then
				caught = nil
			end
			local size, place
			if mine then
				size, place = CarrySpeed(moved)
			end
			local flick = speed < -Motion.FlickSpeed
			local held = Recents.Held
			if not carrying and not wasPreview and ApplicationsManager.IsFlying() then
				return -- it is still on its way: nothing to do
			end
			if moved and not flick and (wasPreview or lift > Motion.RecentsLift) and speed < Motion.FlickSpeed and (not held or lift > Motion.HomeLift) then
				Recents.LetGo()
				ApplicationsManager.OpenRecents(size, place)
				return
			end
			if wasPreview and State:Get("Session.Route") ~= "Recents" then
				Recents.Show(false)
				Recents.Held = false
			end
			if not moved or flick then
				ApplicationsManager.GoHome(size, place)
				if mine then
					MoveWindow("icon", size, place) -- also when it was closing already
				end
			elseif mine then
				ApplicationsManager.OpenApp(shown, size, place)
			end
		end,
	}
	Drag(NavZone, Edges.HomeSwipe)
	-- On a small screen a finger rarely starts exactly on the glass: the rim below it and the gap under the phone count too
	Edges.Home = New("TextButton", Display.Parent, {
		Name = "HomeSwipeEdge", Size = UDim2.new(1, 0, 0, 24), Position = UDim2.new(0, 0, 0, 10.64 + SCREEN_H), BackgroundTransparency = 1,
		Text = "", AutoButtonColor = false, ZIndex = 105, Visible = false,
	})
	Drag(Edges.Home, Edges.HomeSwipe)

	-- Back: pull in from the left or right edge
	function Edges.Back(side) -- 0 = left, 1 = right
		local inward = side == 0 and 1 or -1
		local edge = New("TextButton", Display, {
			Name = side == 0 and "BackZoneLeft" or "BackZoneRight", Size = UDim2.new(0, 13, 1, -130),
			AnchorPoint = Vector2.new(side, 0), Position = UDim2.new(side, 0, 0, 90), BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, ZIndex = 51, Visible = false,
		})
		local arrow = New("TextLabel", Display, {
			Name = "BackArrow", Size = UDim2.new(0, 40, 0, 40), AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = RGB(20, 20, 26), BackgroundTransparency = 1, Text = side == 0 and "<" or ">",
			TextColor3 = WHITE, TextTransparency = 1, TextSize = 18, Weight = "Bold", ZIndex = 52, Visible = false,
		})
		Round(arrow)
		local y = 0
		local pull = Spring.new(0, Motion.Back, function(p)
			arrow.Visible = p > 0.01
			arrow.Position = UDim2.new(side, inward * (46 * math.min(p, 1.3) - 24), 0, y)
			arrow.BackgroundTransparency = 1 - 0.75 * math.clamp(p, 0, 1)
			arrow.TextTransparency = p >= 1 and 0 or 1 - 0.6 * math.clamp(p, 0, 1)
		end)
		local from = 0
		local card -- nil: not decided yet, true: this finger pulls up a card of recent apps, false: it is a back swipe
		local BackSwipe = {
			Begin = function(point)
				y = (point.Y - Display.AbsolutePosition.Y) / PhoneScale
				from = pull:Catch()
				card = nil
				if State:Get("Session.Route") ~= "Recents" or ControlCenter.IsOpen then
					card = false
				else
					Recents.Touch.Begin(point + Vector2.new(inward * 30 * PhoneScale, 0))
				end
			end,
			Move = function(delta)
				if card == nil and delta.Magnitude > Motion.PageSlop then
					card = math.abs(delta.Y) > math.abs(delta.X)
					if not card then
						Recents.Touch.End(false)
					end
				end
				if card ~= false then
					if card then
						Recents.Touch.Move(delta)
					end
					return
				end
				pull:Hold(math.max(Soften(from + inward * delta.X / Motion.BackDistance, 0, 1), 0))
			end,
			End = function(moved)
				if card ~= false then
					Recents.Touch.End(moved)
				end
				if not card and moved and pull:Aim(moved) >= 1 and IsReady() then
					ApplicationsManager.Back()
				end
				pull:Release(0, moved)
			end,
		}
		Drag(edge, BackSwipe)
		-- the rim beside the glass belongs to it
		local rim = New("TextButton", Display.Parent, {
			Name = side == 0 and "BackEdgeLeft" or "BackEdgeRight", Size = UDim2.new(0, 26, 0, SCREEN_H - 130),
			AnchorPoint = Vector2.new(1 - side, 0), Position = UDim2.new(side, side == 0 and 14 or -14, 0, 100.64),
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 105, Visible = false,
		})
		Drag(rim, BackSwipe)
		Edges[#Edges + 1] = edge
		Edges[#Edges + 1] = rim
	end
	Edges.Back(0)
	Edges.Back(1)

	EveryFrame(function()
		-- the finger paused above the home bar: show recent apps
		if hand and not preview and lift > Motion.RecentsLift and hand:GetVelocity().Magnitude < 60 then
			preview = true
			Recents.Show(true)
		end
		local route = State:Get("Session.Route")
		local ready = IsReady() and (route == "Home" or route == "App" or route == "Recents")
		local back = ready and (ControlCenter.Spring.Value > 0.98
			or ControlCenter.Spring.Value < 0.02 and (route == "Recents" or route == "App" and not Grab.Visible))
		if NavZone.Visible ~= ready then
			NavZone.Visible = ready
		end
		local low = ready and ControlCenter.Spring.Value < 0.02
		if Edges.Home.Visible ~= low then
			Edges.Home.Visible = low
		end
		if Edges[1].Visible ~= back then
			for _, edge in ipairs(Edges) do
				edge.Visible = back
			end
		end
	end)
end
end

--=====================================================================
-- START
--=====================================================================

Chassis2D.Restore()
Chassis2D.SetUp(true)

Environment.ColorOS17 = {
	Motion = Motion, -- change numbers while it runs, e.g. getgenv().ColorOS17.Motion.AppHome.Damping = 0.7
	State = State,
	Spring = Spring,
	VelocityTracker = VelocityTracker,
	Chassis2D = Chassis2D,
	Hardware3D = Hardware3D,
	FluidCloud = FluidCloud,
	BlurEngine = BlurEngine,
	ControlCenter = ControlCenter,
	ApplicationsManager = ApplicationsManager,
	Destroy = function()
		if Running then
			DropAll()
			Running = false
			if State.SavePending then
				State:Save()
			end
			Undo(RootScope)
		end
	end,
}

AssetEngine.Started()
print("[ColorOS17] Build " .. BUILD .. ". Ready. " .. State:Get("Session.RaiseKey") .. " raises the phone and puts it away. If the screen is black, hold the power button on the right side for " .. Motion.PowerHold .. " s.")
return Environment.ColorOS17
