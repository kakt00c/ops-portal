module ApplicationHelper
  def format_date(datetime)
    datetime.strftime("%d.%m.%Y")
  end

  def fraction_to_percentage(fraction, precision: 0)
    number_to_percentage(fraction * 100, precision: precision)
  end

  # The URL search engines should index for this request: the query string is
  # dropped, but each page of a paginated list keeps its own ?page=, as Google
  # advises for pagination.
  def default_canonical_url
    url = request.base_url + request.path
    page = params[:page].to_s.to_i

    page > 1 ? "#{url}?#{{ page: page }.to_query}" : url
  end

  def ops_paginate(scope)
    config = if scope.first_page?
      { window: 1, left: 3, right: 1 }
    elsif scope.last_page?
      { window: 1, left: 1, right: 3 }
    else
      { window: 1, outer_window: 1 }
    end

    raw(
      paginate scope, **config.merge(theme: "ops")
    )
  end
end
