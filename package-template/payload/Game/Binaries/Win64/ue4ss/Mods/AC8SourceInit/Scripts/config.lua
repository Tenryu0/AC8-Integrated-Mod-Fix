local selection=require('installation_mode')
local options={}
local mode=selection
if type(selection)=='string' and selection:sub(1,7)=='custom:' then
 mode='custom'
 for name in (selection:sub(8)..','):gmatch('([^,]*),') do
  assert(name:match('^[a-z]+$') and not options[name],'Invalid or duplicate feature')
  options[name]=true
 end
 assert(next(options),'Empty feature selection')
else
 assert(mode=='guidance' or mode=='full','Unsupported missile installation mode')
 options.guidance=true
end
return {missile_mode=mode,options=options,acceptance_recording=true,
        msl_visuals=mode=='full' or options.visuals==true}
