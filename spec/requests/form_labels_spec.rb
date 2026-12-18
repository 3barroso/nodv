require 'rails_helper'

RSpec.describe 'Form labels', type: :request do
  it 'associates labels with controls on the sign-in form' do
    get new_session_path

    expect(response).to have_http_status(:ok)
    expect_labels_to_target_controls
  end

  it 'associates labels with controls on the password request form' do
    get new_password_path

    expect(response).to have_http_status(:ok)
    expect_labels_to_target_controls
  end

  it 'associates labels with controls on the organization join request form' do
    organization = create(:organization)
    get join_organization_path(organization.slug)

    expect(response).to have_http_status(:ok)
    expect_labels_to_target_controls
  end

  def expect_labels_to_target_controls
    document = Nokogiri::HTML(response.body)
    labels = document.css('label[for]')

    expect(labels).not_to be_empty
    labels.each do |label|
      expect(document.at_css("##{label['for']}")).to be_present, "expected label #{label.text.inspect} to target ##{label['for']}"
    end
  end
end
