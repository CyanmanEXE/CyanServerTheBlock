-- Server root, alongside scripts/ and assets/. Restart to apply changes.
return {
    debugging_on = true,        -- Enable shared logger and permit optional camera tracing.
    printing_on = true,         -- Console output from Lua print() and the shared logger.
    console_colors = true,      -- ANSI colors. Disable for plain terminals or service logs.
    log_prints = false,         -- Also save ordinary prints to scripts/_DEBUGGING/console/.
                                -- Requires debugging_on and works even if printing_on is false.

    -- Permanently remove ALL old contents of scripts/_DEBUGGING at boot,
    -- including nested folders and non-log files, even with logging disabled.
    fresh_logs_on_boot = false,
}
