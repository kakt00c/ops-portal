require "test_helper"

class GenerateSitemapJobTest < ActiveJob::TestCase
  setup do
    @public_path = Dir.mktmpdir
    @original_public_path = SitemapGenerator::Sitemap.public_path
    @original_verbose = SitemapGenerator.verbose
    SitemapGenerator::Sitemap.public_path = @public_path
    SitemapGenerator.verbose = false
  end

  teardown do
    SitemapGenerator::Sitemap.public_path = @original_public_path.to_s
    SitemapGenerator.verbose = @original_verbose
    FileUtils.remove_entry(@public_path)
  end

  test "lists issues, municipality lists and lists of districts with a searchable issue" do
    issue = issues(:two)
    issue.update_columns(municipality_district_id: municipality_districts(:Petržalka).id)

    GenerateSitemapJob.perform_now

    urls = sitemap_urls
    assert_includes urls, "https://novy.odkazprestarostu.sk/dopyty/#{issue.id}"
    assert_includes urls, "https://novy.odkazprestarostu.sk/dopyty?lokalita%5B%5D=Bratislava"
    assert_includes urls, "https://novy.odkazprestarostu.sk/dopyty?lokalita%5B%5D=Bratislava-Petr%C5%BEalka"
    assert_not_includes urls, "https://novy.odkazprestarostu.sk/dopyty?lokalita%5B%5D=Bratislava-Ru%C5%BEinov"
  end

  private

  def sitemap_urls
    Dir[File.join(@public_path, "sitemaps", "*.xml.gz")].flat_map do |file|
      Zlib::GzipReader.open(file) { |gz| Nokogiri::XML(gz.read).remove_namespaces!.xpath("//url/loc").map(&:text) }
    end
  end
end
