-- Public entry point. Existing logger imports remain supported.
local printer = require('scripts/diagnostics/printer')
local logger = require('scripts/logger/logger')
return {
    logger = logger,
    printer = printer,
    register = logger.register,
    register_subsystem = logger.register_subsystem,
    print = printer.print,
    color = printer.color,
    flush_all = logger.flush_all,
}
