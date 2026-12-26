# frozen_string_literal: true

require 'spec_helper'

describe 'Fastly ACL entries' do
  step_into :fastly_acl
  platform 'ubuntu', '22.04'

  let(:service) { double('service', name: 'example', id: 'id', version: double(number: 1)) }
  let(:first) { double('first', ip: '192.0.2.1', subnet: 32, negated: 0) }
  let(:second) { double('second', ip: '192.0.2.2', subnet: nil, negated: false) }
  let(:entries) { [first, second] }
  let(:acl) { double('acl', name: 'hosts', list_entries: entries, create_entry: true, delete_entry: true) }
  let(:client) { double('client', list_services: [service], list_acls: [acl]) }

  before do
    stub_const('Fastly', Class.new)
    allow(Fastly).to receive(:new).and_return(client)
  end

  context 'managed hosts' do
    recipe do
      fastly_acl 'hosts' do
        api_key 'fixture'
        service 'example'
        entries ['192.0.2.10', '192.0.2.10']
      end
    end

    it 'creates each host once' do
      chef_run
      expect(acl).to have_received(:create_entry).with(ip: '192.0.2.10').once
    end

    it 'uses one snapshot and removes the original objects' do
      chef_run
      expect(acl).to have_received(:list_entries).once
      expect(acl).to have_received(:delete_entry).with(first)
      expect(acl).to have_received(:delete_entry).with(second)
    end

    it 'preserves subnets and exceptions' do
      allow(first).to receive(:subnet).and_return(24)
      allow(second).to receive(:negated).and_return(1)
      chef_run
      expect(acl).not_to have_received(:delete_entry)
    end
  end

  context 'additive policy' do
    recipe do
      fastly_acl 'hosts' do
        api_key 'fixture'
        service 'example'
        entries ['192.0.2.10']
        purge false
      end
    end

    it 'leaves existing hosts untouched' do
      chef_run
      expect(acl).to have_received(:create_entry)
      expect(acl).not_to have_received(:delete_entry)
    end
  end

  context 'removal limit' do
    recipe do
      fastly_acl 'hosts' do
        api_key 'fixture'
        service 'example'
        entries ['192.0.2.10']
        max_deletions 1
      end
    end

    it 'rejects excessive changes before writing' do
      expect { chef_run }.to raise_error(RuntimeError, /max_deletions/)
      expect(acl).not_to have_received(:create_entry)
      expect(acl).not_to have_received(:delete_entry)
    end
  end
end
