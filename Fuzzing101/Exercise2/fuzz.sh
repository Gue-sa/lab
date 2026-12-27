#!/usr/bin/env bash
set -euo pipefail

# Config
ROOT_DIR="$PWD"
TARGET="libexif"
BIN="exif"

SESSION="fuzz_$TARGET"
FUZZ_DIR="$ROOT_DIR/fuzzing_$TARGET"
OUT_DIR="$FUZZ_DIR/out"
RAW_DIR="$FUZZ_DIR/raw_corpus"
MIN_DIR="$FUZZ_DIR/min_corpus"
EXEC="$FUZZ_DIR/install/bin/$BIN"

CPUS=(0 1 2 3 4 5 6 7)
CMDS=()
add() {
  local i="${#CMDS[@]}" env_vars="${3:-}"
  CMDS+=("exec ${env_vars:+env $env_vars }afl-fuzz -i '$1' -s $((123 + i)) -o '$OUT_DIR' $2 -b ${CPUS[i]} -- '$EXEC' @@")
}

add "$MIN_DIR" "-M main      -p fast    -D"        "AFL_FINAL_SYNC=1" # Coordinator + deterministic
add "$MIN_DIR" "-S s_explore -p explore -L 0"                         # Breadth + MOpt
add "$MIN_DIR" "-S s_binary  -p exploit -a binary"                    # Depth (binary/text)
add "$MIN_DIR" "-S s_rare    -p rare    -Z"                           # Rare edges, sequential
add "$RAW_DIR" "-S s_raw_coe -p coe"                                  # Raw corpus, cut-off exp
add "$RAW_DIR" "-S s_raw     -p mmopt   -L 0"                         # Raw corpus, recent + MOpt
add "$MIN_DIR" "-S s_notrim  -p lin"               "AFL_DISABLE_TRIM=1"
add "$MIN_DIR" "-S s_havoc   -p quad"              "AFL_EXPAND_HAVOC_NOW=1"

case "${1:-}" in
  start)
    [ -d "$MIN_DIR" ] || afl-cmin -i "$RAW_DIR" -o "$MIN_DIR" -- "$EXEC" @@

    if tmux has-session -t "$SESSION" 2>/dev/null; then
      echo "La session '$SESSION' existe déjà (tmux attach -t $SESSION)." >&2
      exit 1
    fi

    if [ "$(cat /proc/sys/kernel/core_pattern)" != "core" ]; then
      echo core | sudo tee /proc/sys/kernel/core_pattern >/dev/null
    fi

    tmux new-session -d -s "$SESSION" -n fuzz -c "$ROOT_DIR" -x 220 -y 60 "${CMDS[0]}" \; \
      set-window-option -t "$SESSION:fuzz" remain-on-exit on
    for cmd in "${CMDS[@]:1}"; do
      tmux split-window -d -t "$SESSION:fuzz" -c "$ROOT_DIR" "$cmd"
      tmux select-layout -t "$SESSION:fuzz" tiled >/dev/null
    done

    TERM_PANE="$(tmux split-window -t "$SESSION:fuzz" -c "$ROOT_DIR" -P -F '#{pane_id}')"
    tmux set-option -p -t "$TERM_PANE" remain-on-exit off
    tmux select-layout -t "$SESSION:fuzz" tiled >/dev/null

    tmux new-window -t "$SESSION" -n stats -c "$ROOT_DIR" "watch -n 5 afl-whatsup -s '$OUT_DIR'"
    tmux select-window -t "$SESSION:fuzz"

    if [[ -n "${TMUX:-}" ]]; then
      tmux switch-client -t "$SESSION"
    else
      tmux attach-session -t "$SESSION"
    fi
    ;;
  stop)
    for role in -S -M; do
      pat="afl-fuzz.*-o $OUT_DIR( | .* )$role "
      pkill -INT -f "$pat" || true
      for _ in {1..30}; do pgrep -f "$pat" >/dev/null || break; sleep 1; done
    done
    if pgrep -f "afl-fuzz.*-o $OUT_DIR( |$)" >/dev/null; then
      echo "Erreur : some instances are still active." >&2
      exit 1
    fi
    tmux kill-session -t "$SESSION" 2>/dev/null || true
    [ -d "$OUT_DIR" ] && afl-health "$OUT_DIR" || true
    ;;
  *)
    echo "Usage: $0 {start|stop}" >&2
    exit 1
    ;;
esac
