import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show FilteringTextInputFormatter, rootBundle;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl_phone_field/countries.dart';
import 'package:file_picker/file_picker.dart' as fp_pkg;
import 'package:image_picker/image_picker.dart' as img_picker;
import 'package:cross_file/cross_file.dart';
import 'package:flutter/services.dart';
import '../../l10n/app_localizations.dart';
import 'custom_dropdown_search.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'custom_phone_field.dart';
import 'custom_dialog.dart';
import 'camera_capture_dialog.dart';
import '../../utils/api_config.dart';
import '../../utils/download_helper.dart';
import '../../utils/postal_code_validator.dart';
import '../../utils/education_options.dart';
import '../../services/session_manager.dart';
import '../../services/geo_data_service.dart';

class AddFamilyMemberForm extends StatefulWidget {
  final dynamic parentId;
  final Map<String, dynamic> parentData;
  final int submitterRole;
  final String? preSelectedRelationship;
  final bool isEmbeddedSpouse;

  const AddFamilyMemberForm({
    super.key, 
    required this.parentId, 
    required this.parentData, 
    required this.submitterRole,
    this.preSelectedRelationship,
    this.isEmbeddedSpouse = false,
  });

  @override
  AddFamilyMemberFormState createState() => AddFamilyMemberFormState();
}

