local memory_limit = require("config.memory_limit")

return {
  cmd = memory_limit("3G", "256M", { "intellij-server", "--stdio" }),
  cmd_env = { IJ_JAVA_OPTIONS = "-Xmx1536m" },
}
