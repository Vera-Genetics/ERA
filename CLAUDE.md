# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

**ERA** — a fork of [CIViC](https://github.com/griffithlab/civic-v2) re-aimed from cancer variant
curation at **partial epigenetic reprogramming and longevity**. It runs at
[eradb.org](https://eradb.org). Much of what follows is inherited from CIViC and still accurate;
where ERA diverges it is called out.

A Rails 8 backend exposes a **single GraphQL endpoint** (`POST /api/graphql`) consumed by an
Angular 20 frontend. The same API is public (GraphiQL at `/api/graphiql`).

Monorepo layout: `server/` (Rails), `client/` (Angular), plus `server/curation/` — the curated
evidence as YAML, one file per paper. Most work happens in one of the three; changes that cross
the server/client boundary almost always go through the GraphQL schema.

**Read `CURATION.md` before touching the data model.** It is the real specification of what ERA
records and why, and it documents the reasoning behind several rules that look arbitrary.

## Commands

### Backend (`cd server`)
- Setup: `bundle install`, then `rails db:create db:schema:load`
- Run: `rails s` (port 3000)
- **Tests (Minitest, not RSpec):** `bundle exec rails test`. Single file: `bundle exec rails test test/graphql/mutations/add_comment_test.rb`. Single test: append `:42` (line number) or `-n test_name`. Tests need Postgres + Elasticsearch running; set `RAILS_ENV=test`.
- Lint/format: `bin/rubocop -a` (autocorrect). CI runs `bin/rubocop -f github`.
- Security scan: `bin/brakeman --no-pager`. To triage a warning into `config/brakeman.ignore`: `bin/brakeman -I`.
- CI uses Ruby **4.0.1** (README's "Ruby >= 3.3" is stale).

### Frontend (`cd client`)
- Setup: `yarn install`
- Run: `yarn start` (port 4200, HMR; proxies API calls to `:3000` per `proxy.config.json`)
- Build: `yarn build` (production config). CI's "frontend tests" job is just `yarn build` — Karma (`ng test`) is not run in CI.
- Lint: `yarn lint` (ESLint via `@angular-eslint`)
- **Regenerate GraphQL types: `yarn generate-apollo`** (or `:start` to watch). Run this after any change to the server schema or to a client `.gql` document.
- Icons: SVGs in `src/assets/icons/` are compiled to TS constants via `yarn generate-icons`.

## GraphQL is the contract between the two apps

1. Server schema is defined in code under `server/app/graphql/` (`types/`, `resolvers/`, `mutations/`, `loaders/`).
2. `bundle exec rake graphql:schema:dump` (defined in `server/lib/tasks/graphql.rake` via `GraphQL::RakeTask`) writes the SDL + introspection JSON directly into `client/src/app/generated/` (`server.model.graphql`, `server.schema.json`).
3. Client components/services define queries, mutations, and fragments in `*.gql` files colocated with the component.
4. `yarn generate-apollo` reads `client/.graphqlrc.yml`, combines the server schema with client-only schemas in `src/app/graphql/schemas/`, and generates `src/app/generated/civic.apollo.ts` (typed apollo-angular services), possible-types, and helpers.

Everything in `client/src/app/generated/` is generated — never edit by hand.

Resolvers for paginated list/browse endpoints use `search_object_graphql` (`resolvers/browse_*.rb`) backed by Postgres materialized views (`scenic` gem, `server/app/models/materialized_views/`). N+1 avoidance is via `graphql-batch` loaders.

## The curation / moderation model (core domain concept)

CIViC content (variants, genes, evidence items, assertions, molecular profiles, etc.) is **community-editable with editor review**. The mechanism is spread across concerns in `server/app/models/concerns/`:

- **`Moderated`** — mixed into editable records. Adds `revisions` / `open_revisions` (status `new`/`accepted`/`rejected`/`superseded`). A proposed edit creates a `Revision` per changed field, grouped into a `RevisionSet`. Editors accept/reject; acceptance applies the change.
- **`ModeratedField`** — marks which fields participate in revisions.
- **`WithAudits`** (`audited` gem) — immutable change history, separate from revisions.
- **`WithActivities`** / `Activity` subclasses (`*_activity.rb` models) — the user-facing event feed; nearly every mutation produces a typed Activity record. `Event` is the older/parallel mechanism still referenced in `Moderated`.
- **`Commentable`**, **`Flaggable`**, **`Subscribable`** — comments (with `@mention` parsing in `Actions::ProcessCommentBody` / `ExtractMentions`), flagging for editor attention, and email/on-site notifications.

Business logic for mutations lives in plain Ruby service objects under **`server/app/models/actions/`** (e.g. `Actions::SuggestRevisionSet`, `Actions::AcceptRevisions`, `Actions::SubmitEvidenceItem`), included via `Actions::Transactional`. GraphQL mutation classes in `server/app/graphql/mutations/` are thin wrappers that call these.

### Feature / Variant polymorphism

A `Feature` uses Rails `delegated_type :feature_instance` over `Features::Gene`, `Features::Factor`, `Features::Fusion`, `Features::Region` (each includes the `IsFeatureInstance` concern, which delegates missing methods back to `feature`). Each feature type has a matching variant subtype under `server/app/models/variants/`. `MolecularProfile` combines one or more variants and is what evidence/assertions actually attach to.

## Client structure

- `components/` — presentational + container components, grouped by domain (`variants/`, `evidence/`, `assertions/`, …). Each domain typically has `*.query.ts` / `.gql` pairs.
- `views/` — routed page-level components (routing in `app-routing.module.ts`, lazy-loaded modules per domain).
- `forms/` — curation forms built on **ngx-formly** + **ng-zorro-antd** (`ng-zorro` is the UI kit throughout). Form field configs, custom field types, and cross-field state live here; this is the most intricate part of the client.
- `core/services/` — app-wide services (viewer/auth, network, etc.).
- State: Apollo cache is the primary store; `@ngrx/component` for reactive template helpers, no ngrx store.

## Auth

OmniAuth (GitHub / Google / ORCID) → Rails session cookie. GraphQL requests from the same origin carry the CSRF cookie and are authenticated; requests without `X-XSRF-TOKEN` are treated as external API access with a null session (see `GraphqlController#from_external_domain`). API keys (`generate_api_key` mutation) support programmatic access.

Background jobs: **Sidekiq** (+ `sidekiq-cron`), admin at `/jobs`. Admin UI: **Trestle** under `server/app/admin/`. Error dashboard: `solid_errors` at `/errors`.

## Conventions

- **Every PR needs exactly one release-notes label:** `bugfix`, `housekeeping`, `new-feature`, `enhancement`, `dependencies`, or `ignore-for-release` (CI enforces).
- `git config blame.ignoreRevsFile .git-blame-ignore-revs` to skip the bulk rubocop/prettier reformat commits.
- ERA does not use CIViC's Capistrano deploy. See Deployment below.
- `server/public/` is **gitignored** (see Deployment). Never commit build output.
- Spell-check (codespell) runs in CI; config in `.codespellrc`.

---

# ERA specifics

## Deployment

A Mac mini running Colima, `docker-compose.prod.yml`, behind a Cloudflare Tunnel. Containers are
`era-production-{server,sidekiq,db,redis,elasticsearch}-1`; the app listens on `127.0.0.1:3000`.

**Every compose command needs `--env-file .env.production`.** Without it compose fails before it
reaches the container, with an error that looks nothing like the cause:

```
docker compose -f docker-compose.prod.yml --env-file .env.production exec server bin/rails <task>
```

**Never read, print or copy `.env.production`.** The operator runs anything touching secrets.

### The sequence, in this order

```
git checkout main && git pull
cd client && yarn build && cd ..          # not optional - see below
docker cp server/. era-production-server-1:/rails/
docker compose ... exec server bin/rails db:migrate
docker compose ... up -d --build
scripts/docker-cleanup.sh                 # only after the site is confirmed up
```

The cleanup is not housekeeping for its own sake. Every build leaves untagged images, and nothing
else removes them. In December 2026 they reached about 40 images, the Colima disk passed 95%, and
Elasticsearch made its indices read-only: the next reindex failed with a 429 while the rake task
still printed "done". The block lifts by itself once usage drops below 90%. The script caps the
build cache at 15 GB and removes untagged images only when the disk is over 75%; do not add `-a`
or `--volumes`, because other services share this machine.

Do not prune after every deploy "to be safe". The cache is what makes a deploy quick. Measured on
the Mac mini with buildx: 161 s from nothing, 64 s for a client change, 13 s for a server change.
Pruning each time, without buildx, took over 10 minutes.

The build needs the buildx plugin (`docker buildx version`). If it is missing, compose falls back
to the old builder without failing, only slowly: `brew install docker-buildx`, then link
`/opt/homebrew/opt/docker-buildx/bin/docker-buildx` into `~/.docker/cli-plugins/`.

The image builds the client itself and the root `.dockerignore` leaves `server/public` out, so a
local `yarn build` reaches the site only through `docker cp`, until the next rebuild.

`docker cp` copies into a *running* container, so rake tasks pick the code up immediately but the
running Rails process does not. Anything that changes what the API serves needs the rebuild.

### server/public is not in version control

`client/angular.json` builds to `../server/public`, which is gitignored except for
`maintenance.html` (hand-written, served by `ToggleMaintenanceMode`).

So **a fresh clone has no interface at all** until `yarn build` runs, and `git pull` will not
bring you one. A blank page after a deploy is almost always this.

It used to be committed, and the committed copy was CIViC's build from March 2023. Every
`git pull` on the deploy box silently replaced the operator's client with that build, and the
next `docker cp` published it: eradb.org served CIViC's interface, title and Google Analytics
tag, with no error anywhere. Do not put build output back in git.

If `git pull` aborts with "local changes would be overwritten" listing `server/public/*`, discard
them — they are build artifacts: `git checkout -- server/public`.

### The container does not run as root

`/rails/tmp` and `/client` are not writable by the app user. This matters for the schema dump,
because `server/lib/tasks/graphql.rake` points `GraphQL::RakeTask` at `../client/src/app/
generated/`, which resolves to `/client/...` inside the container and does not exist there.

Use `/tmp`, which is writable:

```
docker compose ... exec server bin/rails runner "File.write('/tmp/server.model.graphql', Civic2Schema.to_definition)"
docker cp era-production-server-1:/tmp/server.model.graphql client/src/app/generated/server.model.graphql
```

Writing to a file rather than redirecting stdout also keeps the `[RubyLLM]` startup log lines out
of the schema.

Then `cd client && yarn generate-apollo`, and **commit the regenerated files** — they are tracked.
Dump the schema first or codegen runs against the old one, which surfaces much later as `TS2339`
on fields that do exist on the server.

When reading a generated file on GitHub, use `raw.githubusercontent.com`: the contents API returns
empty content for files over 1 MB, and `civic.apollo.ts` is well over it.

## Rake tasks

All under `era:`, in `server/lib/tasks/`.

| Task | What it does |
| --- | --- |
| `era:bootstrap` | Import the disease and therapy ontologies into an empty database |
| `era:clocks` | Seed the clock dictionary; retires the `Unspecified` placeholder once unused |
| `era:curate` | Load evidence from `server/curation/*.yml`. `AS=<username>`, `DRY=1` |
| `era:clinical` | Register named therapies and trials from `server/curation/clinical/` |
| `era:relate` | Load evidence-to-evidence relations from `server/curation/relations/` |
| `era:dedupe` | Remove duplicate Evidence Items left by a bad curation run |
| `era:refresh_views` | Rebuild the browse tables by hand |
| `era:users`, `era:promote` | List accounts, set a role |

**Rake merges tasks that share a name** rather than rejecting the second. Both bodies run, in
file-load order, silently. Before naming a task, grep the whole `lib/tasks` directory for the
name — a task defined in `era.rake` will not be found by searching for its own filename.

### Three stores, one task

Curation writes to **Postgres**; the browse pages read **materialized views**; the search box
reads **Elasticsearch**. `era:curate` and `era:clinical` update all three.

The failure here is quiet in the worst way. ERA ran for a day with forty-two evidence items and
an empty search index: the data was there, the browse tables showed it, the API answered for it,
and the search box returned nothing at all. If you add a task that writes evidence, it must
refresh the views **and** reindex.

### A dry run always says "would submit"

`era:curate DRY=1` reports every entry as "would submit", because the dry-run branch returns
before the duplicate check. Only a real run says what is actually new. Do not read a dry run as a
count of new items.

## Curation

One YAML file per paper in `server/curation/`. `CURATION.md` has the fields; the rules that cost
the most to learn:

- **The paper's own file owns its clock.** Clock assignments once lived in a second file as well,
  and because the duplicate check compares `clock_id`, the two sources diverged and the next
  `era:curate` created a second copy of all eight Molecular items. Two files asserting the same
  fact about the same row is not redundancy, it is a fork.
- **The duplicate check excludes** `description`, `rating`, `curation_origin`, `clock_id` and the
  effect-size fields — everything a curator may legitimately correct later. Adding a field to the
  comparison silently duplicates every row whose value for it ever changes.
- **The clock is optional, and empty means the paper estimated no age.** That is a finding, not a
  gap: Browder 2022 reverses age-associated methylation across four tissues and names no clock
  anywhere in its full text. A required field with an escape hatch collects the escape hatch —
  when it was mandatory, all eight Molecular items said `Unspecified`.
- **Disease is unused** — ageing is not a Disease Ontology term. **Therapy is optional** and names
  a clinical candidate where a study administered one.
- Four evidence types, not CIViC's six: Longevity, Physiology, Molecular, **Safety**. Safety
  exists because nothing in CIViC's vocabulary can say an intervention killed the animals, and
  `No Change` exists so a null result is publishable here.

**Read the paper, not the abstract — the Methods.** Three of the first four clocks checked turned
out to be something other than what the abstract implied. One paper was dropped from a batch
because its publisher returns 403 and it has no PMC copy; curating it from its abstract would
have been worse than not having it.

For full text use Europe PMC, which is built for programmatic access:
`https://www.ebi.ac.uk/europepmc/webservices/rest/<PMCID>/fullTextXML`. PubMed serves automated
clients a cookie wall, and PMC's web pages serve a reCAPTCHA after a couple of fetches. Resolve a
PMID to a PMCID with E-utilities `esummary`.

## Moderation, and why an agent can curate safely

`submit_evidence_item` needs only a logged-in user. `ModerateEvidenceItem` needs `:editor` **and
refuses the submitter's own items.** That is what makes agent-assisted curation safe: an agent
can propose and can never accept its own proposal. It is enforced in the server, so no mistake in
a client can route around it.

`curation_origin` records whether a person, a person with machine help, or a model drafted each
statement. Set it honestly — it is the field that lets a reader discount the rest.
