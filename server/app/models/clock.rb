class Clock < ActiveRecord::Base
  has_many :evidence_items

  validates :name, presence: true

  enum :modality, Constants::CLOCK_MODALITIES

  searchkick highlight: [ :name, :version ], callbacks: :async, word_start: [ :name, :modality, :kind ], text_middle: [ :name ], case_sensitive: false

  def search_data
    {
      name: name,
      version: version,
      platform: platform,
      species: species,
      modality: modality,
      # What it is, for the search box: most names ("GrimAge", "Hannum") never say "clock".
      kind: "clock",
    }
  end

  # "Horvath multi-tissue 2013 (450K)" - the form CURATION.md asks curators to write.
  def display_name
    [ name, version, platform.present? ? "(#{platform})" : nil ].compact.join(" ")
  end

  def link
    Rails.application.routes.url_helpers.url_for("/clocks/#{self.id}")
  end
end
