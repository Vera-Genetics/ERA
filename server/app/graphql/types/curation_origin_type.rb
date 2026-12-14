module Types
  class CurationOriginType < Types::BaseEnum
    value "UNSPECIFIED", value: "Unspecified",
      description: "Curated before ERA recorded provenance. Not a claim that a human wrote it."
    value "HUMAN", value: "Human",
      description: "A person read the source and wrote the statement."
    value "AGENT_ASSISTED", value: "Agent Assisted",
      description: "A person read the source and wrote the statement with machine help."
    value "AGENT_PROPOSED", value: "Agent Proposed",
      description: "A model drafted the statement from the literature. A human reviewed it before submission, but may not have read the full text."
  end
end
