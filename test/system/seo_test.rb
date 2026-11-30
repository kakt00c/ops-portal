require "application_system_test_case"

class SeoTest < ApplicationSystemTestCase
  test "issue page has location in title and its own meta tags" do
    issue = issues(:two)
    visit issue_path(issue)

    assert_equal "#{issue.title} – #{issue.municipality.name} | Odkaz pre starostu", page.title
    assert_selector "html[lang=sk]", visible: :all
    assert_selector "meta[name=description][content^='Hello, this is an issue']", visible: :all
    assert_selector "link[rel=canonical][href$='#{issue_path(issue)}']", visible: :all
    assert_selector "meta[property='og:type'][content=article]", visible: :all
    assert_no_selector "meta[name=robots]", visible: :all
  end

  test "issue title and description with quotes and ampersands are escaped once" do
    issue = issues(:two)
    issue.update_columns(title: %q(Lavička & "strom"), description: %q(Auto "BMW" & <b>Co</b> stojí na chodníku))
    visit issue_path(issue)

    assert_equal %Q(Lavička & "strom" – #{issue.municipality.name} | Odkaz pre starostu), page.title
    assert_equal %q(Auto "BMW" & Co stojí na chodníku), find("meta[name=description]", visible: :all)[:content]
  end

  test "home page has default description and is indexable" do
    visit root_path

    assert_equal "Odkaz pre starostu – nahláste podnet svojej obci", page.title
    assert_selector "meta[name=description]", visible: :all
    assert_selector "meta[property='og:type'][content=website]", visible: :all
    assert_no_selector "meta[name=robots]", visible: :all
  end

  test "municipality issue list has its own title and canonical without other filters" do
    municipality = issues(:two).municipality
    visit issues_path(lokalita: [ municipality.name ], kategoria: "Cesty", tab: "map")

    assert_equal "Podnety v lokalite #{municipality.name} | Odkaz pre starostu", page.title
    assert_match(/\AV lokalite #{municipality.name} ľudia nahlásili \d+ podnet/, description)
    assert_selector "h1", text: "Nahlásené dopyty – #{municipality.name}"
    assert_equal issues_url(lokalita: [ municipality.name ]), canonical_url
  end

  test "district issue list names the district with its municipality" do
    district = municipality_districts(:Petržalka)
    visit issues_path(lokalita: [ "Bratislava-Petržalka" ], sort: "newest")

    assert_equal "Podnety v lokalite Petržalka – #{district.municipality.name} | Odkaz pre starostu", page.title
    assert_selector "h1", text: "Nahlásené dopyty – Petržalka – #{district.municipality.name}"
    assert_equal issues_url(lokalita: [ "Bratislava-Petržalka" ]), canonical_url
  end

  test "district issue list description counts its issues" do
    visit issues_path(lokalita: [ "Bratislava-Petržalka" ])
    assert_equal "V lokalite Petržalka – Bratislava zatiaľ nikto nenahlásil podnet. Nahláste prvý a sledujte, ako ho samospráva rieši.", description

    issue = issues(:two)
    issue.update_columns(municipality_district_id: municipality_districts(:Petržalka).id)
    visit issues_path(lokalita: [ "Bratislava-Petržalka" ])
    assert_equal "V lokalite Petržalka – Bratislava ľudia nahlásili 1 podnet. Pozrite si ho na mape a nahláste aj vlastný.", description

    issue.update_columns(state_id: issues_states(:resolved).id)
    visit issues_path(lokalita: [ "Bratislava-Petržalka" ])
    assert_equal "V lokalite Petržalka – Bratislava ľudia nahlásili 1 podnet a samospráva ho vyriešila. Pozrite si ho na mape a nahláste aj vlastný.", description
  end

  test "issue list for several localities is not indexed and canonical to itself" do
    visit issues_path(lokalita: [ "Trnava", "Nitra" ], kategoria: "Cesty", page: 2, tab: "list")

    assert_equal "Nahlásené dopyty | Odkaz pre starostu", page.title
    assert_selector "meta[name=robots][content='noindex, follow']", visible: :all
    assert_equal issues_url(lokalita: [ "Trnava", "Nitra" ], page: 2), canonical_url
  end

  test "issue list for an unknown locality is not indexed" do
    visit issues_path(lokalita: [ "Neexistujúca" ])

    assert_selector "meta[name=robots][content='noindex, follow']", visible: :all
  end

  test "first page of the issue list has no page in its canonical" do
    visit issues_path(page: 1, sort: "newest")

    assert_equal "Nahlásené dopyty | Odkaz pre starostu", page.title
    assert_equal issues_url, canonical_url
  end

  test "each page of the issue list is canonical to itself" do
    visit issues_path(page: 2)
    assert_equal issues_url(page: 2), canonical_url

    municipality = issues(:two).municipality
    visit issues_path(lokalita: [ municipality.name ], page: 2, tab: "list")
    assert_equal issues_url(lokalita: [ municipality.name ], page: 2), canonical_url
  end

  test "other paginated pages keep their page in the canonical" do
    visit "/aktuality?page=2&utm_source=x"
    assert_match %r{://[^/]+/aktuality\?page=2\z}, canonical_url

    visit "/aktuality?page=1"
    assert_match %r{://[^/]+/aktuality\z}, canonical_url
  end

  test "login page is not indexed" do
    visit "/login"

    assert_selector "meta[name=robots][content='noindex, follow']", visible: :all
  end

  private

  def canonical_url
    find("link[rel=canonical]", visible: :all)[:href]
  end

  def description
    find("meta[name=description]", visible: :all)[:content]
  end
end