class AddFamilyMemberFormState extends State<AddFamilyMemberForm> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  
  // Design Colors
  static const Color primaryBrown = const Color(0xFF2D1B18);
  static const Color mediumBrown = const Color(0xFF3E2723);
  static const Color accentGold = const Color(0xFFC5A028);
  static const Color glassWhite = Color(0xA6FFFFFF);
  static const Color borderColor = const Color(0xFFE0E0E0);

  // Controllers
  final ScrollController _scrollController = ScrollController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _dobController = TextEditingController();
  final _valuvuController = TextEditingController();
  final _thottamController = TextEditingController();
  final _educationController = TextEditingController();
  final _professionController = TextEditingController();
  
  // Address Controllers
  final _streetController = TextEditingController();
  final _doorNoController = TextEditingController();
  final _pinCodeController = TextEditingController();
  
  final _currStreetController = TextEditingController();
  final _currDoorNoController = TextEditingController();
  final _currPinCodeController = TextEditingController();
  final _currCityController = TextEditingController();
  final _currZipController = TextEditingController();
  final _currStateController = TextEditingController();
  final _currFullAddressController = TextEditingController();

  // Husband Details for Married Daughter
  final _otherRelationshipController = TextEditingController();
  final _husbandNameController = TextEditingController();
  final _husbandDobController = TextEditingController();
  final _husbandMobileController = TextEditingController();

  // State Variables
  String? _selectedRelationship;
  String? _selectedGender;
  String? _selectedBloodGroup;
  String? _selectedMarried;
  String? _selectedEducation;
  String? _selectedProfession;
  String? _selectedDistrict;
  String? _selectedTaluk;
  String? _selectedPanchayat;
  String? _selectedVillage;
  String? _selectedCurrentAddressType;
  String? _selectedCurrState;
  String? _selectedCurrDistrict;
  String? _selectedCurrTaluk;
  String? _selectedCurrPanchayat;
  String? _selectedCurrVillage;
  String? _selectedCountry;
  String? _selectedCurrCity;
  final _manualCountryController = TextEditingController();
  final _manualCurrStateController = TextEditingController();
  final _manualCurrCityController = TextEditingController();
  final _manualDistrictController = TextEditingController();
  final _manualTalukController = TextEditingController();
  final _manualPanchayatController = TextEditingController();
  final _manualVillageController = TextEditingController();
  final _manualCurrDistrictController = TextEditingController();
  final _manualCurrTalukController = TextEditingController();
  final _manualCurrPanchayatController = TextEditingController();
  final _manualCurrVillageController = TextEditingController();

  List<String> _withOthers(List<String> items) => [...items.where((e) => e != 'Others'), 'Others'];
  String? _selectedHusbandKulam;
  final _customHusbandKulamController = TextEditingController();
  String? _selectedKulam;
  final _customKulamController = TextEditingController();

  bool get _isKulamSelectable {
    final r = _selectedRelationship?.trim().toLowerCase();
    return r == 'wife' ||
           r == 'son-in-law' ||
           r == 'son in law' ||
           r == 'daughter-in-law' ||
           r == 'daughter in law';
  }

  final List<String> _kulams = ['Poondurai Kaadai', 'Aanthuvan Kulam', 'Azhagu Kulam', 'Aathe Kulam', 'Aanthai Kulam', 'Aadar Kulam', 'Aavan Kulam', 'Eenjan Kulam', 'Ozukkar Kulam', 'Oothaalar Kulam', 'Kannakkan Kulam', 'Kannan Kulam', 'Kannaanthai Kulam', 'Kaadai Kulam', 'Kaari Kulam', 'Keeran Kulam', 'Kuzhlaayan Kulam', 'Koorai Kulam', 'Koovendhar Kulam', 'Saathanthai Kulam', 'Sellan Kulam', 'Semban Kulam', 'Sembuthan Kulam', 'Senkannan Kulam', 'Senkannier Kulam', 'Sevvaayar Kulam', 'Cheran Kulam', 'Chedan Kulam', 'Dananjayan Kulam', 'Thazhinji Kulam', 'Thooran Kulam', 'Devendran Kulam', 'Thoodar Kulam', 'Neerunniyar Kulam', 'Pavazhalar Kulam', 'Panayan Kulam', 'Pathuman Kulam', 'Payiran Kulam', 'Panagkaadar Kulam', 'Pathariar Kulam', 'Pandiyan Kulam', 'Pillar Kulam', 'Poosan Kulam', 'Poochanthai Kulam', 'Periyan Kulam', 'Perunkudiyaan Kulam', 'Porulaanthai Kulam', 'Ponnar Kulam', 'Maniyan Kulam', 'Mayilar Kulam', 'Maadar Kulam', 'Mutthan Kulam', 'Muzhukathan Kulam', 'Medhi Kulam', 'Vannakkan Kulam', 'Villiyar Kulam', 'Vilayan Kulam', 'Vizhiyar Kulam', 'Venduvan Kulam', 'Vennag Kulam', 'Vellampar Kulam', 'Others'];

  bool _whatsappSameAsPhone = false;
  String _phoneCountryCode = 'IN';
  String _whatsappCountryCode = 'IN';
  bool _showMandatoryErrors = false;
  bool _isAgreed = false;
  bool _phoneExists = false;
  final _phoneFieldKey = GlobalKey<FormFieldState>();
  bool _emailExists = false;
  final _emailFieldKey = GlobalKey<FormFieldState<String>>();

  // Address Data
  List<String> _districts = [];
  List<String> _taluks = [];
  List<String> _panchayats = [];
  List<String> _villages = [];
  
  List<String> _currDistricts = [];
  List<String> _currTaluks = [];
  List<String> _currPanchayats = [];
  List<String> _currVillages = [];
  
  List<String> _countryNames = [];
  List<String> _stateNames = [];
  List<String> _cityNames = [];

  final GeoDataService _geoService = GeoDataService();

  // Options
  final List<String> _relationships = ['Grand Father','Grand Mother','Father','Mother','Husband','Wife','Son','Daughter','Son-in-law','Daughter-in-law','Brother','Sister','Other'];
  final List<String> _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];
  final List<String> _educations = kEducationOptions;
  final List<String> _professions = kProfessionOptions;

  String? _getProfessionForEducation(String? edu) {
    if (edu == null) return null;
    final e = edu.trim();
    if (kMedicalEducations.contains(e)) return 'Doctor';
    if (kLawEducations.contains(e)) return 'Lawyer';
    if (kTeachingEducations.contains(e)) return 'Teacher / Lecturer';
    if (kEngineeringEducations.contains(e)) return 'Engineer';
    if (kPharmacyNursingEducations.contains(e)) return 'Hospital Nurse / Lab Tech / Pharmacist';
    return null;
  }

  List<String> _getFilteredProfessions(String? education) {
    final edu = education?.trim() ?? '';
    final isMedical = kMedicalEducations.contains(edu);
    final isLaw = kLawEducations.contains(edu);
    
    return _professions.where((p) {
      if (p == 'Doctor' && !isMedical) return false;
      if (p == 'Lawyer' && !isLaw) return false;
      return true;
    }).toList();
  }

  // Documents
  XFile? _memberImage;
  XFile? _communityCert;
  bool _currSameAsNative = false;
  Map<String, int> _existingRoleCounts = {};
  String? _relationshipServerError;
  final GlobalKey<AddFamilyMemberFormState> _wifeFormKey = GlobalKey<AddFamilyMemberFormState>();

  bool get _showEmbeddedWifeForm =>
      !widget.isEmbeddedSpouse &&
      (_selectedRelationship == 'Brother' || _selectedRelationship == 'Son') &&
      _selectedMarried == 'Yes';

  bool get _requiresSeparatePhone => _showEmbeddedWifeForm;

  bool get _isUsingHeadPhone {
    if (!_requiresSeparatePhone) return false;
    final headPhone = (widget.parentData['Phonenumber'] ?? widget.parentData['phone'] ?? '').toString().trim();
    final currentPhone = _phoneController.text.trim();
    return headPhone.isNotEmpty && currentPhone.isNotEmpty && currentPhone == headPhone;
  }

  final Map<String, FocusNode> _focusNodes = {};

  @override
  void initState() {
    super.initState();
    _focusNodes['Relationship'] = FocusNode();
    _focusNodes['Name'] = FocusNode();
    _focusNodes['Phone Number'] = FocusNode();
    
    _phoneController.addListener(() {
      if (_whatsappSameAsPhone && _whatsappController.text != _phoneController.text) {
        _whatsappController.text = _phoneController.text;
      }
      final phoneVal = _phoneController.text.trim();
      if (phoneVal.length == 10) {
        _checkExistence(phoneVal);
        if (_requiresSeparatePhone) {
          _phoneFieldKey.currentState?.validate();
        }
      } else {
        if (_phoneExists) setState(() => _phoneExists = false);
        if (_requiresSeparatePhone && phoneVal.isNotEmpty) {
          _phoneFieldKey.currentState?.validate();
        }
      }
    });

    _emailController.addListener(() {
      final emailText = _emailController.text.trim();
      if (RegExp(r'^[\w\.\-\+]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(emailText)) {
        _checkEmailExistence(emailText);
      } else if (_emailExists) {
        setState(() => _emailExists = false);
      }
    });

    if (widget.preSelectedRelationship != null && _relationships.contains(widget.preSelectedRelationship)) {
      _selectedRelationship = widget.preSelectedRelationship;
      final v = _selectedRelationship;
      if (['Wife', 'Daughter', 'Mother', 'Grand Mother', 'Daughter-in-law', 'Sister'].contains(v)) {
        _selectedGender = 'Female';
      } else if (['Husband', 'Son', 'Father', 'Grand Father', 'Son-in-law', 'Brother'].contains(v)) {
        _selectedGender = 'Male';
      }
      
      if (v == 'Wife' || v == 'Husband' || v == 'Father' || v == 'Mother' || v == 'Grand Father' || v == 'Grand Mother' || v == 'Daughter-in-law' || v == 'Son-in-law') {
        _selectedMarried = 'Yes';
      }
    }

    _selectedKulam = 'Poondurai Kaadai';

    if (widget.isEmbeddedSpouse) {
      _selectedRelationship = 'Wife';
      _selectedGender = 'Female';
      _selectedMarried = 'Yes';
    } else {
      _fetchExistingFamilyRoles();
    }

    _fetchDistricts();
    _loadGeoData();
    // Pre-fill address from parent
    _prefillFromParent();
    _attachNativeUnlockListeners();
  }

  Future<void> _fetchExistingFamilyRoles() async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/family-members/${widget.parentId}'));
      if (res.statusCode == 200 && mounted) {
        final decoded = jsonDecode(res.body);
        final list = (decoded['data'] as List?) ?? [];
        final existId = (widget.parentData['Existfamilyid'] ?? widget.parentData['existfamilyid'] ?? '').toString().trim();
        final fmId = (widget.parentData['Familymembershipid'] ?? widget.parentData['familymembershipid'] ?? '').toString().trim();
        final targetFid = existId.isNotEmpty ? existId : fmId;

        final Map<String, int> counts = {};
        for (final item in list) {
          if (item is! Map) continue;
          final status = (item['Approvedstatus'] ?? '').toString().trim().toLowerCase();
          if (status == 'rejected') continue;
          if (targetFid.isNotEmpty) {
            final itemFm = (item['Familymembershipid'] ?? '').toString().trim();
            final itemEx = (item['Existfamilyid'] ?? '').toString().trim();
            if (itemFm != targetFid && itemEx != targetFid) continue;
          }
          final role = (item['MemberRole'] ?? '').toString().trim().toLowerCase();
          if (role.isNotEmpty) {
            counts[role] = (counts[role] ?? 0) + 1;
          }
        }
        setState(() => _existingRoleCounts = counts);
      }
    } catch (_) {}
  }

  String? _mapRelationshipToFamilyHead(String? selectedRel) {
    if (selectedRel == null || selectedRel.isEmpty) return selectedRel;
    if (widget.isEmbeddedSpouse) return selectedRel;
    final myRole = (widget.parentData['MemberRole'] ?? '').toString().trim().toLowerCase();
    final myExistId = (widget.parentData['Existfamilyid'] ?? widget.parentData['existfamilyid'] ?? '').toString().trim();
    if (myExistId.isEmpty) return selectedRel;

    if (myRole == 'father' || myRole == 'mother') {
      switch (selectedRel) {
        case 'Son':
          return 'Brother';
        case 'Daughter':
          return 'Sister';
        case 'Wife':
          return 'Mother';
        case 'Husband':
          return 'Father';
        case 'Father':
          return 'Grand Father';
        case 'Mother':
          return 'Grand Mother';
      }
    } else if (myRole == 'grand father' || myRole == 'grand mother') {
      switch (selectedRel) {
        case 'Wife':
          return 'Grand Mother';
        case 'Husband':
          return 'Grand Father';
        case 'Son':
          return (_existingRoleCounts['father'] ?? 0) == 0 ? 'Father' : 'Uncle';
        case 'Daughter':
          return (_existingRoleCounts['mother'] ?? 0) == 0 ? 'Mother' : 'Aunt';
      }
    }
    return selectedRel;
  }

  List<String> get _availableRelationships {
    if (widget.isEmbeddedSpouse) return ['Wife'];
    final hg = widget.parentData['Gender']?.toString().trim().toLowerCase();
    final myRole = (widget.parentData['MemberRole'] ?? '').toString().trim().toLowerCase();
    final myExistId = (widget.parentData['Existfamilyid'] ?? widget.parentData['existfamilyid'] ?? '').toString().trim();
    final isAncestorLogin = myExistId.isNotEmpty && (myRole == 'father' || myRole == 'mother' || myRole == 'grand father' || myRole == 'grand mother');
    final hasSpouse = ((_existingRoleCounts['wife'] ?? 0) + (_existingRoleCounts['husband'] ?? 0)) >= 1;
    return _relationships.where((r) {
      if (hg == 'male' && r == 'Husband') return false;
      if (hg == 'female' && r == 'Wife') return false;
      if (isAncestorLogin && (r == 'Grand Father' || r == 'Grand Mother' || r == 'Brother' || r == 'Sister')) {
        return false;
      }
      final mapped = (_mapRelationshipToFamilyHead(r) ?? r).trim().toLowerCase();
      if (mapped == 'father' && (_existingRoleCounts['father'] ?? 0) >= 1) return false;
      if (mapped == 'mother' && (_existingRoleCounts['mother'] ?? 0) >= 1) return false;
      if ((mapped == 'wife' || mapped == 'husband') && hasSpouse) return false;
      if (mapped == 'grand father' && (_existingRoleCounts['grand father'] ?? 0) >= 2) return false;
      if (mapped == 'grand mother' && (_existingRoleCounts['grand mother'] ?? 0) >= 2) return false;
      return true;
    }).toList();
  }

  String? _getExistingRoleConflict(String? rel) {
    if (widget.isEmbeddedSpouse) return null;
    if (rel == null || rel.isEmpty) return null;
    final mapped = _mapRelationshipToFamilyHead(rel) ?? rel;
    final r = mapped.trim().toLowerCase();
    if (r == 'father' && (_existingRoleCounts['father'] ?? 0) >= 1) return 'This family already has a Father.';
    if (r == 'mother' && (_existingRoleCounts['mother'] ?? 0) >= 1) return 'This family already has a Mother.';
    if ((r == 'wife' || r == 'husband') && ((_existingRoleCounts['wife'] ?? 0) + (_existingRoleCounts['husband'] ?? 0)) >= 1) {
      return 'This family already has a Spouse (Wife/Husband).';
    }
    if (r == 'grand father' && (_existingRoleCounts['grand father'] ?? 0) >= 2) return 'This family already has 2 Grand Fathers.';
    if (r == 'grand mother' && (_existingRoleCounts['grand mother'] ?? 0) >= 2) return 'This family already has 2 Grand Mothers.';
    return null;
  }

  bool get _isNativeAddressComplete {
    final hasDist = _selectedDistrict != null && _selectedDistrict!.isNotEmpty;
    final hasTaluk = _selectedTaluk != null && _selectedTaluk!.isNotEmpty;
    final hasPanch = _selectedPanchayat != null && _selectedPanchayat!.isNotEmpty;
    final hasVill = _selectedVillage != null && _selectedVillage!.isNotEmpty;
    final street = _streetController.text.trim();
    final hasStreet = street.length >= 4 && RegExp(r'[a-zA-Z]').hasMatch(street);
    final pin = _pinCodeController.text.trim();
    final hasPin = pin.length == 6 && RegExp(r'^[0-9]+$').hasMatch(pin) && pin.startsWith('6');
    return hasDist && hasTaluk && hasPanch && hasVill && hasStreet && hasPin;
  }

  void _unlockSameAsNativeIfActive() {
    if (_currSameAsNative && mounted) {
      setState(() => _currSameAsNative = false);
    }
  }

  void _attachNativeUnlockListeners() {
    String lastStreet = _streetController.text;
    String lastPin = _pinCodeController.text;
    _streetController.addListener(() {
      if (_streetController.text != lastStreet) {
        lastStreet = _streetController.text;
        _unlockSameAsNativeIfActive();
      }
    });
    _pinCodeController.addListener(() {
      if (_pinCodeController.text != lastPin) {
        lastPin = _pinCodeController.text;
        _unlockSameAsNativeIfActive();
      }
    });
  }

  Future<void> _checkExistence(String phone) async {
    final existId = widget.parentData['Existfamilyid'] ?? widget.parentData['existfamilyid'];
    final fmId = widget.parentData['Familymembershipid'] ?? widget.parentData['familymembershipid'];
    final familyId = (existId != null && existId.toString().trim().isNotEmpty)
        ? existId.toString().trim()
        : (fmId?.toString().trim() ?? '');

    try {
      final response = await http.post(
        Uri.parse(ApiConfig.checkExistence),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': phone,
          'family_id': _requiresSeparatePhone ? '' : familyId,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _phoneExists = data['phone_exists'] ?? false;
          _phoneFieldKey.currentState?.validate();
        });
      }
    } catch (e) {
      debugPrint('Error checking existence: $e');
    }
  }

  Future<void> _checkEmailExistence(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      if (_emailExists && mounted) {
        setState(() => _emailExists = false);
      }
      return;
    }
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.checkExistence),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': trimmed}),
      );
      if (response.statusCode == 200 && mounted) {
        final data = jsonDecode(response.body);
        setState(() {
          _emailExists = data['email_exists'] ?? false;
          _emailFieldKey.currentState?.validate();
        });
      }
    } catch (e) {
      debugPrint('Error checking email existence: $e');
    }
  }

  void _prefillFromParent() {
    final p = widget.parentData;
    _valuvuController.text = p['Valuvu'] ?? '';
    _thottamController.text = p['Thottam'] ?? '';
    
    _selectedDistrict = (p['District']?.toString().trim().isEmpty ?? true) ? null : p['District'];
    _selectedTaluk = (p['Taluk']?.toString().trim().isEmpty ?? true) ? null : p['Taluk'];
    _selectedPanchayat = (p['Panchayat']?.toString().trim().isEmpty ?? true) ? null : p['Panchayat'];
    _selectedVillage = (p['Village']?.toString().trim().isEmpty ?? true) ? null : p['Village'];
    final street = p['Street'] ?? '';
    final doorNo = p['Doornumber'] ?? '';
    _streetController.text = doorNo.isNotEmpty ? "$doorNo, $street" : street;
    _pinCodeController.text = p['Pincode']?.toString() ?? '';

    _selectedCurrentAddressType = null;
  }

  Future<void> _loadGeoData() async {
    if (!_geoService.isLoaded) {
      await _geoService.loadData();
    }
    setState(() {
      _countryNames = _geoService.countryNames.where((c) => c.toLowerCase() != 'india').toList();
    });
  }

  void _updateStates(String countryName) {
    setState(() {
      final states = _geoService.getStates(countryName);
      _stateNames = countryName.toLowerCase() == 'india'
          ? states.where((s) => s.toLowerCase() != 'tamil nadu').toList()
          : states;
    });
  }

  void _checkMarriedAgeValidation(String? marriedVal) async {
    bool isMarriedLocked = ['Wife', 'Husband', 'Father', 'Mother', 'Grand Father', 'Grand Mother', 'Daughter-in-law', 'Son-in-law'].contains(_selectedRelationship);

    if (marriedVal == 'No' && isMarriedLocked) {
      showStatusDialog(
        context,
        title: 'Married Status Locked',
        message: 'Married status is automatically set to Yes for relationship "$_selectedRelationship".',
        type: DialogType.info,
      );
      setState(() => _selectedMarried = 'Yes');
      return;
    }

    if (marriedVal == 'Yes' && _dobController.text.isNotEmpty) {
      try {
        DateTime? dob;
        final parts = _dobController.text.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            dob = DateTime.parse(_dobController.text);
          } else if (parts[2].length == 4) {
            dob = DateTime.parse("${parts[2]}-${parts[1]}-${parts[0]}");
          }
        }
        if (dob != null) {
          int age = DateTime.now().year - dob.year;
          if (DateTime.now().month < dob.month || (DateTime.now().month == dob.month && DateTime.now().day < dob.day)) age--;
          if (age < 18) {
            showStatusDialog(context, title: 'Validation Error', message: 'Person must be at least 18 years old to be marked as married.', type: DialogType.error);
            setState(() => _selectedMarried = 'No');
            return;
          }
        }
      } catch (_) {}
    }
    setState(() => _selectedMarried = marriedVal);
    if (_phoneController.text.trim().length == 10) {
      _checkExistence(_phoneController.text.trim());
    }
    if (_phoneController.text.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _phoneFieldKey.currentState?.validate();
      });
    }
  }

  void _checkChildAgeValidation() {
    if ((_selectedRelationship == 'Son' || _selectedRelationship == 'Daughter') && _dobController.text.isNotEmpty) {
      try {
        DateTime? dob;
        final parts = _dobController.text.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            dob = DateTime.parse(_dobController.text);
          } else if (parts[2].length == 4) {
            dob = DateTime.parse("${parts[2]}-${parts[1]}-${parts[0]}");
          }
        }
        if (dob != null) {
          final now = DateTime.now();
          final threeMonthsAgo = DateTime(now.year, now.month - 3, now.day);
          if (dob.isAfter(threeMonthsAgo)) {
            showStatusDialog(context, title: 'Validation Error', message: 'A Son or Daughter must be at least 3 months old to be added.', type: DialogType.error);
            setState(() => _dobController.clear());
          }
        }
      } catch (_) {}
    }
  }

  void _updateCities(String countryName, String stateName) {
    setState(() {
      _cityNames = _geoService.getCities(countryName, stateName);
    });
  }

  Future<void> _fetchDistricts() async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/districts'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        setState(() { 
          _districts = List<String>.from(d['data']);
          if (_selectedDistrict != null) _fetchTaluks(_selectedDistrict!);
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchTaluks(String district) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/$district'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        setState(() { 
          _taluks = List<String>.from(d['data']);
          if (_selectedTaluk != null) _fetchPanchayats(_selectedTaluk!);
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchPanchayats(String taluk) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/panchayats/$taluk'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        setState(() { 
          _panchayats = List<String>.from(d['data']);
          if (_selectedPanchayat != null) _fetchVillages(_selectedPanchayat!);
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchVillages(String panchayat) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/villages/$panchayat'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        setState(() { _villages = List<String>.from(d['data']); });
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrDistricts() async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/districts'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        setState(() { _currDistricts = List<String>.from(d['data']); });
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrTaluks(String district) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/$district'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        setState(() { _currTaluks = List<String>.from(d['data']); });
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrPanchayats(String taluk) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/panchayats/$taluk'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        setState(() { _currPanchayats = List<String>.from(d['data']); });
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrVillages(String panchayat) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/villages/$panchayat'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        setState(() { _currVillages = List<String>.from(d['data']); });
      }
    } catch (_) {}
  }

  void _copyNativeToCurrent() {
    setState(() {
      _selectedCurrentAddressType = 'Tamil Nadu';
      _selectedCurrDistrict = _selectedDistrict;
      _currDistricts = List.from(_districts);
      _manualCurrDistrictController.text = _manualDistrictController.text;
      
      _selectedCurrTaluk = _selectedTaluk;
      _currTaluks = List.from(_taluks);
      _manualCurrTalukController.text = _manualTalukController.text;

      _selectedCurrPanchayat = _selectedPanchayat;
      _currPanchayats = List.from(_panchayats);
      _manualCurrPanchayatController.text = _manualPanchayatController.text;

      _selectedCurrVillage = _selectedVillage;
      _currVillages = List.from(_villages);
      _manualCurrVillageController.text = _manualVillageController.text;

      _currStreetController.text = _streetController.text;
      _currPinCodeController.text = _pinCodeController.text;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _whatsappController.dispose();
    _dobController.dispose();
    _valuvuController.dispose();
    _thottamController.dispose();
    _customKulamController.dispose();
    _customHusbandKulamController.dispose();
    _educationController.dispose();
    _professionController.dispose();
    _streetController.dispose();
    _doorNoController.dispose();
    _pinCodeController.dispose();
    _currStreetController.dispose();
    _currDoorNoController.dispose();
    _currPinCodeController.dispose();
    _currCityController.dispose();
    _currZipController.dispose();
    _currStateController.dispose();
    _currFullAddressController.dispose();
    _manualCountryController.dispose();
    _manualCurrStateController.dispose();
    _manualCurrCityController.dispose();
    _manualDistrictController.dispose();
    _manualTalukController.dispose();
    _manualPanchayatController.dispose();
    _manualVillageController.dispose();
    _manualCurrDistrictController.dispose();
    _manualCurrTalukController.dispose();
    _manualCurrPanchayatController.dispose();
    _manualCurrVillageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;

    final formBody = Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionTitle(
            Icons.person_outline,
            widget.isEmbeddedSpouse ? 'Wife Details (New Family Member)' : 'Family Member Details',
          ),
          const SizedBox(height: 16),
          
          _buildResponsiveRow(isMobile, [
            _buildDropdownField(
              'Relationship *',
              _availableRelationships,
              isMobile,
              value: _selectedRelationship, 
              validator: (v) {
                if (v == null || v.isEmpty) return 'Required';
                if (widget.isEmbeddedSpouse) return null;
                if (_relationshipServerError != null) return _relationshipServerError;
                final conflict = _getExistingRoleConflict(v);
                if (conflict != null) return conflict;
                final isMarried = (widget.parentData['Married']?.toString().toLowerCase() == 'yes') || 
                                  (widget.parentData['married']?.toString().toLowerCase() == 'yes');
                final headGender = widget.parentData['Gender']?.toString().toLowerCase();

                if ((v == 'Wife' || v == 'Husband') && !isMarried) {
                  return 'Select a different relationship';
                }
                if ((v == 'Son' || v == 'Daughter') && !isMarried) {
                  return 'Head must be married to add a $v';
                }
                if (v == 'Wife' && headGender == 'female') {
                  return 'Head is Female. Cannot add a Wife.';
                }
                if (v == 'Husband' && headGender == 'male') {
                  return 'Head is Male. Cannot add a Husband.';
                }
                return null;
              },
              onChanged: widget.isEmbeddedSpouse ? null : (v) {
                              if (_relationshipServerError != null) {
                                _relationshipServerError = null;
                              }
                              final isMarried = (widget.parentData['Married']?.toString().toLowerCase() == 'yes') || 
                                                (widget.parentData['married']?.toString().toLowerCase() == 'yes');
                              final headGender = widget.parentData['Gender']?.toString().toLowerCase();

                              if ((v == 'Wife' || v == 'Husband') && !isMarried) {
                                showStatusDialog(
                                  context,
                                  title: 'Validation Error',
                                  message: 'Family Head is not married. You cannot add a $v.',
                                  type: DialogType.error,
                                  autoDismiss: false,
                                );
                              } else if ((v == 'Son' || v == 'Daughter') && !isMarried) {
                                showStatusDialog(
                                  context,
                                  title: 'Validation Error',
                                  message: 'Family Head must be married to add a $v.',
                                  type: DialogType.error,
                                  autoDismiss: false,
                                );
                              } else if (v == 'Wife' && headGender == 'female') {
                                showStatusDialog(context, title: 'Validation Error', message: 'Family Head is Female. Cannot add a Wife.', type: DialogType.error, autoDismiss: false);
                              } else if (v == 'Husband' && headGender == 'male') {
                                showStatusDialog(context, title: 'Validation Error', message: 'Family Head is Male. Cannot add a Husband.', type: DialogType.error, autoDismiss: false);
                              }
                              setState(() {
                                final oldSelectable = _isKulamSelectable;
                                _selectedRelationship = v;
                                if (['Wife', 'Daughter', 'Mother', 'Grand Mother', 'Daughter-in-law', 'Sister'].contains(v)) {
                                  _selectedGender = 'Female';
                                } else if (['Husband', 'Son', 'Father', 'Grand Father', 'Son-in-law', 'Brother'].contains(v)) {
                                  _selectedGender = 'Male';
                                }
                                
                                if (v == 'Wife' || v == 'Husband' || v == 'Father' || v == 'Mother' || v == 'Grand Father' || v == 'Grand Mother' || v == 'Daughter-in-law' || v == 'Son-in-law') {
                                  _selectedMarried = 'Yes';
                                }
                              });
                              _checkChildAgeValidation();
                              if (_phoneController.text.trim().length == 10) {
                                _checkExistence(_phoneController.text.trim());
                              }
                              if (_phoneController.text.trim().isNotEmpty) {
                                WidgetsBinding.instance.addPostFrameCallback((_) {
                                  _phoneFieldKey.currentState?.validate();
                                });
                              }
                            }
                          ),
                          _buildInputField('Name *', _nameController, isMobile, maxLength: 254),
                          _buildIntlPhoneField('Phone Number *', _phoneController, isMobile, 
                            fieldKey: _phoneFieldKey,
                            validator: (v) {
                              final val = _phoneController.text.trim();
                              if (val.isEmpty) return 'Required';
                              if (_isUsingHeadPhone || (_requiresSeparatePhone && _phoneExists)) {
                                return 'Please enter a separate unique mobile number for this married member';
                              }
                              if (_phoneExists) return 'Phone number already registered';
                              return null;
                            }
                          ),
                        ]),
                        
                        if (_selectedRelationship == 'Other') ...[
                            _buildResponsiveRow(isMobile, [
                              _buildInputField('Other Relationship *', _otherRelationshipController, isMobile, maxLength: 50, validator: (v) => (v == null || v.isEmpty) ? 'Required' : null),
                              if (!isMobile) const SizedBox(),
                              if (!isMobile) const SizedBox(),
                            ]),
                          ],

                        _buildResponsiveRow(isMobile, [
                          _buildDatePickerField('Date Of Birth *', _dobController, isMobile),
                          _buildGenderSelector(isMobile),
                          _buildDropdownField('Blood Group *', _bloodGroups, isMobile, value: _selectedBloodGroup, onChanged: (v) => setState(() => _selectedBloodGroup = v)),
                        ]),

                        _buildResponsiveRow(isMobile, [
                          _buildEmailField(isMobile),
                          _buildWhatsAppField(isMobile),
                          _buildRadioField('Married *', ['Yes', 'No'], isMobile, value: _selectedMarried, onChanged: _checkMarriedAgeValidation),
                        ]),

                        _buildResponsiveRow(isMobile, [
                          _buildInputField('Valuvu', _valuvuController, isMobile, maxLength: 254),
                          _buildInputField('Thottam', _thottamController, isMobile, maxLength: 254),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField(
                                'Kulam *',
                                _kulams,
                                isMobile,
                                value: _selectedKulam,
                                onChanged: (v) => setState(() {
                                  _selectedKulam = v;
                                  if (v != 'Others') _customKulamController.clear();
                                }),
                                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                              ),
                              if (_selectedKulam == 'Others') ...[
                                const SizedBox(height: 10),
                                _buildInputField('Enter Kulam *', _customKulamController, isMobile, maxLength: 100),
                              ],
                            ],
                          ),
                        ]),

                        if (_selectedRelationship == 'Daughter' && _selectedMarried == 'Yes') ...[
                          const SizedBox(height: 16),
                          _buildResponsiveRow(isMobile, [
                            _buildInputField('Husband Name *', _husbandNameController, isMobile, maxLength: 254),
                            _buildDatePickerField('Husband Date Of Birth *', _husbandDobController, isMobile),
                          ]),
                          _buildResponsiveRow(isMobile, [
                            _buildIntlPhoneField('Husband Phone *', _husbandMobileController, isMobile, validator: (v) => (v == null || v.isEmpty) ? 'Required' : null),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildDropdownField('Husband Kulam *', _kulams, isMobile, value: _selectedHusbandKulam, onChanged: (v) {
                                  setState(() {
                                    _selectedHusbandKulam = v;
                                    if (v != 'Others') _customHusbandKulamController.clear();
                                  });
                                }),
                                if (_selectedHusbandKulam == 'Others') ...[
                                  const SizedBox(height: 12),
                                  _buildInputField('Enter Husband Kulam *', _customHusbandKulamController, isMobile, maxLength: 100),
                                ],
                              ],
                            ),
                          ]),
                        ],

                        const SizedBox(height: 16),
                        _buildSectionTitle(Icons.work_outline, 'Education & Career Details'),
                        const SizedBox(height: 16),
                        _buildResponsiveRow(isMobile, [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Education', _educations, isMobile, value: _selectedEducation, onChanged: (v) {
                                setState(() {
                                  _selectedEducation = v;
                                  if (v != 'Others') _educationController.clear();
                                  final mapped = _getProfessionForEducation(v);
                                  if (mapped != null) {
                                    _selectedProfession = mapped;
                                    _professionController.clear();
                                  } else {
                                    _selectedProfession = null;
                                    _professionController.clear();
                                  }
                                });
                              }),
                              if (_selectedEducation == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter Education *', _educationController, isMobile, maxLength: 100),
                              ],
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Profession', _getFilteredProfessions(_selectedEducation), isMobile, value: _selectedProfession, onChanged: (v) {
                                setState(() {
                                  _selectedProfession = v;
                                  if (v != 'Others') _professionController.clear();
                                });
                              }),
                              if (_selectedProfession == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter Profession *', _professionController, isMobile, maxLength: 100),
                              ],
                            ],
                          ),
                          if (!isMobile) const SizedBox(),
                        ]),

                        const SizedBox(height: 16),
                        _buildSectionTitle(Icons.location_on_outlined, 'Native Address (Prefilled from Family Head)'),
                        const SizedBox(height: 16),
                        _buildResponsiveRow(isMobile, [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('District *', _withOthers(_districts), isMobile, value: _selectedDistrict, onChanged: (v) {
                                if (v == 'Others') {
                                  setState(() {
                                    _selectedDistrict = 'Others';
                                    _taluks = [];
                                    _panchayats = [];
                                    _villages = [];
                                    _selectedTaluk = null;
                                    _selectedPanchayat = null;
                                    _selectedVillage = null;
                                    if (_currSameAsNative) _currSameAsNative = false;
                                  });
                                } else {
                                  setState(() {
                                    _selectedDistrict = v;
                                    _selectedTaluk = null;
                                    _selectedPanchayat = null;
                                    _selectedVillage = null;
                                    _taluks = [];
                                    _panchayats = [];
                                    _villages = [];
                                    if (_currSameAsNative) _currSameAsNative = false;
                                  });
                                  _manualDistrictController.clear();
                                  if (v != null) _fetchTaluks(v);
                                }
                              }),
                              if (_selectedDistrict == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter District Name *', _manualDistrictController, isMobile, maxLength: 100),
                              ],
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Taluk *', _withOthers(_taluks), isMobile, value: _selectedTaluk, onChanged: (v) {
                                if (v == 'Others') {
                                  setState(() {
                                    _selectedTaluk = 'Others';
                                    _panchayats = [];
                                    _villages = [];
                                    _selectedPanchayat = null;
                                    _selectedVillage = null;
                                    if (_currSameAsNative) _currSameAsNative = false;
                                  });
                                } else {
                                  setState(() {
                                    _selectedTaluk = v;
                                    _selectedPanchayat = null;
                                    _selectedVillage = null;
                                    _panchayats = [];
                                    _villages = [];
                                    if (_currSameAsNative) _currSameAsNative = false;
                                  });
                                  _manualTalukController.clear();
                                  if (v != null) _fetchPanchayats(v);
                                }
                              }),
                              if (_selectedTaluk == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter Taluk Name *', _manualTalukController, isMobile, maxLength: 100),
                              ],
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Panchayat *', _withOthers(_panchayats), isMobile, value: _selectedPanchayat, onChanged: (v) {
                                if (v == 'Others') {
                                  setState(() {
                                    _selectedPanchayat = 'Others';
                                    _villages = [];
                                    _selectedVillage = null;
                                    if (_currSameAsNative) _currSameAsNative = false;
                                  });
                                } else {
                                  setState(() {
                                    _selectedPanchayat = v;
                                    _selectedVillage = null;
                                    _villages = [];
                                    if (_currSameAsNative) _currSameAsNative = false;
                                  });
                                  _manualPanchayatController.clear();
                                  if (v != null) _fetchVillages(v);
                                }
                              }),
                              if (_selectedPanchayat == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter Panchayat Name *', _manualPanchayatController, isMobile, maxLength: 100),
                              ],
                            ],
                          ),
                        ]),
                        _buildResponsiveRow(isMobile, [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Village Name *', _withOthers(_villages), isMobile, value: _selectedVillage, onChanged: (v) {
                                setState(() {
                                  _selectedVillage = v;
                                  if (v != 'Others') _manualVillageController.clear();
                                  if (_currSameAsNative) _currSameAsNative = false;
                                });
                              }),
                              if (_selectedVillage == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter Village Name *', _manualVillageController, isMobile, maxLength: 100),
                              ],
                            ],
                          ),
                          _buildInputField('Door No & Street Name *', _streetController, isMobile, maxLength: 254),
                          _buildInputField('Pin Code *', _pinCodeController, isMobile, keyboardType: TextInputType.number, maxLength: 6),
                        ]),

                        const SizedBox(height: 16),
                        _buildSectionTitle(
                          Icons.home_outlined, 
                          'Current Address',
                          trailing: _selectedCurrentAddressType == 'Tamil Nadu'
                            ? _buildSameAsNativeControl()
                            : null,
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveRow(isMobile, [
                          _buildRadioField('Current Address Type *', ['Tamil Nadu', 'Other State', 'NRI'], isMobile, 
                            value: _selectedCurrentAddressType, 
                            onChanged: (v) {
                              setState(() {
                                _selectedCurrentAddressType = v;
                                _currSameAsNative = false;
                                _selectedCurrDistrict = null;
                                _selectedCurrTaluk = null;
                                _selectedCurrPanchayat = null;
                                _selectedCurrVillage = null;
                                _selectedCurrState = null;
                                _selectedCurrCity = null;
                                _selectedCountry = null;
                                
                                _manualCurrDistrictController.clear();
                                _manualCurrTalukController.clear();
                                _manualCurrPanchayatController.clear();
                                _manualCurrVillageController.clear();
                                _currStreetController.clear();
                                _currDoorNoController.clear();
                                _currPinCodeController.clear();
                                _currFullAddressController.clear();
                              });
                              if (v == 'Tamil Nadu') _fetchCurrDistricts();
                              if (v == 'Other State') _updateStates('India');
                            }),
                        ]),
                        if (_selectedCurrentAddressType == 'Tamil Nadu') ...[
                          AbsorbPointer(
                            absorbing: _currSameAsNative,
                            child: Opacity(
                              opacity: _currSameAsNative ? 0.65 : 1.0,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildResponsiveRow(isMobile, [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        _buildDropdownField('District *', _withOthers(_currDistricts), isMobile, value: _selectedCurrDistrict, onChanged: (v) {
                                          if (v == 'Others') {
                                            setState(() {
                                              _selectedCurrDistrict = 'Others';
                                              _currTaluks = [];
                                              _currPanchayats = [];
                                              _currVillages = [];
                                              _selectedCurrTaluk = null;
                                              _selectedCurrPanchayat = null;
                                              _selectedCurrVillage = null;
                                            });
                                          } else {
                                            setState(() {
                                              _selectedCurrDistrict = v;
                                              _selectedCurrTaluk = null;
                                              _selectedCurrPanchayat = null;
                                              _selectedCurrVillage = null;
                                              _currTaluks = [];
                                              _currPanchayats = [];
                                              _currVillages = [];
                                            });
                                            _manualCurrDistrictController.clear();
                                            if (v != null) _fetchCurrTaluks(v);
                                          }
                                        }),
                                        if (_selectedCurrDistrict == 'Others') ...[
                                          const SizedBox(height: 12),
                                          _buildInputField('Enter District Name *', _manualCurrDistrictController, isMobile, maxLength: 100),
                                        ],
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        _buildDropdownField('Taluk *', _withOthers(_currTaluks), isMobile, value: _selectedCurrTaluk, onChanged: (v) {
                                          if (v == 'Others') {
                                            setState(() {
                                              _selectedCurrTaluk = 'Others';
                                              _currPanchayats = [];
                                              _currVillages = [];
                                              _selectedCurrPanchayat = null;
                                              _selectedCurrVillage = null;
                                            });
                                          } else {
                                            setState(() {
                                              _selectedCurrTaluk = v;
                                              _selectedCurrPanchayat = null;
                                              _selectedCurrVillage = null;
                                              _currPanchayats = [];
                                              _currVillages = [];
                                            });
                                            _manualCurrTalukController.clear();
                                            if (v != null) _fetchCurrPanchayats(v);
                                          }
                                        }),
                                        if (_selectedCurrTaluk == 'Others') ...[
                                          const SizedBox(height: 12),
                                          _buildInputField('Enter Taluk Name *', _manualCurrTalukController, isMobile, maxLength: 100),
                                        ],
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        _buildDropdownField('Panchayat *', _withOthers(_currPanchayats), isMobile, value: _selectedCurrPanchayat, onChanged: (v) {
                                          if (v == 'Others') {
                                            setState(() {
                                              _selectedCurrPanchayat = 'Others';
                                              _currVillages = [];
                                              _selectedCurrVillage = null;
                                            });
                                          } else {
                                            setState(() {
                                              _selectedCurrPanchayat = v;
                                              _selectedCurrVillage = null;
                                              _currVillages = [];
                                            });
                                            _manualCurrPanchayatController.clear();
                                            if (v != null) _fetchCurrVillages(v);
                                          }
                                        }),
                                        if (_selectedCurrPanchayat == 'Others') ...[
                                          const SizedBox(height: 12),
                                          _buildInputField('Enter Panchayat Name *', _manualCurrPanchayatController, isMobile, maxLength: 100),
                                        ],
                                      ],
                                    ),
                                  ]),
                                  _buildResponsiveRow(isMobile, [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        _buildDropdownField('Village *', _withOthers(_currVillages), isMobile, value: _selectedCurrVillage, onChanged: (v) {
                                          setState(() {
                                            _selectedCurrVillage = v;
                                            if (v != 'Others') _manualCurrVillageController.clear();
                                          });
                                        }),
                                        if (_selectedCurrVillage == 'Others') ...[
                                          const SizedBox(height: 12),
                                          _buildInputField('Enter Village Name *', _manualCurrVillageController, isMobile, maxLength: 100),
                                        ],
                                      ],
                                    ),
                                    _buildInputField('Door No & Street Name *', _currStreetController, isMobile, maxLength: 254),
                                    _buildInputField('Pin Code *', _currPinCodeController, isMobile, keyboardType: TextInputType.number, maxLength: 6),
                                  ]),
                                ],
                              ),
                            ),
                          ),
                        ] else if (_selectedCurrentAddressType == 'Other State') ...[
                          _buildResponsiveRow(isMobile, [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildDropdownField('State *', _withOthers(_stateNames), isMobile, value: _selectedCurrState, onChanged: (v) {
                                  if (v == 'Others') {
                                    setState(() {
                                      _selectedCurrState = 'Others';
                                      _cityNames = [];
                                      _selectedCurrCity = null;
                                    });
                                  } else {
                                    setState(() => _selectedCurrState = v);
                                    _manualCurrStateController.clear();
                                    if (v != null) _updateCities('India', v);
                                  }
                                }),
                                if (_selectedCurrState == 'Others') ...[
                                  const SizedBox(height: 12),
                                  _buildInputField('Enter State Name *', _manualCurrStateController, isMobile, maxLength: 100),
                                ],
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildDropdownField('City *', _withOthers(_cityNames), isMobile, value: _selectedCurrCity, onChanged: (v) {
                                  setState(() {
                                    _selectedCurrCity = v;
                                    if (v != 'Others') _manualCurrCityController.clear();
                                  });
                                }),
                                if (_selectedCurrCity == 'Others') ...[
                                  const SizedBox(height: 12),
                                  _buildInputField('Enter City Name *', _manualCurrCityController, isMobile, maxLength: 100),
                                ],
                              ],
                            ),
                            _buildInputField('Zip/Postal Code *', _currPinCodeController, isMobile, keyboardType: TextInputType.number, maxLength: 6),
                          ]),
                          _buildTextArea('Full Address *', _currFullAddressController, isMobile),
                        ] else if (_selectedCurrentAddressType == 'NRI') ...[
                           _buildResponsiveRow(isMobile, [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildDropdownField('Country *', _withOthers(_countryNames), isMobile, value: _selectedCountry, onChanged: (v) {
                                  if (v == 'Others') {
                                    setState(() {
                                      _selectedCountry = 'Others';
                                      _stateNames = [];
                                      _cityNames = [];
                                      _selectedCurrState = null;
                                      _selectedCurrCity = null;
                                    });
                                  } else {
                                    setState(() => _selectedCountry = v);
                                    _manualCountryController.clear();
                                    if (v != null) _updateStates(v);
                                  }
                                }),
                                if (_selectedCountry == 'Others') ...[
                                  const SizedBox(height: 12),
                                  _buildInputField('Enter Country Name *', _manualCountryController, isMobile, maxLength: 100),
                                ],
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildDropdownField('State *', _withOthers(_stateNames), isMobile, value: _selectedCurrState, onChanged: (v) {
                                  if (v == 'Others') {
                                    setState(() {
                                      _selectedCurrState = 'Others';
                                      _cityNames = [];
                                      _selectedCurrCity = null;
                                    });
                                  } else {
                                    setState(() => _selectedCurrState = v);
                                    _manualCurrStateController.clear();
                                    if (v != null && _selectedCountry != null && _selectedCountry != 'Others') _updateCities(_selectedCountry!, v);
                                  }
                                }),
                                if (_selectedCurrState == 'Others') ...[
                                  const SizedBox(height: 12),
                                  _buildInputField('Enter State Name *', _manualCurrStateController, isMobile, maxLength: 100),
                                ],
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildDropdownField('City *', _withOthers(_cityNames), isMobile, value: _selectedCurrCity, onChanged: (v) {
                                  setState(() {
                                    _selectedCurrCity = v;
                                    if (v != 'Others') _manualCurrCityController.clear();
                                  });
                                }),
                                if (_selectedCurrCity == 'Others') ...[
                                  const SizedBox(height: 12),
                                  _buildInputField('Enter City Name *', _manualCurrCityController, isMobile, maxLength: 100),
                                ],
                              ],
                            ),
                          ]),
                          _buildResponsiveRow(isMobile, [
                            _buildInputField('Zip/Postal Code *', _currPinCodeController, isMobile, maxLength: 10),
                            if (!isMobile) const SizedBox(),
                            if (!isMobile) const SizedBox(),
                          ]),
                          _buildTextArea('Full Address *', _currFullAddressController, isMobile),
                        ],

                        const SizedBox(height: 16),
                        _buildSectionTitle(Icons.description_outlined, 'Documents'),
                        const SizedBox(height: 16),
                        _buildResponsiveRow(isMobile, [
                          _buildFileUploadField('Passport size photo *', 'member_image'),
                          _buildFileUploadField('Community Certificate', 'community_cert'),
                        ]),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            'Note: File Size should be below 2MB. (JPG, JPEG, PNG only)',
                            style: TextStyle(color: Colors.grey[600], fontSize: 11, fontStyle: FontStyle.italic),
                          ),
                        ),

                        const SizedBox(height: 16),
                        if (_showEmbeddedWifeForm) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFFFD54F)),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.info_outline, color: Color(0xFF7D5A00), size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Marking $_selectedRelationship as married will promote him as a sub-family head (while keeping his position in this family tree). Please ensure he has a separate unique mobile number and fill in his Wife details below to submit both together.',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF5D4037)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          AddFamilyMemberForm(
                            key: _wifeFormKey,
                            parentId: widget.parentId,
                            parentData: widget.parentData,
                            submitterRole: widget.submitterRole,
                            preSelectedRelationship: 'Wife',
                            isEmbeddedSpouse: true,
                          ),
                          const SizedBox(height: 16),
                        ],
                        if (!widget.isEmbeddedSpouse) ...[
                          _buildAgreement(),
                          const SizedBox(height: 24),
                          _buildSubmitButton(),
                          const SizedBox(height: 24),
                        ],
                      ],
                    ),
                  );

    if (widget.isEmbeddedSpouse) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accentGold.withOpacity(0.5), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: formBody,
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 8 : 24,
        vertical: isMobile ? 10 : 24,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              // Header
              _buildHeader(),
              const Divider(height: 1),
              // Form
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(24),
                  child: formBody,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(child: Text(AppLocalizations.of(context)?.addFamilyMember ?? 'Add Family Member', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryBrown))),
          IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(IconData icon, String title, {Widget? trailing}) {
    String translatedTitle = title;
    final loc = AppLocalizations.of(context);
    if (loc != null) {
      if (title == 'Family Member Details' || title == 'Basic Details') translatedTitle = loc.basicDetails ?? title;
      else if (title == 'Education & Career Details') translatedTitle = loc.educationCareerDetails ?? title;
      else if (title == 'Native Address') translatedTitle = loc.nativeAddress ?? title;
      else if (title == 'Current Address') translatedTitle = loc.currentAddress ?? title;
      else if (title == 'Documents') translatedTitle = loc.documents ?? title;
    }
    return Row(children: [
      Container(width: 4, height: 20, decoration: BoxDecoration(color: accentGold, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 12),
      Icon(icon, color: primaryBrown, size: 20),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          translatedTitle, 
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: primaryBrown),
        ),
      ),
      if (trailing != null) trailing,
    ]);
  }

  Widget _buildResponsiveRow(bool isMobile, List<Widget> children) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children.map((c) => Padding(padding: const EdgeInsets.only(bottom: 16), child: c is Expanded ? c.child : c)).toList()
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: children.map((c) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: c is Expanded ? c.child : c))).toList(),
      ),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller, bool isMobile, {TextInputType? keyboardType, bool readOnly = false, int? maxLength, Key? fieldKey, String? Function(String?)? validator, AutovalidateMode? autovalidateMode}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label, fontSize: 14),
        const SizedBox(height: 8),
        TextFormField(
          key: fieldKey,
          controller: controller,
          keyboardType: keyboardType,
          readOnly: readOnly,
          maxLength: maxLength,
          autovalidateMode: autovalidateMode ?? AutovalidateMode.onUserInteraction,
          inputFormatters: (keyboardType == TextInputType.phone || keyboardType == TextInputType.number)
              ? [FilteringTextInputFormatter.digitsOnly]
              : ((label.contains('Name') && !label.contains('Street') && !label.contains('Village')) ? [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s\.]'))] : null),
          validator: validator ?? ((v) {
            final val = v ?? '';
            if (label.contains('Name') && !label.contains('Street') && !label.contains('Village')) {
              if (label.contains('*') && val.trim().isEmpty) return 'Required';
              if (val.trim().isNotEmpty && val.trim().length < 3) return 'Name must be at least 3 characters';
              if (val.trim().isNotEmpty && !RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(val.trim())) return 'Only letters, spaces, and dots allowed';
              if (val.trim().isNotEmpty && !RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Name must contain at least one letter';
            }
            if ((label.contains('Education') || label.contains('Profession')) && val.trim().isNotEmpty) {
              final t = val.trim();
              if (t.length < 2) return 'Must be at least 2 characters';
              if (!RegExp(r'[a-zA-Z]').hasMatch(t)) return 'Must contain at least one letter (cannot be only numbers or symbols)';
              if (!RegExp(r'^[a-zA-Z0-9\s\.\-\/\(\)&,]+$').hasMatch(t)) return 'Only letters, spaces, and standard punctuation (., -, /, &) allowed';
            }
            if ((label.contains('Street Name') || label.contains('Full Address')) && val.trim().isNotEmpty) {
              final t = val.trim();
              if (t.length < 4) return 'Address is too short';
              if (RegExp(r'^[^a-zA-Z0-9]+$').hasMatch(t)) return 'Please enter a valid address';
              if (!RegExp(r'^[a-zA-Z0-9\s,\.\-\/#\(\)&]+$').hasMatch(t)) return 'Please enter a valid address';
              if (RegExp(r'[a-zA-Z]').allMatches(t).length < 2) return 'Please enter a valid address';
            }
            if ((label.toLowerCase().contains('pin code') || label.toLowerCase().contains('zip')) && val.isNotEmpty) {
              if (identical(controller, _currPinCodeController) && _selectedCurrentAddressType == 'NRI') {
                final effectiveCountry = _selectedCountry == 'Others' ? _manualCountryController.text.trim() : _selectedCountry;
                final effectiveState = _selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : _selectedCurrState;
                final effectiveCity = _selectedCurrCity == 'Others' ? _manualCurrCityController.text.trim() : _selectedCurrCity;
                final nriErr = PostalCodeValidator.validateNriPostalCode(
                  val,
                  country: effectiveCountry,
                  state: effectiveState,
                  city: effectiveCity,
                );
                if (nriErr != null) return nriErr;
              } else if (identical(controller, _currPinCodeController) && _selectedCurrentAddressType == 'Other State') {
                final effectiveState = _selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : _selectedCurrState;
                final effectiveCity = _selectedCurrCity == 'Others' ? _manualCurrCityController.text.trim() : _selectedCurrCity;
                final pinErr = PostalCodeValidator.validateIndianPin(
                  val,
                  state: effectiveState,
                  city: effectiveCity,
                );
                if (pinErr != null) return pinErr;
              } else {
                if (!RegExp(r'^[0-9]+$').hasMatch(val)) return 'Only numbers allowed';
                if (label.toLowerCase().contains('pin code') && val.length != 6) return 'Pin Code must be 6 digits';
                if (int.tryParse(val) == 0 || RegExp(r'^(\d)\1{5}$').hasMatch(val)) return 'Invalid PIN code';
                final bool isTamilNaduPin = identical(controller, _pinCodeController) ||
                    (identical(controller, _currPinCodeController) && _selectedCurrentAddressType == 'Tamil Nadu');
                if (isTamilNaduPin && !val.startsWith('6')) {
                  return 'Tamil Nadu PIN code must start with 6';
                }
              }
            }
            return (label.contains('*') && val.isEmpty) ? 'Required' : null;
          }),
          decoration: InputDecoration(
            fillColor: Colors.white, filled: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: mediumBrown)),
            counterText: "",
            errorMaxLines: 3,
          ),
        ),
      ],
    );
  }

  Widget _buildIntlPhoneField(String label, TextEditingController controller, bool isMobile, {Key? fieldKey, String? Function(String?)? validator}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label, fontSize: 14),
        const SizedBox(height: 8),
        CustomPhoneField(
          fieldKey: fieldKey,
          label: '',
          controller: controller,
          initialCountryCode: _phoneCountryCode,
          onCountryChanged: (c) {
            setState(() {
              _phoneCountryCode = c.code;
              controller.clear();
              if (_whatsappSameAsPhone) {
                _whatsappCountryCode = c.code;
                _whatsappController.clear();
              }
            });
          },
          validator: (v) => validator?.call(controller.text),
        ),
      ],
    );
  }

  Widget _buildDropdownField(String label, List<String> options, bool isMobile, {String? value, ValueChanged<String?>? onChanged, String? Function(String?)? validator}) {
    bool hasAsterisk = label.contains('*');
    String baseLabel = label.replaceAll('*', '').trim();
    String translatedLabel = baseLabel;
    
    final loc = AppLocalizations.of(context);
    if (loc != null) {
      if (baseLabel == 'Relationship') translatedLabel = loc.relationshipHeader ?? baseLabel;
      else if (baseLabel == 'Gender') translatedLabel = loc.genderHeader ?? baseLabel;
      else if (baseLabel == 'Blood Group') translatedLabel = loc.bloodGroupLabel ?? baseLabel;
      else if (baseLabel == 'Married') translatedLabel = loc.marriedStatusLabel ?? baseLabel;
      else if (baseLabel == 'Kulam') translatedLabel = loc.kulamLabel ?? baseLabel;
      else if (baseLabel == 'Education') translatedLabel = loc.educationLabel ?? baseLabel;
      else if (baseLabel == 'Profession') translatedLabel = loc.professionLabel ?? baseLabel;
      else if (baseLabel == 'District') translatedLabel = loc.districtHeader ?? baseLabel;
      else if (baseLabel == 'Taluk') translatedLabel = loc.talukHeader ?? baseLabel;
      else if (baseLabel == 'Panchayat') translatedLabel = loc.panchayatHeader ?? baseLabel;
      else if (baseLabel == 'Village' || baseLabel == 'Village Name') translatedLabel = loc.villageUpperHeader ?? loc.villageLabel ?? baseLabel;
      else if (baseLabel == 'State') translatedLabel = loc.stateLabel ?? baseLabel;
      else if (baseLabel == 'Country') translatedLabel = loc.countryLabel ?? baseLabel;
      else if (baseLabel == 'City') translatedLabel = loc.cityVillageLabel ?? baseLabel;
    }

    String finalLabel = hasAsterisk ? '$translatedLabel *' : translatedLabel;

    return CustomDropdownSearch(
      label: finalLabel,
      dropdownItems: options,
      value: value,
      onChanged: onChanged,
      requiredMark: label.contains('*'),
      validator: validator ?? ((v) => (label.contains('*') && (v == null || v.isEmpty)) ? 'Required' : null),
    );
  }

  Widget _buildDatePickerField(String label, TextEditingController controller, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label, fontSize: 14),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: true,
          onTap: () async {
            final picked = await showDatePicker(context: context, initialDate: DateTime.now(), firstDate: DateTime(1900), lastDate: DateTime.now());
            if (picked != null) {
              setState(() => controller.text = "${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}");
              if (controller == _dobController) {
                if (_selectedMarried == 'Yes') _checkMarriedAgeValidation('Yes');
                _checkChildAgeValidation();
              }
            }
          },
          decoration: InputDecoration(
            fillColor: Colors.white, filled: true,
            suffixIcon: const Icon(Icons.calendar_today, size: 18),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor)),
          ),
        ),
      ],
    );
  }

  Widget _buildGenderSelector(bool isMobile) {
    bool isGenderLocked = ['Wife', 'Daughter', 'Mother', 'Grand Mother', 'Daughter-in-law', 'Sister', 'Husband', 'Son', 'Father', 'Grand Father', 'Son-in-law', 'Brother'].contains(_selectedRelationship);
    
    void handleGenderChange(String? v) {
      if (isGenderLocked && v != _selectedGender) {
        showStatusDialog(
          context,
          title: 'Gender Auto-set',
          message: 'Gender is automatically set to $_selectedGender for relationship "$_selectedRelationship".',
          type: DialogType.info,
        );
      } else {
        setState(() => _selectedGender = v);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText('Gender *', fontSize: 14),
        AbsorbPointer(
          absorbing: isGenderLocked,
          child: Opacity(
            opacity: isGenderLocked ? 0.65 : 1.0,
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Radio<String>(value: 'Male', groupValue: _selectedGender, onChanged: handleGenderChange, activeColor: primaryBrown, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, visualDensity: const VisualDensity(horizontal: -4, vertical: -4)),
                    ),
                    const SizedBox(width: 6),
                    const Text('Male'),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Radio<String>(value: 'Female', groupValue: _selectedGender, onChanged: handleGenderChange, activeColor: primaryBrown, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, visualDensity: const VisualDensity(horizontal: -4, vertical: -4)),
                    ),
                    const SizedBox(width: 6),
                    const Text('Female'),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Radio<String>(value: 'Other', groupValue: _selectedGender, onChanged: handleGenderChange, activeColor: primaryBrown, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, visualDensity: const VisualDensity(horizontal: -4, vertical: -4)),
                    ),
                    const SizedBox(width: 6),
                    const Text('Other'),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildEmailField(bool isMobile) {
    return _buildInputField(
      'Email',
      _emailController,
      isMobile,
      keyboardType: TextInputType.emailAddress,
      maxLength: 254,
      fieldKey: _emailFieldKey,
      validator: (v) {
        final val = (v ?? '').trim();
        if (val.isEmpty) return null;
        if (val.contains(RegExp(r'[A-Z]'))) return 'Email must be in lowercase only';
        if (!RegExp(r'^[\w\.\-\+]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(val)) {
          return 'Please enter a valid email address';
        }
        if (_emailExists) return 'Email already registered';
        return null;
      },
    );
  }

  Widget _buildWhatsAppField(bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildLabelText('WhatsApp Number *', fontSize: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(value: _whatsappSameAsPhone, onChanged: (v) => setState(() {
                    _whatsappSameAsPhone = v!;
                    if (v) {
                      _whatsappController.text = _phoneController.text;
                      _whatsappCountryCode = _phoneCountryCode;
                    }
                  }), materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, visualDensity: const VisualDensity(horizontal: -4, vertical: -4)),
                ),
                const SizedBox(width: 6),
                Text(AppLocalizations.of(context)?.sameAsPhone ?? 'Same as Phone', style: const TextStyle(fontSize: 10)),
              ],
            ),
          ],
        ),
        CustomPhoneField(
          label: '',
          controller: _whatsappController,
          initialCountryCode: _whatsappCountryCode,
          readOnly: _whatsappSameAsPhone,
          onCountryChanged: (c) {
            setState(() {
              _whatsappCountryCode = c.code;
              _whatsappController.clear();
            });
          },
          validator: (value) {
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildTextArea(String label, TextEditingController controller, bool isMobile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label, fontSize: 14),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: 3,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) {
            final val = (value ?? '').trim();
            if (label.contains('*') && val.isEmpty) return 'Required';
            if (label.contains('Full Address') && val.isNotEmpty) {
              if (val.length < 4) return 'Address is too short';
              if (RegExp(r'^[^a-zA-Z0-9]+$').hasMatch(val)) return 'Please enter a valid address';
              if (!RegExp(r'[a-zA-Z]').hasMatch(val)) return 'Must contain at least one letter';
            }
            return null;
          },
          decoration: InputDecoration(
            fillColor: Colors.white, filled: true,
            contentPadding: const EdgeInsets.all(12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor)),
          ),
        ),
      ],
    );
  }

  Widget _buildRadioField(String label, List<String> options, bool isMobile, {String? value, ValueChanged<String?>? onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label, fontSize: 14),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: options.map((o) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Radio<String>(value: o, groupValue: value, onChanged: onChanged, activeColor: primaryBrown, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, visualDensity: const VisualDensity(horizontal: -4, vertical: -4)),
              ),
              const SizedBox(width: 6),
              Builder(
                builder: (context) {
                  String display = o;
                  final loc = AppLocalizations.of(context);
                  if (loc != null) {
                    if (o == 'Male') display = loc.maleLabel ?? o;
                    else if (o == 'Female') display = loc.femaleLabel ?? o;
                    else if (o == 'Other') display = loc.otherLabel ?? o;
                    else if (o == 'Yes') display = loc.yesLabel ?? o;
                    else if (o == 'No') display = loc.noLabel ?? o;
                    else if (o == 'Alive') display = loc.aliveLabel ?? o;
                    else if (o == 'Dead') display = loc.deadLabel ?? o;
                    else if (o == 'Tamil Nadu') display = loc.tamilNaduLabel ?? o;
                    else if (o == 'Other State') display = loc.otherStateLabel ?? o;
                    else if (o == 'NRI') display = loc.nriLabel ?? o;
                  }
                  return Text(display);
                }
              ),
            ],
          )).toList(),
        ),
      ],
    );
  }

  Widget _buildSameAsNativeControl() {
    return Opacity(
      opacity: (_isNativeAddressComplete || _currSameAsNative) ? 1.0 : 0.45,
      child: InkWell(
        onTap: () {
          if (!_isNativeAddressComplete && !_currSameAsNative) {
            showStatusDialog(
              context,
              title: 'Native Address Required',
              message: 'Please complete all Native Address fields before selecting Same as Native.',
              type: DialogType.warning,
            );
            return;
          }
          final nextVal = !_currSameAsNative;
          setState(() => _currSameAsNative = nextVal);
          if (nextVal) _copyNativeToCurrent();
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: _currSameAsNative ? mediumBrown : Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
            color: _currSameAsNative ? mediumBrown.withOpacity(0.06) : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: _currSameAsNative,
                  activeColor: mediumBrown,
                  onChanged: (v) {
                    if (!_isNativeAddressComplete && !_currSameAsNative) {
                      showStatusDialog(
                        context,
                        title: 'Native Address Required',
                        message: 'Please complete all Native Address fields before selecting Same as Native.',
                        type: DialogType.warning,
                      );
                      return;
                    }
                    final nextVal = v ?? false;
                    setState(() => _currSameAsNative = nextVal);
                    if (nextVal) _copyNativeToCurrent();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Text('Same as Native', style: TextStyle(color: mediumBrown, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFileUploadField(String label, String type) {
    XFile? file;
    if (type == 'member_image') file = _memberImage;
    if (type == 'community_cert') file = _communityCert;

    Widget? previewWidget;
    if (file != null) {
      String fileName = file.name;
      bool isPdf = fileName.toLowerCase().endsWith('.pdf');
      if (isPdf) {
        previewWidget = Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            borderRadius: BorderRadius.circular(6),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.picture_as_pdf, color: Colors.red, size: 24),
        );
      } else {
        if (kIsWeb) {
          previewWidget = FutureBuilder<Uint8List>(
            future: file.readAsBytes(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image.memory(
                    snapshot.data!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => Icon(Icons.image, size: 28, color: mediumBrown),
                  ),
                );
              }
              return SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.image, size: 28, color: mediumBrown),
              );
            },
          );
        } else {
          previewWidget = ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.file(File(file.path), width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (c,e,s) => Icon(Icons.image, size: 28, color: mediumBrown)));
        }
      }
    }

    final bool isPassport = type == 'member_image';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label, fontSize: 12),
        const SizedBox(height: 8),
        Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(border: Border.all(color: borderColor), borderRadius: BorderRadius.circular(10), color: Colors.white),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _handleFamilyMemberFileTap(type, isPassport),
                  borderRadius: BorderRadius.circular(6),
                  child: Row(
                    children: [
                      if (previewWidget != null) ...[
                        previewWidget,
                        const SizedBox(width: 12),
                      ] else ...[
                        Icon(Icons.upload_file, size: 18, color: mediumBrown),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          file?.name ?? AppLocalizations.of(context)?.chooseFile ?? 'Choose file...',
                          style: TextStyle(
                            fontSize: 12,
                            color: file != null ? Colors.black87 : Colors.grey,
                            fontWeight: file != null ? FontWeight.w500 : FontWeight.normal,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (file != null) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Preview',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _previewSelectedFile(file!),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFC5A028).withOpacity(0.5)),
                      ),
                      child: Icon(Icons.visibility_outlined, color: mediumBrown, size: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Download',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _downloadSelectedFile(file!),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Icon(Icons.download_outlined, color: Colors.green.shade700, size: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Remove',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      setState(() {
                        if (type == 'member_image') _memberImage = null;
                        if (type == 'community_cert') _communityCert = null;
                      });
                    },
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: const Icon(Icons.close, color: Colors.red, size: 16),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _getMimeType(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    return 'application/octet-stream';
  }

  Future<void> _downloadSelectedFile(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      final mimeType = _getMimeType(file.name);
      if (kIsWeb) {
        downloadFileBytes(bytes, file.name, mimeType: mimeType);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Downloaded ${file.name}')),
          );
        }
      } else {
        final savePath = await fp_pkg.FilePicker.saveFile(
          dialogTitle: 'Save Document',
          fileName: file.name,
          bytes: bytes,
        );
        if (savePath != null && savePath.isNotEmpty) {
          if (!Platform.isAndroid && !Platform.isIOS && !savePath.startsWith('content://')) {
            await File(savePath).writeAsBytes(bytes);
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Saved ${file.name} to device')),
            );
          }
        }
      }
    } catch (_) {
      if (mounted) {
        showStatusDialog(
          context,
          title: 'Download Error',
          message: 'Could not download document.',
          type: DialogType.error,
        );
      }
    }
  }

  Future<void> _previewSelectedFile(XFile file) async {
    try {
      final bytes = await file.readAsBytes();
      final isPdf = file.name.toLowerCase().endsWith('.pdf');
      final sizeLabel = bytes.length >= 1024 * 1024
          ? '${(bytes.length / (1024 * 1024)).toStringAsFixed(2)} MB'
          : '${(bytes.length / 1024).toStringAsFixed(1)} KB';
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640, maxHeight: 640),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        isPdf ? Icons.picture_as_pdf : Icons.image_outlined,
                        color: isPdf ? Colors.red : const Color(0xFFC5A028),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          file.name,
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: mediumBrown),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.grey),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  if (isPdf)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.picture_as_pdf, size: 64, color: Colors.red),
                          const SizedBox(height: 12),
                          Text(
                            file.name,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text('PDF Document • $sizeLabel', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                          if (kIsWeb) ...[
                            const SizedBox(height: 18),
                            ElevatedButton.icon(
                              onPressed: () => openFileBytesInNewTab(bytes, mimeType: 'application/pdf'),
                              icon: const Icon(Icons.open_in_new, size: 18),
                              label: const Text('Open PDF'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: mediumBrown,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: InteractiveViewer(
                            child: Image.memory(bytes, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _downloadSelectedFile(file),
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: const Text('Download'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: mediumBrown,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        showStatusDialog(
          context,
          title: 'Preview Error',
          message: 'Could not preview document.',
          type: DialogType.error,
        );
      }
    }
  }

  Future<void> _handleFamilyMemberFileTap(String type, bool isPassport) async {
    if (isPassport) {
      final isTamil = Localizations.localeOf(context).languageCode == 'ta';
      await showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) {
          return Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 380,
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.15),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const SizedBox(width: 24),
                          Text(
                            isTamil ? 'புகைப்படம் தேர்வு செய்க' : 'Select Photo Source',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF33201C)),
                          ),
                          InkWell(
                            onTap: () => Navigator.pop(ctx),
                            borderRadius: BorderRadius.circular(16),
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(Icons.close, size: 20, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        tileColor: Colors.grey.shade50,
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFC49A3C).withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt, color: Color(0xFFC49A3C)),
                        ),
                        title: Text(
                          isTamil ? 'கேமரா (Camera)' : 'Camera',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: Text(
                          isTamil ? 'நேரடியாக படம் எடுக்க' : 'Take a photo directly',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                        onTap: () async {
                          Navigator.pop(ctx);
                          if (kIsWeb) {
                            final captured = await CameraCaptureDialog.show(
                              context,
                              title: isTamil ? 'புகைப்படம் எடுக்க' : 'Take Photo',
                            );
                            if (captured != null && mounted) {
                              final length = await captured.length();
                              if (length > 2 * 1024 * 1024) {
                                if (mounted) {
                                  showStatusDialog(
                                    context,
                                    title: 'Validation Error',
                                    message: 'File size exceeds the allowed limit of 2 MB.',
                                    type: DialogType.error,
                                  );
                                }
                                return;
                              }
                              setState(() => _memberImage = captured);
                            }
                          } else {
                            try {
                              final picker = img_picker.ImagePicker();
                              final picked = await picker.pickImage(
                                source: img_picker.ImageSource.camera,
                                imageQuality: 85,
                                maxWidth: 1600,
                                maxHeight: 1600,
                              );
                              if (picked != null) {
                                final length = await picked.length();
                                if (length > 2 * 1024 * 1024) {
                                  if (mounted) {
                                    showStatusDialog(
                                      context,
                                      title: 'Validation Error',
                                      message: 'File size exceeds the allowed limit of 2 MB.',
                                      type: DialogType.error,
                                    );
                                  }
                                  return;
                                }
                                if (mounted) {
                                  setState(() => _memberImage = picked);
                                }
                              }
                            } catch (e) {
                              debugPrint('Error capturing photo from camera: $e');
                            }
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        tileColor: Colors.grey.shade50,
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF651F10).withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.photo_library, color: Color(0xFF651F10)),
                        ),
                        title: Text(
                          isTamil ? 'கேலரி / கோப்புகள் (Gallery / Files)' : 'Gallery / Files',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: Text(
                          isTamil ? 'சேமிக்கப்பட்ட படத்தை தேர்வு செய்ய' : 'Choose existing photo',
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          _pickFamilyMemberFile(type, isPassport);
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
    } else {
      await _pickFamilyMemberFile(type, isPassport);
    }
  }

  Future<void> _pickFamilyMemberFile(String type, bool isPassport) async {
    final allowedExtensions = isPassport ? ['jpg', 'jpeg', 'png', 'webp'] : ['jpg', 'jpeg', 'png', 'pdf'];
    final result = await fp_pkg.FilePicker.pickFiles(
      type: fp_pkg.FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: kIsWeb,
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.single;
      final ext = (file.extension ?? file.name.split('.').last).toLowerCase();
      if (!allowedExtensions.contains(ext)) {
        if (mounted) {
          showStatusDialog(
            context,
            title: 'Validation Error',
            message: isPassport
                ? 'Only image files (JPG, JPEG, PNG, WEBP) are allowed for Passport Photo.'
                : 'Only JPG, JPEG, PNG, and PDF document formats are supported.',
            type: DialogType.error,
          );
        }
        return;
      }
      if (file.size > 2 * 1024 * 1024) {
        if (mounted) {
          showStatusDialog(
            context,
            title: 'Validation Error',
            message: 'File size exceeds the allowed limit of 2 MB.',
            type: DialogType.error,
          );
        }
        return;
      }
      setState(() {
        final xfile = kIsWeb
            ? (file.path != null ? XFile(file.path!, name: file.name) : XFile.fromData(file.bytes!, name: file.name))
            : XFile(file.path!, name: file.name);
        if (type == 'member_image') _memberImage = xfile;
        if (type == 'community_cert') _communityCert = xfile;
      });
    }
  }

  Widget _buildAgreement() {
    return Row(
      children: [
        Checkbox(value: _isAgreed, onChanged: (v) => setState(() => _isAgreed = v!)),
        Expanded(child: Text(AppLocalizations.of(context)?.confirmDetailsCorrect ?? 'I confirm that the above details are correct.', style: const TextStyle(fontSize: 13))),
      ],
    );
  }

  Widget _buildSubmitButton() {
    return Center(
      child: SizedBox(
        height: 50,
        child: ElevatedButton(
          onPressed: (_isSaving || !_isAgreed) ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: mediumBrown, 
            foregroundColor: Colors.white, 
            padding: const EdgeInsets.symmetric(horizontal: 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
          ),
          child: _isSaving ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5)) : Text(AppLocalizations.of(context)?.addFamilyMember?.toUpperCase() ?? 'ADD FAMILY MEMBER', style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  void scrollToFirstError() {
    BuildContext? firstErrorCtx;
    void findError(Element element) {
      if (firstErrorCtx != null) return;
      if (element is StatefulElement && element.state is FormFieldState) {
        final fieldState = element.state as FormFieldState;
        if (fieldState.hasError) {
          firstErrorCtx = element;
          return;
        }
      }
      element.visitChildren(findError);
    }

    final formCtx = _formKey.currentContext;
    if (formCtx is Element) {
      formCtx.visitChildren(findError);
    }

    if (firstErrorCtx != null) {
      Scrollable.ensureVisible(
        firstErrorCtx!,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
        alignment: 0.2,
      );
    } else if (_scrollController.hasClients) {
      _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  bool validateEmbeddedForm() {
    if (!_formKey.currentState!.validate() || _phoneExists || _emailExists) {
      _emailFieldKey.currentState?.validate();
      scrollToFirstError();
      return false;
    }
    if (_dobController.text.isNotEmpty) {
      try {
        DateTime? dob;
        final parts = _dobController.text.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            dob = DateTime.parse(_dobController.text);
          } else if (parts[2].length == 4) {
            dob = DateTime.parse("${parts[2]}-${parts[1]}-${parts[0]}");
          }
        }
        if (dob != null) {
          int age = DateTime.now().year - dob.year;
          if (DateTime.now().month < dob.month || (DateTime.now().month == dob.month && DateTime.now().day < dob.day)) {
            age--;
          }
          if (age < 18) {
            showStatusDialog(context, title: 'Validation Error', message: 'Wife must be at least 18 years old.', type: DialogType.error);
            return false;
          }
        }
      } catch (_) {}
    }
    if (_memberImage == null) {
      showStatusDialog(context, title: 'Missing Documents', message: 'Please upload Wife\'s passport size photo.', type: DialogType.warning);
      return false;
    }
    return true;
  }

  Future<http.MultipartRequest> _buildMultipartRequest({String? overrideFamilyId, String? overrideRelationship}) async {
    final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.register));

    request.fields['name'] = _nameController.text;
    request.fields['phone'] = _phoneController.text;
    request.fields['whatsapp'] = _whatsappController.text;

    final phoneCountry = countries.firstWhere((c) => c.code == _phoneCountryCode, orElse: () => countries.firstWhere((c) => c.code == 'IN'));
    request.fields['mobile_country_code'] = '+${phoneCountry.dialCode}';

    final whatsappCountry = countries.firstWhere((c) => c.code == _whatsappCountryCode, orElse: () => countries.firstWhere((c) => c.code == 'IN'));
    request.fields['whatsapp_country_code'] = '+${whatsappCountry.dialCode}';

    request.fields['dob'] = _dobController.text.contains('-') ? _dobController.text.split('-').reversed.join('-') : _dobController.text;
    request.fields['gender'] = _selectedGender ?? '';
    request.fields['blood_group'] = _selectedBloodGroup ?? '';
    request.fields['email'] = _emailController.text;
    request.fields['married'] = _selectedMarried ?? '';
    request.fields['valuvu'] = _valuvuController.text;
    request.fields['thottam'] = _thottamController.text;
    request.fields['kulam'] = _selectedKulam == 'Others'
        ? _customKulamController.text.trim()
        : (_selectedKulam ?? 'Poondurai Kaadai');
    request.fields['education'] = _selectedEducation == 'Others' ? _educationController.text : (_selectedEducation ?? '');
    request.fields['profession'] = _selectedProfession == 'Others' ? _professionController.text : (_selectedProfession ?? '');

    if (overrideRelationship != null) {
      request.fields['relationship'] = overrideRelationship;
    } else {
      final rawRel = _selectedRelationship == 'Other' ? _otherRelationshipController.text.trim() : (_selectedRelationship ?? '');
      request.fields['relationship'] = _selectedRelationship == 'Other' ? rawRel : (_mapRelationshipToFamilyHead(rawRel) ?? rawRel);
    }

    if (overrideFamilyId != null) {
      request.fields['family_id'] = overrideFamilyId;
    } else {
      final existId = widget.parentData['Existfamilyid'] ?? widget.parentData['existfamilyid'];
      final fmId = widget.parentData['Familymembershipid'] ?? widget.parentData['familymembershipid'];
      request.fields['family_id'] = (existId != null && existId.toString().trim().isNotEmpty)
          ? existId.toString().trim()
          : (fmId?.toString().trim() ?? '');
    }

    if (_selectedRelationship == 'Daughter' && _selectedMarried == 'Yes') {
      request.fields['husband_name'] = _husbandNameController.text;
      request.fields['husband_dob'] = _husbandDobController.text;
      request.fields['husband_mobile'] = _husbandMobileController.text;
      request.fields['husband_kulam'] = _selectedHusbandKulam == 'Others' ? _customHusbandKulamController.text.trim() : (_selectedHusbandKulam ?? '');
    }

    request.fields['state_id'] = '31';
    request.fields['state'] = 'Tamil Nadu';
    request.fields['district'] = _selectedDistrict == 'Others' ? _manualDistrictController.text.trim() : (_selectedDistrict ?? '');
    request.fields['taluk'] = _selectedTaluk == 'Others' ? _manualTalukController.text.trim() : (_selectedTaluk ?? '');
    request.fields['panchayat'] = _selectedPanchayat == 'Others' ? _manualPanchayatController.text.trim() : (_selectedPanchayat ?? '');
    request.fields['village'] = _selectedVillage == 'Others' ? _manualVillageController.text.trim() : (_selectedVillage ?? '');
    String fullStreet = _streetController.text.trim();
    String doorNo = '';
    String streetName = fullStreet;
    if (fullStreet.contains(',')) {
      int commaIndex = fullStreet.indexOf(',');
      doorNo = fullStreet.substring(0, commaIndex).trim();
      streetName = fullStreet.substring(commaIndex + 1).trim();
    }
    request.fields['street'] = streetName;
    request.fields['door_no'] = doorNo;
    request.fields['pincode'] = _pinCodeController.text;

    request.fields['cur_address_type'] = _selectedCurrentAddressType == 'Tamil Nadu' ? 'TamilNadu' : (_selectedCurrentAddressType == 'Other State' ? 'OtherState' : 'NRI');
    request.fields['cur_state'] = _selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : (_selectedCurrState ?? '');
    request.fields['cur_district'] = _selectedCurrentAddressType == 'Other State'
        ? (_selectedCurrCity == 'Others' ? _manualCurrCityController.text.trim() : (_selectedCurrCity ?? ''))
        : (_selectedCurrDistrict == 'Others' ? _manualCurrDistrictController.text.trim() : (_selectedCurrDistrict ?? ''));
    request.fields['cur_taluk'] = _selectedCurrTaluk == 'Others' ? _manualCurrTalukController.text.trim() : (_selectedCurrTaluk ?? '');
    request.fields['cur_panchayat'] = _selectedCurrPanchayat == 'Others' ? _manualCurrPanchayatController.text.trim() : (_selectedCurrPanchayat ?? '');
    request.fields['cur_village'] = _selectedCurrVillage == 'Others' ? _manualCurrVillageController.text.trim() : (_selectedCurrVillage ?? '');

    String fullCurStreet = _currStreetController.text.trim();
    String curDoorNo = '';
    String curStreetName = fullCurStreet;
    if (fullCurStreet.contains(',')) {
      int commaIndex = fullCurStreet.indexOf(',');
      curDoorNo = fullCurStreet.substring(0, commaIndex).trim();
      curStreetName = fullCurStreet.substring(commaIndex + 1).trim();
    }
    request.fields['cur_street'] = curStreetName;
    request.fields['cur_door_no'] = curDoorNo;
    request.fields['cur_pincode'] = _currPinCodeController.text;
    request.fields['cur_state'] = _selectedCurrentAddressType == 'Tamil Nadu'
        ? 'Tamil Nadu'
        : (_selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : (_selectedCurrState ?? ''));
    request.fields['nri_country'] = _selectedCountry == 'Others' ? _manualCountryController.text.trim() : (_selectedCountry ?? '');
    request.fields['nri_state'] = _selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : (_selectedCurrState ?? '');
    request.fields['nri_city'] = _selectedCurrCity == 'Others' ? _manualCurrCityController.text.trim() : (_selectedCurrCity ?? '');
    request.fields['nri_zip'] = _currPinCodeController.text;
    request.fields['nri_full_address'] = _currFullAddressController.text;
    request.fields['submitter_role'] = widget.submitterRole.toString();
    final actor = await SessionManager.getCurrentActor();
    if (actor.userId != null) {
      request.fields['actor_id'] = actor.userId.toString();
    }
    if (actor.userName != null && actor.userName!.trim().isNotEmpty) {
      request.fields['actor_name'] = actor.userName!.trim();
    }
    request.fields['actor_role'] = (actor.userRole ?? widget.submitterRole).toString();

    Future<http.MultipartFile> toMultipart(XFile file, String field) async {
      if (kIsWeb) return http.MultipartFile.fromBytes(field, await file.readAsBytes(), filename: file.name);
      return http.MultipartFile.fromPath(field, file.path);
    }

    request.files.add(await toMultipart(_memberImage!, 'member_image'));
    if (_communityCert != null) {
      request.files.add(await toMultipart(_communityCert!, 'community_cert'));
    }
    return request;
  }

  Future<String?> submitEmbeddedSpouse(String husbandFamilyId) async {
    try {
      final request = await _buildMultipartRequest(
        overrideFamilyId: husbandFamilyId,
        overrideRelationship: 'Wife',
      );
      final response = await http.Response.fromStream(await request.send());
      if (response.statusCode == 200) {
        return null;
      }
      String errorMsg = 'Failed to add Wife details';
      try {
        final errorData = jsonDecode(response.body);
        errorMsg = errorData['detail'] ?? errorMsg;
      } catch (_) {}
      return errorMsg;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> _submit() async {
    final emailText = _emailController.text.trim();
    if (emailText.isNotEmpty) {
      await _checkEmailExistence(emailText);
    }
    if (!_formKey.currentState!.validate() || _phoneExists || _emailExists || _isUsingHeadPhone) {
      _phoneFieldKey.currentState?.validate();
      _emailFieldKey.currentState?.validate();
      scrollToFirstError();
      return;
    }
    if ((_selectedRelationship == 'Son' || _selectedRelationship == 'Daughter') && _dobController.text.isNotEmpty) {
      try {
        DateTime? dob;
        final parts = _dobController.text.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            dob = DateTime.parse(_dobController.text);
          } else if (parts[2].length == 4) {
            dob = DateTime.parse("${parts[2]}-${parts[1]}-${parts[0]}");
          }
        }
        if (dob != null) {
          final now = DateTime.now();
          final threeMonthsAgo = DateTime(now.year, now.month - 3, now.day);
          if (dob.isAfter(threeMonthsAgo)) {
            showStatusDialog(context, title: 'Validation Error', message: 'A Son or Daughter must be at least 3 months old to be added.', type: DialogType.error);
            return;
          }
        }
      } catch (e) {}
    }

    if (_selectedMarried == 'Yes' && _dobController.text.isNotEmpty) {
      try {
        DateTime? dob;
        final parts = _dobController.text.split('-');
        if (parts.length == 3) {
          if (parts[0].length == 4) {
            dob = DateTime.parse(_dobController.text);
          } else if (parts[2].length == 4) {
            dob = DateTime.parse("${parts[2]}-${parts[1]}-${parts[0]}");
          }
        }
        if (dob != null) {
          int age = DateTime.now().year - dob.year;
          if (DateTime.now().month < dob.month || (DateTime.now().month == dob.month && DateTime.now().day < dob.day)) {
            age--;
          }
          if (age < 18) {
            showStatusDialog(context, title: 'Validation Error', message: 'Person must be at least 18 years old to be marked as married.', type: DialogType.error);
            return;
          }
        }
      } catch (e) {
        // Ignore parse error
      }
    }

    // Relative age / generation check against Family Head DOB
    final headDobStr = (widget.parentData['Dob'] ?? widget.parentData['dob'] ?? '').toString().trim();
    if (_dobController.text.isNotEmpty && headDobStr.isNotEmpty && _selectedRelationship != null) {
      int? parseAge(String s) {
        final parts = s.split('-');
        DateTime? dt;
        if (parts.length == 3) {
          if (parts[0].length == 4) dt = DateTime.tryParse(s);
          else if (parts[2].length == 4) dt = DateTime.tryParse("${parts[2]}-${parts[1]}-${parts[0]}");
        }
        if (dt == null) return null;
        int a = DateTime.now().year - dt.year;
        if (DateTime.now().month < dt.month || (DateTime.now().month == dt.month && DateTime.now().day < dt.day)) a--;
        return a;
      }

      final memberAge = parseAge(_dobController.text);
      final headAge = parseAge(headDobStr);
      if (memberAge != null && headAge != null) {
        final rel = _selectedRelationship!.trim();
        if ((rel == 'Father' || rel == 'Mother') && memberAge < headAge + 15) {
          showStatusDialog(context, title: 'Validation Error', message: '$rel must be at least 15 years older than the Family Head (Age $headAge).', type: DialogType.error);
          return;
        }
        if ((rel == 'Grand Father' || rel == 'Grand Mother') && memberAge < headAge + 30) {
          showStatusDialog(context, title: 'Validation Error', message: '$rel must be at least 30 years older than the Family Head (Age $headAge).', type: DialogType.error);
          return;
        }
        if ((rel == 'Son' || rel == 'Daughter') && memberAge > headAge - 15) {
          showStatusDialog(context, title: 'Validation Error', message: '$rel must be at least 15 years younger than the Family Head (Age $headAge).', type: DialogType.error);
          return;
        }
      }
    }

    if (_memberImage == null) {
      showStatusDialog(context, title: 'Missing Documents', message: 'Please upload all required documents.', type: DialogType.warning);
      return;
    }

    if (_showEmbeddedWifeForm) {
      final wifeValid = _wifeFormKey.currentState?.validateEmbeddedForm() ?? false;
      if (!wifeValid) return;
    }

    setState(() => _isSaving = true);
    try {
      final request = await _buildMultipartRequest();

      final response = await http.Response.fromStream(await request.send());
      if (response.statusCode == 200) {
        if (_showEmbeddedWifeForm) {
          String newHusbandFmid = '';
          try {
            final respData = jsonDecode(response.body);
            newHusbandFmid = (respData['member_id'] ?? '').toString().trim();
          } catch (_) {}

          if (newHusbandFmid.isNotEmpty) {
            final wifeErr = await _wifeFormKey.currentState?.submitEmbeddedSpouse(newHusbandFmid);
            if (mounted) {
              if (wifeErr != null) {
                showStatusDialog(
                  context,
                  title: 'Partial Success',
                  message: '$_selectedRelationship was added (ID: $newHusbandFmid), but adding Wife failed: $wifeErr',
                  type: DialogType.warning,
                ).then((_) {
                  if (mounted) Navigator.pop(context, true);
                });
              } else {
                String successMsg = widget.submitterRole != 3
                    ? '$_selectedRelationship and Wife added and verified successfully.'
                    : '$_selectedRelationship and Wife added successfully and sent for approval.';
                showStatusDialog(context, title: 'Success', message: successMsg, type: DialogType.success).then((_) {
                  if (mounted) Navigator.pop(context, true);
                });
              }
            }
            return;
          }
        }
        if (mounted) {
           String successMsg = widget.submitterRole != 3 
              ? 'Family member added and verified successfully.' 
              : 'Family member added successfully and sent for approval.';
           showStatusDialog(context, title: 'Success', message: successMsg, type: DialogType.success).then((_) {
             if (mounted) Navigator.pop(context, true);
           });
        }
      } else {
         String errorMsg = 'Failed to add member';
         try {
           final errorData = jsonDecode(response.body);
           errorMsg = errorData['detail'] ?? errorMsg;
         } catch (_) {}
         
         if (errorMsg.contains('Phone number')) {
           setState(() => _phoneExists = true);
           _phoneFieldKey.currentState?.validate();
         } else if (errorMsg.toLowerCase().contains('email')) {
           setState(() => _emailExists = true);
           _emailFieldKey.currentState?.validate();
           scrollToFirstError();
         } else {
           final lower = errorMsg.toLowerCase();
           final isRelErr = lower.contains('spouse') ||
               lower.contains('wife') ||
               lower.contains('husband') ||
               lower.contains('father') ||
               lower.contains('mother') ||
               lower.contains('relationship');
           if (isRelErr) {
             setState(() => _relationshipServerError = errorMsg);
             WidgetsBinding.instance.addPostFrameCallback((_) {
               _formKey.currentState?.validate();
             });
           }
           if (mounted) {
             showStatusDialog(
               context,
               title: 'Error',
               message: errorMsg,
               type: DialogType.error,
               onOk: isRelErr
                   ? () {
                       if (_scrollController.hasClients) {
                         _scrollController.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                       }
                     }
                   : null,
             );
           }
         }
      }
    } catch (e) {
      if (mounted) {
        // Remove 'Exception: ' prefix if present
        String msg = e.toString().replaceFirst('Exception: ', '');
        showStatusDialog(context, title: 'Error', message: msg, type: DialogType.error);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
  Widget _buildLabelText(String label, {double fontSize = 14}) {
    bool hasAsterisk = label.contains('*');
    String baseLabel = label.replaceAll('*', '').trim();
    String translatedLabel = baseLabel;
    
    final loc = AppLocalizations.of(context);
    if (loc != null) {
      if (baseLabel == 'Relationship' || baseLabel == 'Husband Relationship') translatedLabel = loc.relationshipHeader ?? baseLabel;
      else if (baseLabel == 'Name' || baseLabel == 'Husband Name') translatedLabel = loc.nameHeader ?? baseLabel;
      else if (baseLabel == 'Phone Number' || baseLabel == 'Husband Phone') translatedLabel = loc.phoneNumberLabel ?? baseLabel;
      else if (baseLabel == 'Date Of Birth' || baseLabel == 'Husband Date Of Birth') translatedLabel = loc.dateOfBirthLabel ?? baseLabel;
      else if (baseLabel == 'Gender') translatedLabel = loc.genderHeader ?? baseLabel;
      else if (baseLabel == 'Blood Group') translatedLabel = loc.bloodGroupLabel ?? baseLabel;
      else if (baseLabel == 'Email') translatedLabel = loc.emailLabel ?? baseLabel;
      else if (baseLabel == 'WhatsApp Number') translatedLabel = loc.whatsappNumberLabel ?? baseLabel;
      else if (baseLabel == 'Married') translatedLabel = loc.marriedStatusLabel ?? baseLabel;
      else if (baseLabel == 'Alive Status') translatedLabel = loc.aliveStatusLabel ?? baseLabel;
      else if (baseLabel == 'Valuvu') translatedLabel = loc.valuvuLabel ?? baseLabel;
      else if (baseLabel == 'Thottam') translatedLabel = loc.thottamLabel ?? baseLabel;
      else if (baseLabel == 'Kulam' || baseLabel == 'Husband Kulam') translatedLabel = loc.kulamLabel ?? baseLabel;
      else if (baseLabel == 'Education') translatedLabel = loc.educationLabel ?? baseLabel;
      else if (baseLabel == 'Profession') translatedLabel = loc.professionLabel ?? baseLabel;
      else if (baseLabel == 'District') translatedLabel = loc.districtHeader ?? baseLabel;
      else if (baseLabel == 'Taluk') translatedLabel = loc.talukHeader ?? baseLabel;
      else if (baseLabel == 'Panchayat') translatedLabel = loc.panchayatHeader ?? baseLabel;
      else if (baseLabel == 'Village' || baseLabel == 'Village Name') translatedLabel = loc.villageUpperHeader ?? loc.villageLabel ?? baseLabel;
      else if (baseLabel == 'Enter Village' || baseLabel == 'Enter Village Name') translatedLabel = Localizations.localeOf(context).languageCode == 'ta' ? 'கிராமத்தை உள்ளிடவும்' : baseLabel;
      else if (baseLabel == 'Enter Panchayat') translatedLabel = Localizations.localeOf(context).languageCode == 'ta' ? 'பஞ்சாயத்தை உள்ளிடவும்' : baseLabel;
      else if (baseLabel == 'Door No & Street Name') translatedLabel = loc.streetNameLabel ?? baseLabel;
      else if (baseLabel == 'Pin Code' || baseLabel == 'Zip / Postal Code' || baseLabel == 'Zip/Postal Code') translatedLabel = loc.pincodeLabel ?? baseLabel;
      else if (baseLabel == 'Current Address Type') translatedLabel = loc.currentAddressTypeLabel ?? baseLabel;
      else if (baseLabel == 'State') translatedLabel = loc.stateLabel ?? baseLabel;
      else if (baseLabel == 'Country') translatedLabel = loc.countryLabel ?? baseLabel;
      else if (baseLabel == 'City') translatedLabel = loc.cityVillageLabel ?? baseLabel;
      else if (baseLabel == 'Full Address') translatedLabel = loc.fullAddressLabel ?? baseLabel;
      else if (baseLabel == 'Passport size photo' || baseLabel == 'Passport Photo') translatedLabel = loc.passportPhotoLabel ?? baseLabel;
      else if (baseLabel == 'Community Certificate') translatedLabel = loc.communityCertificateLabel ?? baseLabel;
    }

    if (hasAsterisk) {
      return Text.rich(
        TextSpan(
          text: '$translatedLabel ',
          children: const [
            TextSpan(text: '*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ],
        ),
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: Colors.black87),
      );
    }
    return Text(translatedLabel, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: Colors.black87));
  }
}

