#!/usr/bin/env bash
# Self-test: builds a small site with the sitemap plugin and checks the links.
#   ORNA=/path/to/orna (default: orna on PATH)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
orna="${ORNA:-orna}"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export ORNA_PLUGINS="$tmp/plugins"
"$orna" plugin add "$here" >/dev/null

site="$tmp/site"
mkdir -p "$site/docs/deep" "$site/.hidden"
printf -- '---\ntitle: Home - Acme\n---\n::: sitemap strip:" - Acme"\n' >"$site/index.orna"
printf -- '---\ntitle: "Guide [1] - Acme" # a comment\n---\nx\n' >"$site/docs/guide.orna"
printf '# Docs home\n' >"$site/docs/index.orna"
printf 'no title\n' >"$site/docs/deep/raw.md"
printf -- '---\ntitle: Docs only # a comment\n---\n::: sitemap folder:docs\n' >"$site/only.orna"
printf 'partial\n' >"$site/docs/_nav.orna"
printf 'secret\n' >"$site/.hidden/x.orna"
printf 'website:\n  name: Acme\n  url: https://acme.test/ # the site\n' >"$site/.ornarc"
printf -- '---\ntitle: Own URL\nseo:\n  url: https://other.test/a?x=1&y=2\n---\nx\n' >"$site/docs/own.orna"
printf -- '---\ntitle: Hidden from search\nseo:\n  robots: noindex\n---\nx\n' >"$site/draft.orna"
printf -- '---\ntitle: Lost\npermalink: /404.html\n---\nx\n' >"$site/404.orna"
"$orna" build "$site" -o "$tmp/dist" 2>"$tmp/log" || { cat "$tmp/log" >&2; exit 1; }

fail=0
expect() { grep -qF -- "$2" "$tmp/dist/$1" || { echo "FAIL $1: missing $2" >&2; fail=1; }; }
reject() { ! grep -qF -- "$2" "$tmp/dist/$1" || { echo "FAIL $1: has $2" >&2; fail=1; }; }
expect index.html '<a href="./index.html">Home</a>'
expect index.html '<strong>docs</strong>'
expect index.html '<a href="./docs/index.html">Docs home</a>'
expect index.html '<a href="./docs/guide.html">Guide [1]</a>'
expect index.html '<a href="./docs/deep/raw.html">raw</a>'
reject index.html '_nav'
reject index.html 'hidden'
reject index.html 'Lost'
expect only.html '<a href="./docs/guide.html">'
reject only.html 'only.html'

# The page order: a folder's index first.
order=$(grep -o 'href="\./docs/[a-z]*\.html"' "$tmp/dist/index.html" | tr '\n' ' ')
[[ "$order" == 'href="./docs/index.html" href="./docs/guide.html" href="./docs/own.html" ' ]] || { echo "FAIL order: $order" >&2; fail=1; }

# sitemap.xml: canonical URLs win, index pages are folders, noindex pages are left out.
expect sitemap.xml '<loc>https://acme.test/</loc>'
expect sitemap.xml '<loc>https://acme.test/docs/</loc>'
expect sitemap.xml '<loc>https://acme.test/docs/guide.html</loc>'
expect sitemap.xml '<loc>https://other.test/a?x=1&amp;y=2</loc>'
reject sitemap.xml 'draft'
reject sitemap.xml '404'
reject sitemap.xml 'docs/own.html'
xmllint --noout "$tmp/dist/sitemap.xml" 2>/dev/null || ! command -v xmllint >/dev/null || { echo "FAIL sitemap.xml is not valid XML" >&2; fail=1; }
grep -qF 'wrote sitemap.xml with 6 pages' "$tmp/log" || { echo "FAIL log: $(cat "$tmp/log")" >&2; fail=1; }

# Without a site URL, pages without seo: url: are left out and say so.
rm "$site/.ornarc"
"$orna" build "$site" -o "$tmp/dist2" 2>"$tmp/log"
grep -qF '<loc>https://other.test/a?x=1&amp;y=2</loc>' "$tmp/dist2/sitemap.xml" || { echo "FAIL no-url sitemap" >&2; fail=1; }
grep -qF '5 pages have no seo: url:' "$tmp/log" || { echo "FAIL no-url log: $(cat "$tmp/log")" >&2; fail=1; }

((fail == 0)) && echo "ok sitemap"
exit "$fail"
