# ERA: Epigenetic Reprogramming Atlas for Longevity

ERA is an open access, open source, community-driven knowledgebase for the
clinical and biological interpretation of **epigenetic reprogramming**
interventions and their effect on aging. Our goal is to centralize, debate, and
curate the evidence linking reprogramming factors, chemical cocktails, delivery
strategies, and epigenetic marks to rejuvenation, lifespan, and healthspan
outcomes — so that this knowledge is not repeatedly rebuilt inside private
databases, but developed in the open.

ERA is a **fork of [CIViC](https://civicdb.org/) (Clinical Interpretations of
Variants in Cancer)**, developed by the Griffith Lab at the McDonnell Genome
Institute.

## Status

ERA is in early development. The data model, ontologies, and curation guidelines
are still being defined. Expect breaking changes.

## Contributing

**We are looking for people to help build ERA.** If any of the following sounds
like you, please open an issue or start a discussion:

- **Aging / epigenetics researchers** — help design the evidence model and
  curation guidelines, and curate the first entries.
- **Curators** — read the literature on partial reprogramming (OSK/OSKM,
  chemical reprogramming, base-editing of the epigenome, etc.) and enter
  structured evidence.
- **Developers** — Rails / GraphQL / Angular. Help adapt the CIViC codebase:
  reworking the variant/feature domain into reprogramming interventions, marks,
  and outcomes.
- **Ontology / data engineers** — map ERA onto existing ontologies (cell types,
  tissues, aging hallmarks, assays).

## Data model

ERA keeps CIViC's entity graph intact and adds its own axes on top, so the fork keeps merging
cleanly. The chain is five links, not three:

```
Feature (Factor)  ->  Variant  ->  MolecularProfile  ->  Evidence Item  ->  Source
   OSK, OSKM          the regime     combinations        the claim          the paper
```

| Entity | In ERA |
| --- | --- |
| **Feature** | The intervention: `OSK`, `OSKM`, `Chemical reprogramming cocktail` |
| **Variant** | The concrete regime: delivery vehicle, cyclic or continuous, pulse length, dose |
| **MolecularProfile** | Combinations, with AND / OR / NOT: *OSK via AAV2 **AND NOT** c-Myc* |
| **Evidence Item** | One claim, from one paper, about one tissue in one state |
| **Source** | The paper, by PubMed ID, or an ASCO abstract |
| **Clock** | The epigenetic clock a molecular result was read with |
| **Therapy** | A named clinical candidate, when a study administered one. Optional |
| **Disease** | Unused: ageing is not a Disease Ontology term |

**Feature and Variant are separate on purpose.** More than roughly two days of continuous
Yamanaka-factor expression can kill a mouse, while cyclic protocols do not. That is a difference
in kind between two Evidence Items with the same gene in the same animal, and collapsing the
regime into the factor set would make it invisible.

### What an Evidence Item records

Beyond CIViC's fields, every Evidence Item carries:

| Field | What it is for |
| --- | --- |
| `species`, `tissue` | NCBI Taxonomy and UBERON labels, as free text |
| `age_group` | The state of the system: Young, Aged, Progeroid, Injury, Mixed, N/A |
| `causal_test` | How hard causality was tested: Rescue, Dose Response, Single Factor Dropout, Independent Replication, None |
| `effect_size`, `effect_unit`, CI | How large the effect was, not only its direction |
| `clock` | Required on every Molecular item, forbidden on the rest |
| `curation_origin` | Whether a person, a person with machine help, or a model drafted the statement |

Four evidence types replace CIViC's six, each with its own allowed significances:

| Type | May claim |
| --- | --- |
| **Longevity** | Extended Lifespan, Shortened Lifespan, No Change |
| **Physiology** | Improved Function, Impaired Function, No Change |
| **Molecular** | Younger Profile, Older Profile, No Change |
| **Safety** | Tumorigenic, Toxic, Lethal, No Adverse Effect |

Safety exists because nothing in CIViC's vocabulary can say that an intervention killed the
animals. `No Change` exists so a null result is publishable here. Both are the point: an atlas
that records only successes is a brochure.

[CURATION.md](CURATION.md) is the full guide — what goes in each field, where the model does
not fit, and how to load evidence from YAML.

## Donations

ERA is unfunded and volunteer-run. If you would like to support the project,
you can donate ETH (or any EVM-chain token) to:

```
0xDeCda8d1139e34Fb85B55eeAE23Dd08280475C1C
```

## Getting Started

ERA is a Rails 8 backend serving a single GraphQL API (`POST /api/graphql`) to an
Angular 20 frontend. The same API that powers the frontend is available for
anyone to use; the easiest way to explore it is the GraphiQL interface at
`/api/graphiql`.

### Run with Docker (recommended)

A full containerised dev environment is provided in `docker-compose.yml`
(Rails + Sidekiq + Angular + PostgreSQL/pgvector + Redis + Elasticsearch). You
only need Docker — no local Ruby or Node.

```
docker compose up --build
```

The backend creates its database and loads the schema automatically on first boot. Then:

* Frontend: <http://localhost:4200>
* GraphiQL: <http://localhost:3000/api/graphiql>
* Sidekiq:  <http://localhost:3000/jobs> (admins only; see below)

