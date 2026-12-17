import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show FilteringTextInputFormatter, rootBundle;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl_phone_field/countries.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart' as fp_pkg;
import 'package:image_picker/image_picker.dart' as img_picker;
import 'package:cross_file/cross_file.dart';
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
import '../../l10n/app_localizations.dart';
import 'add_family_member_form.dart';

class UpdateFamilyMemberForm extends StatefulWidget {
  final Map<String, dynamic> memberData;
  final int submitterRole;
  final VoidCallback onUpdate;

  const UpdateFamilyMemberForm({super.key, required this.memberData, required this.submitterRole, required this.onUpdate});

  @override
  State<UpdateFamilyMemberForm> createState() => _UpdateFamilyMemberFormState();
}

class _UpdateFamilyMemberFormState extends State<UpdateFamilyMemberForm> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;
  
  // Design Colors
  static const Color primaryBrown = const Color(0xFF2D1B18);
  static const Color mediumBrown = const Color(0xFF3E2723);
  static const Color accentGold = const Color(0xFFC5A028);
  static const Color glassWhite = Color(0xA6FFFFFF);
  static const Color borderColor = const Color(0xFFE0E0E0);

  // Controllers
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _dobController = TextEditingController();
  final _valuvuController = TextEditingController();
  final _thottamController = TextEditingController();
  final _professionController = TextEditingController();
  
  // Husband Details
  final _husbandNameController = TextEditingController();
  final _husbandDobController = TextEditingController();
  final _husbandMobileController = TextEditingController();

  // Wife Details (for Married Brother / Son)
  final _wifeNameController = TextEditingController();
  final _wifeDobController = TextEditingController();
  final _wifeMobileController = TextEditingController();
  
  // Address Controllers
  final _streetController = TextEditingController();
  final _pinCodeController = TextEditingController();
  
  final _currStreetController = TextEditingController();
  final _currPinCodeController = TextEditingController();
  final _currFullAddressController = TextEditingController();

  // State Variables
  bool _phoneExists = false;
  String _initialPhone = '';
  final _phoneFieldKey = GlobalKey<FormFieldState>();
  bool _emailExists = false;
  String _initialEmail = '';
  final _emailFieldKey = GlobalKey<FormFieldState<String>>();
  
  String? _selectedRelationship;
  String? _selectedGender;
  String? _selectedBloodGroup;
  String? _selectedMarried;
  String? _selectedEducation;
  String? _selectedProfession;
  bool _isProfilePublished = false;
  String? _publishOption; // 'Yes' or 'No'
  final _specializationController = TextEditingController();
  final _qualificationsController = TextEditingController();
  final _workplaceController = TextEditingController();
  final _experienceController = TextEditingController();
  final _bioSummaryController = TextEditingController();
  final _publishCommentsController = TextEditingController();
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
  String _selectedAliveStatus = 'Alive';
  String? _selectedHusbandKulam;
  final _customHusbandKulamController = TextEditingController();
  String? _selectedWifeKulam;
  final _customWifeKulamController = TextEditingController();
  bool _wasAlreadyMarried = false;
  String? _selectedKulam;
  final _customKulamController = TextEditingController();
  final _customEducationController = TextEditingController();
  final _customProfessionController = TextEditingController();

  bool get _isKulamSelectable {
    final r = _selectedRelationship?.trim().toLowerCase();
    return r == 'wife' ||
           r == 'son-in-law' ||
           r == 'son in law' ||
           r == 'daughter-in-law' ||
           r == 'daughter in law';
  }

  XFile? _memberImage;
  XFile? _communityCert;
  bool _currSameAsNative = false;
  bool _removeMemberImage = false;
  bool _removeCommunityCert = false;
  bool _photoError = false;

  bool get _hasValidMemberPhoto {
    if (_memberImage != null) return true;
    if (_removeMemberImage) return false;
    final existingUrl = widget.memberData['Memberimage'] ?? widget.memberData['member_image'] ?? widget.memberData['memberimage'] ?? widget.memberData['passport_photo'];
    if (existingUrl == null) return false;
    final s = existingUrl.toString().trim();
    return s.isNotEmpty && s != 'null' && s != 'None' && s != 'No image';
  }

  bool _isAgreed = false;
  bool _whatsappSameAsPhone = false;
  String _phoneCountryCode = 'IN';
  String _whatsappCountryCode = 'IN';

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
  final List<String> _relationships = ['Head','Grand Father','Grand Mother','Father','Mother','Husband','Wife','Son','Daughter','Son-in-law','Daughter-in-law','Brother','Sister','Other'];
  final List<String> _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];
  final List<String> _educations = kEducationOptions;
  final List<String> _professions = kProfessionOptions;
  final List<String> _kulams = ['Poondurai Kaadai', 'Aanthuvan Kulam', 'Azhagu Kulam', 'Aathe Kulam', 'Aanthai Kulam', 'Aadar Kulam', 'Aavan Kulam', 'Eenjan Kulam', 'Ozukkar Kulam', 'Oothaalar Kulam', 'Kannakkan Kulam', 'Kannan Kulam', 'Kannaanthai Kulam', 'Kaadai Kulam', 'Kaari Kulam', 'Keeran Kulam', 'Kuzhlaayan Kulam', 'Koorai Kulam', 'Koovendhar Kulam', 'Saathanthai Kulam', 'Sellan Kulam', 'Semban Kulam', 'Sembuthan Kulam', 'Senkannan Kulam', 'Senkannier Kulam', 'Sevvaayar Kulam', 'Cheran Kulam', 'Chedan Kulam', 'Dananjayan Kulam', 'Thazhinji Kulam', 'Thooran Kulam', 'Devendran Kulam', 'Thoodar Kulam', 'Neerunniyar Kulam', 'Pavazhalar Kulam', 'Panayan Kulam', 'Pathuman Kulam', 'Payiran Kulam', 'Panagkaadar Kulam', 'Pathariar Kulam', 'Pandiyan Kulam', 'Pillar Kulam', 'Poosan Kulam', 'Poochanthai Kulam', 'Periyan Kulam', 'Perunkudiyaan Kulam', 'Porulaanthai Kulam', 'Ponnar Kulam', 'Maniyan Kulam', 'Mayilar Kulam', 'Maadar Kulam', 'Mutthan Kulam', 'Muzhukathan Kulam', 'Medhi Kulam', 'Vannakkan Kulam', 'Villiyar Kulam', 'Vilayan Kulam', 'Vizhiyar Kulam', 'Venduvan Kulam', 'Vennag Kulam', 'Vellampar Kulam', 'Others'];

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

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _attachNativeUnlockListeners();
    
    _initialPhone = widget.memberData['Phonenumber']?.toString().trim() ?? '';
    _initialEmail = (widget.memberData['Email'] ?? '').toString().trim().toLowerCase();
    
    _phoneController.addListener(() {
      if (_whatsappSameAsPhone && _whatsappController.text != _phoneController.text) {
        _whatsappController.text = _phoneController.text;
      }
      final currentPhone = _phoneController.text.trim();
      
      if (currentPhone.length == 10 && currentPhone != _initialPhone) {
        _checkExistence(currentPhone);
      } else {
        if (_phoneExists) setState(() => _phoneExists = false);
      }
    });

    _emailController.addListener(() {
      final currentEmail = _emailController.text.trim();
      if (currentEmail.isNotEmpty &&
          RegExp(r'^[\w\.\-\+]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(currentEmail) &&
          currentEmail.toLowerCase() != _initialEmail) {
        _checkEmailExistence(currentEmail);
      } else if (_emailExists) {
        setState(() => _emailExists = false);
        _emailFieldKey.currentState?.validate();
      }
    });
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
            border: Border.all(color: _currSameAsNative ? accentGold : Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
            color: _currSameAsNative ? accentGold.withOpacity(0.08) : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: _currSameAsNative,
                  activeColor: accentGold,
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
              Text('Same as Native', style: TextStyle(color: accentGold, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _checkExistence(String phone) async {
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.checkExistence),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': phone,
          'exclude_id': widget.memberData['Id'],
          'family_id': widget.memberData['Existfamilyid'] ?? widget.memberData['Familymembershipid'],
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
        _emailFieldKey.currentState?.validate();
      }
      return;
    }
    try {
      final response = await http.post(
        Uri.parse(ApiConfig.checkExistence),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': trimmed,
          'exclude_id': widget.memberData['Id'],
        }),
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

  void _loadInitialData() async {
    final d = widget.memberData;
    _nameController.text = d['Name'] ?? '';
    _phoneController.text = d['Phonenumber']?.toString() ?? '';
    _emailController.text = d['Email'] ?? '';
    _whatsappController.text = d['Whatsappnumber']?.toString() ?? '';
    
    final mDial = d['mobile_country_code']?.toString();
    if (mDial != null && mDial.isNotEmpty) {
      final cleanDial = mDial.replaceAll('+', '');
      try {
        final c = countries.firstWhere((element) => element.dialCode == cleanDial);
        _phoneCountryCode = c.code;
      } catch (_) {}
    }
    
    final wDial = d['whatsapp_country_code']?.toString();
    if (wDial != null && wDial.isNotEmpty) {
      final cleanDial = wDial.replaceAll('+', '');
      try {
        final c = countries.firstWhere((element) => element.dialCode == cleanDial);
        _whatsappCountryCode = c.code;
      } catch (_) {}
    }
    
    _dobController.text = d['Dob'] ?? '';
    _valuvuController.text = d['Valuvu']?.toString() ?? '';
    _thottamController.text = d['Thottam'] ?? '';
    _husbandNameController.text = d['husband_name'] ?? '';
    _husbandDobController.text = d['husband_dob'] ?? '';
    _husbandMobileController.text = d['husband_mobile'] ?? '';
    final hk = (d['husband_kulam']?.toString() ?? '').trim();
    _selectedMarried = (d['Married'] == 'Yes' || d['Married'] == 'yes') ? 'Yes' : (d['Married']?.toString().isNotEmpty == true ? 'No' : null);
    _selectedAliveStatus = (d['is_dead'] == 0 || d['is_dead'] == '0' || d['is_dead'] == null || d['is_dead'].toString().toLowerCase() == 'alive') ? 'Alive' : 'Dead';
    String normalizedHk = hk;
    if (normalizedHk == 'Sengkannan Kulam') normalizedHk = 'Senkannan Kulam';
    if (normalizedHk == 'Senkunnier Kulam') normalizedHk = 'Senkannier Kulam';
    _selectedHusbandKulam = _kulams.contains(normalizedHk) ? normalizedHk : null;
    
    final rawRole = (d['MemberRole']?.toString() ?? '').trim();
    // Normalize common variations
    String normalizedRole = rawRole;
    if (rawRole.toLowerCase() == 'grandfather') normalizedRole = 'Grand Father';
    if (rawRole.toLowerCase() == 'grandmother') normalizedRole = 'Grand Mother';
    
    // Case-insensitive search in _relationships
    String? found = _relationships.cast<String?>().firstWhere(
      (r) => r!.toLowerCase() == normalizedRole.toLowerCase(),
      orElse: () => null,
    );
    
    _selectedRelationship = found ?? (_relationships.contains(normalizedRole) ? normalizedRole : null);
    
    String? rawGender = d['Gender']?.toString().trim();
    if (rawGender != null && rawGender.isNotEmpty) {
      if (rawGender.toLowerCase() == 'female') _selectedGender = 'Female';
      else if (rawGender.toLowerCase() == 'male') _selectedGender = 'Male';
      else if (rawGender.toLowerCase() == 'other') _selectedGender = 'Other';
      else _selectedGender = rawGender;
    }

    if (['Wife', 'Daughter', 'Mother', 'Grand Mother', 'Daughter-in-law', 'Sister'].contains(_selectedRelationship)) {
      _selectedGender = 'Female';
    } else if (['Husband', 'Son', 'Father', 'Grand Father', 'Son-in-law', 'Brother'].contains(_selectedRelationship)) {
      _selectedGender = 'Male';
    }
    _selectedBloodGroup = d['Bloodgroup'];
    final rawMarried = d['Married']?.toString().trim().toLowerCase();
    _wasAlreadyMarried = rawMarried == 'yes';
    if (rawMarried == 'yes') {
      _selectedMarried = 'Yes';
    } else if (rawMarried == 'no') {
      _selectedMarried = 'No';
    } else {
      _selectedMarried = null;
    }

    if (['Wife', 'Husband', 'Father', 'Mother', 'Grand Father', 'Grand Mother', 'Daughter-in-law', 'Son-in-law'].contains(_selectedRelationship)) {
      _selectedMarried = 'Yes';
    }

    final rawKulam = (d['Kulam']?.toString() ?? '').trim();
    String normalizedKulam = rawKulam;
    if (normalizedKulam == 'Sengkannan Kulam') normalizedKulam = 'Senkannan Kulam';
    if (normalizedKulam == 'Senkunnier Kulam') normalizedKulam = 'Senkannier Kulam';
    _selectedKulam = _kulams.contains(normalizedKulam) ? normalizedKulam : (_isKulamSelectable ? null : 'Poondurai Kaadai');
    
    _selectedEducation = d['Education'];
    _selectedProfession = d['Profession'];
    if ((_selectedProfession == null || _selectedProfession!.isEmpty) && _selectedEducation != null) {
      _selectedProfession = _getProfessionForEducation(_selectedEducation);
    }
    final rawPub = d['is_profile_published'] ?? d['profile_published'] ?? d['IsProfilePublished'] ?? d['ProfilePublished'];
    _isProfilePublished = (rawPub == true || rawPub == 1 || rawPub == '1' || rawPub.toString().toLowerCase() == 'true');
    _publishOption = _isProfilePublished ? 'Yes' : 'No';
    _publishCommentsController.text = (d['profile_publish_comments'] ?? d['ProfilePublishComments'] ?? '').toString();
    _specializationController.text = (d['specialization'] ?? d['Specialization'] ?? '').toString();
    _workplaceController.text = (d['workplace'] ?? d['Workplace'] ?? '').toString();
    _experienceController.text = (d['experience_years'] ?? d['ExperienceYears'] ?? '').toString();
    _bioSummaryController.text = (d['bio_summary'] ?? d['BioSummary'] ?? '').toString();
    _qualificationsController.text = (d['qualifications'] ?? d['Qualifications'] ?? d['Education'] ?? '').toString();
    
    // Native Address
    _selectedDistrict = (d['District']?.toString().trim().isEmpty ?? true) ? null : d['District'];
    _selectedTaluk = (d['Taluk']?.toString().trim().isEmpty ?? true) ? null : d['Taluk'];
    _selectedPanchayat = (d['Panchayat']?.toString().trim().isEmpty ?? true) ? null : d['Panchayat'];
    _selectedVillage = (d['Village']?.toString().trim().isEmpty ?? true) ? null : d['Village'];
    final street = d['Street'] ?? '';
    final doorNo = d['Doornumber']?.toString() ?? '';
    _streetController.text = doorNo.isNotEmpty ? "$doorNo, $street" : street;
    _pinCodeController.text = d['Pincode']?.toString() ?? '';
    
    // Current Address
    _selectedCurrentAddressType = d['Curaddresstype'] == 'TamilNadu' ? 'Tamil Nadu' : (d['Curaddresstype'] == 'OtherState' ? 'Other State' : (d['Curaddresstype'] == 'NRI' ? 'NRI' : null));
    _selectedCurrState = (d['Curstate']?.toString().trim().isEmpty ?? true) ? null : d['Curstate'];
    _selectedCurrDistrict = (d['Curdistrict']?.toString().trim().isEmpty ?? true) ? null : d['Curdistrict'];
    _selectedCurrTaluk = (d['Curtaluk']?.toString().trim().isEmpty ?? true) ? null : d['Curtaluk'];
    _selectedCurrPanchayat = (d['Curpanchayat']?.toString().trim().isEmpty ?? true) ? null : d['Curpanchayat'];
    _selectedCurrVillage = (d['Curvillage']?.toString().trim().isEmpty ?? true) ? null : d['Curvillage'];
    final curStreet = d['Curstreet'] ?? '';
    final curDoorNo = d['Curdoorno']?.toString() ?? '';
    _currStreetController.text = curDoorNo.isNotEmpty ? "$curDoorNo, $curStreet" : curStreet;
    _currPinCodeController.text = d['Curpincode']?.toString() ?? '';
    _selectedCountry = d['Curnricountry'];
    _selectedCurrCity = d['Curnricity'];
    _currFullAddressController.text = d['Curnrifulladdress'] ?? '';

    await _loadGeoData();
    await _fetchDistricts();
    if (_selectedDistrict != null) await _fetchTaluks(_selectedDistrict!);
    if (_selectedTaluk != null) await _fetchPanchayats(_selectedTaluk!);
    if (_selectedPanchayat != null) await _fetchVillages(_selectedPanchayat!);
    
    if (_selectedCurrentAddressType == 'Tamil Nadu') {
      await _fetchCurrDistricts();
      if (_selectedCurrDistrict != null) await _fetchCurrTaluks(_selectedCurrDistrict!);
      if (_selectedCurrTaluk != null) await _fetchCurrPanchayats(_selectedCurrTaluk!);
      if (_selectedCurrPanchayat != null) await _fetchCurrVillages(_selectedCurrPanchayat!);
    } else if (_selectedCurrentAddressType == 'Other State') {
      _updateStates('India');
      if (_selectedCurrState != null) _updateCities('India', _selectedCurrState!);
    } else if (_selectedCurrentAddressType == 'NRI') {
      if (_selectedCountry != null) {
        _updateStates(_selectedCountry!);
        if (_selectedCurrState != null) _updateCities(_selectedCountry!, _selectedCurrState!);
      }
    }
    
    setState(() {});

    final controllers = [
      _nameController, _phoneController, _emailController, _whatsappController,
      _dobController, _valuvuController, _thottamController, _professionController,
      _husbandNameController, _husbandDobController, _husbandMobileController,
      _wifeNameController, _wifeDobController, _wifeMobileController,
      _streetController, _pinCodeController, _currStreetController, _currPinCodeController,
      _currFullAddressController
    ];
    for (var c in controllers) {
      c.addListener(_markChanged);
    }
  }

  bool _hasChanges = false;
  void _markChanged() {
    if (mounted && !_hasChanges) setState(() => _hasChanges = true);
  }

  Future<void> _loadGeoData() async {
    if (!_geoService.isLoaded) {
      await _geoService.loadData();
    }
    setState(() {
      _countryNames = _geoService.countryNames.where((c) => c.toLowerCase() != 'india').toList();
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

    bool wasNotMarried = _selectedMarried != 'Yes';
    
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

  void _updateStates(String countryName, {bool resetSelection = true}) {
    setState(() {
      final states = _geoService.getStates(countryName);
      if (countryName.toLowerCase() == 'india') {
        _stateNames = states.where((s) => s.toLowerCase() != 'tamil nadu').toList();
      } else {
        _stateNames = states;
      }
      if (resetSelection) {
        _selectedCurrState = null;
        _cityNames = [];
        _selectedCurrCity = null;
      }
    });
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
        if (mounted) setState(() => _districts = List<String>.from(d['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchTaluks(String district) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/$district'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        if (mounted) setState(() => _taluks = List<String>.from(d['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchPanchayats(String taluk) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/panchayats/$taluk'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        if (mounted) setState(() => _panchayats = List<String>.from(d['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchVillages(String panchayat) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/villages/$panchayat'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        if (mounted) setState(() => _villages = List<String>.from(d['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrDistricts() async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/districts'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        if (mounted) setState(() => _currDistricts = List<String>.from(d['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrTaluks(String district) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/$district'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        if (mounted) setState(() => _currTaluks = List<String>.from(d['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrPanchayats(String taluk) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/panchayats/$taluk'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        if (mounted) setState(() => _currPanchayats = List<String>.from(d['data']));
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrVillages(String panchayat) async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/villages/$panchayat'));
      if (res.statusCode == 200) {
        final d = json.decode(res.body);
        if (mounted) setState(() => _currVillages = List<String>.from(d['data']));
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 12 : 24, vertical: 24),
      child: Container(
        width: isMobile ? MediaQuery.of(context).size.width * 0.95 : 1000,
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        decoration: BoxDecoration(color: const Color(0xFFF8F9FA), borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            _buildHeader(),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle(Icons.person_outline, 'Update Family Member'),
                      const SizedBox(height: 16),
                      _buildResponsiveRow(isMobile, [
                        (widget.submitterRole == 3 || _selectedRelationship?.trim().toLowerCase() == 'head')
                            ? _buildInputField('Relationship *', TextEditingController(text: _selectedRelationship ?? ''), readOnly: true)
                            : _buildDropdownField('Relationship *', _relationships.where((r) => r != 'Head').toList(), _selectedRelationship, (v) {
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

                            if (_isKulamSelectable) {
                              if (!oldSelectable || _selectedKulam == 'Poondurai Kaadai') {
                                _selectedKulam = null;
                              }
                            } else {
                              _selectedKulam = 'Poondurai Kaadai';
                            }
                          });
                        }),
                        _buildInputField('Name *', _nameController, maxLength: 100),
                        _buildIntlPhoneField('Phone Number *', _phoneController, 
                          fieldKey: _phoneFieldKey,
                          validator: (v) {
                            if (v == null || v.isEmpty) return null;
                            if (_phoneExists) return 'Phone number already registered';
                            return null;
                          }
                        ),
                      ]),
                      _buildResponsiveRow(isMobile, [
                        _buildDatePickerField('Date Of Birth *', _dobController),
                        _buildGenderSelector(),
                        _buildDropdownField('Blood Group *', _bloodGroups, _selectedBloodGroup, (v) => setState(() => _selectedBloodGroup = v)),
                      ]),
                      _buildResponsiveRow(isMobile, [
                        _buildInputField(
                          'Email',
                          _emailController,
                          keyboardType: TextInputType.emailAddress,
                          maxLength: 100,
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
                        ),
                        _buildWhatsAppField(),
                        _buildRadioField('Married *', ['Yes', 'No'], _selectedMarried, _checkMarriedAgeValidation),
                      ]),
                      _buildResponsiveRow(isMobile, [
                        _buildRadioField('Alive Status', ['Alive', 'Dead'], _selectedAliveStatus, (v) => setState(() => _selectedAliveStatus = v!)),
                        _buildInputField('Valuvu', _valuvuController, maxLength: 100),
                        _buildInputField('Thottam', _thottamController, maxLength: 100),
                      ]),
                      _buildResponsiveRow(isMobile, [
                        _isKulamSelectable
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildDropdownField('Kulam *', _kulams, _selectedKulam, (v) {
                                    setState(() {
                                      _selectedKulam = v;
                                      if (v != 'Others') _customKulamController.clear();
                                    });
                                  }),
                                  if (_selectedKulam == 'Others') ...[
                                    const SizedBox(height: 12),
                                    _buildInputField('Enter Kulam *', _customKulamController, maxLength: 100),
                                  ],
                                ],
                              )
                            : _buildInputField('Kulam *', TextEditingController(text: 'Poondurai Kaadai'), readOnly: true),
                        if (!isMobile) const SizedBox(),
                        if (!isMobile) const SizedBox(),
                      ]),
                      if (_selectedRelationship == 'Daughter' && _selectedMarried == 'Yes') ...[
                        const SizedBox(height: 16),
                        _buildResponsiveRow(isMobile, [
                          _buildInputField('Husband Name *', _husbandNameController, maxLength: 254),
                          _buildDatePickerField('Husband Date Of Birth *', _husbandDobController),
                        ]),
                        _buildResponsiveRow(isMobile, [
                          _buildIntlPhoneField('Husband Phone *', _husbandMobileController, validator: (v) => (v == null || v.isEmpty) ? 'Required' : null),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Husband Kulam *', _kulams, _selectedHusbandKulam, (v) {
                                setState(() {
                                  _selectedHusbandKulam = v;
                                  if (v != 'Others') _customHusbandKulamController.clear();
                                });
                              }),
                              if (_selectedHusbandKulam == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter Husband Kulam *', _customHusbandKulamController, maxLength: 100),
                              ],
                            ],
                          ),
                        ]),
                      ],
                      if ((_selectedRelationship == 'Brother' || _selectedRelationship == 'Son') && _selectedMarried == 'Yes') ...[
                        const SizedBox(height: 16),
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
                                  'Marking $_selectedRelationship as married will promote him as a sub-family head (while keeping his position in this family tree). Please ensure he has a separate unique mobile number and enter his Wife details below.',
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF5D4037)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildResponsiveRow(isMobile, [
                          _buildInputField(!_wasAlreadyMarried ? 'Wife Name *' : 'Wife Name', _wifeNameController, maxLength: 254),
                          _buildDatePickerField('Wife Date Of Birth', _wifeDobController),
                        ]),
                        _buildResponsiveRow(isMobile, [
                          _buildIntlPhoneField('Wife Phone', _wifeMobileController),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Wife Kulam', _kulams, _selectedWifeKulam, (v) {
                                setState(() {
                                  _selectedWifeKulam = v;
                                  if (v != 'Others') _customWifeKulamController.clear();
                                });
                              }),
                              if (_selectedWifeKulam == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter Wife Kulam *', _customWifeKulamController, maxLength: 100),
                              ],
                            ],
                          ),
                        ]),
                      ],
                      const SizedBox(height: 32),
                      _buildSectionTitle(Icons.work_outline, 'Education & Career'),
                      const SizedBox(height: 16),
                      _buildResponsiveRow(isMobile, [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDropdownField('Education *', _educations, _selectedEducation, (v) {
                              setState(() {
                                _selectedEducation = v;
                                if (v != 'Others') _customEducationController.clear();
                                final mapped = _getProfessionForEducation(v);
                                if (mapped != null) {
                                  _selectedProfession = mapped;
                                  _customProfessionController.clear();
                                  if (_selectedProfession != 'Doctor' && _selectedProfession != 'Lawyer') {
                                    _isProfilePublished = false;
                                    _publishOption = 'No';
                                  }
                                } else {
                                  _selectedProfession = null;
                                  _customProfessionController.clear();
                                  _isProfilePublished = false;
                                  _publishOption = 'No';
                                }
                                if (v != null && v != 'Others') {
                                  if (_qualificationsController.text.trim().isEmpty || _educations.contains(_qualificationsController.text.trim())) {
                                    _qualificationsController.text = v;
                                  }
                                }
                              });
                            }),
                            if (_selectedEducation == 'Others') ...[
                              const SizedBox(height: 12),
                              _buildInputField('Enter Education *', _customEducationController, maxLength: 100),
                            ],
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDropdownField('Profession *', _getFilteredProfessions(_selectedEducation), _selectedProfession, (v) {
                              setState(() {
                                _selectedProfession = v;
                                if (v != 'Others') _customProfessionController.clear();
                                if (_selectedProfession != 'Doctor' && _selectedProfession != 'Lawyer') {
                                  _isProfilePublished = false;
                                  _publishOption = 'No';
                                }
                              });
                            }),
                            if (_selectedProfession == 'Others') ...[
                              const SizedBox(height: 12),
                              _buildInputField('Enter Profession *', _customProfessionController, maxLength: 100),
                            ],
                          ],
                        ),
                        if (!isMobile) const SizedBox(),
                      ]),
                      if (_selectedProfession == 'Doctor' || _selectedProfession == 'Lawyer') ...[
                        const SizedBox(height: 20),
                        // 1. Directory Publish Dropdown (Yes / No)
                        _buildResponsiveRow(isMobile, [
                          _buildDropdownField(
                            Localizations.localeOf(context).languageCode == 'ta'
                                ? 'சுயவிவரத்தை சமூக அடைவில் வெளியிடவா? *'
                                : 'Publish Profile in Directory? *',
                            ['Yes', 'No'],
                            _publishOption,
                            (v) {
                              setState(() {
                                _publishOption = v;
                                _isProfilePublished = (v == 'Yes');
                              });
                            },
                          ),
                          if (!isMobile) const SizedBox(),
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
                                                    ? 'மருத்துவர் அடைவு விவரங்கள் ("உயிர் காக்கும் கரங்கள்")'
                                                    : 'Doctor Directory Profile Details ("Uyir Kaakkum Karangal")')
                                                : (Localizations.localeOf(context).languageCode == 'ta'
                                                    ? 'வழக்கறிஞர் அடைவு விவரங்கள் ("நீதியின் குரல்")'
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
                                                ? 'கீழே உள்ள விவரங்களை நிரப்பினால் சமூக மக்கள் உங்களை எளிதில் தொடர்புகொள்ள முடியும்.'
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
                                        ? (Localizations.localeOf(context).languageCode == 'ta' ? 'சிறப்பு மருத்துவத் துறை (Specialization) *' : 'Medical Specialization *')
                                        : (Localizations.localeOf(context).languageCode == 'ta' ? 'சட்டப் பயிற்சித் துறை (Specialization) *' : 'Legal Practice Area *'),
                                    _specializationController,
                                    maxLength: 150,
                                  ),
                                  _buildInputField(
                                    Localizations.localeOf(context).languageCode == 'ta' ? 'அனுபவம் (ஆண்டுகள்)' : 'Experience (Years)',
                                    _experienceController,
                                    keyboardType: TextInputType.number,
                                    maxLength: 2,
                                  ),
                                ]),
                                const SizedBox(height: 18),
                                // Row 2: Qualifications & Workplace
                                _buildResponsiveRow(isMobile, [
                                  _buildInputField(
                                    Localizations.localeOf(context).languageCode == 'ta' ? 'கல்வித் தகுதிகள் (Qualifications) *' : 'Education & Qualifications *',
                                    _qualificationsController,
                                    maxLength: 150,
                                  ),
                                  _buildInputField(
                                    _selectedProfession == 'Doctor'
                                        ? (Localizations.localeOf(context).languageCode == 'ta' ? 'பணிபுரியும் மருத்துவமனை / கிளினிக்' : 'Current Hospital / Clinic Workplace')
                                        : (Localizations.localeOf(context).languageCode == 'ta' ? 'பணிபுரியும் அலுவலகம் / நீதிமன்றம்' : 'Current Chambers / Court / Law Firm'),
                                    _workplaceController,
                                    maxLength: 200,
                                  ),
                                ]),
                                const SizedBox(height: 18),
                                // Row 3: Bio / Summary
                                _buildTextArea(
                                  Localizations.localeOf(context).languageCode == 'ta' ? 'சுருக்கமான அறிமுகம் / விவரம் (Bio Summary)' : 'Brief Bio / Professional Summary',
                                  _bioSummaryController,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                      const SizedBox(height: 32),
                      _buildSectionTitle(Icons.location_on_outlined, 'Native Address'),
                      const SizedBox(height: 16),
                      _buildResponsiveRow(isMobile, [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDropdownField('District *', _withOthers(_districts), _selectedDistrict, (v) {
                              if (v == 'Others') {
                                setState(() {
                                  _selectedDistrict = 'Others';
                                  _selectedTaluk = null;
                                  _taluks = [];
                                  _selectedPanchayat = null;
                                  _panchayats = [];
                                  _selectedVillage = null;
                                  _villages = [];
                                  if (_currSameAsNative) _currSameAsNative = false;
                                });
                              } else {
                                setState(() {
                                  _selectedDistrict = v;
                                  _selectedTaluk = null;
                                  _taluks = [];
                                  _selectedPanchayat = null;
                                  _panchayats = [];
                                  _selectedVillage = null;
                                  _villages = [];
                                  if (_currSameAsNative) _currSameAsNative = false;
                                });
                                _manualDistrictController.clear();
                                if (v != null) _fetchTaluks(v);
                              }
                            }),
                            if (_selectedDistrict == 'Others') ...[
                              const SizedBox(height: 12),
                              _buildInputField('Enter District Name *', _manualDistrictController, maxLength: 100),
                            ],
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDropdownField('Taluk *', _withOthers(_taluks), _selectedTaluk, (v) {
                              if (v == 'Others') {
                                setState(() {
                                  _selectedTaluk = 'Others';
                                  _selectedPanchayat = null;
                                  _panchayats = [];
                                  _selectedVillage = null;
                                  _villages = [];
                                  if (_currSameAsNative) _currSameAsNative = false;
                                });
                              } else {
                                setState(() {
                                  _selectedTaluk = v;
                                  _selectedPanchayat = null;
                                  _panchayats = [];
                                  _selectedVillage = null;
                                  _villages = [];
                                  if (_currSameAsNative) _currSameAsNative = false;
                                });
                                _manualTalukController.clear();
                                if (v != null) _fetchPanchayats(v);
                              }
                            }),
                            if (_selectedTaluk == 'Others') ...[
                              const SizedBox(height: 12),
                              _buildInputField('Enter Taluk Name *', _manualTalukController, maxLength: 100),
                            ],
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDropdownField('Panchayat *', _withOthers(_panchayats), _selectedPanchayat, (v) {
                              if (v == 'Others') {
                                setState(() {
                                  _selectedPanchayat = 'Others';
                                  _selectedVillage = null;
                                  _villages = [];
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
                              _buildInputField('Enter Panchayat Name *', _manualPanchayatController, maxLength: 100),
                            ],
                          ],
                        ),
                      ]),
                      _buildResponsiveRow(isMobile, [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildDropdownField('Village Name *', _withOthers(_villages), _selectedVillage, (v) {
                              setState(() {
                                _selectedVillage = v;
                                if (v != 'Others') _manualVillageController.clear();
                                if (_currSameAsNative) _currSameAsNative = false;
                              });
                            }),
                            if (_selectedVillage == 'Others') ...[
                              const SizedBox(height: 12),
                              _buildInputField('Enter Village Name *', _manualVillageController, maxLength: 100),
                            ],
                          ],
                        ),
                        _buildInputField('Door No & Street Name *', _streetController, hint: 'e.g. 1/4, Nehru Street', maxLength: 254),
                        _buildInputField('Pin Code *', _pinCodeController, keyboardType: TextInputType.number, maxLength: 6),
                      ]),
                      const SizedBox(height: 32),
                      _buildSectionTitle(
                        Icons.home_outlined, 
                        'Current Address',
                        trailing: _selectedCurrentAddressType == 'Tamil Nadu'
                          ? _buildSameAsNativeControl()
                          : null,
                      ),
                      const SizedBox(height: 16),
                      _buildRadioField('Current Address Type *', ['Tamil Nadu', 'Other State', 'NRI'], _selectedCurrentAddressType, (v) {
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
                          _currPinCodeController.clear();
                          _currFullAddressController.clear();
                          if (v == 'Tamil Nadu') _fetchCurrDistricts();
                          else if (v == 'Other State') _updateStates('India');
                        });
                      }),
                      const SizedBox(height: 16),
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
                                      _buildDropdownField('District *', _withOthers(_currDistricts), _selectedCurrDistrict, (v) {
                                        if (v == 'Others') {
                                          setState(() {
                                            _selectedCurrDistrict = 'Others';
                                            _selectedCurrTaluk = null;
                                            _currTaluks = [];
                                            _selectedCurrPanchayat = null;
                                            _currPanchayats = [];
                                            _selectedCurrVillage = null;
                                            _currVillages = [];
                                          });
                                        } else {
                                          setState(() {
                                            _selectedCurrDistrict = v;
                                            _selectedCurrTaluk = null;
                                            _currTaluks = [];
                                            _selectedCurrPanchayat = null;
                                            _currPanchayats = [];
                                            _selectedCurrVillage = null;
                                            _currVillages = [];
                                          });
                                          _manualCurrDistrictController.clear();
                                          if (v != null) _fetchCurrTaluks(v);
                                        }
                                      }),
                                      if (_selectedCurrDistrict == 'Others') ...[
                                        const SizedBox(height: 12),
                                        _buildInputField('Enter District Name *', _manualCurrDistrictController, maxLength: 100),
                                      ],
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildDropdownField('Taluk *', _withOthers(_currTaluks), _selectedCurrTaluk, (v) {
                                        if (v == 'Others') {
                                          setState(() {
                                            _selectedCurrTaluk = 'Others';
                                            _selectedCurrPanchayat = null;
                                            _currPanchayats = [];
                                            _selectedCurrVillage = null;
                                            _currVillages = [];
                                          });
                                        } else {
                                          setState(() {
                                            _selectedCurrTaluk = v;
                                            _selectedCurrPanchayat = null;
                                            _currPanchayats = [];
                                            _selectedCurrVillage = null;
                                            _currVillages = [];
                                          });
                                          _manualCurrTalukController.clear();
                                          if (v != null) _fetchCurrPanchayats(v);
                                        }
                                      }),
                                      if (_selectedCurrTaluk == 'Others') ...[
                                        const SizedBox(height: 12),
                                        _buildInputField('Enter Taluk Name *', _manualCurrTalukController, maxLength: 100),
                                      ],
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildDropdownField('Panchayat *', _withOthers(_currPanchayats), _selectedCurrPanchayat, (v) {
                                        if (v == 'Others') {
                                          setState(() {
                                            _selectedCurrPanchayat = 'Others';
                                            _selectedCurrVillage = null;
                                            _currVillages = [];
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
                                        _buildInputField('Enter Panchayat Name *', _manualCurrPanchayatController, maxLength: 100),
                                      ],
                                    ],
                                  ),
                                ]),
                                _buildResponsiveRow(isMobile, [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildDropdownField('Village Name *', _withOthers(_currVillages), _selectedCurrVillage, (v) {
                                        setState(() {
                                          _selectedCurrVillage = v;
                                          if (v != 'Others') _manualCurrVillageController.clear();
                                        });
                                      }),
                                      if (_selectedCurrVillage == 'Others') ...[
                                        const SizedBox(height: 12),
                                        _buildInputField('Enter Village Name *', _manualCurrVillageController, maxLength: 100),
                                      ],
                                    ],
                                  ),
                                  _buildInputField('Door No & Street Name *', _currStreetController, hint: 'e.g. 1/4, Nehru Street', maxLength: 254),
                                  _buildInputField('Pin Code *', _currPinCodeController, keyboardType: TextInputType.number, maxLength: 6),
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
                              _buildDropdownField('State *', _withOthers(_stateNames), _selectedCurrState, (v) {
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
                                _buildInputField('Enter State Name *', _manualCurrStateController, maxLength: 100),
                              ],
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('City *', _withOthers(_cityNames), _selectedCurrCity, (v) {
                                setState(() {
                                  _selectedCurrCity = v;
                                  if (v != 'Others') _manualCurrCityController.clear();
                                });
                              }),
                              if (_selectedCurrCity == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter City Name *', _manualCurrCityController, maxLength: 100),
                              ],
                            ],
                          ),
                          _buildInputField('Zip/Postal Code *', _currPinCodeController, keyboardType: TextInputType.number, maxLength: 6),
                        ]),
                        _buildTextArea('Full Address *', _currFullAddressController),
                      ] else if (_selectedCurrentAddressType == 'NRI') ...[
                        _buildResponsiveRow(isMobile, [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('Country *', _withOthers(_countryNames), _selectedCountry, (v) {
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
                                _buildInputField('Enter Country Name *', _manualCountryController, maxLength: 100),
                              ],
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('State *', _withOthers(_stateNames), _selectedCurrState, (v) {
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
                                _buildInputField('Enter State Name *', _manualCurrStateController, maxLength: 100),
                              ],
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildDropdownField('City *', _withOthers(_cityNames), _selectedCurrCity, (v) {
                                setState(() {
                                  _selectedCurrCity = v;
                                  if (v != 'Others') _manualCurrCityController.clear();
                                });
                              }),
                              if (_selectedCurrCity == 'Others') ...[
                                const SizedBox(height: 12),
                                _buildInputField('Enter City Name *', _manualCurrCityController, maxLength: 100),
                              ],
                            ],
                          ),
                        ]),
                        _buildResponsiveRow(isMobile, [
                          _buildInputField('Zip/Postal Code *', _currPinCodeController, maxLength: 10),
                          if (!isMobile) const SizedBox.shrink(), if (!isMobile) const SizedBox.shrink(),
                        ]),
                        _buildTextArea('Full Address *', _currFullAddressController),
                      ],
                      const SizedBox(height: 32),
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
                      const SizedBox(height: 32),
                      _buildAgreement(),
                      const SizedBox(height: 24),
                      _buildSubmitButton(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _copyNativeToCurrent() {
    setState(() {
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
      
      if (_selectedCurrDistrict != null && _selectedCurrDistrict != 'Others') _fetchCurrTaluks(_selectedCurrDistrict!);
      if (_selectedCurrTaluk != null && _selectedCurrTaluk != 'Others') _fetchCurrPanchayats(_selectedCurrTaluk!);
      if (_selectedCurrPanchayat != null && _selectedCurrPanchayat != 'Others') _fetchCurrVillages(_selectedCurrPanchayat!);
    });
  }

  Widget _buildHeader() {
    final memberId = widget.memberData['Familymembershipid'] ?? '';
    final titleText = memberId.isNotEmpty ? '${AppLocalizations.of(context)?.updateFamilyMember ?? "Update Family Member"} ($memberId)' : AppLocalizations.of(context)?.updateFamilyMember ?? 'Update Family Member';
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        Expanded(child: Text(titleText, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: primaryBrown))),
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
      ]),
    );
  }

  Widget _buildSectionTitle(IconData icon, String title, {Widget? trailing}) {
    String translatedTitle = title;
    final loc = AppLocalizations.of(context);
    if (loc != null) {
      if (title == 'Update Family Member') translatedTitle = loc.updateFamilyMember ?? title;
      else if (title == 'Family Member Details' || title == 'Basic Details') translatedTitle = loc.basicDetails ?? title;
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
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2D1B18)),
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
      child: Row(children: children.map((c) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: c is Expanded ? c.child : c))).toList()),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller, {String? hint, TextInputType? keyboardType, bool readOnly = false, int? maxLength, Key? fieldKey, String? Function(String?)? validator, AutovalidateMode? autovalidateMode}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
            : (((label.contains('Name') || label.contains('Thottam') || label.contains('Valuvu')) && !label.contains('Street') && !label.contains('Village')) ? [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s\.]'))] : null),
        validator: validator ?? ((v) {
          final val = v ?? '';
          if (label.contains('Name') && !label.contains('Street') && !label.contains('Village')) {
            if (label.contains('*') && val.trim().isEmpty) return 'Required';
            if (val.trim().isNotEmpty && val.trim().length < 3) return 'Name must be at least 3 characters';
            if (val.trim().isNotEmpty && !RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(val.trim())) return 'Only letters, spaces, and dots allowed';
            if (val.trim().isNotEmpty && !RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Name must contain at least one letter';
          }
          if ((label.contains('Thottam') || label.contains('Valuvu')) && val.trim().isNotEmpty) {
            if (!RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(val.trim())) return 'Only letters, spaces, and dots allowed';
            if (!RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Must contain at least one letter';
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
          if ((label.contains('Street Name') || label.contains('Full Address')) && val.trim().isNotEmpty) {
            final t = val.trim();
            if (t.length < 4) return 'Address is too short';
            if (RegExp(r'^[^a-zA-Z0-9]+$').hasMatch(t)) return 'Please enter a valid address';
            if (!RegExp(r'^[a-zA-Z0-9\s,\.\-\/#\(\)&]+$').hasMatch(t)) return 'Please enter a valid address';
            if (RegExp(r'[a-zA-Z]').allMatches(t).length < 2) return 'Please enter a valid address';
          }
          if ((label.contains('Education') || label.contains('Profession')) && val.trim().isNotEmpty) {
            final t = val.trim();
            if (t.length < 2) return 'Must be at least 2 characters';
            if (!RegExp(r'[a-zA-Z]').hasMatch(t)) return 'Must contain at least one letter (cannot be only numbers or symbols)';
            if (!RegExp(r'^[a-zA-Z0-9\s\.\-\/\(\)&,]+$').hasMatch(t)) return 'Only letters, spaces, and standard punctuation (., -, /, &) allowed';
          }
          if ((label.contains('Manual') || label.contains('Enter')) && val.trim().isNotEmpty) {
            if (RegExp(r'^[^a-zA-Z0-9]+$').hasMatch(val.trim()) || !RegExp(r'[a-zA-Z]').hasMatch(val.trim())) {
              return 'Please enter a valid name';
            }
          }
          return (label.contains('*') && val.isEmpty) ? 'Required' : null;
        }),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
          fillColor: Colors.white, filled: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: mediumBrown)),
          counterText: "",
          errorMaxLines: 3,
        ),
      ),
    ]);
  }

  Widget _buildIntlPhoneField(String label, TextEditingController controller, {Key? fieldKey, String? Function(String?)? validator}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
    ]);
  }

  Widget _buildWhatsAppField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 4,
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _buildLabelText('WhatsApp', fontSize: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _whatsappSameAsPhone,
                    activeColor: mediumBrown,
                    onChanged: (v) => setState(() {
                      _whatsappSameAsPhone = v!;
                      if (v) {
                        _whatsappController.text = _phoneController.text;
                        _whatsappCountryCode = _phoneCountryCode;
                        _markChanged();
                      }
                    }),
                  ),
                ),
                const SizedBox(width: 6),
                Text(AppLocalizations.of(context)?.sameAsPhone ?? 'Same as Phone', style: const TextStyle(fontSize: 11, color: Colors.black87)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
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
          validator: (v) => null,
        ),
      ],
    );
  }

  Widget _buildDropdownField(String label, List<String> options, String? value, ValueChanged<String?> onChanged) {
    String? matchedValue = value;
    if (value != null && value.isNotEmpty) {
      final valTrimmed = value.trim().toLowerCase();
      try {
        matchedValue = options.firstWhere((item) => item.trim().toLowerCase() == valTrimmed);
      } catch (_) {
        matchedValue = value;
      }
    }
    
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
      value: matchedValue,
      onChanged: (v) {
        _markChanged();
        onChanged(v);
      },
      requiredMark: label.contains('*'),
    );
  }

  Widget _buildDatePickerField(String label, TextEditingController controller) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabelText(label, fontSize: 14),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        readOnly: true,
        validator: (value) {
          if (label.contains('*') && (value == null || value.isEmpty)) {
            return 'Please select date';
          }
          if (value != null && value.isNotEmpty) {
            try {
              final date = DateTime.parse(value);
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              if (!date.isBefore(today)) {
                return 'Date of Birth must be a past date';
              }
            } catch (e) {}
          }
          return null;
        },
        onTap: () async {
          DateTime initial = DateTime.now();
          if (controller.text.isNotEmpty) {
            try {
              initial = DateTime.parse(controller.text);
            } catch (_) {
              // If format is different, fallback to today
            }
          }
          final date = await showDatePicker(context: context, initialDate: initial, firstDate: DateTime(1900), lastDate: DateTime.now());
          if (date != null) {
            setState(() {
              controller.text = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
              _markChanged();
            });
            if (controller == _dobController) {
              if (_selectedMarried == 'Yes') _checkMarriedAgeValidation('Yes');
              _checkChildAgeValidation();
            }
          }
        },
        decoration: InputDecoration(
          fillColor: Colors.white, filled: true,
          suffixIcon: const Icon(Icons.calendar_today, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor)),
        ),
      ),
    ]);
  }

  Widget _buildGenderSelector() {
    bool isGenderLocked = ['Wife', 'Daughter', 'Mother', 'Grand Mother', 'Daughter-in-law', 'Sister', 'Husband', 'Son', 'Father', 'Grand Father', 'Son-in-law', 'Brother'].contains(_selectedRelationship);
    return AbsorbPointer(
      absorbing: isGenderLocked,
      child: Opacity(
        opacity: isGenderLocked ? 0.65 : 1.0,
        child: _buildRadioField('Gender *', ['Male', 'Female', 'Other'], _selectedGender, (v) {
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
        }),
      ),
    );
  }

  Widget _buildRadioField(String label, List<String> options, String? value, ValueChanged<String?> onChanged) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabelText(label, fontSize: 14),
      Wrap(children: options.map((o) => Row(mainAxisSize: MainAxisSize.min, children: [
        Radio<String>(value: o, groupValue: value, onChanged: (v) {
          _markChanged();
          onChanged(v);
        }),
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
        const SizedBox(width: 8),
      ])).toList()),
    ]);
  }

  Widget _buildTextArea(String label, TextEditingController controller) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabelText(label, fontSize: 14),
      const SizedBox(height: 8),
      TextFormField(
        controller: controller,
        maxLines: 3,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (v) {
          final val = (v ?? '').trim();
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
          contentPadding: const EdgeInsets.all(14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: borderColor)),
        ),
      ),
    ]);
  }

  Widget _buildFileUploadField(String label, String type) {
    XFile? file;
    String? existingUrl;
    if (type == 'member_image') {
      file = _memberImage;
      if (!_removeMemberImage) {
        existingUrl = widget.memberData['Memberimage'] ?? widget.memberData['member_image'] ?? widget.memberData['memberimage'] ?? widget.memberData['passport_photo'];
      }
    }
    if (type == 'community_cert') {
      file = _communityCert;
      if (!_removeCommunityCert) {
        existingUrl = widget.memberData['Communitycertificate'] ?? widget.memberData['Communitycertificateimage'] ?? widget.memberData['community_cert'] ?? widget.memberData['community_certificate'] ?? widget.memberData['communitycertificate'];
      }
    }

    Widget? previewWidget;
    String displayFileName = AppLocalizations.of(context)?.chooseFile ?? 'Choose file...';
    bool hasFile = false;

    if (file != null) {
      hasFile = true;
      displayFileName = file.name;
      bool isPdf = displayFileName.toLowerCase().endsWith('.pdf');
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
    } else if (existingUrl != null && existingUrl.isNotEmpty && existingUrl != 'No image' && existingUrl != 'null') {
      hasFile = true;
      final cleanName = existingUrl.split('?').first.split('/').last.split('\\').last;
      displayFileName = '${AppLocalizations.of(context)?.existingFile ?? "Existing file: "}$cleanName';
      bool isPdf = cleanName.toLowerCase().endsWith('.pdf');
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
        final url = _buildDocumentUrl(existingUrl);
        previewWidget = ClipRRect(borderRadius: BorderRadius.circular(4), child: Image.network(url, width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (c,e,s) => Icon(Icons.image, size: 28, color: mediumBrown)));
      }
    }

    final bool showPhotoError = type == 'member_image' && _photoError && !hasFile;
    final bool isTa = Localizations.localeOf(context).languageCode == 'ta';
    final dynamic activeDoc = file ?? ((existingUrl != null && existingUrl.isNotEmpty && existingUrl != 'No image' && existingUrl != 'null') ? existingUrl : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label, fontSize: 12),
        const SizedBox(height: 8),
        Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: showPhotoError ? Colors.red.shade600 : borderColor),
            borderRadius: BorderRadius.circular(10),
            color: Colors.white,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final bool isPassport = type == 'member_image';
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
                                            final captured = await CameraCaptureDialog.show(context, title: isTamil ? 'புகைப்படம் எடுக்க' : 'Take Photo');
                                            if (captured != null) {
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
                                              setState(() {
                                                _markChanged();
                                                _memberImage = captured;
                                                _removeMemberImage = false;
                                                _photoError = false;
                                              });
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
                                                setState(() {
                                                  _markChanged();
                                                  _memberImage = picked;
                                                  _removeMemberImage = false;
                                                  _photoError = false;
                                                });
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
                                          _pickViaFilePicker(type);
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
                      _pickViaFilePicker(type);
                    }
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Row(
                    children: [
                      previewWidget ?? Icon(Icons.upload_file, size: 18, color: mediumBrown),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          displayFileName,
                          style: TextStyle(fontSize: 12, color: hasFile ? Colors.black87 : Colors.grey, fontWeight: hasFile ? FontWeight.w500 : FontWeight.normal),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (hasFile) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Preview',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _previewDocumentFile(activeDoc, docType: type == 'member_image' ? 'photo' : 'certificate'),
                    child: Container(
                      width: 30,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E1),
                        shape: BoxShape.circle,
                        border: Border.all(color: accentGold.withOpacity(0.5)),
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
                    onTap: () => _downloadDocumentFile(activeDoc, docType: type == 'member_image' ? 'photo' : 'certificate'),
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
                        _markChanged();
                        if (type == 'member_image') {
                          _memberImage = null;
                          _removeMemberImage = true;
                          _photoError = true;
                        } else {
                          _communityCert = null;
                          _removeCommunityCert = true;
                        }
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
        if (showPhotoError) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Text(
              isTa ? 'பாஸ்போர்ட் புகைப்படம் அவசியம்' : 'Passport Photo is required',
              style: TextStyle(fontSize: 12, color: Colors.red.shade700),
            ),
          ),
        ],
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

  String _buildDocumentUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('data:')) return trimmed;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.encodeFull(trimmed);
    }
    var relPath = trimmed.replaceAll('\\', '/');
    for (final prefix in ['/assets/uploads/', 'assets/uploads/', '/uploads/', 'uploads/', '/']) {
      if (relPath.startsWith(prefix)) {
        relPath = relPath.substring(prefix.length);
      }
    }
    return Uri.encodeFull('${ApiConfig.baseUrl}/assets/uploads/$relPath');
  }

  List<String> _documentCandidateUrls(String raw, {String? docType}) {
    final cleanName = raw.split('?').first.split('/').last.split('\\').last.trim();
    final memberId = (widget.memberData['Id'] ?? widget.memberData['id'] ?? '').toString().trim();
    final candidates = <String>[
      _buildDocumentUrl(raw),
      if (cleanName.isNotEmpty) Uri.encodeFull('${ApiConfig.baseUrl}/assets/uploads/$cleanName'),
      if (docType != null && memberId.isNotEmpty && memberId != 'null')
        Uri.encodeFull('${ApiConfig.baseUrl}/api/member-document/$memberId/$docType'),
      if (cleanName.isNotEmpty &&
          (ApiConfig.baseUrl.contains('localhost') || ApiConfig.baseUrl.contains('127.0.0.1')))
        Uri.encodeFull('https://api.kaadaikulam.org/assets/uploads/$cleanName'),
    ];
    final unique = <String>[];
    for (final u in candidates) {
      if (u.isNotEmpty && !unique.contains(u)) {
        unique.add(u);
      }
    }
    return unique;
  }

  Future<({String name, Uint8List bytes})?> _resolveDocumentBytes(dynamic doc, {String? docType}) async {
    if (doc is XFile) {
      final bytes = await doc.readAsBytes();
      return (name: doc.name, bytes: bytes);
    }
    if (doc is fp_pkg.PlatformFile) {
      if (doc.bytes != null) {
        return (name: doc.name, bytes: doc.bytes!);
      }
      if (!kIsWeb && doc.path != null) {
        final bytes = await File(doc.path!).readAsBytes();
        return (name: doc.name, bytes: bytes);
      }
    }
    if (doc is String) {
      final trimmed = doc.trim();
      if (trimmed.isEmpty || trimmed == 'null' || trimmed == 'None' || trimmed == 'No image') {
        return null;
      }
      if (trimmed.startsWith('data:') && trimmed.contains(';base64,')) {
        try {
          final parts = trimmed.split(';base64,');
          final header = parts.first.toLowerCase();
          final ext = header.contains('pdf')
              ? 'pdf'
              : header.contains('png')
                  ? 'png'
                  : header.contains('webp')
                      ? 'webp'
                      : 'jpg';
          final decoded = base64Decode(parts.last);
          final defaultName = docType == 'certificate' ? 'community_certificate.$ext' : 'passport_photo.$ext';
          return (name: defaultName, bytes: decoded);
        } catch (_) {
          return null;
        }
      }
      final cleanName = trimmed.split('?').first.split('/').last.split('\\').last;
      for (final url in _documentCandidateUrls(trimmed, docType: docType)) {
        try {
          final res = await http.get(Uri.parse(url));
          if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
            return (name: cleanName, bytes: res.bodyBytes);
          }
        } catch (_) {}
      }
    }
    return null;
  }

  Future<void> _downloadDocumentFile(dynamic doc, {String? docType}) async {
    try {
      final resolved = await _resolveDocumentBytes(doc, docType: docType);
      if (resolved == null) {
        if (doc is String) {
          final trimmed = doc.trim();
          if (trimmed.isNotEmpty && trimmed != 'null' && trimmed != 'None' && trimmed != 'No image') {
            final cleanName = trimmed.split('?').first.split('/').last.split('\\').last;
            final memberId = (widget.memberData['Id'] ?? widget.memberData['id'] ?? '').toString().trim();
            final fallbackUrl = (docType != null && memberId.isNotEmpty && memberId != 'null')
                ? Uri.encodeFull('${ApiConfig.baseUrl}/api/member-document/$memberId/$docType?download=1')
                : _documentCandidateUrls(trimmed, docType: docType).first;
            if (kIsWeb) {
              downloadUrl(fallbackUrl, cleanName.isNotEmpty ? cleanName : 'document');
            } else {
              await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
            }
            return;
          }
        }
        if (mounted) {
          showStatusDialog(
            context,
            title: 'Download Error',
            message: 'Could not load document for download.',
            type: DialogType.error,
          );
        }
        return;
      }
      final mimeType = _getMimeType(resolved.name);
      if (kIsWeb) {
        downloadFileBytes(resolved.bytes, resolved.name, mimeType: mimeType);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Downloaded ${resolved.name}')),
          );
        }
      } else {
        final savePath = await fp_pkg.FilePicker.saveFile(
          dialogTitle: 'Save Document',
          fileName: resolved.name,
          bytes: resolved.bytes,
        );
        if (savePath != null && savePath.isNotEmpty) {
          if (!Platform.isAndroid && !Platform.isIOS && !savePath.startsWith('content://')) {
            await File(savePath).writeAsBytes(resolved.bytes);
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Saved ${resolved.name} to device')),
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

  Future<void> _previewDocumentFile(dynamic doc, {String? docType}) async {
    try {
      final resolved = await _resolveDocumentBytes(doc, docType: docType);
      String? fallbackUrl;
      String? fallbackName;
      if (resolved == null && doc is String) {
        final trimmed = doc.trim();
        if (trimmed.isNotEmpty && trimmed != 'null' && trimmed != 'None' && trimmed != 'No image') {
          fallbackName = trimmed.split('?').first.split('/').last.split('\\').last;
          fallbackUrl = _documentCandidateUrls(trimmed, docType: docType).first;
        }
      }
      if (resolved == null && fallbackUrl == null) {
        if (mounted) {
          showStatusDialog(
            context,
            title: 'Preview Error',
            message: 'Could not load document for preview.',
            type: DialogType.error,
          );
        }
        return;
      }
      final displayName = resolved?.name ?? fallbackName ?? 'Document';
      final isPdf = displayName.toLowerCase().endsWith('.pdf');
      final sizeLabel = resolved == null
          ? 'Remote Document'
          : (resolved.bytes.length >= 1024 * 1024
              ? '${(resolved.bytes.length / (1024 * 1024)).toStringAsFixed(2)} MB'
              : '${(resolved.bytes.length / 1024).toStringAsFixed(1)} KB');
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
                          displayName,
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
                            displayName,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 6),
                          Text('PDF Document • $sizeLabel', style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                          if (kIsWeb || fallbackUrl != null) ...[
                            const SizedBox(height: 18),
                            ElevatedButton.icon(
                              onPressed: () async {
                                if (resolved != null && kIsWeb) {
                                  openFileBytesInNewTab(resolved.bytes, mimeType: 'application/pdf');
                                } else if (fallbackUrl != null) {
                                  await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
                                }
                              },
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
                            child: resolved != null
                                ? Image.memory(resolved.bytes, fit: BoxFit.contain)
                                : Image.network(
                                    fallbackUrl!,
                                    fit: BoxFit.contain,
                                    loadingBuilder: (context, child, progress) {
                                      if (progress == null) return child;
                                      return const SizedBox(
                                        height: 220,
                                        child: Center(child: CircularProgressIndicator()),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) => const Padding(
                                      padding: EdgeInsets.all(24),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.broken_image_outlined, size: 48, color: Colors.grey),
                                          SizedBox(height: 8),
                                          Text(
                                            'Unable to display image preview.',
                                            style: TextStyle(color: Colors.grey),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _downloadDocumentFile(doc, docType: docType),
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

  Future<void> _pickViaFilePicker(String type) async {
    final bool isPassport = type == 'member_image';
    final allowedExtensions = isPassport ? ['jpg', 'jpeg', 'png', 'webp'] : ['jpg', 'jpeg', 'png', 'pdf'];
    final result = await fp_pkg.FilePicker.pickFiles(
      type: fp_pkg.FileType.custom,
      allowedExtensions: allowedExtensions,
      withData: kIsWeb,
    );
    if (result != null && result.files.isNotEmpty) {
      final pickedFile = result.files.single;
      final ext = (pickedFile.extension ?? pickedFile.name.split('.').last).toLowerCase();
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
      if (pickedFile.size > 2 * 1024 * 1024) {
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
        _markChanged();
        final xfile = kIsWeb
            ? (pickedFile.bytes != null ? XFile.fromData(pickedFile.bytes!, name: pickedFile.name) : XFile(pickedFile.path!, name: pickedFile.name))
            : XFile(pickedFile.path!, name: pickedFile.name);
        if (type == 'member_image') {
          _memberImage = xfile;
          _removeMemberImage = false;
          _photoError = false;
        }
        if (type == 'community_cert') {
          _communityCert = xfile;
          _removeCommunityCert = false;
        }
      });
    }
  }

  Widget _buildAgreement() {
    return Row(children: [
      Checkbox(value: _isAgreed, onChanged: (v) => setState(() => _isAgreed = v!)),
      Expanded(child: Text(AppLocalizations.of(context)?.confirmUpdatedDetails ?? 'I confirm that the updated details are correct.', style: TextStyle(fontSize: 13, color: _hasChanges ? Colors.black : Colors.grey))),
    ]);
  }

  Widget _buildSubmitButton() {
    return Center(
      child: SizedBox(
        width: 250, height: 50,
        child: ElevatedButton(
          onPressed: (_isSaving || !_isAgreed || !_hasChanges) ? null : _submit,
          style: ElevatedButton.styleFrom(backgroundColor: mediumBrown, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          child: _isSaving ? const CircularProgressIndicator(color: Colors.white) : Text(AppLocalizations.of(context)?.updateFamilyMember?.toUpperCase() ?? 'UPDATE FAMILY MEMBER', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final currentEmail = _emailController.text.trim();
    if (currentEmail.isNotEmpty && currentEmail.toLowerCase() != _initialEmail) {
      await _checkEmailExistence(currentEmail);
    }
    final isFormValid = _formKey.currentState!.validate();
    final hasPhoto = _hasValidMemberPhoto;
    if (!hasPhoto) {
      setState(() => _photoError = true);
    }
    if (!isFormValid || _phoneExists || _emailExists) {
      _emailFieldKey.currentState?.validate();
      return;
    }
    if (!hasPhoto) {
      final isTa = Localizations.localeOf(context).languageCode == 'ta';
      showStatusDialog(
        context,
        title: isTa ? 'புகைப்படம் அவசியம்' : 'Missing Documents',
        message: isTa
            ? 'தயவுசெய்து பாஸ்போர்ட் புகைப்படத்தை பதிவேற்றவும்.'
            : 'Passport Photo is mandatory. Please upload a photo.',
        type: DialogType.warning,
      );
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
    
    setState(() => _isSaving = true);
    try {
      var request = http.MultipartRequest('POST', Uri.parse(ApiConfig.updateMember));
      
      request.fields['user_id'] = widget.memberData['Id'].toString();
      request.fields['role'] = widget.submitterRole.toString();
      request.fields['name'] = _nameController.text.trim();
      request.fields['phone'] = _phoneController.text.trim();
      request.fields['whatsapp'] = _whatsappController.text.trim();
      
      final phoneCountry = countries.firstWhere((c) => c.code == _phoneCountryCode, orElse: () => countries.firstWhere((c) => c.code == 'IN'));
      request.fields['mobile_country_code'] = '+${phoneCountry.dialCode}';
      
      final whatsappCountry = countries.firstWhere((c) => c.code == _whatsappCountryCode, orElse: () => countries.firstWhere((c) => c.code == 'IN'));
      request.fields['whatsapp_country_code'] = '+${whatsappCountry.dialCode}';

      request.fields['email'] = _emailController.text.trim();
      request.fields['dob'] = _dobController.text.trim();
      request.fields['gender'] = _selectedGender ?? '';
      request.fields['blood_group'] = _selectedBloodGroup ?? '';
      request.fields['married'] = _selectedMarried ?? '';
      request.fields['alive_status'] = _selectedAliveStatus ?? 'Alive';
      request.fields['valuvu'] = _valuvuController.text.trim();
      request.fields['thottam'] = _thottamController.text.trim();
      request.fields['kulam'] = _isKulamSelectable
          ? (_selectedKulam == 'Others' ? _customKulamController.text.trim() : (_selectedKulam ?? 'Poondurai Kaadai'))
          : 'Poondurai Kaadai';
      request.fields['exist_family_id'] = widget.memberData['Existfamilyid']?.toString() ?? '';
      request.fields['education'] = _selectedEducation == 'Others' ? _customEducationController.text.trim() : (_selectedEducation ?? '');
      request.fields['profession'] = _selectedProfession == 'Others' ? _customProfessionController.text.trim() : (_selectedProfession ?? '');
      final bool canPublish = _selectedProfession == 'Doctor' || _selectedProfession == 'Lawyer';
      final bool isPub = canPublish && _publishOption == 'Yes';
      request.fields['is_profile_published'] = isPub.toString();
      request.fields['profile_publish_comments'] = (!isPub) ? _publishCommentsController.text.trim() : '';
      if (isPub) {
        request.fields['specialization'] = _specializationController.text.trim();
        request.fields['qualifications'] = _qualificationsController.text.trim().isNotEmpty 
            ? _qualificationsController.text.trim() 
            : (_selectedEducation ?? '');
        request.fields['workplace'] = _workplaceController.text.trim();
        request.fields['experience_years'] = _experienceController.text.trim();
        request.fields['bio_summary'] = _bioSummaryController.text.trim();
      }
      request.fields['relationship'] = _selectedRelationship ?? '';
      final actor = await SessionManager.getCurrentActor();
      if (actor.userId != null) {
        request.fields['actor_id'] = actor.userId.toString();
      }
      if (actor.userName != null && actor.userName!.trim().isNotEmpty) {
        request.fields['actor_name'] = actor.userName!.trim();
      }
      request.fields['actor_role'] = (actor.userRole ?? widget.submitterRole).toString();
      
      if (_selectedRelationship == 'Daughter' && _selectedMarried == 'Yes') {
        request.fields['husband_name'] = _husbandNameController.text;
        request.fields['husband_dob'] = _husbandDobController.text;
        request.fields['husband_mobile'] = _husbandMobileController.text;
        request.fields['husband_kulam'] = _selectedHusbandKulam == 'Others' ? _customHusbandKulamController.text.trim() : (_selectedHusbandKulam ?? '');
      }
      if ((_selectedRelationship == 'Brother' || _selectedRelationship == 'Son') && _selectedMarried == 'Yes') {
        request.fields['wife_name'] = _wifeNameController.text.trim();
        request.fields['wife_dob'] = _wifeDobController.text.trim();
        request.fields['wife_phone'] = _wifeMobileController.text.trim();
        request.fields['wife_kulam'] = _selectedWifeKulam == 'Others' ? _customWifeKulamController.text.trim() : (_selectedWifeKulam ?? '');
      }
      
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

      request.fields['cur_address_type'] = _selectedCurrentAddressType == 'Tamil Nadu' ? 'TamilNadu' : (_selectedCurrentAddressType == 'Other State' ? 'OtherState' : 'NRI');
      bool isNRI = _selectedCurrentAddressType == 'NRI';
      request.fields['cur_state'] = isNRI ? '' : (_selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : (_selectedCurrState ?? ''));
      request.fields['cur_district'] = isNRI
          ? ''
          : (_selectedCurrentAddressType == 'Other State'
              ? (_selectedCurrCity == 'Others' ? _manualCurrCityController.text.trim() : (_selectedCurrCity ?? ''))
              : (_selectedCurrDistrict == 'Others' ? _manualCurrDistrictController.text.trim() : (_selectedCurrDistrict ?? '')));
      request.fields['cur_taluk'] = isNRI ? '' : (_selectedCurrTaluk == 'Others' ? _manualCurrTalukController.text.trim() : (_selectedCurrTaluk ?? ''));
      request.fields['cur_panchayat'] = isNRI ? '' : (_selectedCurrPanchayat == 'Others' ? _manualCurrPanchayatController.text.trim() : (_selectedCurrPanchayat ?? ''));
      request.fields['cur_village'] = isNRI ? '' : (_selectedCurrVillage == 'Others' ? _manualCurrVillageController.text.trim() : (_selectedCurrVillage ?? ''));
      
      // Split current street by comma
      String fullCurStreet = _currStreetController.text.trim();
      String curDoorNo = '';
      String curStreetName = fullCurStreet;
      if (fullCurStreet.contains(',')) {
        int commaIndex = fullCurStreet.indexOf(',');
        curDoorNo = fullCurStreet.substring(0, commaIndex).trim();
        curStreetName = fullCurStreet.substring(commaIndex + 1).trim();
      }
      request.fields['cur_street'] = isNRI ? '' : curStreetName;
      request.fields['cur_door_no'] = isNRI ? '' : curDoorNo;
      request.fields['cur_pincode'] = isNRI ? '' : _currPinCodeController.text.trim();
      
      request.fields['nri_country'] = isNRI ? (_selectedCountry == 'Others' ? _manualCountryController.text.trim() : (_selectedCountry ?? '')) : '';
      request.fields['nri_state'] = isNRI ? (_selectedCurrState == 'Others' ? _manualCurrStateController.text.trim() : (_selectedCurrState ?? '')) : '';
      request.fields['nri_city'] = isNRI ? (_selectedCurrCity == 'Others' ? _manualCurrCityController.text.trim() : (_selectedCurrCity ?? '')) : '';
      request.fields['nri_zip'] = isNRI ? _currPinCodeController.text.trim() : '';
      request.fields['nri_full_address'] = isNRI ? _currFullAddressController.text.trim() : '';

      // Files
      Future<void> addFile(String field, XFile? file) async {
        if (file == null) return;
        if (kIsWeb) {
          request.files.add(http.MultipartFile.fromBytes(field, await file.readAsBytes(), filename: file.name));
        } else {
          request.files.add(await http.MultipartFile.fromPath(field, file.path));
        }
      }

      if (_removeMemberImage) {
        request.fields['remove_member_image'] = 'true';
      }
      if (_removeCommunityCert) {
        request.fields['remove_community_cert'] = 'true';
      }

      await addFile('member_image', _memberImage);
      await addFile('community_cert', _communityCert);

      final res = await http.Response.fromStream(await request.send());
      
      if (!mounted) return;

      if (res.statusCode == 200) {
        String successMsg = widget.submitterRole != 3 
            ? 'Details updated and verified successfully.' 
            : 'Details updated successfully and sent for approval.';
        showStatusDialog(context, title: 'Success', message: successMsg, type: DialogType.success).then((_) {
          if (mounted) {
            widget.onUpdate();
            Navigator.pop(context);
          }
        });
      } else {
        String errorMsg = 'Update failed';
        try {
          final errorData = jsonDecode(res.body);
          errorMsg = errorData['detail'] ?? 'Update failed';
          if (errorMsg.contains('value too long for type character varying')) {
            final match = RegExp(r'varying\((\d+)\)').firstMatch(errorMsg);
            if (match != null) {
              errorMsg = 'Maximum ${match.group(1)} characters allowed for one of the text fields.';
            } else {
              errorMsg = 'Input exceeds the maximum allowed characters for a field.';
            }
          }
        } catch (_) {}

        if (errorMsg.contains('Phone number')) {
          setState(() {
            _phoneExists = true;
          });
          _phoneFieldKey.currentState?.validate();
        } else if (errorMsg.toLowerCase().contains('email')) {
          setState(() {
            _emailExists = true;
          });
          _emailFieldKey.currentState?.validate();
        }
        if (mounted) showStatusDialog(context, title: 'Error', message: errorMsg, type: DialogType.error);
      }
    } catch (e) {
      if (mounted) showStatusDialog(context, title: 'Error', message: e.toString(), type: DialogType.error);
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
      else if (baseLabel == 'WhatsApp Number' || baseLabel == 'WhatsApp') translatedLabel = loc.whatsappNumberLabel ?? baseLabel;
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

  @override
  void dispose() {
    _wifeNameController.dispose();
    _wifeDobController.dispose();
    _wifeMobileController.dispose();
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
    _customKulamController.dispose();
    _customHusbandKulamController.dispose();
    _customWifeKulamController.dispose();
    _customEducationController.dispose();
    _customProfessionController.dispose();
    _specializationController.dispose();
    _qualificationsController.dispose();
    _workplaceController.dispose();
    _experienceController.dispose();
    _bioSummaryController.dispose();
    _publishCommentsController.dispose();
    super.dispose();
  }
}
