module Types
  class EvidenceTypeType < Types::BaseEnum
    value "DIAGNOSTIC", value: "Diagnostic"
    value "PROGNOSTIC", value: "Prognostic"
    value "PREDICTIVE", value: "Predictive"
    value "PREDISPOSING", value: "Predisposing"
    value "FUNCTIONAL", value: "Functional"
    value "ONCOGENIC", value: "Oncogenic"
    value "LONGEVITY", value: "Longevity"
    value "PHYSIOLOGY", value: "Physiology"
    value "MOLECULAR", value: "Molecular"
    value "SAFETY", value: "Safety"
  end
end
