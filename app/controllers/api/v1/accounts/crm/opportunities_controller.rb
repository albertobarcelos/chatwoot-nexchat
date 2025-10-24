# frozen_string_literal: true

class Api::V1::Accounts::Crm::OpportunitiesController < Api::V1::Accounts::Crm::BaseController
  before_action :set_opportunity, only: [:show, :update, :destroy, :duplicate, :move_to_stage, :change_status]

  def index
    @opportunities = current_account.crm_opportunities
                                   .includes(:pipeline_opportunities, :pipeline_stages, :pipelines, 
                                           :opportunity_activities, :opportunity_notes, :opportunity_attachments)

    # Filtros
    @opportunities = @opportunities.where('title ILIKE ? OR description ILIKE ?', 
                                        "%#{params[:search]}%", "%#{params[:search]}%") if params[:search].present?
    @opportunities = @opportunities.where(status: params[:status]) if params[:status].present?
    @opportunities = @opportunities.where(priority: params[:priority]) if params[:priority].present?
    @opportunities = @opportunities.where(source: params[:source]) if params[:source].present?
    @opportunities = @opportunities.joins(:pipeline_opportunities)
                                  .where(crm_pipeline_opportunities: { pipeline_id: params[:pipeline_id] }) if params[:pipeline_id].present?
    @opportunities = @opportunities.joins(:pipeline_opportunities)
                                  .where(crm_pipeline_opportunities: { pipeline_stage_id: params[:stage_id] }) if params[:stage_id].present?
    @opportunities = @opportunities.where('value >= ?', params[:min_value]) if params[:min_value].present?
    @opportunities = @opportunities.where('value <= ?', params[:max_value]) if params[:max_value].present?
    @opportunities = @opportunities.where('expected_close_date >= ?', params[:start_date]) if params[:start_date].present?
    @opportunities = @opportunities.where('expected_close_date <= ?', params[:end_date]) if params[:end_date].present?

    # Ordenação
    case params[:sort_by]
    when 'value_desc'
      @opportunities = @opportunities.order(value: :desc)
    when 'value_asc'
      @opportunities = @opportunities.order(value: :asc)
    when 'date_desc'
      @opportunities = @opportunities.order(expected_close_date: :desc)
    when 'date_asc'
      @opportunities = @opportunities.order(expected_close_date: :asc)
    when 'priority'
      @opportunities = @opportunities.order(priority: :desc)
    else
      @opportunities = @opportunities.recent
    end

    # Paginação
    page = params[:page] || 1
    per_page = [params[:per_page]&.to_i || 25, 100].min
    @opportunities = @opportunities.page(page).per(per_page)

    render json: {
      data: @opportunities.map { |opportunity| opportunity_json(opportunity) },
      meta: pagination_meta(@opportunities)
    }
  end

  def show
    render json: { 
      data: opportunity_json(@opportunity, include_details: true) 
    }
  end

  def create
    @opportunity = current_account.crm_opportunities.build(opportunity_params)

    if @opportunity.save
      # Criar associação com pipeline/stage se fornecidos
      if params[:pipeline_id].present? && params[:stage_id].present?
        pipeline = current_account.crm_pipelines.find(params[:pipeline_id])
        stage = pipeline.pipeline_stages.find(params[:stage_id])
        @opportunity.add_to_pipeline(pipeline, stage)
      end

      render json: { 
        data: opportunity_json(@opportunity, include_details: true) 
      }, status: :created
    else
      render json: { errors: @opportunity.errors }, status: :unprocessable_entity
    end
  end

  def update
    if @opportunity.update(opportunity_params)
      render json: { 
        data: opportunity_json(@opportunity, include_details: true) 
      }
    else
      render json: { errors: @opportunity.errors }, status: :unprocessable_entity
    end
  end

  def destroy
    @opportunity.destroy
    head :no_content
  end

  def duplicate
    @new_opportunity = @opportunity.duplicate

    if @new_opportunity.persisted?
      render json: { 
        data: opportunity_json(@new_opportunity, include_details: true) 
      }, status: :created
    else
      render json: { errors: @new_opportunity.errors }, status: :unprocessable_entity
    end
  end

  def move_to_stage
    pipeline = current_account.crm_pipelines.find(params[:pipeline_id])
    stage = pipeline.pipeline_stages.find(params[:stage_id])

    if @opportunity.move_to_stage(pipeline, stage)
      render json: { 
        data: opportunity_json(@opportunity, include_details: true),
        message: 'Oportunidade movida com sucesso'
      }
    else
      render json: { 
        error: 'Erro ao mover oportunidade' 
      }, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotFound => e
    render json: { error: 'Pipeline ou etapa não encontrada' }, status: :not_found
  end

  def change_status
    new_status = params[:status]
    
    if @opportunity.update(status: new_status)
      # Log da mudança de status
      @opportunity.log_activity(
        activity_type: 'status_changed',
        description: "Status alterado para #{new_status}",
        user: current_user
      )

      render json: { 
        data: opportunity_json(@opportunity),
        message: 'Status alterado com sucesso'
      }
    else
      render json: { errors: @opportunity.errors }, status: :unprocessable_entity
    end
  end

  def bulk_update
    opportunity_ids = params[:opportunity_ids] || []
    update_params = params[:bulk_update] || {}
    
    updated_count = 0
    errors = []

    ActiveRecord::Base.transaction do
      opportunity_ids.each do |opportunity_id|
        opportunity = current_account.crm_opportunities.find(opportunity_id)
        
        if opportunity.update(update_params.permit(:status, :priority, :assigned_user_id))
          updated_count += 1
        else
          errors << "Erro ao atualizar oportunidade #{opportunity.title}"
        end
      end
    end

    if errors.empty?
      render json: { 
        message: "#{updated_count} oportunidades atualizadas com sucesso",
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
    render json: { error: 'Oportunidade não encontrada' }, status: :not_found
  end

  def statistics
    stats = {
      total_opportunities: current_account.crm_opportunities.count,
      total_value: current_account.crm_opportunities.sum(:value),
      average_value: current_account.crm_opportunities.average(:value)&.to_f || 0,
      opportunities_by_status: current_account.crm_opportunities.group(:status).count,
      opportunities_by_priority: current_account.crm_opportunities.group(:priority).count,
      opportunities_by_source: current_account.crm_opportunities.group(:source).count,
      conversion_rate: calculate_conversion_rate,
      monthly_stats: monthly_statistics
    }

    render json: { data: stats }
  end

  def kanban
    pipeline = current_account.crm_pipelines.find(params[:pipeline_id])
    stages = pipeline.pipeline_stages.ordered.includes(:opportunities)

    kanban_data = stages.map do |stage|
      {
        id: stage.id,
        name: stage.name,
        color: stage.color,
        position: stage.position,
        opportunities: stage.opportunities.map { |opp| opportunity_json(opp) }
      }
    end

    render json: { data: kanban_data }
  rescue ActiveRecord::RecordNotFound => e
    render json: { error: 'Pipeline não encontrado' }, status: :not_found
  end

  private

  def set_opportunity
    @opportunity = current_account.crm_opportunities.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Oportunidade não encontrada' }, status: :not_found
  end

  def opportunity_params
    params.require(:opportunity).permit(
      :title, :description, :value, :status, :priority, :source,
      :expected_close_date, :assigned_user_id, :contact_name, 
      :contact_email, :contact_phone, :company_name, :tags,
      custom_fields: {}
    )
  end

  def opportunity_json(opportunity, include_details: false)
    json = {
      id: opportunity.id,
      title: opportunity.title,
      description: opportunity.description,
      value: opportunity.value,
      status: opportunity.status,
      priority: opportunity.priority,
      source: opportunity.source,
      expected_close_date: opportunity.expected_close_date,
      contact_name: opportunity.contact_name,
      contact_email: opportunity.contact_email,
      contact_phone: opportunity.contact_phone,
      company_name: opportunity.company_name,
      tags: opportunity.tags,
      custom_fields: opportunity.custom_fields,
      created_at: opportunity.created_at,
      updated_at: opportunity.updated_at
    }

    if include_details
      json.merge!({
        pipeline_opportunities: opportunity.pipeline_opportunities.map do |po|
          {
            pipeline_id: po.pipeline_id,
            pipeline_name: po.pipeline.name,
            stage_id: po.pipeline_stage_id,
            stage_name: po.pipeline_stage.name,
            stage_color: po.pipeline_stage.color,
            entered_at: po.entered_at
          }
        end,
        activities_count: opportunity.opportunity_activities.count,
        notes_count: opportunity.opportunity_notes.count,
        attachments_count: opportunity.opportunity_attachments.count,
        recent_activities: opportunity.opportunity_activities.recent.limit(5).map do |activity|
          {
            id: activity.id,
            activity_type: activity.activity_type,
            description: activity.description,
            created_at: activity.created_at
          }
        end
      })
    end

    json
  end

  def calculate_conversion_rate
    total = current_account.crm_opportunities.count
    won = current_account.crm_opportunities.where(status: 'won').count
    
    return 0 if total.zero?
    ((won.to_f / total) * 100).round(2)
  end

  def monthly_statistics
    6.months.ago.beginning_of_month.step(Date.current.end_of_month, 1.month).map do |date|
      month_opportunities = current_account.crm_opportunities
                                          .where(created_at: date.beginning_of_month..date.end_of_month)
      
      {
        month: date.strftime('%Y-%m'),
        opportunities_count: month_opportunities.count,
        total_value: month_opportunities.sum(:value),
        won_count: month_opportunities.where(status: 'won').count,
        lost_count: month_opportunities.where(status: 'lost').count
      }
    end
  end
end
