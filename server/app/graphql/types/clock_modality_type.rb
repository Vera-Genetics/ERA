module Types
  class ClockModalityType < Types::BaseEnum
    value "DNA_METHYLATION", value: "DNA Methylation",
      description: "An age estimate read from CpG methylation. What 'epigenetic clock' usually means."
    value "TRANSCRIPTOMIC", value: "Transcriptomic",
      description: "An age estimate read from gene expression. Not comparable to a methylation age on the same sample."
    value "PROTEOMIC", value: "Proteomic",
      description: "An age estimate read from protein abundance."
    value "COMPOSITE", value: "Composite",
      description: "Combines more than one kind of measurement."
  end
end
