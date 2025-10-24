# frozen_string_literal: true

# == Schema Information
#
# Table name: crm_opportunities
#
#  id                  :bigint           not null, primary key
#  name                :string           not null
#  description         :text
#  account_id          :bigint           not null
#  contact_id          :bigint
#  assigned_user_id    :bigint
#  created_by          :bigint           not null
#  value               :decimal(15, 2)   default(0.0)
#  currency            :string(3)        default("USD")
#  probability         :integer          default(0)
#  expected_close_date :date
#  actual_close_date   :date
#  status              :string           default("open")
#  priority            :string           default("medium")
#  source              :string(100)
#  custom_attributes   :jsonb            default({})
#  metadata            :jsonb            default({})
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#

class Crm::Opportunity < ApplicationRecord
  belongs_to :account
  belongs_to :contact, optional: true
  belongs_to :assigned_user, class_name: 'User', optional: true
  belongs_to :created_by_user, class_name: 'User', foreign_key: 'created_by'
  
  has_many :pipeline_opportunities, class_name: 'Crm::PipelineOpportunity', dependent: :destroy
  has_many :pipelines, through: :pipeline_opportunities, class_name: 'Crm::Pipeline'
  has_many :opportunity_activities, class_name: 'Crm::OpportunityActivity', dependent: :destroy
  has_many :opportunity_notes, class_name: 'Crm::OpportunityNote', dependent: :destroy
  has_many :opportunity_attachments, class_name: 'Crm::OpportunityAttachment', dependent: :destroy

  validates :name, presence: true, length: { maximum: 255 }
  validates :account_id, presence: true
  validates :created_by, presence: true
  validates :value, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true, length: { is: 3 }
  validates :probability, presence: true, numericality: { in: 0..100 }
  validates :status, presence: true, inclusion: { in: %w[open won lost] }
  validates :priority, presence: true, inclusion: { in: %w[low medium high urgent] }

  scope :open, -> { where(status: 'open') }
  scope :won, -> { where(status: 'won') }
  scope :lost, -> { where(status: 'lost') }
  scope :by_account, ->(account_id) { where(account_id: account_id) }
  scope :by_assigned_user, ->(user_id) { where(assigned_user_id: user_id) }
  scope :by_priority, ->(priority) { where(priority: priority) }
  scope :recent, -> { order(created_at: :desc) }
  scope :high_value, -> { where('value > ?', 10000) }
  scope :closing_soon, -> { where('expected_close_date <= ?', 30.days.from_now) }

  before_validation :set_default_currency, on: :create
  after_update :log_status_change, if: :saved_change_to_status?

  def win!
    update!(status: 'won', actual_close_date: Date.current)
    log_activity('won', 'Oportunidade marcada como ganha')
  end

  def lose!
    update!(status: 'lost', actual_close_date: Date.current)
    log_activity('lost', 'Oportunidade marcada como perdida')
  end

  def reopen!
    update!(status: 'open', actual_close_date: nil)
    log_activity('reopened', 'Oportunidade reaberta')
  end

  def assign_to(user)
    update!(assigned_user: user)
    log_activity('assigned', "Oportunidade atribuída a #{user.name}")
  end

  def days_to_close
    return nil unless expected_close_date
    
    (expected_close_date - Date.current).to_i
  end

  def overdue?
    expected_close_date && expected_close_date < Date.current && status == 'open'
  end

  def weighted_value
    (value * probability / 100.0).round(2)
  end

  def current_pipeline_stage
    pipeline_opportunities.joins(:pipeline_stage).order(:created_at).last&.pipeline_stage
  end

  def move_to_stage(stage)
    return false unless stage.is_a?(Crm::PipelineStage)
    
    transaction do
      # Remove from current pipeline if exists
      pipeline_opportunities.destroy_all
      
      # Add to new pipeline/stage
      pipeline_opportunities.create!(
        pipeline: stage.pipeline,
        pipeline_stage: stage
      )
      
      log_activity('stage_changed', "Movida para etapa: #{stage.name}")
    end
    
    true
  end

  def add_note(content, user)
    opportunity_notes.create!(
      content: content,
      user: user
    )
  end

  def add_attachment(file, user)
    opportunity_attachments.create!(
      file: file,
      user: user
    )
  end

  private

  def set_default_currency
    self.currency ||= 'USD'
  end

  def log_status_change
    old_status = saved_changes['status'][0]
    new_status = saved_changes['status'][1]
    
    log_activity('status_changed', "Status alterado de #{old_status} para #{new_status}")
  end

  def log_activity(action, description)
    opportunity_activities.create!(
      action: action,
      description: description,
      user: Current.user || created_by_user
    )
  end
end
