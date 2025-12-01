# frozen_string_literal: true

class PricingController < ApplicationController
  skip_before_action :validate_session

  def instant_quote
    estimator = Pricing::InstantEstimator.new(address_param)
    render(json: estimator.quote)
  rescue ActionController::ParameterMissing, ArgumentError => error
    render(json: { message: error.message }, status: :bad_request)
  end

  private

  def address_param
    params.require(:address)
  end
end
