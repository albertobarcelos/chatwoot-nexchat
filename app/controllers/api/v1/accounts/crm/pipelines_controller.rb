# frozen_string_literal: true

class Api::V1::Accounts::Crm::PipelinesController < Api::V1::Accounts::Crm::BaseController
  before_action :set_pipeline, only: [:show, :update, :destroy]

  def index
    @pipelines = current_account.crm_pipelines
                                .includes(:pipeline_stages, :opportunities)
                                .page(params[:page])
                                .per(params[:per_page] || 25)

    @pipelines = @pipelines.where('name ILIKE ?', "%#{params[:search]}%") if params[:search].present?
    @pipelines = @pipelines.where(active: params[:active]) if params[:active].present?

    render json: {
      data: @pipelines.map { |pipeline| pipeline_json(pipeline) },
      meta: pagination_meta(@pipelines)
    }
  end

  def show
    render json: { data: pipeline_json(@pipeline, include_stages: true) }
  end

  def create
    @pipeline = current_account.crm_pipelines.build(pipeline_params)
    @pipeline.created_by_user = current_user

    if @pipeline.save
      render json: { data: pipeline_json(@pipeline) }, status: :created
    else
      render json: { errors: @pipeline.errors }, status: :unprocessable_entity
    end
  end

  def update
    if @pipeline.update(pipeline_params)
      render json: { data: pipeline_json(@pipeline) }
    else
      render json: { errors: @pipeline.errors }, status: :unprocessable_entity
    end
  end

  def destroy
    if @pipeline.can_be_deleted?
      @pipeline.destroy
      head :no_content
    else
      render json: { 
        error: 'Pipeline não pode ser excluído pois possui oportunidades associadas' 
      }, status: :unprocessable_entity
    end
  end

  def duplicate
    @original_pipeline = current_account.crm_pipelines.find(params[:id])
    @new_pipeline = @original_pipeline.duplicate_with_stages

    if @new_pipeline.persisted?
      render json: { data: pipeline_json(@new_pipeline) }, status: :created
    else
      render json: { errors: @new_pipeline.errors }, status: :unprocessable_entity
    end
  end

  def statistics
    @pipeline = current_account.crm_pipelines.find(params[:id])
    
    stats = {
      total_opportunities: @pipeline.opportunities.count,
      total_value: @pipeline.opportunities.sum(:value),
      opportunities_by_stage: @pipeline.opportunities_by_stage_stats,
      conversion_rates: @pipeline.conversion_rates,
      average_time_in_pipeline: @pipeline.average_time_in_pipeline
    }

    render json: { data: stats }
  end

  private

  def set_pipeline
    @pipeline = current_account.crm_pipelines.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    render json: { error: 'Pipeline não encontrado' }, status: :not_found
  end

  def pipeline_params
    params.require(:pipeline).permit(
      :name, :description, :color, :active, :default_pipeline
    )
  end

  def pipeline_json(pipeline, include_stages: false)
    json = {
      id: pipeline.id,
      name: pipeline.name,
      description: pipeline.description,
      color: pipeline.color,
      active: pipeline.active,
      default_pipeline: pipeline.default_pipeline,
      opportunities_count: pipeline.opportunities.count,
      total_value: pipeline.opportunities.sum(:value),
      created_at: pipeline.created_at,
      updated_at: pipeline.updated_at,
      created_by: pipeline.created_by_user&.name
    }

    if include_stages
      json[:stages] = pipeline.pipeline_stages.active.ordered.map do |stage|
        {
          id: stage.id,
          name: stage.name,
          description: stage.description,
          color: stage.color,
          position: stage.position,
          opportunities_count: stage.opportunities.count,
          total_value: stage.opportunities.sum(:value)
        }
      end
    end

    json
  end

  def pagination_meta(collection)
    {
      current_page: collection.current_page,
      per_page: collection.limit_value,
      total_pages: collection.total_pages,
      total_count: collection.total_count
    }
  end
end
