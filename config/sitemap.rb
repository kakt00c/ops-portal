SitemapGenerator::Sitemap.default_host = "https://novy.odkazprestarostu.sk/"
SitemapGenerator::Sitemap.sitemaps_path = "sitemaps/"

# Ping search engines when sitemap is generated
# Google deprecated their ping endpoint - use Search Console instead
# Bing still supports pinging
SitemapGenerator::Sitemap.search_engines = {
  bing: "http://www.bing.com/webmasterportal/ping.aspx?siteMap=%s"
}

SitemapGenerator::Sitemap.create do
  add root_path, changefreq: "daily", priority: 1.0

  add "/aktuality", changefreq: "weekly", priority: 0.8

  Issue.searchable.find_each do |issue|
    add issue_path(issue),
        lastmod: issue.updated_at,
        changefreq: "weekly",
        priority: 0.8
  end

  root_category_id = ENV["CMS_ROOT_CATEGORY_ID"].to_i
  Cms::Page.published.includes(:category).find_each do |page|
    if page.category_id == root_category_id || page.category.nil?
      path = page.slug
    else
      path = "#{page.category.slug}/#{page.slug}"
    end

    add path, lastmod: page.updated_at, changefreq: "weekly", priority: 0.7
  end

  Municipality.on_new_portal.find_each do |municipality|
    add issues_path(lokalita: [ SearchEngine::LocalitySelection.param(municipality) ]),
        changefreq: "daily",
        priority: 0.6
  end

  # Only districts with a searchable issue: an empty district list has nothing
  # to rank for.
  MunicipalityDistrict.joins(:municipality).merge(Municipality.on_new_portal)
                      .where(id: Issue.searchable.select(:municipality_district_id))
                      .includes(:municipality).find_each do |district|
    add issues_path(lokalita: [ SearchEngine::LocalitySelection.param(district) ]),
        changefreq: "daily",
        priority: 0.6
  end
end
