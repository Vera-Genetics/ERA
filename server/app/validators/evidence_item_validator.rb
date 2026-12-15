class EvidenceItemValidator < ActiveModel::Validator
  def validate(record)
    validator = valid_types[record.evidence_type]

    if validator.blank?
      record.errors.add :evidence_type, "Invalid evidence type: #{record.evidence_type}"
      return
    end

    if !validator[:significance].include? record.significance
      record.errors.add :significance, "Not a valid clinical significance for #{record.evidence_type} evidence type: #{record.significance}. Valid values: #{validator[:significance].join(', ')}"
    end

    if !validator[:evidence_direction].include? record.evidence_direction
      record.errors.add :evidence_direction, "Not a valid evidence direction for #{record.evidence_type} evidence type: #{record.evidence_direction}. Valid values: #{validator[:evidence_direction].join(', ')}"
    end

    if validator[:disease] && !record.disease_id
      record.errors.add :disease_id, "Disease required for #{record.evidence_type} evidence type"
    elsif !validator[:disease] && record.disease_id
      record.errors.add :disease_id, "Disease cannot be set for #{record.evidence_type} evidence type"
    elsif validator[:disease] && record.disease&.deprecated
      record.errors.add :disease_id, "Disease is deprecated. Select a different term or - if the current term is a duplicate - delete and reenter it to switch to the non-deprecated one."
    end

    # Three states, not two. CIViC needs only "required" and "forbidden" because a therapy is
    # either the subject of the claim or irrelevant to it. ERA has a third case: most of its
    # evidence tests a construct nobody has named - "OSKM dox-inducible, cyclic" is a method, not
    # a product - but some of it will test a named clinical candidate, and when it does, the
    # name is the thing a reader most wants to follow. So therapies are allowed and never
    # demanded: requiring one would force a curator to invent a product name for a mouse
    # experiment, which is how an atlas starts lying.
    therapy_rule = validator[:therapy]
    if therapy_rule == :optional
      flag_deprecated_therapies(record) if record.therapy_ids.present?
    elsif therapy_rule
      if record.therapy_ids.blank?
        record.errors.add :therapy_ids, "Therapy required for #{record.evidence_type} evidence type"
      else
        flag_deprecated_therapies(record)
      end
    elsif record.therapy_ids.present?
      record.errors.add :therapy_ids, "Therapy cannot be set for #{record.evidence_type} evidence type"
    end

    if record.therapy_ids.size > 1 && !record.therapy_interaction_type
      record.errors.add :therapy_interaction_type, "Multiple therapies set but no therapy interaction type provided"
    end

    if record.therapy_ids.size < 2 && record.therapy_interaction_type
      record.errors.add :therapy_interaction_type, "Therapy interaction type cannot be set unless multiple therapies are specified."
    end

    validate_effect_size(record)

    # A clock is required on nothing, and allowed only on Molecular evidence.
    #
    # It used to be required on every Molecular item, with an "Unspecified" placeholder for
    # papers nobody had read yet. Then the papers were read, and the rule turned out to be
    # wrong: Browder 2022 reports reversal of age-associated differentially methylated regions
    # across four tissues and estimates no age at all, with no clock named anywhere in its full
    # text. "The methylation profile moved toward young" is a legitimate molecular claim and it
    # is not an age claim.
    #
    # A mandatory field with an escape hatch collects the escape hatch. All eight Molecular
    # items said "Unspecified", so the one thing ERA claimed as its distinguishing rigour
    # recorded nothing. An optional field that is genuinely empty says more than a required one
    # that is uniformly filled with a shrug: the gap is now visible instead of disguised.
    if record.evidence_type != "Molecular" && record.clock_id.present?
      record.errors.add :clock_id, "A clock can only be set on Molecular evidence. Record the molecular result as its own Evidence Item."
    end

    if record.molecular_profile.deprecated
      record.errors.add :molecular_profile_id, "Molecular Profile is deprecated."
    end

    if record.variant_origin == "Combined" && !record.molecular_profile.is_multi_variant?
      record.errors.add :variant_origin, "Combined variant origin can only apply when the Molecular Profile has multiple Variants."
    end

    if record.source.retraction_nature == "Retraction"
      record.errors.add :source_id, "Source has been marked as retracted by Retraction Watch."
    end

    if record.source.deprecated
      record.errors.add :source_id, "Source has been deprecated"
    end
  end

  # A number without a unit is not a measurement, and a confidence interval that does not
  # contain its own point estimate is a transcription error - both are cheap to catch here and
  # expensive to find later, when the only way to check is to reopen the paper.
  def validate_effect_size(record)
    if record.effect_size.present? && record.effect_unit.blank?
      record.errors.add :effect_unit, "An effect size needs a unit"
    end

    if record.effect_unit.present? && record.effect_size.blank?
      record.errors.add :effect_size, "A unit without an effect size says nothing; leave both blank instead"
    end

    low, high = record.effect_ci_low, record.effect_ci_high
    if low.present? ^ high.present?
      record.errors.add :effect_ci_low, "A confidence interval needs both bounds"
    elsif low.present? && high.present?
      if record.effect_size.blank?
        record.errors.add :effect_size, "A confidence interval needs the estimate it is around"
      elsif low > high
        record.errors.add :effect_ci_low, "Confidence interval is inverted: #{low} is above #{high}"
      elsif record.effect_size < low || record.effect_size > high
        record.errors.add :effect_size, "Effect size #{record.effect_size} falls outside its own confidence interval #{low}-#{high}"
      end
    end
  end

  def flag_deprecated_therapies(record)
    return if record.therapies.none? { |t| t.deprecated }
    record.errors.add :therapy_ids, "One or more Therapy is deprecated. Select a different term. The current term may have been added into CIViC twice on accident and has been deprecated. Switch to the non-deprecated term by deleting the current term from the Revise form and re-entering it."
  end

  def valid_types
    @valid_types ||= {
      "Predictive" => {
        significance: [ "Sensitivity/Response", "Resistance", "Adverse Response", "Reduced Sensitivity", "N/A" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: true,
        therapy: true,
      },
     "Diagnostic" => {
        significance: [ "Positive", "Negative" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: true,
        therapy: false,
      },
     "Prognostic" => {
        significance: [ "Better Outcome", "Poor Outcome", "N/A" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: true,
        therapy: false,
      },
     "Predisposing" => {
        significance: [ "Predisposition", "Protectiveness" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: true,
        therapy: false,
      },
     "Oncogenic" => {
        significance: [ "Oncogenicity", "Protectiveness" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: true,
        therapy: false,
      },
     "Functional" => {
        significance: [ "Gain of Function", "Loss of Function", "Unaltered Function", "Neomorphic", "Dominant Negative", "Unknown" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: false,
        therapy: false,
      },
      # --- ERA ------------------------------------------------------------------------------
      # None of the four requires a disease. Ageing is not a disease in the Disease Ontology,
      # and demanding one would force every curator to invent a term.
      "Longevity" => {
        significance: [ "Extended Lifespan", "Shortened Lifespan", "No Change" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: false,
        therapy: :optional,
      },
      "Physiology" => {
        significance: [ "Improved Function", "Impaired Function", "No Change" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: false,
        therapy: :optional,
      },
      "Molecular" => {
        significance: [ "Younger Profile", "Older Profile", "No Change" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: false,
        therapy: :optional,
      },
      "Safety" => {
        significance: [ "Tumorigenic", "Toxic", "Lethal", "No Adverse Effect" ],
        evidence_direction: [ "Supports", "Does Not Support" ],
        disease: false,
        therapy: :optional,
      },
    }
  end
end
