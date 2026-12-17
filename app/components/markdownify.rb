require "rinku"

class Components::Markdownify < Components::Base
  register_value_helper :sanitize

  def initialize(md:, header_offset: 2, link_github_usernames: false)
    @markdown = md
    @header_offset = header_offset
    @link_github_usernames = link_github_usernames
  end

  def before_template
    @markdown = link_github_usernames(@markdown) if @link_github_usernames
    @html = ::Kramdown::Document.new(
      @markdown,
      header_offset: @header_offset,
      input: "GFM"
    ).to_html
    @html = sanitize(@html, tags: Rails::HTML::Concern::Scrubber::SafeList::DEFAULT_ALLOWED_TAGS + %w[table tr td th tbody thead])
    @html = Rinku.auto_link(@html, :all, "rel=\"nofollow noreferrer\" target=\"_blank\"") { link_text(it) }.html_safe # rubocop:disable Rails/OutputSafety
  end

  def view_template
    raw @html # rubocop:disable Rails/OutputSafety
  end

  def link_github_usernames(markdown)
    markdown.gsub(/@([[:alnum:]\-_]+)/) do
      "[@#{$1}](https://github.com/#{$1})"
    end
  end

  def link_text(url)
    case url
    when /(https?:\/\/|^)github.com\/([[:alnum:]_-]+)\/([[:alnum:]_-]+)\/(pull|issues)\/([[:digit:]]+)/
      "#{$2}/#{$3}##{$5}"
    else
      url.split(":", 2).compact_blank.last.gsub("//", "")
    end
  end
end
