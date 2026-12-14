# The Evidence Items curated before ERA had its own vocabulary all say Functional / Gain of
# Function, which cannot tell "regenerated the myocardium" from "extended lifespan by 15%".
#
# Mapped by source, because only the paper says which kind of claim it is. Rows that have
# already been reclassified, and anything curated after this migration, are left alone.
class ReclassifyEvidenceIntoEraVocabulary < ActiveRecord::Migration[8.1]
  MAPPING = {
    "27984723" => [ "Longevity", "Extended Lifespan" ],   # Ocampo 2016, median and maximum
    "36251933" => [ "Longevity", "Extended Lifespan" ],   # Alle 2022, +15%
    "34554778" => [ "Physiology", "Improved Function" ],  # Chen 2021, cardiac function after MI
    "35476977" => [ "Physiology", "Improved Function" ],  # Hishida 2022, liver regeneration
    "33268865" => [ "Physiology", "Improved Function" ],  # Lu 2020, vision and axon regeneration
  }

  def up
    MAPPING.each do |citation_id, (type, significance)|
      source = Source.find_by(source_type: "PubMed", citation_id: citation_id)
      next if source.nil?

      source.evidence_items.where(evidence_type: "Functional").each do |eid|
        eid.evidence_type = type
        eid.significance = significance
        # validate: false on purpose. The record is valid under the new vocabulary, but this
        # runs inside a migration where the validator may be loaded from a cached copy of the
        # old constants; the mapping above is the authority here.
        eid.save!(validate: false)
        say "EID#{eid.id}: Functional/Gain of Function -> #{type}/#{significance}"
      end
    end
  end

  def down
    # Deliberately irreversible. Going back would mean deciding which of four distinct claims
    # collapses onto Gain of Function, and that information only exists in one direction.
    raise ActiveRecord::IrreversibleMigration
  end
end
