# Loads Evidence Items from the YAML files in server/curation/.
#
# Typing thirty-five Evidence Items into a web form is not curation, it is data entry, and the
# form gives you nowhere to record why a value was chosen. A YAML file does: it lives in git, a
# reviewer can read the diff, a mistake is one line to fix, and rebuilding the database from
# scratch replays every decision in order.
#
#   bin/rails era:curate AS=username              # load everything not already loaded
#   bin/rails era:curate AS=username DRY=1        # say what would happen, change nothing
#   bin/rails era:curate AS=username ONLY=lu-2020 # one file
#   bin/rails era:curate AS=username ORIGIN="Agent Proposed"   # whole batch's provenance
#
# Provenance comes from the file: each evidence entry may carry `origin:`, and ORIGIN= sets it
# for everything in the run. A batch drafted by an agent must say so. Leave it out and the items
# load as "Unspecified", with a warning - which is accurate, not a default worth relying on.
#
# Everything is submitted as the named user, exactly as if they had used the form, and lands in
# 'submitted' state waiting for an editor. The task never accepts anything: the one-person-cannot-
# -accept-their-own-work rule is the point of ERA, not an obstacle to route around.
#
# Re-running is safe. Sources, features and variants are found before they are created, and an
# Evidence Item that already exists is not created twice.
#
# The YAML owns the content, so a re-run also carries corrections to items already loaded. The
# fields an editor reviews on the site (statement, rating, clock) are proposed as a revision,
# never written directly, and an editor accepts them as for any other edit. The fields the site
# offers no way to edit (effect size, provenance) are written directly: the pull request that
# changed the file was their review.
require "yaml"

