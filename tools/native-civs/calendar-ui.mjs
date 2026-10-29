import fs from 'node:fs/promises';
import path from 'node:path';
function once(text,old,next){if(text.split(old).length!==2)throw new Error(`Calendar UI anchor mismatch: ${old.slice(0,80)}`);return text.replace(old,next);}
export async function calendarUI(destination,repoRoot,assetRoot){
  const read=async name=>fs.readFile(path.join(assetRoot,name),'utf8');
  const write=async(name,text)=>{const file=path.join(destination,'UI/InGame',name);await fs.mkdir(path.dirname(file),{recursive:true});await fs.writeFile(file,text);};
  let lua=await read('WorldView/NotificationPanel.lua');
  lua=once(lua,'function OnNotificationAdded( Id, type, toolTip, strSummary, iGameValue, iExtraGameData, ePlayer )',
    'local creativeType = Game.GetNativeCreativeNotificationType and Game.GetNativeCreativeNotificationType();\r\nlocal creativeUnsigned = creativeType and (creativeType < 0 and creativeType + 4294967296 or creativeType);\r\nif creativeType then\r\n\tg_NameTable[creativeType] = "MinecraftCreative";\r\n\tg_NameTable[creativeUnsigned] = "MinecraftCreative";\r\n\tControls.MinecraftCreativeButton:RegisterCallback(Mouse.eLClick, GenericLeftClick);\r\n\tControls.MinecraftCreativeButton:RegisterCallback(Mouse.eRClick, GenericRightClick);\r\nend\r\n\r\nfunction OnNotificationAdded( Id, type, toolTip, strSummary, iGameValue, iExtraGameData, ePlayer )');
  if(lua.split('name == "FreeGreatPerson" or').length!==3)throw new Error('Expected both native calendar control lists');
  lua=lua.replaceAll('name == "FreeGreatPerson" or','name == "FreeGreatPerson" or\r\n\t\tname == "MinecraftCreative" or');
  lua=once(lua,'    local name = g_NameTable[ type ];',
    '    local name = g_NameTable[ type ];\r\n\tif creativeType and (type == creativeType or type == creativeUnsigned) then IconHookup(0, 80, "MINECRAFT_ATLAS", Controls.MinecraftCreativeIcon); end');
  await write('WorldView/NotificationPanel.lua',lua);
  let xml=await read('WorldView/NotificationPanel.xml');
  const original=xml.match(/<Button\b[^>]*ID="FreeGreatPersonButton"[\s\S]*?<\/Button>/)?.[0];
  if(!original)throw new Error('Native calendar notification button missing');
  let custom=original.replace('ID="FreeGreatPersonButton"','ID="MinecraftCreativeButton"');
  custom=custom.replace(/<Image\b[^>]*Texture="assets\\UI\\Art\\Notification\\NotificationIconsFreeGreatPerson.dds"\s*\/>/,
    '<Image ID="MinecraftCreativeIcon" Anchor="C,C" Size="80,80"/>');
  custom=custom.replace(/<AlphaAnim\b[^>]*Texture="assets\\UI\\Art\\Notification\\NotificationIconsFreeGreatPersonGlow2.dds"[^>]*\/>/,'');
  if(!custom.includes('ID="MinecraftCreativeIcon"'))throw new Error('Minecraft calendar icon missing');
  xml=once(xml,original,original+'\r\n\t\t\t<!-- Creative Mode: same native calendar notification layout, own portrait. -->\r\n\t\t\t'+custom);
  await write('WorldView/NotificationPanel.xml',xml);
  let action=await read('WorldView/ActionInfoPanel.lua');
  action='include("SkirmMinecraftCore");\r\n'+action;
  action=once(action,'\t\tstrEndTurnMessage = Locale.ConvertTextKey("TXT_KEY_NOTIFICATION_MAYA_LONG_COUNT");\r\n\t\tstrButtonToolTip = Locale.ConvertTextKey("TXT_KEY_NOTIFICATION_MAYA_LONG_COUNT_TT");',
    '\t\tlocal creativePlayer = Players[Game.GetActivePlayer()];\r\n\t\tif Game.GetNativeCreativeNotificationType and SkirmMinecraft.IsMinecraft(creativePlayer) and SkirmMinecraft.IsPending(creativePlayer) then\r\n\t\t\tstrEndTurnMessage = Locale.ConvertTextKey("TXT_KEY_TRAIT_MINECRAFT_SHORT");\r\n\t\t\tstrButtonToolTip = Locale.ConvertTextKey("TXT_KEY_SKIRM_MINECRAFT_NOTIFICATION");\r\n\t\telse\r\n\t\t\tstrEndTurnMessage = Locale.ConvertTextKey("TXT_KEY_NOTIFICATION_MAYA_LONG_COUNT");\r\n\t\t\tstrButtonToolTip = Locale.ConvertTextKey("TXT_KEY_NOTIFICATION_MAYA_LONG_COUNT_TT");\r\n\t\tend');
  await write('WorldView/ActionInfoPanel.lua',action);
  let maya=await read('Popups/ChooseMayaBonus.lua');
  maya=once(maya,'function OnPopup( popupInfo )',
    'function OnPopup( popupInfo )\r\n\t-- Creative Mode uses the native calendar popup channel with its own view.\r\n\tif popupInfo.Data2 == 1296257618 then return; end');
  await write('Popups/ChooseMayaBonus.lua',maya);
  await fs.copyFile(path.join(repoRoot,'tools/native-civs/MinecraftCalendarPopup.lua'),path.join(destination,'UI/InGame/SkirmMinecraftPopup.lua'));
  await fs.copyFile(path.join(repoRoot,'tools/native-civs/MinecraftCalendarPopup.xml'),path.join(destination,'UI/InGame/SkirmMinecraftPopup.xml'));
}
