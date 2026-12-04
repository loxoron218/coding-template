set -u

export PATH="$HOME/.cargo/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:$PATH"

ROOT="${ZED_WORKTREE_ROOT:-$PWD}"
if [ ! -d "$ROOT" ]; then
  echo "error: root not a directory: $ROOT" >&2
  exit 1
fi

# Collect dirs containing Cargo.toml, excluding target/ dirs.
# maxdepth 3 covers Projekte/<proj> and Projekte/<group>/<proj> (e.g. z-need-some-love/lastfm-singles-parser-rs).
mapfile -t MANIFESTS < <(find "$ROOT" -maxdepth 3 -name "Cargo.toml" -not -path "*/target/*" 2>/dev/null | sort)

if [ "${#MANIFESTS[@]}" -eq 0 ]; then
  echo "No Cargo.toml found under $ROOT (maxdepth 3)." >&2
  exit 1
fi

FAILED=()

for manifest in "${MANIFESTS[@]}"; do
  dir="$(dirname "$manifest")"
  echo ">>> $dir"
  (
    cd "$dir" || exit 1
    cargo upgrade && cargo update && cargo collate && cargo clippy --all-targets --all-features && cargo fmt --all
  )
  status=$?
  if [ $status -ne 0 ]; then
    FAILED+=("$dir")
  fi
done

echo "Done"

if [ "${#FAILED[@]}" -gt 0 ]; then
  exit 1
fi
