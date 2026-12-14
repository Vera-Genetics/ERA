# Lets ERA show a therapy it is tracking before any evidence exists for it.
#
# ER-100 is the first partial reprogramming therapy given to humans, in Phase 1 as NCT07290244.
# Its results have been reported by the company and not published, so ERA - which cites PubMed
# and ASCO - has no source and therefore no Evidence Item. Under CIViC's browse view that makes
# the therapy invisible, and "the first clinical candidate in this field has no published
# evidence" becomes indistinguishable from "we forgot to add it".
#
# tracked is an opt-in rather than a relaxation, because the therapies table holds CIViC's full
# NCIt dictionary: twelve thousand oncology agents that would otherwise flood the page.
class AddTrackedToTherapies < ActiveRecord::Migration[8.1]
  def change
    add_column :therapies, :tracked, :boolean, default: false, null: false
    add_index :therapies, :tracked

    update_view :therapy_browse_table_rows,
      version: 2,
      revert_to_version: 1,
      materialized: true
  end
end
