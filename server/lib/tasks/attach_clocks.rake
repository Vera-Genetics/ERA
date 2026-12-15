# Attaches age estimators to the Evidence Items that were measured with them.
#
#   bin/rails era:attach_clocks          # add any missing clocks and attach them to evidence
#   bin/rails era:attach_clocks DRY=1    # say what would happen, change nothing
#
# Deliberately not called era:clocks. That name is already taken by the seeding task in
# era.rake, and rake MERGES tasks that share a name rather than rejecting the second one: both
# bodies would have run, in file-load order, with no warning. Reads server/curation/clocks/*.yml.
require "yaml"

namespace :era do
  desc "Attach age estimators to the Evidence Items measured with them"
  task attach_clocks: :environment do
    dry = ENV["DRY"].present?
    files = Dir[Rails.root.join("curation", "clocks", "*.yml")].sort
    if files.empty?
      puts "No clock files in curation/clocks. Nothing to do."
      next
    end

    puts "Loading clocks#{dry ? ' (dry run, nothing will be written)' : ''}"
    created = assigned = cleared = 0

    files.each do |path|
      puts "\n#{File.basename(path)}"
      doc = YAML.safe_load_file(path)

      (doc["clocks"] || []).each do |entry|
        name, version = entry.fetch("name"), entry["version"]
        existing = Clock.find_by(name: name, version: version, platform: entry["platform"])
        if existing
          puts "  clock already present: #{existing.display_name}"
        elsif dry
          puts "  would create clock: #{[ name, version ].compact.join(' ')}"
        else
          clock = Clock.create!(
            name: name,
            version: version,
            platform: entry["platform"],
            species: entry["species"],
            modality: entry["modality"],
            description: entry["description"]&.strip,
            url: entry["url"]
          )
          created += 1
          puts "  created clock: #{clock.display_name}"
        end
      end

      (doc["assignments"] || []).each do |entry|
        begin
          ref = entry.fetch("clock")
          clock = Clock.find_by(name: ref.fetch("name"), version: ref["version"])
          raise StandardError.new("clock #{ref.fetch('name')} not found; it must be listed under `clocks:` first") if clock.nil? && !dry
          evidence = Clocks.resolve(entry.fetch("evidence"))

          if clock && evidence.clock_id == clock.id
            puts "  EID#{evidence.id} already reads #{clock.display_name}"
          elsif dry
            puts "  would set EID#{evidence.id} to #{ref.fetch('name')}"
          else
            # Written straight rather than through a revision. These items are still in
            # `submitted` and are being corrected by the curator who submitted them; a revision
            # would ask an editor to approve a fact about someone else's Methods section.
            evidence.update!(clock_id: clock.id)
            assigned += 1
            puts "  EID#{evidence.id} -> #{clock.display_name}"
          end
        rescue StandardError => e
          puts "  FAILED: #{e.message}"
        end
      end

      (doc["unclocked"] || []).each do |entry|
        begin
          evidence = Clocks.resolve(entry.fetch("evidence"))
          if evidence.clock_id.nil?
            puts "  EID#{evidence.id} already has no clock"
          elsif dry
            puts "  would clear the clock on EID#{evidence.id}"
          else
            evidence.update!(clock_id: nil)
            cleared += 1
            puts "  EID#{evidence.id} -> no clock (the paper estimates no age)"
          end
        rescue StandardError => e
          puts "  FAILED: #{e.message}"
        end
      end
    end

    puts "\n#{created} clocks created, #{assigned} items assigned, #{cleared} items cleared."

    # The placeholder was honest while the clock was mandatory. Now that it is optional, a row
    # named "Unspecified" is a trap: it is still selectable, and picking it looks like an answer.
    placeholder = Clock.find_by(name: "Unspecified")
    if placeholder && placeholder.evidence_items.empty?
      if dry
        puts "would retire the Unspecified placeholder: nothing points at it."
      else
        placeholder.destroy!
        puts "Retired the Unspecified placeholder: nothing points at it any more."
      end
    elsif placeholder
      puts "Keeping the Unspecified placeholder: #{placeholder.evidence_items.count} item(s) still point at it."
    end

    unless dry || (created + assigned + cleared).zero?
      puts "Refreshing the browse tables..."
      RefreshMaterializedViews.perform_now(views: "all")
      puts "Reindexing search..."
      ReindexSearch.perform_now
      puts "  done."
    end
  end

  class Clocks
    class << self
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
