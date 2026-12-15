module Types::Entities
  class ClockType < Types::BaseObject
    description "An epigenetic or transcriptomic ageing clock, identified by model, version and platform."

    field :id, Int, null: false
    field :name, String, null: false
    field :version, String, null: true
    field :platform, String, null: true,
      description: "The assay the model was trained or read on. The same model on 450K and on EPICv2 does not give the same answer."
    field :species, String, null: true
    field :modality, Types::ClockModalityType, null: true,
      description: "Methylation, transcriptomic, proteomic or composite. Ages from different modalities are not comparable."
    field :description, String, null: true
    field :url, String, null: true
    field :display_name, String, null: false,
      description: "Model, version and platform together, as CURATION.md asks curators to cite a clock."
    field :link, String, null: false,
      description: "Path to this clock's page."
    field :evidence_item_count, Int, null: false

    def evidence_item_count
      object.evidence_items.size
    end
  end
end
