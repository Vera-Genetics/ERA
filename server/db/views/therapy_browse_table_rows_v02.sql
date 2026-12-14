-- ERA tracks named clinical candidates that have no published evidence yet, and the whole point
-- of tracking them is to be able to see that the evidence is missing. CIViC's version of this
-- view inner-joins through evidence_items, so a therapy with nothing attached simply does not
-- exist as far as the browse page is concerned - sensible there, where a drug with no evidence
-- is a data-entry mistake, and wrong here, where it is the state of the field.
--
-- The therapies table carries CIViC's full NCIt dictionary, twelve thousand entries deep, so
-- "show therapies with no evidence" cannot mean all of them. therapies.tracked is the opt-in:
-- set by era:clinical for the handful ERA follows, false for the dictionary.
SELECT therapies.id,
  therapies.name,
  therapies.deprecated,
  therapies.ncit_id,
  COUNT(DISTINCT(assertions.id)) as assertion_count,
  COUNT(DISTINCT(evidence_items.id)) as evidence_count,
  array_agg(distinct(therapy_aliases.name) order by therapy_aliases.name) as alias_names
FROM therapies
LEFT OUTER JOIN evidence_items_therapies ON evidence_items_therapies.therapy_id = therapies.id
LEFT OUTER JOIN evidence_items on evidence_items_therapies.evidence_item_id = evidence_items.id
LEFT OUTER JOIN assertions_evidence_items on assertions_evidence_items.evidence_item_id = evidence_items.id
LEFT OUTER JOIN assertions on assertions_evidence_items.assertion_id = assertions.id
LEFT OUTER JOIN therapies_therapy_aliases ON therapies_therapy_aliases.therapy_id = therapies.id
LEFT OUTER JOIN therapy_aliases ON therapy_aliases.id = therapies_therapy_aliases.therapy_alias_id
WHERE (evidence_items.id IS NULL OR evidence_items.status != 'rejected' OR assertions.status != 'rejected')
AND therapies.deprecated = false
GROUP BY therapies.id, therapies.name, therapies.deprecated, therapies.ncit_id, therapies.tracked
HAVING (COUNT(evidence_items.id) > 0 OR COUNT(assertions.id) > 0 OR therapies.tracked)
ORDER BY evidence_count DESC, therapies.id ASC
