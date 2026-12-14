module Types::Entities
  class EvidenceItemType < Types::BaseObject
    implements Types::Interfaces::Commentable
    implements Types::Interfaces::Flaggable
    implements Types::Interfaces::WithRevisions
    implements Types::Interfaces::EventSubject
    implements Types::Interfaces::EventOriginObject
    implements Types::Interfaces::WithDescription

    field :id, Int, null: false
    field :name, String, null: false
    field :molecular_profile, Types::Entities::MolecularProfileType, null: false
    field :significance, Types::EvidenceSignificanceType, null: false
    field :disease, Types::Entities::DiseaseType, null: true
    field :therapies, [ Types::Entities::TherapyType ], null: false
    field :therapy_interaction_type, Types::TherapyInteractionType, null: true
    field :evidence_direction, Types::EvidenceDirectionType, null: false
    field :evidence_level, Types::EvidenceLevelType, null: false
    field :evidence_rating, Int, null: true,
      validates: { inclusion: { in: [ 1, 2, 3, 4, 5 ], allow_blank: true } }
    field :evidence_type, Types::EvidenceTypeType, null: false
    # ERA's own axis - nullable so the inherited data model and existing clients are unaffected.
    field :species, String, null: true,
      description: "NCBI Taxonomy scientific name of the organism the intervention acted on."
    field :tissue, String, null: true,
      description: "UBERON label for the tissue or cell type, or \"whole organism\"."
    field :age_group, Types::AgeGroupType, null: true,
      description: "Age or state of the system: young, aged, progeroid, injury."
    field :causal_test, Types::CausalTestType, null: true,
      description: "Causal test the study performed, if any - rescue, dose response, factor dropout, replication."
    field :curation_origin, Types::CurationOriginType, null: false,
      description: "Where this statement came from: a person, a person with machine help, or a model proposing from the literature. Recorded at submission; it is not evidence about the underlying study, only about how this row was written."
    field :relations, [ Types::Entities::EvidenceItemRelationType ], null: false,
      description: "What this item says about other evidence: what it replicates, contradicts or supersedes."
    field :inverse_relations, [ Types::Entities::EvidenceItemRelationType ], null: false,
      description: "What other evidence says about this item. An empty list here is itself a finding: nobody has replicated it."
    field :replication_count, Int, null: false,
      description: "How many other Evidence Items independently replicate this one. Zero for most of this literature."

    field :effect_size, Float, null: true,
      description: "How large the effect was, in effectUnit. Null when the paper reported a direction and no number, which is common and is itself worth knowing."
    field :effect_unit, Types::EffectUnitType, null: true,
      description: "The unit effectSize is measured in. Always present when effectSize is."
    field :effect_ci_low, Float, null: true,
      description: "Lower bound of the reported confidence interval, in the same unit."
    field :effect_ci_high, Float, null: true,
      description: "Upper bound of the reported confidence interval, in the same unit."
    field :clock, Types::Entities::ClockType, null: true,
      description: "For Molecular evidence, the ageing clock the claim rests on. Null on every other evidence type."
    field :phenotypes, [ Types::Entities::PhenotypeType ], null: false
    field :source, Types::Entities::SourceType, null: false
    field :status, Types::EvidenceStatusType, null: false
    field :variant_hgvs, String, null: false
    field :variant_origin, Types::VariantOriginType, null: false
    field :submission_event, Types::Entities::EventType, null: false
    field :submission_activity, Types::Activities::SubmitEvidenceItemActivityType, null: false
    field :acceptance_event, Types::Entities::EventType, null: true
    field :rejection_event, Types::Entities::EventType, null: true
    field :assertions, [ Types::Entities::AssertionType ], null: false

    def replication_count
      object.inverse_relations.count { |r| r.relation == "Replicates" }
    end

    def disease
      Loaders::RecordLoader.for(Disease).load(object.disease_id)
    end

    def therapies
      Loaders::AssociationLoader.for(EvidenceItem, :therapies).load(object)
    end

    def evidence_rating
      object.rating
    end

    def molecular_profile
      Loaders::RecordLoader.for(MolecularProfile).load(object.molecular_profile_id)
    end

    def phenotypes
      Loaders::AssociationLoader.for(EvidenceItem, :phenotypes).load(object)
    end

    def source
      Loaders::RecordLoader.for(Source).load(object.source_id)
    end

    def assertions
      Loaders::AssociationLoader.for(EvidenceItem, :assertions).load(object)
    end

    def submission_event
      Loaders::AssociationLoader.for(EvidenceItem, :submission_event).load(object)
    end

    def submission_activity
      Loaders::AssociationLoader.for(EvidenceItem, :submission_activity).load(object)
    end

    def acceptance_event
      Loaders::AssociationLoader.for(EvidenceItem, :acceptance_event).load(object)
    end

    def rejection_event
      Loaders::AssociationLoader.for(EvidenceItem, :rejection_event).load(object)
    end
  end
end
