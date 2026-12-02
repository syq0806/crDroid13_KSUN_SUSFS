#!/usr/bin/env bash
# Shared CI helper: clone Git dependencies with bounded retries and cleanup.
# Source this file from a workflow step, then call clone_with_retry.

clone_with_retry() {
  local repository="$1"
  local destination="$2"
  local attempt delay rc=1

  if [ -z "$repository" ] || [ -z "$destination" ] || [ "$destination" = "/" ]; then
    echo "::error::Invalid clone target: repository='$repository' destination='$destination'"
    return 1
  fi

  shift 2

  for attempt in 1 2 3 4 5; do
    echo "Cloning $repository (attempt $attempt/5)..."
    rm -rf -- "$destination" || return 1

    if git clone "$@" "$repository" "$destination"; then
      return 0
    else
      rc=$?
    fi

    if [ "$attempt" -lt 5 ]; then
      delay=$((10 * (1 << (attempt - 1)) + RANDOM % 10))
      echo "::warning::Clone failed with exit code $rc; retrying in ${delay}s"
      sleep "$delay" || return 1
    fi
  done

  rm -rf -- "$destination" || return 1
  echo "::error::Clone failed after 5 attempts: $repository (exit code $rc)"
  return "$rc"
}
