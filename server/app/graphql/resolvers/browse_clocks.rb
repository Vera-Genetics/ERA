require "search_object/plugin/graphql"

# The clocks an Evidence Item can cite, as a browsable list.
#
# There was no way to ask the API what clocks exist. The table was seeded, the field was once
# required, and the only route to a clock was through an Evidence Item that already pointed at
# one - so "which clocks does this atlas know about, and what has been read with each" could not
# be asked at all.
class Resolvers::BrowseClocks < GraphQL::Schema::Resolver
  include SearchObject.module(:graphql)

  type Types::Entities::ClockType.connection_type, null: false

  description "List and filter the ageing clocks evidence can be read with."

  # A subquery rather than a join and GROUP BY: on a grouped relation `count` returns a hash,
  # which breaks totalCount and pageCount on the connection.
  scope {
    Clock.order(Arel.sql(
      "(SELECT COUNT(*) FROM evidence_items WHERE evidence_items.clock_id = clocks.id) DESC, clocks.name ASC"
    ))
  }

  option(:name, type: GraphQL::Types::String, description: "Substring filtering on the clock's name.") do |scope, value|
    scope.where("clocks.name ILIKE ?", "%#{value}%")
  end

  option(:modality, type: Types::ClockModalityType, description: "Methylation, transcriptomic, proteomic or composite. Ages from different modalities are not comparable.") do |scope, value|
    scope.where(modality: value)
  end

  option(:species, type: GraphQL::Types::String, description: "Substring filtering on the species the clock was built for.") do |scope, value|
    scope.where("clocks.species ILIKE ?", "%#{value}%")
  end

  option(:used, type: GraphQL::Types::Boolean, description: "True for clocks something has actually been read with; false for the rest of the dictionary.") do |scope, value|
    cited = EvidenceItem.where.not(clock_id: nil).select(:clock_id)
    value ? scope.where(id: cited) : scope.where.not(id: cited)
  end
end
