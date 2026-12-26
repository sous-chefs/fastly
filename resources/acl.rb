# frozen_string_literal: true

provides :fastly_acl
unified_mode true

use '_partial/authentication'
use '_partial/service'

property :entries, Array,
         required: true,
         callbacks: {
           'entries must be an array of valid ip addresses as strings' => lambda { |entries|
             entries.all? { |entry| entry.is_a?(String) && entry.match?(/\A(?:(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\.){3}(?:25[0-5]|2[0-4][0-9]|[01]?[0-9][0-9]?)\z/) }
           },
         }

property :purge, [true, false], default: true
property :max_deletions, Integer, callbacks: { 'must be non-negative' => ->(value) { value >= 0 } }

action :create do
  acl_options = fastly_service_options.merge(name: new_resource.name)
  acl = named_fastly_object(:list_acls, acl_options) || create_fastly_object(:create_acl, acl_options)
  next unless acl

  hosts = acl.list_entries.select do |entry|
    entry.ip.to_s.match?(/\A[0-9.]+\z/) && [nil, 32, '32'].include?(entry.subnet) &&
      [nil, false, 0, '0'].include?(entry.negated)
  end
  desired = new_resource.entries.uniq
  removals = new_resource.purge ? hosts.reject { |entry| desired.include?(entry.ip) } : []
  if new_resource.max_deletions && removals.size > new_resource.max_deletions
    raise "Removing #{removals.size} Fastly ACL hosts exceeds max_deletions (#{new_resource.max_deletions})"
  end

  (desired - hosts.map(&:ip)).each do |entry_ip|
    converge_by("create #{new_resource} entry #{entry_ip}") do
      acl.create_entry(ip: entry_ip)
    end
  end

  removals.each do |entry|
    converge_by("delete #{new_resource} entry #{entry.ip}") do
      acl.delete_entry(entry)
    end
  end
end

action_class do
  include FastlyCookbook::Helpers
end
