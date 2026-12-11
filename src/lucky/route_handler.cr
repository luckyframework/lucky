require "colorize"

class Lucky::RouteHandler
  include HTTP::Handler

  # Assuming a request path comes in for `/reports.json`,
  # we find and actions with an explicit extension set like `/reports.json`. If none are found,
  # then we look for `/reports` that accepts the json mime type.
  def call(context : HTTP::Server::Context)
    resolution = Lucky.router.resolve(context)

    if url_format = resolution.url_format
      context._url_format = url_format
    end

    if match = resolution.match
      route_params = match.params.to_h
      if match.payload.valid_path_params?(route_params)
        Lucky::Log.dexter.debug { {handled_by: match.payload.to_s} }
        return match.payload.new(context, route_params).perform_action
      end
    end

    call_next(context)
  end
end
