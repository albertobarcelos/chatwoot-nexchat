# frozen_string_literal: true

class Api::V1::Accounts::Crm::OpportunityActivitiesController < Api::V1::Accounts::Crm::BaseController
  before_action :set_opportunity
  before_action :set_activity, only: [:show, :update, :destroy]

  def index
    @activities = @opportunity.opportunity_activities
                             .includes(:user)
                             .recent

    @activities = @activities.where(activity_type: params[:activity_type]) if params[:activity_type].present?
    @activities = @activities.where('description ILIKE ?', "%#{params[:search]}%") if params[:search].present?
    @activities = @activities.where('created_at >= ?', params[:start_date]) if params[:start_date].present?
    @activities = @activities.where('created_at <= ?', params[:end_date]) if params[:end_date].present?

    # Paginação
    page = params[:page] || 1
    per_page = [params[:per_page]&.to_i || 20, 50].min
    @activities = @activities.page(page).per(per_page)

    render json: {
      data: @activities.map { |activity| activity_json(activity) },
      meta: pagination_meta(@activities)
    }
  end

  def show
    render json: { data: activity_json(@activity, include_details: true) }
  end

  def create
    @activity = @opportunity.opportunity_activities.build(activity_params)
    @activity.user = current_user

    if @activity.save
      render json: { 
        data: activity_json(@activity, include_details: true) 
      }, status: :created
    else
      render json: { errors: @activity.errors }, status: :unprocessable_entity
    end
  end

  def update
    if @activity.update(activity_params)
      render json: { 
        data: activity_json(@activity, include_details: true) 
      }
    else
      render json: { errors: @activity.errors }, status: :unprocessable_entity
    end
  end

  def destroy
    @activity.destroy
    head :no_content
  end

  def bulk_create
    activities_data = params[:activities] || []
    created_activities = []
    errors = []

    ActiveRecord::Base.transaction do
      activities_data.each_with_index do |activity_data, index|
        activity = @opportunity.opportunity_activities.build(
          activity_data.permit(:activity_type, :description, :metadata)
        )
        activity.user = current_user

        if activity.save
          created_activities << activity
        else
          errors << "Atividade #{index + 1}: #{activity.errors.full_messages.join(', ')}"
        end
      end
    end

    if errors.empty?
      render json: {
        data: created_activities.map { |activity| activity_json(activity) },
        message: "#{created_activities.count} atividades criadas com sucesso"
      }, status: :created
    else
      render json: {
        error: 'Alguns erros ocorreram ao criar atividades',
        errors: errors,
        created_count: created_activities.count
      }, status: :unprocessable_entity
    end
  end

  def timeline
    @activities = @opportunity.opportunity_activities
                             .includes(:user)
                             .recent
                             .limit(50)

    timeline_data = @activities.group_by { |activity| activity.created_at.to_date }
                              .map do |date, activities|
      {
        date: date,
        activities: activities.map { |activity| activity_json(activity) }
      }
    end

    render json: { data: timeline_data }
  end

  def statistics
    stats = {
      total_activities: @opportunity.opportunity_activities.count,
      activities_by_type: @opportunity.opportunity_activities.group(:activity_type).count,
      activities_by_user: @opportunity.opportunity_activities
                                     .joins(:user)
                                     .group('users.name')
                                     .count,
      recent_activity_count: @opportunity.opportunity_activities
                                        .where('created_at >= ?', 7.days.ago)
                                        .count,
      activity_frequency: calculate_activity_frequency
    }

    render json: { data: stats }
  end

  def export
    @activities = @opportunity.opportunity_activities
                             .includes(:user)
                             .recent

    # Aplicar filtros se fornecidos
    @activities = @activities.where(activity_type: params[:activity_type]) if params[:activity_type].present?
    @activities = @activities.where('created_at >= ?', params[:start_date]) if params[:start_date].present?
    @activities = @activities.where('created_at <= ?', params[:end_date]) if params[:end_date].present?

    csv_data = generate_csv(@activities)

    send_data csv_data,
              filename: "oportunidade_#{@opportunity.id}_atividades_#{Date.current.strftime('%Y%m%d')}.csv",
              type: 'text/csv',
              disposition: 'attachment'
  end

  private

  def set_opportunity
    @opportunity = current_account.crm_opportunities.find(params[:opportunity_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Oportunidade não encontrada' }, status: :not_found
  end

  def set_activity
    @activity = @opportunity.opportunity_activities.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Atividade não encontrada' }, status: :not_found
  end

  def activity_params
    params.require(:opportunity_activity).permit(
      :activity_type, :description, metadata: {}
    )
  end

  def activity_json(activity, include_details: false)
    json = {
      id: activity.id,
      activity_type: activity.activity_type,
      description: activity.description,
      metadata: activity.metadata,
      user: {
        id: activity.user&.id,
        name: activity.user&.name,
        email: activity.user&.email
      },
      created_at: activity.created_at,
      updated_at: activity.updated_at
    }

    if include_details
      json.merge!({
        opportunity: {
          id: activity.opportunity.id,
          title: activity.opportunity.title
        }
      })
    end

    json
  end

  def calculate_activity_frequency
    last_30_days = 30.days.ago.beginning_of_day..Time.current
    activities_count = @opportunity.opportunity_activities
                                  .where(created_at: last_30_days)
                                  .count

    return 0 if activities_count.zero?
    (activities_count.to_f / 30).round(2)
  end

  def generate_csv(activities)
    require 'csv'

    CSV.generate(headers: true) do |csv|
      csv << [
        'ID',
        'Tipo de Atividade',
        'Descrição',
        'Usuário',
        'Data de Criação',
        'Metadata'
      ]

      activities.each do |activity|
        csv << [
          activity.id,
          activity.activity_type,
          activity.description,
          activity.user&.name,
          activity.created_at.strftime('%d/%m/%Y %H:%M'),
          activity.metadata.to_json
        ]
      end
    end
  end
end
