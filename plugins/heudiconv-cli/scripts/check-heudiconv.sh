#!/usr/bin/env bash
#
# check-heudiconv.sh — offline presence and version check for heudiconv and dcm2niix.
#
# Usage: check-heudiconv.sh [--quiet]
#
# Prints `result: available` with the resolved versions of both `heudiconv` and `dcm2niix`, or
# `result: unavailable` naming whichever tool is missing and how to enable it.
# Exit codes: 0 = both available, 1 = one or both unavailable, 2 = usage error.
#
# Checks presence and versions only. Never converts, never reads a dataset, never touches the network.

set -uo pipefail

quiet=0
case "${1:-}" in
  --quiet) quiet=1 ;;
  "")      ;;
  *)       echo "usage: $(basename -- "$0") [--quiet]" >&2; exit 2 ;;
esac
[ "$#" -le 1 ] || { echo "usage: $(basename -- "$0") [--quiet]" >&2; exit 2; }

missing=()
hc_ver=""
dcm_ver=""

if command -v heudiconv >/dev/null 2>&1; then
  hc_ver=$(heudiconv --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+[0-9A-Za-z.+-]*' | tail -n1 || true)
else
  missing+=("heudiconv")
fi

if command -v dcm2niix >/dev/null 2>&1; then
  dcm_ver=$({ dcm2niix -v 2>&1 || true; } | grep -oE 'v?[0-9]+\.[0-9]+\.[0-9A-Za-z.-]*' | tail -n1 || true)
  dcm_ver=${dcm_ver#v}
else
  missing+=("dcm2niix")
fi

echo "tool: heudiconv"
if [ "${#missing[@]}" -eq 0 ]; then
  echo "result: available"
  if [ "$quiet" -eq 0 ]; then
    echo "heudiconv: ${hc_ver:-unknown} ($(command -v heudiconv))"
    echo "dcm2niix: ${dcm_ver:-unknown} ($(command -v dcm2niix))"
  fi
  exit 0
fi

echo "result: unavailable"
echo "missing: ${missing[*]}"
echo "enable: install heudiconv (pip install heudiconv / uv tool install heudiconv) and dcm2niix (apt/brew/conda install dcm2niix); neither ships with the harness"
exit 1
