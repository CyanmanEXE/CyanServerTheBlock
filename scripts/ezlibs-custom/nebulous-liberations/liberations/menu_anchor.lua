-- Read the facing again on every open, including after a move or a warp.
return function(pid,piece)
    local direction
    if piece and not piece.player_id then
        local ok,d=pcall(Net.get_bot_direction,piece.id)
        direction=(ok and d) or piece.direction
    elseif piece then
        direction=piece.direction
    end
    if not direction then
        local ok,d=pcall(Net.get_player_direction,pid)
        direction=ok and d
    end
    return tostring(direction):lower():find("right",1,true) and "bottom_left" or "bottom_right"
end
