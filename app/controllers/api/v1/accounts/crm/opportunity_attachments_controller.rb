# frozen_string_literal: true

class Api::V1::Accounts::Crm::OpportunityAttachmentsController < Api::V1::Accounts::Crm::BaseController
  before_action :set_opportunity
  before_action :set_attachment, only: [:show, :update, :destroy, :download]

  def index
    @attachments = @opportunity.opportunity_attachments
                              .includes(:user)
                              .recent

    @attachments = @attachments.where('file_name ILIKE ?', "%#{params[:search]}%") if params[:search].present?
    @attachments = @attachments.where(file_type: params[:file_type]) if params[:file_type].present?
    @attachments = @attachments.where('created_at >= ?', params[:start_date]) if params[:start_date].present?
    @attachments = @attachments.where('created_at <= ?', params[:end_date]) if params[:end_date].present?

    # Paginação
    page = params[:page] || 1
    per_page = [params[:per_page]&.to_i || 20, 50].min
    @attachments = @attachments.page(page).per(per_page)

    render json: {
      data: @attachments.map { |attachment| attachment_json(attachment) },
      meta: pagination_meta(@attachments)
    }
  end

  def show
    render json: { data: attachment_json(@attachment, include_details: true) }
  end

  def create
    @attachment = @opportunity.opportunity_attachments.build(attachment_params)
    @attachment.user = current_user

    if @attachment.save
      # Log da criação do anexo
      @opportunity.log_activity(
        activity_type: 'attachment_added',
        description: "Anexo adicionado: #{@attachment.file_name}",
        user: current_user
      )

      render json: { 
        data: attachment_json(@attachment, include_details: true) 
      }, status: :created
    else
      render json: { errors: @attachment.errors }, status: :unprocessable_entity
    end
  end

  def update
    if @attachment.update(attachment_params.except(:file_data))
      render json: { 
        data: attachment_json(@attachment, include_details: true) 
      }
    else
      render json: { errors: @attachment.errors }, status: :unprocessable_entity
    end
  end

  def destroy
    file_name = @attachment.file_name
    @attachment.destroy

    # Log da exclusão do anexo
    @opportunity.log_activity(
      activity_type: 'attachment_removed',
      description: "Anexo removido: #{file_name}",
      user: current_user
    )

    head :no_content
  end

  def download
    if @attachment.file_data.present?
      send_data @attachment.file_data,
                filename: @attachment.file_name,
                type: @attachment.content_type,
                disposition: 'attachment'
    else
      render json: { error: 'Arquivo não encontrado' }, status: :not_found
    end
  end

  def bulk_upload
    uploaded_files = params[:files] || []
    created_attachments = []
    errors = []

    uploaded_files.each_with_index do |file, index|
      attachment = @opportunity.opportunity_attachments.build(
        file_name: file.original_filename,
        file_size: file.size,
        content_type: file.content_type,
        file_data: file.read,
        user: current_user
      )

      if attachment.save
        created_attachments << attachment
      else
        errors << "Arquivo #{index + 1} (#{file.original_filename}): #{attachment.errors.full_messages.join(', ')}"
      end
    end

    if errors.empty?
      # Log do upload em lote
      @opportunity.log_activity(
        activity_type: 'attachments_bulk_uploaded',
        description: "#{created_attachments.count} anexos enviados em lote",
        user: current_user
      )

      render json: {
        data: created_attachments.map { |attachment| attachment_json(attachment) },
        message: "#{created_attachments.count} anexos enviados com sucesso"
      }, status: :created
    else
      render json: {
        error: 'Alguns erros ocorreram no upload',
        errors: errors,
        uploaded_count: created_attachments.count
      }, status: :unprocessable_entity
    end
  end

  def bulk_delete
    attachment_ids = params[:attachment_ids] || []
    deleted_count = 0
    errors = []

    ActiveRecord::Base.transaction do
      attachment_ids.each do |attachment_id|
        attachment = @opportunity.opportunity_attachments.find(attachment_id)
        
        if attachment.destroy
          deleted_count += 1
        else
          errors << "Erro ao excluir anexo #{attachment.file_name}"
        end
      end
    end

    if errors.empty?
      # Log da exclusão em lote
      @opportunity.log_activity(
        activity_type: 'attachments_bulk_deleted',
        description: "#{deleted_count} anexos excluídos em lote",
        user: current_user
      )

      render json: { 
        message: "#{deleted_count} anexos excluídos com sucesso",
        deleted_count: deleted_count
      }
    else
      render json: { 
        error: 'Alguns erros ocorreram na exclusão',
        errors: errors,
        deleted_count: deleted_count
      }, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotFound => e
    render json: { error: 'Anexo não encontrado' }, status: :not_found
  end

  def statistics
    stats = {
      total_attachments: @opportunity.opportunity_attachments.count,
      total_size: @opportunity.opportunity_attachments.sum(:file_size),
      average_size: @opportunity.opportunity_attachments.average(:file_size)&.to_i || 0,
      attachments_by_type: @opportunity.opportunity_attachments.group(:file_type).count,
      attachments_by_user: @opportunity.opportunity_attachments
                                      .joins(:user)
                                      .group('users.name')
                                      .count,
      recent_attachments_count: @opportunity.opportunity_attachments
                                           .where('created_at >= ?', 7.days.ago)
                                           .count,
      largest_file: largest_file_info,
      file_type_distribution: file_type_distribution
    }

    render json: { data: stats }
  end

  def preview
    if @attachment.can_preview?
      preview_data = @attachment.generate_preview
      
      render json: {
        data: {
          preview_available: true,
          preview_type: @attachment.preview_type,
          preview_data: preview_data
        }
      }
    else
      render json: {
        data: {
          preview_available: false,
          message: 'Preview não disponível para este tipo de arquivo'
        }
      }
    end
  end

  def search
    query = params[:q]
    return render json: { data: [] } if query.blank?

    @attachments = @opportunity.opportunity_attachments
                              .includes(:user)
                              .where('file_name ILIKE ? OR description ILIKE ?', "%#{query}%", "%#{query}%")
                              .recent
                              .limit(20)

    render json: {
      data: @attachments.map { |attachment| attachment_json(attachment) },
      query: query,
      total_found: @attachments.count
    }
  end

  private

  def set_opportunity
    @opportunity = current_account.crm_opportunities.find(params[:opportunity_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Oportunidade não encontrada' }, status: :not_found
  end

  def set_attachment
    @attachment = @opportunity.opportunity_attachments.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Anexo não encontrado' }, status: :not_found
  end

  def attachment_params
    params.require(:opportunity_attachment).permit(
      :file_name, :file_size, :content_type, :file_data, :description
    )
  end

  def attachment_json(attachment, include_details: false)
    json = {
      id: attachment.id,
      file_name: attachment.file_name,
      file_size: attachment.file_size,
      content_type: attachment.content_type,
      description: attachment.description,
      file_type: attachment.file_type,
      user: {
        id: attachment.user&.id,
        name: attachment.user&.name,
        email: attachment.user&.email
      },
      created_at: attachment.created_at,
      updated_at: attachment.updated_at,
      formatted_size: attachment.formatted_size,
      file_extension: attachment.file_extension,
      is_image: attachment.image?,
      is_document: attachment.document?,
      can_preview: attachment.can_preview?,
      download_url: download_api_v1_accounts_crm_opportunity_attachment_path(
        account_id: current_account.id,
        opportunity_id: @opportunity.id,
        id: attachment.id
      )
    }

    if include_details
      json.merge!({
        opportunity: {
          id: attachment.opportunity.id,
          title: attachment.opportunity.title
        },
        can_edit: can_edit_attachment?(attachment),
        can_delete: can_delete_attachment?(attachment)
      })
    end

    json
  end

  def can_edit_attachment?(attachment)
    # Usuário pode editar seus próprios anexos ou se for admin
    attachment.user == current_user || current_user.administrator?
  end

  def can_delete_attachment?(attachment)
    # Usuário pode excluir seus próprios anexos ou se for admin
    attachment.user == current_user || current_user.administrator?
  end

  def largest_file_info
    largest = @opportunity.opportunity_attachments.order(file_size: :desc).first
    return nil unless largest

    {
      id: largest.id,
      file_name: largest.file_name,
      file_size: largest.file_size,
      formatted_size: largest.formatted_size
    }
  end

  def file_type_distribution
    total = @opportunity.opportunity_attachments.count
    return {} if total.zero?

    @opportunity.opportunity_attachments
                .group(:file_type)
                .count
                .transform_values { |count| ((count.to_f / total) * 100).round(2) }
  end
end
