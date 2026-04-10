#!/usr/bin/env bash
set -euo pipefail

addon_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
manifest_path="$addon_dir/Modules.xml"
modules_dir="$addon_dir/Modules"

{
    printf '%s\n' '<Ui xmlns="http://www.blizzard.com/wow/ui/">'

    if [[ -d "$modules_dir" ]]; then
        while IFS= read -r module_file; do
            printf '    <Script file="Modules/%s"/>\n' "$module_file"
        done < <(find "$modules_dir" -maxdepth 1 -type f -name '*.lua' -printf '%f\n' | sort)
    fi

    printf '%s\n' '</Ui>'
} > "$manifest_path"
