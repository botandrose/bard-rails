# frozen_string_literal: true

require "open3"
require "rbconfig"
require "tmpdir"

RSpec.describe "Bard::RailsGem::Railtie in the test environment" do
  # A fresh process per app, since frameworks loaded here can't be unloaded for the next example.
  def boot(framework, report = "")
    script = <<~RUBY
      require "bundler/setup"
      require "rails"
      require #{framework.dump}
      require "bard/rails/railtie"

      class App < Rails::Application
        config.eager_load = false
        config.logger = Logger.new(nil)
      end
      App.initialize!
      #{report}
    RUBY
    Dir.mktmpdir do |dir|
      Open3.capture2e({ "RAILS_ENV" => "test" }, RbConfig.ruby, "-e", script, chdir: dir)
    end
  end

  it "boots an app that leaves out Active Storage" do
    output, status = boot("action_controller/railtie")
    expect(status).to be_success, output
  end

  it "gives each test process its own Active Storage disk root" do
    output, status = boot("active_storage/engine", 'puts Process.pid, ActiveStorage::Service::DiskService.new(root: "storage").root')
    expect(status).to be_success, output
    pid, root = output.lines(chomp: true).last(2)
    expect(root).to eq("storage/pid-#{pid}")
  end
end
