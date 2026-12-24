<p><a href="https://ornadoc.com"><img src="https://ornadoc.com/logo.svg" alt="Ornadoc" height="40"></a></p>

# sitemap

An [Ornadoc](https://ornadoc.com) plugin that writes `sitemap.xml` for search engines every time you build a website, and adds a `::: sitemap` block that lists your pages as links.

```sh
orna plugin add https://github.com/ornadoc/plugin-sitemap
orna build site/ -o dist/    # also writes dist/sitemap.xml
```

## Installation

You need the `orna` CLI, see [installing Ornadoc](https://github.com/ornadoc/ornadoc#install), plus `bash`, `find`, `awk`, `sed` and `sort`. On Windows, run `orna` from Git Bash or WSL. Then:

```sh
orna plugin add https://github.com/ornadoc/plugin-sitemap   # or a local folder: orna plugin add ./plugin-sitemap
orna plugin list                                    # sitemap should be listed
```

`orna plugin add` copies the plugin into your plugins folder:

| System | Folder |
|--------|--------|
| Linux | `~/.config/orna/plugins/sitemap` |
| macOS | `~/Library/Application Support/orna/plugins/sitemap` |
| Windows | `%AppData%\orna\plugins\sitemap` |

Set `ORNA_PLUGINS=/path/to/folder` to use another folder, for example one in your project so CI uses the same plugins. Update with `orna plugin update sitemap`, remove with `orna plugin remove sitemap`.

## sitemap.xml

After `orna build <folder>`, the plugin lists every built `.html` page in `sitemap.xml`, in the output folder:

- A page's address is its `seo: url:` (its canonical link).
- Pages without one get the site's address plus their path, so `docs/index.html` becomes `https://example.com/docs/`. Set the site's address once in the site's `.ornarc`, or with `SITEMAP_URL=https://example.com`:

  ```yaml
  website:
    url: https://example.com
  ```

- Pages with `seo: robots: noindex` and the `404.html` page are left out, and so are pages with no address at all. The build output says how many.
- If no page has an address, no `sitemap.xml` is written.

Then add the sitemap to your `robots.txt`:

```text
Sitemap: https://example.com/sitemap.xml
```

## ::: sitemap

Lists the pages of the site as links, for a site map page or a docs index:

```markdown
::: sitemap
::: sitemap folder:docs
::: sitemap strip:" - Acme"
```

| Option | Meaning |
|--------|---------|
| `folder` | Only the pages in this folder of the site, such as `docs` |
| `strip` | Text to remove from the end of every title, such as a ` - Site name` suffix |

A link's text is the page's front matter `title`, else its first `#` heading, else its file name. Partials (`_nav.orna`), hidden files and hidden folders are left out, and each folder's `index` page comes first. In a website build the links point to the `.html` pages.

## Documentation

- [sitemap plugin page](https://ornadoc.com/plugins/sitemap/)
- [All Ornadoc plugins](https://ornadoc.com/plugins/) and [how to write your own](https://ornadoc.com/plugins/#write-your-own)

## Development

The self-test installs the plugin in a temporary folder, builds a small site and checks the links and the XML. It uses `orna` from your `PATH`, or the one in `ORNA`:

```sh
ORNA=/path/to/orna ./test.sh
```

## Security

Please report vulnerabilities privately through [GitHub's private vulnerability reporting](https://github.com/ornadoc/ornadoc/security/advisories/new), not in a public issue.

## License

MIT - see [LICENSE](LICENSE).
