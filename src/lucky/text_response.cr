{% if !flag?(:without_zlib) %}
  require "compress/gzip"
{% end %}

# Writes the *content_type*, *status*, and *body* to the *context* for text responses.
#
# There are two settings in `Lucky::Server.settings` that determine if
# the text response is gzip encoded; `Lucky::Server.settings.gzip_enabled` and `Lucky::Server.settings.gzip_content_types`.
# These settings can be adjusted in your Lucky app under config/server.cr
class Lucky::TextResponse < Lucky::Response
  DEFAULT_STATUS = 200

  getter context, content_type, body, enable_cookies
  getter debug_message : String?

  def initialize(@context : HTTP::Server::Context,
                 @content_type : String,
                 @body : String | IO,
                 @status : Int32? = nil,
                 @debug_message : String? = nil,
                 @enable_cookies : Bool = true)
  end

  def print : Nil
    # `enable_cookies` is a global flag that does not allow cookies to be written if set to false
    # but if flash, session, or cookies are never changed in the action, we can skip writing them to the response
    # this is useful for performance
    if enable_cookies
      write_flash if context.flash? && context.flash.updated?
      write_session if context.session? && context.session.updated?
      write_cookies if context.cookies? && context.cookies.updated?
    end
    context.response.content_type = content_type
    context.response.status_code = status
    context.response.headers.add "Date", HTTP.format_time(Time.utc)
    gzip if should_gzip?
    context.response.print(body) if should_print?
  rescue ex : IO::Error
    Lucky::Log.error(exception: ex) { "Broken Pipe: Maybe the client navigated away?" }
  end

  def status : Int
    @status || context.response.status_code || DEFAULT_STATUS
  end

  private def gzip : Nil
    context.response.headers["Content-Encoding"] = "gzip"
    context.response.output = Compress::Gzip::Writer.new(context.response.output, sync_close: true)
  end

  private def should_gzip? : Bool
    {% if flag?(:without_zlib) %}
      false
    {% else %}
      Lucky::Server.settings.gzip_enabled &&
        context.request.headers.includes_word?("Accept-Encoding", "gzip") &&
        Lucky::Server.settings.gzip_content_types.includes?(content_type)
    {% end %}
  end

  private def should_print? : Bool
    context.request.method.downcase != "head"
  end

  private def write_flash : Nil
    context.session.set(
      Lucky::FlashStore::SESSION_KEY,
      context.flash.to_json
    )
  end

  private def write_session : Nil
    context.cookies.set(
      Lucky::Session.settings.key,
      context.session.to_json
    )
  end

  private def write_cookies : Nil
    response = context.response

    context.cookies.updated.each do |cookie|
      response.cookies[cookie.name] = cookie
    end

    response.cookies.add_response_headers(response.headers)
  end
end
