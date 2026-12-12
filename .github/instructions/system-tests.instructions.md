---
description: "Use when changing Rails Minitest system tests or Playwright browser coverage."
applyTo: "test/system/**/*_test.rb,test/application_system_test_case.rb"
---
- Extend `ApplicationSystemTestCase` and use the existing Ruby `playwright-ruby-client` harness.
- Use Playwright locators such as `get_by_role`, `get_by_label`, and `locator`; do not add Capybara or Selenium.
- Keep browser tests focused on browser-visible behavior, JavaScript, Turbo, and navigation; use RSpec request/model specs for database and server-side behavior.
- Use Rails named route helpers for paths where practical.
- Ensure browser/server resources are cleaned up through the shared harness lifecycle.