require "application_system_test_case"

class AdminResourceInteractionsTest < ApplicationSystemTestCase
  setup do
    @admin = User.create!(email: "resource-browser-admin@example.com", password: "password123", admin: true)
  end

  teardown do
    UserRequest.where(created_user: @admin).destroy_all if @admin
    @admin&.destroy!
  rescue ActiveRecord::RecordNotDestroyed
  end

  test "resource phase and audience selections are added before saving" do
    parent = Phase.create!(name: "Browser parent")
    sub_phase = Phase.create!(name: "Browser subphase", parent: parent)
    audience = AudienceType.create!(name: "Browser audience")
    resource = Resource.create!(name: "Interactive resource", author: @admin.authors.first)

    sign_in_as_admin
    visit edit_admin_resource_path(resource)

    @page.locator("#resource_phase_parent_id").select_option(value: parent.id.to_s)
    @page.locator("#resource_phase_sub_phase_id").select_option(value: sub_phase.id.to_s)
    @page.get_by_role("button", name: "Add phase").click

    assert @page.get_by_text("Browser parent / Browser subphase", exact: true).count >= 1

    @page.locator("#admin_resource_audience_type_ids").select_option(value: [ audience.id.to_s ])
    @page.get_by_role("button", name: "Save resource").click

    @page.get_by_text("Resource updated", exact: false).wait_for(state: "visible")
    assert resource.reload.phases.include?(sub_phase)
    assert resource.audience_types.include?(audience)
  ensure
    resource&.destroy!
    sub_phase&.destroy!
    parent&.destroy!
    audience&.destroy!
  end

  test "resource preview renders a Turbo Stream response" do
    resource = Resource.create!(name: "Preview resource", author: @admin.authors.first)

    sign_in_as_admin
    visit edit_admin_resource_path(resource)

    editor = @page.locator("#admin_resource_description")
    editor.evaluate("(element) => { element.value = 'Preview body'; element.dispatchEvent(new Event('input', { bubbles: true })); }")
    @page.get_by_role("button", name: "Preview").click

    preview = @page.locator("#preview")
    preview.get_by_text("Preview body", exact: true).wait_for(state: "visible")
    assert preview.visible?
  ensure
    resource&.destroy!
  end

  test "phase expansion shows root and subphase resources" do
    phase = Phase.create!(name: "Browser disclosure phase", summary: "Browser summary")
    sub_phase = Phase.create!(name: "Browser disclosure subphase", parent: phase)
    organization = Organization.create!(name: "Browser resource organization", slug: "browser-resource-organization")
    approved_request = UserRequest.create!(
      organization: organization,
      created_user: @admin,
      email: @admin.email,
      first_name: "Resource",
      last_name: "Admin",
      purpose: "Create browser test resources",
      reason: "Approved test account",
      submitted: true,
      reviewed: true,
      approved: true
    )
    root_resource = Resource.create!(name: "Browser root resource", author: @admin.authors.first, publisher: @admin, status: :published)
    subphase_resource = Resource.create!(name: "Browser subphase resource", author: @admin.authors.first, publisher: @admin, status: :published)
    PhaseResource.create!(phase: phase, resource: root_resource)
    PhaseResource.create!(phase: sub_phase, resource: subphase_resource)

    visit phases_path
    @page.get_by_role("heading", name: "Phases").wait_for(state: "visible")

    phase_button = @page.locator('button[data-phase-disclosure-target="button"]').first
    assert_equal "rgb(233, 213, 255)", phase_button.evaluate("element => getComputedStyle(element).borderColor")
    phase_button.hover
    assert_equal "rgb(139, 0, 211)", phase_button.evaluate("element => getComputedStyle(element).borderColor")
    phase_button.click
    assert @page.get_by_role("link", name: /Browser root resource/).visible?
    assert @page.get_by_role("link", name: /Browser subphase resource/).visible?
    assert_equal 0, @page.locator('button[data-phase-disclosure-target="resourceButton"]').count
  ensure
    root_resource&.destroy!
    subphase_resource&.destroy!
    sub_phase&.destroy!
    phase&.destroy!
    approved_request&.destroy!
    organization&.destroy!
  end

  test "quick exit clears browser storage and closes the page" do
    @page.goto(URI.join(@base_url, root_path).to_s)
    @page.evaluate("() => { localStorage.setItem('browser-test', 'keep-me'); sessionStorage.setItem('browser-test', 'keep-me'); }")

    @page.keyboard.press("Escape")
    @page.keyboard.press("Escape")

    @page.wait_for_url("https://www.google.com/?gws_rd=ssl", timeout: 3_000)
    assert_includes @page.url, "https://www.google.com/?gws_rd=ssl"

    @page.goto(URI.join(@base_url, root_path).to_s)
    assert_nil @page.evaluate("() => localStorage.getItem('browser-test')")
    assert_nil @page.evaluate("() => sessionStorage.getItem('browser-test')")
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
