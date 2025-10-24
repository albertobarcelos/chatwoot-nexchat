# frozen_string_literal: true

# == Schema Information
#
# Table name: crm_pipelines
#
#  id          :bigint           not null, primary key
#  name        :string           not null
#  description :text
#  account_id  :bigint           not null
#  is_active   :boolean          default(TRUE), not null
#  position    :integer          default(0), not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#

class Crm::Pipeline < ApplicationRecord
  belongs_to :account
  has_many :pipeline_stages, class_name: 'Crm::PipelineStage', dependent: :destroy
  has_many :pipeline_opportunities, class_name: 'Crm::PipelineOpportunity', dependent: :destroy
  has_many :opportunities, through: :pipeline_opportunities, class_name: 'Crm::Opportunity'

  validates :name, presence: true, length: { maximum: 255 }
  validates :account_id, presence: true
  validates :position, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }

  scope :active, -> { where(is_active: true) }
  scope :inactive, -> { where(is_active: false) }
  scope :by_account, ->(account_id) { where(account_id: account_id) }
  scope :ordered, -> { order(:position, :name) }

  before_validation :set_default_position, on: :create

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
        account.crm_pipelines.where('position >= ? AND position < ?', new_position, position)
               .update_all('position = position + 1')
      elsif new_position > position
        # Moving down - shift others up
        account.crm_pipelines.where('position > ? AND position <= ?', position, new_position)
               .update_all('position = position - 1')
      end
      
      update!(position: new_position)
    end
  end

  private

  def set_default_position
    return if position.present?
    
    max_position = account&.crm_pipelines&.maximum(:position) || -1
    self.position = max_position + 1
  end
end
