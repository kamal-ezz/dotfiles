hl.config({
    animations = {
        enabled = true,
    },
})

hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.curve("almostLinear", { type = "bezier", points = { {0.5, 0.5}, {0.75, 1} } })
hl.curve("quick",        { type = "bezier", points = { {0.15, 0}, {0.1, 1} } })
hl.curve("snappy",       { type = "spring", mass = 1, stiffness = 360, damping = 32 })

for _, animation in ipairs({
    { leaf = "global",           speed = 6,   bezier = "default" },
    { leaf = "border",           speed = 2,   bezier = "easeOutQuint" },
    { leaf = "windows",          speed = 3,   spring = "snappy" },
    { leaf = "windowsIn",        speed = 2.6, spring = "snappy",       style = "popin 88%" },
    { leaf = "windowsOut",       speed = 1.6, bezier = "quick",        style = "popin 90%" },
    { leaf = "fadeIn",           speed = 1.5, bezier = "almostLinear" },
    { leaf = "fadeOut",          speed = 1.2, bezier = "almostLinear" },
    { leaf = "fade",             speed = 2,   bezier = "quick" },
    { leaf = "layers",           speed = 2.2, bezier = "easeOutQuint" },
    { leaf = "layersIn",         speed = 2,   bezier = "easeOutQuint", style = "fade" },
    { leaf = "layersOut",        speed = 1.3, bezier = "quick",        style = "fade" },
    { leaf = "fadeLayersIn",     speed = 1.5, bezier = "almostLinear" },
    { leaf = "fadeLayersOut",    speed = 1.2, bezier = "almostLinear" },
    { leaf = "workspaces",       speed = 1.8, bezier = "almostLinear", style = "fade" },
    { leaf = "workspacesIn",     speed = 1.2, bezier = "almostLinear", style = "fade" },
    { leaf = "workspacesOut",    speed = 1.5, bezier = "almostLinear", style = "fade" },
    { leaf = "specialWorkspace", speed = 2.4, bezier = "easeOutQuint", style = "slidefadevert -10%" },
    { leaf = "zoomFactor",       speed = 5,   bezier = "quick" },
}) do
    animation.enabled = true
    hl.animation(animation)
end
