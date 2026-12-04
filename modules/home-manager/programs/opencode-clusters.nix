{
  config,
  lib,
  pkgs,
  ...
}:
with lib; let
  cfg = config.modules.programs.opencodeClusters;

  # Not writeShellApplication: the script has to find `opencode`, which comes
  # from numtide/llm-agents in the system profile rather than a package this
  # module can reference. writeShellScriptBin keeps the caller's PATH.
  clusters = pkgs.writeShellScriptBin "opencode-clusters" ''
    set -euo pipefail

    db="''${OPENCODE_DB:-$HOME/.local/share/opencode/opencode.db}"
    limit=${toString cfg.limit}
    all=0
    print=0
    dirs=()

    usage() {
      cat <<'EOF'
    opencode-clusters — reopen OpenCode sessions as kitty tabs, one per project

      -n, --recent N   sessions to consider (default ${toString cfg.limit})
      -a, --all        one tab per session, not one per directory
      -d, --dir PATH   only this directory (repeatable)
      -p, --print      write the kitty session file to stdout, do not launch
      -h, --help       this text
    EOF
    }

    while [ $# -gt 0 ]; do
      case "$1" in
        -n|--recent) limit="$2"; shift 2 ;;
        -a|--all) all=1; shift ;;
        -d|--dir) dirs+=("$2"); shift 2 ;;
        -p|--print) print=1; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown argument: $1" >&2; usage >&2; exit 2 ;;
      esac
    done

    if [ ! -r "$db" ]; then
      echo "no session database at $db" >&2
      exit 1
    fi

    # kitty's session parser quotes with double quotes, so drop the characters
    # that would need escaping rather than emit an unbalanced line.
    q() { printf '%s' "$1" | tr -d '"\\'; }

    declare -A seen=()
    conf="$(mktemp)"
    trap 'rm -f "$conf"' EXIT
    count=0

    while IFS=$'\t' read -r dir id title; do
      [ -n "$dir" ] || continue
      if [ "$all" -eq 0 ]; then
        [ -n "''${seen[$dir]:-}" ] && continue
        seen[$dir]=1
      fi
      if [ "''${#dirs[@]}" -gt 0 ]; then
        match=0
        for d in "''${dirs[@]}"; do [ "$dir" = "$d" ] && match=1; done
        [ "$match" -eq 1 ] || continue
      fi
      if [ ! -d "$dir" ]; then
        echo "skip, directory not mounted: $dir" >&2
        continue
      fi
      [ -n "$title" ] || title="$id"
      if [ "$count" -eq 0 ]; then
        kind=os-window
      else
        kind=tab
      fi
      printf 'launch --type=%s --cwd="%s" --title="%s" opencode --session %s\n' \
        "$kind" "$(q "$dir")" "$(q "$title")" "$id" >> "$conf"
      count=$((count + 1))
      [ "$count" -ge "$limit" ] && break
    done < <(sqlite3 -separator $'\t' "$db" "
      SELECT directory, id, title
      FROM session_v2
      WHERE parent_id IS NULL AND directory IS NOT NULL
      ORDER BY time_updated DESC;")

    if [ "$count" -eq 0 ]; then
      echo "no sessions matched" >&2
      exit 1
    fi

    if [ "$print" -eq 1 ]; then
      cat "$conf"
      exit 0
    fi

    exec kitty --session "$conf"
  '';
in {
  options.modules.programs.opencodeClusters = {
    enable = mkEnableOption "reopen OpenCode sessions as kitty tabs, one per project";

    limit = mkOption {
      type = types.int;
      default = 8;
      description = "How many sessions to consider when building the tab set.";
    };

    keybind = mkOption {
      type = types.str;
      default = "alt+o";
      description = "Kitty keybinding that opens the session tabs in a new OS window.";
    };
  };

  config = mkIf cfg.enable {
    home.packages = [clusters];

    # The keybind lives in kitty's option tree; attrsets merge, so setting it
    # here keeps the launcher and its trigger in one module.
    programs.kitty.keybindings = mkIf config.modules.programs.kitty.enable {
      "${cfg.keybind}" = "launch --type=background opencode-clusters";
    };
  };
}
