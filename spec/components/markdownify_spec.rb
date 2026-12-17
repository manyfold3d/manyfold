# frozen_string_literal: true

require "rails_helper"

RSpec.describe Components::Markdownify, type: :component do
  it "removes javascript: URLs from rendered markdown" do
    text = "[text](javascript:alert(1))"
    expect(render(described_class.new(md: text))).not_to include "javascript:"
  end

  it "allows some safe HTML tags" do
    text = "*test*"
    expect(render(described_class.new(md: text))).to include "<em>"
  end

  it "allows max h3 headings" do
    text = "# Heading"
    expect(render(described_class.new(md: text))).to include "<h3"
  end

  it "produces HTML-safe output" do
    text = "# Heading"
    expect((render described_class.new(md: text)).html_safe?).to be true
  end
end
