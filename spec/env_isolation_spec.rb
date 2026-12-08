# frozen_string_literal: true

RSpec.describe ENV, order: :defined do
  it 'can be changed by an example' do
    described_class['DOCSCRIBE_ENV_ISOLATION'] = '1'
    expect(described_class.fetch('DOCSCRIBE_ENV_ISOLATION')).to eq('1')
  end

  it 'is restored before the next example' do
    expect(described_class).not_to have_key('DOCSCRIBE_ENV_ISOLATION')
  end
end
