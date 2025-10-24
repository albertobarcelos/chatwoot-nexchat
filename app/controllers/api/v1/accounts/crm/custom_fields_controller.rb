# frozen_string_literal: true

class Api::V1::Accounts::Crm::CustomFieldsController < Api::V1::Accounts::Crm::BaseController
  before_action :set_custom_field, only: [:show, :update, :destroy, :reorder]

  def index
    @custom_fields = current_account.crm_custom_fields
                                   .ordered

    @custom_fields = @custom_fields.where('label ILIKE ?', "%#{params[:search]}%") if params[:search].present?
    @custom_fields = @custom_fields.where(field_type: params[:field_type]) if params[:field_type].present?
    @custom_fields = @custom_fields.where(required: params[:required]) if params[:required].present?
    @custom_fields = @custom_fields.where(active: params[:active]) if params[:active].present?

    render json: {
      data: @custom_fields.map { |field| custom_field_json(field) }
    }
  end

  def show
    render json: { data: custom_field_json(@custom_field, include_details: true) }
  end

  def create
    @custom_field = current_account.crm_custom_fields.build(custom_field_params)

    if @custom_field.save
      render json: { 
        data: custom_field_json(@custom_field, include_details: true) 
      }, status: :created
    else
      render json: { errors: @custom_field.errors }, status: :unprocessable_entity
    end
  end

  def update
    if @custom_field.update(custom_field_params)
      render json: { 
        data: custom_field_json(@custom_field, include_details: true) 
      }
    else
      render json: { errors: @custom_field.errors }, status: :unprocessable_entity
    end
  end

  def destroy
    if @custom_field.can_be_deleted?
      @custom_field.destroy
      head :no_content
    else
      render json: { 
        error: 'Campo customizado não pode ser excluído pois está sendo usado' 
      }, status: :unprocessable_entity
    end
  end

  def reorder
    field_positions = params[:field_positions] || []

    ActiveRecord::Base.transaction do
      field_positions.each_with_index do |field_id, index|
        field = current_account.crm_custom_fields.find(field_id)
        field.update!(position: index)
      end
    end

    render json: { 
      data: current_account.crm_custom_fields.ordered.map { |field| custom_field_json(field) }
    }
  rescue ActiveRecord::RecordNotFound => e
    render json: { error: 'Campo customizado não encontrado' }, status: :not_found
  rescue StandardError => e
    render json: { error: 'Erro ao reordenar campos' }, status: :unprocessable_entity
  end

  def bulk_create
    fields_data = params[:custom_fields] || []
    created_fields = []
    errors = []

    ActiveRecord::Base.transaction do
      fields_data.each_with_index do |field_data, index|
        field = current_account.crm_custom_fields.build(
          field_data.permit(:label, :field_type, :required, :active, :default_value, :validation_rules, :options)
        )

        if field.save
          created_fields << field
        else
          errors << "Campo #{index + 1}: #{field.errors.full_messages.join(', ')}"
        end
      end
    end

    if errors.empty?
      render json: {
        data: created_fields.map { |field| custom_field_json(field) },
        message: "#{created_fields.count} campos criados com sucesso"
      }, status: :created
    else
      render json: {
        error: 'Alguns erros ocorreram ao criar campos',
        errors: errors,
        created_count: created_fields.count
      }, status: :unprocessable_entity
    end
  end

  def bulk_update
    field_ids = params[:field_ids] || []
    update_params = params[:bulk_update] || {}
    
    updated_count = 0
    errors = []

    ActiveRecord::Base.transaction do
      field_ids.each do |field_id|
        field = current_account.crm_custom_fields.find(field_id)
        
        if field.update(update_params.permit(:active, :required))
          updated_count += 1
        else
          errors << "Erro ao atualizar campo #{field.label}"
        end
      end
    end

    if errors.empty?
      render json: { 
        message: "#{updated_count} campos atualizados com sucesso",
        updated_count: updated_count
      }
    else
      render json: { 
        error: 'Alguns erros ocorreram na atualização',
        errors: errors,
        updated_count: updated_count
      }, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotFound => e
    render json: { error: 'Campo não encontrado' }, status: :not_found
  end

  def validate_field
    field_type = params[:field_type]
    value = params[:value]
    validation_rules = params[:validation_rules] || {}

    validation_result = validate_custom_field_value(field_type, value, validation_rules)

    render json: {
      valid: validation_result[:valid],
      errors: validation_result[:errors],
      formatted_value: validation_result[:formatted_value]
    }
  end

  def field_types
    types = {
      text: {
        label: 'Texto',
        description: 'Campo de texto simples',
        validation_options: ['min_length', 'max_length', 'pattern']
      },
      textarea: {
        label: 'Área de Texto',
        description: 'Campo de texto longo',
        validation_options: ['min_length', 'max_length']
      },
      number: {
        label: 'Número',
        description: 'Campo numérico',
        validation_options: ['min_value', 'max_value']
      },
      email: {
        label: 'E-mail',
        description: 'Campo de e-mail com validação',
        validation_options: []
      },
      phone: {
        label: 'Telefone',
        description: 'Campo de telefone',
        validation_options: ['format']
      },
      url: {
        label: 'URL',
        description: 'Campo de URL',
        validation_options: []
      },
      date: {
        label: 'Data',
        description: 'Campo de data',
        validation_options: ['min_date', 'max_date']
      },
      datetime: {
        label: 'Data e Hora',
        description: 'Campo de data e hora',
        validation_options: ['min_datetime', 'max_datetime']
      },
      select: {
        label: 'Seleção',
        description: 'Lista de opções (uma escolha)',
        validation_options: [],
        requires_options: true
      },
      multiselect: {
        label: 'Seleção Múltipla',
        description: 'Lista de opções (múltiplas escolhas)',
        validation_options: ['min_selections', 'max_selections'],
        requires_options: true
      },
      checkbox: {
        label: 'Checkbox',
        description: 'Campo verdadeiro/falso',
        validation_options: []
      },
      currency: {
        label: 'Moeda',
        description: 'Campo monetário',
        validation_options: ['min_value', 'max_value', 'currency']
      }
    }

    render json: { data: types }
  end

  def statistics
    stats = {
      total_fields: current_account.crm_custom_fields.count,
      active_fields: current_account.crm_custom_fields.where(active: true).count,
      required_fields: current_account.crm_custom_fields.where(required: true).count,
      fields_by_type: current_account.crm_custom_fields.group(:field_type).count,
      usage_statistics: calculate_field_usage_stats
    }

    render json: { data: stats }
  end

  def export_schema
    fields = current_account.crm_custom_fields.ordered

    schema = {
      version: '1.0',
      created_at: Time.current.iso8601,
      account_id: current_account.id,
      fields: fields.map do |field|
        {
          label: field.label,
          field_type: field.field_type,
          required: field.required,
          active: field.active,
          position: field.position,
          default_value: field.default_value,
          validation_rules: field.validation_rules,
          options: field.options
        }
      end
    }

    send_data schema.to_json,
              filename: "crm_custom_fields_schema_#{Date.current.strftime('%Y%m%d')}.json",
              type: 'application/json',
              disposition: 'attachment'
  end

  def import_schema
    schema_file = params[:schema_file]
    return render json: { error: 'Arquivo de schema é obrigatório' }, status: :bad_request unless schema_file

    begin
      schema_data = JSON.parse(schema_file.read)
      imported_count = 0
      errors = []

      ActiveRecord::Base.transaction do
        schema_data['fields'].each do |field_data|
          field = current_account.crm_custom_fields.build(
            label: field_data['label'],
            field_type: field_data['field_type'],
            required: field_data['required'],
            active: field_data['active'],
            default_value: field_data['default_value'],
            validation_rules: field_data['validation_rules'],
            options: field_data['options']
          )

          if field.save
            imported_count += 1
          else
            errors << "Campo '#{field_data['label']}': #{field.errors.full_messages.join(', ')}"
          end
        end
      end

      if errors.empty?
        render json: {
          message: "#{imported_count} campos importados com sucesso",
          imported_count: imported_count
        }
      else
        render json: {
          error: 'Alguns erros ocorreram na importação',
          errors: errors,
          imported_count: imported_count
        }, status: :unprocessable_entity
      end

    rescue JSON::ParserError
      render json: { error: 'Arquivo de schema inválido' }, status: :bad_request
    rescue StandardError => e
      render json: { error: 'Erro ao processar importação' }, status: :internal_server_error
    end
  end

  private

  def set_custom_field
    @custom_field = current_account.crm_custom_fields.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Campo customizado não encontrado' }, status: :not_found
  end

  def custom_field_params
    params.require(:custom_field).permit(
      :label, :field_type, :required, :active, :position,
      :default_value, :validation_rules, options: []
    )
  end

  def custom_field_json(field, include_details: false)
    json = {
      id: field.id,
      label: field.label,
      field_type: field.field_type,
      required: field.required,
      active: field.active,
      position: field.position,
      default_value: field.default_value,
      validation_rules: field.validation_rules,
      options: field.options,
      created_at: field.created_at,
      updated_at: field.updated_at
    }

    if include_details
      json.merge!({
        usage_count: calculate_field_usage(field),
        can_be_deleted: field.can_be_deleted?,
        validation_summary: field.validation_summary
      })
    end

    json
  end

  def validate_custom_field_value(field_type, value, validation_rules)
    # Implementar validação baseada no tipo de campo e regras
    case field_type
    when 'email'
      valid = value.match?(/\A[\w+\-.]+@[a-z\d\-]+(\.[a-z\d\-]+)*\.[a-z]+\z/i)
      { valid: valid, errors: valid ? [] : ['E-mail inválido'], formatted_value: value }
    when 'number'
      begin
        num_value = Float(value)
        valid = true
        errors = []
        
        if validation_rules['min_value'] && num_value < validation_rules['min_value'].to_f
          valid = false
          errors << "Valor deve ser maior que #{validation_rules['min_value']}"
        end
        
        if validation_rules['max_value'] && num_value > validation_rules['max_value'].to_f
          valid = false
          errors << "Valor deve ser menor que #{validation_rules['max_value']}"
        end
        
        { valid: valid, errors: errors, formatted_value: num_value }
      rescue ArgumentError
        { valid: false, errors: ['Valor deve ser um número'], formatted_value: value }
      end
    else
      { valid: true, errors: [], formatted_value: value }
    end
  end

  def calculate_field_usage_stats
    # Calcular estatísticas de uso dos campos customizados
    # Implementar baseado na estrutura de dados do Chatwoot
    {}
  end

  def calculate_field_usage(field)
    # Calcular quantas vezes o campo é usado
    # Implementar baseado na estrutura de dados do Chatwoot
    0
  end
end
