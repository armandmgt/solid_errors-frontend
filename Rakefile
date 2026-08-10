# frozen_string_literal: true

# Provides build/install/release. rubygems/release-gem runs `rake release`, which
# is what publishes from a tagged CI run rather than from anyone's laptop.
require "bundler/gem_tasks"
require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.libs << "lib"
  t.test_files = FileList["test/**/*_test.rb"]
end

task default: :test
