#!/bin/sh
# Run after a deploy, once the site is confirmed up. Frees space only when it is needed: what it
# removes is also what lets the next build skip the gems and npm packages that did not change.
#
# Elasticsearch makes its indices read-only at 95% of this disk, so clean up well before that.
# Never add -a or --volumes: other services share this machine.
set -eu

LIMIT=${1:-75}

used=$(colima ssh -- df --output=pcent /mnt/lima-colima | tr -dc '0-9')
[ -n "$used" ] || { echo "Could not read the Colima disk usage." >&2; exit 1; }

# The build cache is capped every time; the most recently used layers are the ones kept.
docker buildx prune -f --max-used-space 15gb | tail -1

if [ "$used" -lt "$LIMIT" ]; then
  echo "Colima disk at ${used}%, below ${LIMIT}%: images kept."
  exit 0
fi

echo "Colima disk at ${used}%: removing untagged images."
docker image prune -f | tail -1
echo "Now at $(colima ssh -- df --output=pcent /mnt/lima-colima | tr -dc '0-9')%."
