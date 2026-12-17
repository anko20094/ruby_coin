# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'after_party:add_miltech_case' do
  let(:task) { 'after_party:add_miltech_case' }
  let(:order) { %w[miltech intelligence dna wardybot leads imagemaker chatgpt rubycoin] }

  context 'when the table holds the seven cases production had' do
    before do
      Cases::Importer.call
      Case.where(slug: 'miltech').delete_all
      Case.ordered.each_with_index do |kase, index|
        kase.update_columns(position: index + 1, mark: format('%02d', index + 1))
      end
    end

    it 'adds the case first and moves the others down, and records itself' do
      run = run_task(task)

      expect(run.stdout).to include('cases imported: miltech, moved down: 7', 'order: 01 miltech, 02 intelligence')
      expect(run.stdout).not_to include('not in the yaml')
      expect(Case.ordered.pluck(:slug)).to eq(order)
      expect(Case.ordered.pluck(:mark)).to eq(%w[01 02 03 04 05 06 07 08])
      expect(AfterParty::TaskRecord.where(version: '20261217150000').count).to eq(1)
    end

    it 'keeps what the admin wrote in a case it moves, and bumps its lock' do
      dna = Case.find_by!(slug: 'dna')
      dna.update_columns(title: { 'en' => 'EDITED IN ADMIN', 'uk' => 'ПРАВЛЕНО' })

      expect { run_task(task) }.to change { dna.reload.lock_version }.by(1)
      expect(dna).to have_attributes(position: 3, mark: '03')
      expect(dna[:title]['en']).to eq('EDITED IN ADMIN')
    end

    it 'leaves a case the admin placed, and names it' do
      Case.find_by!(slug: 'leads').update_columns(position: 2, mark: '02')

      run = run_task(task)

      expect(Case.find_by!(slug: 'leads')).to have_attributes(position: 2, mark: '02')
      expect(run.stdout).to include('placed in the admin, left for a person: leads')
    end

    it 'does not bring back a case deleted in the admin' do
      Case.where(slug: 'chatgpt').delete_all

      run_task(task)

      expect(Case.where(slug: 'chatgpt')).to be_empty
    end
  end

  it 'names a case the admin added that the yaml does not have' do
    Cases::Importer.call
    Case.find_by!(slug: 'dna').update_columns(slug: 'dna-renamed')

    expect(run_task(task).stdout).to include('in the table, not in the yaml: dna-renamed')
  end

  it 'changes nothing in a table that already has the order' do
    Cases::Importer.call

    expect { run_task(task) }.not_to(change { Case.ordered.pluck(:slug, :mark, :updated_at) })
  end
end
