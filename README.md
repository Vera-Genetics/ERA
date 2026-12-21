# ERA: Epigenetic Reprogramming Atlas for Longevity

ERA is an open, community-curated atlas of the evidence on **partial epigenetic reprogramming**
and ageing: which intervention was applied to which tissue, what it did, and whether causality
was actually tested. It runs at [eradb.org](https://eradb.org).

ERA is a fork of [CIViC](https://civicdb.org/), the cancer-variant knowledgebase from the
Griffith Lab. It is in early development: expect breaking changes.

## Where the data lives

There is one source for the content and one for the review. Everything else is a copy.

```
  1. CONTENT      server/curation/*.yml          one file per paper, in git
     what the            |                       edited by pull request
     atlas says          |  bin/rails era:curate
                         v
  2. REVIEW       PostgreSQL (eradb.org)         who submitted, who accepted, when,
     who checked         |                       comments, flags, revision history
     it, and when        |  rebuilt automatically
                         v
  3. COPIES       browse tables, search index,   derived, never edited by hand
                  exports, mirrors
```

The rules that follow from it:

- **The text of an Evidence Item lives in its YAML file.** Statement, level, tissue, causal
  test, clock: all of it is written, reviewed and corrected in git.
- **The review lives in the database.** Who accepted an item and when is server state and does
  not belong in git.
- **Anything else loads from the YAML,** not from a dump of the database. A copy built from
  another copy drifts without anyone noticing.

## How to contribute

Read [CONTRIBUTING.md](CONTRIBUTING.md). In short:

| You want to | Do this |
| --- | --- |
| Add or correct evidence | Open a pull request that changes a file in `server/curation/` |
| Review evidence | Sign in at eradb.org with an editor account and accept or reject |
| Report a problem with an entry | Open an issue, or flag the entry on the site |
| Work on the code | Rails / GraphQL / Angular, see CONTRIBUTING.md |

[CURATION.md](CURATION.md) is the curation guide: what each field means and why the rules are
what they are. [CURATION_QUEUE.md](CURATION_QUEUE.md) lists papers waiting to be curated.

## What an Evidence Item is

One claim, from one paper, about one tissue in one state. The chain behind it:

```
Feature        ->  Variant              ->  Molecular Profile  ->  Evidence Item  ->  Source
OSK, OSKM          delivery and regime      combinations           the claim          the paper
```

Each item has one of four types:

| Type | May claim |
| --- | --- |
| **Longevity** | Extended Lifespan, Shortened Lifespan, No Change |
| **Physiology** | Improved Function, Impaired Function, No Change |
| **Molecular** | Younger Profile, Older Profile, No Change |
| **Safety** | Tumorigenic, Toxic, Lethal, No Adverse Effect |

Safety and No Change are there on purpose: an atlas that records only successes is a brochure.
Each item also records species, tissue, age group, how hard causality was tested, effect size,
the clock used (if any), and whether a person or a model drafted it. CURATION.md has the rest.

## Running it

You need Docker, nothing else:

```
docker compose up --build
docker compose exec server bin/rails era:bootstrap        # ontologies, about half an hour
docker compose exec server bin/rails runner 'User.create!(name: "Jane Doe", email: "jane@example.org")'
docker compose exec server bin/rails era:curate AS=JaneDoe
```

- Site: <http://localhost:4200>
- GraphQL API explorer: <http://localhost:3000/api/graphiql>

The database starts completely empty. The three commands import the ontologies, create the
account the evidence is submitted under, and load `server/curation/`.
[CONTRIBUTING.md](CONTRIBUTING.md#setting-up-locally) explains each step, how to sign in to the
local site, and how to run without Docker.

Production (eradb.org) is self-hosted: see [DEPLOY.md](DEPLOY.md).

## License

- **Data** (`server/curation/`): public domain, [CC0 1.0](LICENSE-DATA). Use it without asking.
- **Code**: [MIT](LICENSE), inherited from CIViC.

## Acknowledgements

ERA is built on the [CIViC](https://github.com/griffithlab/civic-v2) codebase. Please also cite
the original CIViC paper in
[Nature Genetics](http://www.nature.com/ng/journal/v49/n2/full/ng.3774.html).

## Donations

ERA is unfunded and volunteer-run. ETH or any EVM-chain token:
`0xDeCda8d1139e34Fb85B55eeAE23Dd08280475C1C`
