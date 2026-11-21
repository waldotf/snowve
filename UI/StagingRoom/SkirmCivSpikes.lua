-- Era spikes of the drafter civs: how hard a civ pushes in each era window, mostly through its unique
-- units. The lobby drafter (StagingRoom.lua) prefers drafts in which both teams have spikes in the same
-- windows, so a team rarely meets a spike like the Janissaries without one of its own.
--
-- Windows of a skirmish game (Classical start at turn 33, end around turn 93):
--   K  Classical (turn 33 to 50; Ancient units count here)
--   M  Medieval (50 to 70)
--   R  Renaissance (70 to 90)
--   I  Cavalry and early Industrial (from 85)
-- Values: 1 solid, 2 strong, 3 the other team needs an answer. A missing window or civ is 0.
-- Names as in SkirmCivTiers.lua. Only unique units are rated so far, not unique abilities or buildings.

SkirmCivSpikes = SkirmCivSpikes or {};
local M = SkirmCivSpikes;

M.Windows = { "K", "M", "R", "I" };

M.Spikes = {
	-- S
	["Rome"] = { K = 3 },
	["Macedonia"] = { K = 3 },
	["Byzantium"] = { K = 2 },
	["Huns"] = { K = 1 },
	["Sparta"] = { K = 1 },
	["Atlantis"] = { K = 1 },
	["Minecraft"] = { K = 1 },
	["China"] = { M = 3 },
	["Livonian Order"] = { M = 3 },
	["Goths"] = { M = 3 },
	["England"] = { M = 2 },
	["Uruguay"] = { M = 2 },
	["Hawaii"] = { M = 2 },
	["Papal States"] = { M = 2 },
	["Gauls"] = { M = 1 },
	["Nigeria"] = { M = 1 },
	["Teutonic Order"] = { M = 1 },
	["Commonwealth"] = { R = 3 },
	["Burma"] = { R = 1 },
	["Russia"] = { I = 2 },
	["Soviet Union"] = { I = 2 },

	-- A
	["Rashidun"] = { K = 2 },
	["Nebraska"] = { K = 1 },
	["Madagascar"] = { K = 1 },
	["Los Angeles"] = { K = 1 },
	["Sioux"] = { K = 1 },
	["Greece"] = { K = 1 },
	["Polynesia"] = { K = 1 },
	["Tikal"] = { K = 1 },
	["Zulu"] = { M = 3 },
	["Denmark"] = { M = 2 },
	["Pokemon"] = { M = 2 },
	["Call of Duty"] = { M = 2 },
	["Argentina"] = { M = 2 },
	["Wales"] = { M = 2 },
	["Bengal"] = { M = 2, I = 1 },
	["Korea"] = { M = 1 },
	["Ayyubids"] = { M = 1 },
	["Georgia"] = { M = 1 },
	["Missouri"] = { M = 1 },
	["Lithuania"] = { M = 1 },
	["Texas"] = { R = 3, I = 1 },
	["America"] = { R = 2 },
	["Canada 2"] = { R = 2 },
	["Philippines"] = { R = 1 },
	["Afghanistan"] = { I = 3 },
	["Cuba"] = { I = 1 },

	-- B
	["Carthage"] = { K = 2 },
	["Triumvirate"] = { K = 2 },
	["Iroquois"] = { K = 2 },
	["Celts"] = { K = 1 },
	["Persia"] = { K = 1 },
	["Qin"] = { K = 1 },
	["Kongo"] = { K = 1 },
	["Normandy"] = { K = 1 },
	["Aztecs"] = { K = 1 },
	["Olmec"] = { M = 3 },
	["Arabia"] = { M = 2 },
	["Timurids"] = { M = 2 },
	["Siam"] = { M = 2 },
	["Songhai"] = { M = 1 },
	["Wallachia"] = { M = 1 },
	["Ottomans"] = { R = 3 },
	["France"] = { R = 2 },
	["Hungary"] = { R = 2 },
	["Netherlands"] = { R = 2 },
	["Paraguay"] = { R = 1 },
	["Bolivia"] = { I = 1 },
	["Norway"] = { I = 1 },
	["Colombia"] = { I = 1 },

	-- C
	["Maya"] = { K = 1 },
	["Babylon"] = { K = 1 },
	["Akkad"] = { K = 1 },
	["Umayyads"] = { K = 1 },
	["Mali"] = { K = 1 },
	["Khmer"] = { M = 2 },
	["Mongolia"] = { M = 2 },
	["Venice"] = { M = 2 },
	["R'lyeh"] = { M = 2 },
	["Golden Horde"] = { M = 2 },
	["Bulgaria"] = { M = 1 },
	["Franks"] = { M = 1 },
	["Moldova"] = { M = 1 },
	["Jerusalem"] = { M = 1 },
	["Switzerland"] = { M = 1 },
	["Bohemia"] = { M = 1 },
	["Poland"] = { M = 1 },
	["Moors"] = { R = 3 },
	["Spain"] = { R = 2 },
	["Ukraine"] = { R = 2 },
	["Germany"] = { R = 1 },
	["Prussia"] = { I = 3 },
	["Belgium"] = { I = 2 },
	["Ireland"] = { I = 2 },
	["Manchuria"] = { I = 2 },
	["Brazil"] = { I = 1 },
	["Romania"] = { I = 1 },
	["Morocco"] = { I = 1 },

	-- D
	["Armenia"] = { K = 2 },
	["Palmyra"] = { K = 2 },
	["Mordor"] = { K = 2 },
	["Sumeria"] = { K = 1 },
	["Vandals"] = { K = 1 },
	["Hittites"] = { K = 1 },
	["Inca"] = { K = 1 },
	["Skyrim"] = { K = 1 },
	["Japan"] = { M = 2 },
	["Rohan"] = { M = 2 },
	["Greenland"] = { M = 1 },
	["Italy"] = { M = 1 },
	["Gondor"] = { K = 1, M = 1 },
	["Mughals"] = { R = 2 },
	["Bavaria"] = { R = 1 },
	["United Kingdom"] = { R = 1 },
	["Buganda"] = { R = 1 },
	["The Empire"] = { K = 1, M = 1, I = 3 },
	["Shoshone"] = { I = 1 },
	["Ethiopia"] = { I = 1 },

	-- F
	["Assyria"] = { K = 2 },
	["Egypt"] = { K = 1 },
	["Indonesia"] = { K = 1 },
	["Iceland"] = { K = 1 },
	["India"] = { K = 1 },
	["Israel"] = { K = 1 },
	["Ogre Kingdoms"] = { M = 2 },
	["Isengard"] = { K = 1, M = 2 },
	["Finland"] = { M = 1 },
	["Hormuz"] = { M = 1 },
	["Turkey"] = { R = 2 },
	["Scotland"] = { R = 1 },
	["Sweden"] = { R = 1 },
	["Austria"] = { I = 1 },
	["Boers"] = { I = 1 },
	["Canada"] = { I = 1 },
	["Mysore"] = { I = 1 },
};

-- Spike of a drafter civ name in a window; 0 when it has none.
function M.Get( civName, window )
	local spikes = M.Spikes[ civName ];
	return spikes and spikes[ window ] or 0;
end
