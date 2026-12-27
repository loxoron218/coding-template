# Initialize Rust (skip when already initialized)
[ -f Cargo.toml ] || cargo init

# Use shared global cargo target dir for all projects (idempotent, no TOML parsing)
mkdir -p "$HOME/.cargo" "$HOME/.cache/cargo-target"
CARGO_CONFIG="$HOME/.cargo/config.toml"
if [ ! -f "$CARGO_CONFIG" ]; then
  printf '[build]\ntarget-dir = "%s/.cache/cargo-target"\n' "$HOME" > "$CARGO_CONFIG"
elif ! grep -q 'target-dir' "$CARGO_CONFIG" 2>/dev/null; then
  if grep -q '^\[build\]' "$CARGO_CONFIG"; then
    echo "Note: add target-dir to $CARGO_CONFIG manually (existing [build] section kept untouched)"
  else
    printf '\n[build]\ntarget-dir = "%s/.cache/cargo-target"\n' "$HOME" >> "$CARGO_CONFIG"
  fi
fi

# Install project hygiene checker and nextest test runner
cargo install --force cargo-collate
cargo install cargo-nextest
cargo install cargo-edit
cargo install tidy --features cli

# Copy template files from coding-template and merge pi
# (AGENTS.md is project-specific: keep existing. Everything else reverts to defaults.)
TEMP_DIR=$(mktemp -d)
git clone https://github.com/loxoron218/coding-template.git "$TEMP_DIR"
[ -f AGENTS.md ] || cp "$TEMP_DIR/AGENTS.md" .
cp "$TEMP_DIR"/clippy.toml "$TEMP_DIR"/LICENSE "$TEMP_DIR"/rustfmt.toml "$TEMP_DIR"/lints.toml "$TEMP_DIR"/tidy.json .
mkdir -p .config .cargo
cp "$TEMP_DIR/.config/nextest.toml" .config/nextest.toml
cp "$TEMP_DIR/.cargo/config.toml" .cargo/config.toml

# Sync lints from lints.toml to Cargo.toml (idempotent, template is authoritative)
awk '
  /^\[lints[\.\]]/ { skip=1; next }
  /^\[/ { skip=0 }
  !skip
' Cargo.toml > Cargo.toml.tmp && mv Cargo.toml.tmp Cargo.toml
sed -i -e :a -e '/^\n*$/{$d;N;ba' -e '}' Cargo.toml
[ -n "$(tail -c1 Cargo.toml)" ] && printf '\n' >> Cargo.toml
cat lints.toml >> Cargo.toml
rm -f lints.toml

# Merge pi files to home (user-wide, no project pi/ left behind).
# prompts/skills follow the template; settings.json/mcp.json are only installed
# when missing, so re-running never wipes favorites, scoped models, or extra servers.
PI_AGENT="$HOME/.pi/agent"
mkdir -p "$PI_AGENT/prompts" "$PI_AGENT/skills"
cp -r "$TEMP_DIR"/pi/prompts/. "$PI_AGENT/prompts/"
cp -r "$TEMP_DIR"/pi/skills/. "$PI_AGENT/skills/"
[ -f "$PI_AGENT/settings.json" ] || cp "$TEMP_DIR"/pi/settings.json "$PI_AGENT/settings.json"
[ -f "$PI_AGENT/mcp.json" ] || cp "$TEMP_DIR"/pi/mcp.json "$PI_AGENT/mcp.json"
rm -rf "$TEMP_DIR"
rm -rf ./pi ./.pi

# User-wide pi wrapper: lean tool selection for sessions, subcommands untouched (idempotent)
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/pi" <<'EOF'
#!/bin/sh
# Subcommands must stay argv[1]; global flags before them break parsing.
case "$1" in
  install|remove|uninstall|update|list|config|auth|mcp|-h|--help|-v|--version)
    exec /usr/bin/pi "$@"
    ;;
  *)
    clear
    exec /usr/bin/pi --exclude-tools powershell,grep,find,ls "$@"
    ;;
esac
EOF
chmod +x "$HOME/.local/bin/pi"

# Install template zed/ user-wide to $HOME/.config/zed, wire it into
# ~/.bashrc, and keep the logo out of Zed terminals (all only when missing)
# (no project-local copies: tasks.json uses absolute paths, and duplicate
# task labels spawn extra terminals)
mkdir -p "$HOME/.config/zed"
[ -f "$HOME/.config/zed/tasks.json" ] || cp "$TEMP_DIR"/zed/tasks.json "$HOME/.config/zed/tasks.json"
[ -f "$HOME/.config/zed/keymap.json" ] || cp "$TEMP_DIR"/zed/keymap.json "$HOME/.config/zed/keymap.json"
[ -f "$HOME/.config/zed/cargo-all-subfolders.sh" ] || cp "$TEMP_DIR"/zed/cargo-all-subfolders.sh "$HOME/.config/zed/cargo-all-subfolders.sh"
[ -f "$HOME/.config/zed/terminal-resolve.sh" ] || cp "$TEMP_DIR"/zed/terminal-resolve.sh "$HOME/.config/zed/terminal-resolve.sh"
chmod +x "$HOME/.config/zed/cargo-all-subfolders.sh"
if ! grep -q "coding-template zed-no-logo" "$HOME/.bashrc" 2>/dev/null && ! grep -q 'ZED_TERM:-' "$HOME/.bashrc" 2>/dev/null; then
  [ -f "$HOME/.bashrc" ] && sed -i -E 's/^([[:space:]]*)fastfetch([[:space:]]*)$/\1# fastfetch\2  # disabled by coding-template zed-no-logo (guarded call below)/' "$HOME/.bashrc"
  [ -n "$(tail -c1 "$HOME/.bashrc" 2>/dev/null)" ] && printf '\n' >> "$HOME/.bashrc"
  cat >> "$HOME/.bashrc" <<'EOF'
# coding-template zed-no-logo: skip the logo inside Zed terminals (missing
# fastfetch stays silent).
if command -v fastfetch >/dev/null 2>&1 && [[ -z "${ZED_TERM:-}" && "${TERM_PROGRAM:-}" != "zed" && -z "${ZED_TERM_RESOLVE:-}" && -z "${ZED_PI_AUTOSTART:-}" ]]; then
  fastfetch
fi
EOF
fi
if ! grep -q "terminal-resolve.sh" "$HOME/.bashrc" 2>/dev/null; then
  [ -n "$(tail -c1 "$HOME/.bashrc" 2>/dev/null)" ] && printf '\n' >> "$HOME/.bashrc"
  cat >> "$HOME/.bashrc" <<'EOF'
# coding-template zed-terminal-resolver: source Zed terminal project/pi setup (no-op outside Zed terminals)
[ -r "$HOME/.config/zed/terminal-resolve.sh" ] && . "$HOME/.config/zed/terminal-resolve.sh"
EOF
fi

# Removes the script file after completion
rm "$0"
