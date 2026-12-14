# Evidence relations

What confirms what, and what contradicts what. Loaded by `bin/rails era:relate`.

```yaml
relations:
  - relation: Replicates
    from: { pmid: "42360485", tissue: hindlimb, type: Physiology }
    to:   { pmid: "31130381", tissue: skeletal muscle, type: Physiology }
    note: >-
      Optional. Say what makes this a replication rather than a similar result:
      which measurement, in which model, by which independent group.
```

Each side is resolved by PubMed ID, tissue and evidence type, not by EID. EIDs are assigned in
load order, so a database rebuilt from scratch would renumber and every relation would quietly
point somewhere else. The three-part key survives that.

Both sides must resolve to exactly one Evidence Item. If a paper contributed two items in the
same tissue and type, the task refuses rather than guessing, and the fix is to make the claim
more specific — usually by splitting the evidence, which was the right thing to do anyway.

## The three relations

**Replicates** — a different laboratory reproduced the finding. This is the one that matters
most, and it is the only route to evidence level A. Do not use it for the same group repeating
its own experiment: that is a larger n, not a replication.

**Contradicts** — tested the same thing and got the opposite result. This is not a null result.
A study that found no change has its own significance (`No Change`) and contradicts nothing; a
study that found harm where another found benefit contradicts it.

**Supersedes** — the same work at a later stage, almost always a publication superseding its own
preprint. Curate the published version and mark the preprint superseded rather than deleting it,
so that a citation to the preprint still lands somewhere.

## Why this is empty

Nothing is claimed here yet. Asserting that one paper replicates another means having both open
and checking that the measurement, the model and the group are what the claim says — not
inferring it from two abstracts that sound alike. The mechanism exists so that the next curation
pass can record it; filling it in from memory would be exactly the kind of confident error this
atlas is built to catch.