namespace :era do
  desc "Load Evidence Items from the YAML files in server/curation/"
  task curate: :environment do
    username = ENV["AS"].presence
    abort "Usage: bin/rails era:curate AS=<username>  (bin/rails era:users lists them)" if username.nil?

    user = User.find_by(username: username)
    abort "No user named #{username}. Run bin/rails era:users to see who exists." if user.nil?

    dry = ENV["DRY"].present?
    only = ENV["ONLY"].presence

    origin = ENV["ORIGIN"].presence
    if origin && !Constants::CURATION_ORIGINS.include?(origin)
      abort "ORIGIN must be one of: #{Constants::CURATION_ORIGINS.join(', ')}"
    end

    dir = Rails.root.join("curation")
    files = Dir[dir.join("*.yml")].sort
    files = files.select { |f| File.basename(f).include?(only) } if only
    abort "No curation files matched in #{dir}." if files.empty?

    puts "Curating as #{user.username}#{dry ? ' (dry run, nothing will be written)' : ''}"
    loaded = skipped = corrected = 0
    failures = []

    files.each do |path|
      name = File.basename(path)
      doc = YAML.safe_load_file(path)
      puts "\n#{name}"

      # No entry in a file can load without its source and feature, so a failure here skips the
      # file. Each entry is rescued on its own below: one bad entry must not cost the paper the
      # entries after it, which is what happened while this rescue wrapped the whole file.
      begin
        source = Curation.find_or_create_source(doc.fetch("source"), dry: dry)
        feature = Curation.find_or_create_feature(doc.fetch("feature"), user: user, dry: dry)
        entries = doc.fetch("evidence")
      rescue StandardError => e
        failures << "#{name}: #{e.message}"
        puts "  failed, see the end"
        next
      end

      entries.each.with_index(1) do |entry, number|
        variant = Curation.find_or_create_variant(entry.fetch("variant"), feature: feature, user: user, dry: dry)
        result = Curation.submit(entry, source: source, variant: variant, user: user, dry: dry, origin: origin)
        case result
        in [ :loaded, eid ] then loaded += 1; puts "  EID#{eid}  #{entry['tissue']} / #{entry['age_group']}"
        in [ :skipped, why ] then skipped += 1; puts "  skipped: #{why}"
        in [ :corrected, notes ] then corrected += 1; notes.each { |line| puts "  #{line}" }
        in [ :dry, label ] then puts "  would submit: #{label}"
        end
      rescue StandardError => e
        failures << "#{name}, entry #{number}: #{e.message}"
        puts "  entry #{number} failed, see the end"
      end
    end

    summary = "#{loaded} loaded, #{skipped} already present"
    summary += ", #{corrected} differ from their file" if corrected.positive?
    summary += ", #{failures.size} failed" if failures.any?
    puts "\n#{summary}."
    # Corrections count as much as new items here. A run that only corrected something wrote
    # effect sizes and provenance straight to the database, and leaving the browse tables and
    # the index stale after that is the failure the comment below describes, reached by the one
    # path that does not create a row.
    unless dry || (loaded.zero? && corrected.zero?)
      puts "Refreshing the browse tables..."
      RefreshMaterializedViews.perform_now(views: "all")
      puts "  done."

      # The search box reads Elasticsearch, not Postgres. Without this the evidence exists,
      # the browse tables show it, the API answers for it, and searching for it finds nothing.
      puts "Reindexing search..."
      ReindexSearch.perform_now
      puts "  done."
    end

    # Reported last, after what did load is refreshed and indexed, so those items show up even
    # when the run fails. The non-zero exit is what a script or a fresh install can notice: a
    # run that printed FAILED mid-output and exited 0 once left a fresh install at 48 of 54.
    if failures.any?
      puts "\n#{failures.size} failed:"
      failures.each { |failure| puts "  #{failure}" }
      abort "\nSome entries did not load. Fix them and run era:curate again; anything already loaded is skipped."
    end
  end

  # Namespaced away from the task body so each step reads as one idea.
  module Curation
    # Names, not classes. A rake file is loaded during assets:precompile while the image is
    # being built, and naming Features::Gene there raises NameError before the app's classes
    # are loadable. The constant is resolved when the task actually runs.
    FEATURE_TYPES = %w[Gene Factor Fusion Region].freeze

    module_function

    def find_or_create_source(spec, dry:)
      type = spec.fetch("type")
      id = spec.fetch("id").to_s
      existing = Source.find_by(source_type: type, citation_id: id)
      return existing if existing

      return Source.new(source_type: type, citation_id: id) if dry

      # Saved first on purpose: the PubMed scraper writes AuthorsSource rows as it goes, and
      # those require a source that exists. Fetching against an unsaved record fails with
      # "Validation failed: Source must exist".
      source = Source.create!(source_type: type, citation_id: id)
      # Without this the Source exists but shows up as a bare number everywhere in the UI.
      FetchSourceData.perform_now(source)
      source.save!
      puts "  created source #{type}:#{id} - #{source.citation}"
      source
    end

    def find_or_create_feature(spec, user:, dry:)
      name = spec.fetch("name")
      type = spec.fetch("type")
      # feature_instance is a delegated_type, so it cannot be joined - the type lives in a
      # column on features itself.
      existing = Feature.find_by(name: name, feature_instance_type: "Features::#{type}")
      existing ||= Feature.find_by(name: name)
      return existing if existing

      return Feature.new(name: name) if dry

      # Actions::CreateFeature calls .new on what it is given, so it wants the class. A fixed
      # list rather than constantize: a YAML file should not be able to name any class in the
      # application and have it instantiated.
      unless FEATURE_TYPES.include?(type)
        raise StandardError.new("Unknown feature type #{type}. One of: #{FEATURE_TYPES.join(', ')}")
      end
      klass = "Features::#{type}".constantize

      cmd = Activities::CreateFeature.new(
        originating_user: user,
        organization_id: nil,
        feature_name: name,
        feature_instance_type: klass
      )
      cmd.perform
      raise StandardError.new(cmd.errors.join(", ")) unless cmd.succeeded?
      puts "  created feature #{type} #{name}"
      cmd.feature
    end

    def find_or_create_variant(name, feature:, user:, dry:)
      existing = Variant.find_by(feature_id: feature.id, name: name) if feature.persisted?
      return existing if existing

      return Variant.new(name: name) if dry

      cmd = Activities::CreateVariant.new(
        originating_user: user,
        organization_id: nil,
        variant_name: name,
        feature_id: feature.id
      )
      cmd.perform
      raise StandardError.new(cmd.errors.join(", ")) unless cmd.succeeded?
      puts "  created variant #{name}"
      cmd.variant
    end

    # Matched by name, which the seeded list keeps unique. Nil for everything that is not
    # Molecular evidence; the validator enforces that in both directions.
    def find_clock(name)
      return nil if name.blank?

      clock = Clock.find_by(name: name)
      raise StandardError.new("No clock named '#{name}'. Run bin/rails era:clocks, or add it there first.") if clock.nil?
      clock
    end

    # effect:
    #   value: 24.5
    #   unit: Percent
    #   ci: [12.0, 38.0]
    #
    # All of it optional. A paper that reports "significantly extended" and no number gets no
    # magnitude, and that absence is a fact about the paper rather than a hole in the row.
    def effect_attrs(effect)
      return {} if effect.nil?
      unit = effect["unit"]
      unless Constants::EFFECT_UNITS.include?(unit)
        raise StandardError.new("effect unit #{unit.inspect} is not one of #{Constants::EFFECT_UNITS.join(', ')}")
      end
      ci = effect["ci"]
      if ci && ci.size != 2
        raise StandardError.new("effect ci must be two numbers, got #{ci.inspect}")
      end
      {
        effect_size: effect.fetch("value"),
        effect_unit: unit,
        effect_ci_low: ci&.first,
        effect_ci_high: ci&.last,
      }
    end

    # ORIGIN= wins over the file so a whole batch can be marked in one go; the file wins over
    # nothing. An unmarked item is Unspecified and says so out loud, because a column that
    # silently defaults to "Human" is worse than no column at all.
    def resolve_origin(entry, batch)
      value = batch || entry["origin"]
      if value.nil?
        warn "  note: no origin given, recording as Unspecified"
        return "Unspecified"
      end
      unless Constants::CURATION_ORIGINS.include?(value)
        raise StandardError.new("origin #{value.inspect} is not one of #{Constants::CURATION_ORIGINS.join(', ')}")
      end
      value
    end

    # The fields a curator may correct after an item is loaded: the ones the duplicate check
    # leaves out. Those an editor can revise on the site go through a revision; the rest have no
    # editing path on the site at all, so the file is their only source and is applied as is.
    REVISED_FIELDS = %i[description rating clock_id].freeze
    WRITTEN_FIELDS = %i[effect_size effect_unit effect_ci_low effect_ci_high].freeze

    # Brings an item already in the database in line with its YAML entry. Returns one line per
    # change, empty when the two agree.
    def reconcile(existing, attrs, entry:, origin:, user:, label:)
      notes = []
      eid = "EID#{existing.id}"

      # Built from the existing row so that every field the YAML does not speak for, therapies
      # and phenotypes included, compares equal and produces no revision.
      updated = EvidenceItem.new(existing.attributes.except("id", "created_at", "updated_at"))
      updated.phenotype_ids = existing.phenotype_ids
      updated.therapy_ids = existing.therapy_ids
      updated.assign_attributes(attrs.slice(*REVISED_FIELDS))
      revised = REVISED_FIELDS.reject { |field| existing.public_send(field) == updated.public_send(field) }

      if revised.any?
        cmd = Activities::SuggestRevisionSet.new(
          revised_objects: Activities::RevisedObjectPair.new(existing_obj: existing, updated_obj: updated),
          subject: existing,
          originating_user: user,
          organization_id: nil,
          note: "The curation file for #{label} differs from this item. Proposed by era:curate."
        )
        cmd.perform
        names = revised.map { |field| field.to_s.delete_suffix("_id") }.join(", ")
        if cmd.succeeded?
          notes << "#{eid}: proposed a revision of #{names}, for an editor to accept"
        elsif cmd.errors.join.include?("already exist")
          notes << "#{eid}: a revision of #{names} is already waiting for an editor"
        else
          raise StandardError.new("#{eid}: could not propose a revision: #{cmd.errors.join(', ')}")
        end
      end

      # Provenance only when the run states it. An entry with no origin resolves to Unspecified,
      # and writing that over an origin a previous run did state would erase a fact.
      written = WRITTEN_FIELDS.dup
      written << :curation_origin if origin || entry["origin"]
      existing.assign_attributes(attrs.slice(*written))
      if existing.changed?
        changed = existing.changed.join(", ")
        existing.save!
        notes << "#{eid}: updated #{changed}"
      end

      notes
    end

    def submit(entry, source:, variant:, user:, dry:, origin: nil)
      label = "#{entry['tissue']} / #{entry['age_group']}"
      return [ :dry, label ] if dry

      mp = variant.single_variant_molecular_profile
      raise StandardError.new("Variant #{variant.name} has no single-variant molecular profile") if mp.nil?

      attrs = {
        molecular_profile_id: mp.id,
        source_id: source.id,
        evidence_type: entry.fetch("evidence_type"),
        evidence_direction: entry.fetch("evidence_direction"),
        significance: entry.fetch("significance"),
        evidence_level: entry.fetch("evidence_level"),
        variant_origin: entry.fetch("variant_origin"),
        rating: entry.fetch("rating"),
        description: entry.fetch("statement").strip,
        species: entry.fetch("species"),
        tissue: entry.fetch("tissue"),
        age_group: entry.fetch("age_group"),
        causal_test: entry.fetch("causal_test"),
        clock_id: find_clock(entry["clock"])&.id,
        curation_origin: resolve_origin(entry, origin),
      }.merge(effect_attrs(entry["effect"]))

      # The same duplicate rule the form applies, checked here so a re-run is a no-op rather
      # than a wall of validation errors.
      # clock_id is excluded for the same reason as description and rating: it is a fact about
      # the paper that a curator may correct later, and correcting it must not mint a second
      # copy of the row. It did exactly that once - eight Molecular items duplicated - because
      # the clock was fixed in the database while the YAML still said Unspecified.
      duplicate = EvidenceItem.where(attrs.except(:description, :rating, :curation_origin,
        :clock_id, :effect_size, :effect_unit, :effect_ci_low, :effect_ci_high))
        .where(status: [ "submitted", "accepted" ]).first
      if duplicate
        notes = reconcile(duplicate, attrs, entry: entry, origin: origin, user: user, label: label)
        return notes.empty? ? [ :skipped, "EID#{duplicate.id} already covers #{label}" ] : [ :corrected, notes ]
      end

      evidence = EvidenceItem.new(attrs)
      cmd = Activities::SubmitEvidenceItem.new(
        originating_user: user,
        evidence_item: evidence,
        organization_id: nil,
        note: entry["note"] || "Loaded from #{source.source_type}:#{source.citation_id} by era:curate."
      )
      cmd.perform
      raise StandardError.new(cmd.errors.join(", ")) unless cmd.succeeded?
      [ :loaded, evidence.id ]
    end
  end
end
