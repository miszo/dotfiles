function open_in_nvim { 
    local filename="$1"
    local line="${2:-1}"
    
    if [[ "$filename" != /* ]]; then
        filename="$(pwd)/$filename"
    fi
    
    if [[ -n "$NVIM" ]]; then
        # Store current terminal buffer number before switching
        current_buf=$(nvim --server "$NVIM" --remote-expr "bufnr('%')")
        
        # Open the file
        if [[ "$line" -gt 1 ]] 2>/dev/null; then
            nvim --server "$NVIM" --remote-send "<C-\\><C-n>:e $filename | $line<CR>"
        else
            nvim --server "$NVIM" --remote-send "<C-\\><C-n>:e $filename<CR>"
        fi
        
        # Close the floating lazygit: a multiplexer popup (NVIM_FLOAT, set by
        # Miszo.util.mux.float in Neovim) or the Snacks terminal inside Neovim.
        sleep 0.1
        case "$NVIM_FLOAT" in
            tmux)
                tmux display-popup -C
                ;;
            rex)
                local rex="${REX_BIN_DIR:+$REX_BIN_DIR/}rex"
                local target="${NVIM_REX_BLOCK:-$REX_FLOAT_ORIGIN}"
                "$rex" focus -s "$target" "$target" >/dev/null 2>&1
                "$rex" block close -s "$REX_BLOCK" "$REX_BLOCK" >/dev/null 2>&1
                ;;
            *)
                nvim --server "$NVIM" --remote-send ":lua Snacks.terminal.get({ 'lazygit' }):hide()<CR>"
                ;;
        esac
        
    elif [[ -n "$NVIM_LISTEN_ADDRESS" ]]; then
        current_buf=$(nvim --server "$NVIM_LISTEN_ADDRESS" --remote-expr "bufnr('%')")
        
        if [[ "$line" -gt 1 ]] 2>/dev/null; then
            nvim --server "$NVIM_LISTEN_ADDRESS" --remote-send "<C-\\><C-n>:e $filename | $line<CR>"
        else
            nvim --server "$NVIM_LISTEN_ADDRESS" --remote-send "<C-\\><C-n>:e $filename<CR>"
        fi
        
        sleep 0.1
        nvim --server "$NVIM_LISTEN_ADDRESS" --remote-send ":bd! $current_buf<CR>"
        
    else
        # In a Rex float with no Neovim in the session: open the file in the pane the
        # float came from when it sits idle at a shell prompt.
        if [[ -n "$REX_FLOAT_ORIGIN" ]] && _open_in_rex_origin "$filename" "$line"; then
            return 0
        fi
        if [[ "$line" -gt 1 ]] 2>/dev/null; then
            nvim "+$line" "$filename"
        else
            nvim "$filename"
        fi
    fi
}

# Types "nvim [+line] <file>" into the Rex pane in REX_FLOAT_ORIGIN, focuses it and
# closes the float this runs in. Fails (returns 1) when that pane runs anything but
# an idle shell, so the caller can fall back.
function _open_in_rex_origin {
    local filename="$1" line="$2" origin="$REX_FLOAT_ORIGIN"
    local rex="${REX_BIN_DIR:+$REX_BIN_DIR/}rex" fg cmd
    fg=$("$rex" block call -s "$origin" -b "$origin" process 2>/dev/null | jq -r '.foreground.name // empty') || return 1
    case "${fg#-}" in
        zsh|bash|fish|sh) ;;
        *) return 1 ;;
    esac
    cmd="nvim"
    [[ "$line" -gt 1 ]] 2>/dev/null && cmd+=" +$line"
    cmd+=" ${(q)filename}"
    "$rex" send -s "$origin" -b "$origin" "$cmd" || return 1
    "$rex" send-key -s "$origin" -b "$origin" enter || return 1
    "$rex" focus -s "$origin" "$origin" >/dev/null 2>&1
    "$rex" block close -s "$REX_BLOCK" "$REX_BLOCK" >/dev/null 2>&1
    return 0
}

