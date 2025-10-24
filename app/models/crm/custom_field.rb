# frozen_string_literal: true

# == Schema Information
#
# Table name: crm_custom_fields
#
#  id           :bigint           not null, primary key
#  account_id   :bigint           not null
#  name         :string           not null
#  field_type   :integer          default("text"), not null
#  required     :boolean          default(false)
#  options      :json
#  position     :integer          default(0)
#  active       :boolean          default(true)
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#

class Crm::CustomField < ApplicationRecord
  belongs_to :account
  has_many :opportunity_custom_field_values, 
           class_name: 'Crm::OpportunityCustomFieldValue',
           dependent: :destroy

  validates :name, presence: true, length: { maximum: 100 }
  validates :field_type, presence: true
  validates :position, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :name, uniqueness: { scope: :account_id, case_sensitive: false }

  enum field_type: {
    text: 0,
    textarea: 1,
    number: 2,
    email: 3,
    phone: 4,
    url: 5,
    date: 6,
    datetime: 7,
    select: 8,
    multiselect: 9,
    checkbox: 10,
    currency: 11
  }

  scope :active, -> { where(active: true) }
  scope :by_account, ->(account_id) { where(account_id: account_id) }
  scope :required, -> { where(required: true) }
  scope :optional, -> { where(required: false) }
  scope :ordered, -> { order(:position) }
  scope :by_type, ->(type) { where(field_type: type) }

  before_validation :set_default_position, on: :create
  before_validation :normalize_name
  validate :validate_options_for_select_fields
  validate :validate_field_type_options

  def display_name
    name.humanize
  end

  def select_field?
    %w[select multiselect].include?(field_type)
  end

  def numeric_field?
    %w[number currency].include?(field_type)
  end

  def date_field?
    %w[date datetime].include?(field_type)
  end

  def boolean_field?
    field_type == 'checkbox'
  end

  def text_field?
    %w[text textarea email phone url].include?(field_type)
  end

  def has_options?
    select_field?
  end

  def option_values
    return [] unless has_options?
    return [] unless options.is_a?(Hash)

    options['values'] || []
  end

  def formatted_options
    return [] unless has_options?

    option_values.map do |value|
      {
        label: value.is_a?(Hash) ? value['label'] : value.to_s,
        value: value.is_a?(Hash) ? value['value'] : value.to_s
      }
    end
  end

  def validate_value(value)
    return true if value.blank? && !required?
    return false if value.blank? && required?

    case field_type
    when 'email'
      validate_email_format(value)
    when 'phone'
      validate_phone_format(value)
    when 'url'
      validate_url_format(value)
    when 'number', 'currency'
      validate_numeric_format(value)
    when 'date'
      validate_date_format(value)
    when 'datetime'
      validate_datetime_format(value)
    when 'select'
      validate_select_value(value)
    when 'multiselect'
      validate_multiselect_value(value)
    else
      true
    end
  end

  def format_value_for_display(value)
    return '' if value.blank?

    case field_type
    when 'currency'
      format_currency_value(value)
    when 'date'
      format_date_value(value)
    when 'datetime'
      format_datetime_value(value)
    when 'checkbox'
      value ? 'Sim' : 'Não'
    when 'multiselect'
      format_multiselect_value(value)
    else
      value.to_s
    end
  end

  def move_to_position(new_position)
    return if position == new_position

    transaction do
      if new_position < position
        # Moving up - shift others down
        self.class.where(account: account)
                  .where('position >= ? AND position < ?', new_position, position)
                  .update_all('position = position + 1')
      elsif new_position > position
        # Moving down - shift others up
        self.class.where(account: account)
                  .where('position > ? AND position <= ?', position, new_position)
                  .update_all('position = position - 1')
      end
      
      update!(position: new_position)
    end
  end

  private

  def set_default_position
    return if position.present?

    max_position = self.class.where(account: account).maximum(:position) || -1
    self.position = max_position + 1
  end

  def normalize_name
    return unless name.present?

    self.name = name.strip.titleize
  end

  def validate_options_for_select_fields
    return unless select_field?

    if options.blank? || !options.is_a?(Hash) || option_values.empty?
      errors.add(:options, 'deve conter pelo menos uma opção para campos de seleção')
    end
  end

  def validate_field_type_options
    return unless options.present?

    case field_type
    when 'number', 'currency'
      validate_numeric_options
    when 'text', 'textarea'
      validate_text_options
    end
  end

  def validate_numeric_options
    return unless options.is_a?(Hash)

    if options['min'].present? && options['max'].present?
      min_val = options['min'].to_f
      max_val = options['max'].to_f
      
      if min_val >= max_val
        errors.add(:options, 'valor mínimo deve ser menor que o máximo')
      end
    end
  end

  def validate_text_options
    return unless options.is_a?(Hash)

    if options['max_length'].present?
      max_length = options['max_length'].to_i
      
      if max_length <= 0
        errors.add(:options, 'comprimento máximo deve ser maior que zero')
      end
    end
  end

  def validate_email_format(value)
    URI::MailTo::EMAIL_REGEXP.match?(value.to_s)
  end

  def validate_phone_format(value)
    # Basic phone validation - can be enhanced
    value.to_s.gsub(/[^\d]/, '').length >= 10
  end

  def validate_url_format(value)
    uri = URI.parse(value.to_s)
    uri.is_a?(URI::HTTP) || uri.is_a?(URI::HTTPS)
  rescue URI::InvalidURIError
    false
  end

  def validate_numeric_format(value)
    Float(value.to_s)
    true
  rescue ArgumentError
    false
  end

  def validate_date_format(value)
    Date.parse(value.to_s)
    true
  rescue ArgumentError
    false
  end

  def validate_datetime_format(value)
    DateTime.parse(value.to_s)
    true
  rescue ArgumentError
    false
  end

  def validate_select_value(value)
    option_values.include?(value.to_s)
  end

  def validate_multiselect_value(value)
    return false unless value.is_a?(Array)

    value.all? { |v| option_values.include?(v.to_s) }
  end

  def format_currency_value(value)
    "R$ #{sprintf('%.2f', value.to_f)}"
  end

  def format_date_value(value)
    Date.parse(value.to_s).strftime('%d/%m/%Y')
  rescue ArgumentError
    value.to_s
  end

  def format_datetime_value(value)
    DateTime.parse(value.to_s).strftime('%d/%m/%Y %H:%M')
  rescue ArgumentError
    value.to_s
  end

  def format_multiselect_value(value)
    return '' unless value.is_a?(Array)

    value.join(', ')
  end
end
