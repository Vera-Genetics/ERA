require "csv"
require "ostruct"

module BrowseTableDownloads
  class Exporter
    def initialize(table_name:, variables:)
      @table_export = TableExports.all.fetch(table_name.to_s)
      @variables = self.class.coerce_enums(
        self.class.normalize_variables(variables),
        @table_export.resolver
      )
    end

    def each_line
      yield CSV.generate_line(@table_export.formatter.headers, col_sep: "\t")

      each_record do |record|
        yield CSV.generate_line(@table_export.formatter.row(record), col_sep: "\t")
      end
    end

    def each_record
      scope = @table_export.resolver.new(filters: @variables).results
      each_record_by_id(scope) { |record| yield record }
    end

    def each_record_by_id(scope)
      primary_key = (scope.klass.primary_key.presence || "id").to_s
      quoted_primary_key = scope.klass.connection.quote_column_name(primary_key)
      primary_key_column = "#{scope.klass.quoted_table_name}.#{quoted_primary_key}"
      id_scope = scope
        .unscope(:select, :order)
        .distinct
        .select(primary_key_column)

      id_scope.find_in_batches(batch_size: 1000, cursor: primary_key) do |batch|
        ids = batch.map { |record| record.public_send(primary_key) }
        scope.where(primary_key => ids).each { |record| yield record }
      end
    end

    def self.normalize_variables(variables)
      variables
        .to_h
        .deep_transform_keys { |key| GraphQL::Schema::Member::BuildType.underscore(key.to_s) }
        .except(*IGNORED_KEYS)
        .reject { |_key, value| value.nil? }
        .transform_values { |value| normalize_value(value) }
    end

    # The client sends enum filters by their GraphQL name ("TOXIC"), and the resolvers expect the
    # value behind it ("Toxic"). GraphQL translates one into the other before a resolver runs, but
    # an export calls the resolver directly. Untranslated, these filters matched no rows and the
    # download came out with nothing but its header line.
    def self.coerce_enums(variables, resolver)
      enums = resolver.arguments.values
        .select { |argument| argument.type.unwrap.kind.enum? }
        .to_h { |argument| [ argument.keyword.to_s, argument.type.unwrap ] }

      variables.to_h do |name, value|
        enum = enums[name.to_s]
        next [ name, value ] if enum.nil?

        coerced = value.is_a?(Array) ? value.map { |v| enum_value(enum, v) } : enum_value(enum, value)
        [ name, coerced ]
      end
    end

    def self.enum_value(enum, name)
      definition = enum.values[name.to_s]
      definition ? definition.value : name
    end

    def self.normalize_value(value)
      case value
      when Hash
        OpenStruct.new(
          value
            .deep_transform_keys { |key| GraphQL::Schema::Member::BuildType.underscore(key.to_s) }
            .transform_values { |nested_value| normalize_value(nested_value) }
        )
      when Array
        value.map { |nested_value| normalize_value(nested_value) }
      else
        value
      end
    end
  end
end
