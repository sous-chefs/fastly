# frozen_string_literal: true

module FastlyCookbook
  module Helpers
    def auth_hash
      return { username: new_resource.username, password: new_resource.password } unless new_resource.username.to_s.strip.empty? || new_resource.password.to_s.strip.empty?
      return { api_key: new_resource.api_key } unless new_resource.api_key.to_s.strip.empty?

      raise 'A username and password or api key must be set'
    end

    def fastly_client
      return @fastly_client if @fastly_client

      credentials = auth_hash
      install_fastly_gem
      @fastly_client = ::Fastly.new(credentials)
    end

    def install_fastly_gem
      return if defined?(::Fastly)

      begin
        require 'fastly'
      rescue LoadError
        chef_gem 'fastly' do
          compile_time true
        end
        require 'fastly'
      end
    end

    def service_by_name(name)
      matches = fastly_client.list_services.select { |svc| svc.name == name }
      raise "Multiple Fastly services named #{name}" if matches.size > 1

      matches.first
    end

    def fastly_service
      @fastly_service ||= service_by_name(new_resource.service) || raise("Fastly service #{new_resource.service} does not exist")
    end

    def fastly_service_options
      @fastly_service_options ||= {
        service_id: fastly_service.id,
        version: fastly_service.version.number,
      }
    end

    def named_fastly_object(list_method, options = fastly_service_options)
      fastly_client.public_send(list_method, options).find { |object| object.name == new_resource.name }
    end

    def create_fastly_object(create_method, options)
      created_object = nil
      converge_by("create #{new_resource}") do
        created_object = fastly_client.public_send(create_method, options)
        raise "Fastly #{create_method} returned no object" unless created_object
      end
      created_object
    end

    def update_fastly_property(object, fastly_property, desired_value, resource_property = fastly_property)
      return if object.public_send(fastly_property) == desired_value

      converge_by("update #{new_resource} #{resource_property}") do
        object.public_send("#{fastly_property}=", desired_value)
        object.save!
      end
    end

    def update_fastly_integer_property(object, fastly_property, desired_value, resource_property = fastly_property)
      return if object.public_send(fastly_property).to_i == desired_value

      update_fastly_property(object, fastly_property, desired_value, resource_property)
    end

    def update_fastly_bool_string_property(object, fastly_property, desired_value, resource_property = fastly_property)
      update_fastly_property(object, fastly_property, fastly_bool(desired_value), resource_property)
    end

    def fastly_bool(bool)
      return if bool.nil?

      bool ? '1' : '0'
    end
  end
end
