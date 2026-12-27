-- One optional request per player per interval. No automatic expansion.
return {
    enabled=true,
    blackout=true, -- disable to retain background loading without a lock
    settle=0.0, -- release on the final request tick, no additional wait
    join_timeout=20, -- fail open even if the queue stalls
    early_sprite=true, -- attempt coverage during player_request, then draw on join
    dependencies="controlled", -- "off" disables the diagnostic ZIP requests
    include_standalone=true, -- false limits the test to the unified package providers
    first_index=1, -- 1-based index in the startup DEP_INDEX list
    limit="all", -- 0 disables extra requests, 1 isolates one provider
    spacing=0.05, -- seconds between requests, including after the main ZIP
    first={"Roll","Champy","KillPlant","FireManPoN","WoodmanPoN","ProtomanPoN","DreamMeraru","BigBrute","ShadowManPoN","HeelNavi","IceManPoN","GutsManPoN","BurnerMan","QuickMan","AirMan"},
    board_timeout=4, preload_mode="encounter", interval=2,
    include_other_maps=false, priority={"ezencounters.zip"},
    area_only={["ezencounters-liberation-debuglib.zip"]=true},
}
