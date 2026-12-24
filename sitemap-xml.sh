#!/usr/bin/env bash
# Writes sitemap.xml into a built website: orna runs it after `orna build <folder>`
# with ORNA_SITE (the source folder) and ORNA_OUT (the built site).
# A page's URL is its seo: url: (the canonical link), else the site URL + its path.
# The site URL is $SITEMAP_URL, else `url:` in the website: group of the site's .ornarc.
# Pages with seo: robots: noindex are left out, and so is /404.html.
set -euo pipefail

out="${ORNA_OUT:?run by orna after a website build}"
site="${ORNA_SITE:?run by orna after a website build}"

site_url() {
  local rc="${ORNA_CONFIG:-$site/.ornarc}"
  [[ -f "$rc" ]] || return 0
  awk '/^[^ \t#]/ { in_website = ($0 ~ /^website:[ \t]*(#.*)?$/) }
       in_website && /^[ \t]+url:/ { sub(/^[ \t]+url:[ \t]*/, ""); sub(/[ \t]+#([ \t].*)?$/, ""); gsub(/^["\047]|["\047][ \t]*$/, ""); print; exit }' "$rc"
}
base="${SITEMAP_URL:-$(site_url)}"
base="${base%/}"

xml_url() { # escapes & and spaces, the characters a URL in a sitemap may not have as is
  local u="${1//&amp;/&}"
  u="${u//&/&amp;}"
  printf '%s' "${u// /%20}"
}

count=0 missing=0
tmp="$out/.sitemap.xml.tmp"
{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  echo '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'
  while IFS= read -r rel; do
    [[ "$rel" == 404.html ]] && continue # the "not found" page
    page="$out/$rel"
    grep -qiE '<meta name="robots" content="[^"]*noindex' "$page" && continue
    url=$(sed -n 's/.*<link rel="canonical" href="\([^"]*\)".*/\1/p' "$page" | head -1)
    if [[ -z "$url" && -n "$base" ]]; then
      path="${rel%index.html}" # docs/index.html is docs/
      url="$base/$path"
    fi
    if [[ -z "$url" ]]; then
      missing=$((missing + 1))
      continue
    fi
    echo "  <url><loc>$(xml_url "$url")</loc></url>"
    count=$((count + 1))
  done < <(cd "$out" && find . -name '.?*' -prune -o -type f -name '*.html' -print | sed 's#^\./##' | LC_ALL=C sort)
  echo '</urlset>'
} >"$tmp"

if ((count == 0)); then
  rm -f "$tmp"
  echo "sitemap: no page has a URL, no sitemap.xml written. Set url: in the website: group of .ornarc" >&2
  exit 0
fi
mv "$tmp" "$out/sitemap.xml"
echo "sitemap: wrote sitemap.xml with $count pages" >&2
if ((missing > 0)); then
  echo "sitemap: $missing pages have no seo: url: and the site has no website: url:, left out" >&2
fi
