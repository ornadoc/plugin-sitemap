#!/usr/bin/env bash
# Prints the site's pages as a nested Markdown list of links, for ::: sitemap.
# orna sets ORNA_ROOT (the site's top folder) and ORNA_OPT_<option>.
set -euo pipefail

root="${ORNA_ROOT:-}"
[[ -n "$root" ]] || { echo "sitemap needs the document's folder: build a file, or stdin with -base" >&2; exit 1; }
folder="${ORNA_OPT_FOLDER:-}"
folder="${folder#/}"
folder="${folder%/}"
strip="${ORNA_OPT_STRIP:-}"
case "/$folder/" in */../*) echo "folder:$folder must stay inside the site" >&2; exit 1 ;; esac
start="$root${folder:+/$folder}"
[[ -d "$start" ]] || { echo "folder:$folder is not a folder of the site" >&2; exit 1; }

# title_of prints the front matter title, else the first # heading, else nothing.
title_of() {
  awk 'NR == 1 && /^---[ \t]*$/ { fm = 1; next }
       fm && /^---[ \t]*$/ { fm = 0; next }
       fm && /^title:/ { sub(/^title:[ \t]*/, "")
         if (/^["\047]/) sub(/["\047][ \t]+#([ \t][^"\047]*)?$/, ""); else sub(/[ \t]+#([ \t].*)?$/, "") # a comment
         gsub(/^["\047]|["\047][ \t]*$/, ""); print; exit }
       !fm && /^# / { sub(/^# +/, ""); print; exit }' "$1"
}

# Pages: .orna and .md files, without partials (_x) and hidden files or folders;
# sorted by folder, with each folder's index page first.
pages=$(cd "$start" && find . \( -name '.?*' -o -name '_*' \) -prune -o -type f \( -name '*.orna' -o -name '*.md' \) -print |
  sed 's#^\./##' |
  awk '{ d = $0; sub(/[^\/]*$/, "", d); f = substr($0, length(d) + 1); print d "\t" (f ~ /^index\./ ? 0 : 1) f "\t" $0 }' |
  LC_ALL=C sort | cut -f3)

if [[ -z "$pages" ]]; then
  echo "*No pages.*"
  exit 0
fi

prev=()
while IFS= read -r rel; do
  [[ -z "$folder" && "$rel" =~ ^404\.(orna|md)$ ]] && continue # the "not found" page
  dir=$(dirname "$rel")
  parts=()
  [[ "$dir" != "." ]] && IFS=/ read -ra parts <<<"$dir"
  # A heading for each folder this page is in that the previous page was not.
  same=0
  while ((same < ${#parts[@]} && same < ${#prev[@]})) && [[ "${parts[same]}" == "${prev[same]}" ]]; do
    same=$((same + 1))
  done
  for ((i = same; i < ${#parts[@]}; i++)); do
    printf '%*s- **%s**\n' $((i * 2)) '' "${parts[i]}"
  done
  prev=("${parts[@]+"${parts[@]}"}")

  title=$(title_of "$start/$rel")
  [[ -n "$strip" ]] && title="${title%"$strip"}"
  [[ -n "$title" ]] || title=$(basename "${rel%.*}")
  title="${title//[/\\[}"
  title="${title//]/\\]}"
  link="/${folder:+$folder/}$rel"
  [[ "$link" == *" "* ]] && link="<$link>"
  printf '%*s- [%s](%s)\n' $((${#parts[@]} * 2)) '' "$title" "$link"
done <<<"$pages"
