# frozen_string_literal: true

class Crm::PipelineOpportunitySerializer < ActiveModel::Serializer
  attributes :id, :entered_at, :created_at, :updated_at

  belongs_to :pipeline, serializer: Crm::PipelineSerializer
  belongs_to :pipeline_stage, serializer: Crm::PipelineStageSerializer
  belongs_to :opportunity, serializer: Crm::OpportunitySerializer
end
