# frozen_string_literal: true

# == Schema Information
#
# Table name: crm_opportunity_notes
#
#  id             :bigint           not null, primary key
#  opportunity_id :bigint           not null
#  user_id        :bigint
#  content        :text             not null
#  note_type      :integer          default("general"), not null
#  private        :boolean          default(false)
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#

class Crm::OpportunityNote < ApplicationRecord
  belongs_to :opportunity, class_name: 'Crm::Opportunity'
  belongs_to :user, optional: true

  validates :content, presence: true, length: { minimum: 1, maximum: 10000 }
  validates :opportunity_id, presence: true
  validates :note_type, presence: true

  enum note_type: {
    general: 0,
    call: 1,
    meeting: 2,
    email: 3,
    task: 4,
    follow_up: 5,
    internal: 6,
    client_feedback: 7,
    proposal: 8,
    negotiation: 9
  }

  scope :by_opportunity, ->(opportunity_id) { where(opportunity_id: opportunity_id) }
  scope :by_user, ->(user_id) { where(user_id: user_id) }
  scope :by_type, ->(type) { where(note_type: type) }
  scope :public_notes, -> { where(private: false) }
  scope :private_notes, -> { where(private: true) }
  scope :recent, -> { order(created_at: :desc) }
  scope :oldest, -> { order(created_at: :asc) }
  scope :today, -> { where(created_at: Date.current.beginning_of_day..Date.current.end_of_day) }
  scope :this_week, -> { where(created_at: 1.week.ago..Time.current) }
  scope :this_month, -> { where(created_at: 1.month.ago..Time.current) }

  after_create :log_note_activity
  after_update :log_note_update, if: :saved_change_to_content?

  def self.create_with_activity(opportunity, user, content, note_type: :general, private: false)
    note = create!(
      opportunity: opportunity,
      user: user,
      content: content,
      note_type: note_type,
      private: private
    )

    # Activity is logged via after_create callback
    note
  end

  def note_type_name
    I18n.t("crm.opportunity_notes.types.#{note_type}", default: note_type.humanize)
  end

  def note_type_icon
    case note_type.to_sym
    when :general
      'chat-bubble-left'
    when :call
      'phone'
    when :meeting
      'calendar'
    when :email
      'envelope'
    when :task
      'check-circle'
    when :follow_up
      'clock'
    when :internal
      'lock-closed'
    when :client_feedback
      'star'
    when :proposal
      'document-text'
    when :negotiation
      'handshake'
    else
      'chat-bubble-left'
    end
  end

  def note_type_color
    case note_type.to_sym
    when :general
      'gray'
    when :call
      'blue'
    when :meeting
      'green'
    when :email
      'purple'
    when :task
      'yellow'
    when :follow_up
      'orange'
    when :internal
      'red'
    when :client_feedback
      'pink'
    when :proposal
      'indigo'
    when :negotiation
      'teal'
    else
      'gray'
    end
  end

  def author_name
    user&.name || 'Sistema'
  end

  def author_initials
    return 'S' unless user&.name

    user.name.split.map(&:first).join.upcase[0..1]
  end

  def content_preview(limit = 100)
    return content if content.length <= limit

    "#{content[0..limit-1]}..."
  end

  def formatted_content
    # Simple formatting - can be enhanced with markdown support
    content.gsub(/\n/, '<br>').html_safe
  end

  def time_ago
    I18n.l(created_at, format: :short)
  end

  def editable_by?(current_user)
    return false unless current_user
    return true if current_user == user
    return true if current_user.admin?
    
    # Allow editing within 15 minutes of creation
    created_at > 15.minutes.ago
  end

  def can_be_viewed_by?(current_user)
    return false unless current_user
    return true unless private?
    return true if current_user == user
    return true if current_user.admin?
    
    # Check if user has access to the opportunity
    opportunity.can_be_viewed_by?(current_user)
  end

  def visibility_label
    private? ? 'Privada' : 'Pública'
  end

  def visibility_icon
    private? ? 'lock-closed' : 'eye'
  end

  def word_count
    content.split.size
  end

  def character_count
    content.length
  end

  def reading_time_minutes
    # Average reading speed: 200 words per minute
    (word_count / 200.0).ceil
  end

  def has_mentions?
    content.include?('@')
  end

  def mentioned_users
    return [] unless has_mentions?

    # Extract @username mentions
    mentions = content.scan(/@(\w+)/).flatten
    User.where(username: mentions)
  end

  def self.search(query)
    return all if query.blank?

    where("content ILIKE ?", "%#{query}%")
  end

  def self.by_date_range(start_date, end_date)
    where(created_at: start_date.beginning_of_day..end_date.end_of_day)
  end

  def self.statistics_for_opportunity(opportunity)
    notes = by_opportunity(opportunity.id)
    
    {
      total_count: notes.count,
      public_count: notes.public_notes.count,
      private_count: notes.private_notes.count,
      by_type: notes.group(:note_type).count,
      by_user: notes.joins(:user).group('users.name').count,
      recent_activity: notes.recent.limit(5),
      total_words: notes.sum { |note| note.word_count },
      average_length: notes.average('LENGTH(content)')&.to_i || 0
    }
  end

  private

  def log_note_activity
    opportunity.opportunity_activities.create!(
      user: user,
      action: 'note_added',
      description: "Nova nota #{note_type_name.downcase} adicionada",
      metadata: {
        note_id: id,
        note_type: note_type,
        note_preview: content_preview(50),
        private: private?
      }
    )
  end

  def log_note_update
    opportunity.opportunity_activities.create!(
      user: Current.user || user,
      action: 'note_updated',
      description: "Nota #{note_type_name.downcase} atualizada",
      metadata: {
        note_id: id,
        note_type: note_type,
        note_preview: content_preview(50),
        private: private?
      }
    )
  end
end
