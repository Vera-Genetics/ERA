# Epigenetic clocks as records rather than as free text.
#
# CURATION.md already requires that a clock be named with model, version and platform -
# "Horvath2013 (450K)", not "epigenetic age" - because validated laboratories disagree on the
# same sample and an atlas that blurs the model inherits that disagreement. A string field
# cannot enforce it and a Phenotype cannot hold it: Phenotypes are HPO terms, and HPO has no
# concept of a methylation clock.
#
# A table also makes the single-clock rule checkable rather than merely written down: once every
# Molecular Evidence Item points at a clock, "this claim rests on one model" is a query.
class CreateClocks < ActiveRecord::Migration[8.1]
  def change
    create_table :clocks do |t|
      t.string :name, null: false
      t.string :version
      t.string :platform
      t.string :species
      t.text :description
      t.string :url
      t.timestamps
    end

    # Two clocks with the same name differ by version or platform, and the pair matters: the
    # same model read on 450K and on EPICv2 does not give the same answer.
    add_index :clocks, [ :name, :version, :platform ], unique: true
    add_index :clocks, :species

    add_reference :evidence_items, :clock, foreign_key: true, null: true
  end
end
