class Clock < ActiveRecord::Base
  has_many :evidence_items

  validates :name, presence: true

  # "Horvath multi-tissue 2013 (450K)" - the form CURATION.md asks curators to write.
  def display_name
    [ name, version, platform.present? ? "(#{platform})" : nil ].compact.join(" ")
  end

  def link
    Rails.application.routes.url_helpers.url_for("/clocks/#{self.id}")
  end
end
