# :nodoc:
class Lucky::Router
  alias Match = LuckyRouter::CompiledMatch(Lucky::Action.class)
  alias UrlFormat = Lucky::Format | Lucky::FormatRegistry::CustomFormat

  record Resolution, method : String, path : String, match : Match?, url_format : UrlFormat?

  @matcher = LuckyRouter::Matcher(Lucky::Action.class).new
  @compiled = Atomic(LuckyRouter::CompiledMatcher(Lucky::Action.class)?).new(nil)
  @lock = Mutex.new

  # Array of path, method, and payload
  def list_routes : Array(Tuple(String, String, Lucky::Action.class))
    @matcher.list_routes
  end

  def add(method : Symbol, path : String, action : Lucky::Action.class) : Nil
    @lock.synchronize do
      @matcher.add(method.to_s, path, action)
      @compiled.set(nil)
    end
  end

  def find_action(method : Symbol | String, path : String) : Match?
    compiled.match(normalize_method(method.to_s), path)
  end

  def find_action(request : HTTP::Request) : Match?
    find_action(request.method, request.path)
  end

  def resolve(context : HTTP::Server::Context) : Resolution
    method = context.request.method
    path = context.request.path

    if (cached = context._route_resolution) && cached.method == method && cached.path == path
      return cached
    end

    resolution = build_resolution(method, path)
    context._route_resolution = resolution
    resolution
  end

  private def build_resolution(method : String, path : String) : Resolution
    match = find_action(method, path)
    url_format = nil

    if format = Lucky::MimeType.extract_format_from_path(path)
      if match.nil? || format_absorbed_by_param?(match, path)
        url_format = format
        path_without_format = path.sub(/^([^?]*)\.[a-zA-Z0-9]+(\?.*)?$/, "\\1\\2")
        match = find_action(method, path_without_format)
      end
    end

    Resolution.new(method, path, match, url_format)
  end

  private def format_absorbed_by_param?(match : Match, path : String) : Bool
    if extension_match = path.match(/^[^?]*\.([a-zA-Z0-9]+)(?:\?|$)/)
      suffix = ".#{extension_match[1]}"
      match.params.any? { |_name, value| value.ends_with?(suffix) }
    else
      false
    end
  end

  private def compiled : LuckyRouter::CompiledMatcher(Lucky::Action.class)
    @compiled.get || @lock.synchronize do
      @compiled.get || @matcher.compile.tap { |snapshot| @compiled.set(snapshot) }
    end
  end

  # Returns the string literals to avoid extra allocations on the heap.
  private def normalize_method(method : String) : String
    case method
    when "GET"     then "get"
    when "POST"    then "post"
    when "PUT"     then "put"
    when "PATCH"   then "patch"
    when "DELETE"  then "delete"
    when "HEAD"    then "head"
    when "OPTIONS" then "options"
    when "TRACE"   then "trace"
    when "QUERY"   then "query"
    else                method.downcase
    end
  end
end
