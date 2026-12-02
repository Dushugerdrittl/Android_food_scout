import 'package:flutter_test/flutter_test.dart';
import 'package:scout_analysis/core/network/network_state.dart';

void main() {
  test('typed constructors set the expected state', () {
    expect(const NetworkResult<int>.initial().state, NetworkState.initial);
    expect(const NetworkResult<int>.loading().isLoading, isTrue);
    expect(const NetworkResult.success(1).hasData, isTrue);
    expect(
      const NetworkResult<int>.notFound(message: 'missing').state,
      NetworkState.notFound,
    );
    expect(
      const NetworkResult<int>.error('boom').state,
      NetworkState.serverError,
    );
  });
}
