# A directed statement by one Evidence Item about another.
#
# Directed because these are not symmetric claims. A 2026 paper replicating a 2020 one is a fact
# about the 2026 paper; the 2020 paper did not do anything. The reverse direction is still worth
# reading, which is what `inverse_relations` is for, but it is read, not stored.
class EvidenceItemRelation < ApplicationRecord
  belongs_to :source_evidence_item, class_name: "EvidenceItem"
  belongs_to :target_evidence_item, class_name: "EvidenceItem"

  enum :relation, Constants::EVIDENCE_RELATIONS

  validate :not_itself

  private
  def not_itself
    return unless source_evidence_item_id.present?
    if source_evidence_item_id == target_evidence_item_id
      errors.add :target_evidence_item_id, "An Evidence Item cannot be related to itself"
    end
  end
end
