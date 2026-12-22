# Glossary

ERA sits between two vocabularies. A biologist does not know CIViC's entity names, and a
developer does not know the biology. This page is for both. [CURATION.md](CURATION.md) has the
rules; this only says what the words mean.

## The biology

**Partial reprogramming.** Switching on reprogramming factors in a cell briefly enough that it
resets some age-associated marks without losing its identity. Full reprogramming turns a cell
into a stem cell. Partial reprogramming tries to stop well before that.

**Yamanaka factors, OSKM.** The four transcription factors Oct4, Sox2, Klf4 and c-Myc. Expressed
long enough together, they turn an adult cell into an induced pluripotent stem cell.

**OSK.** The same set without c-Myc, an oncogene, left out to lower the cancer risk. Lu 2020 used
OSK; most of the papers in ERA so far still use all four.

**Chemical reprogramming.** The same goal reached with a cocktail of small molecules instead of
genes, for example the seven-compound `7c`.

**Epigenome.** The chemical marks on DNA and on the proteins that package it, which decide which
genes a cell uses. Methylation of DNA is the mark most studied here.

**Epigenetic clock.** A statistical model that predicts age from DNA methylation (or, for some,
from gene expression). "Epigenetic age younger than chronological age" is the field's most common
claim and, because clocks disagree with each other, one of its least reliable.

**Platform.** The technology used to read methylation: `450K`, `EPIC`, `EPICv2` (arrays) or
`RRBS` (sequencing). The same clock read on two platforms gives different answers, so ERA records
both.

**Modality.** What a clock reads: DNA methylation, transcriptome, and so on. Ages from different
modalities are different numbers and must not be compared.

**Regime.** How the factors are delivered and switched on: the vehicle (for example AAV, a
harmless virus used to carry genes; mRNA in a lipid nanoparticle), and whether expression is
cyclic or continuous, for how long and at what dose. Many mice carry the factors under a
doxycycline switch ("dox-inducible"), so they are expressed only while the drug is given.

**Teratoma.** A tumour made of mixed tissue types. It is the signature failure of reprogramming
that goes too far, and the reason Safety is an evidence type.

**Progeroid.** A model of accelerated ageing, such as the LAKI (`LmnaG609G`) mouse. A result in a
progeroid animal is not a result in a normally aged one, which is why ERA records `age_group`.

## ERA's data model

The entity names are CIViC's, kept so ERA can keep merging upstream changes. They mean something
else here.

**Feature.** The intervention: `OSK`, `OSKM`, a chemical cocktail. In CIViC, a gene.

**Variant.** The concrete regime of that intervention, such as "AAV2 intravitreal, continuous dox
induction". In CIViC, a mutation. Kept apart from the Feature because the same factors given
cyclically or continuously can mean the difference between rejuvenation and death.

**Molecular Profile.** One or more Variants combined with AND, OR and NOT. Evidence attaches to a
Molecular Profile, not directly to a Variant.

**Evidence Item (EID).** One claim, from one paper, about one tissue in one state. The unit of
the atlas. `EID12` is its identifier on the site.

**Source.** The paper an Evidence Item comes from, by PubMed ID.

**Assertion.** CIViC's summary of many Evidence Items into one clinical statement. Inherited, not
yet used by ERA.

**Clock (record).** The model, version and platform an Evidence Item's age estimate was read
with. Optional; empty means the paper estimated no age.

**Therapy.** A named clinical candidate, when a study administered one, such as `ER-100`.
Optional. **Disease** is not used: ageing is not a Disease Ontology term.

### Fields on an Evidence Item

**Evidence type.** What kind of outcome: Longevity, Physiology, Molecular or Safety.

**Significance.** What the item claims within its type, for example Extended Lifespan, Younger
Profile, Tumorigenic, or No Change.

**Direction.** Whether the paper supports or does not support that claim.

**Level (A–E).** What was actually measured, from a human trial with a functional endpoint (A) to
inference from modelling or reviews (E).

**Rating (1–5 stars).** How well the paper's data support the claim.

**Causal test.** How hard causality was tested: Rescue, Dose Response, Single Factor Dropout,
Independent Replication, or None.

**Age group.** The state of the animals or cells: Young, Aged, Progeroid, Injury, Mixed, N/A.

**Curation origin.** Who drafted the statement: `Human`, `Agent Assisted`, `Agent Proposed`, or
`Unspecified` for items older than the field.

**Relation.** A directed statement by one Evidence Item about another: Replicates, Contradicts,
Supersedes.

## People and process

**Curator.** Anyone who proposes evidence, through a pull request on a YAML file or through the
site.

**Editor.** A curator who may also accept or reject evidence. No one, editor or admin, can
accept their own.

**Submitted / Accepted / Rejected.** The states of an Evidence Item. Submitted items are visible
but not yet part of the atlas.

**Revision.** A proposed change to an existing item, accepted or rejected by an editor field by
field.

**Flag.** A note asking an editor to look at an item.

**Curation file.** One YAML file per paper in `server/curation/`. It owns the content; the
database owns the review.
