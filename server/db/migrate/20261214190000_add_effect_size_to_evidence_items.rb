# How much, not just which way.
#
# CIViC's vocabulary is categorical because in oncology "sensitive to this drug" is the whole
# claim. Ageing is not like that. A clock that moves three months and a clock that moves eighteen
# are currently the same row in ERA, and the single most obvious question in this field - how much
# younger? - cannot be answered by a query, only by reading forty-two English sentences.
#
# This has to exist before the atlas is large. Nobody is going to re-read three hundred papers to
# extract numbers that were in front of us when we curated them.
#
# Nullable on purpose. Plenty of papers report "significantly improved" and no number, and an
# atlas that demands one would get invented ones. A missing magnitude is a fact about the paper.
class AddEffectSizeToEvidenceItems < ActiveRecord::Migration[8.1]
  def change
    add_column :evidence_items, :effect_size, :decimal, precision: 12, scale: 4
    add_column :evidence_items, :effect_unit, :integer
    add_column :evidence_items, :effect_ci_low, :decimal, precision: 12, scale: 4
    add_column :evidence_items, :effect_ci_high, :decimal, precision: 12, scale: 4

    add_index :evidence_items, :effect_unit
  end
end
