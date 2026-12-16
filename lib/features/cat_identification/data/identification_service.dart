import 'package:dio/dio.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/scanner/qr_parser.dart';
import '../../cat/data/cat_model.dart';
import '../../cat_social/data/demo_social_repository.dart';
import 'question_model.dart';

class IdentificationService {
  final ApiClient _client = ApiClient();

  Future<List<QuestionModel>> getQuestions() async {
    final response = await _client.get('/identification/questions');
    final list = response.data['data'] as List;
    return list.map((e) => QuestionModel.fromJson(e)).toList();
  }

  /// Resolves a cat QR (`MTP1.C.<token>`, legacy `MEOW-CAT-*`) or manual collar
  /// code (`unique_code`) using the PRD v1.1 center-scanner endpoint
  /// `GET /scan/resolve?code=` followed by `GET /cats/{id}`.
  Future<Map<String, dynamic>> resolveCatByQr(String rawCode) async {
    final trimmed = rawCode.trim();
    final parsed = parseQr(trimmed);

    if (parsed.kind == QrKind.spot ||
        trimmed.toUpperCase().startsWith('SPOT-') ||
        trimmed.toUpperCase().startsWith('SPOT:')) {
      throw ApiException(
        code: 'QR_WRONG_TYPE',
        message:
            'QR ini milik titik pakan (feeding spot), bukan QR kalung kucing.',
      );
    }

    if (AppConstants.demoMode) {
      final demoCats = DemoSocialRepository.initialCatalogCats(DateTime.now());
      final upper = trimmed.toUpperCase();
      final valueUpper = parsed.value.toUpperCase();
      final matched = demoCats.where((c) {
        final code = c.uniqueCode.toUpperCase();
        final id = c.id.toUpperCase();
        return code == upper ||
            code == valueUpper ||
            id == upper ||
            id == valueUpper ||
            'MTP1.C.$code' == upper ||
            'MEOW-CAT-$code' == upper;
      }).firstOrNull;

      if (matched == null &&
          parsed.kind != QrKind.cat &&
          !upper.startsWith('MEOW-CAT-')) {
        throw ApiException(
          code: 'QR_INVALID',
          message:
              'Kode QR atau kode kalung kucing tidak ditemukan di database.',
        );
      }

      final cat = matched ?? demoCats.first;
      return {
        'confidence': 100.0,
        'status': 'MATCHED',
        'matched_cat': CatModel(
          id: cat.id,
          name: cat.name,
          uniqueCode: cat.uniqueCode,
          qrCodeToken: trimmed,
          gender: cat.gender,
          breed: cat.furPattern,
          primaryColor: cat.furColor,
          pattern: cat.furPattern,
          sterilizationStatus: cat.isSterilized == true,
          healthStatus: cat.healthStatus,
          adoptionStatus: cat.adoptionStatus,
          description: cat.aiOverview?.summaryText,
          lastSeenLocationName: cat.zoneName,
        ),
      };
    }

    // 1. Primary path (PRD §137 & §450): GET /scan/resolve?code=
    try {
      final resolveResp = await _client.get(
        '/scan/resolve',
        queryParameters: {'code': trimmed},
      );
      final data = resolveResp.data is Map && resolveResp.data['data'] is Map
          ? Map<String, dynamic>.from(resolveResp.data['data'] as Map)
          : const <String, dynamic>{};
      final type = (data['type'] ?? '').toString().toLowerCase();
      final id = (data['id'] ?? '').toString();

      if (type == 'spot') {
        throw ApiException(
          code: 'QR_WRONG_TYPE',
          message:
              'QR ini milik titik pakan (feeding spot), bukan QR kalung kucing.',
        );
      }

      if (type == 'cat' && id.isNotEmpty) {
        CatModel cat;
        try {
          final detailResp = await _client.get('/cats/$id');
          final detailData =
              detailResp.data is Map && detailResp.data['data'] is Map
              ? Map<String, dynamic>.from(detailResp.data['data'] as Map)
              : data;
          cat = CatModel.fromJson(detailData);
        } catch (_) {
          final embedded = data['cat'] is Map
              ? Map<String, dynamic>.from(data['cat'] as Map)
              : data;
          cat = CatModel.fromJson(embedded);
        }
        return {
          'confidence': 100.0,
          'status': 'MATCHED',
          'matched_cat': cat,
        };
      }
    } on DioException catch (e) {
      final statusCode = _statusCode(e);
      // Auth, revoked, wrong type, or connection errors should fail fast.
      if (statusCode == 401 ||
          statusCode == 403 ||
          e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout) {
        rethrow;
      }
      final apiErr = e.error is ApiException ? e.error as ApiException : null;
      if (apiErr?.code == 'QR_REVOKED' || apiErr?.code == 'QR_WRONG_TYPE') {
        rethrow;
      }
      // Fall through to manual code lookup if 404/unrecognized.
    }

    // 2. Fallback for manual unique_code (PRD §462): GET /cats/by-code/{code}
    try {
      final code = Uri.encodeComponent(parsed.value);
      final byCodeResp = await _client.get('/cats/by-code/$code');
      if (byCodeResp.data is Map && byCodeResp.data['data'] is Map) {
        final cat = CatModel.fromJson(
          Map<String, dynamic>.from(byCodeResp.data['data'] as Map),
        );
        return {
          'confidence': 100.0,
          'status': 'MATCHED',
          'matched_cat': cat,
        };
      }
    } on DioException catch (e) {
      if (_statusCode(e) == 401 || _statusCode(e) == 403) rethrow;
    }

    // 3. Final legacy fallback: POST /identification/identify
    return identifyCat(method: 'qr', qrToken: trimmed);
  }

  Future<Map<String, dynamic>> identifyCat({
    required String method,
    String? qrToken,
    String? photo,
    Map<String, dynamic>? answers,
  }) async {
    final response = await _client.post(
      '/identification/identify',
      data: {
        'method': method,
        'qr_token': qrToken,
        'photo': photo,
        'answers': answers,
      },
    );
    final data = response.data['data'];
    return {
      'confidence': (data['confidence'] as num?)?.toDouble() ?? 0.0,
      'status': data['status'] ?? 'inconclusive',
      'matched_cat': data['matched_cat'] != null
          ? CatModel.fromJson(
              Map<String, dynamic>.from(data['matched_cat'] as Map),
            )
          : null,
    };
  }

  int? _statusCode(DioException e) {
    if (e.error is ApiException) {
      return (e.error as ApiException).statusCode;
    }
    return e.response?.statusCode;
  }
}
