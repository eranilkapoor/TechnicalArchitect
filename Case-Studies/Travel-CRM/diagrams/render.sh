#!/usr/bin/env bash
# Renders every diagrams/src/*.mmd to diagrams/svg and diagrams/png.
# Needs Node.js. Uses mermaid-cli via npx. To reuse an installed Chrome instead of
# downloading one, set PUPPETEER_CONFIG to a JSON file such as:
#   {"executablePath": "C:/Program Files/Google/Chrome/Application/chrome.exe"}
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p svg png
PCFG=()
[[ -n "${PUPPETEER_CONFIG:-}" ]] && PCFG=(-p "$PUPPETEER_CONFIG")
MMDC=(${MMDC_BIN:-npx -y @mermaid-js/mermaid-cli@12})
for f in src/*.mmd; do
  n=$(basename "$f" .mmd)
  "${MMDC[@]}" -q -i "$f" -o "svg/$n.svg" -c mermaid-config.json -b white "${PCFG[@]}"
  "${MMDC[@]}" -q -i "$f" -o "png/$n.png" -c mermaid-config.json -b white -s 2 --size 3000 "${PCFG[@]}"
  echo "rendered $n"
done
