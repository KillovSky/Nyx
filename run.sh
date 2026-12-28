#!/usr/bin/env bash
set -o pipefail

NYX_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

for module in "$NYX_ROOT"/lib/*.sh "$NYX_ROOT"/commands/*.sh; do
    source "$module"
done

main "$@"
