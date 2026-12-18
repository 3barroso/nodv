FactoryBot.define do
  factory :resource do
    name { "MyString" }
    status { :draft }

    after(:build) do |resource|
      if resource.published? && resource.publisher.nil?
        resource.publisher = create(:user, admin: true, email: "resource-publisher-#{SecureRandom.hex(4)}@example.com")
      end
    end
  end
end
