# Chatwoot CRM - Arquitetura Técnica

## Visão Geral da Arquitetura
Sistema CRM modular integrado ao Chatwoot, utilizando Rails como backend e Vue.js com dnd-kit para o frontend.

## Stack Tecnológica
- **Backend**: Ruby on Rails (versão existente do Chatwoot)
- **Frontend**: Vue.js 3 com Composition API
- **Drag & Drop**: @dnd-kit/core, @dnd-kit/sortable
- **Banco de Dados**: PostgreSQL (existente)
- **Autenticação**: Sistema existente do Chatwoot
- **Permissões**: Baseado no sistema de roles existente

## Modelo de Dados

### Entidades Principais

#### 1. Pipeline
```sql
CREATE TABLE pipelines (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  account_id BIGINT NOT NULL REFERENCES accounts(id),
  created_by_id BIGINT NOT NULL REFERENCES users(id),
  is_active BOOLEAN DEFAULT true,
  position INTEGER DEFAULT 0,
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

CREATE INDEX idx_pipelines_account_id ON pipelines(account_id);
CREATE INDEX idx_pipelines_created_by_id ON pipelines(created_by_id);
```

#### 2. Pipeline Stage
```sql
CREATE TABLE pipeline_stages (
  id BIGSERIAL PRIMARY KEY,
  pipeline_id BIGINT NOT NULL REFERENCES pipelines(id) ON DELETE CASCADE,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  position INTEGER NOT NULL DEFAULT 0,
  color VARCHAR(7) DEFAULT '#3B82F6',
  is_closed BOOLEAN DEFAULT false,
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

CREATE INDEX idx_pipeline_stages_pipeline_id ON pipeline_stages(pipeline_id);
CREATE UNIQUE INDEX idx_pipeline_stages_position ON pipeline_stages(pipeline_id, position);
```

#### 3. Opportunity
```sql
CREATE TABLE opportunities (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(255) NOT NULL,
  description TEXT,
  pipeline_id BIGINT NOT NULL REFERENCES pipelines(id),
  pipeline_stage_id BIGINT NOT NULL REFERENCES pipeline_stages(id),
  account_id BIGINT NOT NULL REFERENCES accounts(id),
  assigned_user_id BIGINT REFERENCES users(id),
  created_by_id BIGINT NOT NULL REFERENCES users(id),
  value DECIMAL(15,2),
  currency VARCHAR(3) DEFAULT 'USD',
  expected_close_date DATE,
  probability INTEGER DEFAULT 0 CHECK (probability >= 0 AND probability <= 100),
  status VARCHAR(50) DEFAULT 'open',
  custom_attributes JSONB DEFAULT '{}',
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

CREATE INDEX idx_opportunities_pipeline_id ON opportunities(pipeline_id);
CREATE INDEX idx_opportunities_pipeline_stage_id ON opportunities(pipeline_stage_id);
CREATE INDEX idx_opportunities_account_id ON opportunities(account_id);
CREATE INDEX idx_opportunities_assigned_user_id ON opportunities(assigned_user_id);
CREATE INDEX idx_opportunities_status ON opportunities(status);
```

#### 4. Opportunity Contact
```sql
CREATE TABLE opportunity_contacts (
  id BIGSERIAL PRIMARY KEY,
  opportunity_id BIGINT NOT NULL REFERENCES opportunities(id) ON DELETE CASCADE,
  contact_id BIGINT NOT NULL REFERENCES contacts(id) ON DELETE CASCADE,
  role VARCHAR(100),
  is_primary BOOLEAN DEFAULT false,
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

CREATE INDEX idx_opportunity_contacts_opportunity_id ON opportunity_contacts(opportunity_id);
CREATE INDEX idx_opportunity_contacts_contact_id ON opportunity_contacts(contact_id);
CREATE UNIQUE INDEX idx_opportunity_contacts_unique ON opportunity_contacts(opportunity_id, contact_id);
```

