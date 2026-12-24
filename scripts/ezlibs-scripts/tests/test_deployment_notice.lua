-- Run with Lua 5.2+ from the server root. Native email/Net calls are mocked.
local base="scripts/ezlibs-scripts/"
local noop=function() end
package.loaded["scripts/logger/logger"]={register=function()
    return {register_subsystem=function() return {warn=noop,info=noop} end}
end}
package.loaded[base.."helpers"]={}
package.loaded[base.."ezmemory"]={}
package.loaded[base.."ezbus"]={emit=noop}
package.loaded[base.."ezconfig"]={}
local inbox,ring,popups={}, {}, {}
local busy={a=true}
local failed={}
Net={}
function Net:on() end
function Net.send_player_email(id,mail)
    if failed[id] then return false end
    inbox[#inbox+1]={id=id,mail=mail}
end
function Net.ring_player_hud(id) ring[#ring+1]=id end
function Net.message_player(id,text) popups[#popups+1]={id,text} end
function Net.is_player_battling(id) return busy[id]==true end
function Net.is_player_in_widget() return false end
function Net.is_player_input_locked() return false end

local email=require(base.."ezemail")
assert(email.send_temp("z",{id="test"},{notify=false})==true)
failed.z=true
assert(email.send_temp("z",{id="failure"},{notify=false})==false)
inbox={}
local M=require(base.."ezannounce/deployment_notice")
local now=1000
local active={token="first",state="pending",deadline=1300}
local online={a=true,b=true}
local acks={}
local c=M.new(email,package.loaded[base.."ezbus"],{
    path="/fake/notice",
    clock=function()return now end,
    read_notice=function()return active end,
    players=function()return online end,
    ack=function(path,token,t) acks[#acks+1]={token,t};return true end,
})
local function count(id,phase)
    local n=0
    for _,row in ipairs(inbox) do
        if row.id==id and row.mail.id:match("_"..phase.."$") then n=n+1 end
    end
    return n
end

failed.b=true
c.poll()
assert(count("a","initial")==1 and count("b","initial")==0 and #acks==0)
assert(#ring==1 and #popups==0,"busy player must not receive popup")
failed.b=nil
now=1002; c.poll()
assert(count("a","initial")==1 and count("b","initial")==1 and #acks==1)
assert(#popups==1 and popups[1][1]=="b")
assert(inbox[1].mail.title=="Server Maintenance" and inbox[1].mail.from=="Admin")
assert(inbox[1].mail.body:match("5 minutes"))
busy.a=false; now=1004; c.poll()
assert(#popups==2 and popups[2][1]=="a" and #inbox==2)
online.c=true;now=1122;c.poll()
assert(count("c","initial")==1 and inbox[#inbox].mail.body:match("3 minutes"))
now=1241;c.poll()
assert(count("a","reminder")==1 and count("b","reminder")==1 and count("c","reminder")==1)
local received=#inbox;now=1243;c.poll();assert(#inbox==received)
online.d=true;now=1244;c.poll()
assert(count("d","reminder")==1 and count("d","initial")==0)
c.disconnect("a");now=1246;c.poll();assert(count("a","reminder")==2)
local ack_before=#acks
active={token="first",state="cancelled",deadline=1250};now=1250;c.poll()
assert(count("a","cancelled")==1 and count("d","cancelled")==1 and #acks==ack_before)
active=nil;c.poll()
-- Empty server ACK and late join, unexpected removal publishes cancellation.
online={};active={token="second",state="pending",deadline=1550};c.poll()
assert(acks[#acks][1]=="second")
online={a=true};c.poll();assert(count("a","initial")==2)
active=nil;c.poll();assert(count("a","cancelled")==2)

-- Actual bounded file parser and stale rejection.
local temp=os.tmpname()
local function write(s) local f=assert(io.open(temp,"wb"));f:write(s);f:close() end
write("ONB_UPDATE_NOTICE_V1\nabc-123\npending\n1500\n")
local n=M.read_notice(temp,1200);assert(n and n.token=="abc-123" and n.deadline==1500)
assert(not M.read_notice(temp,1700))
write("ONB_UPDATE_NOTICE_V1\nabc-123\ninvalid\n1500\n");assert(not M.read_notice(temp,1200))
write(string.rep("x",513));assert(not M.read_notice(temp,1200))
os.remove(temp)
-- Exercise the real file-to-file ACK handoff on the Linux deployment platform.
local dir=os.tmpname();os.remove(dir)
assert(os.execute("mkdir -p '"..dir.."/ack'"))
local path=dir.."/notice"
local f=assert(io.open(path,"wb"));f:write("ONB_UPDATE_NOTICE_V1\ntest-token\npending\n1500\n");f:close()
local real=M.new(email,package.loaded[base.."ezbus"],{path=path,clock=function()return 1200 end,players=function()return {} end})
assert(real.poll())
local ack_file=assert(io.open(dir.."/ack/ack","rb"));assert(ack_file:read("*a")=="test-token 1200\n");ack_file:close()
-- Load the active announcer with the real bridge, isolated from the live runtime.
os.remove(dir.."/ack/ack")
local real_getenv=os.getenv
os.getenv=function(k) if k=="ONB_UPDATE_NOTICE_PATH" then return path end return real_getenv(k) end
local timers={}
Async={sleep=function(delay) return {and_then=function(fn) timers[delay]=fn end} end}
function Net.list_areas() return {"instance"} end
function Net.list_players(area) assert(area=="instance");return {"joined"} end
local stamp=os.time()
local notice=assert(io.open(path,"wb"))
notice:write("ONB_UPDATE_NOTICE_V1\nstartup-test\npending\n",stamp+300,"\n");notice:close()
local before=#inbox
require(base.."ezannounce/ezannounce")
assert(#inbox==before+1 and inbox[#inbox].id=="joined" and timers[2] and timers[10])
local receipt=assert(io.open(dir.."/ack/ack","rb"))
assert(receipt:read("*a"):match("^startup%-test %d+\n$"));receipt:close()
timers[2]();assert(#inbox==before+1)
os.getenv=real_getenv
os.remove(dir.."/ack/ack");os.remove(path);os.remove(dir.."/ack");os.remove(dir)
print("PASS: real ezemail transient send, five-minute maintenance mail, acknowledgments, busy input safeguards, late joins, reminder, cancellation, malformed/stale notices")
