# frozen_string_literal: true

class Api::V1::Accounts::Crm::OpportunityNotesController < Api::V1::Accounts::Crm::BaseController
  before_action :set_opportunity
  before_action :set_note, only: [:show, :update, :destroy]

  def index
    @notes = @opportunity.opportunity_notes
                        .includes(:user)
                        .recent

    @notes = @notes.where('content ILIKE ?', "%#{params[:search]}%") if params[:search].present?
    @notes = @notes.where(private: params[:private]) if params[:private].present?
    @notes = @notes.where('created_at >= ?', params[:start_date]) if params[:start_date].present?
    @notes = @notes.where('created_at <= ?', params[:end_date]) if params[:end_date].present?

    # Paginação
    page = params[:page] || 1
    per_page = [params[:per_page]&.to_i || 20, 50].min
    @notes = @notes.page(page).per(per_page)

    render json: {
      data: @notes.map { |note| note_json(note) },
      meta: pagination_meta(@notes)
    }
  end

  def show
    render json: { data: note_json(@note, include_details: true) }
  end

  def create
    @note = @opportunity.opportunity_notes.build(note_params)
    @note.user = current_user

    if @note.save
      # Log da criação da nota
      @opportunity.log_activity(
        activity_type: 'note_created',
        description: "Nova nota adicionada: #{@note.content.truncate(50)}",
        user: current_user
      )

      render json: { 
        data: note_json(@note, include_details: true) 
      }, status: :created
    else
      render json: { errors: @note.errors }, status: :unprocessable_entity
    end
  end

  def update
    if @note.update(note_params)
      # Log da atualização da nota
      @opportunity.log_activity(
        activity_type: 'note_updated',
        description: "Nota atualizada: #{@note.content.truncate(50)}",
        user: current_user
      )

      render json: { 
        data: note_json(@note, include_details: true) 
      }
    else
      render json: { errors: @note.errors }, status: :unprocessable_entity
    end
  end

  def destroy
    content_preview = @note.content.truncate(50)
    @note.destroy

    # Log da exclusão da nota
    @opportunity.log_activity(
      activity_type: 'note_deleted',
      description: "Nota excluída: #{content_preview}",
      user: current_user
    )

    head :no_content
  end

  def bulk_create
    notes_data = params[:notes] || []
    created_notes = []
    errors = []

    ActiveRecord::Base.transaction do
      notes_data.each_with_index do |note_data, index|
        note = @opportunity.opportunity_notes.build(
          note_data.permit(:content, :private)
        )
        note.user = current_user

        if note.save
          created_notes << note
        else
          errors << "Nota #{index + 1}: #{note.errors.full_messages.join(', ')}"
        end
      end
    end

    if errors.empty?
      # Log da criação em lote
      @opportunity.log_activity(
        activity_type: 'notes_bulk_created',
        description: "#{created_notes.count} notas criadas em lote",
        user: current_user
      )

      render json: {
        data: created_notes.map { |note| note_json(note) },
        message: "#{created_notes.count} notas criadas com sucesso"
      }, status: :created
    else
      render json: {
        error: 'Alguns erros ocorreram ao criar notas',
        errors: errors,
        created_count: created_notes.count
      }, status: :unprocessable_entity
    end
  end

  def pin
    if @note.update(pinned: true)
      render json: { 
        data: note_json(@note),
        message: 'Nota fixada com sucesso'
      }
    else
      render json: { errors: @note.errors }, status: :unprocessable_entity
    end
  end

  def unpin
    if @note.update(pinned: false)
      render json: { 
        data: note_json(@note),
        message: 'Nota desfixada com sucesso'
      }
    else
      render json: { errors: @note.errors }, status: :unprocessable_entity
    end
  end

  def search
    query = params[:q]
    return render json: { data: [] } if query.blank?

    @notes = @opportunity.opportunity_notes
                        .includes(:user)
                        .where('content ILIKE ?', "%#{query}%")
                        .recent
                        .limit(20)

    render json: {
      data: @notes.map { |note| note_json(note) },
      query: query,
      total_found: @notes.count
    }
  end

  def statistics
    stats = {
      total_notes: @opportunity.opportunity_notes.count,
      private_notes: @opportunity.opportunity_notes.where(private: true).count,
      public_notes: @opportunity.opportunity_notes.where(private: false).count,
      pinned_notes: @opportunity.opportunity_notes.where(pinned: true).count,
      notes_by_user: @opportunity.opportunity_notes
                                .joins(:user)
                                .group('users.name')
                                .count,
      recent_notes_count: @opportunity.opportunity_notes
                                     .where('created_at >= ?', 7.days.ago)
                                     .count,
      average_note_length: @opportunity.opportunity_notes
                                      .average('LENGTH(content)')&.to_i || 0
    }

    render json: { data: stats }
  end

  def export
    @notes = @opportunity.opportunity_notes
                        .includes(:user)
                        .recent

    # Aplicar filtros se fornecidos
    @notes = @notes.where(private: params[:private]) if params[:private].present?
    @notes = @notes.where('created_at >= ?', params[:start_date]) if params[:start_date].present?
    @notes = @notes.where('created_at <= ?', params[:end_date]) if params[:end_date].present?

    csv_data = generate_csv(@notes)

    send_data csv_data,
              filename: "oportunidade_#{@opportunity.id}_notas_#{Date.current.strftime('%Y%m%d')}.csv",
              type: 'text/csv',
              disposition: 'attachment'
  end

  private

  def set_opportunity
    @opportunity = current_account.crm_opportunities.find(params[:opportunity_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Oportunidade não encontrada' }, status: :not_found
  end

  def set_note
    @note = @opportunity.opportunity_notes.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Nota não encontrada' }, status: :not_found
  end

  def note_params
    params.require(:opportunity_note).permit(:content, :private, :pinned)
  end

  def note_json(note, include_details: false)
    json = {
      id: note.id,
      content: note.content,
      private: note.private,
      pinned: note.pinned,
      user: {
        id: note.user&.id,
        name: note.user&.name,
        email: note.user&.email
      },
      created_at: note.created_at,
      updated_at: note.updated_at,
      formatted_content: note.formatted_content,
      word_count: note.word_count,
      character_count: note.character_count
    }

    if include_details
      json.merge!({
        opportunity: {
          id: note.opportunity.id,
          title: note.opportunity.title
        },
        can_edit: can_edit_note?(note),
        can_delete: can_delete_note?(note)
      })
    end

    json
  end

  def can_edit_note?(note)
    # Usuário pode editar suas próprias notas ou se for admin
    note.user == current_user || current_user.administrator?
  end

  def can_delete_note?(note)
    # Usuário pode excluir suas próprias notas ou se for admin
    note.user == current_user || current_user.administrator?
  end

  def generate_csv(notes)
    require 'csv'

    CSV.generate(headers: true) do |csv|
      csv << [
        'ID',
        'Conteúdo',
        'Privada',
        'Fixada',
        'Usuário',
        'Data de Criação',
        'Última Atualização'
      ]

      notes.each do |note|
        csv << [
          note.id,
          note.content,
          note.private ? 'Sim' : 'Não',
          note.pinned ? 'Sim' : 'Não',
          note.user&.name,
          note.created_at.strftime('%d/%m/%Y %H:%M'),
          note.updated_at.strftime('%d/%m/%Y %H:%M')
        ]
      end
    end
  end
end
