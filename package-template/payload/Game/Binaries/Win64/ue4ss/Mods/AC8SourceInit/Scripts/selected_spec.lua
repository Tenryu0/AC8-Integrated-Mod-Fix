-- Select complete sets of existing game overrides without altering their values or order.
local original=require('source_spec')
local config=require('config')
local groups={
 guidance={count=32, fields={'HomingForesightAmount'}},
 speed={count=44, fields={'SpeedMaximum', 'LockonMaximumSpeed', 'LockonInitialSpeed', 'LockonAccelerationTime', 'Acceleration', 'InitialDropSpeed', 'SpeedMaxKmph', 'AccelerationKmph'}},
 handling={count=28, fields={'MaxHomingAngle', 'MaxRotationAngle', 'bIsHoming', 'HomingType'}},
 lifetime={count=14, fields={'LifeTime'}},
 lock={count=30, fields={'LockonRange', 'LockonAngle', 'LockOnTargetType', 'LockonRangeInMeters'}},
 assist={count=24, fields={'TargetSelectionMidRange', 'SelectionAssistRange', 'SelectionAssistAngle', 'TargetSelectionMidRangeInMeters'}},
 cloud={count=26, fields={'HomingReductionInCloud', 'HomingCloudThreshold', 'LockonRangeReductionInCloud', 'LockonReductionInCloud'}},
 damage={count=7, fields={'damage'}},
 salvo={count=12, fields={'MaxLoadedCount', 'MultipleLockOnMaxNum', 'bFireAllInOneShot', 'bMultipleLockOn'}},
 proximity={count=94, fields={'bShouldDetonateOnMiss', 'ProximityFuseDuration', 'ProximityFuseRadiusSquared', 'ProximityFuseMeters'}},
 blast={count=64, fields={'AreaOfEffectDamage', 'ExplosionRadius', 'ExplosionRadiusMeters'}},
 visuals={count=0, fields={}},
}
local owner={}
for name,group in pairs(groups) do
 for _,field in ipairs(group.fields) do
  assert(not owner[field],'Duplicate feature field '..field)
  owner[field]=name
 end
end
for name in pairs(config.options) do assert(groups[name],'Unknown feature '..name) end
local patches,counts={},{}
for _,patch in ipairs(original.patches) do
 local name=assert(owner[patch.field],'Unmapped source field '..patch.field)
 counts[name]=(counts[name] or 0)+1
 if config.missile_mode=='full' or config.options[name] then
  patches[#patches+1]=patch
 end
end
for name,group in pairs(groups) do
 assert((counts[name] or 0)==group.count,'Source specification changed for '..name)
end
assert(#original.patches==375,'Unexpected source specification')
return {profiles=original.profiles,tablePath=original.tablePath,patches=patches}
