# frozen_string_literal: true

class Crm::OpportunityNoteSerializer < ActiveModel::Serializer
  attributes :id, :content, :private, :pinned, :created_at, :updated_at,
             :formatted_content, :word_count, :character_count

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

  def formatted_content
    object.formatted_content
  end

  def word_count
    object.word_count
  end

  def character_count
    object.character_count
  end
end
