#!/usr/bin/env bash
set -o pipefail

REPO_DIR=/workspace/gear-city-qwen3.8-27b
MODEL="unsloth/Qwen3.8-27B-GGUF:UD-IQ3_XXS"
MAX_RETRIES="${1:-4}"

cd "$REPO_DIR" || exit 1 

TASK=$(cat <<'EOF'
Imagine 20 other features that would make Gear City even more exciting. Put them in SPEC.md as a "New Features" section. Then build each feature one by one, and mark each completed feature in SPEC.md. Use the gh-pr skill to create a feature branch, commit, push, create a PR, review, merge, and check that the new release is there.
EOF
)

CONTINUE_PROMPT="Continue where you stopped. Keep reasoning to a few sentences per decision, then make the next concrete tool call. Do not re-read files you already read. Follow the design decisions."
FORCE_PROMPT="Stop reasoning now. Write the code for the next unimplemented item."

prompt="$TASK"; cont=(); n=0
while true; do
  out=$(mktemp)
  pi "${cont[@]}" --model "$MODEL" --mode json -p "$prompt" | tee "$out"

  if grep -qiE 'truncated before completion|"stopReason":"length"' "$out"; then
    rm -f "$out"
    n=$((n+1))
    if (( n > MAX_RETRIES )); then
      echo ">>> truncated $n times in a row, stopping" >&2
      exit 2
    fi
    cont=(-c)
    if (( n == 1 )); then prompt="$CONTINUE_PROMPT"; else prompt="$FORCE_PROMPT"; fi
    echo ">>> truncated, retry $n/$MAX_RETRIES" >&2
    continue
  fi
  rm -f "$out"; break
done
