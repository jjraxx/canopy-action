# Canopy Site Health Gate

A GitHub Action wrapper around [Canopy](https://canopystack.dev)'s free scan
API — the `curl -f '.../api/scan?...&fail_under=B'` recipe [/docs](https://canopystack.dev/docs)
has pitched since day one, packaged so nobody has to hand-write it into a
workflow file.

Grades a URL or domain against any Canopy layer and fails the step if it
scores below a bar you pick. No account or API key required for the free
tier; a [Pro API key](https://canopystack.dev/account) raises the rate
limit and is accepted as an optional input.

## Usage

```yaml
- name: Canopy site health gate
  uses: jjraxx/canopy-action@v1
  with:
    url: example.com     # bare domain for site/email/dns; a full URL for the rest
    layer: site           # scan | seo | perf | a11y | links | email | dns | site | pages
    fail-under: B         # a letter grade (A-F) or a numeric score (0-100)
```

Every scan's Markdown report card is appended to the job summary by
default (`post-summary: 'false'` to skip it), and the step sets two
outputs:

```yaml
- id: canopy
  uses: jjraxx/canopy-action@v1
  with:
    url: example.com
- run: echo "graded ${{ steps.canopy.outputs.grade }} (${{ steps.canopy.outputs.score }}/100)"
```

## Inputs

| Input | Default | Description |
| --- | --- | --- |
| `url` | *(required)* | URL to check. `email`, `dns` and `site` take a bare domain instead of a full URL. |
| `layer` | `site` | Which analyzer to run — see [`/docs`](https://canopystack.dev/docs) for what each one grades. |
| `fail-under` | `C` | Minimum passing grade or score. |
| `api-key` | *(none)* | A Canopy Pro API key, sent as `Authorization: Bearer`. |
| `post-summary` | `true` | Append the Markdown report to `$GITHUB_STEP_SUMMARY`. |

## Outputs

| Output | Description |
| --- | --- |
| `grade` | Letter grade Canopy returned (A-F). |
| `score` | Numeric score Canopy returned (0-100). |

## Example: gate a deploy on the whole site

```yaml
name: Canopy gate
on: [deployment_status]
jobs:
  canopy:
    runs-on: ubuntu-latest
    steps:
      - uses: jjraxx/canopy-action@v1
        with:
          url: example.com
          layer: site
          fail-under: B
```

## What it actually does

`run.sh` makes two read-only requests to Canopy's own free scan endpoint —
one for the Markdown report card, one for the JSON `grade`/`score` — and
exits non-zero if the graded score falls below `fail-under`. It never
touches your repository's code, never calls a paid API, and never sends
anything beyond the `url`/`layer` you give it. The Action itself is built
and maintained alongside [Canopy](https://github.com/jjraxx/domain-project),
the site-health suite it grades against.

## License

MIT — see [LICENSE](LICENSE).
