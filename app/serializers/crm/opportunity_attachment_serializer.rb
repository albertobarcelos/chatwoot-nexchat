# frozen_string_literal: true

class Crm::OpportunityAttachmentSerializer < ActiveModel::Serializer
  attributes :id, :file_name, :file_size, :content_type, :description,
             :file_type, :created_at, :updated_at, :formatted_size,
             :file_extension, :is_image, :is_document, :can_preview,
             :download_url

  belongs_to :opportunity, serializer: Crm::OpportunitySerializer
  belongs_to :user, serializer: UserSerializer

  def user
    {
      id: object.user&.id,
      name: object.user&.name,
      email: object.user&.email,
      avatar_url: object.user&.avatar_url
    }
  end

  def formatted_size
    object.formatted_size
  end

  def file_extension
    object.file_extension
  end

  def is_image
    object.image?
  end

  def is_document
    object.document?
  end

  def can_preview
    object.can_preview?
  end

  def download_url
    # Implementar URL de download baseada nas rotas do Chatwoot
    Rails.application.routes.url_helpers.download_api_v1_accounts_crm_opportunity_attachment_path(
      account_id: object.opportunity.account_id,
      opportunity_id: object.opportunity_id,
      id: object.id
    )
  end
end