#### 5. Opportunity Activity
```sql
CREATE TABLE opportunity_activities (
  id BIGSERIAL PRIMARY KEY,
  opportunity_id BIGINT NOT NULL REFERENCES opportunities(id) ON DELETE CASCADE,
  user_id BIGINT NOT NULL REFERENCES users(id),
  activity_type VARCHAR(50) NOT NULL,
  content TEXT,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

CREATE INDEX idx_opportunity_activities_opportunity_id ON opportunity_activities(opportunity_id);
CREATE INDEX idx_opportunity_activities_user_id ON opportunity_activities(user_id);
CREATE INDEX idx_opportunity_activities_type ON opportunity_activities(activity_type);
CREATE INDEX idx_opportunity_activities_created_at ON opportunity_activities(created_at);
```

#### 6. Custom Field Definition
```sql
CREATE TABLE custom_field_definitions (
  id BIGSERIAL PRIMARY KEY,
  account_id BIGINT NOT NULL REFERENCES accounts(id),
  entity_type VARCHAR(50) NOT NULL, -- 'opportunity', 'pipeline'
  field_name VARCHAR(100) NOT NULL,
  field_type VARCHAR(50) NOT NULL, -- 'text', 'number', 'date', 'select', 'boolean'
  field_options JSONB DEFAULT '{}',
  is_required BOOLEAN DEFAULT false,
  position INTEGER DEFAULT 0,
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL
);

CREATE INDEX idx_custom_field_definitions_account_id ON custom_field_definitions(account_id);
CREATE INDEX idx_custom_field_definitions_entity_type ON custom_field_definitions(entity_type);
CREATE UNIQUE INDEX idx_custom_field_definitions_unique ON custom_field_definitions(account_id, entity_type, field_name);
```

### Relacionamentos
- **Account** → **Pipeline** (1:N)
- **Pipeline** → **PipelineStage** (1:N)
- **Pipeline** → **Opportunity** (1:N)
- **PipelineStage** → **Opportunity** (1:N)
- **Opportunity** → **Contact** (N:M via OpportunityContact)
- **Opportunity** → **OpportunityActivity** (1:N)
- **User** → **Opportunity** (1:N como assigned_user)

## Estrutura Backend (Rails)

### Models

#### Pipeline Model
```ruby
# app/models/pipeline.rb
class Pipeline < ApplicationRecord
  belongs_to :account
  belongs_to :created_by, class_name: 'User'
  has_many :pipeline_stages, -> { order(:position) }, dependent: :destroy
  has_many :opportunities, dependent: :destroy
  
  validates :name, presence: true, length: { maximum: 255 }
  validates :account_id, presence: true
  
  scope :active, -> { where(is_active: true) }
  scope :by_account, ->(account_id) { where(account_id: account_id) }
  
  after_create :create_default_stages
  
  private
  
  def create_default_stages
    default_stages = [
      { name: 'Qualificação', position: 0 },
      { name: 'Proposta', position: 1 },
      { name: 'Negociação', position: 2 },
      { name: 'Fechamento', position: 3 }
    ]
    
    default_stages.each do |stage_attrs|
      pipeline_stages.create!(stage_attrs)
    end
  end
end
```

#### Opportunity Model
```ruby
# app/models/opportunity.rb
class Opportunity < ApplicationRecord
  belongs_to :pipeline
  belongs_to :pipeline_stage
  belongs_to :account
  belongs_to :assigned_user, class_name: 'User', optional: true
  belongs_to :created_by, class_name: 'User'
  
  has_many :opportunity_contacts, dependent: :destroy
  has_many :contacts, through: :opportunity_contacts
  has_many :opportunity_activities, dependent: :destroy
  
  validates :name, presence: true, length: { maximum: 255 }
  validates :probability, inclusion: { in: 0..100 }
  
  enum status: { open: 'open', won: 'won', lost: 'lost' }
  
  scope :by_pipeline, ->(pipeline_id) { where(pipeline_id: pipeline_id) }
  scope :by_stage, ->(stage_id) { where(pipeline_stage_id: stage_id) }
  scope :by_assigned_user, ->(user_id) { where(assigned_user_id: user_id) }
  
  after_update :log_stage_change, if: :saved_change_to_pipeline_stage_id?
  
  private
  
  def log_stage_change
    OpportunityActivity.create!(
      opportunity: self,
      user: Current.user,
      activity_type: 'stage_changed',
      content: "Moved from #{pipeline_stage_id_before_last_save} to #{pipeline_stage_id}",
      metadata: {
        from_stage_id: pipeline_stage_id_before_last_save,
        to_stage_id: pipeline_stage_id
      }
    )
  end
end
```

