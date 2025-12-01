# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Pricing", type: :request do
  describe "POST /pricing/instant_quote" do
    it "returns pricing for an address" do
      post "/pricing/instant_quote", params: { address: "456 Pine Avenue, Calgary" }

      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)

      expect(body["address"]).to eq("456 Pine Avenue, Calgary")
      expect(body["services"]).to include("lawn_mowing", "snow_removal")
      expect(body["property_profile"]).to include("estimated_lot_sq_ft")
      expect(body["mock_photo_url"]).to eq("/pricing/mock_property.svg")
    end

    it "validates the presence of address" do
      post "/pricing/instant_quote", params: {}

      expect(response).to have_http_status(:bad_request)
      body = JSON.parse(response.body)
      expect(body["message"]).to include("address")
    end
  end
end
