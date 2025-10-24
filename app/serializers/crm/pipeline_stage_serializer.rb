# frozen_string_literal: true

class Crm::PipelineStageSerializer < ActiveModel::Serializer
  attributes :id, :name, :description, :color, :position, :active, :created_at, :updated_at,
             :opportunities_count, :total_value, :average_value, :conversion_rate

  belongs_to :pipeline, serializer: Crm::PipelineSerializer
  has_many :opportunities, serializer: Crm::OpportunitySerializer

  def opportunities_count
    object.opportunities.count
  end

  def total_value
    object.opportunities.sum(:value)
  end

  def average_value
    object.opportunities.average(:value)&.to_f || 0
  end

  def conversion_rate
    object.conversion_rate
  end
end