### Controllers

#### Pipelines Controller
```ruby
# app/controllers/api/v1/accounts/pipelines_controller.rb
class Api::V1::Accounts::PipelinesController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization
  before_action :set_pipeline, only: [:show, :update, :destroy]
  
  def index
    @pipelines = Current.account.pipelines.active.includes(:pipeline_stages, :opportunities)
    render json: @pipelines, include: [:pipeline_stages, :opportunities]
  end
  
  def show
    render json: @pipeline, include: [:pipeline_stages, :opportunities]
  end
  
  def create
    @pipeline = Current.account.pipelines.build(pipeline_params)
    @pipeline.created_by = Current.user
    
    if @pipeline.save
      render json: @pipeline, status: :created
    else
      render json: { errors: @pipeline.errors }, status: :unprocessable_entity
    end
  end
  
  def update
    if @pipeline.update(pipeline_params)
      render json: @pipeline
    else
      render json: { errors: @pipeline.errors }, status: :unprocessable_entity
    end
  end
  
  def destroy
    @pipeline.update!(is_active: false)
    head :no_content
  end
  
  private
  
  def set_pipeline
    @pipeline = Current.account.pipelines.find(params[:id])
  end
  
  def pipeline_params
    params.require(:pipeline).permit(:name, :description)
  end
  
  def check_admin_authorization
    authorize! :manage, :pipeline
  end
end
```

#### Opportunities Controller
```ruby
# app/controllers/api/v1/accounts/opportunities_controller.rb
class Api::V1::Accounts::OpportunitiesController < Api::V1::Accounts::BaseController
  before_action :check_admin_authorization
  before_action :set_opportunity, only: [:show, :update, :destroy, :move_stage]
  
  def index
    @opportunities = Current.account.opportunities
                            .includes(:pipeline, :pipeline_stage, :assigned_user, :contacts)
    
    @opportunities = @opportunities.by_pipeline(params[:pipeline_id]) if params[:pipeline_id].present?
    @opportunities = @opportunities.by_assigned_user(params[:assigned_user_id]) if params[:assigned_user_id].present?
    
    render json: @opportunities, include: [:pipeline, :pipeline_stage, :assigned_user, :contacts]
  end
  
  def create
    @opportunity = Current.account.opportunities.build(opportunity_params)
    @opportunity.created_by = Current.user
    
    if @opportunity.save
      render json: @opportunity, status: :created
    else
      render json: { errors: @opportunity.errors }, status: :unprocessable_entity
    end
  end
  
  def move_stage
    if @opportunity.update(pipeline_stage_id: params[:stage_id])
      render json: @opportunity
    else
      render json: { errors: @opportunity.errors }, status: :unprocessable_entity
    end
  end
  
  private
  
  def set_opportunity
    @opportunity = Current.account.opportunities.find(params[:id])
  end
  
  def opportunity_params
    params.require(:opportunity).permit(:name, :description, :pipeline_id, :pipeline_stage_id, 
                                       :assigned_user_id, :value, :currency, :expected_close_date, 
                                       :probability, custom_attributes: {}, contact_ids: [])
  end
end
```

## Estrutura Frontend (Vue.js)

### Rotas
```javascript
// app/javascript/dashboard/routes/dashboard/crm/index.js
export default {
  routes: [
    {
      path: '/app/accounts/:accountId/crm',
      name: 'crm_dashboard',
      component: () => import('../../../crm/CrmDashboard.vue'),
      children: [
        {
          path: 'pipelines',
          name: 'pipelines_list',
          component: () => import('../../../crm/pipelines/PipelinesList.vue')
        },
        {
          path: 'pipelines/:pipelineId',
          name: 'pipeline_detail',
          component: () => import('../../../crm/pipelines/PipelineDetail.vue')
        }
      ]
    }
  ]
}
```

### Componentes Principais

