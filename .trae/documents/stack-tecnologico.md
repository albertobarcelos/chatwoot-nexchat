# Stack Tecnológico - Chatwoot

## Resumo Executivo

O Chatwoot utiliza uma stack moderna e robusta, combinando Ruby on Rails para o backend com Vue.js para o frontend, garantindo escalabilidade, performance e facilidade de manutenção.

## Backend Technologies

### Core Framework
- **Ruby on Rails**: Framework web full-stack
- **Ruby**: Versão 3.4.4
- **Puma**: Servidor web de alta performance
- **Rack**: Interface entre servidor web e aplicação

### Database & Storage
- **PostgreSQL**: Banco de dados principal
- **Redis**: Cache, sessões e filas de jobs
- **ActiveRecord**: ORM para interação com banco de dados
- **Database Migrations**: Versionamento de schema

### Background Processing
- **Sidekiq**: Processamento de jobs assíncronos
- **ActiveJob**: Interface para jobs em background
- **Cron Jobs**: Tarefas agendadas via whenever gem

### Authentication & Authorization
- **Devise**: Sistema de autenticação
- **JWT**: Tokens para API
- **Pundit**: Sistema de autorização baseado em políticas
- **OAuth**: Integração com provedores externos

### API & Communication
- **RESTful API**: Endpoints padronizados
- **ActionCable**: WebSockets para tempo real
- **GraphQL**: API alternativa (se implementada)
- **Swagger/OpenAPI**: Documentação da API

### Testing
- **RSpec**: Framework de testes
- **Factory Bot**: Criação de dados para testes
- **Capybara**: Testes de integração
- **SimpleCov**: Cobertura de código
- **Database Cleaner**: Limpeza de dados de teste

### Code Quality
- **RuboCop**: Linter e formatador de código
- **Brakeman**: Análise de segurança
- **Bundle Audit**: Auditoria de dependências
- **Reek**: Detecção de code smells

## Frontend Technologies

### Core Framework
- **Vue.js 3**: Framework progressivo
- **Composition API**: API moderna do Vue
- **TypeScript**: Tipagem estática
- **Vite**: Build tool e dev server

### Styling & UI
- **TailwindCSS**: Framework CSS utility-first
- **PostCSS**: Processamento de CSS
- **Autoprefixer**: Prefixos CSS automáticos
- **SCSS**: Pré-processador CSS

### State Management
- **Vuex**: Gerenciamento de estado centralizado
- **Pinia**: Alternativa moderna ao Vuex (se migrado)

### Routing & Navigation
- **Vue Router**: Roteamento SPA
- **Dynamic Imports**: Carregamento lazy de rotas

### Development Tools
- **ESLint**: Linter JavaScript/TypeScript
- **Prettier**: Formatador de código
- **Husky**: Git hooks
- **Lint-staged**: Linting em arquivos staged

### Testing
- **Vitest**: Framework de testes unitários
- **Vue Test Utils**: Utilitários para testar componentes Vue
- **jsdom**: Ambiente DOM para testes
- **Coverage**: Cobertura de código frontend

### Build & Bundling
- **Vite**: Build tool moderno
- **Rollup**: Bundler subjacente
- **Tree Shaking**: Eliminação de código morto
- **Code Splitting**: Divisão de código

## DevOps & Infrastructure

### Containerization
- **Docker**: Containerização da aplicação
- **Docker Compose**: Orquestração local
- **Multi-stage builds**: Otimização de imagens

### Web Server & Proxy
- **Nginx**: Proxy reverso e servidor web
- **SSL/TLS**: Certificados Let's Encrypt
- **HTTP/2**: Protocolo moderno
- **Gzip Compression**: Compressão de assets

### Monitoring & Observability
- **New Relic**: APM e monitoramento
- **Scout APM**: Monitoramento de performance
- **Elastic APM**: Observabilidade
- **Sentry**: Tracking de erros (se configurado)

### CI/CD
- **GitHub Actions**: Integração contínua
- **CircleCI**: Pipeline alternativo
- **Automated Testing**: Testes automatizados
- **Deployment Scripts**: Scripts de deploy

## Package Management

### Ruby
- **Bundler**: Gerenciamento de gems
- **RubyGems**: Repositório de pacotes
- **Gemfile.lock**: Lock de versões

### Node.js
- **pnpm**: Gerenciador de pacotes eficiente
- **package.json**: Definição de dependências
- **pnpm-lock.yaml**: Lock de versões

## Development Environment

### Version Control
- **Git**: Controle de versão
- **Git Flow**: Modelo de branching
- **GitHub**: Hospedagem de código

### Code Editors
- **VS Code**: Editor recomendado
- **Extensions**: Ruby, Vue, ESLint, Prettier
- **EditorConfig**: Configuração consistente

### Local Development
- **Rails Server**: Servidor de desenvolvimento
- **Vite Dev Server**: Hot reload frontend
- **Database Seeds**: Dados de desenvolvimento
- **Environment Variables**: Configuração local

## Production Technologies

### Deployment Platforms
- **Heroku**: Platform as a Service
- **AWS**: Amazon Web Services
- **DigitalOcean**: Cloud provider
- **Manual VPS**: Instalação customizada

### Performance Optimization
- **Asset Pipeline**: Otimização de assets
- **CDN**: Content Delivery Network
- **Database Indexing**: Otimização de queries
- **Caching Strategies**: Estratégias de cache

### Security
- **SSL/TLS Certificates**: Criptografia
- **Security Headers**: Cabeçalhos de segurança
- **Rate Limiting**: Controle de taxa
- **Input Validation**: Validação de entrada

## Integration Technologies

### External Services
- **Email Providers**: SMTP, SendGrid, Mailgun
- **File Storage**: AWS S3, Google Cloud Storage
- **Push Notifications**: FCM, APNS
- **Analytics**: Google Analytics, Mixpanel

### Communication Channels
- **Facebook Messenger**: SDK oficial
- **WhatsApp Business**: API oficial
- **Telegram**: Bot API
- **Twitter**: API v2
- **Email**: IMAP/SMTP

### AI & Automation
- **Dialogflow**: Chatbots inteligentes
- **OpenAI**: Integração com GPT (se implementado)
- **Natural Language Processing**: Processamento de linguagem

Esta stack tecnológica garante uma base sólida, escalável e moderna para uma plataforma de suporte ao cliente de nível empresarial.
