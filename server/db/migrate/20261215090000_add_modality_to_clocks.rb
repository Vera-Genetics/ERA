# What kind of measurement a clock is.
#
# `clocks` was built assuming DNA methylation, because that is what "epigenetic clock" means in
# conversation. Reading the four papers behind ERA's Molecular evidence broke the assumption: the
# 2026 chemical reprogramming study reports no methylation age at all. It reports transcriptomic
# age, from Bayesian ridge multi-tissue transcriptomic clocks of chronological age and expected
# mortality. That is a different measurement on a different assay, and filing it next to a
# methylation clock with no distinguishing field invites exactly the comparison that cannot be
# made.
class AddModalityToClocks < ActiveRecord::Migration[8.1]
  def change
    add_column :clocks, :modality, :integer
    add_index :clocks, :modality
  end
end
