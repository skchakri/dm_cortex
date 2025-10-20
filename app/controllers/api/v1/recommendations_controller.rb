# frozen_string_literal: true

module Api
  module V1
    class RecommendationsController < BaseController
      # POST /api/v1/recommendations/reorder
      # Predict products the user is likely to reorder
      #
      # Parameters:
      #   - user_id (required): The user to generate recommendations for
      #   - limit (optional): Number of recommendations (default: 10)
      #   - min_confidence (optional): Minimum confidence score (0.0-1.0)
      def reorder
        user_id = params.require(:user_id)
        limit = (params[:limit] || 10).to_i
        min_confidence = params[:min_confidence]&.to_f || 0.3

        user = current_client.users.find(user_id)

        # Use the ReorderPredictor service
        predictor = Recommendations::ReorderPredictor.new(user: user)
        recommendations = predictor.predict(limit: limit, min_confidence: min_confidence)

        render_success(
          {
            recommendations: recommendations,
            user_id: user.id
          },
          meta: {
            count: recommendations.count
          }
        )
      rescue StandardError => e
        Rails.logger.error "Reorder prediction failed: #{e.message}"
        render_error("Reorder prediction failed: #{e.message}")
      end

      # POST /api/v1/recommendations/complementary
      # Find products that complement a given product
      #
      # Parameters:
      #   - product_id (required): The product to find complements for
      #   - limit (optional): Number of recommendations (default: 10)
      def complementary
        product_id = params.require(:product_id)
        limit = (params[:limit] || 10).to_i
        strategies = params[:strategies] || [:embedding, :category, :collaborative]
        strategies = strategies.map(&:to_sym) if strategies.is_a?(Array)

        product = current_client.client_products.find(product_id)

        # Use the ComplementaryProducts service
        recommender = Recommendations::ComplementaryProducts.new(client: current_client)
        recommendations = recommender.recommend(
          product: product,
          limit: limit,
          strategies: strategies
        )

        render_success(
          {
            recommendations: recommendations,
            source_product_id: product.id
          },
          meta: {
            count: recommendations.count
          }
        )
      rescue StandardError => e
        Rails.logger.error "Complementary product search failed: #{e.message}"
        render_error("Complementary product search failed: #{e.message}")
      end

      # POST /api/v1/recommendations/query
      # Natural language query for product recommendations
      #
      # Parameters:
      #   - query (required): Natural language description
      #   - user_id (optional): Personalize for specific user
      #   - limit (optional): Number of recommendations (default: 10)
      def query
        query_text = params.require(:query)
        user_id = params[:user_id]
        limit = (params[:limit] || 10).to_i

        # Use the SemanticSearch service
        search_user = user_id ? current_client.users.find(user_id) : current_user
        search_service = Recommendations::SemanticSearch.new(
          client: current_client,
          user: search_user
        )

        # Use personalized search if user is provided
        recommendations = if search_user
                            search_service.personalized_search(query: query_text, limit: limit)
                          else
                            search_service.search(query: query_text, limit: limit)
                          end

        if recommendations.empty?
          return render_error(
            "No products have embeddings yet. Please generate embeddings first.",
            status: :not_found
          )
        end

        render_success(
          {
            recommendations: recommendations,
            query: query_text,
            personalized: search_user.present?
          },
          meta: {
            count: recommendations.count
          }
        )
      rescue StandardError => e
        Rails.logger.error "Query-based recommendation failed: #{e.message}"
        Rails.logger.error e.backtrace.join("\n")
        render_error("Query-based recommendation failed: #{e.message}")
      end
    end
  end
end
