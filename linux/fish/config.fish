if test -r /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
end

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

if command -q fnm
    fnm env --use-on-cd --shell fish | source
end

if command -q starship; and not functions -q _pure_prompt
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

if command -q eza; and not test -r /usr/share/cachyos-fish-config/cachyos-config.fish
    alias ls='eza --group-directories-first --icons=auto'
    alias ll='ls -l --git --time-style=relative'
    alias la='ll -a'
    alias lt='ls --tree --level=2'
end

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

function y --description 'Browse with Yazi and follow the final directory'
    set -l tmp (mktemp); or return 1
    command yazi --cwd-file="$tmp" $argv
    set -l result $status
    set -l dir (string collect < "$tmp")
    command rm -f -- "$tmp"
    if test $result -eq 0; and test -d "$dir"; and test "$dir" != "$PWD"
        cd -- "$dir"
    end
    return $result
end
