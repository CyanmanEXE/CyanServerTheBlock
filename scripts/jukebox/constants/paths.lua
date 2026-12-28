local PathStrings = {}

PathStrings.RootPaths = {
    Records = "assets/jukebox/disk_sprites/",
    Tracks = "assets/jukebox/albums/",
    UISprites = "assets/jukebox/ui-sprites/"
}

PathStrings.UIAssetPaths = {
    backdrop = PathStrings.RootPaths.UISprites .. "jukebox-backdrop.png",
    frame = PathStrings.RootPaths.UISprites .. "jukebox-frame.png",
    screenShade = PathStrings.RootPaths.UISprites.."shade-screen.png",
    recordAnimation = PathStrings.RootPaths.Records.."record.animation"
}

return PathStrings
