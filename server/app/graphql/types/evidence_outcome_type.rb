module Types
  class EvidenceOutcomeType < Types::BaseEnum
    description "Whether a result says the intervention helped or did harm. No Change is neither."

    value "POSITIVE", description: "A benefit, or a safety study that found no harm."
    value "NEGATIVE", description: "A harm: shorter life, impaired function, an older profile, tumours, toxicity or death."
  end
end
