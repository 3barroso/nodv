require "application_system_test_case"

class AdminPhaseEditTest < ApplicationSystemTestCase
  setup do
    @admin = User.create!(email: "phase-editor@example.com", password: "password123", admin: true)
    @phase = Phase.create!(
      name: "Console Check Phase",
      summary: "Existing phase summary",
      description: "Existing phase description"
    )
  end

  teardown do
    @phase&.destroy!
    @admin&.destroy!
  end

  test "admin can sign in" do
    sign_in_as_admin

    assert_equal 1, @page.get_by_role("link", name: "Phases", exact: true).count
    assert_equal 1, @page.get_by_role("link", name: "Log Out").count
  end

  test "edit form loads the current phase content" do
    sign_in_as_admin
    visit edit_admin_phase_path(@phase)

    assert_equal @phase.name, @page.locator("#admin_phase_name").input_value
    assert_equal @phase.summary, @page.locator("#admin_phase_summary").input_value
    assert_equal @phase.description, @page.locator("#admin_phase_description").input_value
  end

  test "admin can save changed phase content" do
    sign_in_as_admin
    visit edit_admin_phase_path(@phase)

    @page.locator("#admin_phase_name").fill("Updated phase name")
    @page.locator("#admin_phase_summary").fill("Updated phase summary")
    @page.locator("#admin_phase_description").fill("Updated phase description")
    @page.get_by_role("button", name: "Save phase").click

    @page.get_by_text("Phase updated", exact: true).wait_for(state: "visible")
    assert_includes @page.locator("body").inner_text, "Phase updated"
    assert_includes @page.locator("body").inner_text, "Edit: Updated phase name"
    assert_equal "Updated phase name", @phase.reload.name
    assert_equal "Updated phase summary", @phase.summary
    assert_equal "Updated phase description", @phase.description
  end

  test "phase edit page has no CSP eval console error" do
    sign_in_as_admin
    visit edit_admin_phase_path(@phase)
    assert_includes @page.locator("body").inner_text, "Edit: #{@phase.name}"

    assert_no_match(/content security policy.*eval|eval.*content security policy/i, @browser_console_messages.join("\n"))
  end

  private

  def sign_in_as_admin
    visit new_session_path
    @page.get_by_label("Email").fill(@admin.email)
    @page.get_by_label("Password").fill("password123")
    @page.get_by_role("button", name: "Sign in").click
    @page.get_by_role("link", name: "Log Out").wait_for(state: "visible")
  end
end
