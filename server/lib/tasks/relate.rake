# Loads relations between Evidence Items from the YAML files in server/curation/relations/.
#
#   bin/rails era:relate          # create anything missing
#   bin/rails era:relate DRY=1    # say what would happen, change nothing
#
# See server/curation/relations/README.md for the format and for what each relation means.
require "yaml"

namespace :era do
  desc "Load relations between Evidence Items from server/curation/relations/"
  task relate: :environment do
    dry = ENV["DRY"].present?
    dir = Rails.root.join("curation", "relations")
    files = Dir[dir.join("*.yml")].sort
    if files.empty?
      puts "No relation files in #{dir}. Nothing to do."
      next
    end

    puts "Loading evidence relations#{dry ? ' (dry run, nothing will be written)' : ''}"
    created = skipped = 0

    files.each do |path|
      puts "\n#{File.basename(path)}"
      doc = YAML.safe_load_file(path)

      (doc["relations"] || []).each do |entry|
        begin
          relation = entry.fetch("relation")
          unless Constants::EVIDENCE_RELATIONS.include?(relation)
            raise StandardError.new("relation #{relation.inspect} is not one of #{Constants::EVIDENCE_RELATIONS.join(', ')}")
          end

          from = Relate.resolve(entry.fetch("from"))
          to   = Relate.resolve(entry.fetch("to"))
          label = "EID#{from.id} #{relation.downcase} EID#{to.id}"

          existing = EvidenceItemRelation.find_by(
            source_evidence_item_id: from.id,
            target_evidence_item_id: to.id,
            relation: relation
          )
          if existing
            skipped += 1
            puts "  already recorded: #{label}"
          elsif dry
            puts "  would record: #{label}"
          else
            EvidenceItemRelation.create!(
              source_evidence_item: from,
              target_evidence_item: to,
              relation: relation,
              note: entry["note"]
            )
            created += 1
            puts "  #{label}"
          end
        rescue StandardError => e
          puts "  FAILED: #{e.message}"
        end
      end
    end

    puts "\n#{created} recorded, #{skipped} already present."
  end

  class Relate
    class << self
      # Resolved by PubMed ID, tissue and evidence type rather than by EID, because EIDs are
      # assigned in load order: a database rebuilt from scratch renumbers, and every relation
      # would quietly point at the wrong result. Refuses an ambiguous match rather than guessing,
      # because a relation attached to the wrong half of a paper is worse than no relation.
      def resolve(ref)
        pmid = ref.fetch("pmid").to_s
        source = Source.find_by(citation_id: pmid, source_type: "PubMed")
        raise StandardError.new("no source for PubMed:#{pmid}") if source.nil?

        scope = EvidenceItem.where(source_id: source.id, status: [ "submitted", "accepted" ])
        scope = scope.where(tissue: ref["tissue"]) if ref["tissue"]
        scope = scope.where(evidence_type: ref["type"]) if ref["type"]

        found = scope.to_a
        if found.empty?
          raise StandardError.new("no evidence for PubMed:#{pmid} #{ref['tissue']} #{ref['type']}".squeeze(" "))
        elsif found.size > 1
          raise StandardError.new("PubMed:#{pmid} #{ref['tissue']} #{ref['type']} matches #{found.size} items (#{found.map { |e| "EID#{e.id}" }.join(', ')}); be more specific")
        end
        found.first
      end
    end
  end
end
