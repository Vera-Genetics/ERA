# Rebuilds the Elasticsearch indexes that the search box reads.
#
# Curation writes to Postgres. The browse tables read materialized views, and the search box at
# the top of every page reads Elasticsearch - three stores, and loading evidence only updated the
# first of them. The failure is quiet in the worst way: the data is there, the tables show it, the
# API answers for it, and searching for it returns nothing. ERA ran for a day with forty-two
# evidence items and an empty index, and the search box answered "No Data" for `osk`, the factor
# set behind twenty-nine of them.
#
# Reindexing everything rather than only what a task touched. Creating one Evidence Item can
# create a Feature, a Variant and a Molecular Profile with it, and working out which indexes a
# load dirtied is exactly the kind of bookkeeping that goes wrong silently. At ERA's size the
# whole thing takes seconds; when that stops being true, this is the place to make it selective.
class ReindexSearch < ApplicationJob
  queue_as :default

  def perform
    models = Searchkick.models
    models.each do |model|
      model.reindex
    rescue StandardError => e
      # One broken index should not abandon the rest. Said out loud, because a search that
      # silently half-works is what this job exists to prevent.
      Rails.logger.error("ReindexSearch: #{model.name} failed: #{e.message}")
      puts "  WARNING: could not reindex #{model.name}: #{e.message}"
    end
    models.map(&:name)
  end
end
