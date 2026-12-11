# frozen_string_literal: true

class DispatchInterNodeTransferService
  Result = Struct.new(:success?, :inter_node_request, :error, keyword_init: true)

  def initialize(inter_node_request:, source_node_codes: nil)
    @inter_node_request = inter_node_request
    @source_node_codes = Array(source_node_codes).reject { |c| c.to_s.strip.empty? }
  end

  def call
    return Result.new(success?: false, error: "Inter-node request not found") unless @inter_node_request

    codes = @source_node_codes.any? ? @source_node_codes : Array(@inter_node_request.source_node_codes)
    return Result.new(success?: false, error: "Must include at least one peered source node") if codes.empty?

    @inter_node_request.update!(source_node_codes: codes)
    @inter_node_request.dispatch_transfer! if @inter_node_request.may_dispatch_transfer?
    Result.new(success?: true, inter_node_request: @inter_node_request)
  rescue StandardError => e
    Result.new(success?: false, error: e.message)
  end
end
