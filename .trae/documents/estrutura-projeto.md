# Estrutura do Projeto - Chatwoot

## Visão Geral da Estrutura

O projeto Chatwoot segue a estrutura padrão do Ruby on Rails com extensões para suportar o frontend Vue.js e funcionalidades específicas da plataforma.

## Estrutura Raiz

`
chatwoot-nexchat/
├── .github/                 # GitHub Actions e templates
├── .trae/                   # Documentação do projeto (criada)
│   └── documents/           # Documentos técnicos
├── app/                     # Código principal da aplicação
├── bin/                     # Scripts executáveis
├── config/                  # Configurações da aplicação
├── db/                      # Database migrations e seeds
├── deployment/              # Scripts e configurações de deploy
├── lib/                     # Bibliotecas customizadas
├── log/                     # Arquivos de log
├── public/                  # Assets públicos
├── spec/                    # Testes RSpec
├── storage/                 # Arquivos de storage local
├── swagger/                 # Documentação da API
├── tmp/                     # Arquivos temporários
├── vendor/                  # Dependências externas
├── docker-compose.yaml      # Configuração Docker
├── Dockerfile              # Imagem Docker
├── Gemfile                 # Dependências Ruby
├── package.json            # Dependências Node.js
├── vite.config.ts          # Configuração Vite
├── tailwind.config.js      # Configuração TailwindCSS
└── README.md               # Documentação principal
`

## Diretório App/

### Backend (Ruby on Rails)

`
app/
├── actions/                 # Actions específicas do domínio
├── builders/               # Construtores de objetos complexos
├── channels/               # ActionCable channels (WebSockets)
├── controllers/            # Controladores MVC
│   ├── api/               # Controladores da API
│   ├── platform/          # Controladores da plataforma
│   ├── public/            # Controladores públicos
│   ├── super_admin/       # Controladores de super admin
│   └── webhooks/          # Controladores de webhooks
├── dashboards/            # Dashboards administrativos
├── dispatchers/           # Despachadores de eventos
├── drops/                 # Liquid drops para templates
├── fields/                # Campos customizados
├── finders/               # Queries complexas e buscas
├── helpers/               # Helpers para views
├── jobs/                  # Jobs assíncronos (Sidekiq)
├── listeners/             # Event listeners
├── mailboxes/             # ActionMailbox para emails
├── mailers/               # Mailers para envio de email
├── models/                # Modelos ActiveRecord
├── policies/              # Políticas de autorização (Pundit)
├── presenters/            # Apresentadores de dados
├── serializers/           # Serialização para API
├── services/              # Lógica de negócio
├── views/                 # Templates ERB
└── workers/               # Workers para processamento
`

### Frontend (Vue.js)

`
app/javascript/
├── dashboard/              # Interface administrativa principal
│   ├── api/               # Camada de API
│   ├── components/        # Componentes Vue reutilizáveis
│   ├── helper/            # Funções auxiliares
│   ├── i18n/              # Internacionalização
│   ├── mixins/            # Mixins Vue
│   ├── modules/           # Módulos específicos
│   ├── routes/            # Configuração de rotas
│   ├── store/             # Gerenciamento de estado (Vuex)
│   └── assets/            # Assets específicos do dashboard
├── portal/                # Portal de help center
│   ├── components/        # Componentes do portal
│   ├── pages/             # Páginas do portal
│   └── router/            # Rotas do portal
├── shared/                # Componentes compartilhados
│   ├── components/        # Componentes globais
│   ├── constants/         # Constantes
│   ├── helpers/           # Helpers JavaScript
│   └── mixins/            # Mixins compartilhados
├── survey/                # Sistema de pesquisas
├── v3/                    # Nova versão da interface
└── widget/                # Widget de chat para websites
    ├── components/        # Componentes do widget
    ├── helpers/           # Helpers do widget
    └── store/             # Estado do widget
`

## Diretório Config/

