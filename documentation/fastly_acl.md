# fastly_acl

Creates a Fastly ACL and reconciles ACL entries.

## Actions

* `:create`

## Properties

* `api_key`, `username`, `password` - Fastly authentication.
* `service` - Fastly service name.
* `entries` - Array of IPv4 address strings.
* `purge` - Remove unlisted IPv4 hosts by default. Set false for additive management.
* `max_deletions` - Optional non-negative limit on removals per run. Chef stops before adding or deleting entries if the plan exceeds it.

Chef reads the ACL once and ignores duplicate requested addresses.
[Subnet and negated entries](https://www.fastly.com/documentation/reference/api/acls/acl-entry/) stay outside host management.
An empty list with the default purge behaviour removes all managed hosts.

## Example

```ruby
fastly_acl 'office' do
  service 'example'
  api_key ENV.fetch('FASTLY_API_KEY')
  entries ['192.0.2.10', '192.0.2.11']
  max_deletions 1
end
```
