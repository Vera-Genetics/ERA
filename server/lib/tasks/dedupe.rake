# Finds Evidence Items that say the same thing twice, and removes the later copy.
#
#   bin/rails era:dedupe DRY=1    # list them, change nothing
#   bin/rails era:dedupe          # delete the later copy of each pair
#
# This exists because of a specific mistake, documented so the next person understands the
# shape of it. Clock assignments were briefly held in two places: each paper's curation file
# and a separate clocks file. `era:attach_clocks` corrected the clock in the database; the
# per-paper YAML still named the old one; and the duplicate check in `era:curate` compares
# clock_id. So the next curation run found no match for all eight Molecular items and created
# second copies of every one of them.
#
# Both halves are fixed - the YAML is the single source of truth again, and clock_id is out of
# the duplicate check - but the rows it already made are still in the database, and only a
# human-run task should delete curated evidence.
#
# Two items are the same claim when they share source, evidence type, significance, tissue,
# species, age group and molecular profile. Not description: the whole point is that the copies
# read identically. Not clock: that is the field that diverged.
namespace :era do
  desc "Remove duplicate Evidence Items left by a curation run"
  task dedupe: :environment do
    dry = ENV["DRY"].present?

    live = EvidenceItem.where(status: [ "submitted", "accepted" ]).order(:id)
    groups = live.group_by do |e|
      [ e.source_id, e.evidence_type, e.significance, e.tissue, e.species, e.age_group, e.molecular_profile_id ]
    end.select { |_, items| items.size > 1 }

    if groups.empty?
      puts "No duplicates. Nothing to do."
      next
    end

    puts "#{groups.size} duplicated claim(s)#{dry ? ' (dry run, nothing will be deleted)' : ''}\n"
    removed = 0

    groups.each do |key, items|
      keep, *rest = items
      puts "  #{key[1]} / #{key[2]} / #{key[3]}"
      puts "    keeping  EID#{keep.id}  clock: #{keep.clock&.display_name || '(none)'}"
      rest.each do |dup|
        if dup.status == "accepted"
          # An accepted item has been through a second person. Deleting it silently would throw
          # away that review, so it is reported and left alone.
          puts "    SKIPPED  EID#{dup.id} is accepted, not deleting it"
          next
        end
        puts "    #{dry ? 'would delete' : 'deleting'} EID#{dup.id}  clock: #{dup.clock&.display_name || '(none)'}"
        unless dry
          dup.destroy!
          removed += 1
        end
      end
    end

    puts "\n#{removed} removed."

    unless dry || removed.zero?
      puts "Refreshing the browse tables..."
      RefreshMaterializedViews.perform_now(views: "all")
      puts "Reindexing search..."
      ReindexSearch.perform_now
      puts "  done."
    end
  end
end