`
config/
├── agents/                 # Configurações de agentes IA
├── environments/           # Configurações por ambiente
│   ├── development.rb     # Desenvolvimento
│   ├── production.rb      # Produção
│   └── test.rb            # Testes
├── initializers/          # Inicializadores Rails
├── integration/           # Configurações de integração
├── languages/             # Configurações de idiomas
├── locales/               # Arquivos de tradução
├── application.rb         # Configuração principal
├── boot.rb                # Boot da aplicação
├── database.yml           # Configuração do banco
├── routes.rb              # Definição de rotas
├── secrets.yml            # Secrets da aplicação
├── sidekiq.yml            # Configuração Sidekiq
├── storage.yml            # Configuração de storage
└── vite.json              # Configuração Vite
`

## Diretório Database/

`
db/
├── migrate/               # Migrações do banco de dados
├── seeds/                 # Seeds para popular o banco
├── schema.rb              # Schema atual do banco
└── seeds.rb               # Arquivo principal de seeds
`

## Diretório Deployment/

`
deployment/
├── chatwoot.target        # Systemd target
├── chatwoot-web.1.service # Serviço web
├── chatwoot-worker.1.service # Serviço worker
├── nginx_chatwoot.conf    # Configuração Nginx
├── setup_20.04.sh         # Script de instalação Ubuntu
└── cwctl                  # Script de controle
`

## Diretório Spec/ (Testes)

`
spec/
├── controllers/           # Testes de controladores
├── factories/             # Factories para testes
├── fixtures/              # Fixtures de teste
├── jobs/                  # Testes de jobs
├── lib/                   # Testes de bibliotecas
├── mailers/               # Testes de mailers
├── models/                # Testes de modelos
├── requests/              # Testes de requisições
├── services/              # Testes de serviços
├── support/               # Arquivos de suporte
└── spec_helper.rb         # Configuração RSpec
`

## Diretório Swagger/

`
swagger/
├── definitions/           # Definições de schemas
├── parameters/            # Parâmetros da API
├── paths/                 # Endpoints da API
├── tag_groups/            # Grupos de tags
└── index.yml              # Arquivo principal
`

## Arquivos de Configuração Importantes

### Ruby/Rails
- **Gemfile**: Dependências Ruby
- **Gemfile.lock**: Lock de versões Ruby
- **config.ru**: Configuração Rack
- **Rakefile**: Tasks Rake
- **.ruby-version**: Versão do Ruby

### Node.js/Frontend
- **package.json**: Dependências Node.js
- **pnpm-lock.yaml**: Lock de versões pnpm
- **vite.config.ts**: Configuração Vite
- **tailwind.config.js**: Configuração TailwindCSS
- **histoire.config.ts**: Configuração Histoire (Storybook)

### Linting e Formatação
- **.eslintrc.js**: Configuração ESLint
- **.rubocop.yml**: Configuração RuboCop
- **.editorconfig**: Configuração do editor
- **.prettierrc**: Configuração Prettier

### Docker
- **Dockerfile**: Imagem Docker
- **docker-compose.yaml**: Orquestração local
- **docker-compose.test.yaml**: Testes com Docker

### CI/CD
- **.github/workflows/**: GitHub Actions
- **Procfile**: Configuração Heroku
- **Procfile.dev**: Desenvolvimento local

## Padrões de Organização

### Backend
- **Controllers**: Organizados por namespace (api, platform, public)
- **Models**: Seguem convenções ActiveRecord
- **Services**: Lógica de negócio encapsulada
- **Jobs**: Processamento assíncrono
- **Policies**: Autorização baseada em recursos

### Frontend
- **Components**: Organizados por funcionalidade
- **Store**: Módulos Vuex por domínio
- **Routes**: Agrupadas por seção
- **API**: Camada de abstração para endpoints

### Testes
- **Unit Tests**: Para modelos e serviços
- **Integration Tests**: Para controladores
- **Feature Tests**: Para fluxos completos
- **Frontend Tests**: Para componentes Vue

Esta estrutura garante organização, escalabilidade e facilidade de manutenção para uma aplicação complexa como o Chatwoot.
