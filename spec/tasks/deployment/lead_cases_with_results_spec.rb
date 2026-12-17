# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'after_party:lead_cases_with_results' do
  let(:task) { 'after_party:lead_cases_with_results' }
  let(:changes) do
    YAML.load_file(Rails.root.join('lib', 'tasks', 'deployment', '20261217160000_lead_cases_with_results.yml'))
  end

  def typed(column, value) = Case.new(column => value)[column]

  # The yaml as the importer stores it, column by column.
  def source
    importer = Cases::Importer.new
    YAML.load_file(Cases::Importer::SOURCE)['cases'].each_with_index.to_h do |entry, index|
      [entry['slug'], importer.__send__(:attributes_for, entry, index).transform_keys(&:to_s)]
    end
  end

  # The table as production holds it: every changed column still at its imported value.
  before do
    Cases::Importer.call(force: false)
    changes.each do |slug, columns|
      Case.find_by!(slug: slug).update_columns(columns.to_h do |column, change|
        [column, typed(column, change['from'])]
      end)
    end
  end

  it 'agrees with cases.yml: every target is what the yaml now says' do
    changes.each do |slug, columns|
      columns.each do |column, change|
        expect(typed(column, change['to'])).to eq(typed(column, source.dig(slug, column))), "#{slug}.#{column}"
      end
    end
  end

  it 'brings every changed column to the yaml, and records itself' do
    run = run_task(task)

    expect(run.stdout).to include('cases now leading with a result:')
    changes.each do |slug, columns|
      kase = Case.find_by!(slug: slug)
      columns.each_key do |column|
        expect(kase[column]).to eq(typed(column, source.dig(slug, column))), "#{slug}.#{column}"
      end
    end
    expect(AfterParty::TaskRecord.where(version: '20261217160000').count).to eq(1)
  end

  it 'leaves a column the admin has edited, names it, and finds nothing on a second pass' do
    # The admin rewrote the headline tile's English label.
    slug, column = changes.first.then { |s, columns| [s, columns.keys.first] }
    edited = typed(column, changes.dig(slug, column, 'to')).deep_dup
    edited.first['label']['en'] = 'Owner text.'
    Case.find_by!(slug: slug).update_columns(column => edited)

    run = run_task(task)

    expect(Case.find_by!(slug: slug)[column]).to eq(edited)
    expect(run.stdout).to include("left for a person: #{slug}.#{column}")

    AfterParty::TaskRecord.delete_all
    expect(run_task(task).stdout).to include('cases now leading with a result: none')
  end
end
