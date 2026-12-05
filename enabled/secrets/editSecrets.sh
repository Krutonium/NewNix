#!/usr/bin/env bash
export SOPS_AGE_KEY_FILE="$HOME/.ssh/sopsKey.txt"

if [ ! -f "$SOPS_AGE_KEY_FILE" ]; then
  echo "Missing $SOPS_AGE_KEY_FILE (create it with: age-keygen -pq -o $SOPS_AGE_KEY_FILE)" >&2
  exit 1
fi

sops "$@"
