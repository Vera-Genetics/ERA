# ERA curation queue — in vivo partial reprogramming

Candidate papers for curation, in the order we mean to work through them.

Found via Paine, Nguyen & Ocampo 2024, *Aging Cell* 23:e14039 (PMID 38040663). **All PMIDs below
were verified against PubMed on 2026-12-14**: author, year and title match. The review is a good
way to find the papers and a bad way to classify them — **three times** its framing contradicted
the paper's own abstract: Browder, Doeser, and Chondronasiou 2022, listed as a null result when
it reports methylome, transcriptome and metabolome reversion in four tissues. Read the paper,
not the review.

Later batches were found by querying PubMed directly rather than by following a review, which is
the method to prefer from here on.

## How big is this field

Measured on 2026-12-14, not estimated:

| Scope | Papers |
|---|---|
| `("partial reprogramming" OR "transient reprogramming" OR "in vivo reprogramming" OR "Yamanaka factors" OR OSKM OR OSK) AND (aging OR ageing OR rejuvenation OR lifespan OR regeneration OR epigenetic)` | 419 |
| …excluding reviews | 267 |
| …and mentioning an animal or in vivo work | **176** |
| …published in the last five years | 106 |
| Chemical reprogramming, primary research (partly overlapping) | 125 |

**176 is the curatable field.** At the ratio this atlas actually runs at — 1.9 Evidence Items
per source — that is roughly 330 Evidence Items, about 400 counting the chemical cocktails.

Two larger numbers are traps. *Epigenetic clock* returns 1,156 papers, but clocks are modelled
here as entities, not evidence, and `bin/rails era:clocks` already seeds thirteen. *Alternative
factor sets* (Glis1, Esrrb, Zscan4, miR-302, Nanog) returns 1,121, but nearly all of it is iPSC
work in a dish; perhaps twenty to thirty are in vivo rejuvenation.

The consequence worth planning around: finding papers is not the bottleneck and neither is
writing them. **Every one of those ~400 items needs an editor who is not its submitter.** At two
minutes each that is thirteen hours of one person's attention, and it is the only part of this
that does not parallelise by working harder.

## How these become Evidence Items

One paper is not one Evidence Item. Ocampo 2016 reports whole organism, muscle, pancreas and
skin: four items. Lu 2020 reports aged retina and crushed optic nerve: two. `tissue` and
`age_group` take part in duplicate detection precisely so this works.

Naming, following EID1: **Feature** is the factor set (Factor `OSKM`, `OSK`, a named small-molecule
cocktail); **Variant** is the delivery and the regimen (`dox-inducible cyclic 2d on/5d off`,
`AAV2 intravitreal, continuous dox induction`).

## Tier 1 — lifespan endpoints

1. **Ocampo 2016**, *Cell*. PMID 27984723. 4F dox cyclic 2d/5d from 2 months, homozygous LAKI.
   +33% median, +18% maximum. Also muscle (Pax7), pancreas (islets, glucose tolerance), skin.
   → EID1 curated (whole organism). Three more items to add. Read the survival figure for the
   exact percentages.
2. **Alle 2022**, *Aging Cell* 21:e13714. PMID 36251933. Three regimens. Homozygous LAKI cyclic
   and low-dose continuous both gained; continuous was not harmful here. **Negative inside the
   same paper**: a single 2.5-week burst changed nothing in heterozygous LAKI or in wild type.
3. **Macip 2024**, *Cellular Reprogramming*. PMID 38381405. Published, not a preprint as the
   earlier draft of this file said. OSK systemic AAV9 from 124 weeks; +109% remaining median.

## Tier 2 — organ function, no lifespan endpoint

4. **Lu 2020**, *Nature*. PMID 33268865. OSK AAV2 intravitreal. Youthful methylation restored in
   retinal ganglion cells, axon regeneration after optic nerve crush, vision restored in aged
   mice and in glaucoma. Requires TET1 and TET2 — the best causal test in the field so far.
   Two items: `retina` / Aged, and `retina` / Injury.
