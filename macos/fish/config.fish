# Machine-specific settings and secrets go in
# ~/.config/fish/conf.d/, which fish loads by itself and this repo doesn't track.

# macOS moves the system directories to the front of PATH in every login shell,
# so move ours back. Other shells keep their order, e.g. an active virtualenv.
set -l move
status is-login; and set move --move

if test -x /opt/homebrew/bin/brew; and begin
        status is-login; or not set -q HOMEBREW_PREFIX
    end
    /opt/homebrew/bin/brew shellenv fish | source
end

test -d $HOME/Library/pnpm; and set -gx PNPM_HOME $HOME/Library/pnpm
test -d $HOME/.bun; and set -gx BUN_INSTALL $HOME/.bun

set -q SDKMAN_DIR; or set -gx SDKMAN_DIR $HOME/.sdkman
set -l sdk_bins $SDKMAN_DIR/candidates/*/current/bin
if test -d $SDKMAN_DIR/candidates/java/current; and not set -q JAVA_HOME
    set -gx JAVA_HOME $SDKMAN_DIR/candidates/java/current
end

# fish_add_path skips missing directories. The appended ones only add commands,
# so they never replace one found earlier.
fish_add_path --global --path $move \
    $HOME/Library/pnpm/bin $sdk_bins $HOME/.local/bin $HOME/bin \
    /Library/Frameworks/Python.framework/Versions/3.13/bin
fish_add_path --global --path --append $move \
    $HOME/.cargo/bin $HOME/.opencode/bin $HOME/.bun/bin $HOME/go/bin

status is-interactive; or return

set -g fish_greeting

# Theme settings for tools that take a config path from the environment; the
# Zsh version is macos/zsh/theme.zsh.
set -l config_dir $HOME/.config
set -q XDG_CONFIG_HOME; and set config_dir $XDG_CONFIG_HOME
set -q STARSHIP_CONFIG; or set -gx STARSHIP_CONFIG $config_dir/starship.toml
if test -r $config_dir/fzf/opts
    set -gx FZF_DEFAULT_OPTS_FILE $config_dir/fzf/opts
end
if test -r $config_dir/lazygit/config.yml
    set -gx LG_CONFIG_FILE $config_dir/lazygit/config.yml
end

if command -q starship
    starship init fish | source
end

# Accept the gray suggestion with Ctrl+Space (Right arrow / End also work)
bind ctrl-space accept-autosuggestion

# eza replaces ls: directories first, icons, git status in long listings
if command -q eza
    alias l='eza --group-directories-first --icons=auto'
    alias ll='l -l --git --time-style=relative'
    alias ls=ll
    alias la='ll -a'
    alias lt='l --tree --level=2'
end

# Leave room for the hardware details in narrow panes.
if command -q fastfetch
    function fastfetch
        if isatty stdout; and test "$COLUMNS" -gt 0 -a "$COLUMNS" -lt 80
            command fastfetch --logo none $argv
        else
            command fastfetch $argv
        end
    end
end

# zoxide replaces cd, as in Zsh; z and zi work too, as on Linux
if command -q zoxide
    zoxide init fish --cmd cd | source
    alias z=cd
    alias zi=cdi
end

# SDKMAN only supports Bash and Zsh, so run it in Bash. `sdk default` applies
# everywhere; `sdk use` can't change the current fish session.
if test -s $SDKMAN_DIR/bin/sdkman-init.sh
    function sdk
        bash -c 'source "$SDKMAN_DIR/bin/sdkman-init.sh" && sdk "$@"' sdk $argv
    end
end

if command -q fnm
    fnm env --use-on-cd --shell fish | source
end
