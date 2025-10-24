# frozen_string_literal: true

# == Schema Information
#
# Table name: crm_pipeline_opportunities
#
#  id                 :bigint           not null, primary key
#  pipeline_id        :bigint           not null
#  opportunity_id     :bigint           not null
#  pipeline_stage_id  :bigint
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#

class Crm::PipelineOpportunity < ApplicationRecord
  belongs_to :pipeline, class_name: 'Crm::Pipeline'
  belongs_to :opportunity, class_name: 'Crm::Opportunity'
  belongs_to :pipeline_stage, class_name: 'Crm::PipelineStage', optional: true

  validates :pipeline_id, presence: true
  validates :opportunity_id, presence: true
  validates :opportunity_id, uniqueness: { scope: :pipeline_id }

  scope :by_pipeline, ->(pipeline_id) { where(pipeline_id: pipeline_id) }
  scope :by_stage, ->(stage_id) { where(pipeline_stage_id: stage_id) }
  scope :without_stage, -> { where(pipeline_stage_id: nil) }
  scope :recent, -> { order(created_at: :desc) }

  before_validation :set_default_stage, on: :create
  after_create :log_pipeline_entry
  after_update :log_stage_change, if: :saved_change_to_pipeline_stage_id?

  def move_to_stage(new_stage)
    return false unless new_stage.pipeline == pipeline
    
    update(pipeline_stage: new_stage)
  end

  def next_stage
    return nil unless pipeline_stage
    
    pipeline.pipeline_stages.active
            .where('position > ?', pipeline_stage.position)
            .ordered.first
  end

  def previous_stage
    return nil unless pipeline_stage
    
    pipeline.pipeline_stages.active
            .where('position < ?', pipeline_stage.position)
            .ordered.last
  end

  def stage_name
    pipeline_stage&.name || 'Sem etapa'
  end

  def stage_position
    pipeline_stage&.position || 0
  end

  def can_move_to_next_stage?
    next_stage.present?
  end

  def can_move_to_previous_stage?
    previous_stage.present?
  end

  def move_to_next_stage!
    return false unless can_move_to_next_stage?
    
    move_to_stage(next_stage)
  end

  def move_to_previous_stage!
    return false unless can_move_to_previous_stage?
    
    move_to_stage(previous_stage)
  end

  private

  def set_default_stage
    return if pipeline_stage.present?
    
    # Set to first stage of the pipeline
    self.pipeline_stage = pipeline.pipeline_stages.active.ordered.first
  end

  def log_pipeline_entry
    opportunity.opportunity_activities.create!(
      action: 'pipeline_entry',
      description: "Adicionada ao pipeline: #{pipeline.name}",
      user: Current.user || opportunity.created_by_user
    )
  end

  def log_stage_change
    return unless saved_change_to_pipeline_stage_id?
    
    old_stage_id, new_stage_id = saved_change_to_pipeline_stage_id
    old_stage = old_stage_id ? Crm::PipelineStage.find(old_stage_id) : nil
    new_stage = new_stage_id ? Crm::PipelineStage.find(new_stage_id) : nil
    
    old_name = old_stage&.name || 'Sem etapa'
    new_name = new_stage&.name || 'Sem etapa'
    
    opportunity.opportunity_activities.create!(
      action: 'stage_changed',
      description: "Etapa alterada de '#{old_name}' para '#{new_name}'",
      user: Current.user || opportunity.created_by_user
    )
  end
end
