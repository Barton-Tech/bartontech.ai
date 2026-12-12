# bartontech.ai · The Martech problem index

Two records, on a fixed schedule, never backfilled. A live site at
[bartontech.ai](https://bartontech.ai), rebuilt on every commit, and a public
JSON record underneath it. The method page on the site itself carries the full
write-up with a process diagram:
[bartontech.ai/how-it-works](https://bartontech.ai/how-it-works/).

**Monthly:** ChatGPT, Claude and Gemini are asked what the martech industry's
hardest *unsolved* problems are, each twice: once from parametric knowledge,
once with web search on. Claude reconciles the proposals against a canonical
registry so one problem under three names does not become three entries, and
genuinely new entries queue for human review before they count. The result is
one ranked board per month.

**Daily:** the date deterministically picks one problem off the board and all
three models answer the same question about it: how would you attack this?
Not how to solve it; everything on the board is unsolved, and a model asked to
solve it will invent a plan. Each model answers in **every format** on the
list (a memo, three moves, pseudocode, a checklist, fifty words, a haiku,
a lullaby).
The page opens on a date-seeded default format and a CSS-only switcher lets
the reader pick any other. Within a panel all three models share the format,
so differences are substance, not style.

**Daily, on top:** Claude reads the whole six-month record and maintains a
set of cross-cutting themes. A single-model synthesis, labeled as such, with
names held stable day to day and movement recorded as a trend.

**Monthly, on itself:** the recognition log and the experiment loop. Each
model gets one neutral question with web search on and no hints: what is
bartontech.ai? Verbatim answers are stored append-only, including every
"found nothing". Then Claude judges the previous month's experiment against
the fresh answers and proposes at most one falsifiable change to a
crawler-facing surface, as a review issue a person applies or declines.
Hypotheses are logged before outcomes exist, so the loop cannot rewrite its
own history. Alongside it, each month's reconciliation queues its
name-matching decisions as proposed registry aliases for the same human
review, so the matching sharpens month over month.

## How the pieces connect

```mermaid
flowchart TB
  subgraph monthly["Monthly (1st, 03:00 UTC)"]
    P["Panel: 3 models propose problems<br/>(grounded + ungrounded)"] --> R["Claude reconciles vs registry"]
    R --> G["Human review gate<br/>(new problems + aliases)"]
    G --> B["Ranked board published"]
    REC["Recognition check:<br/>'what is bartontech.ai?'"] --> EXP["Claude judges last experiment,<br/>proposes at most one change"]
    EXP --> HUM["Human applies or declines"]
    HUM --> LOG["Recognition + experiment<br/>logs appended"]
  end
  subgraph daily["Daily (06:37 UTC)"]
    ROT["Date picks a problem<br/>off the board"] --> ANS["3 models answer<br/>in every format"]
    ANS --> TH["Claude refreshes themes<br/>(six-month window)"]
  end
  subgraph weekly["Weekly (Mon 05:00 UTC)"]
    ML["Fetch live model lists"] --> PROP["Claude proposes lineup,<br/>verifies pricing"]
    PROP --> PR["PR for human merge<br/>(urgent issue if a model died)"]
  end
  B --> ROT
  LOG --> SITE["Bot PR to the append-only record,<br/>approved and merged automatically.<br/>Every merge rebuilds and redeploys<br/>the page, feeds and open JSON."]
  TH --> SITE
  G -.-> SITE
  PR -.-> SITE
```

## The site

Fully server-rendered, **zero JavaScript** (the only script tag is JSON-LD).
Even the format switcher is CSS-only: hidden radio inputs, generated
per-format rules, all panels present in the document for readers and crawlers.

Homepage: hero with the day's problem in plain language; the three answers
with the format switcher; the ranked board; the themes; the recognition
check; a FAQ that generates both the visible text and the FAQPage structured
data from one source. Every day and every problem also gets its own archive
page, plus `/archive/`, `/recognition/` and `/how-it-works/`.

- Zero axe-core violations and zero incomplete checks across WCAG 2.x A/AA;
  Lighthouse 100/100/100/100 on every page type.
- Every text token measured above 4.5:1 on the surfaces it renders on. The
  dark hero band is a design element (19:1), not a theme; there is no dark
  mode and no toggle.
- robots.txt allows AI crawlers by name; llms.txt regenerates each build.
- Structured data: WebSite, WebPage (speakable), Person (with alternateName),
  Dataset, FAQPage, ItemList (mirrors the visible board), Observation,
  Question/Answer on day pages, Thing-with-aliases on problem pages,
  BreadcrumbList on all subpages.
- Atom feed, per-URL sitemap lastmod, OG/Twitter cards with a generated
  og.png (source in src/site/og-card.html; content sits in a centered safe
  zone so Teams-style center crops keep the headline intact).

## Layout

```
config/
  models.json          providers, tiers, pricing, budget, sampling version
  formats.json         answer formats; the switcher CSS generates from this
  anchor.json          frozen questions for the dormant vendor tracker
  problems/*.json      question sets for the dormant vendor tracker
data/
  registry/problems.json   canonical problems: definitions, plain_summary,
                           aliases, review_log. Human-gated.
  index/YYYY-MM.json       monthly boards (archive/ holds forced-rerun priors)
  solutions/YYYY-MM-DD.json  the day's answers, all formats + seeded default
  themes/YYYY-MM-DD.json     Claude's daily theme synthesis
  recognition/YYYY-MM.json   the monthly recognition log
  experiments/YYYY-MM.json   the monthly experiment proposals, judged in public
  tracker/, raw/, batches/   the stopped vendor tracker's series, preserved
src/
  monthly-index.js       panel + reconciliation (overwrite needs --force)
  monthly-recognition.js the recognition check (overwrite needs --force)
  monthly-experiment.js  judges last month's change, proposes the next one
  daily-solutions.js     all formats daily; problem and default format seeded
                         by date, so a rerun reproduces the record
  daily-themes.js        six-month synthesis, name-stable day to day
  model-refresh.js       weekly model/pricing check; ships changes as a PR
  submit-daily.js, collect-daily.js   dormant vendor tracker (spend-guarded)
  build-site.js          renders dist/ (works with empty data/)
  lib/                   providers, prompts, schemas, spend guard, rendering
```

## Workflows

| Workflow | Schedule | Does |
|---|---|---|
| daily answers | 06:37 UTC (13:37 backstop) | all-format answers + themes, landed through a bot PR |
| monthly problem index | 1st, 03:00 UTC | panel, reconciliation, review issue (problems + aliases), recognition log, experiment proposal |
| weekly model refresh | Mon 05:00 UTC | verifies model ids against live provider lists; opens a PR when the lineup should change; urgent issue if a configured model was retired |
| checks | every push and PR | eslint:recommended, syntax check, unit tests with enforced coverage, full site build |
| keepalive | monthly | keeps schedules from being auto-disabled |
| land bot PR | called by the others | checks a bot PR, approves it as wjbarton, merges it |
| daily submit | manual only | stopped 2026-08-19; resuming restores the cron |

## Bot pull requests

The Branch Protection ruleset requires every change to main to arrive by pull
request, approved by the team wjbarton is in, so no workflow pushes to main.
Each scheduled workflow commits to a `bot/` branch and opens a PR as the bot
GitHub App (`.github/scripts/open-bot-pr.sh`). `land-bot-pr.yml` then
approves it with wjbarton's token and rebase-merges it, so main gets the same
`answers: <day>` commits as before, and Cloudflare deploys on the merge.

The App opens the PR, not github-actions, for two reasons. GitHub never
counts an author's own approval, so wjbarton cannot approve a PR wjbarton
opened. And a PR opened with the workflow token starts no other workflows,
so CodeQL and code quality would never report and the ruleset would block
the merge.

The approval is automatic only for what a bot run could have written: an open
PR into main, opened by the App, from a `bot/` branch of this repository,
changing nothing outside the paths its workflow passes (`data/`, or
`.keepalive`). Anything else fails the job and waits for a person. The weekly
model refresh also opens its PR as the App, from a `model-refresh/` branch,
and is never approved automatically.

When a PR is still blocked 30 minutes after approval (CodeQL or code quality
still running, or failing), the job fails and the PR stays open and approved.
The daily 13:37 UTC backstop builds on the day's open PR and retries the
merge rather than paying for the day twice.

Setup, once:

1. **GitHub App.** In the Barton-Tech organization settings, create a GitHub
   App with no webhook and two repository permissions: Contents (read and
   write) and Pull requests (read and write). Install it on this repository
   only and generate a private key.
2. **App credentials.** Under Settings, Secrets and variables, Actions: add the
   App's ID as the variable `BOT_APP_ID` and the private key file's contents
   as the secret `BOT_APP_PRIVATE_KEY`.
3. **Approver token.** Signed in as wjbarton, create a fine-grained personal
   access token: resource owner Barton-Tech, this repository only, repository
   permission Pull requests (read and write), with an expiry date. If the
   organization reviews fine-grained tokens, approve the request.
4. **Environment.** Under Settings, Environments, create `pr-approval`, limit
   its deployment branches to `main`, and add the token as the environment
   secret `PR_APPROVER_TOKEN`. Only workflow code already on main can read it.
5. **Team access.** The ruleset's required-reviewer team needs write access to
   this repository, or wjbarton's approval does not count.

Rotate `PR_APPROVER_TOKEN` before it expires. An expired token fails the
approve step and the day's PR waits for a person.

Cost: the method page publishes a live cost model and recorded spend at
[bartontech.ai/how-it-works](https://bartontech.ai/how-it-works/). The
projection comes from the same machinery the spend guard runs before every
paid call; recorded spend is computed from stored token usage, priced by the
model that produced each call, with unrecorded calls counted rather than
guessed. Ceilings: $3 per run, $15 over a rolling seven days, enforced
before anything is submitted.

## Local

```
npm ci
npm run check                # syntax-check every entry point
npm run lint                 # eslint:recommended over src/ and test/
npm test                     # unit tests (node --test, no test dependencies)
npm run test:coverage        # same, with enforced coverage on src/lib
npm run experiment:monthly   # needs API keys; refuses to overwrite a month
npm run build                # render dist/ from data/ (no API calls)
npm run index:monthly        # needs API keys; refuses to overwrite a month
npm run solutions:daily      # needs API keys; skips if the day exists
npm run recognition:monthly  # needs API keys; refuses to overwrite a month
```

`build-site.js` makes no API calls and runs with zero data, so the site is
always renderable locally.

## Design rules

These are load-bearing. Breaking one silently corrupts the record.

- **Append-only.** Never edit a stored run. Forced reruns archive the prior
  version in public. The display may normalize; the data may not.
- **Registry changes are human-gated.** New canonical problems queue in
  pending_review. Promotion, merging and aliasing are editorial decisions.
- **Version the prompts.** sampling.prompt_version stamps every run; bump it
  whenever prompt text changes.
- **One shared format per panel.** Model answers are comparable only because
  style is held constant inside a panel. Every format is asked every day; the
  displayed default is seeded by the date, never rolled at build time.
- **Model answers render raw.** House punctuation (no em dashes) applies to
  everything the site authors, including themes, but never to the quoted
  model responses.
- **Models change by PR, not silently.** The weekly refresh proposes; a human
  merges. Pricing feeds the spend guard, so unverified prices never land.
- **The recognition prompt stays blind.** It must never describe the site or
  name the index; the moment the question leaks the answer, the log measures
  prompt-following instead of recognition. The experiment prompt is the
  opposite: it may know everything, because it optimizes rather than measures.
- **One experiment at a time.** The monthly loop proposes at most one
  crawler-facing change, logged with its hypothesis before the outcome
  exists, and a person applies or declines it. The measurements themselves
  (rotation, formats, question wording) never adapt.
- **Coverage is enforced where it is honest.** CI requires 100% line and
  function coverage on src/lib (excluding the provider network shims and the
  dormant tracker's aggregation); runner entry points make paid API calls
  and are exercised by the scheduled runs themselves, not by tests.
