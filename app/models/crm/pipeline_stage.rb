# frozen_string_literal: true

# == Schema Information
#
# Table name: crm_pipeline_stages
#
#  id          :bigint           not null, primary key
#  name        :string           not null
#  description :text
#  pipeline_id :bigint           not null
#  position    :integer          default(0), not null
#  is_active   :boolean          default(TRUE), not null
#  color       :string           default("#3498db")
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#

class Crm::PipelineStage < ApplicationRecord
  belongs_to :pipeline, class_name: 'Crm::Pipeline'
  has_many :opportunities, class_name: 'Crm::Opportunity', dependent: :nullify

  validates :name, presence: true, length: { maximum: 255 }
  validates :pipeline_id, presence: true
  validates :position, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :color, format: { with: /\A#[0-9A-Fa-f]{6}\z/, message: 'deve ser uma cor hexadecimal válida' }
  validates :name, uniqueness: { scope: :pipeline_id, case_sensitive: false }

  scope :active, -> { where(is_active: true) }
  scope :inactive, -> { where(is_active: false) }
  scope :by_pipeline, ->(pipeline_id) { where(pipeline_id: pipeline_id) }
  scope :ordered, -> { order(:position, :name) }

  before_validation :set_default_position, on: :create
  before_validation :set_default_color, on: :create

  def activate!
    update!(is_active: true)
  end

  def deactivate!
    update!(is_active: false)
  end

  def total_opportunities
    opportunities.count
  end

  def total_value
    opportunities.sum(:value)
  end

  def conversion_rate
    return 0 if opportunities.count.zero?
    
    won_opportunities = opportunities.where(status: 'won').count
    (won_opportunities.to_f / opportunities.count * 100).round(2)
  end

  def move_to_position(new_position)
    transaction do
      if new_position < position
        # Moving up - shift others down
        pipeline.pipeline_stages.where('position >= ? AND position < ?', new_position, position)
                .update_all('position = position + 1')
      elsif new_position > position
        # Moving down - shift others up
        pipeline.pipeline_stages.where('position > ? AND position <= ?', position, new_position)
                .update_all('position = position - 1')
      end
      
      update!(position: new_position)
    end
  end

  def next_stage
    pipeline.pipeline_stages.active.where('position > ?', position).ordered.first
  end

  def previous_stage
    pipeline.pipeline_stages.active.where('position < ?', position).ordered.last
  end

  private

  def set_default_position
    return if position.present?
    
    max_position = pipeline&.pipeline_stages&.maximum(:position) || -1
    self.position = max_position + 1
  end

  def set_default_color
    return if color.present?
    
    colors = ['#3498db', '#e74c3c', '#2ecc71', '#f39c12', '#9b59b6', '#1abc9c', '#34495e', '#e67e22']
    used_colors = pipeline&.pipeline_stages&.pluck(:color) || []
    available_colors = colors - used_colors
    
    self.color = available_colors.first || colors.sample
  end
end
