# frozen_string_literal: true

# == Schema Information
#
# Table name: crm_opportunity_activities
#
#  id             :bigint           not null, primary key
#  opportunity_id :bigint           not null
#  user_id        :bigint
#  action         :string           not null
#  description    :text
#  metadata       :json
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#

class Crm::OpportunityActivity < ApplicationRecord
  belongs_to :opportunity, class_name: 'Crm::Opportunity'
  belongs_to :user, optional: true

  validates :action, presence: true, length: { maximum: 100 }
  validates :description, length: { maximum: 1000 }
  validates :opportunity_id, presence: true

  scope :by_opportunity, ->(opportunity_id) { where(opportunity_id: opportunity_id) }
  scope :by_user, ->(user_id) { where(user_id: user_id) }
  scope :by_action, ->(action) { where(action: action) }
  scope :recent, -> { order(created_at: :desc) }
  scope :oldest, -> { order(created_at: :asc) }
  scope :today, -> { where(created_at: Date.current.beginning_of_day..Date.current.end_of_day) }
  scope :this_week, -> { where(created_at: 1.week.ago..Time.current) }
  scope :this_month, -> { where(created_at: 1.month.ago..Time.current) }

  # Common activity actions
  ACTIONS = {
    created: 'created',
    updated: 'updated',
    stage_changed: 'stage_changed',
    status_changed: 'status_changed',
    assigned: 'assigned',
    unassigned: 'unassigned',
    note_added: 'note_added',
    attachment_added: 'attachment_added',
    email_sent: 'email_sent',
    call_made: 'call_made',
    meeting_scheduled: 'meeting_scheduled',
    pipeline_entry: 'pipeline_entry',
    pipeline_exit: 'pipeline_exit',
    value_changed: 'value_changed',
    priority_changed: 'priority_changed',
    due_date_changed: 'due_date_changed',
    contact_added: 'contact_added',
    contact_removed: 'contact_removed',
    custom_field_updated: 'custom_field_updated'
  }.freeze

  validates :action, inclusion: { in: ACTIONS.values }

  before_validation :set_default_description, on: :create

  def self.log_activity(opportunity, action, user: nil, description: nil, metadata: {})
    create!(
      opportunity: opportunity,
      user: user,
      action: action.to_s,
      description: description,
      metadata: metadata
    )
  end

  def self.log_creation(opportunity, user)
    log_activity(
      opportunity,
      ACTIONS[:created],
      user: user,
      description: "Oportunidade criada"
    )
  end

  def self.log_stage_change(opportunity, old_stage, new_stage, user)
    old_name = old_stage&.name || 'Sem etapa'
    new_name = new_stage&.name || 'Sem etapa'
    
    log_activity(
      opportunity,
      ACTIONS[:stage_changed],
      user: user,
      description: "Etapa alterada de '#{old_name}' para '#{new_name}'",
      metadata: {
        old_stage_id: old_stage&.id,
        new_stage_id: new_stage&.id,
        old_stage_name: old_name,
        new_stage_name: new_name
      }
    )
  end

  def self.log_status_change(opportunity, old_status, new_status, user)
    log_activity(
      opportunity,
      ACTIONS[:status_changed],
      user: user,
      description: "Status alterado de '#{old_status}' para '#{new_status}'",
      metadata: {
        old_status: old_status,
        new_status: new_status
      }
    )
  end

  def self.log_assignment(opportunity, user, assigned_user)
    log_activity(
      opportunity,
      ACTIONS[:assigned],
      user: user,
      description: "Oportunidade atribuída para #{assigned_user.name}",
      metadata: {
        assigned_user_id: assigned_user.id,
        assigned_user_name: assigned_user.name
      }
    )
  end

  def self.log_value_change(opportunity, old_value, new_value, user)
    log_activity(
      opportunity,
      ACTIONS[:value_changed],
      user: user,
      description: "Valor alterado de #{format_currency(old_value)} para #{format_currency(new_value)}",
      metadata: {
        old_value: old_value,
        new_value: new_value
      }
    )
  end

  def self.log_note_added(opportunity, note, user)
    log_activity(
      opportunity,
      ACTIONS[:note_added],
      user: user,
      description: "Nova nota adicionada",
      metadata: {
        note_id: note.id,
        note_preview: note.content&.truncate(100)
      }
    )
  end

  def self.log_attachment_added(opportunity, attachment, user)
    log_activity(
      opportunity,
      ACTIONS[:attachment_added],
      user: user,
      description: "Anexo adicionado: #{attachment.filename}",
      metadata: {
        attachment_id: attachment.id,
        filename: attachment.filename,
        file_size: attachment.file_size
      }
    )
  end

  def action_name
    I18n.t("crm.opportunity_activities.actions.#{action}", default: action.humanize)
  end

  def formatted_description
    description.presence || generate_default_description
  end

  def user_name
    user&.name || 'Sistema'
  end

  def time_ago
    I18n.l(created_at, format: :short)
  end

  def metadata_value(key)
    return nil unless metadata.is_a?(Hash)
    
    metadata[key.to_s]
  end

  def has_metadata?
    metadata.present? && metadata.is_a?(Hash) && metadata.any?
  end

  private

  def set_default_description
    return if description.present?
    
    self.description = generate_default_description
  end

  def generate_default_description
    case action
    when ACTIONS[:created]
      'Oportunidade criada'
    when ACTIONS[:updated]
      'Oportunidade atualizada'
    when ACTIONS[:stage_changed]
      'Etapa da oportunidade alterada'
    when ACTIONS[:status_changed]
      'Status da oportunidade alterado'
    when ACTIONS[:assigned]
      'Oportunidade atribuída'
    when ACTIONS[:unassigned]
      'Atribuição da oportunidade removida'
    when ACTIONS[:note_added]
      'Nova nota adicionada'
    when ACTIONS[:attachment_added]
      'Novo anexo adicionado'
    when ACTIONS[:value_changed]
      'Valor da oportunidade alterado'
    when ACTIONS[:priority_changed]
      'Prioridade da oportunidade alterada'
    when ACTIONS[:due_date_changed]
      'Data de vencimento alterada'
    else
      action.humanize
    end
  end

  def self.format_currency(value)
    return 'R$ 0,00' if value.blank? || value.zero?
    
    "R$ #{sprintf('%.2f', value.to_f).gsub('.', ',')}"
  end
end
