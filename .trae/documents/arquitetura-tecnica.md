# Arquitetura Técnica - Chatwoot

## Visão Geral

O Chatwoot é uma plataforma moderna de suporte ao cliente open-source, desenvolvida como alternativa ao Intercom, Zendesk e Salesforce Service Cloud. A aplicação utiliza uma arquitetura full-stack robusta com Ruby on Rails no backend e Vue.js no frontend.

## Stack Tecnológica

### Backend (Ruby on Rails)
- **Framework**: Ruby on Rails (versão estável)
- **Linguagem**: Ruby 3.4.4
- **Servidor Web**: Puma
- **Processamento de Jobs**: Sidekiq
- **Banco de Dados**: PostgreSQL
- **Cache/Sessões**: Redis
- **Autenticação**: Sistema próprio com JWT
- **API**: RESTful API com documentação OpenAPI/Swagger

### Frontend (Vue.js)
- **Framework**: Vue.js 3 com Composition API
- **Build Tool**: Vite 5.4.20
- **Linguagem**: TypeScript
- **Estilização**: TailwindCSS 3.4.13
- **Testes**: Vitest 3.0.5
- **Linting**: ESLint com configurações Airbnb
- **Gerenciador de Pacotes**: pnpm 10.x

### Infraestrutura e DevOps
- **Containerização**: Docker e Docker Compose
- **Proxy Reverso**: Nginx (configuração incluída)
- **SSL/TLS**: Let's Encrypt (configuração automatizada)
- **Monitoramento**: New Relic, Scout APM, Elastic APM
- **Deploy**: Heroku, AWS, DigitalOcean, instalação manual
- **CI/CD**: GitHub Actions, CircleCI

## Arquitetura da Aplicação

### Estrutura do Backend (Rails)

`
app/
├── controllers/     # Controladores da API e Web
├── models/         # Modelos ActiveRecord
├── services/       # Lógica de negócio
├── jobs/           # Jobs assíncronos (Sidekiq)
├── workers/        # Workers para processamento
├── serializers/    # Serialização de dados para API
├── policies/       # Autorização (Pundit)
├── channels/       # ActionCable para WebSockets
├── mailers/        # Envio de emails
├── views/          # Templates ERB
├── helpers/        # Helpers para views
├── builders/       # Construtores de objetos complexos
├── dispatchers/    # Despachadores de eventos
├── listeners/      # Ouvintes de eventos
├── finders/        # Queries complexas
├── actions/        # Actions específicas
├── presenters/     # Apresentação de dados
├── fields/         # Campos customizados
├── drops/          # Liquid drops para templates
└── dashboards/     # Dashboards administrativos
`

### Estrutura do Frontend (Vue.js)

`
app/javascript/
├── dashboard/      # Interface administrativa
│   ├── components/ # Componentes Vue reutilizáveis
│   ├── routes/     # Configuração de rotas
│   ├── store/      # Gerenciamento de estado (Vuex)
│   ├── api/        # Camada de API
│   ├── i18n/       # Internacionalização
│   └── mixins/     # Mixins compartilhados
├── widget/         # Widget de chat para websites
├── portal/         # Portal de help center
└── shared/         # Componentes compartilhados
`

## Funcionalidades Principais

### Sistema de Comunicação
- **Chat em Tempo Real**: WebSockets via ActionCable
- **Múltiplos Canais**: Website, Email, Facebook, Instagram, Twitter, WhatsApp, Telegram, Line, SMS
- **API Personalizada**: Para integrações customizadas

### Gestão de Conversas
- **Inbox Unificado**: Centralização de todas as conversas
- **Atribuição Automática**: Distribuição inteligente de conversas
- **Respostas Prontas**: Templates de resposta rápida
- **Notas Privadas**: Comunicação interna da equipe
- **Labels e Filtros**: Organização e categorização

### Portal de Ajuda
- **Base de Conhecimento**: Artigos, FAQs e guias
- **Busca Inteligente**: Sistema de busca avançado
- **Multilíngue**: Suporte a múltiplos idiomas

### Integrações
- **Slack**: Gerenciamento via Slack
- **Dialogflow**: Automação com chatbots
- **Shopify**: Visualização de pedidos
- **Google Translate**: Tradução em tempo real
- **Linear**: Criação e gestão de tickets

### Relatórios e Analytics
- **Dashboards**: Visão em tempo real
- **Métricas**: Conversas, agentes, inboxes, equipes
- **CSAT**: Pesquisas de satisfação
- **Exportação**: Relatórios para análise offline

## Padrões de Arquitetura

### Backend Patterns
- **MVC**: Model-View-Controller padrão Rails
- **Service Objects**: Lógica de negócio encapsulada
- **Policy Objects**: Autorização com Pundit
- **Serializers**: Padronização de saída da API
- **Background Jobs**: Processamento assíncrono
- **Event-Driven**: Sistema de eventos e listeners

### Frontend Patterns
- **Component-Based**: Arquitetura baseada em componentes
- **State Management**: Gerenciamento centralizado de estado
- **API Layer**: Camada de abstração para APIs
- **Composition API**: Padrão moderno do Vue.js 3
- **TypeScript**: Tipagem estática para maior robustez

## Segurança

### Autenticação e Autorização
- **JWT Tokens**: Autenticação stateless
- **Role-Based Access**: Controle baseado em papéis
- **API Keys**: Acesso programático seguro
- **OAuth**: Integração com provedores externos

### Proteções
- **CSRF Protection**: Proteção contra ataques CSRF
- **SQL Injection**: Proteção via ActiveRecord
- **XSS Protection**: Sanitização de entrada
- **Rate Limiting**: Controle de taxa de requisições

## Performance e Escalabilidade

### Otimizações
- **Database Indexing**: Índices otimizados
- **Query Optimization**: Queries eficientes
- **Caching**: Redis para cache de sessões e dados
- **Asset Pipeline**: Otimização de assets
- **CDN Ready**: Preparado para CDN

### Monitoramento
- **APM Integration**: New Relic, Scout, Elastic
- **Error Tracking**: Monitoramento de erros
- **Performance Metrics**: Métricas de performance
- **Health Checks**: Verificações de saúde da aplicação

## Deploy e Infraestrutura

### Opções de Deploy
- **Heroku**: Deploy com um clique
- **Docker**: Containerização completa
- **Manual**: Script de instalação automatizado
- **Cloud Providers**: AWS, DigitalOcean, GCP

### Configurações de Produção
- **Environment Variables**: Configuração via variáveis de ambiente
- **Database Migrations**: Migrações automáticas
- **Asset Compilation**: Compilação otimizada
- **SSL/TLS**: Certificados automáticos
- **Load Balancing**: Configuração para múltiplas instâncias

Esta arquitetura garante escalabilidade, manutenibilidade e performance para uma plataforma de suporte ao cliente de nível empresarial.
