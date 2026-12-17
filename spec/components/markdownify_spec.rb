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

  it "allows markdown links" do
    text = "click [here](https://manyfold.app) please"
    expect(render(described_class.new(md: text))).to include "click <a href=\"https://manyfold.app\">here</a> please"
  end

  it "autolinks bare URLs" do
    text = "visit https://manyfold.app"
    expect(render(described_class.new(md: text))).to include "<a href=\"https://manyfold.app\" rel=\"nofollow noreferrer\" target=\"_blank\">manyfold.app</a>"
  end

  it "creates short link names for github PRs" do
    text = "fixed in https://github.com/manyfold3d/manyfold/pull/1234"
    expect(render(described_class.new(md: text))).to include "<a href=\"https://github.com/manyfold3d/manyfold/pull/1234\" rel=\"nofollow noreferrer\" target=\"_blank\">manyfold3d/manyfold#1234</a>"
  end

  it "creates short link names for github issues" do
    text = "reported in https://github.com/manyfold3d/manyfold/issues/1234"
    expect(render(described_class.new(md: text))).to include "<a href=\"https://github.com/manyfold3d/manyfold/issues/1234\" rel=\"nofollow noreferrer\" target=\"_blank\">manyfold3d/manyfold#1234</a>"
  end

  it "leaves usernames alone by default" do
    text = "by @Floppy in #1234"
    expect(render(described_class.new(md: text))).not_to include "<a"
  end

  it "autolinks usernames to github if enabled" do
    text = "by @Floppy in #1234"
    expect(render(described_class.new(md: text, link_github_usernames: true))).to include "<a href=\"https://github.com/Floppy\">@Floppy</a> in #1234"
  end

  it "allows markdown tables" do # rubocop:disable RSpec/ExampleLength
    text = <<~EOF
      |col1|col2|
      |----|----|
      |thing1|thing2|
    EOF
    expect(render(described_class.new(md: text))).to include "<table>"
  end

  it "allows max h3 headings by default" do
    text = "# Heading"
    expect(render(described_class.new(md: text))).to include "<h3"
  end

  it "allows adjusting header offset" do
    text = "# Heading"
    expect(render(described_class.new(md: text, header_offset: 3))).to include "<h4"
  end

  it "produces HTML-safe output" do
    text = "# Heading"
    expect((render described_class.new(md: text)).html_safe?).to be true
  end
end
