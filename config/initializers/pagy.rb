Pagy.translate_with_the_slower_i18n_gem!

# Swap out disabled links for spans; see last section of https://getbootstrap.com/docs/5.3/components/pagination/#disabled
# We might want to push this up to pagy at some point
require "pagy/toolbox/helpers/bootstrap/series_nav"
require "pagy/toolbox/helpers/bootstrap/previous_next_html"
module BootstrapNavWithFewerLinks
  def bootstrap_html_for(which, a_lambda)
    if send(which)
      %(<li class="page-item #{which}">#{
        a_lambda.call(send(which), I18n.t("pagy.%{which}" % {which: which}), classes:    "page-link",
          aria_label: I18n.t("pagy.aria_label.%{which}" % {which: which}))}</li>)
    else
      %(<li class="page-item #{which} disabled"><span class="page-link" aria-label="#{
      I18n.t("pagy.aria_label.%{which}" % {which: which})}">#{I18n.t("pagy.%{which}" % {which: which})}</span></li>)
    end
  end

  def bootstrap_series_nav(classes: "pagination", **)
    a_lambda = a_lambda(**)

    html = %(<ul class="#{classes}">#{bootstrap_html_for(:previous, a_lambda)})
    series(**).each do |item| # series example: [1, :gap, 7, 8, "9", 10, 11, :gap, 36]
      html << case item
      when Integer
        %(<li class="page-item">#{a_lambda.call(item, classes: "page-link")}</li>)
      when String
        %(<li class="page-item active"><span class="page-link" aria-current="page">#{page_label(item)}</span></li>)
      when :gap
        %(<li class="page-item gap disabled"><span class="page-link">#{I18n.t("pagy.gap")}</span></li>)
      else
        raise InternalError, "expected item types in series to be Integer, String or :gap; got #{item.inspect}"
      end
    end
    html << %(#{bootstrap_html_for(:next, a_lambda)}</ul>)

    wrap_series_nav(html, "pagy-bootstrap series-nav", **)
  end
end
Pagy::NumericHelpers.prepend BootstrapNavWithFewerLinks