#### Pipeline Kanban View
```vue
<!-- app/javascript/dashboard/crm/components/PipelineKanban.vue -->
<template>
  <div class="pipeline-kanban">
    <DndContext @drag-end="handleDragEnd">
      <div class="kanban-board">
        <div 
          v-for="stage in stages" 
          :key="stage.id" 
          class="kanban-column"
        >
          <div class="column-header">
            <h3>{{ stage.name }}</h3>
            <span class="opportunity-count">{{ getOpportunitiesForStage(stage.id).length }}</span>
          </div>
          
          <SortableContext 
            :items="getOpportunitiesForStage(stage.id).map(o => o.id)"
            strategy="verticalListSortingStrategy"
          >
            <div class="opportunities-list">
              <OpportunityCard
                v-for="opportunity in getOpportunitiesForStage(stage.id)"
                :key="opportunity.id"
                :opportunity="opportunity"
                @click="openOpportunityModal(opportunity)"
              />
            </div>
          </SortableContext>
          
          <button 
            class="add-opportunity-btn"
            @click="createOpportunity(stage.id)"
          >
            + Nova Oportunidade
          </button>
        </div>
      </div>
    </DndContext>
  </div>
</template>

<script setup>
import { ref, computed } from 'vue'
import { DndContext, SortableContext } from '@dnd-kit/core'
import { verticalListSortingStrategy } from '@dnd-kit/sortable'
import OpportunityCard from './OpportunityCard.vue'
import { useOpportunities } from '../composables/useOpportunities'

const props = defineProps({
  pipeline: Object,
  stages: Array
})

const { opportunities, moveOpportunity } = useOpportunities()

const getOpportunitiesForStage = (stageId) => {
  return opportunities.value.filter(opp => opp.pipeline_stage_id === stageId)
}

const handleDragEnd = async (event) => {
  const { active, over } = event
  
  if (!over || active.id === over.id) return
  
  const opportunityId = active.id
  const newStageId = over.id
  
  await moveOpportunity(opportunityId, newStageId)
}
</script>
```

### Composables

#### useOpportunities
```javascript
// app/javascript/dashboard/crm/composables/useOpportunities.js
import { ref, computed } from 'vue'
import { useStore } from 'vuex'
import ApiClient from '../../../api/ApiClient'

export function useOpportunities() {
  const store = useStore()
  const opportunities = ref([])
  const loading = ref(false)
  const error = ref(null)
  
  const fetchOpportunities = async (pipelineId = null) => {
    loading.value = true
    error.value = null
    
    try {
      const params = pipelineId ? { pipeline_id: pipelineId } : {}
      const response = await ApiClient.get('opportunities', { params })
      opportunities.value = response.data
    } catch (err) {
      error.value = err.message
    } finally {
      loading.value = false
    }
  }
  
  const moveOpportunity = async (opportunityId, newStageId) => {
    try {
      const response = await ApiClient.patch(`opportunities/${opportunityId}/move_stage`, {
        stage_id: newStageId
      })
      
      // Update local state
      const opportunity = opportunities.value.find(o => o.id === opportunityId)
      if (opportunity) {
        opportunity.pipeline_stage_id = newStageId
      }
      
      return response.data
    } catch (err) {
      error.value = err.message
      throw err
    }
  }
  
  const createOpportunity = async (opportunityData) => {
    try {
      const response = await ApiClient.post('opportunities', opportunityData)
      opportunities.value.push(response.data)
      return response.data
    } catch (err) {
      error.value = err.message
      throw err
    }
  }
  
  return {
    opportunities: computed(() => opportunities.value),
    loading: computed(() => loading.value),
    error: computed(() => error.value),
    fetchOpportunities,
    moveOpportunity,
    createOpportunity
  }
}
```

## APIs REST

### Endpoints Principais

#### Pipelines
```
GET    /api/v1/accounts/:account_id/pipelines
POST   /api/v1/accounts/:account_id/pipelines
GET    /api/v1/accounts/:account_id/pipelines/:id
PATCH  /api/v1/accounts/:account_id/pipelines/:id
DELETE /api/v1/accounts/:account_id/pipelines/:id
```

#### Opportunities
```
GET    /api/v1/accounts/:account_id/opportunities
POST   /api/v1/accounts/:account_id/opportunities
GET    /api/v1/accounts/:account_id/opportunities/:id
PATCH  /api/v1/accounts/:account_id/opportunities/:id
DELETE /api/v1/accounts/:account_id/opportunities/:id
PATCH  /api/v1/accounts/:account_id/opportunities/:id/move_stage
```

