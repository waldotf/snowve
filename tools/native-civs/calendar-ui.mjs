import fs from 'node:fs/promises';
import path from 'node:path';
function once(text,old,next){if(text.split(old).length!==2)throw new Error(`Calendar UI anchor mismatch: ${old.slice(0,80)}`);return text.replace(old,next);}
export async function calendarUI(destination,repoRoot,assetRoot){
  const read=async name=>fs.readFile(path.join(assetRoot,name),'utf8');
  const write=async(name,text)=>{const file=path.join(destination,'UI/InGame',name);await fs.mkdir(path.dirname(file),{recursive:true});await fs.writeFile(file,text);};
  // No NotificationPanel override: other UIs such as EUI replace that panel and
  // EUI also hosts its diplomacy list there. Stock and EUI both show the unknown
  // Creative notification type as a generic notice that activates the popup.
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
