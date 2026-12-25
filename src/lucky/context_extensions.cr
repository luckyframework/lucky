class HTTP::Server::Context
  # :nodoc:
  #
  # This is used to store the client's accepted/desired format
  # That way if there is an error, the Errors::Show action will
  # use the same format that the Action used without trying
  # to figure it out again.
  property _clients_desired_format : Symbol? = nil

  # :nodoc:
  #
  # This stores the format extracted from the URL path (e.g., .csv, .json)
  # This takes precedence over Accept header-based format detection
  property _url_format : Lucky::Format | Lucky::FormatRegistry::CustomFormat? = nil

  property _route_resolution : Lucky::Router::Resolution? = nil

  # :nodoc:
  #
  # This value should be unique between each request.
  # Use this to help group logging output to a single request.
  # It can be set through the `RequestIdHandler` config.
  property request_id : String? = nil

  @_cookies : Lucky::CookieJar?

  def cookies : Lucky::CookieJar
    @_cookies ||= Lucky::CookieJar.from_request_cookies(request.cookies)
  end

  def cookies? : Lucky::CookieJar?
    @_cookies
  end

  @_session : Lucky::Session?

  def session : Lucky::Session
    @_session ||= Lucky::Session.from_cookie_jar(cookies)
  end

  def session? : Lucky::Session?
    @_session
  end

  @_flash : Lucky::FlashStore?

  def flash : Lucky::FlashStore
    @_flash ||= Lucky::FlashStore.from_session(session)
  end

  def flash? : Lucky::FlashStore?
    @_flash
  end

  @_params : Lucky::Params?

  def params : Lucky::Params
    @_params ||= Lucky::Params.new(request)
  end
end
