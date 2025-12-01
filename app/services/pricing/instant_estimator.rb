# frozen_string_literal: true

require "digest"

module Pricing
  class InstantEstimator
    ServiceQuote = Struct.new(:price, :breakdown, :assumptions, keyword_init: true)

    SERVICES = {
      lawn_mowing: { base: 45, per_thousand_sqft: 12, complexity_weight: 0.35 },
      mulch_installation: { base: 110, per_thousand_sqft: 30, complexity_weight: 0.45 },
      christmas_lights: { base: 175, per_thousand_sqft: 22, complexity_weight: 0.25 },
      leaf_cleanup: { base: 95, per_thousand_sqft: 20, complexity_weight: 0.4 },
      snow_removal: { base: 70, per_thousand_sqft: 16, complexity_weight: 0.3 }
    }.freeze

    def initialize(address)
      @address = address.to_s.strip
      raise ArgumentError, "Address is required" if @address.blank?
    end

    def quote
      {
        address: @address,
        property_profile: property_profile,
        confidence: confidence_score,
        services: service_quotes.transform_values { |quote| quote_to_hash(quote) },
        mock_photo_url: "/pricing/mock_property.svg"
      }
    end

    private

    def property_profile
      @property_profile ||= begin
        digest_bytes = Digest::SHA256.hexdigest(@address.downcase).scan(/../).map { |byte| byte.to_i(16) }
        lot_sq_ft = scale_value(digest_bytes[0], 4_000, 22_000)
        tree_density = scale_value(digest_bytes[1], 0.05, 0.55)
        slope_ratio = scale_value(digest_bytes[2], 0.0, 0.35)
        hardscape_ratio = scale_value(digest_bytes[3], 0.1, 0.6)
        frontage_feet = scale_value(digest_bytes[4], 35, 140)

        {
          estimated_lot_sq_ft: lot_sq_ft.round,
          frontage_feet: frontage_feet.round,
          tree_density: tree_density.round(2),
          slope_ratio: slope_ratio.round(2),
          hardscape_ratio: hardscape_ratio.round(2)
        }
      end
    end

    def service_quotes
      @service_quotes ||= SERVICES.transform_values do |config|
        ServiceQuote.new(**quote_for(config))
      end
    end

    def quote_for(config)
      lot_sq_ft = property_profile[:estimated_lot_sq_ft]
      thousand_sq_ft = lot_sq_ft / 1000.0
      complexity = 1 + complexity_adjustment(config[:complexity_weight])

      base = config[:base]
      area = thousand_sq_ft * config[:per_thousand_sqft]
      price = ((base + area) * complexity).round(2)

      {
        price: price,
        breakdown: {
          base_fee: base.round(2),
          area_component: area.round(2),
          complexity_multiplier: complexity.round(2)
        },
        assumptions: assumptions
      }
    end

    def complexity_adjustment(weight)
      profile = property_profile
      tree_factor = profile[:tree_density] * 0.6
      slope_factor = profile[:slope_ratio] * 1.2
      hardscape_factor = profile[:hardscape_ratio] * 0.9

      ((tree_factor + slope_factor + hardscape_factor) * weight).round(3)
    end

    def assumptions
      [
        "Deterministic estimate generated from the street address fingerprint.",
        "Includes allowances for tree cover, slope and hardscaping complexity.",
        "Pricing assumes easy driveway access for crews and standard equipment."
      ]
    end

    def confidence_score
      profile = property_profile
      base_confidence = 0.78
      adjustment = (1 - [profile[:slope_ratio], profile[:tree_density]].max) * 0.1
      (base_confidence + adjustment).round(2)
    end

    def scale_value(value, min, max)
      range = max - min
      (value / 255.0 * range) + min
    end

    def quote_to_hash(quote)
      {
        price: quote.price,
        breakdown: quote.breakdown,
        assumptions: quote.assumptions
      }
    end
  end
end
