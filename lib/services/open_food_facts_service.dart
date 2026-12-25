import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/off_product.dart';

class OpenFoodFactsException implements Exception {
  const OpenFoodFactsException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OpenFoodFactsService {
  OpenFoodFactsService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _userAgent = 'Sopaipillapp/1.0 (flutter-app)';
  static const _timeout = Duration(seconds: 12);

  Future<List<OffProduct>> searchProducts(
    String query, {
    int pageSize = 20,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    // 1. Motor moderno Search-a-licious (más rápido y estable que cgi/search.pl).
    final searchUri = Uri.https(
      'search.openfoodfacts.org',
      '/search',
      {
        'q': trimmed,
        'page_size': '$pageSize',
        'langs': 'es',
      },
    );

    // 2. Respaldo legacy en caso de indisponibilidad temporal.
    final legacyUri = Uri.https(
      'world.openfoodfacts.org',
      '/cgi/search.pl',
      {
        'search_terms': trimmed,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page_size': '$pageSize',
        'lc': 'es',
        'fields':
            'code,product_name,product_name_es,brands,image_small_url,image_front_small_url,nutriments,serving_size,serving_quantity,nutriscore_grade',
      },
    );

    OpenFoodFactsException? lastError;
    for (final attempt in [
      (uri: searchUri, listKey: 'hits'),
      (uri: legacyUri, listKey: 'products'),
    ]) {
      try {
        return await _fetchAndParse(attempt.uri, attempt.listKey);
      } on OpenFoodFactsException catch (e) {
        lastError = e;
        if (e.message.startsWith('Sin conexión')) {
          rethrow;
        }
      }
    }

    throw lastError ??
        const OpenFoodFactsException(
          'Open Food Facts no está disponible en este momento. Intenta más tarde.',
        );
  }

  Future<List<OffProduct>> _fetchAndParse(Uri uri, String listKey) async {
    final http.Response response;
    try {
      response = await _client
          .get(uri, headers: const {'User-Agent': _userAgent})
          .timeout(_timeout);
    } on TimeoutException {
      throw const OpenFoodFactsException(
        'La búsqueda tardó demasiado. Intenta nuevamente.',
      );
    } on SocketException {
      throw const OpenFoodFactsException(
        'Sin conexión a internet. Puedes seguir usando tus recientes offline.',
      );
    } catch (_) {
      throw const OpenFoodFactsException(
        'No se pudo conectar con Open Food Facts.',
      );
    }

    if (response.statusCode == 503 || response.statusCode == 429) {
      throw OpenFoodFactsException(
        'El servidor de Open Food Facts está saturado (${response.statusCode}). Reintenta en unos segundos.',
      );
    }

    if (response.statusCode != 200) {
      throw OpenFoodFactsException(
        'Open Food Facts respondió con error (${response.statusCode}).',
      );
    }

    try {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final rawProducts = decoded[listKey] ??
          decoded['hits'] ??
          decoded['products'];
      if (rawProducts is! List) return const [];

      final parsed = <OffProduct>[];
      for (final item in rawProducts) {
        if (item is Map) {
          final product =
              OffProduct.fromApiJson(Map<String, dynamic>.from(item));
          if (product != null) parsed.add(product);
        }
      }
      return parsed;
    } catch (_) {
      throw const OpenFoodFactsException(
        'No se pudieron leer los resultados de Open Food Facts.',
      );
    }
  }
}
