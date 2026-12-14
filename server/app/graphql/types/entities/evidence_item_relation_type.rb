module Types
  module Entities
    class EvidenceItemRelationType < Types::BaseObject
      field :id, Int, null: false
      field :relation, Types::EvidenceRelationType, null: false,
        description: "What the source item says about the target."
      field :source_evidence_item, Types::Entities::EvidenceItemType, null: false,
        description: "The item making the statement - the later paper, in a replication."
      field :target_evidence_item, Types::Entities::EvidenceItemType, null: false,
        description: "The item being spoken about."
      field :note, String, null: true,
        description: "Why this counts as a replication rather than a similar result: which measurement, which model, which group."
    end
  end
end
