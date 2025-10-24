# frozen_string_literal: true

class Crm::CustomFieldSerializer < ActiveModel::Serializer
  attributes :id, :label, :field_type, :required, :active, :position,
             :default_value, :validation_rules, :options, :created_at, :updated_at,
             :usage_count, :can_be_deleted, :validation_summary

  def usage_count
    # Implementar contagem de uso baseada na estrutura do Chatwoot
    0
  end

  def can_be_deleted
    object.can_be_deleted?
  end

  def validation_summary
    object.validation_summary
  end
end
