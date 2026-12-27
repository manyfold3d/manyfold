# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::Card, type: :component do
  it "returns the correct HTML for the card" do # rubocop:todo RSpec/MultipleExpectations
    html = render(described_class.new(variant: "test", title: "Test Title") { "Test Content" })
    doc = Nokogiri::HTML(html)
    expect(doc.at("div.card")["class"]).to include("card card-component mb-3 border-test")
    expect(doc.at("div.card-header")["class"]).to include("bg-test text-bg-test")
    expect(doc.at("div.card-body").text).to eq("Test Content")
  end
end