#### Pipeline Stages
```
GET    /api/v1/accounts/:account_id/pipelines/:pipeline_id/stages
POST   /api/v1/accounts/:account_id/pipelines/:pipeline_id/stages
PATCH  /api/v1/accounts/:account_id/pipelines/:pipeline_id/stages/:id
DELETE /api/v1/accounts/:account_id/pipelines/:pipeline_id/stages/:id
```

## Migrações de Banco

### Migration Files
```ruby
# db/migrate/001_create_pipelines.rb
class CreatePipelines < ActiveRecord::Migration[7.0]
  def change
    create_table :pipelines do |t|
      t.string :name, null: false, limit: 255
      t.text :description
      t.references :account, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.boolean :is_active, default: true
      t.integer :position, default: 0
      t.timestamps
    end
    
    add_index :pipelines, :account_id
    add_index :pipelines, :created_by_id
  end
end
```

## Permissões e Segurança

### Autorização
- Apenas usuários com role 'administrator' podem acessar o CRM
- Verificação de account_id em todas as operações
- Logs de auditoria para todas as ações

### Validações
- Sanitização de inputs
- Validação de tipos de dados
- Prevenção de SQL injection via ActiveRecord
- Rate limiting nas APIs

## Performance e Otimização

### Índices de Banco
- Índices compostos para queries frequentes
- Índices em foreign keys
- Índices em campos de filtro (status, assigned_user_id)

### Cache
- Cache de pipelines ativos
- Cache de métricas calculadas
- Invalidação automática em mudanças

### Lazy Loading
- Carregamento sob demanda de oportunidades
- Paginação em listas grandes
- Includes otimizados nas queries

## Monitoramento e Logs

### Métricas
- Tempo de resposta das APIs
- Uso de memória e CPU
- Quantidade de oportunidades por pipeline

### Logs
- Ações de usuários (criação, edição, movimentação)
- Erros e exceções
- Performance de queries

## Deploy e Configuração

### Variáveis de Ambiente
```bash
# Configurações específicas do CRM
CRM_ENABLED=true
CRM_MAX_PIPELINES_PER_ACCOUNT=50
CRM_MAX_OPPORTUNITIES_PER_PIPELINE=1000
```

### Configuração de Permissões
```ruby
# config/initializers/crm_permissions.rb
Rails.application.config.after_initialize do
  if defined?(CanCan)
    CanCan::Ability.class_eval do
      def crm_permissions
        if user.administrator?
          can :manage, :pipeline
          can :manage, :opportunity
          can :manage, :pipeline_stage
        end
      end
    end
  end
end
```

## Testes

### Testes de Modelo
```ruby
# spec/models/pipeline_spec.rb
RSpec.describe Pipeline, type: :model do
  describe 'associations' do
    it { should belong_to(:account) }
    it { should belong_to(:created_by) }
    it { should have_many(:pipeline_stages) }
    it { should have_many(:opportunities) }
  end
  
  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_length_of(:name).is_at_most(255) }
  end
end
```

### Testes de API
```ruby
# spec/controllers/api/v1/accounts/pipelines_controller_spec.rb
RSpec.describe Api::V1::Accounts::PipelinesController, type: :controller do
  let(:account) { create(:account) }
  let(:admin_user) { create(:user, :administrator, account: account) }
  
  before { sign_in admin_user }
  
  describe 'GET #index' do
    it 'returns all active pipelines' do
      pipeline = create(:pipeline, account: account)
      get :index, params: { account_id: account.id }
      
      expect(response).to have_http_status(:success)
      expect(json_response).to include(pipeline.as_json)
    end
  end
end
```

## Próximos Passos de Implementação

1. **Fase 1**: Modelos e Migrações
   - Criar todas as tabelas
   - Implementar modelos Rails
   - Testes unitários

2. **Fase 2**: APIs Backend
   - Controllers e rotas
   - Serializers
   - Testes de integração

3. **Fase 3**: Interface Frontend
   - Componentes Vue.js
   - Integração com dnd-kit
   - Testes E2E

4. **Fase 4**: Integração e Polimento
   - Sidebar navigation
   - Permissões
   - Performance optimization