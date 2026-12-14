# Which result confirms which, and which contradicts which.
#
# ERA already records `causal_test: Independent Replication` as something a study can be, and
# there has never been anywhere to say *what* it replicated. The label points at nothing. The
# consequence shows up one level higher: evidence level A means "validated - replicated in an
# independent laboratory", and we cannot award it to anything, because the database does not know
# what has been replicated. Thirty-three items sit at C and nine at D, and the top of the ladder
# is unreachable by construction.
#
# This is also the question the field most needs asked out loud. Partial reprogramming is a young
# literature with a small number of laboratories in it, and "how much of this has anyone else
# reproduced?" is not a rhetorical question - with forty-two items the honest answer may well be
# "almost none", and that is worth being able to see rather than infer.
class CreateEvidenceItemRelations < ActiveRecord::Migration[8.1]
  def change
    create_table :evidence_item_relations do |t|
      t.references :source_evidence_item, null: false, foreign_key: { to_table: :evidence_items }
      t.references :target_evidence_item, null: false, foreign_key: { to_table: :evidence_items }
      t.integer :relation, null: false
      t.text :note
      t.timestamps
    end

    add_index :evidence_item_relations,
      [ :source_evidence_item_id, :target_evidence_item_id, :relation ],
      unique: true,
      name: "index_evidence_item_relations_uniqueness"
    add_index :evidence_item_relations, :relation
  end
end
