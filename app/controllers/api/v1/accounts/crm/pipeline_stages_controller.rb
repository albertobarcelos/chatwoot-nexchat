# frozen_string_literal: true

class Api::V1::Accounts::Crm::PipelineStagesController < Api::V1::Accounts::Crm::BaseController
  before_action :set_pipeline
  before_action :set_stage, only: [:show, :update, :destroy]

  def index
    @stages = @pipeline.pipeline_stages
                      .includes(:opportunities)
                      .ordered

    @stages = @stages.where('name ILIKE ?', "%#{params[:search]}%") if params[:search].present?
    @stages = @stages.where(active: params[:active]) if params[:active].present?

    render json: {
      data: @stages.map { |stage| stage_json(stage) }
    }
  end

  def show
    render json: { data: stage_json(@stage, include_opportunities: true) }
  end

  def create
    @stage = @pipeline.pipeline_stages.build(stage_params)

    if @stage.save
      render json: { data: stage_json(@stage) }, status: :created
    else
      render json: { errors: @stage.errors }, status: :unprocessable_entity
    end
  end

  def update
    if @stage.update(stage_params)
      render json: { data: stage_json(@stage) }
    else
      render json: { errors: @stage.errors }, status: :unprocessable_entity
    end
  end

  def destroy
    if @stage.can_be_deleted?
      @stage.destroy
      head :no_content
    else
      render json: { 
        error: 'Etapa não pode ser excluída pois possui oportunidades associadas' 
      }, status: :unprocessable_entity
    end
  end

  def reorder
    stage_positions = params[:stage_positions] || []

    ActiveRecord::Base.transaction do
      stage_positions.each_with_index do |stage_id, index|
        stage = @pipeline.pipeline_stages.find(stage_id)
        stage.update!(position: index)
      end
    end

    render json: { 
      data: @pipeline.pipeline_stages.ordered.map { |stage| stage_json(stage) }
    }
  rescue ActiveRecord::RecordNotFound => e
    render json: { error: 'Etapa não encontrada' }, status: :not_found
  rescue StandardError => e
    render json: { error: 'Erro ao reordenar etapas' }, status: :unprocessable_entity
  end

  def move_opportunities
    @source_stage = @pipeline.pipeline_stages.find(params[:source_stage_id])
    @target_stage = @pipeline.pipeline_stages.find(params[:target_stage_id])
    opportunity_ids = params[:opportunity_ids] || []

    moved_count = 0
    errors = []

    ActiveRecord::Base.transaction do
      opportunity_ids.each do |opportunity_id|
        opportunity = @source_stage.opportunities.find(opportunity_id)
        pipeline_opportunity = opportunity.pipeline_opportunities
                                         .find_by(pipeline: @pipeline, pipeline_stage: @source_stage)
        
        if pipeline_opportunity&.move_to_stage(@target_stage)
          moved_count += 1
        else
          errors << "Erro ao mover oportunidade #{opportunity.title}"
        end
      end
    end

    if errors.empty?
      render json: { 
        message: "#{moved_count} oportunidades movidas com sucesso",
        moved_count: moved_count
      }
    else
      render json: { 
        error: 'Alguns erros ocorreram ao mover oportunidades',
        errors: errors,
        moved_count: moved_count
      }, status: :unprocessable_entity
    end
  rescue ActiveRecord::RecordNotFound => e
    render json: { error: 'Etapa ou oportunidade não encontrada' }, status: :not_found
  end

  def statistics
    stats = {
      opportunities_count: @stage.opportunities.count,
      total_value: @stage.opportunities.sum(:value),
      average_value: @stage.opportunities.average(:value)&.to_f || 0,
      conversion_rate: @stage.conversion_rate,
      average_time_in_stage: @stage.average_time_in_stage,
      opportunities_by_status: @stage.opportunities.group(:status).count
    }

    render json: { data: stats }
  end

  private

  def set_pipeline
    @pipeline = current_account.crm_pipelines.find(params[:pipeline_id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Pipeline não encontrado' }, status: :not_found
  end

  def set_stage
    @stage = @pipeline.pipeline_stages.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Etapa não encontrada' }, status: :not_found
  end

  def stage_params
    params.require(:pipeline_stage).permit(
      :name, :description, :color, :active, :position
    )
  end

  def stage_json(stage, include_opportunities: false)
    json = {
      id: stage.id,
      name: stage.name,
      description: stage.description,
      color: stage.color,
      position: stage.position,
      active: stage.active,
      opportunities_count: stage.opportunities.count,
      total_value: stage.opportunities.sum(:value),
      average_value: stage.opportunities.average(:value)&.to_f || 0,
      created_at: stage.created_at,
      updated_at: stage.updated_at
    }

    if include_opportunities
      json[:opportunities] = stage.opportunities.recent.limit(10).map do |opportunity|
        {
          id: opportunity.id,
          title: opportunity.title,
          value: opportunity.value,
          status: opportunity.status,
          created_at: opportunity.created_at
        }
      end
    end

    json
  end
end
