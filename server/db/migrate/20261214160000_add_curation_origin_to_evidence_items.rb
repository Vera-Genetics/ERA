# Where an evidence statement came from, recorded at the moment it is submitted.
#
# ERA is curated with machine help and will shortly be curated by an agent that reads the
# literature and proposes evidence. That is a reasonable way to build an atlas; pretending
# otherwise is not. A reader - or a reviewer asking how this database was assembled - should be
# able to ask "what did a model propose, and how much of it survived review?" and get an answer.
#
# This has to exist before the first agent-proposed item arrives, because provenance is the one
# property that cannot be reconstructed afterwards. Once three hundred rows are in, nobody can
# say which were drafted by a person reading a PDF and which by a model reading an abstract.
#
# The default is deliberately Unspecified rather than Human. The forty-two items already loaded
# were drafted with machine help from a mix of abstracts and full texts, and recording them as
# "Human" to make the column look tidy would put a falsehood in every one of them. Unspecified is
# the honest value for everything curated before anyone was asked the question.
class AddCurationOriginToEvidenceItems < ActiveRecord::Migration[8.1]
  def change
    add_column :evidence_items, :curation_origin, :integer, default: 0, null: false
    add_index :evidence_items, :curation_origin
  end
end
