-- Compatibility selection facade: zero-based indices and Cancel row result.
-- All lifecycle, input, rendering and resource ownership belong to MenuAPI.
local OptionMenu={}
local PanelFit=require('scripts/net-games/menuAPI/layouts/slice_fit')
function OptionMenu.select(player_id, options, title, config)
    config=config or {}
    local labels, cancel = {}, nil
    if type(options)=='table' then
        for i,label in ipairs(options) do
            labels[i]=label
            if not cancel and type(label)=='string' and label:lower():match('^%s*cancel%s*$') then cancel=i end
        end
        if not cancel then labels[#labels+1]='Cancel'; cancel=#labels end
    end
    return Async.create_promise(function(resolve)
        local MenuAPI=require('scripts/net-games/menuAPI/main')
        if type(options)~='table' or MenuAPI.is_open(player_id) then resolve(nil); return end
        local result,done
        local function finish(value) if not done then done=true; resolve(value) end end
        local function rows()
            local out={}
            for i,label in ipairs(labels) do out[i]={id=tostring(i),text=tostring(label)} end
            return out
        end
        local function call(handler, index, delta, st)
            if not handler then return false end
            local ok,handled
            if delta then ok,handled=pcall(handler,index-1,delta,labels)
            else ok,handled=pcall(handler,index-1,labels) end
            if not ok then print('[MenuAPI] Option handler failed: '..tostring(handled)); return true end
            if handled==true and MenuAPI.get_state(player_id)==st then
                MenuAPI.set_rows(player_id,rows(),true)
            end
            return handled==true
        end
        local slice_config={centered=config.centered,mugshot=config.mugshot,width_samples=config.width_samples,
            aligned_values=config.aligned_values, counter=config.counter==true,
            anchor=config.anchor,x=config.x,y=config.y,text_scale=config.text_scale,scrollbar=config.scrollbar,
            header_texture=config.header_texture,header_animation=config.header_animation,
            body_texture=config.body_texture,body_animation=config.body_animation,slice_scale=config.slice_scale}
        for _,key in ipairs(PanelFit.keys) do slice_config[key]=config[key] end
        local state=MenuAPI.open(player_id,{
            type='option_menu',title=title or 'Select an option',rows=rows(),
            visible_rows=config.max_visible or #labels,
            selection_memory=config.selection_memory,
            silent=true,close_on_select=true,
            vertical_navigation_priority=config.vertical_navigation_priority==true,
            replace_changed_glyphs=config.replace_changed_glyphs==true,
            slice_config=slice_config,
            on_horizontal=function(_,index,delta,st) return call(config.on_horizontal,index,delta,st) end,
            on_confirm=function(_,index,st) return call(config.on_confirm,index,nil,st) end,
            on_select=function(_,index) result=index-1 end,
            on_cancel=function() result=cancel-1 end,
            on_close=function(reason)
                if reason=='select' or reason=='cancel' then finish(result) else finish(nil) end
            end,
        })
        if not state then finish(nil) end
    end)
end
return OptionMenu
