"""Offline feature selection, preserving v2.5.3 game data and validating every subset."""
import hashlib
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from lupa import LuaRuntime

template = Path(__file__).resolve().parents[1] / 'package-template'
scripts = template / 'payload/Game/Binaries/Win64/ue4ss/Mods/AC8SourceInit/Scripts'
settings = (template / 'Feature-Settings.ps1').read_text('utf-8-sig')
groups = dict(re.findall(r"^  ([a-z]+)=@\{Label='[^']+';Fields=([0-9]+)\}", settings, re.M))
assert len(groups) == 12 and sum(map(int, groups.values())) == 375
ui = ET.parse(template / 'Launcher-GUI.xaml')
names = [element.get('{http://schemas.microsoft.com/winfx/2006/xaml}Name', '') for element in ui.iter()]
assert [n[8:] for n in names if n.startswith('Feature_')] == list(groups)
for name in ('GuidanceOnly', 'MouseOnly', 'FullInstall', 'ExtraModsEnabled', 'ExtraMods'):
    assert names.count(name) == 1
assert not set(names).intersection(('AppRepair', 'AppUpdate', 'AutoUpdate'))
# SHA256 of source_spec.lua at CreeperUX v2.5.3 (7ca2409), normalized to LF.
assert hashlib.sha256((scripts / 'source_spec.lua').read_text('utf-8').encode()).hexdigest() == (
    '9c192938b9aabf1b62645bb38201b87ac8ae5570ada32379386991c8b7e34458'
)
lua = LuaRuntime()
for module in ('source_spec', 'config', 'selected_spec'):
    lua.execute("local name, source=...;package.preload[name]=assert(load(source, '@'..name))",
                module, (scripts / (module + '.lua')).read_text('utf-8'))
lua.globals().keys = lua.table_from(list(groups))
lua.globals().counts = lua.table_from({key: int(count) for key, count in groups.items()})
lua.execute(r"""
local original = require('source_spec')
local function selectMode(selection)
 package.loaded.config,package.loaded.selected_spec,package.loaded.installation_mode=nil,nil,nil
 package.preload.installation_mode=function() return selection end
 local spec=require('selected_spec')
 return spec.patches,require('config').msl_visuals
end
local owner={}
for _,key in ipairs(keys) do
 local subset,visuals=selectMode('custom:'..key)
 assert(#subset==counts[key] and visuals==(key=='visuals'))
 for _,entry in ipairs(subset) do
  assert(not owner[entry],'Overlapping feature groups')
  owner[entry]=key
 end
end
for mask=1,2^#keys-1 do
 local active,selected={},{}
 for index,key in ipairs(keys) do
  if mask & (1 << (index-1)) ~= 0 then
   active[key]=true
   selected[#selected+1]=key
  end
 end
 local subset,visuals=selectMode('custom:'..table.concat(selected,','))
 assert(visuals==(active.visuals==true))
 local i=0
 for _,entry in ipairs(original.patches) do
  assert(owner[entry],'Unmapped upstream value')
  if active[owner[entry]] then
   i=i+1
   assert(subset[i]==entry,'Reordered, omitted or substituted value')
  end
 end
 assert(#subset==i)
end
for _,bad in ipairs({'none','custom:','custom:unknown','custom:speed,speed','custom:,speed',
                      'custom:speed,','custom:speed,,assist','custom:visuals;foo','full:damage'}) do
 assert(not pcall(selectMode,bad),'invalid selection accepted: '..bad)
end
""")
print('PASS 4,095 nonempty feature combinations, upstream values/order, launcher controls, invalid modes.')