5. **Chen 2021**, *Science* 373:1537. PMID 34554778. OSKM cardiomyocyte-specific, 1 week, MI model.
6. **Hishida 2022**, *Cell Reports*. PMID 35476977. 4F liver-specific; survival after lethal APAP.
7. **Seo 2016**, *Mol Ther*. PMID 27455881. 4F in situ, cerebral ischaemia; motor function.
8. **Rodriguez-Matellan 2020**, *Stem Cell Reports*. PMID 33096049. 4F four months, dentate gyrus.
9. **Wang 2021**, *Nat Commun*. PMID 34035273. Myofiber-specific 4F promotes muscle regeneration.
   **Negative inside**: no benefit in the satellite-cell-specific model. Two items.
10. **Guo 2018**, *npj Regen Med*. PMID 30210809. Alveolar type II, bleomycin. The review classes
    it ex vivo — check before curating.
11. **Cheng 2022**, *Aging Cell* 21:e13577. PMID 35266272. Intervertebral disc. The review
    contradicts itself on in vitro vs in vivo — check.

## Tier 3 — harm

12. **Parras 2023**, *Nat Aging*. PMID 38012287. Premature death linked to hepatic and intestinal
    failure. Not discussed in the review's body; read the paper.
13. **Abad 2013**, *Nature* 502:340. PMID 24025773. Teratomas across multiple organs, dysplasia.
14. **Ohnishi 2014**, *Cell*. PMID 24529372. Cancer after premature termination of reprogramming.

## Tier 4 — null results

15. **de Lazaro 2019**, *Mol Ther* 27:59. PMID 30470628. 4F naked plasmid in situ, young mice.
    Tetanic force increase not significant.
16. **Chondronasiou 2022**, *Aging Cell* 21:e13578. PMID 35235716. 4F low-dose 1-week burst, 55wk
    wild type. Senescence and genomic instability not improved.
17. **Marion 2017**, *Stem Cell Reports*. PMID 28162998. Telomere attrition not improved.

## Needs the full text before it can be classified

- **Browder 2022**, *Nat Aging* 2:243. PMID 37118377. The review puts this among the negatives.
  Its own abstract is mostly positive: rejuvenation in kidney and skin, epigenetic clock
  reverted, "partial reprogramming protocols can be designed to be safe and effective", longer
  regimens better than short ones. The per-tissue nulls are real but are details inside a paper
  whose headline is positive. Several items, and the direction differs between them.
- **Doeser 2018**, *Stem Cells* 36:1216. PMID 29761584. The review says wound closure decelerated.
  The paper's own title is "Reduction of Fibrosis and Scar Formation by Partial Reprogramming
  In Vivo" — a positive result. Both can be true; the direction of the Evidence Item is not.

## Tier 5 — chemical reprogramming (in scope, its own Feature)

18. **Huang 2018**, *Cell Research*. PMID 29670223. Small molecules, heart regeneration.
19. **Tang & Cheng 2017**, *Protein & Cell*. PMID 28190217. Small-molecule cocktail, acute liver
    injury.
20. 2025 bioRxiv 10.1101/2025.06.25.661123. 7c in UM-HET3 mice. Lipid droplet accumulation; the
    authors conclude there is no younger expression profile without toxicity. **Unverified
    preprint** — not checked against PubMed, which does not index bioRxiv.

## Ex vivo and in vitro — curate separately or leave out

Sarkar 2020 (OSKMLN modRNA, ex vivo satellite cells, then transplanted); Manukyan & Singh 2014;
Olova 2019; Gill 2022; Roux 2022. Yang 2023 (ICE mouse, OSK AAV) reports a clock reversal of up
to 57% but in MEFs; its in vivo status is unclear and the review gives no DOI.

## Known gaps

- No independent replication of Lu 2020 found. Worth saying so out loud once ERA has enough
  evidence to make the absence visible.
- Human data: **ER-100** (Life Biosciences), OSK in an AAV delivered by a single intravitreal
  injection with expression induced by systemic doxycycline, is in a Phase 1 open-label trial,
  **NCT07290244**, in open-angle glaucoma and NAION. It is the clinical translation of Lu 2020,
  which is already EID5, EID6 and EID9 here — and our Variant name for those, *OSK AAV2
  intravitreal, continuous dox*, describes ER-100's mechanism without having meant to.

  Interim data announced by the company report a low dose well tolerated in three glaucoma
  participants through day 56. **That is a press release, not a paper, and nothing in this atlas
  comes from a press release.** Register the therapy and the trial, which are verifiable facts;
  wait for a publication before curating a level A or B Evidence Item from it.

  Levels A and B are both empty. They were built for this.
