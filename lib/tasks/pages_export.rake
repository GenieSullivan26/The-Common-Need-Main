# frozen_string_literal: true

namespace :pages do
  desc "Export live Rails 8 5-Role PWA + manifest + service worker into _site/ for GitHub Pages preview"
  task export: :environment do
    require "fileutils"

    out_dir = Rails.root.join(ENV.fetch("PAGES_OUTPUT_DIR", "_site"))
    FileUtils.rm_rf(out_dir)
    FileUtils.mkdir_p(out_dir)
    FileUtils.touch(out_dir.join(".nojekyll"))

    css_path = Rails.root.join("app/assets/builds/application.css")
    compiled_css = css_path.exist? ? File.read(css_path) : ""

    session = ActionDispatch::Integration::Session.new(Rails.application)

    icons_src = Rails.root.join("public/icons")
    FileUtils.cp_r(icons_src, out_dir.join("icons")) if icons_src.exist?

    render_page = lambda do |route_path, asset_prefix = "./"|
      session.get(route_path)
      unless session.response.successful?
        abort("Failed to render #{route_path}: HTTP #{session.response.status}")
      end

      html = session.response.body.dup
      html.sub!(%r{<link rel="manifest" href="/manifest\.json">}, '<link rel="manifest" href="./manifest.json">')
      html.gsub!('href="/icons/common-need-192.png"', %(href="#{asset_prefix}icons/common-need-192.png"))
      html.sub!(%r{<link [^>]*rel="stylesheet"[^>]*application[^>]*>}, "<style>\n#{compiled_css}\n</style>")
      html.gsub!(%r{<script type="importmap"[^>]*>.*?</script>}m, "")
      html.gsub!(%r{<link rel="modulepreload"[^>]*>\s*}, "")
      html.gsub!(%r{<script type="module">import "application"</script>}, "")
      html
    end

    # Manifest & Service Worker from native Rails 8 PwaController
    session.get("/manifest.json")
    raw_manifest = session.response.body.gsub('"start_url": "/"', '"start_url": "./"').gsub('"scope": "/"', '"scope": "./"')
    root_manifest = raw_manifest.gsub('"/icons/', '"./icons/')
    subpath_manifest = raw_manifest.gsub('"/icons/', '"../icons/')
    File.write(out_dir.join("manifest.json"), root_manifest)

    session.get("/service-worker.js")
    File.write(out_dir.join("service-worker.js"), session.response.body)

    # Root unified 5-role switcher PWA + 404 fallback
    root_html = render_page.call("/", "./")
    File.write(out_dir.join("index.html"), root_html)
    File.write(out_dir.join("404.html"), root_html)

    # Dedicated role subpaths (locked to each role)
    role_routes = {
      "member" => "/member",
      "volunteer" => "/volunteer",
      "partner" => "/partner",
      "nonprofit" => "/nonprofit",
      "local-node" => "/local_node",
      "local_node" => "/local_node",
      "node_admin" => "/node_admin",
      "central-hub" => "/federation",
      "federation" => "/federation",
      "network" => "/network",
      "login" => "/login",
      "sign_in" => "/sign_in"
    }

    role_routes.each do |dir_name, route_path|
      sub_dir = out_dir.join(dir_name)
      FileUtils.mkdir_p(sub_dir)
      File.write(sub_dir.join("index.html"), render_page.call(route_path, "../"))
      File.write(sub_dir.join("manifest.json"), subpath_manifest)
      File.write(sub_dir.join("service-worker.js"), File.read(out_dir.join("service-worker.js")))
    end

    puts "Exported Standalone Rails 8 5-Role PWA to #{out_dir} (#{role_routes.size + 1} entrypoints)"
  end
end
