import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:michi_wiki/core/constants/api_constants.dart';
import 'package:michi_wiki/core/constants/env_keys.dart';
import 'package:michi_wiki/core/exceptions/app_exceptions.dart';
import 'package:michi_wiki/core/models/breed.dart';
import 'package:michi_wiki/core/network/api_headers.dart';
import 'package:michi_wiki/core/network/error_mapper.dart';
import 'package:michi_wiki/features/breeds/data/breeds_page.dart';

/// The three reads of TheCatAPI; every failure leaves as an [AppException].
///
/// The pagination headers are parsed here and nowhere else, so no screen and no
/// notifier knows `limit`, `page` or that the search sends no `pagination-*`.
class BreedsApi {
  BreedsApi(this._client, {required String apiKey}) : _apiKey = apiKey.trim() {
    if (_apiKey.isEmpty) throw const EnvConfigException();
  }

  final http.Client _client;
  final String _apiKey;

  /// `GET /v1/breeds?limit=&page=`: one page of the catalog.
  Future<BreedsPage> getPage({required int page, required int limit}) => _paged(
    path: ApiConstants.breedsPath,
    queryParameters: {'limit': '$limit', 'page': '$page'},
    page: page,
    limit: limit,
  );

  /// `GET /v1/breeds/search?q=&limit=&page=`.
  ///
  /// Never without a `q`: the endpoint then answers ten arbitrary breeds.
  Future<BreedsPage> search({
    required String query,
    required int page,
    required int limit,
  }) => _paged(
    path: '${ApiConstants.breedsPath}/search',
    queryParameters: {'q': query, 'limit': '$limit', 'page': '$page'},
    page: page,
    limit: limit,
  );

  /// `GET /v1/breeds/{id}`: the body is a **single object**, not an array. An
  /// unknown id is `404 Breed not found` and leaves as `ServerException(404)`
  /// like any other rejected status.
  Future<Breed> fetchById(String id) async {
    try {
      final response = await _send(_breedUri(id));
      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) {
        throw const ParseException('Expected a JSON object');
      }
      return Breed.fromJson(body);
    } on Object catch (error) {
      throw mapTransportError(error);
    }
  }

  /// Built from path segments, so an id carrying `/` or `?` is one encoded
  /// segment and cannot rewrite the path or the query of the request.
  Uri _breedUri(String id) {
    final base = Uri.parse(ApiConstants.catApiBaseUrl);
    return base.replace(
      pathSegments: [
        ...base.pathSegments.where((segment) => segment.isNotEmpty),
        ...ApiConstants.breedsPath.split('/').where((s) => s.isNotEmpty),
        id,
      ],
    );
  }

  Future<BreedsPage> _paged({
    required String path,
    required Map<String, String> queryParameters,
    required int page,
    required int limit,
  }) async {
    try {
      final response = await _send(
        Uri.parse(
          '${ApiConstants.catApiBaseUrl}$path',
        ).replace(queryParameters: queryParameters),
      );
      return _pageFrom(response, page: page, limit: limit);
    } on Object catch (error) {
      throw mapTransportError(error);
    }
  }

  Future<http.Response> _send(Uri uri) async {
    final response = await _client
        .get(uri, headers: apiHeaders(_apiKey))
        .timeout(ApiConstants.receiveTimeout);
    if (response.statusCode >= 400) throw mapStatus(response.statusCode);
    return response;
  }

  /// The only place that names the pagination headers. An absent header degrades
  /// instead of throwing: `page` and `limit` fall back to what was requested, and
  /// `totalCount` stays `null` because the client cannot invent a count the server
  /// did not send.
  BreedsPage _pageFrom(
    http.Response response, {
    required int page,
    required int limit,
  }) {
    final body = jsonDecode(response.body);
    if (body is! List<dynamic>) {
      throw const ParseException('Expected a JSON array');
    }
    return BreedsPage(
      items: [
        for (final item in body)
          if (item is Map<String, dynamic>)
            Breed.fromJson(item)
          else
            throw const ParseException('Unexpected breed element'),
      ],
      page: _headerInt(response, 'pagination-page') ?? page,
      limit: _headerInt(response, 'pagination-limit') ?? limit,
      totalCount: _headerInt(response, 'pagination-count'),
    );
  }

  int? _headerInt(http.Response response, String name) =>
      int.tryParse(response.headers[name] ?? '');
}
