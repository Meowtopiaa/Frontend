import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../core/network/api_exception.dart';
import '../../cat/data/cat_model.dart';
import '../data/identification_service.dart';
import '../data/question_model.dart';

class IdentificationProvider extends ChangeNotifier {
  final IdentificationService _service = IdentificationService();

  List<QuestionModel> _questions = [];
  CatModel? _matchedCat;
  double _confidence = 0.0;
  String _status = '';
  bool _isLoading = false;
  String? _errorMessage;
  String? _errorCode;

  List<QuestionModel> get questions => _questions;
  CatModel? get matchedCat => _matchedCat;
  double get confidence => _confidence;
  String get status => _status;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get errorCode => _errorCode;

  Future<void> fetchQuestions() async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      _questions = await _service.getQuestions();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _setError(e);
      notifyListeners();
    }
  }

  Future<bool> identifyByQr(String qrToken) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      final res = await _service.resolveCatByQr(qrToken);
      _matchedCat = res['matched_cat'] as CatModel?;
      _confidence = (res['confidence'] as num?)?.toDouble() ?? 100.0;
      _status = (res['status'] ?? 'MATCHED').toString();
      _isLoading = false;
      notifyListeners();
      return _matchedCat != null;
    } catch (e) {
      _isLoading = false;
      _setError(e);
      notifyListeners();
      return false;
    }
  }

  Future<bool> identifyByQuestions(Map<String, dynamic> answers) async {
    _isLoading = true;
    _errorMessage = null;
    _errorCode = null;
    notifyListeners();

    try {
      final res = await _service.identifyCat(
        method: 'questionnaire',
        answers: answers,
      );
      _matchedCat = res['matched_cat'] as CatModel?;
      _confidence = (res['confidence'] as num?)?.toDouble() ?? 0.0;
      _status = (res['status'] ?? 'inconclusive').toString();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _setError(e);
      notifyListeners();
      return false;
    }
  }

  void _setError(Object error) {
    ApiException? apiError;
    if (error is ApiException) {
      apiError = error;
    } else if (error is DioException) {
      if (error.error is ApiException) {
        apiError = error.error as ApiException;
      } else if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout) {
        _errorCode = 'NETWORK_ERROR';
        _errorMessage =
            'Tidak dapat terhubung ke server. Pastikan koneksi aktif dan coba lagi.';
        return;
      } else if (error.response?.statusCode == 401) {
        _errorCode = 'UNAUTHENTICATED';
        _errorMessage =
            'Silakan masuk ke akun terlebih dahulu untuk memindai QR kucing.';
        return;
      }
    }

    if (apiError != null) {
      _errorCode = apiError.code;
      if (apiError.statusCode == 401) {
        _errorMessage =
            'Silakan masuk ke akun terlebih dahulu untuk memindai QR kucing.';
        return;
      }
      _errorMessage = switch (apiError.code) {
        'QR_WRONG_TYPE' =>
          'QR ini milik titik pakan (feeding spot), bukan QR kalung kucing.',
        'QR_REVOKED' =>
          'QR kalung kucing ini sudah dicabut atau diganti admin. Gunakan stiker QR terbaru atau kode kalung manual.',
        'QR_INVALID' =>
          'Kode QR atau kode kalung tidak terdaftar. Periksa kembali kode pada kalung kucing.',
        _ => apiError.message,
      };
      return;
    }

    _errorCode = null;
    _errorMessage = error
        .toString()
        .replaceFirst('Bad state: ', '')
        .replaceFirst('Exception: ', '');
  }
}
