require "../spec_helper"

include ContextHelper

describe Lucky::RemoteIpHandler do
  describe "getting the remote_address" do
    it "returns nil when no remote IP is found" do
      context = build_context(path: "/path")

      run_remote_ip_handler(context)
      context.request.remote_address.should be_nil
      context.request.remote_ip.should eq ""
    end

    it "returns the X_FORWARDED_FOR address" do
      headers = HTTP::Headers.new
      headers["X_FORWARDED_FOR"] = "127.0.0.1,1.2.3.4"
      request = HTTP::Request.new("GET", "/remote-ip", body: "", headers: headers)
      context = build_context(request)

      run_remote_ip_handler(context)
      context.request.remote_address.should be_a(Socket::IPAddress)
      context.request.remote_address.should eq Socket::IPAddress.new("1.2.3.4", 0)
      context.request.remote_ip.should eq("1.2.3.4")
    end

    {
      {"127.0.0.1, 1.2.3.4", "1.2.3.4"},
      {"127.0.0.1, \t1.2.3.4\t ", "1.2.3.4"},
      {"127.0.0.1, ::1", "::1"},
    }.each do |forwarded_for, expected_ip|
      it "returns the last forwarded IP with whitespace in #{forwarded_for.inspect}" do
        headers = HTTP::Headers{"X-Forwarded-For" => forwarded_for}
        request = HTTP::Request.new("GET", "/remote-ip", body: "", headers: headers)
        request.remote_address = Socket::IPAddress.new("127.0.0.1", 5000)
        context = build_context(request)

        run_remote_ip_handler(context)

        context.request.remote_address.should eq Socket::IPAddress.new(expected_ip, 0)
        context.request.remote_ip.should eq(expected_ip)
      end
    end

    it "returns request.remote_address if the last forwarded IP contains only whitespace" do
      headers = HTTP::Headers{"X-Forwarded-For" => "1.2.3.4, \t "}
      request = HTTP::Request.new("GET", "/remote-ip", body: "", headers: headers)
      request.remote_address = Socket::IPAddress.new("127.0.0.1", 5000)
      context = build_context(request)

      run_remote_ip_handler(context)

      context.request.remote_address.should eq Socket::IPAddress.new("127.0.0.1", 5000)
      context.request.remote_ip.should eq("127.0.0.1")
    end

    it "returns request.remote_address if X_FORWARDED_FOR is not valid" do
      headers = HTTP::Headers.new
      headers["X_FORWARDED_FOR"] = "not-a-socket"
      request = HTTP::Request.new("GET", "/remote-ip", body: "", headers: headers)
      request.remote_address = Socket::IPAddress.new("255.255.255.255", 0)
      context = build_context(request)

      run_remote_ip_handler(context)
      context.request.remote_address.should be_a(Socket::IPAddress)
      context.request.remote_address.should eq Socket::IPAddress.new("255.255.255.255", 0)
      context.request.remote_ip.should eq("255.255.255.255")
    end

    it "returns nil if the X_FORWARDED_FOR is an empty string, and no default remote_address is found" do
      headers = HTTP::Headers.new
      headers["X_FORWARDED_FOR"] = ""
      request = HTTP::Request.new("GET", "/remote-ip", body: "", headers: headers)
      context = build_context(request)

      run_remote_ip_handler(context)
      context.request.remote_address.should be_nil
      context.request.remote_ip.should eq ""
    end

    it "returns the original remote_address" do
      request = HTTP::Request.new("GET", "/remote-ip", body: "", headers: HTTP::Headers.new)
      request.remote_address = Socket::IPAddress.new("255.255.255.255", 0)
      context = build_context(request)

      run_remote_ip_handler(context)
      context.request.remote_address.should be_a(Socket::IPAddress)
      context.request.remote_address.should eq Socket::IPAddress.new("255.255.255.255", 0)
      context.request.remote_ip.should eq("255.255.255.255")
    end
  end
end

private def run_remote_ip_handler(context)
  handler = Lucky::RemoteIpHandler.new
  handler.next = ->(_ctx : HTTP::Server::Context) { }
  handler.call(context)
end
