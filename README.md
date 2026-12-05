# README

## About Nodv
Rails web app for confidential informational sharing: knowdv, nodv

## Dependencies
Ruby version - 4.0.0
Rails version - 8.1.2
Postgres - v17

### Contributing

Clone repository, and install dependencies

## Local usage

### Starting the application

`bin/dev`

### Test suite & syntax

RSpec tests:

`bundle exec rspec`

Ruby style checks:

`bin/rubocop`

## GitHub Actions locally

The CI workflow in `.github/workflows/ci.yml` runs Ruby security scanning, JavaScript dependency scanning, Ruby linting, and Rails plus Playwright tests.

For the closest environment match, use `act`, which runs workflow jobs in Docker containers:

```bash
brew install act
brew install --cask docker
# Start Docker Desktop before continuing.
act pull_request
```

Run a single job when only one area is relevant:

```bash
act -j scan_ruby
act -j scan_js
act -j lint
act -j test
```

To reproduce CI directly without `act`, run:

```bash
bin/brakeman --no-pager
bin/importmap audit
bin/rubocop -f github
npm ci
bin/rails db:test:prepare test test:system
```

The test job expects PostgreSQL. If local PostgreSQL credentials differ, set `DATABASE_URL` explicitly:

```bash
DATABASE_URL=postgres://postgres:postgres@localhost:5432 \
  bin/rails db:test:prepare test test:system
```

## Playwright system tests

System tests use the Ruby Playwright client, not Capybara. The shared harness in `test/application_system_test_case.rb` starts a Puma server on an automatically selected local port and starts headless Chromium for each test. The test closes its browser and stops the server during teardown, and Rails routes can be used to build page paths such as `edit_admin_phase_path`.

Tests live in `test/system/` and are inherited from `ApplicationSystemTestCase`. Playwright locators use Ruby methods such as `get_by_role`, `get_by_label`, `locator`, and `fill`.

The browser suite covers behavior that HTTP-level RSpec requests cannot validate reliably: real sign-in navigation, phase editing and saving, Stimulus resource-phase and audience controls, Turbo Stream resource previews, phase disclosure controls, browser console/CSP errors, and the quick-exit behavior. Keep browser assertions focused on DOM and JavaScript behavior while RSpec remains the primary coverage for routing, authorization, database state, and validation.

### Run locally

Install Ruby dependencies and prepare the PostgreSQL test database:

```bash
bundle install
bin/rails db:test:prepare
```

Install the locked Node dependency and Chromium:

```bash
npm ci
npx playwright-core install chromium
```

Then run all unit and system tests:

```bash
bin/rails test test:system
```

Or run only the system test directory:

```bash
bin/rails test:system
```

To run a specific system test:

```bash
bin/rails test test/system/admin_phase_edit_test.rb
```

The Playwright executable normally resolves to `node_modules/.bin/playwright-core` automatically. It can be overridden for a custom Playwright installation:

```bash
PLAYWRIGHT_CLI_EXECUTABLE_PATH=/path/to/playwright-core bin/rails test:system
```

