# frozen_string_literal: true

class Crm::PipelineSerializer < ActiveModel::Serializer
  attributes :id, :name, :description, :active, :position, :created_at, :updated_at,
             :stages_count, :opportunities_count, :total_value, :conversion_rate

  has_many :pipeline_stages, serializer: Crm::PipelineStageSerializer
  has_many :opportunities, through: :pipeline_opportunities, serializer: Crm::OpportunitySerializer

  def stages_count
    object.pipeline_stages.count
  end

  def opportunities_count
    object.opportunities.count
  end

  def total_value
    object.opportunities.sum(:value)
  end

  def conversion_rate
    object.conversion_rate
  end
end
