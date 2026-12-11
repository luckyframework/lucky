require "../spec_helper"

describe Lucky::Router do
  it "routes based on the method name and path" do
    Lucky.router.add :get, "/router-test1", Lucky::Action

    Lucky.router.find_action(:get, "/router-test1").should_not be_nil
    Lucky.router.find_action("get", "/router-test1").should_not be_nil
    Lucky.router.find_action(:post, "/router-test1").should be_nil
  end

  it "finds the associated get route by a head method" do
    Lucky.router.add :get, "/router-test2", Lucky::Action

    Lucky.router.find_action(:head, "/router-test2").should_not be_nil
    Lucky.router.find_action("head", "/router-test2").should_not be_nil
  end

  it "finds the route with an optional parts" do
    Lucky.router.add :get, "/complex_path/:required/?:optional_a/?:optional_b", Lucky::Action

    Lucky.router.find_action(:get, "/complex_path/1/2/3").should_not be_nil
    Lucky.router.find_action(:get, "/complex_path/1/2").should_not be_nil
    Lucky.router.find_action(:get, "/complex_path/1").should_not be_nil
  end

  it "finds routes that are added after a lookup has already happened" do
    Lucky.router.find_action(:get, "/router-test-late").should be_nil

    Lucky.router.add :get, "/router-test-late", Lucky::Action

    Lucky.router.find_action(:get, "/router-test-late").should_not be_nil
  end

  it "matches the method regardless of casing" do
    Lucky.router.add :delete, "/router-test-casing/:id", Lucky::Action

    match = Lucky.router.find_action("DELETE", "/router-test-casing/4").should_not be_nil
    match.params["id"].should eq "4"
    Lucky.router.find_action("Delete", "/router-test-casing/4").should_not be_nil
  end

  it "finds routes for the QUERY method and custom methods" do
    Lucky.router.add :query, "/router-test-query", Lucky::Action
    Lucky.router.add :propfind, "/router-test-custom", Lucky::Action

    Lucky.router.find_action("QUERY", "/router-test-query").should_not be_nil
    Lucky.router.find_action("PROPFIND", "/router-test-custom").should_not be_nil
    Lucky.router.find_action("QUERY", "/router-test-custom").should be_nil
  end

  describe "#resolve" do
    it "reuses the resolution for the same request" do
      Lucky.router.add :get, "/router-test-resolve/:id", Lucky::Action
      context = build_context(path: "/router-test-resolve/1")

      first = Lucky.router.resolve(context)
      first.match.should_not be_nil
      context._route_resolution.should eq first

      Lucky.router.resolve(context).should eq first
    end

    it "resolves again when the request method changes" do
      Lucky.router.add :put, "/router-test-resolve-method", Lucky::Action
      context = build_context(HTTP::Request.new("POST", "/router-test-resolve-method"))

      Lucky.router.resolve(context).match.should be_nil

      context.request.method = "PUT"

      Lucky.router.resolve(context).match.should_not be_nil
    end

    it "falls back to the path without the format" do
      Lucky.router.add :get, "/router-test-resolve-format", Lucky::Action
      context = build_context(path: "/router-test-resolve-format.json")

      resolution = Lucky.router.resolve(context)

      resolution.match.should_not be_nil
      resolution.url_format.should eq Lucky::Format::Json
      context._url_format.should be_nil
    end
  end

  describe "#list_routes" do
    it "returns list of routes" do
      Lucky.router.add :get, "/users", Lucky::Action
      Lucky.router.add :put, "/clients/:client_id", Lucky::Action

      routes = Lucky.router.list_routes

      routes.should contain({"/users", "get", Lucky::Action})
      routes.should contain({"/clients/:client_id", "put", Lucky::Action})
    end
  end
end
