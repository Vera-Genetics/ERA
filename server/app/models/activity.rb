class Activity < ApplicationRecord
  belongs_to :subject, polymorphic: true
  belongs_to :user
  belongs_to :organization, required: false


  has_many :activity_linked_entities
  has_many :events

  # An Evidence Item can be deleted outright (era:dedupe does it) while the record of its
  # submission stays. The API declares an activity's subject non-null, so one such row would
  # fail the whole feed. Feeds leave those activities out; the history itself is kept.
  scope :with_existing_subject, -> {
    where(<<~SQL.squish)
      activities.subject_type <> 'EvidenceItem'
      OR EXISTS (SELECT 1 FROM evidence_items WHERE evidence_items.id = activities.subject_id)
    SQL
  }

  def generate_verbiage
    raise NotImplementedError.new("Subclass must implement generate_verbiage for type")
  end

  def linked_entities
    activity_linked_entities.includes(:entity).map(&:entity)
  end

  def link_entities!(entities)
    Array(entities).flatten.compact.each do |e|
      ActivityLinkedEntity.where(activity: self, entity: e).first_or_create!
    end
  end

  private
  def self.has_one_linked(entity_type)
    class_name = entity_type.to_s.classify
    link_name = "#{entity_type}_link".to_sym
    entity_relation_name = "linked_#{entity_type}".to_sym

    has_one link_name,
      ->() { where(entity_type: class_name) },
      foreign_key: :activity_id,
      class_name: "ActivityLinkedEntity"

    has_one entity_relation_name,
      through: link_name,
      source: :entity,
      source_type: class_name

    define_method entity_type do
      if activity_linked_entities.loaded?
        activity_linked_entities.find { |e| e.entity_type == class_name }.entity
      else
        self.send(entity_relation_name)
      end
    end
  end

  def self.has_many_linked(plural_entity_type)
    class_name = plural_entity_type.to_s.classify
    singular_entity_type = plural_entity_type.to_s.singularize
    link_name = "#{singular_entity_type}_links".to_sym
    entity_relation_name = "linked_#{plural_entity_type}".to_sym


    has_many link_name,
      ->() { where(entity_type: class_name) },
      foreign_key: :activity_id,
      class_name: "ActivityLinkedEntity"

    has_many entity_relation_name,
      through: link_name,
      source: :entity,
      source_type: class_name


    define_method plural_entity_type do
      if activity_linked_entities.loaded?
        activity_linked_entities.select { |e| e.entity_type == class_name }.map { |e| e.entity }
      else
        self.send(entity_relation_name)
      end
    end
  end
end
