# Curating for ERA

ERA is a fork of [CIViC](https://civicdb.org), which catalogues the clinical interpretation of
variants in cancer. The machinery we inherit — the entity graph, the submitted/accepted
moderation, the revision history — is exactly what a field full of private money and hype needs.
What changes is the question being asked.

CIViC asks *what does this tumour have?* ERA asks *what was done to this cell, where, and was it
shown to be causal?*

This document is how that question gets asked consistently. Read it before curating.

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
| Disease | The indication, when there is one (glaucoma, NAION, Hutchinson-Gilford progeria) |
| Therapy | The delivery agent or co-treatment (AAV serotype, doxycycline, an LNP formulation) |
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

For the same reason, a clock is a **record**, not a sentence. Every `Molecular` Evidence Item
points at a clock with a model, a version and a platform — `Horvath multi-tissue 2013 (450K)`,
`GrimAge2 2022 (EPIC)` — and the server refuses a Molecular item without one. The platform is
not decoration: the same model read on 450K and on EPICv2 does not agree with itself.

Where the training cohort or sex-stratification matters to the claim, say so in the description.

If the paper used a clock but you have not read its methods, cite **`Unspecified`**. That is not
a loophole, it is the point: `Molecular` evidence whose clock is `Unspecified` is a query, and
that query is the curation to-do list. Inventing a plausible model would hide the same gap and
look finished.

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

## Submitting and accepting

Everything you submit enters as **submitted** and is not yet part of the atlas. An **editor**
other than you accepts or rejects it, with a comment required to reject. The server does not
allow anyone — editor or admin — to accept their own submission.

Please do not work around this by holding two accounts. It is the only structural difference
between ERA and a wiki, and it is worth more than any individual entry.

## Data licence

Curated data is CC0. Curate as though someone will build on it without asking, because they
should be able to.
