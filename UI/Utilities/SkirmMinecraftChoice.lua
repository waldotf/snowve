-- Ordered, persistent frames over the existing building-sale network command.
-- All signal buildings have GoldMaintenance=0: DoSellBuilding rejects the sale
-- before changing anything, but ResponseSellBuilding still calls CitySoldBuilding.
-- A frame is BEGIN, ten decimal turn digits, OPTION. Only the OPTION commits.
-- Partial frames live in hidden buildings, including across saves and hotjoins.
SkirmMinecraftChoice = {};
local C = SkirmMinecraftChoice;
local MAX_TURN = 2147483647;
C.iValue = GameInfoTypes.BUILDING_MINECRAFT_FRAME_VALUE;
C.iLength = GameInfoTypes.BUILDING_MINECRAFT_FRAME_LENGTH;
C.iBegin = GameInfoTypes.BUILDING_MINECRAFT_SIGNAL_BEGIN;
C.iSteveBegin = GameInfoTypes.BUILDING_MINECRAFT_SIGNAL_STEVE_BEGIN;
C.iSteveHurry = GameInfoTypes.BUILDING_MINECRAFT_SIGNAL_STEVE_HURRY;
C.iSteveEnd = GameInfoTypes.BUILDING_MINECRAFT_SIGNAL_STEVE_END;
C.iKind = GameInfoTypes.BUILDING_MINECRAFT_FRAME_KIND;
C.iUnit = GameInfoTypes.BUILDING_MINECRAFT_FRAME_UNIT;
C.iPlot = GameInfoTypes.BUILDING_MINECRAFT_FRAME_PLOT;
C.tDigits = {};
C.tOptions = {};
C.tTokens = { [C.iBegin] = { Kind = "BEGIN" } };
C.tTokens[C.iSteveBegin] = { Kind = "STEVE_BEGIN" };
C.tTokens[C.iSteveEnd] = { Kind = "STEVE_END" };
C.tTokens[C.iSteveHurry] = { Kind = "STEVE_END", Hurry = true };
local keys = { "FOOD", "PRODUCTION", "GOLD", "CULTURE", "FAITH", "GOLDEN_AGE", "ENGINEER", "TILES", "UNIT" };
for digit = 0, 9 do
	local id = GameInfoTypes["BUILDING_MINECRAFT_SIGNAL_DIGIT_" .. digit];
	C.tDigits[digit] = id;
	C.tTokens[id] = { Kind = "DIGIT", Value = digit };
end
for index, key in ipairs(keys) do
	local id = GameInfoTypes["BUILDING_MINECRAFT_SIGNAL_" .. key];
	C.tOptions[index] = id;
	C.tTokens[id] = { Kind = "OPTION", Value = index };
end

local function Set(city, building, value)
	if city:GetNumRealBuilding(building) ~= value then
		city:SetNumRealBuilding(building, value);
	end
end

function C.Reset(city)
	Set(city, C.iLength, 0);
	Set(city, C.iValue, 0);
	Set(city, C.iKind, 0);
	Set(city, C.iUnit, 0);
	Set(city, C.iPlot, 0);
end

function C.Encode(turn, option)
	if type(turn) ~= "number" or turn < 0 or turn > MAX_TURN or turn ~= math.floor(turn)
	or C.tOptions[option] == nil then
		return nil;
	end
	local frame = { C.iBegin };
	local digits = string.format("%010d", turn);
	for i = 1, #digits do
		frame[#frame + 1] = C.tDigits[tonumber(string.sub(digits, i, i))];
	end
	frame[#frame + 1] = C.tOptions[option];
	return frame;
end

function C.EncodeSteve(turn, unit, plot, hurry)
	local frame = { C.iSteveBegin };
	local numbers = {turn, unit, plot};
	for index = 1, 3 do
		local number = numbers[index];
		if type(number) ~= "number" or number < 0 or number > MAX_TURN or number ~= math.floor(number) then
			return nil;
		end
		local digits = string.format("%010d", number);
		for i = 1, #digits do
			frame[#frame + 1] = C.tDigits[tonumber(string.sub(digits, i, i))];
		end
	end
	frame[#frame + 1] = hurry and C.iSteveHurry or C.iSteveEnd;
	return frame;
end

-- Called only by the synchronized CitySoldBuilding listener, never by the UI.
-- Unknown (ordinary-sale) IDs leave the frame untouched.
function C.Receive(city, building)
	local token = C.tTokens[building];
	if token == nil then
		return nil;
	end
	if token.Kind == "BEGIN" or token.Kind == "STEVE_BEGIN" then
		C.Reset(city);
		Set(city, C.iKind, token.Kind == "STEVE_BEGIN" and 1 or 0);
		Set(city, C.iLength, 1);
		return nil;
	end
	local length = city:GetNumRealBuilding(C.iLength);
	local steve = city:GetNumRealBuilding(C.iKind) == 1;
	local field = length <= 10 and C.iValue or length <= 20 and C.iUnit or C.iPlot;
	local value = city:GetNumRealBuilding(field);
	if token.Kind == "DIGIT" and length >= 1 and length <= (steve and 30 or 10) then
		value = value * 10 + token.Value;
		if value <= MAX_TURN then
			Set(city, field, value);
			Set(city, C.iLength, length + 1);
			return nil;
		end
	elseif token.Kind == "OPTION" and not steve and length == 11 then
		local turn = city:GetNumRealBuilding(C.iValue);
		C.Reset(city);
		return turn, token.Value;
	elseif token.Kind == "STEVE_END" and steve and length == 31 then
		local turn = city:GetNumRealBuilding(C.iValue);
		local unit = city:GetNumRealBuilding(C.iUnit);
		local plot = city:GetNumRealBuilding(C.iPlot);
		C.Reset(city);
		return turn, nil, unit, plot, token.Hurry;
	end
	C.Reset(city);
	return nil;
end
