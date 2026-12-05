import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/constants/env_keys.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/network/api_headers.dart';
import 'package:michi_wiki/core/network/error_mapper.dart';

/// Fetches breeds from TheCatAPI. Every failure leaves as an [AppException].
class BreedsApi {
  BreedsApi(this._client, {required String apiKey}) : _apiKey = apiKey.trim() {
    if (_apiKey.isEmpty) throw const EnvConfigException();
  }

  final http.Client _client;
  final String _apiKey;

  Future<List<Breed>> fetchBreeds() async {
    try {
      final response = await _client
          .get(
            Uri.parse(
              '${ApiConstants.catApiBaseUrl}${ApiConstants.breedsPath}',
            ),
            headers: apiHeaders(_apiKey),
          )
          .timeout(ApiConstants.receiveTimeout);
      if (response.statusCode >= 400) throw mapStatus(response.statusCode);
      final body = jsonDecode(response.body);
      if (body is! List<dynamic>) {
        throw const ParseException('Expected a JSON array');
      }
      return [
        for (final item in body)
          if (item is Map<String, dynamic>)
            Breed.fromJson(item)
          else
            throw const ParseException('Unexpected breed element'),
      ];
    } on Object catch (error) {
      throw mapTransportError(error);
    }
  }
}
