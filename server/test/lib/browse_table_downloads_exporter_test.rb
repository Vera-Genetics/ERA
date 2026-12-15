require "test_helper"

class BrowseTableDownloadsExporterTest < ActiveSupport::TestCase
  def coerce(variables)
    exporter = BrowseTableDownloads::Exporter
    exporter.coerce_enums(exporter.normalize_variables(variables), Resolvers::TopLevelEvidenceItems)
  end

  test "enum filters are translated to the value the resolver expects" do
    result = coerce("significance" => "TOXIC", "evidenceType" => "SAFETY", "ageGroup" => "AGED")

    assert_equal({ "significance" => "Toxic", "evidence_type" => "Safety", "age_group" => "Aged" }, result)
  end

  test "other filters and unknown enum names pass through unchanged" do
    result = coerce("tissue" => "liver", "clockId" => 16, "outcome" => "POSITIVE", "significance" => "NOPE")

    assert_equal({ "tissue" => "liver", "clock_id" => 16, "outcome" => "POSITIVE", "significance" => "NOPE" }, result)
  end
end
