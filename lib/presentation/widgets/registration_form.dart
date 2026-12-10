import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle, FilteringTextInputFormatter;
import 'package:http/http.dart' as http;
import 'package:kaadaisoft/presentation/pages/terms_and_conditions_page.dart';
import 'package:kaadaisoft/presentation/pages/privacy_policy_page.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart' as fp_pkg;
import 'package:image_picker/image_picker.dart' as img_picker;
import 'package:cross_file/cross_file.dart';
import 'custom_dropdown_search.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'custom_dialog.dart';
import 'camera_capture_dialog.dart';
import 'custom_phone_field.dart';
import '../../utils/api_config.dart';
import '../../utils/download_helper.dart';
import '../../services/geo_data_service.dart';
import '../../l10n/app_localizations.dart';

class RegistrationForm extends StatefulWidget {
  final int? submitterRole;
  final bool isPrivilege;
  const RegistrationForm({super.key, this.submitterRole, this.isPrivilege = false});

  @override
  State<RegistrationForm> createState() => _RegistrationFormState();
}

class _RegistrationFormState extends State<RegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  
  // Design Colors
  static const Color primaryBrown = const Color(0xFF2D1B18);
  static const Color mediumBrown = const Color(0xFF3E2723);
  static const Color accentGold = const Color(0xFFC5A028);
  static const Color glassWhite = Color(0xA6FFFFFF);
  static const Color borderColor = const Color(0xFFE0E0E0);

  // Controllers and FocusNodes
  final ScrollController _scrollController = ScrollController();
  final Map<String, FocusNode> _focusNodes = {
    'Name': FocusNode(),
    'Phone Number': FocusNode(),
    'Date Of Birth': FocusNode(),
    'Blood Group': FocusNode(),
    'Email': FocusNode(),
    'WhatsApp Number': FocusNode(),
    'Married': FocusNode(),
    'Valuvu': FocusNode(),
    'Thottam': FocusNode(),
    'Education': FocusNode(),
    'Profession': FocusNode(),
    'Gender': FocusNode(),
    'Address Type': FocusNode(),
    'District': FocusNode(),
    'Taluk': FocusNode(),
    'Panchayat': FocusNode(),
    'Village Name': FocusNode(),
    'Street Name': FocusNode(),
    'Door Number': FocusNode(),
    'Pin Code': FocusNode(),
    'Curr District': FocusNode(),
    'Curr Taluk': FocusNode(),
    'Curr Panchayat': FocusNode(),
    'Curr Village': FocusNode(),
    'Curr Street': FocusNode(),
    'Curr Door': FocusNode(),
    'Curr Pin': FocusNode(),
    'Curr State': FocusNode(),
    'Curr City': FocusNode(),
    'Curr Zip': FocusNode(),
    'Curr Country': FocusNode(),
    'Curr Full Address': FocusNode(),
    'Documents': FocusNode(),
    'Agreement': FocusNode(),
  };

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _dobController = TextEditingController();
  final _valuvuController = TextEditingController();
  final _thottamController = TextEditingController();
  final _educationController = TextEditingController();
  final _professionController = TextEditingController();
  
  // Membership Type State

  late bool _isPrivilege;



  // Professional Details (Doctors & Lawyers Directory)
  bool _isProfilePublished = false;
  String? _publishOption; // 'Yes' or 'No'
  final _specializationController = TextEditingController();
  final _qualificationsController = TextEditingController();
  final _workplaceController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioSummaryController = TextEditingController();
  final _publishCommentsController = TextEditingController();
  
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
  
  // Manual Entry Controllers for "Others"
  final _manualDistrictController = TextEditingController();
  final _manualTalukController = TextEditingController();
  final _manualPanchayatController = TextEditingController();
  final _manualVillageController = TextEditingController();
  
  final _manualCurrDistrictController = TextEditingController();
  final _manualCurrTalukController = TextEditingController();
  final _manualCurrPanchayatController = TextEditingController();
  final _manualCurrVillageController = TextEditingController();
  
  // Selection States
  String _phoneCountryCode = 'IN';
  String _phoneCountryDialCode = '+91';
  String _whatsappCountryCode = 'IN';
  String _whatsappCountryDialCode = '+91';
  String? _selectedGender;
  String? _selectedBloodGroup;
  String? _selectedMarried;
  String? _selectedEducation;
  String? _selectedProfession;
  String? _selectedCurrentAddressType;
  String? _selectedDistrict;
  String? _selectedTaluk;
  String? _selectedPanchayat;
  String? _selectedVillage;
  String? _selectedCountry;
  String? _selectedCurrDistrict;
  String? _selectedCurrTaluk;
  String? _selectedCurrPanchayat;
  String? _selectedCurrVillage;
  String? _selectedCurrState;
  String? _selectedCurrCity;
  final _manualCountryController = TextEditingController();
  final _manualCurrStateController = TextEditingController();
  final _manualCurrCityController = TextEditingController();

  List<String> _withOthers(List<String> items) => [...items.where((e) => e != 'Others'), 'Others'];
  bool _whatsappSameAsPhone = false;
  bool _isAgreed = false;

  // File Uploads
  XFile? _memberImage;
  XFile? _communityCert;

  // Real Database Data for Hierarchical Dropdowns
  List<String> _districts = [];
  List<String> _taluks = [];
  List<String> _panchayats = [];
  List<String> _villages = [];

  List<String> _currDistricts = [];
  List<String> _currTaluks = [];
  List<String> _currPanchayats = [];
  List<String> _currVillages = [];
  
  // JSON Data for Other State & NRI
  List<String> _countryNames = [];
  List<String> _stateNames = [];
  List<String> _cityNames = [];

  final GeoDataService _geoService = GeoDataService();
  
  final GlobalKey<FormFieldState> _phoneFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _whatsappFieldKey = GlobalKey<FormFieldState>();
  final GlobalKey<FormFieldState> _emailFieldKey = GlobalKey<FormFieldState>();

  bool _isLoadingGeoData = false;
  
  bool _isLoadingDistricts = false;
  bool _isLoadingTaluks = false;
  bool _isLoadingPanchayats = false;
  bool _isLoadingVillages = false;
  bool _phoneExists = false;
  bool _whatsappExists = false;
  bool _emailExists = false;
  bool _currSameAsNative = false;

  String? _validateOtherStatePin(String pin, String? state, String? city) {
    final p = pin.trim();
    if (!RegExp(r'^[0-9]+$').hasMatch(p)) return 'Only numbers allowed';
    if (p.length != 6) return 'Pin Code must be 6 digits';
    if (RegExp(r'^(\d)\1{5}$').hasMatch(p)) return 'Invalid PIN code';

    final s = (state ?? '').trim().toLowerCase();
    final c = (city ?? '').trim().toLowerCase();
    if (s.isEmpty) return null;

    const Map<String, List<String>> statePrefixes = {
      'andaman and nicobar': ['744'],
      'andhra pradesh': ['51', '52', '53'],
      'arunachal pradesh': ['790', '791', '792'],
      'assam': ['78'],
      'bihar': ['80', '81', '82', '83', '84', '85'],
      'chandigarh': ['160'],
      'chhattisgarh': ['49'],
      'dadra and nagar haveli': ['396'],
      'daman and diu': ['396'],
      'delhi': ['11'],
      'goa': ['403'],
      'gujarat': ['36', '37', '38', '39'],
      'haryana': ['12', '13'],
      'himachal pradesh': ['17'],
      'jammu and kashmir': ['18', '19'],
      'jharkhand': ['81', '82', '83'],
      'karnataka': ['56', '57', '58', '59'],
      'kerala': ['67', '68', '69'],
      'ladakh': ['194'],
      'lakshadweep': ['682'],
      'madhya pradesh': ['45', '46', '47', '48'],
      'maharashtra': ['40', '41', '42', '43', '44'],
      'manipur': ['795'],
      'meghalaya': ['793', '794'],
      'mizoram': ['796'],
      'nagaland': ['797', '798'],
      'odisha': ['75', '76', '77'],
      'puducherry': ['605', '609', '673', '533'],
      'punjab': ['14', '15', '16'],
      'rajasthan': ['30', '31', '32', '33', '34'],
      'sikkim': ['737'],
      'tamil nadu': ['60', '61', '62', '63', '64'],
      'telangana': ['50'],
      'tripura': ['799'],
      'uttar pradesh': ['20', '21', '22', '23', '24', '25', '26', '27', '28'],
      'uttarakhand': ['24', '26'],
      'west bengal': ['70', '71', '72', '73', '74'],
    };

    List<String>? matchedPrefixes;
    for (final entry in statePrefixes.entries) {
      if (s.contains(entry.key)) {
        matchedPrefixes = entry.value;
        break;
      }
    }
    if (matchedPrefixes != null && !matchedPrefixes.any((pre) => p.startsWith(pre))) {
      return 'Invalid PIN code for ${state!.trim()}';
    }
    if ((c == 'bengaluru' || c == 'bangalore') && !p.startsWith('560')) {
      return 'Bengaluru PIN code must start with 560';
    }
    return null;
  }

  String? _validateNriPostalCode(String zip, String? country, String? state, String? city) {
    final z = zip.trim();
    if (z.isEmpty) return null;
    if (RegExp(r'^(\d)\1{3,}$').hasMatch(z)) return 'Invalid postal / PIN code';

    final c = (country ?? '').trim().toLowerCase();
    if (c == 'india') {
      return _validateOtherStatePin(z, state, city);
    }
    if (c == 'united states' || c == 'usa') {
      if (!RegExp(r'^\d{5}(-\d{4})?$').hasMatch(z)) return 'Enter a valid 5-digit US ZIP code';
    } else if (c == 'singapore' || c == 'china' || c == 'russia' || c == 'romania' || c == 'colombia') {
      if (!RegExp(r'^\d{6}$').hasMatch(z)) return 'Enter a valid 6-digit postal code';
    } else if (c == 'japan') {
      if (!RegExp(r'^\d{3}-?\d{4}$').hasMatch(z)) return 'Enter a valid 7-digit Japanese postal code';
    } else if (c == 'australia' || c == 'new zealand' || c == 'switzerland' || c == 'austria' || c == 'belgium' || c == 'denmark' || c == 'norway' || c == 'south africa') {
      if (!RegExp(r'^\d{4}$').hasMatch(z)) return 'Enter a valid 4-digit postal code';
    } else if (c == 'canada') {
      if (!RegExp(r'^[A-Za-z]\d[A-Za-z][ -]?\d[A-Za-z]\d$').hasMatch(z)) return 'Enter a valid Canadian postal code';
    } else if (c == 'united kingdom' || c == 'uk') {
      if (!RegExp(r'^[A-Za-z]{1,2}\d[A-Za-z\d]?\s?\d[A-Za-z]{2}$').hasMatch(z)) return 'Enter a valid UK postcode';
    } else if (c == 'malaysia' || c == 'germany' || c == 'france' || c == 'italy' || c == 'spain' || c == 'sri lanka' || c == 'thailand' || c == 'indonesia' || c == 'south korea' || c == 'saudi arabia' || c == 'uae' || c == 'united arab emirates') {
      if (!RegExp(r'^\d{5}$').hasMatch(z)) return 'Enter a valid 5-digit postal code';
    } else if (RegExp(r'^\d+$').hasMatch(z) && (z.length < 4 || z.length > 6)) {
      return 'Postal code must be 4 to 6 digits';
    } else if (!RegExp(r'^[A-Za-z0-9\s\-]{3,10}$').hasMatch(z)) {
      return 'Enter a valid postal code';
    }
    return null;
  }

  bool get _isNativeAddressComplete {
    final hasDist = _selectedDistrict != null && _selectedDistrict!.isNotEmpty &&
        (_selectedDistrict != 'Others' || _manualDistrictController.text.trim().isNotEmpty);
    final hasTaluk = _selectedTaluk != null && _selectedTaluk!.isNotEmpty &&
        (_selectedTaluk != 'Others' || _manualTalukController.text.trim().isNotEmpty);
    final hasPanch = _selectedPanchayat != null && _selectedPanchayat!.isNotEmpty &&
        (_selectedPanchayat != 'Others' || _manualPanchayatController.text.trim().isNotEmpty);
    final hasVill = _selectedVillage != null && _selectedVillage!.isNotEmpty &&
        (_selectedVillage != 'Others' || _manualVillageController.text.trim().isNotEmpty);
    final hasStreet = _streetController.text.trim().length >= 4;
    final pin = _pinCodeController.text.trim();
    final hasPin = pin.length == 6 && pin.startsWith('6');
    return hasDist && hasTaluk && hasPanch && hasVill && hasStreet && hasPin;
  }
  bool _showMandatoryErrors = false;

  static const List<String> _educations = [
    'SSLC', 'HSC', 'Diploma', 'ITI', 'B.A', 'B.Sc', 'B.Com', 'BBA', 'BCA', 'B.E', 'B.Tech',
    'MBBS', 'BDS', 'B.Pharm', 'B.Ed', 'LLB', 'B.Arch', 'M.A', 'M.Sc', 'M.Com', 'MBA', 'MCA',
    'M.E', 'M.Tech', 'MD', 'MS', 'MDS', 'M.Pharm', 'M.Ed', 'LLM', 'M.Phil', 'Ph.D', 'Others'
  ];

  static const List<String> _professions = [
    'Doctor', 'Lawyer', 'Police', 'Teacher / Lecturer', 'Engineer', 'Government Employee',
    'Private Employee', 'Student', 'Farmer', 'Textile Mill Worker', 'Garment Factory Worker',
    'Tailor', 'Pattern Master', 'Textile Machinery Technician', 'Loom Operator', 'Truck Driver',
    'Dairy Farmer', 'Poultry Farmer', 'Animal Husbandry', 'Pump Technician', 'Electrical Technician',
    'Grocery Shop Staff', 'IT / Software Employee', 'Home Maker', 'Retired', 'Others'
  ];

  String? _getProfessionForEducation(String? edu) {
    if (edu == null) return null;
    final e = edu.trim();
    if (['MBBS', 'BDS', 'MD', 'MS', 'MDS'].contains(e)) return 'Doctor';
    if (['LLB', 'LLM'].contains(e)) return 'Lawyer';
    if (['B.Ed', 'M.Ed'].contains(e)) return 'Teacher / Lecturer';
    if (['B.E', 'B.Tech', 'M.E', 'M.Tech', 'B.Arch'].contains(e)) return 'Engineer';
    return null;
  }

  List<String> _getFilteredProfessions(String? education) {
    final edu = education?.trim() ?? '';
    final isMedical = ['MBBS', 'BDS', 'MD', 'MS', 'MDS'].contains(edu);
    final isLaw = ['LLB', 'LLM'].contains(edu);
    
    return _professions.where((p) {
      if (p == 'Doctor' && !isMedical) return false;
      if (p == 'Lawyer' && !isLaw) return false;
      return true;
    }).toList();
  }


  @override
  void initState() {
    super.initState();
    _isPrivilege = widget.isPrivilege;
    _fetchDistricts();
    _loadGeoData();
    
    // Add listeners for existence check
    _phoneController.addListener(() {
      if (_whatsappSameAsPhone && _whatsappController.text != _phoneController.text) {
        _whatsappController.text = _phoneController.text;
        _whatsappCountryCode = _phoneCountryCode;
        _whatsappCountryDialCode = _phoneCountryDialCode;
      }
      if (_phoneController.text.length == 10) {
        _checkExistence(phone: _phoneController.text);
      } else {
        if (_phoneExists) {
          setState(() {
            _phoneExists = false;
            if (_whatsappSameAsPhone) _whatsappExists = false;
          });
          _phoneFieldKey.currentState?.validate();
          if (_whatsappSameAsPhone) _whatsappFieldKey.currentState?.validate();
        }
      }
    });

    _whatsappController.addListener(() {
      if (_whatsappController.text.length == 10) {
        _checkExistence(whatsapp: _whatsappController.text);
      } else {
        if (_whatsappExists) {
          setState(() => _whatsappExists = false);
          _whatsappFieldKey.currentState?.validate();
        }
      }
    });

    _emailController.addListener(() {
      final emailText = _emailController.text.trim();
      if (RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(emailText)) {
        _checkExistence(email: emailText);
      } else {
        if (_emailExists) {
          setState(() => _emailExists = false);
          _emailFieldKey.currentState?.validate();
        }
      }
    });

    void onNativeAddressChanged() {
      if (!mounted) return;
      if (_currSameAsNative) {
        if (_isNativeAddressComplete) {
          _copyNativeToCurrent();
        } else {
          setState(() => _currSameAsNative = false);
        }
      } else {
        setState(() {});
      }
    }

    _streetController.addListener(onNativeAddressChanged);
    _pinCodeController.addListener(onNativeAddressChanged);
    _manualDistrictController.addListener(onNativeAddressChanged);
    _manualTalukController.addListener(onNativeAddressChanged);
    _manualPanchayatController.addListener(onNativeAddressChanged);
    _manualVillageController.addListener(onNativeAddressChanged);
  }

  Future<void> _checkExistence({String? phone, String? whatsapp, String? email}) async {
    try {
      final Map<String, dynamic> payload = {};
      if (phone != null && phone.isNotEmpty) payload['phone'] = phone;
      if (whatsapp != null && whatsapp.isNotEmpty) payload['phone'] = whatsapp;
      if (email != null && email.isNotEmpty) payload['email'] = email;
      if (payload.isEmpty) return;

      final response = await http.post(
        Uri.parse(ApiConfig.checkExistence),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('Existence check result: $data');
        if (!mounted) return;
        setState(() {
          final exists = data['phone_exists'] ?? false;
          if (phone != null) {
            _phoneExists = exists;
            _phoneFieldKey.currentState?.validate();
            if (_whatsappSameAsPhone && _whatsappController.text == phone) {
              _whatsappExists = exists;
              _whatsappFieldKey.currentState?.validate();
            }
          }
          if (whatsapp != null) {
            _whatsappExists = exists;
            _whatsappFieldKey.currentState?.validate();
          }
          if (email != null) {
            _emailExists = data['email_exists'] ?? false;
            _emailFieldKey.currentState?.validate();
          }
        });
      } else {
        debugPrint('Existence check failed with status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error checking existence: $e');
    }
  }

  Future<void> _loadGeoData() async {
    setState(() => _isLoadingGeoData = true);
    if (!_geoService.isLoaded) {
      await _geoService.loadData();
    }
    setState(() {
      _countryNames = _geoService.countryNames.where((c) => c.toLowerCase() != 'india').toList();
      _isLoadingGeoData = false;
      if (_selectedCurrentAddressType == 'Other State') {
        _updateStates('India');
      }
    });
  }

  void _updateStates(String countryName) {
    setState(() {
      final states = _geoService.getStates(countryName);
      if (countryName.toLowerCase() == 'india') {
        _stateNames = states.where((s) => s.toLowerCase() != 'tamil nadu').toList();
      } else {
        _stateNames = states;
      }
      _selectedCurrState = null;
      _cityNames = [];
      _selectedCurrCity = null;
    });
  }

  void _updateCities(String countryName, String stateName) {
    setState(() {
      _cityNames = _geoService.getCities(countryName, stateName);
      _selectedCurrCity = null;
    });
  }

  Future<void> _fetchDistricts() async {
    setState(() => _isLoadingDistricts = true);
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/districts'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _districts = List<String>.from(data['data']);
          if (!_districts.contains('Others')) _districts.add('Others');
          _isLoadingDistricts = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching districts: $e');
      setState(() => _isLoadingDistricts = false);
    }
  }

  Future<void> _fetchTaluks(String district) async {
    setState(() {
      _isLoadingTaluks = true;
      _taluks = [];
      _selectedTaluk = null;
      _panchayats = [];
      _selectedPanchayat = null;
      _villages = [];
      _selectedVillage = null;
    });
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/$district'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _taluks = List<String>.from(data['data']);
          if (!_taluks.contains('Others')) _taluks.add('Others');
          _isLoadingTaluks = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching taluks: $e');
      setState(() => _isLoadingTaluks = false);
    }
  }

  Future<void> _fetchPanchayats(String taluk) async {
    setState(() {
      _isLoadingPanchayats = true;
      _panchayats = [];
      _selectedPanchayat = null;
      _villages = [];
      _selectedVillage = null;
    });
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/panchayats/$taluk'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _panchayats = List<String>.from(data['data']);
          if (!_panchayats.contains('Others')) _panchayats.add('Others');
          _isLoadingPanchayats = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching panchayats: $e');
      setState(() => _isLoadingPanchayats = false);
    }
  }

  Future<void> _fetchVillages(String panchayat) async {
    setState(() {
      _isLoadingVillages = true;
      _villages = [];
      _selectedVillage = null;
    });
    try {
      String url = '${ApiConfig.baseUrl}/api/villages/${Uri.encodeComponent(panchayat)}';
      List<String> queryParams = [];
      if (_selectedDistrict != null && _selectedDistrict != 'Others') queryParams.add('district=${Uri.encodeComponent(_selectedDistrict!)}');
      if (_selectedTaluk != null && _selectedTaluk != 'Others') queryParams.add('taluk=${Uri.encodeComponent(_selectedTaluk!)}');
      if (queryParams.isNotEmpty) url += '?${queryParams.join('&')}';
      
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _villages = List<String>.from(data['data']);
          if (!_villages.contains('Others')) _villages.add('Others');
          _isLoadingVillages = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching villages: $e');
      setState(() => _isLoadingVillages = false);
    }
  }

  Future<void> _fetchCurrDistricts() async {
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/districts'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _currDistricts = List<String>.from(data['data']);
          if (!_currDistricts.contains('Others')) _currDistricts.add('Others');
        });
      }
    } catch (e) { debugPrint('Error: $e'); }
  }

  Future<void> _fetchCurrTaluks(String district) async {
    setState(() { 
      _currTaluks = []; _selectedCurrTaluk = null; 
      _currPanchayats = []; _selectedCurrPanchayat = null;
      _currVillages = []; _selectedCurrVillage = null;
    });
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/$district'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _currTaluks = List<String>.from(data['data']);
          if (!_currTaluks.contains('Others')) _currTaluks.add('Others');
        });
      }
    } catch (e) { debugPrint('Error: $e'); }
  }

  Future<void> _fetchCurrPanchayats(String taluk) async {
    setState(() { 
      _currPanchayats = []; _selectedCurrPanchayat = null; 
      _currVillages = []; _selectedCurrVillage = null;
    });
    try {
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/panchayats/$taluk'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _currPanchayats = List<String>.from(data['data']);
          if (!_currPanchayats.contains('Others')) _currPanchayats.add('Others');
        });
      }
    } catch (e) { debugPrint('Error: $e'); }
  }

  Future<void> _fetchCurrVillages(String panchayat) async {
    setState(() { _currVillages = []; _selectedCurrVillage = null; });
    try {
      String url = '${ApiConfig.baseUrl}/api/villages/${Uri.encodeComponent(panchayat)}';
      List<String> queryParams = [];
      if (_selectedCurrDistrict != null && _selectedCurrDistrict != 'Others') queryParams.add('district=${Uri.encodeComponent(_selectedCurrDistrict!)}');
      if (_selectedCurrTaluk != null && _selectedCurrTaluk != 'Others') queryParams.add('taluk=${Uri.encodeComponent(_selectedCurrTaluk!)}');
      if (queryParams.isNotEmpty) url += '?${queryParams.join('&')}';
      
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _currVillages = List<String>.from(data['data']);
          if (!_currVillages.contains('Others')) _currVillages.add('Others');
        });
      }
    } catch (e) { debugPrint('Error: $e'); }
  }

  void _copyNativeToCurrent() {
    setState(() {
      _selectedCurrentAddressType = 'Tamil Nadu';
      _selectedCurrDistrict = _selectedDistrict;
      _currDistricts = List.from(_districts);
      
      _selectedCurrTaluk = _selectedTaluk;
      _currTaluks = List.from(_taluks);

      _selectedCurrPanchayat = _selectedPanchayat;
      _currPanchayats = List.from(_panchayats);

      _selectedCurrVillage = _selectedVillage;
      _currVillages = List.from(_villages);

      _currStreetController.text = _streetController.text;
      _currPinCodeController.text = _pinCodeController.text;
      
      // Copy manual entry fields if "Others" was selected
      _manualCurrDistrictController.text = _manualDistrictController.text;
      _manualCurrTalukController.text = _manualTalukController.text;
      _manualCurrPanchayatController.text = _manualPanchayatController.text;
      _manualCurrVillageController.text = _manualVillageController.text;
    });
    
    // Clear validation errors after copying using a post-frame callback
    if (_showMandatoryErrors) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _formKey.currentState?.validate();
      });
    }
  }

  int? _calculateAge(String dobStr) {
    if (dobStr.trim().isEmpty) return null;
    try {
      DateTime? dob;
      final parts = dobStr.split('-');
      if (parts.length == 3) {
        if (parts[0].length == 4) {
          dob = DateTime.parse(dobStr);
        } else if (parts[2].length == 4) {
          dob = DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
        }
      }
      if (dob != null) {
        final now = DateTime.now();
        int age = now.year - dob.year;
        if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
          age--;
        }
        return age;
      }
    } catch (_) {}
    return null;
  }

  bool _isUnderage(String dobStr) {
    final age = _calculateAge(dobStr);
    return age != null && age < 18;
  }

  void _handleRegister() {
    setState(() => _showMandatoryErrors = true);
    
    // Check form validation first
    bool isFormValid = _formKey.currentState!.validate();
    
    // Check mandatory documents
    bool documentsValid = true;
    String? missingDoc;
    
    if (_memberImage == null) { documentsValid = false; missingDoc = 'Passport size photo'; }

    if (!isFormValid) {
      String? firstErrorField;
      if (_nameController.text.trim().isEmpty ||
          _nameController.text != _nameController.text.trim() ||
          _nameController.text.trim().length < 3 ||
          !RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(_nameController.text.trim()) ||
          !RegExp(r'[a-zA-Z]').hasMatch(_nameController.text.trim())) {
        firstErrorField = 'Name';
      }
      else if (_phoneController.text.length != 10 || _phoneExists) firstErrorField = 'Phone Number';
      else if (_dobController.text.isEmpty || _isUnderage(_dobController.text)) firstErrorField = 'Date Of Birth';
      else if (_selectedGender == null) firstErrorField = 'Gender';
      else if (_selectedBloodGroup == null) firstErrorField = 'Blood Group';
      else if (_emailController.text.isNotEmpty &&
          (_emailController.text.trim().isEmpty ||
              _emailController.text != _emailController.text.trim() ||
              RegExp(r'[A-Z]').hasMatch(_emailController.text.trim()) ||
              !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(_emailController.text.trim()) ||
              _emailExists)) firstErrorField = 'Email';
      else if (_whatsappController.text.length != 10 || _whatsappExists) firstErrorField = 'WhatsApp Number';
      else if (_selectedMarried == null) firstErrorField = 'Married';
      else if (_valuvuController.text.isNotEmpty && (_valuvuController.text.trim().isEmpty || _valuvuController.text != _valuvuController.text.trim() || _valuvuController.text.trim().length < 2 || !RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(_valuvuController.text.trim()) || !RegExp(r'[a-zA-Z]').hasMatch(_valuvuController.text.trim()))) firstErrorField = 'Valuvu';
      else if (_thottamController.text.isNotEmpty && (_thottamController.text.trim().isEmpty || _thottamController.text != _thottamController.text.trim() || _thottamController.text.trim().length < 2 || !RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(_thottamController.text.trim()) || !RegExp(r'[a-zA-Z]').hasMatch(_thottamController.text.trim()))) firstErrorField = 'Thottam';
      else if (_selectedEducation == 'Others' && (_educationController.text.trim().isEmpty || _educationController.text != _educationController.text.trim() || _educationController.text.trim().length < 2 || !RegExp(r'[a-zA-Z]').hasMatch(_educationController.text.trim()))) firstErrorField = 'Education';
      else if (_selectedProfession == 'Others' && (_professionController.text.trim().isEmpty || _professionController.text != _professionController.text.trim() || _professionController.text.trim().length < 2 || !RegExp(r'[a-zA-Z]').hasMatch(_professionController.text.trim()))) firstErrorField = 'Profession';
      else if (_selectedDistrict == 'Others' && (_manualDistrictController.text.trim().isEmpty || _manualDistrictController.text != _manualDistrictController.text.trim() || _manualDistrictController.text.trim().length < 2 || !RegExp(r'[a-zA-Z]').hasMatch(_manualDistrictController.text.trim()))) firstErrorField = 'District';
      else if (_selectedDistrict == null) firstErrorField = 'District';
      else if (_selectedTaluk == 'Others' && (_manualTalukController.text.trim().isEmpty || _manualTalukController.text != _manualTalukController.text.trim() || _manualTalukController.text.trim().length < 2 || !RegExp(r'[a-zA-Z]').hasMatch(_manualTalukController.text.trim()))) firstErrorField = 'Taluk';
      else if (_selectedTaluk == null) firstErrorField = 'Taluk';
      else if (_selectedPanchayat == 'Others' && (_manualPanchayatController.text.trim().isEmpty || _manualPanchayatController.text != _manualPanchayatController.text.trim() || _manualPanchayatController.text.trim().length < 2 || !RegExp(r'[a-zA-Z]').hasMatch(_manualPanchayatController.text.trim()))) firstErrorField = 'Panchayat';
      else if (_selectedPanchayat == null) firstErrorField = 'Panchayat';
      else if (_selectedVillage == 'Others' && (_manualVillageController.text.trim().isEmpty || _manualVillageController.text != _manualVillageController.text.trim() || _manualVillageController.text.trim().length < 2 || !RegExp(r'[a-zA-Z]').hasMatch(_manualVillageController.text.trim()))) firstErrorField = 'Village Name';
      else if (_selectedVillage == null) firstErrorField = 'Village Name';
      else if (_streetController.text.trim().isEmpty || _streetController.text != _streetController.text.trim()) firstErrorField = 'Street Name';
      else if (_pinCodeController.text.length != 6 || !_pinCodeController.text.startsWith('6')) firstErrorField = 'Pin Code';
      
      // Current Address Validation
      if (firstErrorField == null) {
        if (_selectedCurrentAddressType == null) {
          firstErrorField = 'Address Type';
        } else if (_selectedCurrentAddressType == 'Tamil Nadu') {
          if (_selectedCurrDistrict == null) firstErrorField = 'Curr District';
          else if (_selectedCurrTaluk == null) firstErrorField = 'Curr Taluk';
          else if (_selectedCurrPanchayat == null) firstErrorField = 'Curr Panchayat';
          else if (_selectedCurrVillage == null) firstErrorField = 'Curr Village';
          else if (_currStreetController.text.trim().isEmpty || _currStreetController.text != _currStreetController.text.trim()) firstErrorField = 'Curr Street';
          else if (_currPinCodeController.text.length != 6 || !_currPinCodeController.text.startsWith('6')) firstErrorField = 'Curr Pin';
        } else if (_selectedCurrentAddressType == 'Other State') {
          if (_selectedCurrState == null) firstErrorField = 'Curr State';
          else if (_selectedCurrCity == null) firstErrorField = 'Curr City';
          else if (_currZipController.text.isEmpty || _validateOtherStatePin(_currZipController.text, _selectedCurrState, _selectedCurrCity) != null) firstErrorField = 'Curr Zip';
          else if (_currFullAddressController.text.trim().length < 4 || _currFullAddressController.text != _currFullAddressController.text.trim() || !RegExp(r'[a-zA-Z]').hasMatch(_currFullAddressController.text.trim())) firstErrorField = 'Curr Full Address';
        } else if (_selectedCurrentAddressType == 'NRI') {
          if (_selectedCountry == null) firstErrorField = 'Curr Country';
          else if (_selectedCurrState == null) firstErrorField = 'Curr State';
          else if (_selectedCurrCity == null) firstErrorField = 'Curr City';
          else if (_currZipController.text.isEmpty || _validateNriPostalCode(_currZipController.text, _selectedCountry, _selectedCurrState, _selectedCurrCity) != null) firstErrorField = 'Curr Zip';
          else if (_currFullAddressController.text.trim().length < 4 || _currFullAddressController.text != _currFullAddressController.text.trim() || !RegExp(r'[a-zA-Z]').hasMatch(_currFullAddressController.text.trim())) firstErrorField = 'Curr Full Address';
        }
      }

      showStatusDialog(
        context,
        title: _isUnderage(_dobController.text) ? 'Validation Error' : 'Mandatory Fields',
        message: _isUnderage(_dobController.text)
            ? 'Member must be at least 18 years old to register.'
            : 'Please fill all the mandatory fields marked with * correctly.',
        type: _isUnderage(_dobController.text) ? DialogType.error : DialogType.warning,
        onOk: () {
          if (firstErrorField != null) {
            final focusNode = _focusNodes[firstErrorField];
            if (focusNode != null && focusNode.context != null) {
              Future.delayed(const Duration(milliseconds: 100), () {
                Scrollable.ensureVisible(
                  focusNode.context!,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                  alignment: 0.5,
                );
                focusNode.requestFocus();
              });
            }
          }
        },
      );
      return;
    }

    int? memberAge = _calculateAge(_dobController.text);
    if (memberAge != null && memberAge < 18) {
      showStatusDialog(
        context,
        title: 'Validation Error',
        message: 'Member must be at least 18 years old to register.',
        type: DialogType.error,
        onOk: () {
          final focusNode = _focusNodes['Date Of Birth'];
          if (focusNode != null && focusNode.context != null) {
            Future.delayed(const Duration(milliseconds: 100), () {
              Scrollable.ensureVisible(
                focusNode.context!,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                alignment: 0.5,
              );
              focusNode.requestFocus();
            });
          }
        },
      );
      return;
    }

    if (!documentsValid) {
      showStatusDialog(
        context,
        title: AppLocalizations.of(context)?.missingDocumentTitle ?? 'Missing Document',
        message: 'Please upload your $missingDoc.',
        type: DialogType.warning,
        onOk: () {
          final focusNode = _focusNodes['Documents'];
          if (focusNode != null && focusNode.context != null) {
            Future.delayed(const Duration(milliseconds: 100), () {
              Scrollable.ensureVisible(
                focusNode.context!,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
                alignment: 0.5,
              );
            });
          }
        },
      );
      return;
    }

    if (!_isAgreed) {
      showStatusDialog(
        context,
        title: AppLocalizations.of(context)?.agreementRequiredTitle ?? 'Agreement Required',
        message: AppLocalizations.of(context)?.pleaseAgreeToTerms ?? 'Please agree to the Terms and Conditions to proceed.',
        type: DialogType.warning,
      );
      return;
    }

    final bool canPublish = _selectedProfession == 'Doctor' || _selectedProfession == 'Lawyer';
    if (canPublish && _publishOption == null) {
      showStatusDialog(
        context,
        title: 'Mandatory Fields',
        message: Localizations.localeOf(context).languageCode == 'ta'
            ? 'à®¤à®¯à®µà¯à®šà¯†à®¯à¯à®¤à¯ à®šà¯à®¯à®µà®¿à®µà®°à®¤à¯à®¤à¯ˆ à®…à®Ÿà¯ˆà®µà®¿à®²à¯ à®µà¯†à®³à®¿à®¯à®¿à®Ÿ à®µà®¿à®°à¯à®®à¯à®ªà¯à®•à®¿à®±à¯€à®°à¯à®•à®³à®¾ (Yes à®…à®²à¯à®²à®¤à¯ No) à®Žà®©à¯à®ªà®¤à¯ˆà®¤à¯ à®¤à¯‡à®°à¯à®¨à¯à®¤à¯†à®Ÿà¯à®•à¯à®•à®µà¯à®®à¯.'
            : 'Please select whether to publish profile in directory (Yes or No).',
        type: DialogType.warning,
      );
      return;
    }
    final bool isPub = canPublish && _publishOption == 'Yes';
    if (isPub && _specializationController.text.trim().isEmpty) {
      showStatusDialog(
        context,
        title: 'Mandatory Fields',
        message: _selectedProfession == 'Doctor'
            ? (Localizations.localeOf(context).languageCode == 'ta' ? 'à®¤à®¯à®µà¯à®šà¯†à®¯à¯à®¤à¯ à®šà®¿à®±à®ªà¯à®ªà¯ à®®à®°à¯à®¤à¯à®¤à¯à®µà®¤à¯ à®¤à¯à®±à¯ˆà®¯à¯ˆ à®¨à®¿à®°à®ªà¯à®ªà®µà¯à®®à¯.' : 'Please enter Medical Specialization.')
            : (Localizations.localeOf(context).languageCode == 'ta' ? 'à®¤à®¯à®µà¯à®šà¯†à®¯à¯à®¤à¯ à®šà®Ÿà¯à®Ÿà®ªà¯ à®ªà®¯à®¿à®±à¯à®šà®¿à®¤à¯ à®¤à¯à®±à¯ˆà®¯à¯ˆ à®¨à®¿à®°à®ªà¯à®ªà®µà¯à®®à¯.' : 'Please enter Legal Practice Area.'),
        type: DialogType.warning,
      );
      return;
    }

    _submitRegistration();
  }

  Future<void> _submitRegistration() async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.register));
      
      // Add text fields
      request.fields['name'] = _nameController.text.trim();
      request.fields['phone'] = _phoneController.text;
      request.fields['dob'] = _dobController.text.contains('-') ? _dobController.text.split('-').reversed.join('-') : _dobController.text;
      request.fields['gender'] = _selectedGender ?? '';
      request.fields['blood_group'] = _selectedBloodGroup ?? '';
      request.fields['email'] = _emailController.text.trim();
      request.fields['whatsapp'] = _whatsappController.text;
      request.fields['mobile_country_code'] = _phoneCountryDialCode;
      request.fields['whatsapp_country_code'] = _whatsappCountryDialCode;
      request.fields['married'] = _selectedMarried ?? '';
      request.fields['valuvu'] = _valuvuController.text.trim();
      request.fields['thottam'] = _thottamController.text.trim();
      request.fields['education'] = _selectedEducation == 'Others' ? _educationController.text.trim() : (_selectedEducation ?? '');
      request.fields['profession'] = _selectedProfession == 'Others' ? _professionController.text.trim() : (_selectedProfession ?? '');
      final bool canPublish = _selectedProfession == 'Doctor' || _selectedProfession == 'Lawyer';
      final bool isPub = canPublish && _publishOption == 'Yes';
      request.fields['is_profile_published'] = isPub.toString();
      request.fields['profile_publish_comments'] = (!isPub && _publishOption == 'No') ? _publishCommentsController.text.trim() : '';
      if (isPub) {
        request.fields['specialization'] = _specializationController.text.trim();
        request.fields['qualifications'] = _qualificationsController.text.trim().isNotEmpty
            ? _qualificationsController.text.trim()
            : (_selectedEducation == 'Others' ? _educationController.text.trim() : (_selectedEducation ?? ''));
        request.fields['workplace'] = _workplaceController.text.trim();
        request.fields['experience_years'] = _experienceController.text.trim();
        request.fields['bio_summary'] = _bioSummaryController.text.trim();
      }
      request.fields['state_id'] = '31';
      request.fields['state'] = 'Tamil Nadu';
      request.fields['district'] = _selectedDistrict == 'Others' ? _manualDistrictController.text.trim() : (_selectedDistrict ?? '');
      request.fields['taluk'] = _selectedTaluk == 'Others' ? _manualTalukController.text.trim() : (_selectedTaluk ?? '');
      request.fields['panchayat'] = _selectedPanchayat == 'Others' ? _manualPanchayatController.text.trim() : (_selectedPanchayat ?? '');
      request.fields['village'] = _selectedVillage == 'Others' ? _manualVillageController.text.trim() : (_selectedVillage ?? '');
      // Split native street by comma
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
      request.fields['pincode'] = _pinCodeController.text.trim();
      request.fields['cur_address_type'] = _selectedCurrentAddressType ?? '';
      request.fields['cur_state'] = _selectedCurrentAddressType == 'Tamil Nadu'
          ? 'Tamil Nadu'
          : (_selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : (_selectedCurrState ?? ''));
      request.fields['cur_district'] = _selectedCurrDistrict == 'Others' ? _manualCurrDistrictController.text.trim() : (_selectedCurrDistrict ?? '');
      request.fields['cur_taluk'] = _selectedCurrTaluk == 'Others' ? _manualCurrTalukController.text.trim() : (_selectedCurrTaluk ?? '');
      request.fields['cur_panchayat'] = _selectedCurrPanchayat == 'Others' ? _manualCurrPanchayatController.text.trim() : (_selectedCurrPanchayat ?? '');
      request.fields['cur_village'] = _selectedCurrVillage == 'Others' ? _manualCurrVillageController.text.trim() : (_selectedCurrVillage ?? '');
      
      // Split current street by comma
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
      request.fields['cur_pincode'] = _currPinCodeController.text.trim();
      request.fields['nri_country'] = _selectedCountry == 'Others' ? _manualCountryController.text.trim() : (_selectedCountry ?? '');
      request.fields['nri_state'] = _selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : (_selectedCurrState ?? '');
      request.fields['nri_city'] = _selectedCurrCity == 'Others' ? _manualCurrCityController.text.trim() : (_selectedCurrCity ?? '');
      request.fields['nri_zip'] = _currZipController.text.trim();
      request.fields['nri_full_address'] = _currFullAddressController.text.trim();
      request.fields['submitter_role'] = (widget.submitterRole ?? 3).toString();
      request.fields['is_privilege'] = _isPrivilege ? 'true' : 'false';

      // Add files
      if (_memberImage != null) {
        if (kIsWeb) {
          request.files.add(http.MultipartFile.fromBytes(
            'member_image',
            await _memberImage!.readAsBytes(),
            filename: _memberImage!.name,
          ));
        } else {
          request.files.add(await http.MultipartFile.fromPath('member_image', _memberImage!.path));
        }
      }
      if (_communityCert != null) {
        if (kIsWeb) {
          request.files.add(http.MultipartFile.fromBytes(
            'community_cert',
            await _communityCert!.readAsBytes(),
            filename: _communityCert!.name,
          ));
        } else {
          request.files.add(await http.MultipartFile.fromPath('community_cert', _communityCert!.path));
        }
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          showStatusDialog(
            context,
            title: 'Success',
            message: data['message'] ?? 'Member registered successfully.',
            type: DialogType.success,
          ).then((_) {
            if (mounted) Navigator.pop(context);
          });
        }
      } else {
        String errorMsg = 'Failed to submit application. Please try again later.';
        try {
          final errorData = jsonDecode(response.body);
          errorMsg = errorData['detail'] ?? errorMsg;
          if (errorMsg.contains('value too long for type character varying')) {
            final match = RegExp(r'varying\((\d+)\)').firstMatch(errorMsg);
            if (match != null) {
              errorMsg = 'Maximum ${match.group(1)} characters allowed for one of the text fields.';
            } else {
              errorMsg = 'Input exceeds the maximum allowed characters for a field.';
            }
          }
        } catch (e) {}
        
        if (errorMsg.contains('Phone number')) {
          setState(() {
            _phoneExists = true;
          });
          _phoneFieldKey.currentState?.validate();
        } else if (errorMsg.contains('Email already')) {
          setState(() {
            _emailExists = true;
          });
          _emailFieldKey.currentState?.validate();
        } else {
          if (mounted) {
            showStatusDialog(
              context,
              title: 'Error',
              message: errorMsg,
              type: DialogType.error,
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        showStatusDialog(
          context,
          title: 'Error',
          message: 'An error occurred: $e',
          type: DialogType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 800;
    final isTa = Localizations.localeOf(context).languageCode == 'ta';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 8 : size.width * 0.1,
        vertical: isMobile ? 10 : 20,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8F9FA),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 32,
                offset: const Offset(0, 8),
              ),
            ],
          ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: glassWhite,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (_isPrivilege) ...[
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: const Color(0xFFC49A3C)),
                            ),
                            child: const Icon(Icons.workspace_premium, color: Color(0xFFC49A3C), size: 22),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                          child: Text(
                            _isPrivilege
                                ? (isTa ? 'à®ªà¯‚à®¨à¯à®¤à¯à®±à¯ˆ à®•à®¾à®Ÿà¯ˆà®•à¯à®²à®®à¯ / à®šà®¿à®±à®ªà¯à®ªà¯ à®‰à®±à¯à®ªà¯à®ªà®¿à®©à®°à¯ à®ªà®¤à®¿à®µà¯' : 'Poondurai Kaadaikulam.org / Privilege Member Registration')
                                : (AppLocalizations.of(context)?.registrationFormTitle ?? 'Poondurai Kaadaikulam.org / Registration Form'),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: _isPrivilege ? const Color(0xFF8D6E18) : primaryBrown,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _buildExitButton(),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0x1A000000)),
            
            // Scrollable Form
            Flexible(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context)?.indicatesMandatory ?? 'Note: * Indicates Mandatory.',
                        style: const TextStyle(color: Colors.red, fontSize: 13, fontStyle: FontStyle.italic),
                      ),
                      const SizedBox(height: 16),
                      if (widget.submitterRole == 1) ...[
                        _buildMembershipTypeSelector(isTa),
                        const SizedBox(height: 16),
                      ] else ...[
                        const SizedBox(height: 8),
                      ],
                      
                      // Section: Basic Details
                      _buildSectionTitle(Icons.person_outline, 'Basic Details'),
                      const SizedBox(height: 16),
                      
                      _buildResponsiveRow(isMobile, [
                        _buildInputField('Name *', _nameController, isMobile, focusNode: _focusNodes['Name'], maxLength: 100),
                        _buildIntlPhoneField('Phone Number *', _phoneController, isMobile, focusNode: _focusNodes['Phone Number'], fieldKey: _phoneFieldKey),
                        _buildDatePickerField('Date Of Birth *', _dobController, isMobile, focusNode: _focusNodes['Date Of Birth']),
                      ]),
                      
                      _buildResponsiveRow(isMobile, [
                        _buildGenderSelector(isMobile, focusNode: _focusNodes['Gender']),
                        _buildDropdownField('Blood Group *', ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'], isMobile, value: _selectedBloodGroup, onChanged: (v) => setState(() => _selectedBloodGroup = v), focusNode: _focusNodes['Blood Group']),
                        _buildEmailField(isMobile, focusNode: _focusNodes['Email']),
                      ]),
                      
                      _buildResponsiveRow(isMobile, [
                        _buildWhatsAppField(isMobile, focusNode: _focusNodes['WhatsApp Number']),
                        _buildRadioField('Married *', ['Yes', 'No'], isMobile, 
                          value: _selectedMarried, 
                          focusNode: _focusNodes['Married'],
                          onChanged: (v) => setState(() => _selectedMarried = v)),
                        _buildInputField('Valuvu', _valuvuController, isMobile, focusNode: _focusNodes['Valuvu'], maxLength: 100),
                      ]),
                      
                      _buildResponsiveRow(isMobile, [
                        _buildInputField('Thottam', _thottamController, isMobile, focusNode: _focusNodes['Thottam'], maxLength: 100),
                        _buildInputField('Kulam *', TextEditingController(text: 'Poondurai Kaadai'), isMobile, readOnly: true),
                        if (!isMobile) const SizedBox.shrink(),
                      ]),

                      const SizedBox(height: 32),
                      
                      // Section: Education & Career
                      _buildSectionTitle(Icons.work_outline, 'Education & Career Details'),
                      const SizedBox(height: 16),
                      _buildResponsiveRow(isMobile, [
                        Column(
                          children: [
                            _buildDropdownField('Education', _educations, isMobile, value: _selectedEducation, onChanged: (v) {
                              setState(() {
                                _selectedEducation = v;
                                final mapped = _getProfessionForEducation(v);
                                if (mapped != null) {
                                  _selectedProfession = mapped;
                                  if (_selectedProfession == 'Doctor' || _selectedProfession == 'Lawyer') {
                                    _publishOption = null;
                                    _isProfilePublished = false;
                                  } else {
                                    _isProfilePublished = false;
                                    _publishOption = null;
                                  }
                                } else {
                                  final isMedical = ['MBBS', 'BDS', 'MD', 'MS', 'MDS'].contains(v?.trim());
                                  final isLaw = ['LLB', 'LLM'].contains(v?.trim());
                                  if (_selectedProfession == 'Doctor' && !isMedical) {
                                    _selectedProfession = null;
                                    _isProfilePublished = false;
                                    _publishOption = null;
                                  } else if (_selectedProfession == 'Lawyer' && !isLaw) {
                                    _selectedProfession = null;
                                    _isProfilePublished = false;
                                    _publishOption = null;
                                  }
                                }
                                if (v != null) {
                                  if (_qualificationsController.text.trim().isEmpty || _educations.contains(_qualificationsController.text.trim())) {
                                    _qualificationsController.text = v;
                                  }
                                }
                              });
                            }, focusNode: _focusNodes['Education']),
                            if (_selectedEducation == 'Others') ...[
                              const SizedBox(height: 12),
                              _buildInputField('Enter Education *', _educationController, isMobile, maxLength: 254),
                            ],
                          ],
                        ),
                        Column(
                          children: [
                            _buildDropdownField('Profession', _getFilteredProfessions(_selectedEducation), isMobile, value: _selectedProfession, onChanged: (v) {
                              setState(() {
                                _selectedProfession = v;
                                if (_selectedProfession == 'Doctor' || _selectedProfession == 'Lawyer') {
                                  _publishOption = null;
                                  _isProfilePublished = false;
                                } else {
                                  _isProfilePublished = false;
                                  _publishOption = null;
                                }
                              });
                            }, focusNode: _focusNodes['Profession']),
                            if (_selectedProfession == 'Others') ...[
                              const SizedBox(height: 12),
                              _buildInputField('Enter Profession *', _professionController, isMobile, maxLength: 254),
                            ],
                          ],
                        ),
                        if (!isMobile) const SizedBox.shrink(),
                      ]),

                      if (_selectedProfession == 'Doctor' || _selectedProfession == 'Lawyer') ...[
                        const SizedBox(height: 20),
                        // 1. Directory Publish Dropdown (Yes / No)
                        _buildResponsiveRow(isMobile, [
                          _buildDropdownField(
                            Localizations.localeOf(context).languageCode == 'ta'
                                ? 'à®šà¯à®¯à®µà®¿à®µà®°à®¤à¯à®¤à¯ˆ à®šà®®à¯‚à®• à®…à®Ÿà¯ˆà®µà®¿à®²à¯ à®µà¯†à®³à®¿à®¯à®¿à®Ÿà®µà®¾? *'
                                : 'Publish Profile in Directory? *',
                            ['Yes', 'No'],
                            isMobile,
                            value: _publishOption,
                            onChanged: (v) {
                              setState(() {
                                _publishOption = v;
                                _isProfilePublished = (v == 'Yes');
                              });
                            },
                          ),
                          if (!isMobile) const SizedBox.shrink(),
                        ]),
                        const SizedBox(height: 16),

                        // 2. When YES: Show detailed Doctor / Lawyer form
                        if (_publishOption == 'Yes') ...[
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7).withValues(alpha: 0.3),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFC49A3C).withValues(alpha: 0.55), width: 1.2),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF5D1712).withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        _selectedProfession == 'Doctor' ? Icons.medical_services_outlined : Icons.gavel_outlined,
                                        size: 22,
                                        color: const Color(0xFF5D1712),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _selectedProfession == 'Doctor'
                                                ? (Localizations.localeOf(context).languageCode == 'ta'
                                                    ? 'à®®à®°à¯à®¤à¯à®¤à¯à®µà®°à¯ à®…à®Ÿà¯ˆà®µà¯ à®µà®¿à®µà®°à®™à¯à®•à®³à¯ ("à®‰à®¯à®¿à®°à¯ à®•à®¾à®•à¯à®•à¯à®®à¯ à®•à®°à®™à¯à®•à®³à¯")'
                                                    : 'Doctor Directory Profile Details ("Uyir Kaakkum Karangal")')
                                                : (Localizations.localeOf(context).languageCode == 'ta'
                                                    ? 'à®µà®´à®•à¯à®•à®±à®¿à®žà®°à¯ à®…à®Ÿà¯ˆà®µà¯ à®µà®¿à®µà®°à®™à¯à®•à®³à¯ ("à®¨à¯€à®¤à®¿à®¯à®¿à®©à¯ à®•à¯à®°à®²à¯")'
                                                    : 'Lawyer Directory Profile Details ("Neethiyin Kural")'),
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: Color(0xFF5D1712),
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            Localizations.localeOf(context).languageCode == 'ta'
                                                ? 'à®•à¯€à®´à¯‡ à®‰à®³à¯à®³ à®µà®¿à®µà®°à®™à¯à®•à®³à¯ˆ à®¨à®¿à®°à®ªà¯à®ªà®¿à®©à®¾à®²à¯ à®šà®®à¯‚à®• à®®à®•à¯à®•à®³à¯ à®‰à®™à¯à®•à®³à¯ˆ à®Žà®³à®¿à®¤à®¿à®²à¯ à®¤à¯Šà®Ÿà®°à¯à®ªà¯à®•à¯Šà®³à¯à®³ à®®à¯à®Ÿà®¿à®¯à¯à®®à¯.'
                                                : 'Please provide professional details so community members can connect with you.',
                                            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                // Row 1: Specialization & Experience
                                _buildResponsiveRow(isMobile, [
                                  _buildInputField(
                                    _selectedProfession == 'Doctor'
                                        ? (Localizations.localeOf(context).languageCode == 'ta' ? 'à®šà®¿à®±à®ªà¯à®ªà¯ à®®à®°à¯à®¤à¯à®¤à¯à®µà®¤à¯ à®¤à¯à®±à¯ˆ (Specialization) *' : 'Medical Specialization *')
                                        : (Localizations.localeOf(context).languageCode == 'ta' ? 'à®šà®Ÿà¯à®Ÿà®ªà¯ à®ªà®¯à®¿à®±à¯à®šà®¿à®¤à¯ à®¤à¯à®±à¯ˆ (Specialization) *' : 'Legal Practice Area *'),
                                    _specializationController,
                                    isMobile,
                                    maxLength: 150,
                                  ),
                                  _buildInputField(
                                    Localizations.localeOf(context).languageCode == 'ta' ? 'à®…à®©à¯à®ªà®µà®®à¯ (à®†à®£à¯à®Ÿà¯à®•à®³à¯)' : 'Experience (Years)',
                                    _experienceController,
                                    isMobile,
                                    keyboardType: TextInputType.number,
                                    maxLength: 2,
                                  ),
                                ]),
                                const SizedBox(height: 18),
                                // Row 2: Qualifications & Workplace
                                _buildResponsiveRow(isMobile, [
                                  _buildInputField(
                                    Localizations.localeOf(context).languageCode == 'ta' ? 'à®•à®²à¯à®µà®¿à®¤à¯ à®¤à®•à¯à®¤à®¿à®•à®³à¯ (Qualifications) *' : 'Education & Qualifications *',
                                    _qualificationsController,
                                    isMobile,
                                    maxLength: 150,
                                  ),
                                  _buildInputField(
                                    _selectedProfession == 'Doctor'
                                        ? (Localizations.localeOf(context).languageCode == 'ta' ? 'à®ªà®£à®¿à®ªà¯à®°à®¿à®¯à¯à®®à¯ à®®à®°à¯à®¤à¯à®¤à¯à®µà®®à®©à¯ˆ / à®•à®¿à®³à®¿à®©à®¿à®•à¯' : 'Current Hospital / Clinic Workplace')
                                        : (Localizations.localeOf(context).languageCode == 'ta' ? 'à®ªà®£à®¿à®ªà¯à®°à®¿à®¯à¯à®®à¯ à®…à®²à¯à®µà®²à®•à®®à¯ / à®¨à¯€à®¤à®¿à®®à®©à¯à®±à®®à¯' : 'Current Chambers / Court / Law Firm'),
                                    _workplaceController,
                                    isMobile,
                                    maxLength: 200,
                                  ),
                                ]),
                                const SizedBox(height: 18),
                                // Row 3: Bio / Summary
                                _buildTextArea(
                                  Localizations.localeOf(context).languageCode == 'ta' ? 'à®šà¯à®°à¯à®•à¯à®•à®®à®¾à®© à®…à®±à®¿à®®à¯à®•à®®à¯ / à®µà®¿à®µà®°à®®à¯ (Bio Summary)' : 'Brief Bio / Professional Summary',
                                  _bioSummaryController,
                                  isMobile,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],

                      const SizedBox(height: 32),
                      
                      // Section: Native Address
                      _buildSectionTitle(Icons.location_on_outlined, 'Native Address *'),
                      const SizedBox(height: 16),
                      _buildResponsiveRow(isMobile, [
                        Column(
                          children: [
                            _buildDropdownField('District *', _districts, isMobile, 
                              value: _selectedDistrict, 
                              focusNode: _focusNodes['District'],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() {
                                    _selectedDistrict = v;
                                    _selectedTaluk = null;
                                    _selectedPanchayat = null;
                                    _selectedVillage = null;
                                  });
                                  if (v != 'Others') _fetchTaluks(v);
                                  else setState(() => _taluks = ['Others']);
                                }
                              }),
                            if (_selectedDistrict == 'Others')
                              _buildInputField('Enter District *', _manualDistrictController, isMobile, maxLength: 254),
                          ],
                        ),
                        Column(
                          children: [
                            _buildDropdownField('Taluk *', _taluks, isMobile, 
                              value: _selectedTaluk, 
                              focusNode: _focusNodes['Taluk'],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() {
                                    _selectedTaluk = v;
                                    _selectedPanchayat = null;
                                    _selectedVillage = null;
                                  });
                                  if (v != 'Others') _fetchPanchayats(v);
                                  else setState(() => _panchayats = ['Others']);
                                }
                              }),
                            if (_selectedTaluk == 'Others')
                              _buildInputField('Enter Taluk *', _manualTalukController, isMobile, maxLength: 254),
                          ],
                        ),
                        Column(
                          children: [
                            _buildDropdownField('Panchayat *', _panchayats, isMobile, 
                              value: _selectedPanchayat, 
                              focusNode: _focusNodes['Panchayat'],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() {
                                    _selectedPanchayat = v;
                                    _selectedVillage = null;
                                  });
                                  if (v != 'Others') _fetchVillages(v);
                                  else setState(() => _villages = ['Others']);
                                }
                              }),
                            if (_selectedPanchayat == 'Others')
                              _buildInputField('Enter Panchayat *', _manualPanchayatController, isMobile, maxLength: 254),
                          ],
                        ),
                        Column(
                          children: [
                            _buildDropdownField('Village Name *', _villages, isMobile, 
                              value: _selectedVillage, 
                              focusNode: _focusNodes['Village Name'],
                              onChanged: (v) => setState(() => _selectedVillage = v)),
                            if (_selectedVillage == 'Others')
                              _buildInputField('Enter Village *', _manualVillageController, isMobile, maxLength: 254),
                          ],
                        ),
                      ]),
                      _buildResponsiveRow(isMobile, [
                        _buildInputField('Door No & Street Name *', _streetController, isMobile, hint: 'e.g. 1/4, Nehru Street', focusNode: _focusNodes['Street Name'], maxLength: 254),
                        _buildInputField('Pin Code *', _pinCodeController, isMobile, keyboardType: TextInputType.number, maxLength: 6, focusNode: _focusNodes['Pin Code']),
                        if (!isMobile) const SizedBox.shrink(),
                      ]),

                      const SizedBox(height: 32),

                      // Section: Current Address
                      _buildSectionTitle(
                        Icons.home_outlined, 
                        'Current Address *',
                        trailing: _selectedCurrentAddressType == 'Tamil Nadu'
                          ? Opacity(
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
                                  setState(() {
                                    _currSameAsNative = !_currSameAsNative;
                                  });
                                  if (_currSameAsNative) {
                                    _copyNativeToCurrent();
                                  }
                                },
                                borderRadius: BorderRadius.circular(6),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: Checkbox(
                                          value: _currSameAsNative,
                                          activeColor: primaryBrown,
                                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          onChanged: (!_isNativeAddressComplete && !_currSameAsNative)
                                              ? null
                                              : (v) {
                                                  setState(() {
                                                    _currSameAsNative = v ?? false;
                                                  });
                                                  if (_currSameAsNative) {
                                                    _copyNativeToCurrent();
                                                  }
                                                },
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text('Same as Native', style: TextStyle(color: mediumBrown, fontSize: 12, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ),
                            )
                          : null,
                      ),
                      const SizedBox(height: 16),
                        _buildRadioField('Current Address Type *', ['Tamil Nadu', 'Other State', 'NRI'], isMobile,
                        value: _selectedCurrentAddressType,
                        focusNode: _focusNodes['Address Type'],
                        onChanged: (v) {
                          setState(() {
                            _selectedCurrentAddressType = v;
                            if (v != 'Tamil Nadu') {
                              _currSameAsNative = false;
                            }
                            _selectedCurrState = null;
                            _selectedCurrCity = null;
                            _selectedCountry = null;
                            _selectedCurrDistrict = null;
                            _selectedCurrTaluk = null;
                            _selectedCurrPanchayat = null;
                            _selectedCurrVillage = null;
                            _stateNames = [];
                            _cityNames = [];
                            _currTaluks = [];
                            _currPanchayats = [];
                            _currVillages = [];
                            _currZipController.clear();
                            _currPinCodeController.clear();
                            _currFullAddressController.clear();
                            _currStreetController.clear();
                            _manualCurrVillageController.clear();
                          });
                          if (v == 'Tamil Nadu') _fetchCurrDistricts();
                          if (v == 'Other State') _updateStates('India');
                        }),

                      if (_selectedCurrentAddressType == 'Tamil Nadu') ...[
                        const SizedBox(height: 16),
                        Opacity(
                          opacity: _currSameAsNative ? 0.65 : 1.0,
                          child: AbsorbPointer(
                            absorbing: _currSameAsNative,
                            child: Column(
                              children: [
                                _buildResponsiveRow(isMobile, [
                          Column(
                            children: [
                              _buildDropdownField('District *', _currDistricts, isMobile, 
                                value: _selectedCurrDistrict, 
                                focusNode: _focusNodes['Curr District'],
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() {
                                      _selectedCurrDistrict = v;
                                      _selectedCurrTaluk = null;
                                      _selectedCurrPanchayat = null;
                                      _selectedCurrVillage = null;
                                    });
                                    if (v != 'Others') _fetchCurrTaluks(v);
                                    else setState(() => _currTaluks = ['Others']);
                                  }
                                }),
                              if (_selectedCurrDistrict == 'Others')
                                _buildInputField('Enter District *', _manualCurrDistrictController, isMobile, maxLength: 254),
                            ],
                          ),
                          Column(
                            children: [
                              _buildDropdownField('Taluk *', _currTaluks, isMobile, 
                                value: _selectedCurrTaluk, 
                                focusNode: _focusNodes['Curr Taluk'],
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() {
                                      _selectedCurrTaluk = v;
                                      _selectedCurrPanchayat = null;
                                      _selectedCurrVillage = null;
                                    });
                                    if (v != 'Others') _fetchCurrPanchayats(v);
                                    else setState(() => _currPanchayats = ['Others']);
                                  }
                                }),
                              if (_selectedCurrTaluk == 'Others')
                                _buildInputField('Enter Taluk *', _manualCurrTalukController, isMobile, maxLength: 254),
                            ],
                          ),
                          Column(
                            children: [
                              _buildDropdownField('Panchayat *', _currPanchayats, isMobile, 
                                value: _selectedCurrPanchayat, 
                                focusNode: _focusNodes['Curr Panchayat'],
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() {
                                      _selectedCurrPanchayat = v;
                                      _selectedCurrVillage = null;
                                    });
                                    if (v != 'Others') _fetchCurrVillages(v);
                                    else setState(() => _currVillages = ['Others']);
                                  }
                                }),
                              if (_selectedCurrPanchayat == 'Others')
                                _buildInputField('Enter Panchayat *', _manualCurrPanchayatController, isMobile, maxLength: 254),
                            ],
                          ),
                          Column(
                            children: [
                              _buildDropdownField('Village Name *', _currVillages, isMobile, 
                                value: _selectedCurrVillage, 
                                focusNode: _focusNodes['Curr Village'],
                                onChanged: (v) => setState(() => _selectedCurrVillage = v)),
                              if (_selectedCurrVillage == 'Others')
                                _buildInputField('Enter Village *', _manualCurrVillageController, isMobile, maxLength: 254),
                            ],
                          ),
                        ]),
                        _buildResponsiveRow(isMobile, [
                          _buildInputField('Door No & Street Name *', _currStreetController, isMobile, hint: 'e.g. 1/4, Nehru Street', focusNode: _focusNodes['Curr Street'], maxLength: 254),
                          _buildInputField('Pin Code *', _currPinCodeController, isMobile, keyboardType: TextInputType.number, maxLength: 6, focusNode: _focusNodes['Curr Pin']),
                          if (!isMobile) const SizedBox.shrink(),
                          if (!isMobile) const SizedBox.shrink(),
                        ]),
                              ],
                            ),
                          ),
                        ),
                      ] else if (_selectedCurrentAddressType == 'Other State') ...[
                        const SizedBox(height: 16),
                        _buildResponsiveRow(isMobile, [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('State / Province / Region *', _withOthers(_stateNames), isMobile,
                                value: _selectedCurrState,
                                focusNode: _focusNodes['Curr State'],
                                onChanged: (v) {
                                  if (v == 'Others') {
                                    setState(() {
                                      _selectedCurrState = 'Others';
                                      _cityNames = [];
                                      _selectedCurrCity = null;
                                    });
                                  } else if (v != null) {
                                    setState(() => _selectedCurrState = v);
                                    _manualCurrStateController.clear();
                                    _updateCities('India', v);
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
                              _buildDropdownField('City / Town *', _withOthers(_cityNames), isMobile,
                                value: _selectedCurrCity,
                                focusNode: _focusNodes['Curr City'],
                                onChanged: (v) {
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
                          _buildInputField('Zip / Postal Code *', _currZipController, isMobile, maxLength: 10, focusNode: _focusNodes['Curr Zip']),
                        ]),
                        _buildTextArea('Full Address (House no, street, area) *', _currFullAddressController, isMobile, focusNode: _focusNodes['Curr Full Address']),
                      ] else if (_selectedCurrentAddressType == 'NRI') ...[
                        const SizedBox(height: 16),
                        _buildResponsiveRow(isMobile, [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Country *', _withOthers(_countryNames), isMobile,
                                value: _selectedCountry,
                                focusNode: _focusNodes['Curr Country'],
                                onChanged: (v) {
                                  if (v == 'Others') {
                                    setState(() {
                                      _selectedCountry = 'Others';
                                      _stateNames = [];
                                      _cityNames = [];
                                      _selectedCurrState = null;
                                      _selectedCurrCity = null;
                                    });
                                  } else if (v != null) {
                                    setState(() => _selectedCountry = v);
                                    _manualCountryController.clear();
                                    _updateStates(v);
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
                              _buildDropdownField('State / Province / Region *', _withOthers(_stateNames), isMobile,
                                value: _selectedCurrState,
                                focusNode: _focusNodes['Curr State'],
                                onChanged: (v) {
                                  if (v == 'Others') {
                                    setState(() {
                                      _selectedCurrState = 'Others';
                                      _cityNames = [];
                                      _selectedCurrCity = null;
                                    });
                                  } else if (v != null && _selectedCountry != null && _selectedCountry != 'Others') {
                                    setState(() => _selectedCurrState = v);
                                    _manualCurrStateController.clear();
                                    _updateCities(_selectedCountry!, v);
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
                              _buildDropdownField('City / Town *', _withOthers(_cityNames), isMobile,
                                value: _selectedCurrCity,
                                focusNode: _focusNodes['Curr City'],
                                onChanged: (v) {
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
                          _buildInputField('Zip / Postal Code *', _currZipController, isMobile, maxLength: 10, focusNode: _focusNodes['Curr Zip']),
                        ]),
                        _buildTextArea('Full Address (House no, street, area) *', _currFullAddressController, isMobile, focusNode: _focusNodes['Curr Full Address']),
                      ],

                      const SizedBox(height: 32),

                      // Section: Documents
                      Focus(
                        focusNode: _focusNodes['Documents'],
                        child: _buildSectionTitle(Icons.description_outlined, 'Documents'),
                      ),
                      const SizedBox(height: 16),
                      _buildResponsiveRow(isMobile, [
                        _buildFileUploadField('Upload Your Passport size photo *', isMobile),
                        _buildFileUploadField('Upload Community Certificate', isMobile),
                      ]),
                      
                      const SizedBox(height: 12),
                      Center(
                        child: Text(
                          'Note: File Size should be below 2MB. (JPG, JPEG, PNG only)',
                          style: TextStyle(color: Colors.grey[600], fontSize: 11, fontStyle: FontStyle.italic),
                        ),
                      ),
                      
                      const SizedBox(height: 32),
                      
                      // Agreement and Register
                      Center(
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Checkbox(
                              value: _isAgreed,
                              onChanged: (v) => setState(() => _isAgreed = v ?? false),
                              activeColor: mediumBrown,
                            ),
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: () => setState(() => _isAgreed = !_isAgreed),
                                child: Text(AppLocalizations.of(context)?.iAgreeToThe ?? 'I agree to the ', style: const TextStyle(fontSize: 13)),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const TermsAndConditionsPage()));
                              },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(AppLocalizations.of(context)?.termsAndConditionsTitle ?? 'Terms and Conditions', style: const TextStyle(decoration: TextDecoration.underline, fontSize: 13, color: mediumBrown, fontWeight: FontWeight.bold)),
                            ),
                            Text(AppLocalizations.of(context)?.andText ?? ' and ', style: const TextStyle(fontSize: 13)),
                            TextButton(
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(builder: (context) => const PrivacyPolicyPage()));
                              },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(AppLocalizations.of(context)?.privacyPolicy ?? 'Privacy Policy', style: const TextStyle(decoration: TextDecoration.underline, fontSize: 13, color: mediumBrown, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 20),
                      Center(
                        child: ElevatedButton(
                          onPressed: _isAgreed ? _handleRegister : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: mediumBrown,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                            elevation: 4,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text(AppLocalizations.of(context)?.registerBtn ?? 'Register', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  Future<void> _handleClose() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Discard Changes?'),
        content: const Text('Are you sure you want to close this form? Any unsaved data will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      Navigator.pop(context);
    }
  }



  Widget _buildMembershipTypeSelector(bool isTa) {

    return Container(

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(

        color: _isPrivilege ? const Color(0xFFFFFDF5) : Colors.white,

        borderRadius: BorderRadius.circular(14),

        border: Border.all(

          color: _isPrivilege ? const Color(0xFFC49A3C) : Colors.grey.shade300,

          width: _isPrivilege ? 1.5 : 1.0,

        ),

        boxShadow: [

          BoxShadow(

            color: Colors.black.withValues(alpha: 0.04),

            blurRadius: 8,

            offset: const Offset(0, 2),

          ),

        ],

      ),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          Row(

            children: [

              Container(

                padding: const EdgeInsets.all(8),

                decoration: BoxDecoration(

                  color: _isPrivilege ? const Color(0xFFFFF8E1) : const Color(0xFF5D1712).withValues(alpha: 0.1),

                  borderRadius: BorderRadius.circular(8),

                ),

                child: Icon(

                  _isPrivilege ? Icons.workspace_premium : Icons.person_outline,

                  size: 22,

                  color: _isPrivilege ? const Color(0xFFC49A3C) : const Color(0xFF5D1712),

                ),

              ),

              const SizedBox(width: 12),

              Expanded(

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Text(

                      isTa ? 'à®‰à®±à¯à®ªà¯à®ªà®¿à®©à®°à¯ à®µà®•à¯ˆ à®¤à¯‡à®°à¯à®µà¯ (Membership Type)' : 'Membership Type Selection',

                      style: const TextStyle(

                        fontSize: 15,

                        fontWeight: FontWeight.bold,

                        color: primaryBrown,

                      ),

                    ),

                    Text(

                      isTa

                          ? 'à®…à®©à¯ˆà®¤à¯à®¤à¯ à®‰à®±à¯à®ªà¯à®ªà®¿à®©à®°à¯à®•à®³à¯à®®à¯ à®šà®¿à®±à®ªà¯à®ªà¯ à®‰à®±à¯à®ªà¯à®ªà®¿à®©à®°à¯à®•à®³à¯ à®…à®²à¯à®². à®ªà¯Šà®°à¯à®¤à¯à®¤à®®à®¾à®© à®µà®•à¯ˆà®¯à¯ˆà®¤à¯ à®¤à¯‡à®°à¯à®¨à¯à®¤à¯†à®Ÿà¯à®•à¯à®•à®µà¯à®®à¯.'

                          : 'Not all members are privilege members. Choose the appropriate membership type.',

                      style: const TextStyle(fontSize: 12, color: Colors.black54),

                    ),

                  ],

                ),

              ),

            ],

          ),

          const SizedBox(height: 16),

          Row(

            children: [

              Expanded(

                child: InkWell(

                  onTap: () => setState(() => _isPrivilege = false),

                  borderRadius: BorderRadius.circular(10),

                  child: Container(

                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

                    decoration: BoxDecoration(

                      color: !_isPrivilege ? const Color(0xFF5D1712).withValues(alpha: 0.08) : Colors.grey.shade50,

                      borderRadius: BorderRadius.circular(10),

                      border: Border.all(

                        color: !_isPrivilege ? const Color(0xFF5D1712) : Colors.grey.shade300,

                        width: !_isPrivilege ? 1.8 : 1.0,

                      ),

                    ),

                    child: Row(

                      children: [

                        Icon(

                          !_isPrivilege ? Icons.radio_button_checked : Icons.radio_button_off,

                          color: !_isPrivilege ? const Color(0xFF5D1712) : Colors.grey,

                          size: 20,

                        ),

                        const SizedBox(width: 10),

                        Expanded(

                          child: Column(

                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [

                              Text(

                                isTa ? 'à®µà®´à®•à¯à®•à®®à®¾à®© à®‰à®±à¯à®ªà¯à®ªà®¿à®©à®°à¯' : 'Standard Member',

                                style: TextStyle(

                                  fontWeight: FontWeight.bold,

                                  fontSize: 13.5,

                                  color: !_isPrivilege ? const Color(0xFF5D1712) : Colors.black87,

                                ),

                              ),

                              Text(

                                isTa ? 'à®¨à®¿à®°à®¨à¯à®¤à®° à®Žà®£à¯ à®®à®Ÿà¯à®Ÿà¯à®®à¯‡ (Non-Privilege)' : 'Permanent Member ID only',

                                style: const TextStyle(fontSize: 11, color: Colors.black54),

                              ),

                            ],

                          ),

                        ),

                      ],

                    ),

                  ),

                ),

              ),

              const SizedBox(width: 12),

              Expanded(

                child: InkWell(

                  onTap: () => setState(() => _isPrivilege = true),

                  borderRadius: BorderRadius.circular(10),

                  child: Container(

                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

                    decoration: BoxDecoration(

                      color: _isPrivilege ? const Color(0xFFFFF8E1) : Colors.grey.shade50,

                      borderRadius: BorderRadius.circular(10),

                      border: Border.all(

                        color: _isPrivilege ? const Color(0xFFC49A3C) : Colors.grey.shade300,

                        width: _isPrivilege ? 1.8 : 1.0,

                      ),

                    ),

                    child: Row(

                      children: [

                        Icon(

                          _isPrivilege ? Icons.radio_button_checked : Icons.radio_button_off,

                          color: _isPrivilege ? const Color(0xFFC49A3C) : Colors.grey,

                          size: 20,

                        ),

                        const SizedBox(width: 10),

                        Expanded(

                          child: Column(

                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [

                              Row(

                                children: [

                                  Text(

                                    isTa ? 'à®šà®¿à®±à®ªà¯à®ªà¯ à®‰à®±à¯à®ªà¯à®ªà®¿à®©à®°à¯' : 'Privilege Member',

                                    style: TextStyle(

                                      fontWeight: FontWeight.bold,

                                      fontSize: 13.5,

                                      color: _isPrivilege ? const Color(0xFF8D6E18) : Colors.black87,

                                    ),

                                  ),

                                  const SizedBox(width: 6),

                                  Container(

                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),

                                    decoration: BoxDecoration(

                                      color: const Color(0xFFC49A3C),

                                      borderRadius: BorderRadius.circular(4),

                                    ),

                                    child: const Text(

                                      'PRV ID',

                                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.white),

                                    ),

                                  ),

                                ],

                              ),

                              Text(

                                isTa ? 'à®¨à®¿à®°à®¨à¯à®¤à®° à®Žà®£à¯ + à®šà®¿à®±à®ªà¯à®ªà¯ à®Žà®£à¯ (Dual ID)' : 'Dual ID: Permanent + Sequential PRV ID',

                                style: TextStyle(

                                  fontSize: 11,

                                  color: _isPrivilege ? const Color(0xFF8D6E18) : Colors.black54,

                                ),

                              ),

                            ],

                          ),

                        ),

                      ],

                    ),

                  ),

                ),

              ),

            ],

          ),

        ],

      ),

    );

  }



  Widget _buildExitButton() {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _handleClose,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.4),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(Icons.close, color: primaryBrown, size: 20),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(IconData icon, String title, {Widget? trailing}) {
    final bool hasAsterisk = title.contains('*');
    final String cleanTitle = title.replaceAll('*', '').trim();
    String translatedTitle = cleanTitle;
    final loc = AppLocalizations.of(context);
    if (loc != null) {
      if (cleanTitle == 'Family Member Details' || cleanTitle == 'Basic Details') translatedTitle = loc.basicDetails ?? cleanTitle;
      else if (cleanTitle == 'Education & Career Details') translatedTitle = loc.educationCareerDetails ?? cleanTitle;
      else if (cleanTitle == 'Native Address') translatedTitle = loc.nativeAddress ?? cleanTitle;
      else if (cleanTitle == 'Current Address') translatedTitle = loc.currentAddress ?? cleanTitle;
      else if (cleanTitle == 'Family Details') translatedTitle = loc.familyDetails ?? cleanTitle;
      else if (cleanTitle == 'Documents') translatedTitle = loc.documents ?? cleanTitle;
      else if (cleanTitle == 'Terms and Conditions') translatedTitle = loc.termsAndConditionsTitle ?? cleanTitle;
    }
    return Container(
      padding: const EdgeInsets.only(left: 0, bottom: 8),
      margin: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 20,
            decoration: BoxDecoration(
              color: accentGold,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, color: primaryBrown, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: hasAsterisk
                ? Text.rich(
                    TextSpan(
                      text: '$translatedTitle ',
                      children: const [
                        TextSpan(
                          text: '*',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: primaryBrown,
                    ),
                  )
                : Text(
                    translatedTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: primaryBrown,
                    ),
                  ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildResponsiveRow(bool isMobile, List<Widget> children) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children
            .where((c) => c is! Spacer)
            .map((c) => Padding(padding: const EdgeInsets.only(bottom: 16), child: c))
            .toList(),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children.map((c) {
          if (c is Spacer) return c;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: c,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller, bool isMobile, {String? hint, FocusNode? focusNode, TextInputType? keyboardType, bool readOnly = false, int? maxLength, Key? fieldKey, AutovalidateMode? autovalidateMode}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label),
        const SizedBox(height: 6),
        TextFormField(
          key: fieldKey,
          controller: controller,
          focusNode: focusNode,
          keyboardType: keyboardType,
          readOnly: readOnly,
          maxLength: maxLength,
          autovalidateMode: autovalidateMode ?? AutovalidateMode.onUserInteraction,
          inputFormatters: (keyboardType == TextInputType.phone || keyboardType == TextInputType.number)
              ? [FilteringTextInputFormatter.digitsOnly]
              : (((label.contains('Name') || label.contains('Thottam') || label.contains('Valuvu')) && !label.contains('Street') && !label.contains('Village')) ? [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s\.]'))] : null),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: const Color(0xFF333333)),
          validator: (value) {
            final val = value ?? '';
            if (val.isNotEmpty && val.trim().isEmpty) {
              return 'Cannot contain only spaces';
            }
            if (val != val.trim()) {
              return 'Leading or trailing spaces are not allowed';
            }
            if (label.contains('Name') && !label.contains('Street') && !label.contains('Village')) {
              if (val.trim().isEmpty && _showMandatoryErrors) return 'Please fill this field';
              if (val.trim().isNotEmpty && val.trim().length < 3) return 'Name must be at least 3 characters';
              if (val.trim().isNotEmpty && !RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(val.trim())) return 'Only letters, spaces, and dots allowed';
              if (val.trim().isNotEmpty && !RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Name must contain at least one letter';
            }
            if ((label.contains('Thottam') || label.contains('Valuvu')) && val.trim().isNotEmpty) {
              if (val.trim().length < 2) return 'Must be at least 2 characters';
              if (!RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(val.trim())) return 'Only letters, spaces, and dots allowed';
              if (!RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Must contain at least one letter';
            }
            if ((label.contains('Education') || label.contains('Profession') || label.contains('District') || label.contains('Taluk') || label.contains('Panchayat') || label.contains('Village')) && val.trim().isNotEmpty) {
              if (val.trim().length < 2) return 'Must be at least 2 characters';
              if (!RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Must contain at least one letter';
            }
            if (label.contains('Phone')) {
              if (val.isEmpty) return _showMandatoryErrors ? 'Please fill this field' : null;
              if (val.length < 10) return 'Phone number should contain 10 digits.';
              if (_phoneExists) return 'Phone number already exist.';
            }
            if ((label.toLowerCase().contains('pin code') || label.toLowerCase().contains('zip')) && val.isNotEmpty) {
              if (identical(controller, _currZipController) && _selectedCurrentAddressType == 'NRI') {
                final nriErr = _validateNriPostalCode(val, _selectedCountry, _selectedCurrState, _selectedCurrCity);
                if (nriErr != null) return nriErr;
              } else {
                if (!RegExp(r'^[0-9]+$').hasMatch(val)) return 'Only numbers allowed';
                if (label.toLowerCase().contains('pin code') && val.length != 6) return 'Pin Code must be 6 digits';
                if (int.tryParse(val) == 0) return 'Invalid PIN code';
                final bool isTamilNaduPin = identical(controller, _pinCodeController) ||
                    (identical(controller, _currPinCodeController) && _selectedCurrentAddressType == 'Tamil Nadu');
                if (isTamilNaduPin && !val.startsWith('6')) {
                  return 'Tamil Nadu PIN code must start with 6';
                }
                if (identical(controller, _currZipController) && _selectedCurrentAddressType == 'Other State') {
                  final pinErr = _validateOtherStatePin(val, _selectedCurrState, _selectedCurrCity);
                  if (pinErr != null) return pinErr;
                }
              }
            }
            if (label.contains('*') && val.trim().isEmpty && _showMandatoryErrors) {
              return 'Please fill this field';
            }
            if ((label.contains('Street Name') || label.contains('Full Address')) && val.trim().isNotEmpty) {
              if (val.trim().length < 4) return 'Address is too short';
              if (RegExp(r'^[^a-zA-Z0-9]+$').hasMatch(val.trim())) return 'Please enter a valid address';
              if (!RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Must contain at least one letter';
            }
            if ((label.contains('Manual') || label.contains('Enter')) && val.trim().isNotEmpty) {
              if (RegExp(r'^[^a-zA-Z0-9]+$').hasMatch(val.trim())) return 'Please enter a valid name';
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: hint ?? '',
            counterText: "", // Hide character counter
            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
            fillColor: Colors.white.withOpacity(0.9),
            filled: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor, width: 1.5)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor, width: 1.5)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: mediumBrown, width: 1.5)),
          ),
        ),
      ],
    );
  }

  Widget _buildIntlPhoneField(String label, TextEditingController controller, bool isMobile, {String? hint, FocusNode? focusNode, Key? fieldKey}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label),
        const SizedBox(height: 6),
        CustomPhoneField(
          fieldKey: fieldKey,
          label: '', // Label is already built above in this method, so pass empty or skip
          controller: controller,
          focusNode: focusNode,
          hint: hint,
          validator: (value) {
            final val = controller.text;
            if (val.isEmpty) return _showMandatoryErrors ? 'Please fill this field' : null;
            if (_phoneExists) return 'Phone number already exist.';
            return null;
          },
          initialCountryCode: _phoneCountryCode,
          onCountryChanged: (c) {
            setState(() {
              _phoneCountryCode = c.code;
              _phoneCountryDialCode = '+${c.dialCode}';
              _phoneController.clear();
              if (_whatsappSameAsPhone) {
                _whatsappCountryCode = c.code;
                _whatsappCountryDialCode = '+${c.dialCode}';
                _whatsappController.clear();
              }
            });
          },
        ),
      ],
    );
  }

  Widget _buildDatePickerField(String label, TextEditingController controller, bool isMobile, {FocusNode? focusNode}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          readOnly: true,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: const Color(0xFF333333)),
          validator: (value) {
            if (label.contains('*') && (value == null || value.isEmpty) && _showMandatoryErrors) {
              return 'Please select date';
            }
            if (value != null && value.isNotEmpty) {
              try {
                final parts = value.split('-');
                if (parts.length == 3) {
                  final date = parts[0].length == 4
                      ? DateTime.parse(value)
                      : DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  if (date.isAfter(today)) {
                    return 'Date of Birth cannot be a future date';
                  }
                  int age = now.year - date.year;
                  if (now.month < date.month || (now.month == date.month && now.day < date.day)) {
                    age--;
                  }
                  if (age < 18) {
                    return 'Member must be at least 18 years old';
                  }
                }
              } catch (e) {
                // ignore
              }
            }
            return null;
          },
          decoration: InputDecoration(
            hintText: 'dd-mm-yyyy',
            suffixIcon: const Icon(Icons.calendar_today, size: 18, color: mediumBrown),
            fillColor: Colors.white.withOpacity(0.9),
            filled: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor, width: 1.5)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor, width: 1.5)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: mediumBrown, width: 1.5)),
          ),
          onTap: () async {
            final now = DateTime.now();
            DateTime initial = now;
            if (controller.text.isNotEmpty) {
              try {
                final parts = controller.text.split('-');
                if (parts.length == 3) {
                  final parsed = parts[0].length == 4
                      ? DateTime.parse(controller.text)
                      : DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
                  initial = parsed;
                }
              } catch (_) {}
            }
            DateTime? pickedDate = await showDatePicker(
              context: context,
              initialDate: initial.isAfter(now) ? now : initial,
              firstDate: DateTime(1900),
              lastDate: now,
            );
            if (pickedDate != null) {
              setState(() {
                String day = pickedDate.day.toString().padLeft(2, '0');
                String month = pickedDate.month.toString().padLeft(2, '0');
                controller.text = "$day-$month-${pickedDate.year}";
              });
            }
          },
        ),
      ],
    );
  }

  Widget _buildGenderSelector(bool isMobile, {FocusNode? focusNode}) {
    return Focus(
      focusNode: focusNode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabelText('Gender *'),
          const SizedBox(height: 4),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildRadioOption('Male'),
              _buildRadioOption('Female'),
              _buildRadioOption('Others'),
            ],
          ),
          if (_selectedGender == null && _showMandatoryErrors)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text('Please select an option', style: TextStyle(color: Colors.red[700], fontSize: 11)),
            ),
        ],
      ),
    );
  }

  Widget _buildRadioOption(String label) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => setState(() => _selectedGender = label),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Radio<String>(
              value: label, 
              groupValue: _selectedGender, 
              onChanged: (v) => setState(() => _selectedGender = v),
              activeColor: primaryBrown,
            ),
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownField(String label, List<String> options, bool isMobile, {String? value, ValueChanged<String?>? onChanged, FocusNode? focusNode}) {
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
      validator: (val) {
        if (label.contains('*') && (val == null || val.isEmpty) && _showMandatoryErrors) {
          return 'Please select an option';
        }
        return null;
      },
    );
  }

  Widget _buildEmailField(bool isMobile, {FocusNode? focusNode}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText('Email'),
        const SizedBox(height: 6),
        TextFormField(
          key: _emailFieldKey,
          controller: _emailController,
          focusNode: focusNode,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (value) {
            final raw = value ?? '';
            if (raw.isNotEmpty && raw.trim().isEmpty) return 'Cannot contain only spaces';
            if (raw != raw.trim()) return 'Leading or trailing spaces are not allowed';
            final val = raw.trim();
            if (val.isEmpty) return null;
            if (RegExp(r'[A-Z]').hasMatch(val)) return 'Email must be in lowercase only';
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val)) return 'Invalid email';
            if (_emailExists) return 'Email already exists.';
            return null;
          },
          maxLength: 100,
          decoration: InputDecoration(
            counterText: "",
            hintText: 'Email address',
            hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
            fillColor: Colors.white.withOpacity(0.9),
            filled: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor, width: 1.5)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor, width: 1.5)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: mediumBrown, width: 1.5)),
          ),
        ),
      ],
    );
  }

  Widget _buildWhatsAppField(bool isMobile, {FocusNode? focusNode}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildLabelText('WhatsApp Number *'),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: _whatsappSameAsPhone, 
                    onChanged: (v) {
                      setState(() {
                        _whatsappSameAsPhone = v!;
                        if (_whatsappSameAsPhone) {
                          _whatsappController.text = _phoneController.text;
                          _whatsappCountryCode = _phoneCountryCode;
                          _whatsappCountryDialCode = _phoneCountryDialCode;
                          _whatsappExists = _phoneExists;
                        }
                      });
                      _whatsappFieldKey.currentState?.validate();
                      if (_whatsappSameAsPhone && _whatsappController.text.length == 10) {
                        _checkExistence(whatsapp: _whatsappController.text);
                      }
                    }, 
                    activeColor: primaryBrown
                  ),
                ),
                const SizedBox(width: 4),
                const Text('Same as Phone', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 2),
        CustomPhoneField(
          fieldKey: _whatsappFieldKey,
          label: '', // Handled above
          controller: _whatsappController,
          focusNode: focusNode,
          initialCountryCode: _whatsappCountryCode,
          readOnly: _whatsappSameAsPhone,
          onCountryChanged: (c) {
            setState(() {
              _whatsappCountryCode = c.code;
              _whatsappCountryDialCode = '+${c.dialCode}';
              _whatsappController.clear();
              _whatsappExists = false;
            });
          },
          validator: (value) {
            final val = (value ?? '').trim();
            if (val.isEmpty) return _showMandatoryErrors ? 'Please fill this field' : null;
            if (_whatsappExists) return 'WhatsApp number already exist.';
            return null;
          },
        ),
      ],
    );
  }

  Widget _buildRadioField(String label, List<String> options, bool isMobile, {String? value, ValueChanged<String?>? onChanged, FocusNode? focusNode}) {
    return Focus(
      focusNode: focusNode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabelText(label),
          const SizedBox(height: 4),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: options.map((o) => MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => onChanged?.call(o),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Radio<String>(
                      value: o,
                      groupValue: value,
                      onChanged: onChanged,
                      activeColor: primaryBrown,
                    ),
                      Builder(
                        builder: (context) {
                          String display = o;
                          final loc = AppLocalizations.of(context);
                          if (loc != null) {
                            if (o == 'Male') display = loc.maleLabel ?? o;
                            else if (o == 'Female') display = loc.femaleLabel ?? o;
                            else if (o == 'Others' || o == 'Other') display = loc.otherLabel ?? o;
                            else if (o == 'Yes') display = loc.yesLabel ?? o;
                            else if (o == 'No') display = loc.noLabel ?? o;
                            else if (o == 'Alive') display = loc.aliveLabel ?? o;
                            else if (o == 'Dead') display = loc.deadLabel ?? o;
                            else if (o == 'Tamil Nadu') display = loc.tamilNaduLabel ?? o;
                            else if (o == 'Other State') display = loc.otherStateLabel ?? o;
                            else if (o == 'NRI') display = loc.nriLabel ?? o;
                          }
                          return Text(display, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500));
                        }
                      ),
                  ],
                ),
              ),
            )).toList(),
          ),
          if (label.contains('*') && (value == null || value.isEmpty) && _showMandatoryErrors)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text('Please select an option', style: TextStyle(color: Colors.red[700], fontSize: 11)),
            ),
        ],
      ),
    );
  }

  Widget _buildFileUploadField(String label, bool isMobile) {
    XFile? selectedFile;
    if (label.contains('Passport')) selectedFile = _memberImage;
    else if (label.contains('Community')) selectedFile = _communityCert;

    Widget? previewWidget;
    if (selectedFile != null) {
      String fileName = selectedFile.name;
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
            future: selectedFile.readAsBytes(),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image.memory(
                    snapshot.data!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => const Icon(Icons.image, size: 30, color: accentGold),
                  ),
                );
              }
              return const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.image, size: 30, color: accentGold),
              );
            },
          );
        } else {
          previewWidget = ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.file(File(selectedFile.path), width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.image, size: 30, color: accentGold)));
        }
      }
    }

    final bool isPassport = label.contains('Passport') || label.contains('Photo');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label),
        const SizedBox(height: 6),
        Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: (label.contains('*') && selectedFile == null && _showMandatoryErrors)
                  ? Colors.red.shade600
                  : (selectedFile != null ? accentGold : borderColor),
              width: 1.5,
            ),
            boxShadow: selectedFile != null ? [
              BoxShadow(color: accentGold.withOpacity(0.1), blurRadius: 4, spreadRadius: 1)
            ] : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _handleRegistrationFileTap(label, isPassport),
                    child: Row(
                      children: [
                        if (previewWidget != null) ...[
                          previewWidget!,
                          const SizedBox(width: 12),
                        ] else ...[
                          Icon(selectedFile != null ? Icons.check_circle : Icons.cloud_upload_outlined,
                            size: 20, color: selectedFile != null ? accentGold : Colors.grey),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            selectedFile != null ? selectedFile!.name : (AppLocalizations.of(context)?.chooseFile ?? 'Choose file...'),
                            style: TextStyle(
                              color: selectedFile != null ? Colors.black87 : Colors.grey[600],
                              fontSize: 13,
                              fontWeight: selectedFile != null ? FontWeight.w500 : FontWeight.normal,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (selectedFile != null) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Preview',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _previewSelectedFile(selectedFile!),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        shape: BoxShape.circle,
                        border: Border.all(color: accentGold.withOpacity(0.5)),
                      ),
                      child: const Icon(Icons.visibility_outlined, color: mediumBrown, size: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Download',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _downloadSelectedFile(selectedFile!),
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
                        if (label.contains('Passport')) _memberImage = null;
                        else if (label.contains('Community')) _communityCert = null;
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
        if (label.contains('*') && selectedFile == null && _showMandatoryErrors)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4),
            child: Text('Please select a file', style: TextStyle(color: Colors.red[700], fontSize: 11)),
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
      } else {
        final savePath = await fp_pkg.FilePicker.saveFile(
          dialogTitle: 'Save Document',
          fileName: file.name,
          bytes: bytes,
        );
        if (savePath != null && savePath.isNotEmpty) {
          final outFile = File(savePath);
          await outFile.writeAsBytes(bytes);
        }
      }
    } catch (e) {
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
                        color: isPdf ? Colors.red : accentGold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          file.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: primaryBrown),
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
                          backgroundColor: primaryBrown,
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
    } catch (e) {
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

  Future<void> _handleRegistrationFileTap(String label, bool isPassport) async {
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
                          _pickRegistrationFile(label, isPassport);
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
      await _pickRegistrationFile(label, isPassport);
    }
  }

  Future<void> _pickRegistrationFile(String label, bool isPassport) async {
    final allowedExtensions = isPassport ? ['jpg', 'jpeg', 'png', 'webp'] : ['jpg', 'jpeg', 'png', 'pdf'];
    final result = await fp_pkg.FilePicker.pickFiles(
      type: fp_pkg.FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: kIsWeb,
    );
    if (result != null && result.files.isNotEmpty && (result.files.single.path != null || result.files.single.bytes != null)) {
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
        final xFile = file.path != null ? XFile(file.path!, name: file.name) : XFile.fromData(file.bytes!, name: file.name);
        if (label.contains('Passport')) _memberImage = xFile;
        else if (label.contains('Community')) _communityCert = xFile;
      });
    }
  }

  Widget _buildTextArea(String label, TextEditingController controller, bool isMobile, {FocusNode? focusNode}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabelText(label),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            maxLines: 4,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) {
              final raw = value ?? '';
              if (raw.isNotEmpty && raw.trim().isEmpty) return 'Cannot contain only spaces';
              if (raw != raw.trim()) return 'Leading or trailing spaces are not allowed';
              final val = raw.trim();
              if (label.contains('*') && val.isEmpty && _showMandatoryErrors) {
                return 'Please fill this field';
              }
              if (label.contains('Full Address') && val.isNotEmpty) {
                if (val.length < 4) return 'Address is too short';
                if (RegExp(r'^[^a-zA-Z0-9]+$').hasMatch(val)) return 'Please enter a valid address';
                if (!RegExp(r'[a-zA-Z]').hasMatch(val)) return 'Must contain at least one letter';
              }
              return null;
            },
            decoration: InputDecoration(
              fillColor: Colors.white.withOpacity(0.9),
              filled: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor, width: 1.5)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor, width: 1.5)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: mediumBrown, width: 1.5)),
            ),
          ),
        ],
      ),
    );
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
    _specializationController.dispose();
    _qualificationsController.dispose();
    _workplaceController.dispose();
    _experienceController.dispose();
    _bioSummaryController.dispose();
    _publishCommentsController.dispose();
    super.dispose();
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
      else if (baseLabel == 'Enter Education') translatedLabel = Localizations.localeOf(context).languageCode == 'ta' ? 'கல்வியை உள்ளிடவும்' : baseLabel;
      else if (baseLabel == 'Enter Profession') translatedLabel = Localizations.localeOf(context).languageCode == 'ta' ? 'தொழிலை உள்ளிடவும்' : baseLabel;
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
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: const Color(0xFF333333)),
      );
    }
    return Text(translatedLabel, style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700, color: const Color(0xFF333333)));
  }
}

