require "json"

config = JSON.parse(File.read(ENV.fetch("REVIEW_CONFIG")))
base_ref = ENV["REVIEW_BASE"] || config.fetch("base_ref", "origin/main")
rails = config.fetch("rails", {})
scope = Regexp.new(ENV["REVIEW_SCOPE"] || rails.fetch("scope", "."))
locales = I18n.available_locales.map(&:to_s)

git = ->(*arguments) { IO.popen([ "git", *arguments ], &:read) }
merge_base = git.call("merge-base", base_ref, "HEAD").strip
abort "review-pages: cannot compare with #{base_ref}; set base_ref in the config" if merge_base.empty?
changed = git.call("diff", "--name-only", "--diff-filter=AM", merge_base, "--", "app/views").lines.map(&:strip)
changed += git.call("ls-files", "--others", "--exclude-standard", "app/views").lines.map(&:strip)
skip_path = rails["keep_locale_paths"] ? /\A\z/ : %r{\A/(#{locales.join("|")})(/|\z)}

VIEW = %r{\Aapp/views/(.+)/([^/]+?)\.html\.(erb|haml|slim)\z}
all_views = Dir["app/views/**/*.html.{erb,haml,slim}"]
sources = all_views.to_h { |file| [ file, File.read(file) ] }

def renderers_of(partial, sources)
  folder, name = partial.match(VIEW).captures.first(2)
  short = name.delete_prefix("_")
  sources.select do |file, source|
    source.match?(/render[\s(]+(partial:\s*)?["']#{Regexp.escape("#{folder}/#{short}")}["']/) ||
      (File.dirname(file) == "app/views/#{folder}" && source.match?(/render[\s(]+(partial:\s*)?["']#{Regexp.escape(short)}["']/))
  end.keys
end

queue = changed.grep(VIEW)
seen = {}
pages_changed = []
until queue.empty?
  file = queue.shift
  next if seen[file]

  seen[file] = true
  next pages_changed << file unless File.basename(file).start_with?("_")

  renderers = renderers_of(file, sources)
  renderers = all_views.select { |view| File.dirname(view) == File.dirname(file) && !File.basename(view).start_with?("_") } if renderers.empty?
  queue.concat(renderers)
end

wanted = Hash.new { |hash, key| hash[key] = [] }
layouts = false
pages_changed.each do |file|
  controller, name = file.match(VIEW).captures.first(2)
  controller.start_with?("layouts") ? layouts = true : wanted[controller] << name
end
wanted.select! { |controller, _| controller.match?(scope) }

wanted.each do |controller, names|
  file = "app/controllers/#{controller}_controller.rb"
  next unless File.exist?(file)

  File.read(file).split(/^\s*def\s+/).drop(1).each do |body|
    action = body[/\A\w+/]
    rendered = body.scan(/render[\s(]+(?:template:\s*|action:\s*)?[:"']([\w\/]+)/).flatten.map { |name| name.split("/").last }
    names << action if (rendered & names).any?
  end
  names.uniq!
end

routes = {}
Rails.application.routes.routes.each do |route|
  next unless route.verb == "GET"
  next unless [ nil, "html" ].include?(route.defaults[:format]&.to_s)
  controller = route.defaults[:controller].to_s
  action = route.defaults[:action].to_s
  next unless wanted.key?(controller) && wanted[controller].include?(action)
  pattern = route.path.spec.to_s.sub("(.:format)", "")
  next if pattern.match?(skip_path)
  key = "#{controller}##{action}"
  key = "#{key}@#{pattern}" if routes.key?(key)
  routes[key] ||= { controller: controller, action: action, pattern: pattern }
end
warn "review-pages: a layout changed, so every page is affected; only pages with their own changes are listed" if layouts

MODELS = rails.fetch("models", {})

def sample_id(param, controller, where)
  name = param == "id" ? controller.split("/").last.singularize : param.delete_suffix("_id")
  namespace = controller.split("/").first.classify
  model = [ (MODELS[controller] if param == "id"), name.classify, "#{namespace}#{name.classify}", "#{namespace}::#{name.classify}" ].compact
    .filter_map(&:safe_constantize).find { |klass| klass.respond_to?(:column_names) }
  return if model.nil?

  relation = model.where(where.select { |column, _| model.column_names.include?(column) })
  relation.order(model.primary_key).pick(model.primary_key)
end

sites = config.fetch("sites").to_h do |site|
  where = site.fetch("record_scope", {})
  overrides = site.fetch("sample_ids", {})
  pages = routes.map do |key, route|
    missing = nil
    path = route[:pattern].gsub(/:(\w+)/) do
      id = overrides["#{key}:#{$1}"] || sample_id($1, route[:controller], where)
      missing ||= $1 if id.nil?
      id || "0"
    end
    { key: key, group: route[:controller].split("/").first, label: "#{route[:controller].split('/').last} · #{route[:action]}", path: path, missing: missing }
  end
  [ URI(site.fetch("url")).then { |uri| uri.port == uri.default_port ? uri.host : "#{uri.host}:#{uri.port}" }, site.slice("key").merge("email" => site.dig("login", "email"), "password" => site.dig("login", "password"), "login_selectors" => site.dig("login", "selectors"), "pages" => pages.sort_by { |page| [ page[:group], page[:path] ] }) ]
end

puts JSON.generate(base: base_ref, branch: git.call("branch", "--show-current").strip, generated_at: Time.now.iso8601, sites: sites)
