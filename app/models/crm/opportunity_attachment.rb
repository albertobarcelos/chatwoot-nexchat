# frozen_string_literal: true

# == Schema Information
#
# Table name: crm_opportunity_attachments
#
#  id             :bigint           not null, primary key
#  opportunity_id :bigint           not null
#  user_id        :bigint
#  filename       :string           not null
#  file_type      :string
#  file_size      :bigint
#  content_type   :string
#  file_url       :string
#  description    :text
#  private        :boolean          default(false)
#  created_at     :datetime         not null
#  updated_at     :datetime         not null
#

class Crm::OpportunityAttachment < ApplicationRecord
  belongs_to :opportunity, class_name: 'Crm::Opportunity'
  belongs_to :user, optional: true

  validates :filename, presence: true, length: { maximum: 255 }
  validates :file_url, presence: true
  validates :opportunity_id, presence: true
  validates :file_size, presence: true, numericality: { greater_than: 0 }
  validates :content_type, presence: true

  scope :by_opportunity, ->(opportunity_id) { where(opportunity_id: opportunity_id) }
  scope :by_user, ->(user_id) { where(user_id: user_id) }
  scope :by_file_type, ->(type) { where(file_type: type) }
  scope :public_attachments, -> { where(private: false) }
  scope :private_attachments, -> { where(private: true) }
  scope :recent, -> { order(created_at: :desc) }
  scope :oldest, -> { order(created_at: :asc) }
  scope :images, -> { where(content_type: ['image/jpeg', 'image/png', 'image/gif', 'image/webp']) }
  scope :documents, -> { where(content_type: ['application/pdf', 'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document']) }
  scope :spreadsheets, -> { where(content_type: ['application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']) }

  # File size limits (in bytes)
  MAX_FILE_SIZE = 50.megabytes
  MAX_IMAGE_SIZE = 10.megabytes
  MAX_DOCUMENT_SIZE = 25.megabytes

  # Allowed file types
  ALLOWED_IMAGE_TYPES = %w[image/jpeg image/png image/gif image/webp].freeze
  ALLOWED_DOCUMENT_TYPES = %w[
    application/pdf
    application/msword
    application/vnd.openxmlformats-officedocument.wordprocessingml.document
    application/vnd.ms-excel
    application/vnd.openxmlformats-officedocument.spreadsheetml.sheet
    application/vnd.ms-powerpoint
    application/vnd.openxmlformats-officedocument.presentationml.presentation
    text/plain
    text/csv
  ].freeze

  ALLOWED_CONTENT_TYPES = (ALLOWED_IMAGE_TYPES + ALLOWED_DOCUMENT_TYPES).freeze

  validates :content_type, inclusion: { in: ALLOWED_CONTENT_TYPES }
  validate :validate_file_size_limits

  before_validation :set_file_type
  before_validation :extract_file_extension
  after_create :log_attachment_activity

  def self.create_with_activity(opportunity, user, file_params)
    attachment = create!(
      opportunity: opportunity,
      user: user,
      **file_params
    )

    # Activity is logged via after_create callback
    attachment
  end

  def file_extension
    return '' unless filename.present?

    File.extname(filename).downcase
  end

  def file_type_category
    return 'image' if image?
    return 'document' if document?
    return 'spreadsheet' if spreadsheet?
    return 'presentation' if presentation?
    return 'text' if text_file?
    
    'other'
  end

  def image?
    ALLOWED_IMAGE_TYPES.include?(content_type)
  end

  def document?
    %w[application/pdf application/msword application/vnd.openxmlformats-officedocument.wordprocessingml.document].include?(content_type)
  end

  def spreadsheet?
    %w[application/vnd.ms-excel application/vnd.openxmlformats-officedocument.spreadsheetml.sheet].include?(content_type)
  end

  def presentation?
    %w[application/vnd.ms-powerpoint application/vnd.openxmlformats-officedocument.presentationml.presentation].include?(content_type)
  end

  def text_file?
    %w[text/plain text/csv].include?(content_type)
  end

  def pdf?
    content_type == 'application/pdf'
  end

  def file_type_icon
    case file_type_category
    when 'image'
      'photo'
    when 'document'
      'document-text'
    when 'spreadsheet'
      'table-cells'
    when 'presentation'
      'presentation-chart-bar'
    when 'text'
      'document'
    else
      'paper-clip'
    end
  end

  def file_type_color
    case file_type_category
    when 'image'
      'green'
    when 'document'
      'red'
    when 'spreadsheet'
      'blue'
    when 'presentation'
      'orange'
    when 'text'
      'gray'
    else
      'purple'
    end
  end

  def formatted_file_size
    return '0 B' if file_size.blank? || file_size.zero?

    units = %w[B KB MB GB TB]
    size = file_size.to_f
    unit_index = 0

    while size >= 1024 && unit_index < units.length - 1
      size /= 1024.0
      unit_index += 1
    end

    "#{size.round(1)} #{units[unit_index]}"
  end

  def uploader_name
    user&.name || 'Sistema'
  end

  def uploader_initials
    return 'S' unless user&.name

    user.name.split.map(&:first).join.upcase[0..1]
  end

  def time_ago
    I18n.l(created_at, format: :short)
  end

  def can_be_viewed_by?(current_user)
    return false unless current_user
    return true unless private?
    return true if current_user == user
    return true if current_user.admin?
    
    # Check if user has access to the opportunity
    opportunity.can_be_viewed_by?(current_user)
  end

  def can_be_deleted_by?(current_user)
    return false unless current_user
    return true if current_user == user
    return true if current_user.admin?
    
    # Allow deletion within 1 hour of upload
    created_at > 1.hour.ago
  end

  def visibility_label
    private? ? 'Privado' : 'Público'
  end

  def visibility_icon
    private? ? 'lock-closed' : 'eye'
  end

  def download_url
    file_url
  end

  def preview_available?
    image? || pdf?
  end

  def thumbnail_url
    return nil unless image?
    
    # This would typically be generated by your file storage service
    # For now, return the original file URL
    file_url
  end

  def self.total_size_for_opportunity(opportunity)
    by_opportunity(opportunity.id).sum(:file_size)
  end

  def self.count_by_type_for_opportunity(opportunity)
    by_opportunity(opportunity.id)
      .group(:file_type)
      .count
  end

  def self.recent_for_opportunity(opportunity, limit = 5)
    by_opportunity(opportunity.id)
      .recent
      .limit(limit)
  end

  def self.search_by_filename(query)
    return all if query.blank?

    where("filename ILIKE ?", "%#{query}%")
  end

  def self.by_date_range(start_date, end_date)
    where(created_at: start_date.beginning_of_day..end_date.end_of_day)
  end

  def self.statistics_for_opportunity(opportunity)
    attachments = by_opportunity(opportunity.id)
    
    {
      total_count: attachments.count,
      total_size: attachments.sum(:file_size),
      public_count: attachments.public_attachments.count,
      private_count: attachments.private_attachments.count,
      by_type: attachments.group(:file_type).count,
      by_user: attachments.joins(:user).group('users.name').count,
      recent_uploads: attachments.recent.limit(5),
      average_size: attachments.average(:file_size)&.to_i || 0
    }
  end

  private

  def set_file_type
    return unless content_type.present?

    self.file_type = case content_type
                    when *ALLOWED_IMAGE_TYPES
                      'image'
                    when 'application/pdf'
                      'pdf'
                    when /application\/.*word.*/
                      'document'
                    when /application\/.*excel.*/, /application\/.*spreadsheet.*/
                      'spreadsheet'
                    when /application\/.*powerpoint.*/, /application\/.*presentation.*/
                      'presentation'
                    when 'text/plain'
                      'text'
                    when 'text/csv'
                      'csv'
                    else
                      'other'
                    end
  end

  def extract_file_extension
    return unless filename.present?

    extension = File.extname(filename).downcase.delete('.')
    self.file_type ||= extension if extension.present?
  end

  def validate_file_size_limits
    return unless file_size.present?

    if file_size > MAX_FILE_SIZE
      errors.add(:file_size, "não pode ser maior que #{MAX_FILE_SIZE / 1.megabyte}MB")
      return
    end

    if image? && file_size > MAX_IMAGE_SIZE
      errors.add(:file_size, "para imagens não pode ser maior que #{MAX_IMAGE_SIZE / 1.megabyte}MB")
    elsif document? && file_size > MAX_DOCUMENT_SIZE
      errors.add(:file_size, "para documentos não pode ser maior que #{MAX_DOCUMENT_SIZE / 1.megabyte}MB")
    end
  end

  def log_attachment_activity
    opportunity.opportunity_activities.create!(
      user: user,
      action: 'attachment_added',
      description: "Anexo adicionado: #{filename}",
      metadata: {
        attachment_id: id,
        filename: filename,
        file_type: file_type,
        file_size: file_size,
        content_type: content_type,
        private: private?
      }
    )
  end
end
