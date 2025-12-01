# frozen_string_literal: true

require "rails_helper"

RSpec.describe Pricing::InstantEstimator do
  describe "quote" do
    it "returns deterministic quotes for a given address" do
      estimator = described_class.new("123 Main Street, Edmonton")

      first_quote = estimator.quote
      second_quote = described_class.new("123 Main Street, Edmonton").quote

      expect(first_quote).to eq(second_quote)
      expect(first_quote[:services].keys).to include(:lawn_mowing, :snow_removal)
      expect(first_quote[:property_profile][:estimated_lot_sq_ft]).to be_between(4_000, 22_000)
    end

    it "raises when address is missing" do
      expect { described_class.new(nil) }.to raise_error(ArgumentError)
      expect { described_class.new("   ") }.to raise_error(ArgumentError)
    end
  end
end
