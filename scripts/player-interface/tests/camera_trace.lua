-- Exercise optional tracing without reading or appending a production log.
local handlers,calls,output={},0,{}
Net={
    on=function(_,name,fn) handlers[name]=fn end,
    get_player_area=function() return "default" end,
    move_player_camera=function() calls=calls+1;return nil,42 end,
}
local trace=require("scripts/player-interface/camera-trace")
assert(not trace.enabled and not trace.install())
local open=io.open
io.open=function(path,mode)
    if path~="scripts/_DEBUGGING/_CAMERA_TRACE.log" then return open(path,mode) end
    assert(mode=="a")
    return {write=function(_,...) output[#output+1]=table.concat({...}) end,close=function() end}
end
trace.enabled=true
assert(trace.install())
local wrapper=Net.move_player_camera
assert(trace.install() and wrapper==Net.move_player_camera)
local a,b=Net.move_player_camera("p",1,2,3,0)
assert(a==nil and b==42 and calls==1)
handlers.virtual_input({player_id="p"})
handlers.virtual_input({player_id="p"})
handlers.tick({delta_time=2})
io.open=open
local text=table.concat(output)
assert(text:find("same_tick_input=1",1,true) and text:find("count=1",1,true))
trace.enabled=false
Net.move_player_camera("p")
assert(calls==2)
print("PASS: default-off camera trace, opt-in counts and native return values")
