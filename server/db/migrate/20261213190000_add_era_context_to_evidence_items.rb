# ERA's own axis on top of CIViC's schema.
#
# CIViC asks "what does this tumour have?"; ERA asks "what was done to this cell, where, and was
# it shown to be causal?". Four columns carry that, so the entity graph (Feature/Variant/
# MolecularProfile/EvidenceItem/Assertion) stays exactly as upstream and keeps merging cleanly.
#
# species/tissue are plain strings, not foreign keys: the vocabulary (NCBI Taxonomy, UBERON) is
# settled by CURATION.md long before it is worth another ontology mirror. Both are indexed because
# "human only" and "in vivo mammal" are the filters readers reach for first.
class AddEraContextToEvidenceItems < ActiveRecord::Migration[8.1]
  def change
    add_column :evidence_items, :species, :string
    add_column :evidence_items, :tissue, :string
    add_column :evidence_items, :age_group, :integer
    add_column :evidence_items, :causal_test, :integer

    add_index :evidence_items, :species
    add_index :evidence_items, :tissue
    add_index :evidence_items, :age_group
    add_index :evidence_items, :causal_test
  end
end
