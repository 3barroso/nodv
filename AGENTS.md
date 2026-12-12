# AGENTS.md – Nodv Development Guide

## What is Nodv?
Rails 8.1 web app for confidential informational sharing. PostgreSQL-backed, using Hotwire (Turbo + Stimulus), Tailwind CSS, and Kamal for deployment. The app includes public resources and phases, organizations with slug-based pages, organization membership requests and invitations, and admin management.

## Runtime and Key Versions
- Ruby **4.0.10** from `.ruby-version`
- Rails **8.1.4.1** in `Gemfile.lock` (Gemfile permits the `~> 8.1.3` series)
- PostgreSQL; production database service uses PostgreSQL 17
- `playwright-ruby-client` **1.65.1** and Node `playwright-core` **1.65.1** for browser tests
- Rails assets use Importmap; `package.json` is for the Playwright test CLI, not a JavaScript application build

## Critical Commands

### Setup
```bash
bin/setup                    # Full dev setup: bundle, db:prepare, clear logs
bin/setup --skip-server      # Setup without starting dev server
```

### Development
```bash
bin/dev                      # Start Rails + Tailwind CSS watcher via foreman
bin/rails server             # Rails server only (port 3000)
bin/rails tailwindcss:watch  # CSS watcher only
```

### Testing & Quality
```bash
bundle exec rspec                           # All tests (units + systems)
bundle exec rspec spec/path/to/spec_file    # Single test file
bin/rails db:test:prepare                   # Prepare test database
bin/rubocop                                 # Lint code
bin/rubocop -A                              # Auto-fix style issues
bin/brakeman --no-pager                     # Security scan
bin/importmap audit                         # JS dependency security
```

### Database
```bash
bin/rails db:create          # Create dev/test databases
bin/rails db:migrate         # Run migrations
bin/rails db:seed            # Load seed data (if exists)
bin/rails db:test:prepare    # Prepare test DB (truncate + load schema)
```

## Important Quirks & Gotchas

### Multiple Production Databases
Production uses 4 separate Postgres databases (accessed via Rails' multi-db config in `config/database.yml`):
- `nodv_production` – primary app data
- `nodv_production_cache` – Solid Cache backing (migrations in `db/cache_migrate`)
- `nodv_production_queue` – Solid Queue jobs (migrations in `db/queue_migrate`)
- `nodv_production_cable` – Action Cable (migrations in `db/cable_migrate`)

In development, single `nodv_development` database is used. Migrations must be committed to the appropriate folder.

### Modern Rails 8 Stack
- **Hotwire**: Turbo + Stimulus for SPA-like interactions without JS bundles (uses importmap-rails)
- **Solid gems**: Solid Cache, Solid Queue, Solid Cable for cache/jobs/websockets backed by DB
- **Tailwind CSS**: Watched via `bin/rails tailwindcss:watch` (run in Procfile.dev)
- **Authentication**: App authentication is implemented in Rails controllers/models and uses `bcrypt` for password hashing; review the existing session and password flows before changing it

### Root Routes
- `/` and `/home` render `static#home`; `/up` is the Rails health check.
- Public routes include organizations, phases, resources (including member PDF routes), authors, sessions, and password reset.
- Organization pages use explicit slug routes, including the final `/:slug` route named `organization_root`; organization join, members, phases, resources, requests, and invitations are scoped to that slug.
- Admin management routes live under `/admin`.
- Keep the slug route explicit and last in `config/routes.rb`; do not replace it with a wildcard catch-all that can swallow other routes.

### Testing Setup
- **RSpec**: `spec/` contains model, request, and controller specs. FactoryBot shorthand (`create`, `build`, etc.) is enabled in `spec/rails_helper.rb`; database specs use transactional fixtures.
- **Rails tests**: `test/` contains Minitest tests, including browser system tests under `test/system/`.
- **System tests**: Use `playwright-ruby-client` directly through `ApplicationSystemTestCase` in `test/application_system_test_case.rb`. Its harness starts Puma and Chromium; do not use Capybara or Selenium.
- **Playwright runtime**: Node.js is required for the CLI. Run `npm ci`, then `npx playwright-core install chromium` locally (CI uses `--with-deps`).
- **CI test command**: `bin/rails db:test:prepare test test:system`; this runs Rails unit and system tests. Run RSpec separately with `bundle exec rspec`.
- CI uploads system-test screenshots from `tmp/screenshots` when a job fails.

### CI Runs Four Jobs
1. **brakeman**: Rails security scan
2. **importmap audit**: JavaScript dependency audit
3. **rubocop**: Style/lint check (outputs to GitHub format)
4. **rspec + system tests**: Full test suite with Postgres service

All four must pass. See `.github/workflows/ci.yml` for exact commands.

### Ruby Version
Ruby **4.0.10** (see `.ruby-version`). Use the project's configured Ruby version when running Bundler or Rails commands.

### Dockerfile Version Mismatch
`Dockerfile` currently pins Ruby **4.0.3**, while `.ruby-version` is **4.0.10**. Keep this discrepancy in mind for production builds and update the Dockerfile when intentionally aligning deployment with local/CI Ruby.

### Development Environment
- **foreman** required: auto-installed by `bin/dev` if missing
- **Procfile.dev** defines: Rails server + Tailwind watcher
- **Debug gem**: Set up to allow remote connections (`RUBY_DEBUG_OPEN=true`, `RUBY_DEBUG_LAZY=true`)
- **Port**: Defaults to 3000 (via `$PORT` env var, configurable)

### Asset Pipeline
- **Propshaft** (modern Rails 8 default, not Sprockets)
- **Importmap**: ESM imports, no JS bundler
- Tailwind CSS: Via `tailwindcss-rails` gem with watcher

## App Structure
- `app/models/` – ActiveRecord models for users, authors, resources, phases, organizations, and their associations
- `app/controllers/` – Public and admin controllers, including organization membership and invitation flows
- `app/views/` – Public, admin, and shared layout/template files
- `app/javascript/` – Stimulus controllers and JavaScript modules imported via Importmap
- `app/assets/` – Images, regular stylesheets, and Tailwind CSS source
- `lib/` – Custom lib code (autoloaded except `assets` and `tasks`)
- `spec/` – RSpec model, request, and controller specs plus FactoryBot factories
- `test/` – Rails Minitest tests, including Playwright browser tests in `test/system/`
- `db/migrate/`, `db/cache_migrate/`, `db/queue_migrate/`, `db/cable_migrate/` – Migrations for each database

## Deployment
- **Kamal** (gem installed, config in `config/deploy.yml`)
- Docker-based container deployment
- Must set `RAILS_MASTER_KEY` secret from `config/master.key`
- Solid Queue supervisor runs in Puma process by default (see `config/deploy.yml` `SOLID_QUEUE_IN_PUMA`)

## Testing Before Commit
Always run the full CI suite locally:
```bash
bin/brakeman --no-pager
bin/importmap audit
bin/rubocop
npm ci
npx playwright-core install chromium
bin/rails db:test:prepare test test:system
```

Order does not matter, but all must pass.
