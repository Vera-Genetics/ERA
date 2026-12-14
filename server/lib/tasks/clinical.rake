# Registers the named therapies and clinical trials ERA tracks, from the YAML files in
# server/curation/clinical/.
#
#   bin/rails era:clinical          # create anything missing
#   bin/rails era:clinical DRY=1    # say what would happen, change nothing
#
# Separate from era:curate because these are entities, not claims. A therapy is a name that
# evidence can point at; it asserts nothing by itself, needs no source and no reviewer. Keeping
# the two tasks apart stops a product name from ever arriving through the same door as a result.
#
# Trials are deliberately thin: ClinicalTrial fetches its name and description from
# clinicaltrials.gov when it is created, so we store the NCT id and let the registry say the rest.
require "yaml"

namespace :era do
  desc "Register therapies and clinical trials from server/curation/clinical/"
  task clinical: :environment do
    dry = ENV["DRY"].present?
    dir = Rails.root.join("curation", "clinical")
    files = Dir[dir.join("*.yml")].sort
    abort "No files in #{dir}." if files.empty?

    puts "Registering clinical entities#{dry ? ' (dry run, nothing will be written)' : ''}"
    created = 0

    files.each do |path|
      doc = YAML.safe_load_file(path)
      puts "\n#{File.basename(path)}"

      if (t = doc["therapy"])
        name = t.fetch("name")
        existing = Therapy.find_by(name: name)
        if existing && existing.tracked?
          puts "  therapy #{name} already exists (##{existing.id}, #{existing.evidence_items.count} evidence)"
        elsif dry
          puts existing ? "  would mark therapy #{name} as tracked" : "  would create therapy #{name}"
        elsif existing
          # Already in CIViC's dictionary under this name, or created before tracking existed.
          existing.update!(tracked: true)
          created += 1
          puts "  marked therapy #{name} as tracked (##{existing.id})"
        else
          therapy = Therapy.create!(name: name, description: t["description"], ncit_id: t["ncit_id"], tracked: true)
          created += 1
          puts "  created therapy #{name} (##{therapy.id})"
        end
      end

      if (c = doc["trial"])
        nct = c.fetch("nct_id")
        existing = ClinicalTrial.find_by(nct_id: nct)
        if existing
          puts "  trial #{nct} already exists (##{existing.id}): #{existing.name.presence || '(name pending)'}"
        elsif dry
          puts "  would create trial #{nct}"
        else
          trial = ClinicalTrial.create!(nct_id: nct, name: c["name"], description: c["description"])
          created += 1
          puts "  created trial #{nct} (##{trial.id}); name and description will arrive from clinicaltrials.gov"
        end
      end
    end

    # The browse pages read materialized views, not the tables. Without this a therapy exists,
    # answers the API, and is invisible at /therapies/home - which looks exactly like the task
    # having silently done nothing.
    unless dry || created.zero?
      puts "\nRefreshing the browse tables..."
      RefreshMaterializedViews.perform_now(views: "all")

      # A therapy nobody can search for is a therapy nobody will find.
      puts "Reindexing search..."
      ReindexSearch.perform_now
    end

    puts "  done."
  end
end
