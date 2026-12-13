module Types
  class CausalTestType < Types::BaseEnum
    value "RESCUE", value: "Rescue"
    value "DOSE_RESPONSE", value: "Dose Response"
    value "SINGLE_FACTOR_DROPOUT", value: "Single Factor Dropout"
    value "INDEPENDENT_REPLICATION", value: "Independent Replication"
    value "NONE", value: "None"
  end
end
