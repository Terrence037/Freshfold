import 'dart:convert';

import 'package:http/http.dart' as http;

class PsgcItem {
  const PsgcItem({
    required this.code,
    required this.name,
    this.isRegion = false,
  });
  final String code;
  final String name;

  /// True for the National Capital Region, which has no provinces in the PSGC.
  final bool isRegion;
}

/// Address lists from the Philippine Standard Geographic Code API.
/// https://psgc.gitlab.io/api
class PsgcService {
  static const String _base = 'https://psgc.gitlab.io/api';
  static const String ncrCode = '130000000';

  Future<List<PsgcItem>> _get(String path) async {
    final res = await http
        .get(Uri.parse('$_base$path'))
        .timeout(const Duration(seconds: 12));
    if (res.statusCode != 200)
      throw Exception('PSGC request failed (${res.statusCode})');
    final data = jsonDecode(res.body) as List<dynamic>;
    final items = data
        .map(
          (e) => PsgcItem(code: e['code'] as String, name: e['name'] as String),
        )
        .toList();
    items.sort((a, b) => a.name.compareTo(b.name));
    return items;
  }

  Future<List<PsgcItem>> provinces() async {
    final list = await _get('/provinces/');
    final all = [
      const PsgcItem(code: ncrCode, name: 'Metro Manila (NCR)', isRegion: true),
      ...list,
    ];
    all.sort((a, b) => a.name.compareTo(b.name));
    return all;
  }

  Future<List<PsgcItem>> cities(PsgcItem province) => _get(
    province.isRegion
        ? '/regions/${province.code}/cities-municipalities/'
        : '/provinces/${province.code}/cities-municipalities/',
  );

  Future<List<PsgcItem>> barangays(PsgcItem city) =>
      _get('/cities-municipalities/${city.code}/barangays/');
}
