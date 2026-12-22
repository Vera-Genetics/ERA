# Brings an empty ERA database to the point where the first Evidence Item can exist.
#
# Two things block a fresh install. Diseases and therapies are ontology mirrors, so until they are
# imported the Evidence form has nothing to offer and validation rejects everything. And every
# account starts as a curator, while accepting evidence needs an editor - the server refuses to
# let anyone accept what they submitted themselves (see Mutations::ModerateEvidenceItem), which is
# the guarantee ERA's credibility rests on.
#
#   bin/rails era:bootstrap          # the ontologies, then the browse tables
#   bin/rails era:users              # who exists, and with which role
#   bin/rails era:promote EMAIL=you@example.org ROLE=admin   (or ACCOUNT=<username>)
#
# Roles cannot be seeded ahead of time: sign-in is OAuth-only and accounts are matched on
# provider + uid, never on email (Authorization.find_or_create_from_omniauth). A row invented here
# would simply be bypassed, and signing in would create a second one. So: sign in first, promote
# second.
require "yaml"

namespace :era do
  ROLES = %w[curator editor admin].freeze

  desc "Import the disease and therapy ontologies into an empty database"
  task bootstrap: :environment do
    puts "Importing the Human Disease Ontology..."
    UpdateDiseaseOntology.perform_now
    puts "  #{Disease.count} diseases."

    puts "Importing the NCI Thesaurus (large download, several minutes)..."
    UpdateNciThesaurus.perform_now
    puts "  #{Therapy.count} therapies."

    Rake::Task["era:clocks"].invoke
    Rake::Task["era:refresh_views"].invoke

    puts <<~NEXT

      Next: sign in once through the web client so your account exists, then
        bin/rails era:promote EMAIL=<your email> ROLE=admin
      and repeat for a second person as editor. Curating and accepting from one
      account is not possible, and that is deliberate.
    NEXT
  end

  # Not an ontology mirror: there is no registry of ageing clocks to import from, so this list
  # is curated like everything else here. Add to it rather than inventing strings, and keep the
  # platform, because the same model read on 450K and on EPICv2 does not agree with itself.
  CLOCKS = [
    { name: "Horvath multi-tissue", version: "2013", platform: "27K/450K", species: "Homo sapiens", modality: "DNA Methylation", url: "https://doi.org/10.1186/gb-2013-14-10-r115" },
    { name: "Hannum", version: "2013", platform: "450K", species: "Homo sapiens", modality: "DNA Methylation", url: "https://doi.org/10.1016/j.molcel.2012.10.016" },
    { name: "Skin and blood", version: "2018", platform: "450K", species: "Homo sapiens", modality: "DNA Methylation", url: "https://doi.org/10.18632/aging.101508" },
    { name: "PhenoAge", version: "2018", platform: "450K", species: "Homo sapiens", modality: "DNA Methylation", url: "https://doi.org/10.18632/aging.101414" },
    { name: "GrimAge", version: "2019", platform: "450K", species: "Homo sapiens", modality: "DNA Methylation", url: "https://doi.org/10.18632/aging.101684" },
    { name: "GrimAge2", version: "2022", platform: "EPIC", species: "Homo sapiens", modality: "DNA Methylation", url: "https://doi.org/10.18632/aging.204434" },
    { name: "DunedinPACE", version: "2022", platform: "450K", species: "Homo sapiens", description: "Pace of ageing rather than age.", modality: "DNA Methylation", url: "https://doi.org/10.7554/eLife.73420" },
    { name: "BLUP", version: "2019", platform: "450K/EPIC", species: "Homo sapiens", modality: "DNA Methylation", description: "Best linear unbiased prediction clock; Zhang et al., more precise across tissues than penalised-regression clocks.", url: "https://doi.org/10.1186/s13073-019-0667-1" },
    { name: "IntrinClock", version: "2024", platform: "450K/EPIC", species: "Homo sapiens", modality: "DNA Methylation", description: "Built to be resistant to changes in immune cell composition; Tomusiak et al.", url: "https://doi.org/10.1038/s42003-024-06609-4" },
    { name: "Petkovich", version: "2017", platform: "RRBS", species: "Mus musculus", modality: "DNA Methylation", url: "https://doi.org/10.1016/j.cmet.2017.03.016" },
    { name: "Stubbs multi-tissue", version: "2017", platform: "RRBS", species: "Mus musculus", modality: "DNA Methylation", url: "https://doi.org/10.1186/s13059-017-1203-5" },
    { name: "Thompson", version: "2018", platform: "RRBS", species: "Mus musculus", modality: "DNA Methylation", url: "https://doi.org/10.18632/aging.101590" },
    { name: "Meer multi-tissue", version: "2018", platform: "RRBS", species: "Mus musculus", modality: "DNA Methylation", url: "https://doi.org/10.18632/aging.101590" },
    { name: "rDNA clock", version: "2019", platform: "RRBS", species: "Mus musculus", description: "Ribosomal DNA methylation; Wang and Lemos.", modality: "DNA Methylation", url: "https://doi.org/10.1111/acel.12948" },
  ].freeze

  # The clocks that curation files cite are defined beside them, in curation/clocks/*.yml,
  # with the description read from the paper's Methods. era:attach_clocks used to load them;
  # when its assignment half was removed nothing did, so era:curate failed on every entry
  # that named one.
  module ClockDefinitions
    module_function

    def all
      Dir[Rails.root.join("curation", "clocks", "*.yml")].sort.flat_map do |path|
        YAML.safe_load_file(path).fetch("clocks", [])
      end
    end
  end

  desc "Seed the ageing clocks an Evidence Item can cite"
  task clocks: :environment do
    created = 0
    yaml_clocks = ClockDefinitions.all.map do |entry|
      attrs = entry.symbolize_keys
      attrs[:description] = attrs[:description]&.strip
      attrs
    end
    (CLOCKS + yaml_clocks).each do |attrs|
      clock = Clock.find_or_initialize_by(name: attrs[:name], version: attrs[:version], platform: attrs[:platform])
      if clock.persisted?
        # Modality arrived after these rows did. Backfill it rather than leaving twelve
        # methylation clocks indistinguishable from a transcriptomic one.
        clock.update!(modality: attrs[:modality]) if clock.modality.nil? && attrs[:modality]
        next
      end
      clock.assign_attributes(attrs)
      clock.save!
      created += 1
    end
    # "Unspecified" was seeded while the clock was mandatory. The field is optional now, so a
    # selectable row meaning "we did not look" is a trap: picking it looks like an answer.
    placeholder = Clock.find_by(name: "Unspecified")
    if placeholder && placeholder.evidence_items.empty?
      placeholder.destroy!
      puts "Retired the Unspecified placeholder: nothing points at it."
    elsif placeholder
      puts "Unspecified placeholder kept: #{placeholder.evidence_items.count} item(s) still point at it."
    end

    puts "Clocks: #{created} added, #{Clock.count} total."
  end

  desc "Rebuild the browse tables so imported data shows up in the UI and the API"
  task refresh_views: :environment do
    # browseDiseases, browseTherapies and friends read materialized views, not the tables the
    # importers write to. Skip this and a successful import still leaves the site showing zero.
    puts "Refreshing materialized views..."
    RefreshMaterializedViews.perform_now(views: "all")
    puts "  done."
  end

  desc "List every account and its role"
  task users: :environment do
    users = User.order(:id)
    if users.empty?
      puts "No accounts yet - sign in through the web client to create the first one."
      next
    end

    users.each do |user|
      providers = user.authorizations.map(&:provider).uniq.join(", ")
      # The username first: it is what era:curate AS= asks for, and nothing else prints it.
      puts format("%4d  %-20s %-10s %-32s %s", user.id, user.username, user.role, user.email.presence || "(no email)", providers.presence || "(no linked provider)")
    end
  end

  desc "Set an existing account's role: EMAIL=you@example.org or ACCOUNT=<username>, ROLE=curator|editor|admin"
  task promote: :environment do
    # ACCOUNT is the username an editor application gives (it is public on the site); EMAIL is
    # not something to ask for in a public issue. Not USERNAME: shells often set that already.
    email = ENV["EMAIL"].presence
    username = ENV["ACCOUNT"].presence
    abort "EMAIL or ACCOUNT is required, e.g. ACCOUNT=jdoe ROLE=editor" unless email || username
    role = ENV["ROLE"].presence or abort "ROLE is required: one of #{ROLES.join(', ')}"
    abort "Unknown role #{role.inspect}: expected one of #{ROLES.join(', ')}" unless ROLES.include?(role)

    who = email || username
    matches = email ? User.where(email: email) : User.where(username: username)
    # Usernames are not unique in the database; never guess between two accounts.
    abort "#{matches.count} accounts have the username #{username}. Use EMAIL= instead." if matches.count > 1
    user = matches.first
    abort "No account #{who}. Sign in through the web client first, then re-run this. `bin/rails era:users` lists what exists." if user.nil?

    was = user.role
    user.update!(role: role)
    puts "#{who}: #{was} -> #{user.role}"
  end
end
