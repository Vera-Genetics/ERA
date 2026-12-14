module Types
  class EvidenceRelationType < Types::BaseEnum
    value "REPLICATES", value: "Replicates",
      description: "Independently reproduces the other item's finding. Different laboratory, same claim."
    value "CONTRADICTS", value: "Contradicts",
      description: "Tested the same thing and found the opposite. Not the same as a null result, which is a significance of its own."
    value "SUPERSEDES", value: "Supersedes",
      description: "The same work at a later stage, typically a publication superseding its preprint."
  end
end
