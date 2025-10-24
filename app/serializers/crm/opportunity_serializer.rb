# frozen_string_literal: true

class Crm::OpportunitySerializer < ActiveModel::Serializer
  attributes :id, :title, :description, :value, :status, :priority, :source,
             :expected_close_date, :contact_name, :contact_email, :contact_phone,
             :company_name, :tags, :custom_fields, :created_at, :updated_at,
             :activities_count, :notes_count, :attachments_count

  has_many :pipeline_opportunities, serializer: Crm::PipelineOpportunitySerializer
  has_many :opportunity_activities, serializer: Crm::OpportunityActivitySerializer
  has_many :opportunity_notes, serializer: Crm::OpportunityNoteSerializer
  has_many :opportunity_attachments, serializer: Crm::OpportunityAttachmentSerializer

  def activities_count
    object.opportunity_activities.count
  end

  def notes_count
    object.opportunity_notes.count
  end

  def attachments_count
    object.opportunity_attachments.count
  end
end
