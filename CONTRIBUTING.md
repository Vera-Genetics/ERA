# Contributing to ERA

Thank you for helping. There are two ways in, and they meet in the same place:

```
  Curators                          Editors
  pull request on GitHub            account on eradb.org
        |                                  |
        v                                  |
  server/curation/*.yml   --era:curate-->  database  <-- accept / reject
  (the content)                            (the review)
```

You do not need an account on eradb.org to curate. You need one, with the editor role, to review.
The [README](README.md#where-the-data-lives) explains why content and review live in different
places.

## Curating evidence

### 1. Pick a paper

[CURATION_QUEUE.md](CURATION_QUEUE.md) lists candidates. To avoid two people curating the same
paper, open an issue or draft pull request named after it before you start.

### 2. Read the paper, not the abstract

Read the Methods. Three of the first four clocks checked turned out to be something other than
what the abstract implied. If you cannot get the full text, do not curate the paper from its
abstract; say so in the issue and move on.

Europe PMC serves full text to scripts without a captcha:
`https://www.ebi.ac.uk/europepmc/webservices/rest/<PMCID>/fullTextXML`.

### 3. Write one YAML file

One file per paper, named `firstauthor-year-topic.yml`, in `server/curation/`. Copy an existing
file for the shape and read [CURATION.md](CURATION.md) for what each field means. Before you
write it:

- **Verify the PMID** against PubMed: author, year and title.
- **Start with a comment block** saying why the paper is in the atlas, what the statement
  deliberately does not claim, and what still needs reading. That comment is the curation; the
  database cannot carry it.
- **Keep comments true.** If you change a field, update the comment next to it. A comment that
  contradicts its own data is worse than none.
- **Set `origin` honestly**: `Human`, `Agent Assisted` or `Agent Proposed`. It is the field
  that lets a reader discount the rest.
- **Leave `clock` empty** when the paper estimates no age. That is a finding, not a gap.
- **Do not repeat a fact in a second file.** The paper's own file owns its clock and its
  evidence.

### 4. Open a pull request

Give it the `new-feature` label for new papers or `bugfix` for corrections (CI requires exactly
one label). A maintainer reviews the file against the paper.

### 5. What happens after the merge

A maintainer loads the file with `bin/rails era:curate`. Every item enters the database as
**submitted**, and an **editor other than the person who loaded it** accepts or rejects it on
the site. The server refuses self-acceptance, for everyone. Your authorship is recorded in the
git history of the file.

## Correcting evidence that is already loaded

Change the YAML file in a pull request, as above. Be aware of one current limitation: the loader
skips an item that already exists, and the fields a curator usually corrects (statement, rating,
clock, effect size, origin) are not part of that check. So a corrected statement reaches the
file but **not the site**. Until the loader can update existing items, also propose the same
change on the site as a suggested revision, and link the pull request in it.

If you change a field the loader does compare (tissue, type, significance, level, causal test),
the next load creates a new item next to the old one. Say so in the pull request so the old one
can be retired.

## Reviewing (editors)

Editors accept or reject submitted items on eradb.org; a reason is required to reject. Check
the statement against the paper, not against the YAML. Please do not hold two accounts to get
around the self-acceptance rule: it is the only thing that separates ERA from a wiki.

The items waiting for review, and every review already made, are listed in the
[evidence index](server/curation/README.md), which is rebuilt from the site every day.

To become an editor: sign in once at eradb.org (GitHub, Google or ORCID), then open a
[Become an editor](https://github.com/Vera-Genetics/ERA/issues/new?template=become-editor.yml)
issue with your username, or comment on [#36](https://github.com/Vera-Genetics/ERA/issues/36).
An admin gives the account the editor role with `era:promote ACCOUNT=<username> ROLE=editor`.

## Contributing code

ERA is a Rails 8 GraphQL API and an Angular 20 client. [CLAUDE.md](CLAUDE.md) is the most
complete map of the codebase, for people as much as for agents.

### Setting up locally

You need Docker, nothing else. (Without Docker: Ruby 4.0.1, PostgreSQL 14+ with `pgvector`,
Redis, Elasticsearch 7 and Node 22; then `bundle install && rails db:create db:schema:load && rails s`
in `server/` and `yarn install && yarn start` in `client/`.)

```
docker compose up --build
```

The server creates its database and loads the schema on first boot, but the database is
**empty**: no diseases, no therapies, no evidence, no accounts. Three steps make it useful.

**1. Seed the clocks.** Molecular evidence that cites a clock cannot load without them:

```
docker compose exec server bin/rails era:clocks
```

That is all the curated evidence needs. `era:bootstrap` also imports the Human Disease Ontology
and the NCI Thesaurus, which only feed the therapy pick list in the web form. It is slow: 36.5
minutes on Windows 11 with Docker Desktop (22 CPUs, 16 GB), 32 of them on the thesaurus. Skip it
unless you need that list; #50 is about making it faster.

**2. Create an account.** Evidence is always submitted under an account, and `era:curate` needs
its username. The quickest way is from the console:

```
docker compose exec server bin/rails runner 'User.create!(name: "Jane Doe", email: "jane@example.org")'
```

The username is the name without spaces, `@` or `#`: `Jane Doe` becomes `JaneDoe`. (`era:users`
lists accounts but does not print usernames yet.)

To **sign in to the local site** you need an OAuth provider. The GitHub, Google and ORCID
buttons need keys that `docker-compose.yml` does not set: register an OAuth app with the provider
(for GitHub, callback URL `http://localhost:4200/api/auth/github/callback`) and pass its key and
secret to the `server` container as `CIVIC_GITHUB_KEY` and `CIVIC_GITHUB_SECRET` (likewise
`CIVIC_GOOGLE_*` or `CIVIC_ORCID_*`). The server also enables OmniAuth's developer sign-in outside
production, which needs no keys, but the client has no button for it yet.

**3. Load the curated evidence:**

```
docker compose exec server bin/rails era:curate AS=JaneDoe DRY=1   # always says "would submit"
docker compose exec server bin/rails era:curate AS=JaneDoe
```

The task rebuilds the browse tables and the search index itself. If search goes stale on its
own: `docker compose exec server bin/rails searchkick:reindex:all`.

Then:

- Site: <http://localhost:4200>
- GraphQL API explorer: <http://localhost:3000/api/graphiql>
- Sidekiq: <http://localhost:3000/jobs>, for admins only; anyone else gets a "Routing Error".
  To make an account admin:
  `docker compose exec server bin/rails era:promote EMAIL=jane@example.org ROLE=admin`

On Windows, run everything from a WSL shell with the repository on the Linux filesystem. Compose
against a `\\wsl.localhost\…` path works, but file access and hot reload are very slow.

### Pull requests

- Every pull request needs exactly one label: `bugfix`, `housekeeping`, `new-feature`,
  `enhancement`, `dependencies` or `ignore-for-release`.
- Backend: `bin/rubocop -a` before pushing; `bin/brakeman --no-pager` must pass (to mark a false
  positive, `bin/brakeman -I`). Tests are Minitest: `bundle exec rails test`.
- Frontend: `yarn lint` and `yarn build`. After changing the GraphQL schema or a `.gql` file,
  run `yarn generate-apollo` and commit the generated files.
- Spelling is checked in CI by codespell.
- Never commit `server/public/` (build output) or a database dump.
- `git config blame.ignoreRevsFile .git-blame-ignore-revs` hides the bulk reformat commits from
  `git blame`.

## Licence of contributions

Curated data you contribute to `server/curation/` is released under
[CC0 1.0](LICENSE-DATA). Code you contribute is released under the [MIT License](LICENSE).