The database starts empty: no diseases, no therapies and no evidence. Three steps get it
ready for ERA's curated evidence.

**1. Import the ontologies.** `era:bootstrap` imports the Human Disease Ontology and the NCI
Thesaurus, seeds the clocks and rebuilds the browse tables:

```
docker compose exec server bin/rails era:bootstrap
```

It is slow. On Windows 11 Pro (WSL 3.0.5, Ubuntu 26.04.1, Docker Desktop 4.103.0 with 22 CPUs
and 16 GB) it took 36.5 minutes, 32 of them on the NCI Thesaurus.

**2. Sign in once, so your account exists.** Accounts are only created by signing in through the
web client. Locally, choose **Sign In as Developer** on the sign-in page and enter any name and
email: no third-party account or keys are needed, and this option is off in production. Your
username is the name you entered without spaces: `Jane Doe` becomes `JaneDoe`.

The GitHub, Google and ORCID buttons need OAuth keys, which `docker-compose.yml` does not set.
To use one of them locally, register an OAuth app with that provider (for GitHub, with the
callback URL `http://localhost:4200/api/auth/github/callback`) and pass its key and secret to
the `server` container as `CIVIC_GITHUB_KEY` and `CIVIC_GITHUB_SECRET` (likewise
`CIVIC_GOOGLE_*` or `CIVIC_ORCID_*`).

**3. Load ERA's curated evidence** from `server/curation/`:

```
docker compose exec server bin/rails era:curate AS=<your username> DRY=1
docker compose exec server bin/rails era:curate AS=<your username>
```

Both the browse tables and the search index are rebuilt by the task, so there is nothing to run
afterwards. If search ever goes stale on its own:
`docker compose exec server bin/rails searchkick:reindex:all`.

Sidekiq at `/jobs` opens only for admins; anyone else gets a "Routing Error" page. To make your
account an admin:
`docker compose exec server bin/rails era:promote EMAIL=<your email> ROLE=admin`.

After changing the GraphQL schema or a client `.gql` file, regenerate the typed
client: `docker compose exec client yarn generate-apollo`.

On **Windows**, run these commands from a WSL shell with the repo on the Linux
filesystem (enable Docker Desktop → Settings → Resources → WSL Integration for
your distro). Compose against a `\\wsl.localhost\…` path from Windows works but
file I/O and hot-reload are very slow.

### Run natively

Dependencies:

* Ruby 4.0.1 (recommended install via rbenv)
* PostgreSQL >= 14 with the `pgvector` extension available
* Redis
* Elasticsearch 7.x (the server boots without it, but search and the test suite need it)
* Node >= 22

Steps:

* In `server/`
    *  `gem install bundler && rbenv rehash`
    *  `bundle install`
    *  `rails db:create`
    *  `rails db:schema:load`
    *  `rails s` to start the server. It will be running on `127.0.0.1:3000`.

* In `client/`
    *  `npm install -g yarn`
    *  `yarn install`
    *  `yarn start` will start the dev server at `127.0.0.1:4200` and proxy API requests to the backend

### Deploying to production

See [`DEPLOY.md`](DEPLOY.md) for the self-hosted production setup (Docker +
Cloudflare Tunnel), currently running at [eradb.org](https://eradb.org).

**Build the client before you deploy.** The Angular production build writes to `server/public`,
which is not in version control, so a fresh clone has no interface at all until you run it:

```
cd client && npm install && npm run build
```

The Docker image does not do this for you. If the site loads a blank page or stale assets after
a deploy, this is the first thing to check.

### Development

The backend Rails application uses `rubocop` for linting and formatting, `brakeman` for vulnerability scanning.

In the server directory you can run `./bin/rubocop -a` to autocorrect any formatting issues before pushing. If you want it to run automatically you can set up the [pre-commit](https://pre-commit.com) framework, or use an editor integration such as [conform.nvim](https://github.com/stevearc/conform.nvim) or [vscode-rubocop](https://github.com/rubocop/vscode-rubocop). Alternatively, if you want something more lightweight, an example pre-commit script is provided at `server/.pre-commit-sample`. This can simply be copied into `.git/hooks/pre-commit`.

If the CI fails with a `brakeman` vulnerability, you will need to fix it. If it is a false positive, or not actually an issue, you can mark it as such. From the `server` directory you can run `./bin/brakeman -I`. This will display each warning to you. If you select the `n` option you can provide a note explaining why it should be skipped. This will get added to the `config/brakeman.ignore` file. Commit and push it and the CI will pass.

For `git blame` purposes, you will likely want to ignore the commits where linting and formatting was initially applied. This can be done by running the command `git config blame.ignoreRevsFile .git-blame-ignore-revs` from the project root.

## Acknowledgements

ERA is built on the [CIViC](https://github.com/griffithlab/civic-v2) codebase.
Please also refer to and cite the original CIViC publication in
[Nature Genetics](http://www.nature.com/ng/journal/v49/n2/full/ng.3774.html).

## License

Following CIViC, all curated content in ERA is released under the
[Creative Commons Public Domain Dedication (CC0 1.0 Universal)](https://creativecommons.org/publicdomain/zero/1.0/),
and the source code is licensed under the
[MIT License](http://opensource.org/licenses/MIT).
