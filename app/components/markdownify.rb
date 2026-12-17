class Components::Markdownify < Components::Base
  register_output_helper :sanitize

  def initialize(markdown, header_offset: 2)
    @markdown = markdown
    @header_offset = header_offset
  end

  def view_template
    sanitize(
      ::Kramdown::Document.new(
        @markdown,
        header_offset: @header_offset,
        input: "GFM"
      ).to_html
    )
  end

end
