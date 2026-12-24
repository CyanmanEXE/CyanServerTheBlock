local Input=require('scripts/net-games/menuAPI/input')
local Selector=require('scripts/ezlibs-custom/footbomb/selector_input')
local function test(phase, direction, action, expected)
    local blocked={}
    local ctrl={get_active_direction=function() return direction end,
        is_action_pressed=function(_,a) return a==direction or a==action end,
        is_action_repeated=function() return false end,
        is_action_down=function() return false end,
        require_release=function(_,actions) for _,a in ipairs(actions) do blocked[a]=true end end}
    local yes=function() return true end
    local rep={control={input=function() return ctrl,'owner' end,
        poll=yes,guard_input=yes,is_alive=yes,is_current=yes,on_suspend=yes,on_resume=yes}}
    assert(Selector.activate(rep,phase))
    Selector.poll(rep,.25)
    -- Simulate the two neutral polls required by a controller without history.
    local pressed=ctrl.is_action_pressed
    ctrl.is_action_pressed=function() return false end
    Selector.poll(rep,.1);Selector.poll(rep,.1)
    ctrl.is_action_pressed=pressed
    local p,kind,value=Selector.poll(rep,.1)
    assert(p==phase and kind=='navigate' and value==expected)
    assert(blocked.Confirm and blocked.Cancel)
    assert(rep.selector_input.release_ticks.Confirm==0 and rep.selector_input.release_ticks.Cancel==0)
    if phase=='bomb' then assert(blocked.Up and blocked.Down and not blocked.Left and not blocked.Right) end
    if phase=='navi' then assert(blocked.Left and blocked.Right and not blocked.Up and not blocked.Down) end
end
test('bomb','Right','Confirm',1)
test('bomb','UpLeft','Cancel',-1)
test('navi','Down','Cancel',1)
test('navi','UpRight','Confirm',-1)
test('direction','Up','Confirm','Up')
local blocked={}; local st={release_ticks={Confirm=2,Cancel=2}}
Input.navigation_guard(st,{require_release=function(_,actions) for _,a in ipairs(actions) do blocked[a]=true end end},'owner',{Up=true,Down=true})
assert(blocked.Left and blocked.Right and blocked.Confirm and blocked.Cancel and not blocked.Up and not blocked.Down)
print('PASS: selector navigation priority and incompatible input release guards')
