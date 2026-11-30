module IssuesHelper
  def issue_preview?
    @preview.present?
  end

  def issue_actions_allowed?
    !issue_preview?
  end

  def can_vote_on_activity?(activity)
    issue_actions_allowed? && !activity.authored_by?(current_user)
  end

  def activity_vote_disabled_reason(activity)
    "Vlastný príspevok nemôžete hodnotiť." if activity.authored_by?(current_user)
  end

  def can_edit_issue?(issue)
    issue_actions_allowed? && current_user.can_edit?(issue)
  end

  def can_like_issue?(issue)
    issue_actions_allowed? && issue.publicly_visible?
  end

  def show_issue_likes_count?(issue)
    issue.likes_count > 0 && issue.publicly_visible?
  end

  def can_share_issue?(issue)
    issue_actions_allowed? && issue.publicly_visible?
  end

  def format_draft_address(draft)
    return "Nezistené" unless draft.address_data
    street = [ draft.address_street, draft.address_house_number ].compact.join(" ")
    [ street, draft.address_municipality, draft.address_city ].compact.join(", ")
  end

  def format_issue_address(issue)
    [ issue.address_street.presence, issue.municipality_district&.name, issue.municipality&.name ].compact.join(", ")
  end

  # The single active municipality the issue list is filtered to, if any.
  # Used to give each municipality's list its own title and canonical URL.
  # A district (e.g. "Bratislava-Petržalka") or several localities don't count.
  def listed_municipality
    return @listed_municipality if defined?(@listed_municipality)

    values = Array(params[:lokalita]).select { it.is_a?(String) }.map(&:strip).compact_blank.uniq
    @listed_municipality = (Municipality.active.find_by(name: values.first) if values.one?)
  end

  # /dopyty with the current filters and params on top. :lokalita takes
  # municipalities and districts (one or a list) as well as values.
  def search_issues_path(params = {})
    if params.key?(:lokalita)
      params = params.merge(lokalita: Array(params[:lokalita]).map { SearchEngine::LocalitySelection.param(it) })
    end

    if @search_results
      issues_path(@search_results.search_params.merge(params))
    else
      issues_path(params)
    end
  end

  # Keeps the current filters when a text search is submitted. A list param needs one
  # name[] field per value: a single field would join the values with spaces.
  def hidden_search_param_fields(except:)
    return unless @search_results

    fields = @search_results.search_params.except(except).compact.flat_map do |name, value|
      if value.is_a?(Array)
        value.map { |item| hidden_field_tag("#{name}[]", item, id: nil) }
      else
        hidden_field_tag(name, value, id: nil)
      end
    end

    safe_join(fields)
  end

  def praise_image_tag(issue)
    image_tag "pochvala-#{(issue.id % 6) + 1}.png", alt: "Pochvala"
  end

  def issue_effective_date(issue, **options)
    date = issue.resolution_started_at || issue.created_at
    l(date.to_date, **options)
  end

  def issue_state_badge(issue, html_options = {})
    name = issue.archived? ? "Archivovaný" : issue.state.name

    html_options[:class] = class_names(
      "state",
      "state-#{name.parameterize}",
      html_options[:class]
    )

    tag.div(name, **html_options)
  end
end
