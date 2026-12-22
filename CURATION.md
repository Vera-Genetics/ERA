# Curating for ERA

ERA is a fork of [CIViC](https://civicdb.org), which catalogues the clinical interpretation of
variants in cancer. The machinery we inherit — the entity graph, the submitted/accepted
moderation, the revision history — is exactly what a field full of private money and hype needs.
What changes is the question being asked.

CIViC asks *what does this tumour have?* ERA asks *what was done to this cell, where, and was it
shown to be causal?*

This document is how that question gets asked consistently. Read it before curating. New to the
terms? [GLOSSARY.md](GLOSSARY.md) defines both the biology and the data model.

## Scope

**In scope.** Interventions that act on the epigenome to change a cell's biological age or
function: Yamanaka-factor reprogramming (OSK, OSKM, and variants), chemical reprogramming
cocktails, targeted epigenetic editors (dCas9-TET1, dCas9-DNMT3A), and the delivery and dosing
regimes those depend on.

**Out of scope, for now.** Senolytics, caloric restriction, metformin-style geroprotectors, and
gene therapy that does not act through the epigenome. They are not less important; they are
covered elsewhere ([DrugAge](https://genomics.senescence.info/drugs/),
[Open Genes](https://open-genes.com/), [SynergyAge](https://synergyage.info/)) and ERA is more
useful deep than wide. Where those databases already hold a fact, link to it by identifier
instead of copying it.

## How CIViC's entities are used here

The schema is upstream's. Nothing is renamed, so merges from CIViC keep working. What differs is
what we put in each layer.

| Entity | In ERA |
| --- | --- |
| Feature (Factor) | The intervention: `OSK`, `OSKM`, `7c`, `dCas9-TET1` |
| Variant | The concrete regime: delivery vehicle, cyclic or continuous, pulse length, number of cycles, dose |
| MolecularProfile | Combinations: *OSK via AAV2 **AND NOT** c-Myc* |
| Disease | Unused. The four ERA evidence types forbid it: ageing is not a Disease Ontology term, and demanding one would make every curator invent a label |
| Therapy | A named clinical candidate, when the study administered one — `ER-100`. Optional, never required, and never the construct: the delivery vehicle and regime belong in the Variant |
| Phenotype | What was measured, including the clock: `Horvath2013 (EPICv2)`, `DunedinPACE` |
| Source | The paper, by PubMed ID |

Regime belongs in the Variant, not in a footnote. More than roughly two days of continuous
Yamanaka-factor expression can kill a mouse, while cyclic protocols do not: that is a difference
in kind between two Evidence Items, and it has to be visible as one.

### The four ERA columns

Every Evidence Item also carries four fields CIViC has no use for.

- **`species`** — NCBI Taxonomy scientific name: `Mus musculus`, `Homo sapiens`, `Nothobranchius
  furzeri`. Never blank.
- **`tissue`** — UBERON label: `liver`, `retina`, `skeletal muscle`, `blood`. For whole-organism
  readouts, `whole organism`.
- **`age_group`** — `Young`, `Aged`, `Progeroid`, `Injury`, `Mixed`, `N/A`.
- **`causal_test`** — see below.

All four are required on the submission form. They are also part of how ERA decides whether two
Evidence Items are the same: a paper reporting an effect in muscle and in pancreas is two
Evidence Items, not one with a longer description, so that both can be filtered on.

The first two are not bureaucracy. *"It's always in mice"* is the single most-voted sentiment in
the community this atlas serves, and *"OSK rejuvenates"* says nothing without saying in what
tissue and at what age. These are filters, not metadata.

## Evidence levels

CIViC's A–E ranks the robustness of the study design. ERA's ranks **what was actually measured**,
because the endpoint that dominates this field — the epigenetic clock — is also its least
reliable.

| Level | Meaning |
| --- | --- |
| **A** | Human clinical trial with a functional endpoint |
| **B** | Human: surrogate endpoint, or safety and tolerability |
| **C** | Mammal, in vivo, with lifespan or organ function as the endpoint |
| **D** | In vivo with only clocks or molecular biomarkers, or any in vitro work |
| **E** | Inferential: transcriptomic association, modelling, review |

A mouse study with a beautiful clock reversal and no functional readout is a **D**. That is not a
judgement of the science; it is a statement of what the evidence can carry.

## The single-clock rule

An Evidence Item whose claim rests on **one** epigenetic clock model is capped at level **D** and
at **2 stars**, regardless of how large or well-controlled the study is. To go higher it must
replicate across clock models, or pair the clock with a functional endpoint.

This exists because the field has no reference standards: validated laboratories disagree on the
same sample, and reviews of reproducibility argue that single-model intervention studies risk
false positives. An atlas that averages over that inherits the problem. One that marks it is
useful.

For the same reason, a clock is a **record**, not a sentence. A `Molecular` Evidence Item that
reports an age estimate points at a clock with a model, a version and a platform, because the
platform is not decoration: the same model read on 450K and on EPICv2 does not agree with
itself. The clock is optional, and empty means the paper estimated no age;
[Clocks, and when there is no clock](#clocks-and-when-there-is-no-clock) explains why, and gives
the one form of the `clock:` key that resolves.

Where the training cohort or sex-stratification matters to the claim, say so in the description.

If you have not read the methods, you are not ready to curate the Molecular item. An empty clock
states that the paper estimated no age, so leaving it empty for a paper you have not read would
record something false, and inventing a plausible model would hide the gap and look finished.
Curate the other items from the paper and say in the file's comment that the Molecular one is
waiting for the methods.

`bin/rails era:clocks` seeds the models in common use. There is no registry to import from, so
the list is curated like everything else here: add to it rather than inventing strings.

## `causal_test`

Cataloguing molecular changes is not the same as showing they cause anything, and a descriptive
checklist that pretends otherwise is the standing criticism of this whole field. So every
Evidence Item declares what causal test, if any, the study performed.

| Value | What it means |
| --- | --- |
| `Rescue` | The intervention was withdrawn or blocked and the effect went away |
| `Dose Response` | The effect tracked dose, duration or number of cycles |
| `Single Factor Dropout` | Individual factors were removed to show which are required |
| `Independent Replication` | Reproduced in another strain, another model, or another laboratory |
| `None` | Observational or single-condition — correlation only |

`None` is a legitimate and common answer. Recording it honestly is the point: it is what lets a
reader sort description from demonstration, which is precisely what the field is accused of
blurring.

## Evidence type and significance

The evidence type says **what kind of claim** the study makes. Pick it from what was measured,
not from what the abstract emphasises.

| Type | Use it when the endpoint is | Significance values |
| --- | --- | --- |
| `Longevity` | Time alive or time healthy | `Extended Lifespan`, `Shortened Lifespan`, `No Change` |
| `Physiology` | An organ or tissue doing its job | `Improved Function`, `Impaired Function`, `No Change` |
| `Molecular` | A clock, methylation, a transcriptome | `Younger Profile`, `Older Profile`, `No Change` |
| `Safety` | Harm | `Tumorigenic`, `Toxic`, `Lethal`, `No Adverse Effect` |

One paper often needs several. Lu 2020 restored vision (`Physiology`) *and* reverted methylation
(`Molecular`); Chen 2021 regenerated myocardium (`Physiology`) *and* produced heart tumours on
longer induction (`Safety`). Splitting them is not pedantry: it is what lets a reader ask
whether anything here improves function rather than only moving a clock.

CIViC's own six types — Predictive, Diagnostic, Prognostic, Predisposing, Oncogenic, Functional
— remain in the database so that nothing already curated changes meaning, but they are not
offered on the form.

## Direction, and why `No Change` exists

Negative results count. An intervention that did nothing, or made things worse, is evidence, and
burying it would make ERA a marketing surface rather than a database.

Use `Does Not Support` where the study contradicts the claim it is cited for. Use `No Change`
where the study measured the right endpoint and found nothing — that is a result, and it is the
one the literature loses. `Safety` with `No Adverse Effect` is the same idea: a study that
looked for harm and did not find it is worth recording, and is not the same as a study that
never looked.

## Ratings

| Stars | |
| --- | --- |
| 1 | Claim is stated but poorly supported by the data shown |
| 2 | Supported, but with a single endpoint or no causal test |
| 3 | Well-supported, adequate controls, causal test present |
| 4 | Strong: multiple endpoints, replication, or a functional outcome |
| 5 | Exceptional: human data, or a result independently reproduced |

The single-clock rule caps this at 2 regardless.

## Where the model does not fit

Three things the schema cannot express, each found by trying to curate a real paper. They are
listed because a gap that is written down is a decision waiting to be made, and a gap that is
not is a silent distortion of the data.

- **`age_group` holds one value, and animals have more than one state.** Mallavibarrena 2026
  induces a stroke in *aged* mice. The animals are aged and injured; the field takes one.
  Current practice: file under `Injury` so it sits beside the other ischaemia models, and put
  the age in the first sentence of the statement. The fix is to make `age_group` multi-valued.
- **`age_group` has no value for a disease model that is not progeria.** A P301S tauopathy mouse
  is not young, aged, progeroid or injured. Filed `N/A`. Ageing research runs on disease models,
  so `N/A` is carrying real information badly.
- **The level ladder has no rung for non-mammalian in vivo work.** `C` is *Mammal In Vivo,
  Functional* and `D` is *Molecular Only, or In Vitro*. A *C. elegans* lifespan study is an in
  vivo functional result in neither category, and is filed `D` with a note rather than claimed
  as `C`. The field does a great deal of invertebrate work; this is not a small omission.

A fourth, about clocks: **requiring a clock on every `Molecular` item is too strong.** Marion
2017 measures telomere length and Rodriguez-Matellan 2020 measures H3K9me3. Neither is a clock,
neither is Physiology, so the first could not be entered at all and the second had to be folded
into a Physiology statement. The rule should be that a claim about *biological age* needs a
clock, not that every molecular claim does.

When you hit one of these, do not work around it quietly. Put the reasoning in a comment at the
top of the YAML file, as the existing ones do.

## Therapies

ERA's four evidence types allow a therapy and never require one. CIViC needs only two states —
a therapy is either the subject of the claim or irrelevant to it — but ERA has a third case.

Most reprogramming evidence tests a construct nobody has named. "OSKM dox-inducible, cyclic 2d
on / 5d off" is a method, not a product, and it belongs in the Molecular Profile where it already
lives. Requiring a therapy would force a curator to invent a product name for a mouse experiment,
which is how an atlas starts lying.

But some evidence tests a named clinical candidate, and when it does, that name is the first
thing a reader wants to follow. ER-100 is the first: Life Biosciences' OSK gene therapy, one
intravitreal AAV injection switched on by oral doxycycline, in Phase 1 as NCT07290244. Its
preclinical basis is Lu et al. 2020, which is EID5, EID6 and EID9 here.

**Do not retrofit a therapy onto preclinical evidence.** Lu 2020 tested an OSK AAV construct in
mice; it did not test ER-100. Tagging those three items with the product name would quietly
convert "this modality worked in mice" into "this drug has evidence", which is exactly the
inference the atlas exists to prevent. A therapy goes on an item only when the study administered
that therapy.

This is why ER-100 is registered with zero evidence attached, and why that is the honest state of
the field rather than a gap in the data: the Phase 1 interim results have been reported by the
company, not published, and ERA cites PubMed and ASCO. There is no source, so there is no claim.
When the trial publishes, the evidence has somewhere to go.

A tracked therapy is visible on `/therapies/home` with an evidence count of zero. CIViC's browse
view hides therapies with no evidence, which is right in a database where that means somebody
mistyped something, and wrong here where it means the field has not published yet. The therapies
table also holds CIViC's full NCIt dictionary — twelve thousand oncology agents — so showing
every therapy without evidence is not an option either. `therapies.tracked` is the opt-in, set by
`era:clinical` for the handful ERA follows.

Therapies and trials are registered with their own task, not through `era:curate`:

```
bin/rails era:clinical DRY=1
bin/rails era:clinical
```

They are entities, not claims: a therapy asserts nothing by itself, needs no source and no
reviewer. Keeping the tasks apart stops a product name from arriving through the same door as a
result.

## Clocks, and when there is no clock

A clock is **optional**, and allowed only on Molecular evidence. A clock is defined by its model,
version and platform together — not "epigenetic age" — because validated laboratories disagree
on the same sample and the same model read on 450K and on EPICv2 does not give the same answer.

Those three are separate columns on the clock record in `server/curation/clocks/`. The `clock:`
key in a paper's curation file therefore names the **model only**:

```yaml
clock: Horvath multi-tissue    # resolves
clock: Horvath 2013 (450K)     # fails: No clock named 'Horvath 2013 (450K)'
```

`era:curate` looks the name up with `Clock.find_by(name:)` and stops the entry if nothing
matches, so a version or a platform folded into the key is a load failure, not a near miss.
Where two clocks share a model name across versions, that is a reason to make the names
distinct in `server/curation/clocks/`, not to lengthen the key.

Record the `modality` too. "Epigenetic clock" is spoken as though methylation were the only
option, and ERA's own evidence already includes a transcriptomic age. A transcriptomic age and a
methylation age on the same sample are different numbers and must not be compared.

**Leave the clock empty when the paper estimates no age.** This is not a gap to be filled later.
Browder 2022 reports reversal of age-associated differentially methylated regions across four
tissues and names no clock anywhere in its full text; searching it for "epigenetic age", "DNAm
age", "methylation age", "predicted age" and "age predictor" returns nothing. That is a real
molecular result and it is not an age claim. `Younger Profile` covers both, which is why the
clock carries the distinction.

The clock used to be mandatory, with an `Unspecified` placeholder for papers nobody had read.
Every one of the eight Molecular items said `Unspecified`. A required field with an escape hatch
collects the escape hatch, and an optional field that is genuinely empty says more than a
required one filled uniformly with a shrug.

Clocks live in `server/curation/clocks/` and are loaded by `bin/rails era:clocks`, the same task
that seeds the built-in list. Which clock measured which Evidence Item is recorded in that paper's
own curation file under `clock:`, never in a second place.

**Say where a weak attribution came from.** Where a paper runs its methylation through a service
and names the algorithm only for some panels, the attribution is by elimination rather than by
statement. Put that in the `note`. A curator who cannot tell a stated clock from an inferred one
is being misled by the record.

## Three stores, one task

Curation writes to Postgres, the browse pages read materialized views, and the search box reads
Elasticsearch. `era:curate` and `era:clinical` update all three. Nothing needs running
afterwards.

This is worth saying because the failure is quiet in the worst way. ERA ran for a day with
forty-two evidence items and an empty search index: the data was there, the tables showed it, the
API answered for it, and the search box returned nothing for `osk` — the factor set behind
twenty-nine of those items. Both halves of this, the view refresh and the reindex, were bugs
before they were features.

## What replicates what

`causal_test: Independent Replication` says a study replicated something. Until now there was
nowhere to say *what*, so the label pointed at nothing — and the consequence showed up a level
up: evidence level **A** means "validated, replicated in an independent laboratory", and it could
not be awarded to anything, because the database did not know what had been replicated.

Relations are directed statements by one Evidence Item about another: `Replicates`,
`Contradicts`, `Supersedes`. Directed because they are not symmetric — a 2026 paper replicating a
2020 one is a fact about the 2026 paper.

They live in `server/curation/relations/`, are loaded with `bin/rails era:relate`, and identify
each side by PubMed ID, tissue and evidence type rather than by EID. EIDs are assigned in load
order, so a database rebuilt from scratch renumbers and every relation would quietly point
somewhere else.

**`Replicates` is not for a group repeating its own experiment.** That is a larger n. It is for a
different laboratory reproducing the finding, and it is the only route to level A.

**`Contradicts` is not a null result.** A study that found no change has its own significance and
contradicts nothing. A study that found harm where another found benefit contradicts it.

The useful consequence is the empty case. "Nothing replicates this" is only visible from the
other end of the link, and in a literature this young it is likely to be the common answer. An
atlas that cannot show you that is flattering the field.

## Effect size

How much, not only which way.

CIViC's vocabulary is categorical because in oncology "sensitive to this drug" is the whole
claim. Ageing is not like that. A clock that moves three months and a clock that moves eighteen
are the same row without this field, and the most obvious question in the field — *how much
younger?* — is answerable only by reading the statements one by one.

```yaml
effect:
  value: 24.5
  unit: Percent
  ci: [12.0, 38.0]
```

Units: `Percent`, `Percentage Points`, `Days`, `Weeks`, `Months`, `Years`, `Fold Change`. The
list is short on purpose — a long list of units is a long list of ways for two comparable results
to end up incomparable. Prefer `Percent` for anything relative. `Percentage Points` is for the
absolute gap between two percentages: survival going from 40% to 65% is 25 percentage points, not
a 62% improvement, and reporting it as the latter is one of the easier ways to mislead by
accident.

**All of it is optional, and that matters.** Many papers report "significantly extended" and no
number. An atlas that demanded a magnitude would get invented ones. A missing effect size is a
fact about the paper, and it is recorded as absent rather than guessed.

Three rules the server enforces: a number needs a unit, a unit needs a number, and a confidence
interval needs both bounds and must contain its own estimate. The last one catches transcription
errors, which are cheap to spot here and expensive to find later, when checking means reopening
the paper.

The magnitude is **not** part of the duplicate check. What makes a claim the same claim is what
it is about — the intervention, the tissue, the state, the type — not the number that came out.

## `curation_origin`

Every Evidence Item records where its statement came from. Four values:

| Value | What it means |
| --- | --- |
| `Human` | A person read the source and wrote the statement. |
| `Agent Assisted` | A person read the source and wrote the statement with machine help. |
| `Agent Proposed` | A model drafted the statement from the literature. A human reviewed it before submission, but may not have read the full text. |
| `Unspecified` | Curated before ERA recorded provenance. Not a claim that a human wrote it. |

ERA is curated with machine help, and an agent that reads the literature and proposes evidence is
coming. That is a reasonable way to build an atlas. What is not reasonable is building it that way
without saying so, because the first serious question anyone asks of an AI-assisted database is
"which parts did the model write, and how many of those survived review?" — and that question is
answerable only if the answer is recorded at the moment of submission. It cannot be reconstructed
later: once there are three hundred rows, nobody can tell which were drafted by a person reading a
PDF and which by a model reading an abstract.

`Unspecified` is the default rather than `Human`, and the forty-two items that predate this column
keep it. They were drafted with machine help from a mix of abstracts and full texts; recording
them as `Human` to make the column look tidy would put a falsehood in every one of them.

The value describes **how this row was written**, not how good the underlying study is. An
`Agent Proposed` item at rating 5 drawn from a well-powered paper is better evidence than a
`Human` item at rating 2. Provenance and quality are different axes, which is why they are
different columns.

Note what this does *not* do: it does not make agent-proposed evidence acceptable without review.
Acceptance still requires an editor who is not the submitter, enforced by the server. The column
exists so that a reader can weigh a row, and so the field can later be audited — not so that
anything can be waved through.

## Loading evidence from YAML

Curating through the web form is fine for one Evidence Item and miserable for twelve. The
loader exists for batches:

```bash
bin/rails era:curate AS=username DRY=1        # say what would happen, change nothing
bin/rails era:curate AS=username              # load everything not already loaded
bin/rails era:curate AS=username ONLY=lu-2020 # one file
```

It reads every `*.yml` in `server/curation/`. One file per paper; see any existing file for the
shape. Re-running is safe: sources, features and variants are found before they are created, and
an Evidence Item that already exists is skipped by the same duplicate rule the form applies.

Two things about the files matter more than the schema.

**The comment block at the top is not optional.** It says why the paper is in the atlas, what
the statement deliberately does not claim, and what still needs reading. That is the curation,
and it survives in the repository where the Evidence Item's description cannot carry it.

**Verify the PMID against PubMed before you write the file**, author, year and title. Three
entries in `CURATION_QUEUE.md` were misclassified by the review that found them. The paper is
the source; nothing else is.

In production the files live inside the image, so loading a new batch without a rebuild means
copying them in first — see `DEPLOY.md`.

Provenance is set per entry, or for a whole run:

```yaml
evidence:
  - tissue: liver
    origin: Agent Proposed
```

```
bin/rails era:curate AS=username ORIGIN="Agent Proposed"
```

`ORIGIN=` overrides the files. An entry with neither loads as `Unspecified` and prints a note;
that is accurate for a hand-written backlog and wrong for anything an agent drafted, so a batch
that came from an agent must be marked.

## Submitting and accepting

Everything you submit enters as **submitted** and is not yet part of the atlas. An **editor**
other than you accepts or rejects it, with a comment required to reject. The server does not
allow anyone — editor or admin — to accept their own submission.

Please do not work around this by holding two accounts. It is the only structural difference
between ERA and a wiki, and it is worth more than any individual entry.

## Data licence

Curated data is CC0. Curate as though someone will build on it without asking, because they
should be able to.
