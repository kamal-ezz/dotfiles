# CachyOS's defaults, where installed. Everything below overrides them.
if test -r /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
end

# User-installed tools and fnm. fish_add_path skips missing directories.
set -q XDG_DATA_HOME; and set -l data_dir $XDG_DATA_HOME; or set -l data_dir $HOME/.local/share
fish_add_path --global --path $HOME/.local/bin $data_dir/fnm $HOME/.opencode/bin
fish_add_path --global --path --append $HOME/go/bin $HOME/.lmstudio/bin

set -l bun_dir $HOME/.bun
set -q BUN_INSTALL; and set bun_dir $BUN_INSTALL
if test -d $bun_dir/bin
    set -gx BUN_INSTALL $bun_dir
    fish_add_path --global --path $BUN_INSTALL/bin
end

status is-interactive; or return

# Initialize fnm and switch Node versions when entering a project.
if command -q fnm
    fnm env --use-on-cd --shell fish | source
end

if command -q starship
    # Embedded terminals can draw Powerline caps shorter than the cell background.
    # Keep the rounded prompt in Ghostty, Kitty and tmux.
    function __starship_embedded_config
        set -q XDG_CONFIG_HOME; and set -l config $XDG_CONFIG_HOME/starship.toml; or set -l config $HOME/.config/starship.toml
        set -q XDG_CACHE_HOME; and set -l cache $XDG_CACHE_HOME/starship-embedded.toml; or set -l cache $HOME/.cache/starship-embedded.toml
        test "$STARSHIP_CONFIG" = $cache; and set -e STARSHIP_CONFIG
        test -z "$STARSHIP_CONFIG" -a -r $config; or return
        switch "$TERM"
            case xterm-ghostty xterm-kitty 'tmux*' 'screen*'
                return
        end
        if not test -f $cache; or test $config -nt $cache
            mkdir -p (path dirname $cache); or return
            sed -E \
                -e 's/\[\]\((accent|pink)\)\[/[ /g' \
                -e 's/\]\(\$style\)\[\]\((accent|pink)\)/ ]($style)/g' $config >$cache.$fish_pid
            and mv -f $cache.$fish_pid $cache
            or return
        end
        set -gx STARSHIP_CONFIG $cache
    end
    __starship_embedded_config
    functions -e __starship_embedded_config
    starship init fish | source
end

# eza in place of ls: folders first, with icons (the terminals use a Nerd
# Font) when the output is a terminal.
if command -q eza
    alias ls='eza --group-directories-first --icons=auto'
    alias ll='ls -l --git --time-style=relative' # long, with each file's git status
    alias la='ll -a' # long, hidden files too
    alias lt='ls --tree --level=2' # tree, two levels deep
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

if command -q zoxide
    zoxide init fish | source
end
