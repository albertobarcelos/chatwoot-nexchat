# frozen_string_literal: true

class Crm::OpportunityActivitySerializer < ActiveModel::Serializer
  attributes :id, :activity_type, :description, :metadata, :created_at, :updated_at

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
end
