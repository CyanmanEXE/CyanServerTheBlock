local handlers={}; local calls=0
Net={on=function(self,name,fn) handlers[name]=fn end,get_player_area=function() return 'default' end,move_player_camera=function(...) calls=calls+1; return nil,42 end}
local t=require('scripts/player-interface/camera-trace'); assert(t.install()); local f=Net.move_player_camera; assert(t.install() and f==Net.move_player_camera)
local a,b=Net.move_player_camera('p',1,2,3,0); assert(a==nil and b==42 and calls==1)
handlers.virtual_input({player_id='p'}); handlers.virtual_input({player_id='p'}); handlers.tick({delta_time=2}); local f=assert(io.open('scripts/_DEBUGGING/_CAMERA_TRACE.log')); local s=f:read('*a'); f:close(); assert(s:find('same_tick_input=1',1,true) and s:find('count=1',1,true)); t.enabled=false; Net.move_player_camera('p'); assert(calls==2); print('trace smoke test passed')
