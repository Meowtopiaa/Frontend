import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../cat_social/data/demo_social_repository.dart';
import '../data/cat_model.dart';
import '../data/cat_service.dart';

class CatProvider extends ChangeNotifier {
  final CatService _catService = CatService();

  List<CatModel> _cats = [];
  CatModel? _selectedCat;
  bool _isLoading = false;
  String? _errorMessage;

  List<CatModel> get cats => _cats;
  CatModel? get selectedCat => _selectedCat;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchCats() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (AppConstants.demoMode) {
        final demo = DemoSocialRepository.initialCatalogCats(DateTime.now());
        _cats = demo
            .map(
              (c) => CatModel(
                id: c.id,
                name: c.name,
                qrCodeToken: c.uniqueCode,
                gender: c.gender,
                breed: c.furPattern,
                primaryColor: c.furColor,
                pattern: c.furPattern,
                sterilizationStatus: c.isSterilized == true,
                healthStatus: c.healthStatus,
                adoptionStatus: c.adoptionStatus,
                lastSeenLocationName: c.zoneName,
              ),
            )
            .toList();
      } else {
        _cats = await _catService.getCats();
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> fetchCatDetail(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      if (AppConstants.demoMode) {
        final demo = DemoSocialRepository.initialCatalogCats(DateTime.now());
        final matched = demo.firstWhere(
          (c) => c.id == id || c.uniqueCode == id,
          orElse: () => demo.first,
        );
        _selectedCat = CatModel(
          id: matched.id,
          name: matched.name,
          qrCodeToken: matched.uniqueCode,
          gender: matched.gender,
          breed: matched.furPattern,
          primaryColor: matched.furColor,
          pattern: matched.furPattern,
          sterilizationStatus: matched.isSterilized == true,
          healthStatus: matched.healthStatus,
          adoptionStatus: matched.adoptionStatus,
          description: matched.aiOverview?.summaryText,
          lastSeenLocationName: matched.zoneName,
        );
      } else {
        _selectedCat = await _catService.getCatDetail(id);
      }
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = e.toString();
      notifyListeners();
    }
  }
}
