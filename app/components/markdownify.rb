require "rinku"

class Components::Markdownify < Components::Base
  register_value_helper :sanitize

  def initialize(markdown, header_offset: 2)
    @markdown = markdown
    @header_offset = header_offset
  end

  def view_template
    html = ::Kramdown::Document.new(
      @markdown,
      header_offset: @header_offset,
      input: "GFM"
    ).to_html
    html = sanitize(html)
    html = Rinku.auto_link(html, :all, "rel=\"nofollow noreferrer\" target=\"_blank\"") do |url|
      url.split(":", 2).compact_blank.last.gsub("//", "")
    end.html_safe # rubocop:disable Rails/OutputSafety
    raw html # rubocop:disable Rails/OutputSafety
  end
end
