import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:flutter/services.dart';

import 'package:http/http.dart' as http;

import 'package:file_picker/file_picker.dart' as fp_pkg;

import 'package:image_picker/image_picker.dart' as img_picker;

import 'package:cross_file/cross_file.dart';

import 'package:intl_phone_field/countries.dart';
import '../../utils/education_options.dart';
import '../../services/session_manager.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dart:io';

import '../../l10n/app_localizations.dart';

import '../widgets/custom_dropdown_search.dart';

import '../widgets/custom_phone_field.dart';

import '../widgets/loading_spinner.dart';

import '../widgets/custom_dialog.dart';

import '../widgets/camera_capture_dialog.dart';

import '../widgets/update_member_role_dialog.dart';

import '../../utils/api_config.dart';
import '../../utils/download_helper.dart';
import '../../utils/postal_code_validator.dart';



class UpdateDetailsContent extends StatefulWidget {

  final dynamic userId;

  final int userRole;

  final dynamic requesterId;

  final Map<String, dynamic> userData;

  final VoidCallback onBack;

  final String? title;

  const UpdateDetailsContent({super.key, required this.userId, required this.userRole, this.requesterId, required this.userData, required this.onBack, this.title});



  @override

  State<UpdateDetailsContent> createState() => _UpdateDetailsContentState();

}



class _UpdateDetailsContentState extends State<UpdateDetailsContent> {

  final _formKey = GlobalKey<FormState>();

  final ScrollController _scrollController = ScrollController();

  bool _isSaving = false;

  bool _whatsappSameAsPhone = false;
  bool _currSameAsNative = false;

  bool _isPrivilege = false;

  String? _privilegeId;
  String? _nextPrivilegeId;



  // Controllers

  TextEditingController _nameCtrl = TextEditingController();

  TextEditingController _phoneCtrl = TextEditingController();
  final GlobalKey<FormFieldState> _phoneFieldKey = GlobalKey<FormFieldState>();
  final FocusNode _phoneFocusNode = FocusNode();
  String? _phoneServerError;
  String? _lastPhoneErrorValue;
  String _lastCheckedPhone = '';

  TextEditingController _whatsappCtrl = TextEditingController();

  TextEditingController _emailCtrl = TextEditingController();
  final GlobalKey<FormFieldState<String>> _emailFieldKey = GlobalKey<FormFieldState<String>>();
  String? _emailServerError;
  String? _lastEmailErrorValue;
  String _lastCheckedEmail = '';

  TextEditingController _dobCtrl = TextEditingController();

  TextEditingController _valuvuCtrl = TextEditingController();

  TextEditingController _thottamCtrl = TextEditingController();

  TextEditingController _streetCtrl = TextEditingController();

  TextEditingController _doorNoCtrl = TextEditingController();

  TextEditingController _pincodeCtrl = TextEditingController();

  TextEditingController _educationCtrl = TextEditingController();
  TextEditingController _professionCtrl = TextEditingController();



  

  // Current Address Controllers

  TextEditingController _curStreetCtrl = TextEditingController();

  TextEditingController _curDoorNoCtrl = TextEditingController();

  TextEditingController _curPincodeCtrl = TextEditingController();

  TextEditingController _curTalukCtrl = TextEditingController();

  TextEditingController _curPanchayatCtrl = TextEditingController();

  TextEditingController _curVillageCtrl = TextEditingController();

  final TextEditingController _manualDistrictCtrl = TextEditingController();

  final TextEditingController _manualTalukCtrl = TextEditingController();

  final TextEditingController _manualPanchayatCtrl = TextEditingController();

  final TextEditingController _manualVillageCtrl = TextEditingController();

  final TextEditingController _manualCurrDistrictCtrl = TextEditingController();

  final TextEditingController _manualCurrTalukCtrl = TextEditingController();

  final TextEditingController _manualCurrPanchayatCtrl = TextEditingController();

  final TextEditingController _manualCurrVillageCtrl = TextEditingController();

  TextEditingController _nriZipCtrl = TextEditingController();

  TextEditingController _nriFullAddressCtrl = TextEditingController();

  TextEditingController _nriCountryCtrl = TextEditingController();

  TextEditingController _nriStateCtrl = TextEditingController();

  TextEditingController _nriCityCtrl = TextEditingController();

  final TextEditingController _manualCurStateCtrl = TextEditingController();

  List<String> _withOthers(List<String> items) => [...items.where((e) => e != 'Others'), 'Others'];



  late TextEditingController _otherRelationshipCtrl;

  String? _relationship;

  String? _gender;

  String? _bloodGroup;

  String? _married;

  String? _aliveStatus;

  String? _kulam;

  String? _district;

  String? _taluk;

  String? _panchayat;

  String? _village;

  

  // Current Address State

  String? _curAddressType; // TamilNadu, OtherState, NRI

  String? _curState;

  String? _curDistrict;

  String? _nriCountry;

  String? _nriState;

  String? _nriCity;



  // Address Data

  List<String> _districts = [];

  List<String> _taluks = [];

  List<String> _panchayats = [];

  List<String> _villages = [];

  

  List<String> _currDistricts = [];

  List<String> _currTaluks = [];

  List<String> _currPanchayats = [];

  List<String> _currVillages = [];

  

  String _phoneCountryCode = 'IN';

  String _whatsappCountryCode = 'IN';

  

  List<dynamic> _allCountriesData = [];

  List<String> _countryNames = [];

  List<String> _stateNames = [];

  List<String> _cityNames = [];



  // Documents
  dynamic _memberImage;
  dynamic _communityCert;
  bool _removeMemberImage = false;
  bool _removeCommunityCert = false;
  bool _photoError = false;
  late int _targetSystemRole;

  bool get _isManagerViewer => widget.userRole == 1 || widget.userRole == 4;

  bool get _hasValidMemberPhoto {
    if (_removeMemberImage || _memberImage == null) return false;
    if (_memberImage is XFile) return true;
    if (_memberImage is String) {
      final s = _memberImage.toString().trim();
      return s.isNotEmpty && s != 'null' && s != 'None' && s != 'No image';
    }
    return false;
  }

  

  bool _isConfirmed = false;
  bool _isDataVerified = false;

  

  String? _education;

  String? _profession;

  bool _isProfilePublished = false;

  String? _publishOption; // 'Yes' or 'No'

  final TextEditingController _specializationCtrl = TextEditingController();

  final TextEditingController _qualificationsCtrl = TextEditingController();

  final TextEditingController _workplaceCtrl = TextEditingController();

  final TextEditingController _experienceCtrl = TextEditingController();

  final TextEditingController _bioSummaryCtrl = TextEditingController();

  final TextEditingController _publishCommentsCtrl = TextEditingController();



  String _initialStateHash = '';

  

  String _getFormStateHash() {

    return [
      _isPrivilege.toString(),

      _nameCtrl.text.trim(), _phoneCtrl.text.trim(), _whatsappCtrl.text.trim(),

      _phoneCountryCode, _whatsappCountryCode, _emailCtrl.text.trim(),

      _dobCtrl.text.trim(), _valuvuCtrl.text.trim(), _thottamCtrl.text.trim(),

      _streetCtrl.text.trim(), _pincodeCtrl.text.trim(), _educationCtrl.text.trim(), _professionCtrl.text.trim(),

      _curStreetCtrl.text.trim(), _curPincodeCtrl.text.trim(), _curTalukCtrl.text.trim(),

      _curPanchayatCtrl.text.trim(), _curVillageCtrl.text.trim(), _nriZipCtrl.text.trim(),
      _manualDistrictCtrl.text.trim(), _manualTalukCtrl.text.trim(), _manualPanchayatCtrl.text.trim(), _manualVillageCtrl.text.trim(),
      _manualCurrDistrictCtrl.text.trim(), _manualCurrTalukCtrl.text.trim(), _manualCurrPanchayatCtrl.text.trim(), _manualCurrVillageCtrl.text.trim(),

      _nriFullAddressCtrl.text.trim(), _nriCountryCtrl.text.trim(), _nriStateCtrl.text.trim(),

      _nriCityCtrl.text.trim(), _relationship == 'Other' ? _otherRelationshipCtrl.text.trim() : (_relationship ?? ''), _gender ?? '', _bloodGroup ?? '',

      _married ?? '', _aliveStatus ?? '', _kulam ?? '', _district ?? '', _taluk ?? '',

      _panchayat ?? '', _village ?? '', _education ?? '', _profession ?? '', _isProfilePublished.toString(),

      _publishOption ?? '', _specializationCtrl.text.trim(), _qualificationsCtrl.text.trim(), _workplaceCtrl.text.trim(),

      _experienceCtrl.text.trim(), _bioSummaryCtrl.text.trim(), _publishCommentsCtrl.text.trim(),

      _curAddressType ?? '', _curState ?? '', _curDistrict ?? '', _nriCountry ?? '',

      _nriState ?? '', _nriCity ?? '',

      _memberImage is XFile ? 'new_${(_memberImage as XFile).name}' : (_memberImage?.toString() ?? 'no_img'),

      _communityCert is XFile ? 'new_${(_communityCert as XFile).name}' : (_communityCert?.toString() ?? 'no_cert'),

    ].join('|');

  }



  bool _hasChanges() {

    return _initialStateHash.isNotEmpty && _getFormStateHash() != _initialStateHash;

  }



  static const Color _darkBrown = const Color(0xFF322E2E);

  static const Color _gold = const Color(0xFFC5A028);



  final List<String> _relationships = ['Head','Grand Father','Grand Mother','Father','Mother','Husband','Wife','Son','Daughter','Son-in-law','Daughter-in-law','Brother','Sister','Other'];

  final List<String> _bloodGroups = ['A+','A-','B+','B-','O+','O-','AB+','AB-'];

  final List<String> _kulams = ['Poondurai Kaadai', 'Aanthuvan Kulam', 'Azhagu Kulam', 'Aathe Kulam', 'Aanthai Kulam', 'Aadar Kulam', 'Aavan Kulam', 'Eenjan Kulam', 'Ozukkar Kulam', 'Oothaalar Kulam', 'Kannakkan Kulam', 'Kannan Kulam', 'Kannaanthai Kulam', 'Kaadai Kulam', 'Kaari Kulam', 'Keeran Kulam', 'Kuzhlaayan Kulam', 'Koorai Kulam', 'Koovendhar Kulam', 'Saathanthai Kulam', 'Sellan Kulam', 'Semban Kulam', 'Sembuthan Kulam', 'Senkannan Kulam', 'Senkannier Kulam', 'Sevvaayar Kulam', 'Cheran Kulam', 'Chedan Kulam', 'Dananjayan Kulam', 'Thazhinji Kulam', 'Thooran Kulam', 'Devendran Kulam', 'Thoodar Kulam', 'Neerunniyar Kulam', 'Pavazhalar Kulam', 'Panayan Kulam', 'Pathuman Kulam', 'Payiran Kulam', 'Panagkaadar Kulam', 'Pathariar Kulam', 'Pandiyan Kulam', 'Pillar Kulam', 'Poosan Kulam', 'Poochanthai Kulam', 'Periyan Kulam', 'Perunkudiyaan Kulam', 'Porulaanthai Kulam', 'Ponnar Kulam', 'Maniyan Kulam', 'Mayilar Kulam', 'Maadar Kulam', 'Mutthan Kulam', 'Muzhukathan Kulam', 'Medhi Kulam', 'Vannakkan Kulam', 'Villiyar Kulam', 'Vilayan Kulam', 'Vizhiyar Kulam', 'Venduvan Kulam', 'Vennag Kulam', 'Vellampar Kulam', 'Others'];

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



  @override

  void initState() {

    super.initState();

    _loadGeoData();

    Map<String, dynamic> d = widget.userData;

    if (d.containsKey('data') && d['data'] is Map<String, dynamic>) {

      d = Map<String, dynamic>.from(d['data']);

    } else if (d.containsKey('user') && d['user'] is Map<String, dynamic>) {

      d = Map<String, dynamic>.from(d['user']);

    } else if (d.containsKey('member') && d['member'] is Map<String, dynamic>) {

      d = Map<String, dynamic>.from(d['member']);

    }

    _isPrivilege = d['is_privilege'] == true || d['is_privilege'] == 1 || d['is_privilege']?.toString().toLowerCase() == 'true';
    final rawVerified = d['data_verified'];
    _isDataVerified = rawVerified == true || rawVerified == 1 || rawVerified?.toString().toLowerCase() == 'true';

    _privilegeId = d['privilege_id']?.toString();

    _nameCtrl = TextEditingController(text: d['Name'] ?? '');

    _phoneCtrl = TextEditingController(text: d['Phonenumber']?.toString() ?? '');
    _lastCheckedPhone = _phoneCtrl.text.trim();
    _phoneCtrl.addListener(() {
      final currentPhone = _phoneCtrl.text.trim();
      if (_phoneServerError != null && currentPhone != _lastPhoneErrorValue) {
        setState(() {
          _phoneServerError = null;
          _lastPhoneErrorValue = null;
        });
        _phoneFieldKey.currentState?.validate();
      }
      if (currentPhone.length == 10 && currentPhone != _lastCheckedPhone) {
        _lastCheckedPhone = currentPhone;
        _checkPhoneExistence(currentPhone);
      } else if (currentPhone.length < 10) {
        _lastCheckedPhone = '';
      }
    });

    _whatsappCtrl = TextEditingController(text: d['Whatsappnumber']?.toString() ?? '');

    if (_whatsappCtrl.text.isNotEmpty && _whatsappCtrl.text == _phoneCtrl.text) {

      _whatsappSameAsPhone = true;

    }

    _phoneCtrl.addListener(() {
      if (_whatsappSameAsPhone && _whatsappCtrl.text != _phoneCtrl.text) {
        _whatsappCtrl.text = _phoneCtrl.text;
      }
    });

    _emailCtrl = TextEditingController(text: d['Email'] ?? '');
    _lastCheckedEmail = _emailCtrl.text.trim().toLowerCase();
    _emailCtrl.addListener(() {
      final currentEmail = _emailCtrl.text.trim();
      if (_emailServerError != null && currentEmail != _lastEmailErrorValue) {
        setState(() {
          _emailServerError = null;
          _lastEmailErrorValue = null;
        });
        _emailFieldKey.currentState?.validate();
      }
      if (currentEmail.isNotEmpty &&
          RegExp(r'^[\w\.\-\+]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(currentEmail) &&
          currentEmail.toLowerCase() != _lastCheckedEmail) {
        _lastCheckedEmail = currentEmail.toLowerCase();
        _checkEmailExistence(currentEmail);
      } else if (currentEmail.isEmpty) {
        _lastCheckedEmail = '';
      }
    });

    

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



    _dobCtrl = TextEditingController(text: d['Dob'] ?? '');

    _valuvuCtrl = TextEditingController(text: d['Valuvu'] ?? '');

    _thottamCtrl = TextEditingController(text: d['Thottam'] ?? '');

    final street = d['Street'] ?? '';

    final doorNo = d['Doornumber'] ?? '';

    _streetCtrl = TextEditingController(text: doorNo.isNotEmpty ? "$doorNo, $street" : street);

    _pincodeCtrl = TextEditingController(text: d['Pincode']?.toString() ?? '');

    _attachNativeUnlockListeners();

    _educationCtrl = TextEditingController();
    _professionCtrl = TextEditingController();





    // Current Address

    final curStreet = d['Curstreet'] ?? '';

    final curDoorNo = d['Curdoorno'] ?? '';

    _curStreetCtrl = TextEditingController(text: curDoorNo.isNotEmpty ? "$curDoorNo, $curStreet" : curStreet);

    _curPincodeCtrl = TextEditingController(text: d['Curpincode']?.toString() ?? '');

    _curTalukCtrl = TextEditingController(text: d['Curtaluk'] ?? '');

    _curPanchayatCtrl = TextEditingController(text: d['Curpanchayat'] ?? '');

    _curVillageCtrl = TextEditingController(text: d['Curvillage'] ?? '');

    _nriZipCtrl = TextEditingController(text: d['Curnrizip']?.toString() ?? '');

    _nriFullAddressCtrl = TextEditingController(text: d['Curnrifulladdress'] ?? '');

    _nriCountryCtrl = TextEditingController(text: d['Curnricountry'] ?? '');

    _nriStateCtrl = TextEditingController(text: d['Curnristate'] ?? '');

    _nriCityCtrl = TextEditingController(text: d['Curnricity'] ?? '');



    _relationship = d['MemberRole'];

    if (_relationship != null && !_relationships.contains(_relationship)) {

      _otherRelationshipCtrl = TextEditingController(text: _relationship);

      _relationship = 'Other';

    } else {

      _otherRelationshipCtrl = TextEditingController();

    }

    String? rawGender = d['Gender']?.toString().trim();

    if (rawGender != null && rawGender.isNotEmpty) {

      if (rawGender.toLowerCase() == 'female') _gender = 'Female';

      else if (rawGender.toLowerCase() == 'male') _gender = 'Male';

      else if (rawGender.toLowerCase() == 'other') _gender = 'Other';

      else _gender = rawGender;

    }



    if (['Wife', 'Daughter', 'Mother', 'Grand Mother', 'Daughter-in-law', 'Sister'].contains(_relationship)) {

      _gender = 'Female';

    } else if (['Husband', 'Son', 'Father', 'Grand Father', 'Son-in-law', 'Brother'].contains(_relationship)) {

      _gender = 'Male';

    }

    _bloodGroup = d['Bloodgroup'];

    final rawMarried = d['Married']?.toString().trim().toLowerCase();

    if (rawMarried == 'yes') {

      _married = 'Yes';

    } else if (rawMarried == 'no') {

      _married = 'No';

    } else {

      _married = null;

    }



    if (['Wife', 'Husband', 'Father', 'Mother', 'Grand Father', 'Grand Mother', 'Daughter-in-law', 'Son-in-law'].contains(_relationship)) {

      _married = 'Yes';

    }

    final rawKulam = (d['Kulam']?.toString() ?? '').trim();

    String normalizedKulam = rawKulam;

    if (normalizedKulam == 'Sengkannan Kulam') normalizedKulam = 'Senkannan Kulam';

    if (normalizedKulam == 'Senkunnier Kulam') normalizedKulam = 'Senkannier Kulam';

    _kulam = _kulams.contains(normalizedKulam) ? normalizedKulam : 'Poondurai Kaadai';

    _district = d['District'];

    _taluk = d['Taluk'];

    _panchayat = d['Panchayat'];

    _village = d['Village'];



    final rawEdu = (d['Education']?.toString() ?? '').trim();
    if (rawEdu.isNotEmpty && !_educations.any((e) => e.toLowerCase() == rawEdu.toLowerCase())) {
      _education = 'Others';
      _educationCtrl = TextEditingController(text: rawEdu);
    } else {
      _education = rawEdu.isEmpty ? null : rawEdu;
      _educationCtrl = TextEditingController();
    }

    final rawProf = (d['Profession']?.toString() ?? '').trim();
    if (rawProf.isNotEmpty && !_professions.any((p) => p.toLowerCase() == rawProf.toLowerCase())) {
      _profession = 'Others';
      _professionCtrl = TextEditingController(text: rawProf);
    } else {
      _profession = rawProf.isEmpty ? null : rawProf;
      _professionCtrl = TextEditingController();
    }

    if ((_profession == null || _profession!.isEmpty) && _education != null) {

      _profession = _getProfessionForEducation(_education);

    }

    final rawPub = d['is_profile_published'] ?? d['profile_published'] ?? d['IsProfilePublished'] ?? d['ProfilePublished'];

    _isProfilePublished = (rawPub == true || rawPub == 1 || rawPub == '1' || rawPub.toString().toLowerCase() == 'true');

    _publishOption = _isProfilePublished ? 'Yes' : 'No';

    _publishCommentsCtrl.text = (d['profile_publish_comments'] ?? d['ProfilePublishComments'] ?? '').toString();

    _specializationCtrl.text = (d['specialization'] ?? d['Specialization'] ?? '').toString();

    _workplaceCtrl.text = (d['workplace'] ?? d['Workplace'] ?? '').toString();

    _experienceCtrl.text = (d['experience_years'] ?? d['ExperienceYears'] ?? '').toString();

    _bioSummaryCtrl.text = (d['bio_summary'] ?? d['BioSummary'] ?? '').toString();

    _qualificationsCtrl.text = (d['qualifications'] ?? d['Qualifications'] ?? d['Education'] ?? '').toString();

    _curAddressType = d['Curaddresstype'];

    _curState = d['Curstate'];

    _curDistrict = d['Curdistrict'];

    _nriCountry = d['Curnricountry'];

    _nriState = d['Curnristate'];

    _nriCity = d['Curnricity'];



    final rawImg = d['Memberimage'] ?? d['member_image'] ?? d['memberimage'] ?? d['passport_photo'] ?? d['ProfilePhoto'];
    if (rawImg != null && rawImg.toString().isNotEmpty && rawImg.toString() != 'null' && rawImg.toString() != 'None') {
      _memberImage = rawImg.toString();
    } else {
      _memberImage = null;
    }
    _removeMemberImage = false;

    final rawCert = d['Communitycertificate'] ?? d['Communitycertificateimage'] ?? d['community_cert'] ?? d['community_certificate'] ?? d['communitycertificate'];
    if (rawCert != null && rawCert.toString().isNotEmpty && rawCert.toString() != 'null' && rawCert.toString() != 'None') {
      _communityCert = rawCert.toString();
    } else {
      _communityCert = null;
    }
    _removeCommunityCert = false;
    _targetSystemRole = int.tryParse((d['Role'] ?? d['role'] ?? '3').toString()) ?? 3;



    _fetchDistricts();

    if (_curAddressType == 'TamilNadu') {

       _fetchCurrDistricts();

       if (d['Curdistrict'] != null) {

          _fetchCurrTaluks(d['Curdistrict']);

          if (d['Curtaluk'] != null) {

             _fetchCurrPanchayats(d['Curtaluk']);

             if (d['Curpanchayat'] != null) {

                _fetchCurrVillages(d['Curpanchayat']);

             }

          }

       }

    }

    if (_curAddressType == 'OtherState' || _curAddressType == 'NRI') {

       // Wait for geo data to load before updating states/cities?

       // Actually _loadGeoData is async. 

    }

    _initialStateHash = _getFormStateHash();

  }



  Future<void> _fetchNextPrivilegeId() async {
    try {
      final res = await http.get(Uri.parse('/api/next-privilege-id'));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (body['next_privilege_id'] != null && mounted) {
          setState(() {
            _nextPrivilegeId = body['next_privilege_id'].toString();
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _loadGeoData() async {

    try {

      final String response = await rootBundle.loadString('assets/countries_states_cities.json');

      final data = json.decode(response);

      setState(() {

        _allCountriesData = data;

        _countryNames = _allCountriesData
            .map((c) => c['name'].toString())
            .where((c) => c.toLowerCase() != 'india')
            .toList();

        

        // If NRI or Other State, populate states/cities

        if (_curAddressType == 'OtherState' && _curState != null) {

           _updateStates('India', resetSelection: false);

           if (_curDistrict != null) _updateCities('India', _curState!, resetSelection: false);

        } else if (_curAddressType == 'NRI' && _nriCountry != null) {

           _updateStates(_nriCountry!, resetSelection: false);

           if (_nriState != null) _updateCities(_nriCountry!, _nriState!, resetSelection: false);

        }

      });

    } catch (_) {}

  }



  void _updateStates(String countryName, {bool resetSelection = true}) {

    final country = _allCountriesData.firstWhere((c) => c['name'] == countryName, orElse: () => null);

    setState(() {
      final states = country != null ? (country['states'] as List).map((s) => s['name'].toString()).toList() : <String>[];
      _stateNames = countryName.toLowerCase() == 'india'
          ? states.where((s) => s.toLowerCase() != 'tamil nadu').toList()
          : states;

      if (resetSelection) {

        _curState = null;

        _nriState = null;

        _cityNames = [];

        _curDistrict = null;

        _nriCity = null;

      }

    });

  }



  void _updateCities(String countryName, String stateName, {bool resetSelection = true}) {

    final country = _allCountriesData.firstWhere((c) => c['name'] == countryName, orElse: () => null);

    if (country != null) {

      final state = (country['states'] as List).firstWhere((s) => s['name'] == stateName, orElse: () => null);

      setState(() {

        _cityNames = state != null ? (state['cities'] as List).map((c) => c['name'].toString()).toList() : [];

        if (resetSelection) {

          _curDistrict = null;

          _nriCity = null;

        }

      });

    }

  }



  @override

  void dispose() {

    _scrollController.dispose();
    _phoneFocusNode.dispose();

    final ctrls = [

      _nameCtrl, _phoneCtrl, _whatsappCtrl, _emailCtrl, _dobCtrl, 

      _valuvuCtrl, _thottamCtrl, _streetCtrl, 

      _doorNoCtrl, _pincodeCtrl, _educationCtrl, _professionCtrl, 

      _curStreetCtrl, _curDoorNoCtrl, _curPincodeCtrl, 

      _curTalukCtrl, _curPanchayatCtrl, _curVillageCtrl, _nriZipCtrl,
      _manualDistrictCtrl, _manualTalukCtrl, _manualPanchayatCtrl, _manualVillageCtrl,
      _manualCurrDistrictCtrl, _manualCurrTalukCtrl, _manualCurrPanchayatCtrl, _manualCurrVillageCtrl, 

      _nriFullAddressCtrl, _nriCountryCtrl, _nriStateCtrl, _nriCityCtrl, _manualCurStateCtrl,

      _otherRelationshipCtrl,

      _specializationCtrl, _qualificationsCtrl, _workplaceCtrl,

      _experienceCtrl, _bioSummaryCtrl, _publishCommentsCtrl,

    ];

    for (final c in ctrls) { c.dispose(); }

    super.dispose();

  }



  Future<void> _fetchDistricts() async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/districts'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<String>.from(data['data']);
        if (!list.contains('Others')) list.add('Others');
        setState(() {
          _districts = list;
          if (_district != null && _district!.trim().isNotEmpty && _district != 'Others') {
            final matchIdx = list.indexWhere((e) => e.trim().toLowerCase() == _district!.trim().toLowerCase());
            if (matchIdx == -1) {
              _manualDistrictCtrl.text = _district!;
              _district = 'Others';
            } else {
              _district = list[matchIdx];
            }
          }
        });
        if (_district == 'Others') {
          setState(() {
            _taluks = ['Others'];
            if (_taluk != null && _taluk!.trim().isNotEmpty && _taluk != 'Others') {
              _manualTalukCtrl.text = _taluk!;
              _taluk = 'Others';
            }
            _panchayats = ['Others'];
            if (_panchayat != null && _panchayat!.trim().isNotEmpty && _panchayat != 'Others') {
              _manualPanchayatCtrl.text = _panchayat!;
              _panchayat = 'Others';
            }
            _villages = ['Others'];
            if (_village != null && _village!.trim().isNotEmpty && _village != 'Others') {
              _manualVillageCtrl.text = _village!;
              _village = 'Others';
            }
          });
        } else if (_district != null) {
          _fetchTaluks(_district!);
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchTaluks(String district) async {
    if (district == 'Others') {
      setState(() {
        _taluks = ['Others'];
        _panchayats = ['Others'];
        _villages = ['Others'];
      });
      return;
    }
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/$district'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<String>.from(data['data']);
        if (!list.contains('Others')) list.add('Others');
        setState(() {
          _taluks = list;
          if (_taluk != null && _taluk!.trim().isNotEmpty && _taluk != 'Others') {
            final matchIdx = list.indexWhere((e) => e.trim().toLowerCase() == _taluk!.trim().toLowerCase());
            if (matchIdx == -1) {
              _manualTalukCtrl.text = _taluk!;
              _taluk = 'Others';
            } else {
              _taluk = list[matchIdx];
            }
          }
        });
        if (_taluk == 'Others') {
          setState(() {
            _panchayats = ['Others'];
            if (_panchayat != null && _panchayat!.trim().isNotEmpty && _panchayat != 'Others') {
              _manualPanchayatCtrl.text = _panchayat!;
              _panchayat = 'Others';
            }
            _villages = ['Others'];
            if (_village != null && _village!.trim().isNotEmpty && _village != 'Others') {
              _manualVillageCtrl.text = _village!;
              _village = 'Others';
            }
          });
        } else if (_taluk != null) {
          _fetchPanchayats(_taluk!);
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchPanchayats(String taluk) async {
    if (taluk == 'Others') {
      setState(() {
        _panchayats = ['Others'];
        _villages = ['Others'];
      });
      return;
    }
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/panchayats/$taluk'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<String>.from(data['data']);
        if (!list.contains('Others')) list.add('Others');
        setState(() {
          _panchayats = list;
          if (_panchayat != null && _panchayat!.trim().isNotEmpty && _panchayat != 'Others') {
            final matchIdx = list.indexWhere((e) => e.trim().toLowerCase() == _panchayat!.trim().toLowerCase());
            if (matchIdx == -1) {
              _manualPanchayatCtrl.text = _panchayat!;
              _panchayat = 'Others';
            } else {
              _panchayat = list[matchIdx];
            }
          }
        });
        if (_panchayat == 'Others') {
          setState(() {
            _villages = ['Others'];
            if (_village != null && _village!.trim().isNotEmpty && _village != 'Others') {
              _manualVillageCtrl.text = _village!;
              _village = 'Others';
            }
          });
        } else if (_panchayat != null) {
          _fetchVillages(_panchayat!);
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchVillages(String panchayat) async {
    if (panchayat == 'Others') {
      setState(() => _villages = ['Others']);
      return;
    }
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/villages/$panchayat'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<String>.from(data['data']);
        if (!list.contains('Others')) list.add('Others');
        setState(() {
          _villages = list;
          if (_village != null && _village!.trim().isNotEmpty && _village != 'Others') {
            final matchIdx = list.indexWhere((e) => e.trim().toLowerCase() == _village!.trim().toLowerCase());
            if (matchIdx == -1) {
              _manualVillageCtrl.text = _village!;
              _village = 'Others';
            } else {
              _village = list[matchIdx];
            }
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrDistricts() async {
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/districts'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<String>.from(data['data']);
        if (!list.contains('Others')) list.add('Others');
        setState(() {
          _currDistricts = list;
          if (_curAddressType == 'TamilNadu' && _curDistrict != null && _curDistrict!.trim().isNotEmpty && _curDistrict != 'Others') {
            final matchIdx = list.indexWhere((e) => e.trim().toLowerCase() == _curDistrict!.trim().toLowerCase());
            if (matchIdx == -1) {
              _manualCurrDistrictCtrl.text = _curDistrict!;
              _curDistrict = 'Others';
            } else {
              _curDistrict = list[matchIdx];
            }
          }
        });
        if (_curAddressType == 'TamilNadu' && _curDistrict == 'Others') {
          setState(() {
            _currTaluks = ['Others'];
            if (_curTalukCtrl.text.trim().isNotEmpty && _curTalukCtrl.text != 'Others') {
              _manualCurrTalukCtrl.text = _curTalukCtrl.text.trim();
              _curTalukCtrl.text = 'Others';
            }
            _currPanchayats = ['Others'];
            if (_curPanchayatCtrl.text.trim().isNotEmpty && _curPanchayatCtrl.text != 'Others') {
              _manualCurrPanchayatCtrl.text = _curPanchayatCtrl.text.trim();
              _curPanchayatCtrl.text = 'Others';
            }
            _currVillages = ['Others'];
            if (_curVillageCtrl.text.trim().isNotEmpty && _curVillageCtrl.text != 'Others') {
              _manualCurrVillageCtrl.text = _curVillageCtrl.text.trim();
              _curVillageCtrl.text = 'Others';
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrTaluks(String district) async {
    if (district == 'Others') {
      setState(() {
        _currTaluks = ['Others'];
        _currPanchayats = ['Others'];
        _currVillages = ['Others'];
      });
      return;
    }
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/taluks/$district'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<String>.from(data['data']);
        if (!list.contains('Others')) list.add('Others');
        setState(() {
          _currTaluks = list;
          final curT = _curTalukCtrl.text.trim();
          if (curT.isNotEmpty && curT != 'Others') {
            final matchIdx = list.indexWhere((e) => e.trim().toLowerCase() == curT.toLowerCase());
            if (matchIdx == -1) {
              _manualCurrTalukCtrl.text = curT;
              _curTalukCtrl.text = 'Others';
            } else {
              _curTalukCtrl.text = list[matchIdx];
            }
          }
        });
        if (_curTalukCtrl.text == 'Others') {
          setState(() {
            _currPanchayats = ['Others'];
            if (_curPanchayatCtrl.text.trim().isNotEmpty && _curPanchayatCtrl.text != 'Others') {
              _manualCurrPanchayatCtrl.text = _curPanchayatCtrl.text.trim();
              _curPanchayatCtrl.text = 'Others';
            }
            _currVillages = ['Others'];
            if (_curVillageCtrl.text.trim().isNotEmpty && _curVillageCtrl.text != 'Others') {
              _manualCurrVillageCtrl.text = _curVillageCtrl.text.trim();
              _curVillageCtrl.text = 'Others';
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrPanchayats(String taluk) async {
    if (taluk == 'Others') {
      setState(() {
        _currPanchayats = ['Others'];
        _currVillages = ['Others'];
      });
      return;
    }
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/panchayats/$taluk'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<String>.from(data['data']);
        if (!list.contains('Others')) list.add('Others');
        setState(() {
          _currPanchayats = list;
          final curP = _curPanchayatCtrl.text.trim();
          if (curP.isNotEmpty && curP != 'Others') {
            final matchIdx = list.indexWhere((e) => e.trim().toLowerCase() == curP.toLowerCase());
            if (matchIdx == -1) {
              _manualCurrPanchayatCtrl.text = curP;
              _curPanchayatCtrl.text = 'Others';
            } else {
              _curPanchayatCtrl.text = list[matchIdx];
            }
          }
        });
        if (_curPanchayatCtrl.text == 'Others') {
          setState(() {
            _currVillages = ['Others'];
            if (_curVillageCtrl.text.trim().isNotEmpty && _curVillageCtrl.text != 'Others') {
              _manualCurrVillageCtrl.text = _curVillageCtrl.text.trim();
              _curVillageCtrl.text = 'Others';
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchCurrVillages(String panchayat) async {
    if (panchayat == 'Others') {
      setState(() => _currVillages = ['Others']);
      return;
    }
    try {
      final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/villages/$panchayat'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = List<String>.from(data['data']);
        if (!list.contains('Others')) list.add('Others');
        setState(() {
          _currVillages = list;
          final curV = _curVillageCtrl.text.trim();
          if (curV.isNotEmpty && curV != 'Others') {
            final matchIdx = list.indexWhere((e) => e.trim().toLowerCase() == curV.toLowerCase());
            if (matchIdx == -1) {
              _manualCurrVillageCtrl.text = curV;
              _curVillageCtrl.text = 'Others';
            } else {
              _curVillageCtrl.text = list[matchIdx];
            }
          }
        });
      }
    } catch (_) {}
  }



  Future<void> _submit() async {
    final invalidFields = _formKey.currentState!.validateGranularly();
    final isFormValid = invalidFields.isEmpty;
    final hasPhoto = _hasValidMemberPhoto;
    if (!hasPhoto) {
      setState(() => _photoError = true);
    }

    if (!isFormValid) {
      final firstInvalidCtx = invalidFields.first.context;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (firstInvalidCtx.mounted) {
          Scrollable.ensureVisible(
            firstInvalidCtx,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
            alignment: 0.3,
          );
        } else if (_scrollController.hasClients) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
          );
        }
      });
      return;
    }

    if (!hasPhoto) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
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

    setState(() => _isSaving = true);

    try {

      var request = http.MultipartRequest('POST', Uri.parse(ApiConfig.updateMember));

      

      // Basic Fields

      request.fields['user_id'] = widget.userId.toString();

      request.fields['role'] = widget.userRole.toString();

      final actor = await SessionManager.getCurrentActor();
      if (actor.userId != null) {
        request.fields['actor_id'] = actor.userId.toString();
      } else if (widget.requesterId != null) {
        request.fields['actor_id'] = widget.requesterId.toString();
      }
      if (actor.userName != null && actor.userName!.trim().isNotEmpty) {
        request.fields['actor_name'] = actor.userName!.trim();
      }
      request.fields['actor_role'] = (actor.userRole ?? widget.userRole).toString();

      request.fields['is_privilege'] = _isPrivilege.toString();
      if (_isManagerViewer) {
        request.fields['data_verified'] = _isDataVerified ? 'true' : 'false';
      }

      request.fields['name'] = _nameCtrl.text.trim();

      request.fields['phone'] = _phoneCtrl.text.trim();

      request.fields['whatsapp'] = _whatsappCtrl.text.trim();

      

      final phoneCountry = countries.firstWhere((c) => c.code == _phoneCountryCode, orElse: () => countries.firstWhere((c) => c.code == 'IN'));

      request.fields['mobile_country_code'] = '+${phoneCountry.dialCode}';

      

      final whatsappCountry = countries.firstWhere((c) => c.code == _whatsappCountryCode, orElse: () => countries.firstWhere((c) => c.code == 'IN'));

      request.fields['whatsapp_country_code'] = '+${whatsappCountry.dialCode}';



      request.fields['email'] = _emailCtrl.text.trim();

      request.fields['dob'] = _dobCtrl.text.trim();

      request.fields['gender'] = _gender ?? '';

      request.fields['blood_group'] = _bloodGroup ?? '';

      request.fields['married'] = _married ?? '';

      request.fields['alive_status'] = _aliveStatus ?? 'Alive';

      request.fields['relationship'] = _relationship == 'Other' ? _otherRelationshipCtrl.text.trim() : (_relationship ?? '');

      request.fields['valuvu'] = _valuvuCtrl.text.trim();

      request.fields['thottam'] = _thottamCtrl.text.trim();

      request.fields['kulam'] = _kulam ?? '';

      

      // Career

      request.fields['education'] = (_education == 'Others' || _education == 'Other') ? _educationCtrl.text.trim() : (_education ?? '');

      request.fields['profession'] = (_profession == 'Others' || _profession == 'Other') ? _professionCtrl.text.trim() : (_profession ?? '');

      final bool canPublish = _profession == 'Doctor' || _profession == 'Lawyer';

      final bool isPub = canPublish && _publishOption == 'Yes';

      request.fields['is_profile_published'] = isPub.toString();

      request.fields['profile_publish_comments'] = (!isPub) ? _publishCommentsCtrl.text.trim() : '';

      if (isPub) {

        request.fields['specialization'] = _specializationCtrl.text.trim();

        request.fields['qualifications'] = _qualificationsCtrl.text.trim().isNotEmpty 

            ? _qualificationsCtrl.text.trim() 

            : ((_education == 'Others' || _education == 'Other') ? _educationCtrl.text.trim() : (_education ?? ''));

        request.fields['workplace'] = _workplaceCtrl.text.trim();

        request.fields['experience_years'] = _experienceCtrl.text.trim();

        request.fields['bio_summary'] = _bioSummaryCtrl.text.trim();

      }

      request.fields['business'] = '';

      request.fields['business_website'] = '';



      

      // Native Address

      String fullStreet = _streetCtrl.text.trim();

      String doorNo = '';

      String streetName = fullStreet;

      if (fullStreet.contains(',')) {

        int commaIndex = fullStreet.indexOf(',');

        doorNo = fullStreet.substring(0, commaIndex).trim();

        streetName = fullStreet.substring(commaIndex + 1).trim();

      }

      request.fields['district'] = _district == 'Others' ? _manualDistrictCtrl.text.trim() : (_district ?? '');

      request.fields['taluk'] = _taluk == 'Others' ? _manualTalukCtrl.text.trim() : (_taluk ?? '');

      request.fields['panchayat'] = _panchayat == 'Others' ? _manualPanchayatCtrl.text.trim() : (_panchayat ?? '');

      request.fields['village'] = _village == 'Others' ? _manualVillageCtrl.text.trim() : (_village ?? '');

      request.fields['street'] = streetName;

      request.fields['door_no'] = doorNo;

      request.fields['pincode'] = _pincodeCtrl.text.trim();

      

      // Current Address

      String fullCurStreet = _curStreetCtrl.text.trim();

      String curDoorNo = '';

      String curStreetName = fullCurStreet;

      if (fullCurStreet.contains(',')) {

        int commaIndex = fullCurStreet.indexOf(',');

        curDoorNo = fullCurStreet.substring(0, commaIndex).trim();

        curStreetName = fullCurStreet.substring(commaIndex + 1).trim();

      }

      request.fields['cur_address_type'] = _curAddressType ?? '';

      

      if (_curAddressType == 'TamilNadu') {

        request.fields['cur_state'] = '';

        request.fields['cur_district'] = _curDistrict == 'Others' ? _manualCurrDistrictCtrl.text.trim() : (_curDistrict ?? '');

        request.fields['cur_taluk'] = _curTalukCtrl.text.trim() == 'Others' ? _manualCurrTalukCtrl.text.trim() : _curTalukCtrl.text.trim();

        request.fields['cur_panchayat'] = _curPanchayatCtrl.text.trim() == 'Others' ? _manualCurrPanchayatCtrl.text.trim() : _curPanchayatCtrl.text.trim();

        request.fields['cur_village'] = _curVillageCtrl.text.trim() == 'Others' ? _manualCurrVillageCtrl.text.trim() : _curVillageCtrl.text.trim();

        request.fields['cur_street'] = curStreetName;

        request.fields['cur_door_no'] = curDoorNo;

        request.fields['cur_pincode'] = _curPincodeCtrl.text.trim();

        request.fields['nri_country'] = '';

        request.fields['nri_state'] = '';

        request.fields['nri_city'] = '';

        request.fields['nri_zip'] = '';

        request.fields['nri_full_address'] = '';

      } else if (_curAddressType == 'OtherState') {

        request.fields['cur_state'] = _curState == 'Others' ? _manualCurStateCtrl.text.trim() : (_curState ?? '');

        request.fields['cur_district'] = _curDistrict == 'Others' ? _manualCurrDistrictCtrl.text.trim() : (_curDistrict ?? '');

        request.fields['cur_taluk'] = '';

        request.fields['cur_panchayat'] = '';

        request.fields['cur_village'] = '';

        request.fields['cur_street'] = curStreetName;

        request.fields['cur_door_no'] = curDoorNo;

        request.fields['cur_pincode'] = _curPincodeCtrl.text.trim();

        request.fields['nri_country'] = '';

        request.fields['nri_state'] = '';

        request.fields['nri_city'] = '';

        request.fields['nri_zip'] = '';

        request.fields['nri_full_address'] = '';

      } else if (_curAddressType == 'NRI') {

        request.fields['cur_state'] = '';

        request.fields['cur_district'] = '';

        request.fields['cur_taluk'] = '';

        request.fields['cur_panchayat'] = '';

        request.fields['cur_village'] = '';

        request.fields['cur_street'] = '';

        request.fields['cur_door_no'] = '';

        request.fields['cur_pincode'] = '';

        request.fields['nri_country'] = _nriCountry == 'Others' ? _nriCountryCtrl.text.trim() : (_nriCountry ?? '');

        request.fields['nri_state'] = _nriState == 'Others' ? _nriStateCtrl.text.trim() : (_nriState ?? '');

        request.fields['nri_city'] = _nriCity == 'Others' ? _nriCityCtrl.text.trim() : (_nriCity ?? '');

        request.fields['nri_zip'] = _nriZipCtrl.text.trim();

        request.fields['nri_full_address'] = _nriFullAddressCtrl.text.trim();

      } else {

        request.fields['cur_state'] = _curState ?? '';

        request.fields['cur_district'] = _curDistrict == 'Others' ? _manualCurrDistrictCtrl.text.trim() : (_curDistrict ?? '');

        request.fields['cur_taluk'] = _curTalukCtrl.text.trim() == 'Others' ? _manualCurrTalukCtrl.text.trim() : _curTalukCtrl.text.trim();

        request.fields['cur_panchayat'] = _curPanchayatCtrl.text.trim() == 'Others' ? _manualCurrPanchayatCtrl.text.trim() : _curPanchayatCtrl.text.trim();

        request.fields['cur_village'] = _curVillageCtrl.text.trim() == 'Others' ? _manualCurrVillageCtrl.text.trim() : _curVillageCtrl.text.trim();

        request.fields['cur_street'] = curStreetName;

        request.fields['cur_door_no'] = curDoorNo;

        request.fields['cur_pincode'] = _curPincodeCtrl.text.trim();

        request.fields['nri_country'] = _nriCountryCtrl.text.trim();

        request.fields['nri_state'] = _nriStateCtrl.text.trim();

        request.fields['nri_city'] = _nriCityCtrl.text.trim();

        request.fields['nri_zip'] = _nriZipCtrl.text.trim();

        request.fields['nri_full_address'] = _nriFullAddressCtrl.text.trim();

      }



      // Files helper for Web/Mobile

      Future<void> addFile(String field, dynamic file) async {

        if (file is XFile) {

          if (kIsWeb) {

            request.files.add(http.MultipartFile.fromBytes(field, await file.readAsBytes(), filename: file.name));

          } else {

            request.files.add(await http.MultipartFile.fromPath(field, file.path));

          }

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



      final streamedResponse = await request.send();

      final res = await http.Response.fromStream(streamedResponse);



      if (mounted) {

        if (res.statusCode == 200) {

          String successMsg = widget.userRole != 3 

              ? 'Details updated and verified successfully.' 

              : 'Details updated successfully and sent for approval.';

          showStatusDialog(

            context,

            title: 'Success',

            message: successMsg,

            type: DialogType.success,

            onOk: widget.onBack,

          );

        } else {

          final err = (jsonDecode(res.body)['detail'] ?? 'Update failed').toString();
          final lowerErr = err.toLowerCase();
          final isPhoneErr = lowerErr.contains('another family') ||
              lowerErr.contains('phone') ||
              lowerErr.contains('mobile') ||
              lowerErr.contains('number');
          final isEmailErr = lowerErr.contains('email');

          if (isPhoneErr) {
            setState(() {
              _phoneServerError = err;
              _lastPhoneErrorValue = _phoneCtrl.text.trim();
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _phoneFieldKey.currentState?.validate();
            });
          } else if (isEmailErr) {
            setState(() {
              _emailServerError = err;
              _lastEmailErrorValue = _emailCtrl.text.trim();
            });
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _emailFieldKey.currentState?.validate();
            });
          }

          showStatusDialog(

            context,

            title: 'Error',

            message: err,

            type: DialogType.error,

            onOk: isPhoneErr
                ? () {
                    final focusCtx = _phoneFocusNode.context;
                    if (focusCtx != null) {
                      Future.delayed(const Duration(milliseconds: 100), () {
                        Scrollable.ensureVisible(
                          focusCtx,
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeInOut,
                          alignment: 0.4,
                        );
                        _phoneFocusNode.requestFocus();
                      });
                    }
                  }
                : null,

          );

        }

      }

    } catch (e) {

      if (mounted) {

        showStatusDialog(

          context,

          title: 'Connection Error',

          message: 'Unable to communicate with the server.',

          type: DialogType.error,

        );

      }

    } finally {

      if (mounted) setState(() => _isSaving = false);

    }

  }



  @override

  Widget build(BuildContext context) {

    final bool isMobile = MediaQuery.of(context).size.width < 800;



    return ClipRRect(

      borderRadius: BorderRadius.circular(16),

      child: Container(

        color: Colors.white,

        child: Column(

          children: [

              // Header

              Container(

                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),

                decoration: const BoxDecoration(

                  color: Colors.white,

                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 1)],

                ),

            child: Row(

              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [

                Expanded(

                  child: Wrap(

                    crossAxisAlignment: WrapCrossAlignment.center,

                    children: [

                      const Icon(Icons.account_circle, color: _darkBrown, size: 28),

                      const SizedBox(width: 12),

                      Text(widget.title?.contains('Member Details') == true ? (AppLocalizations.of(context)?.updateMemberDetailsTitle ?? 'Update Member Details: ') : (AppLocalizations.of(context)?.updateMyDetailsTitle ?? 'Update My Details: '), style: const TextStyle(color: _darkBrown, fontWeight: FontWeight.bold, fontSize: 18)),

                      Text(widget.userData['Familymembershipid'] ?? '', style: const TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 18)),

                    ],

                  ),

                ),

                const SizedBox(width: 8),

                Container(

                  decoration: BoxDecoration(

                    color: Colors.white,

                    shape: BoxShape.circle,

                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],

                  ),

                  child: IconButton(

                    icon: const Icon(Icons.close, color: _darkBrown, size: 20),

                    onPressed: widget.onBack,

                  ),

                ),

              ],

            ),

          ),



          Expanded(

            child: SingleChildScrollView(

              controller: _scrollController,

              physics: const BouncingScrollPhysics(),

              child: Padding(

                padding: const EdgeInsets.all(24),

            child: Form(

              key: _formKey,

              onChanged: () {

                setState(() {});

              },

              child: Column(

                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  if (_isManagerViewer) ...[

                    _buildMembershipTypeSection(isMobile),

                    const SizedBox(height: 16),

                    if (widget.requesterId != null && widget.requesterId.toString() != widget.userId.toString()) ...[

                      _buildSystemRoleSection(isMobile),

                      const SizedBox(height: 24),

                    ] else

                      const SizedBox(height: 8),

                  ],

                  _sectionTitle('Basic Details', Icons.person_outline),

                  _buildBasicSection(isMobile),

                  const SizedBox(height: 24),

                  _sectionTitle('Education & Career Details', Icons.work_outline),

                  _buildEducationSection(isMobile),

                  const SizedBox(height: 24),

                  _sectionTitle('Native Address', Icons.home_outlined),

                  _buildAddressSection(isMobile),

                  const SizedBox(height: 24),

                  _sectionTitle('Current Address', Icons.location_on_outlined),

                  _buildCurrentAddressSection(isMobile),

                  const SizedBox(height: 24),

                  _sectionTitle('Documents', Icons.description_outlined),

                  _buildDocumentsSection(isMobile),

                  if (_isManagerViewer) ...[
                    const SizedBox(height: 24),
                    _buildDataVerificationCard(),
                  ],

                  const SizedBox(height: 32),



                  // Confirmation Checkbox

                  Row(

                    children: [

                      Checkbox(

                        value: _isConfirmed,

                        onChanged: (v) => setState(() => _isConfirmed = v!),

                        activeColor: _darkBrown,

                      ),

                      Expanded(

                        child: Text(AppLocalizations.of(context)?.confirmDetailsCorrect ?? 'I confirm that the above details are correct.', 

                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: _darkBrown)),

                      ),

                    ],

                  ),

                  const SizedBox(height: 32),



                  Center(

                    child: SizedBox(

                      width: 250,

                      height: 50,

                      child: ElevatedButton(

                        onPressed: _isSaving || !_isConfirmed || (!_isManagerViewer && !_hasChanges()) ? null : _submit,

                        style: ElevatedButton.styleFrom(

                          backgroundColor: _darkBrown,

                          foregroundColor: Colors.white,

                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),

                          elevation: 2,

                        ),

                        child: _isSaving 

                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 

                          : Text(AppLocalizations.of(context)?.saveDetailsBtn ?? 'Save Details', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: 0.5)),

                      ),

                    ),

                  ),

                ],

              ),

            ),

          ),

        ),

      ),

      ],

      ),

      ),

    );

  }



  Widget _sectionTitle(String title, IconData icon) {
    final bool hasAsterisk = title.contains('*');
    final String cleanTitle = title.replaceAll('*', '').trim();
    String translatedTitle = cleanTitle;
    final loc = AppLocalizations.of(context);
    if (loc != null) {
      if (cleanTitle == 'Basic Details') translatedTitle = loc.basicDetails ?? cleanTitle;
      else if (cleanTitle == 'Education & Career Details') translatedTitle = loc.educationCareerDetails ?? cleanTitle;
      else if (cleanTitle == 'Native Address') translatedTitle = loc.nativeAddress ?? cleanTitle;
      else if (cleanTitle == 'Current Address') translatedTitle = loc.currentAddress ?? cleanTitle;
      else if (cleanTitle == 'Documents') translatedTitle = loc.documents ?? cleanTitle;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(children: [
        Container(width: 4, height: 20, decoration: BoxDecoration(color: _gold, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 12),
        Icon(icon, size: 20, color: _darkBrown),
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
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _darkBrown),
                )
              : Text(translatedTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _darkBrown)),
        ),
      ]),
    );
  }

  Widget _buildBasicSection(bool isMobile) {

    return Container(

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),

      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Row 1: Relationship, Name, Phone

        _row(isMobile, [

          Column(

            crossAxisAlignment: CrossAxisAlignment.start,

            children: [

              (widget.userRole == 3 || _relationship?.trim().toLowerCase() == 'head')
                  ? _readOnlyField(
                      'Relationship *',
                      (widget.userRole == 3 && ['father', 'mother', 'grand father', 'grand mother'].contains(_relationship?.trim().toLowerCase()))
                          ? 'Head'
                          : (_relationship ?? ''),
                    )
                  : _dropField('Relationship *', _relationships, _relationship, (v) {

                setState(() {

                  _relationship = v;

                  if (['Wife', 'Daughter', 'Mother', 'Grand Mother', 'Daughter-in-law', 'Sister'].contains(v)) {

                    _gender = 'Female';

                  } else if (['Husband', 'Son', 'Father', 'Grand Father', 'Son-in-law', 'Brother'].contains(v)) {

                    _gender = 'Male';

                  }

                  if (['Wife', 'Husband', 'Father', 'Mother', 'Grand Father', 'Grand Mother', 'Daughter-in-law', 'Son-in-law'].contains(v)) {

                    _married = 'Yes';

                  }

                });

              }),

              if (_relationship == 'Other') ...[

                const SizedBox(height: 16),

                _textField('Specify Relationship *', _otherRelationshipCtrl, required: true),

              ]

            ],

          ),

          _textField('Name *', _nameCtrl, required: true),

          _intlPhoneField('Phone Number *', _phoneCtrl, required: true),

        ]),

        const SizedBox(height: 24),

        // Row 2: DOB, Gender, Blood Group

        _row(isMobile, [

          _dateField('Date Of Birth *', _dobCtrl),

          _radioField('Gender *', ['Male', 'Female', 'Other'], _gender, (v) => setState(() => _gender = v)),

          _dropField('Blood Group *', _bloodGroups, _bloodGroup, (v) => setState(() => _bloodGroup = v)),

        ]),

        const SizedBox(height: 24),

        // Row 3: Blood Group, Email, Whatsapp

        _row(isMobile, [

          _textField('Email', _emailCtrl, inputType: TextInputType.emailAddress),

          Column(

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

                          onChanged: (v) => setState(() {

                            _whatsappSameAsPhone = v!;

                            if (v) {

                              _whatsappCtrl.text = _phoneCtrl.text;

                              _whatsappCountryCode = _phoneCountryCode;

                            }

                          }),

                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,

                          visualDensity: const VisualDensity(horizontal: -4, vertical: -4),

                        ),

                      ),

                      const SizedBox(width: 6),

                      Text(AppLocalizations.of(context)?.sameAsPhone ?? 'Same as Phone', style: const TextStyle(fontSize: 10)),

                    ],

                  ),

                ],

              ),

              CustomPhoneField(

                label: '',

                controller: _whatsappCtrl,

                initialCountryCode: _whatsappCountryCode,

                readOnly: _whatsappSameAsPhone,

                onCountryChanged: (c) {

                  setState(() {

                    _whatsappCountryCode = c.code;

                    _whatsappCtrl.clear();

                  });

                },

                validator: (v) {

                  return null;

                },

              ),

            ],

          ),

          _radioField('Married *', ['Yes', 'No'], _married, (v) {

            bool isMarriedLocked = ['Wife', 'Husband', 'Father', 'Mother', 'Grand Father', 'Grand Mother', 'Daughter-in-law', 'Son-in-law'].contains(_relationship);

            if (v == 'No' && isMarriedLocked) {

              showStatusDialog(

                context,

                title: 'Married Status Locked',

                message: 'Married status is automatically set to Yes for relationship "$_relationship".',

                type: DialogType.info,

              );

              setState(() => _married = 'Yes');

            } else {

              setState(() => _married = v);

            }

          }),

        ]),

        const SizedBox(height: 24),

        // Row 4: Married, Alive, Valuvu

        _row(isMobile, [

          _radioField('Alive Status', ['Alive', 'Dead'], _aliveStatus ?? 'Alive', (v) => setState(() => _aliveStatus = v)),

          _textField('Valuvu', _valuvuCtrl),

          _textField('Thottam', _thottamCtrl),

        ]),

        const SizedBox(height: 24),

        // Row 5: Thottam, Kulam, Exist Family ID

        _row(isMobile, [

          (_relationship?.trim().toLowerCase() == 'head')
              ? _readOnlyField('Kulam *', _kulam ?? 'Poondurai Kaadai')
              : _dropField('Kulam *', _kulams, _kulam, (v) => setState(() => _kulam = v)),

          if (!isMobile) const Expanded(child: SizedBox()),

          if (!isMobile) const Expanded(child: SizedBox()),

        ]),

      ]),

    );

  }



  Widget _buildEducationSection(bool isMobile) {

    final bool isEligibleForDirectory = _profession == 'Doctor' || _profession == 'Lawyer';

    final bool isTamil = Localizations.localeOf(context).languageCode == 'ta';



    return Container(

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(

        color: Colors.white,

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: Colors.grey.shade200),

      ),

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          _row(isMobile, [

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('Education *', _educations, _education, (v) {

                  setState(() {

                    _education = v;

                    final mapped = _getProfessionForEducation(v);

                    if (mapped != null) {

                      _profession = mapped;
                      _professionCtrl.clear();

                      if (_profession != 'Doctor' && _profession != 'Lawyer') {

                        _isProfilePublished = false;

                        _publishOption = 'No';

                      }

                    } else {

                      _profession = null;
                      _professionCtrl.clear();
                      _isProfilePublished = false;
                      _publishOption = 'No';

                    }

                    if (v != null) {

                      if (_qualificationsCtrl.text.trim().isEmpty || _educations.contains(_qualificationsCtrl.text.trim())) {

                        _qualificationsCtrl.text = v;

                      }

                    }

                  });

                }),
                if (_education == 'Others' || _education == 'Other') ...[
                  const SizedBox(height: 12),
                  _textField('Enter Education *', _educationCtrl, required: true),
                ],
              ],
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('Profession *', _getFilteredProfessions(_education), _profession, (v) {

                  setState(() {

                    _profession = v;

                    if (_profession != 'Doctor' && _profession != 'Lawyer') {

                      _isProfilePublished = false;

                      _publishOption = 'No';

                    }

                  });

                }),
                if (_profession == 'Others' || _profession == 'Other') ...[
                  const SizedBox(height: 12),
                  _textField('Enter Profession *', _professionCtrl, required: true),
                ],
              ],
            ),

          ]),

          if (isEligibleForDirectory) ...[

            const SizedBox(height: 20),

            // 1. Directory Publish Dropdown (Yes / No)

            _row(isMobile, [

              _dropField(

                isTamil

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

              if (!isMobile) const Expanded(child: SizedBox()),

            ]),

            const SizedBox(height: 16),



            // 2. When YES: Show detailed Doctor / Lawyer form

            if (_publishOption == 'Yes') ...[

              Container(

                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(

                  color: const Color(0xFFFEF3C7).withOpacity(0.3),

                  borderRadius: BorderRadius.circular(14),

                  border: Border.all(color: const Color(0xFFC49A3C).withOpacity(0.55), width: 1.2),

                ),

                child: Column(

                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [

                    Row(

                      children: [

                        Container(

                          padding: const EdgeInsets.all(8),

                          decoration: BoxDecoration(

                            color: const Color(0xFF5D1712).withOpacity(0.1),

                            borderRadius: BorderRadius.circular(8),

                          ),

                          child: Icon(

                            _profession == 'Doctor' ? Icons.medical_services_outlined : Icons.gavel_outlined,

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

                                _profession == 'Doctor'

                                    ? (isTamil

                                        ? 'மருத்துவர் அடைவு விவரங்கள் ("உயிர் காக்கும் கரங்கள்")'

                                        : 'Doctor Directory Profile Details ("Uyir Kaakkum Karangal")')

                                    : (isTamil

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

                                isTamil

                                    ? 'கீழே உள்ள விவரங்களை நிரப்பினால் சமூக மக்கள் உங்களை எளிதில் தொடர்புகொள்ள முடியும்.'

                                    : 'Please provide professional details so community members can connect with you.',

                                style: TextStyle(

                                  fontSize: 12,

                                  color: Colors.grey.shade700,

                                ),

                              ),

                            ],

                          ),

                        ),

                      ],

                    ),

                    const SizedBox(height: 20),

                    // Row 1: Specialization & Experience

                    _row(isMobile, [

                      _textField(

                        _profession == 'Doctor'

                            ? (isTamil ? 'சிறப்பு மருத்துவத் துறை (Specialization) *' : 'Medical Specialization *')

                            : (isTamil ? 'சட்டப் பயிற்சித் துறை (Specialization) *' : 'Legal Practice Area *'),

                        _specializationCtrl,

                        required: true,

                        maxLength: 150,

                      ),

                      _textField(

                        isTamil ? 'அனுபவம் (ஆண்டுகள்)' : 'Experience (Years)',

                        _experienceCtrl,

                        inputType: TextInputType.number,

                        inputFormatters: [

                          FilteringTextInputFormatter.digitsOnly,

                          LengthLimitingTextInputFormatter(2),

                        ],

                      ),

                    ]),

                    const SizedBox(height: 18),

                    // Row 2: Qualifications & Current Workplace

                    _row(isMobile, [

                      _textField(

                        isTamil ? 'கல்வித் தகுதிகள் (Qualifications) *' : 'Education & Qualifications *',

                        _qualificationsCtrl,

                        required: true,

                        maxLength: 150,

                      ),

                      _textField(

                        _profession == 'Doctor'

                            ? (isTamil ? 'பணிபுரியும் மருத்துவமனை / கிளினிக்' : 'Current Hospital / Clinic Workplace')

                            : (isTamil ? 'பணிபுரியும் அலுவலகம் / நீதிமன்றம்' : 'Current Chambers / Court / Law Firm'),

                        _workplaceCtrl,

                        maxLength: 200,

                      ),

                    ]),

                    const SizedBox(height: 18),

                    // Row 3: Bio / Summary

                    _textField(

                      isTamil ? 'சுருக்கமான அறிமுகம் / விவரம் (Bio Summary)' : 'Brief Bio / Professional Summary',

                      _bioSummaryCtrl,

                      maxLines: 3,

                      maxLength: 500,

                    ),

                  ],

                ),

              ),

            ],

          ],

        ],

      ),

    );

  }



  bool get _isNativeAddressComplete {
    final hasDist = _district != null && _district!.isNotEmpty &&
        (_district != 'Others' || _manualDistrictCtrl.text.trim().isNotEmpty);
    final hasTaluk = _taluk != null && _taluk!.isNotEmpty &&
        (_taluk != 'Others' || _manualTalukCtrl.text.trim().isNotEmpty);
    final hasPanch = _panchayat != null && _panchayat!.isNotEmpty &&
        (_panchayat != 'Others' || _manualPanchayatCtrl.text.trim().isNotEmpty);
    final hasVill = _village != null && _village!.isNotEmpty &&
        (_village != 'Others' || _manualVillageCtrl.text.trim().isNotEmpty);
    final street = _streetCtrl.text.trim();
    final hasStreet = street.length >= 4 && RegExp(r'[a-zA-Z]').hasMatch(street);
    final pin = _pincodeCtrl.text.trim();
    final hasPin = pin.length == 6 && RegExp(r'^[0-9]+$').hasMatch(pin) && pin.startsWith('6');
    return hasDist && hasTaluk && hasPanch && hasVill && hasStreet && hasPin;
  }

  void _unlockSameAsNativeIfActive() {
    if (_currSameAsNative && mounted) {
      setState(() => _currSameAsNative = false);
    }
  }

  void _attachNativeUnlockListeners() {
    String lastStreet = _streetCtrl.text;
    String lastPin = _pincodeCtrl.text;
    String lastMDist = _manualDistrictCtrl.text;
    String lastMTaluk = _manualTalukCtrl.text;
    String lastMPanch = _manualPanchayatCtrl.text;
    String lastMVill = _manualVillageCtrl.text;

    _streetCtrl.addListener(() {
      if (_streetCtrl.text != lastStreet) {
        lastStreet = _streetCtrl.text;
        _unlockSameAsNativeIfActive();
      }
    });
    _pincodeCtrl.addListener(() {
      if (_pincodeCtrl.text != lastPin) {
        lastPin = _pincodeCtrl.text;
        _unlockSameAsNativeIfActive();
      }
    });
    _manualDistrictCtrl.addListener(() {
      if (_manualDistrictCtrl.text != lastMDist) {
        lastMDist = _manualDistrictCtrl.text;
        _unlockSameAsNativeIfActive();
      }
    });
    _manualTalukCtrl.addListener(() {
      if (_manualTalukCtrl.text != lastMTaluk) {
        lastMTaluk = _manualTalukCtrl.text;
        _unlockSameAsNativeIfActive();
      }
    });
    _manualPanchayatCtrl.addListener(() {
      if (_manualPanchayatCtrl.text != lastMPanch) {
        lastMPanch = _manualPanchayatCtrl.text;
        _unlockSameAsNativeIfActive();
      }
    });
    _manualVillageCtrl.addListener(() {
      if (_manualVillageCtrl.text != lastMVill) {
        lastMVill = _manualVillageCtrl.text;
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
          setState(() {
            _currSameAsNative = nextVal;
            if (nextVal) {
              _curAddressType = 'TamilNadu';
              _curDistrict = _district;
              _currDistricts = List.from(_districts);
              _manualCurrDistrictCtrl.text = _manualDistrictCtrl.text;

              _curTalukCtrl.text = _taluk ?? '';
              _currTaluks = List.from(_taluks);
              _manualCurrTalukCtrl.text = _manualTalukCtrl.text;

              _curPanchayatCtrl.text = _panchayat ?? '';
              _currPanchayats = List.from(_panchayats);
              _manualCurrPanchayatCtrl.text = _manualPanchayatCtrl.text;

              _curVillageCtrl.text = _village ?? '';
              _currVillages = List.from(_villages);
              _manualCurrVillageCtrl.text = _manualVillageCtrl.text;

              _curStreetCtrl.text = _streetCtrl.text;
              _curPincodeCtrl.text = _pincodeCtrl.text;
            }
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: _currSameAsNative ? _darkBrown : Colors.grey.shade400),
            borderRadius: BorderRadius.circular(8),
            color: _currSameAsNative ? _darkBrown.withOpacity(0.06) : Colors.transparent,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: _currSameAsNative,
                  activeColor: _darkBrown,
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
                    setState(() {
                      _currSameAsNative = nextVal;
                      if (nextVal) {
                        _curAddressType = 'TamilNadu';
                        _curDistrict = _district;
                        _currDistricts = List.from(_districts);
                        _manualCurrDistrictCtrl.text = _manualDistrictCtrl.text;

                        _curTalukCtrl.text = _taluk ?? '';
                        _currTaluks = List.from(_taluks);
                        _manualCurrTalukCtrl.text = _manualTalukCtrl.text;

                        _curPanchayatCtrl.text = _panchayat ?? '';
                        _currPanchayats = List.from(_panchayats);
                        _manualCurrPanchayatCtrl.text = _manualPanchayatCtrl.text;

                        _curVillageCtrl.text = _village ?? '';
                        _currVillages = List.from(_villages);
                        _manualCurrVillageCtrl.text = _manualVillageCtrl.text;

                        _curStreetCtrl.text = _streetCtrl.text;
                        _curPincodeCtrl.text = _pincodeCtrl.text;
                      }
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              const Text('Same as Native', style: TextStyle(color: _darkBrown, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentAddressSection(bool isMobile) {

    return Container(

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),

      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        isMobile 

          ? Column(

              crossAxisAlignment: CrossAxisAlignment.start,

              children: [

                _radioField('Current Address Type *', ['Tamil Nadu', 'Other State', 'NRI'], _curAddressType == 'TamilNadu' ? 'Tamil Nadu' : (_curAddressType == 'OtherState' ? 'Other State' : (_curAddressType == 'NRI' ? 'NRI' : null)), (v) {

                  final nextType = v == 'Tamil Nadu'
                      ? 'TamilNadu'
                      : (v == 'Other State' ? 'OtherState' : (v == 'NRI' ? 'NRI' : null));
                  if (nextType == null || nextType == _curAddressType) return;

                  setState(() {

                    _curAddressType = nextType;
                    _currSameAsNative = false;

                    _curDistrict = null;

                    _curTalukCtrl.clear();

                    _curPanchayatCtrl.clear();

                    _curVillageCtrl.clear();

                    _manualCurrDistrictCtrl.clear();

                    _manualCurrTalukCtrl.clear();

                    _manualCurrPanchayatCtrl.clear();

                    _manualCurrVillageCtrl.clear();

                    _currTaluks = [];

                    _currPanchayats = [];

                    _currVillages = [];

                    _curStreetCtrl.clear();

                    _curPincodeCtrl.clear();

                    _nriZipCtrl.clear();

                    _nriFullAddressCtrl.clear();

                    _curState = null;

                    _nriCountry = null;

                    _nriState = null;

                    _nriCity = null;

                    if (nextType == 'TamilNadu') {

                       _fetchCurrDistricts();

                    } else if (nextType == 'OtherState') {

                       _updateStates('India');

                    }

                  });

                }),

                if (_curAddressType == 'TamilNadu') ...[

                  const SizedBox(height: 12),

                  _buildSameAsNativeControl(),

                ],

              ],

            )

          : Row(

              mainAxisAlignment: MainAxisAlignment.spaceBetween,

              children: [

                _radioField('Current Address Type *', ['Tamil Nadu', 'Other State', 'NRI'], _curAddressType == 'TamilNadu' ? 'Tamil Nadu' : (_curAddressType == 'OtherState' ? 'Other State' : (_curAddressType == 'NRI' ? 'NRI' : null)), (v) {

                  final nextType = v == 'Tamil Nadu'
                      ? 'TamilNadu'
                      : (v == 'Other State' ? 'OtherState' : (v == 'NRI' ? 'NRI' : null));
                  if (nextType == null || nextType == _curAddressType) return;

                  setState(() {

                    _curAddressType = nextType;
                    _currSameAsNative = false;

                    _curDistrict = null;

                    _curTalukCtrl.clear();

                    _curPanchayatCtrl.clear();

                    _curVillageCtrl.clear();

                    _manualCurrDistrictCtrl.clear();

                    _manualCurrTalukCtrl.clear();

                    _manualCurrPanchayatCtrl.clear();

                    _manualCurrVillageCtrl.clear();

                    _currTaluks = [];

                    _currPanchayats = [];

                    _currVillages = [];

                    _curStreetCtrl.clear();

                    _curPincodeCtrl.clear();

                    _nriZipCtrl.clear();

                    _nriFullAddressCtrl.clear();

                    _curState = null;

                    _nriCountry = null;

                    _nriState = null;

                    _nriCity = null;

                    if (nextType == 'TamilNadu') {

                       _fetchCurrDistricts();

                    } else if (nextType == 'OtherState') {

                       _updateStates('India');

                    }

                  });

                }),

                if (_curAddressType == 'TamilNadu')
                  _buildSameAsNativeControl(),

              ],

            ),

        const SizedBox(height: 24),

        

        if (_curAddressType == 'TamilNadu') ...[

          AbsorbPointer(
            absorbing: _currSameAsNative,
            child: Opacity(
              opacity: _currSameAsNative ? 0.65 : 1.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

           _row(isMobile, [

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('District *', _currDistricts, _curDistrict, (v) {
                  setState(() {
                    _curDistrict = v;
                    _curTalukCtrl.clear();
                    _curPanchayatCtrl.clear();
                    _curVillageCtrl.clear();
                    _manualCurrDistrictCtrl.clear();
                    _manualCurrTalukCtrl.clear();
                    _manualCurrPanchayatCtrl.clear();
                    _manualCurrVillageCtrl.clear();
                    if (v == 'Others') {
                      _currTaluks = ['Others'];
                      _currPanchayats = ['Others'];
                      _currVillages = ['Others'];
                    } else {
                      _currTaluks = [];
                      _currPanchayats = [];
                      _currVillages = [];
                    }
                  });
                  if (v != null && v != 'Others') _fetchCurrTaluks(v);
                }),
                if (_curDistrict == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter District *', _manualCurrDistrictCtrl, required: true),
                ],
              ],
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('Taluk *', _currTaluks, _curTalukCtrl.text, (v) {
                  setState(() {
                    _curTalukCtrl.text = v ?? '';
                    _curPanchayatCtrl.clear();
                    _curVillageCtrl.clear();
                    _manualCurrTalukCtrl.clear();
                    _manualCurrPanchayatCtrl.clear();
                    _manualCurrVillageCtrl.clear();
                    if (v == 'Others') {
                      _currPanchayats = ['Others'];
                      _currVillages = ['Others'];
                    } else {
                      _currPanchayats = [];
                      _currVillages = [];
                    }
                  });
                  if (v != null && v != 'Others') _fetchCurrPanchayats(v);
                }),
                if (_curTalukCtrl.text == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter Taluk *', _manualCurrTalukCtrl, required: true),
                ],
              ],
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('Panchayat *', _currPanchayats, _curPanchayatCtrl.text, (v) {
                  setState(() {
                    _curPanchayatCtrl.text = v ?? '';
                    _curVillageCtrl.clear();
                    _manualCurrPanchayatCtrl.clear();
                    _manualCurrVillageCtrl.clear();
                    if (v == 'Others') {
                      _currVillages = ['Others'];
                    } else {
                      _currVillages = [];
                    }
                  });
                  if (v != null && v != 'Others') _fetchCurrVillages(v);
                }),
                if (_curPanchayatCtrl.text == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter Panchayat *', _manualCurrPanchayatCtrl, required: true),
                ],
              ],
            ),

          ]),

          const SizedBox(height: 24),

          _row(isMobile, [

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('Village *', _currVillages, _curVillageCtrl.text, (v) {
                  setState(() {
                    _curVillageCtrl.text = v ?? '';
                    if (v != 'Others') _manualCurrVillageCtrl.clear();
                  });
                }),
                if (_curVillageCtrl.text == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter Village *', _manualCurrVillageCtrl, required: true),
                ],
              ],
            ),

            _textField('Door No & Street Name *', _curStreetCtrl, required: true),

            _textField('Pin Code *', _curPincodeCtrl, inputType: TextInputType.number, required: true,

              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)]),

          ]),

                ],
              ),
            ),
          ),

        ] else if (_curAddressType == 'OtherState') ...[

          _row(isMobile, [

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('State *', _withOthers(_stateNames), _curState, (v) {
                  setState(() {
                    _curState = v;
                    if (v == 'Others') {
                      _cityNames = [];
                      _curDistrict = null;
                    } else if (v != null) {
                      _manualCurStateCtrl.clear();
                      _updateCities('India', v);
                    }
                  });
                }),
                if (_curState == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter State Name *', _manualCurStateCtrl, required: true),
                ],
              ],
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('City *', _withOthers(_cityNames), _curDistrict, (v) {
                  setState(() {
                    _curDistrict = v;
                    if (v != 'Others') _manualCurrDistrictCtrl.clear();
                  });
                }),
                if (_curDistrict == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter City Name *', _manualCurrDistrictCtrl, required: true),
                ],
              ],
            ),

            _textField('Zip / Postal Code *', _curPincodeCtrl, inputType: TextInputType.number, required: true,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)]),

          ]),

          const SizedBox(height: 24),

          _textField('Door No & Street Name *', _curStreetCtrl, required: true),

          const SizedBox(height: 24),

          _textField('Full Address *', _nriFullAddressCtrl, required: true, maxLines: 3),

        ] else if (_curAddressType == 'NRI') ...[

          _row(isMobile, [

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('Country *', _withOthers(_countryNames), _nriCountry, (v) {
                  setState(() {
                    _nriCountry = v;
                    if (v == 'Others') {
                      _stateNames = [];
                      _cityNames = [];
                      _nriState = null;
                      _nriCity = null;
                    } else if (v != null) {
                      _nriCountryCtrl.clear();
                      _updateStates(v);
                    }
                  });
                }),
                if (_nriCountry == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter Country Name *', _nriCountryCtrl, required: true),
                ],
              ],
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('State *', _withOthers(_stateNames), _nriState, (v) {
                  setState(() {
                    _nriState = v;
                    if (v == 'Others') {
                      _cityNames = [];
                      _nriCity = null;
                    } else if (v != null && _nriCountry != null && _nriCountry != 'Others') {
                      _nriStateCtrl.clear();
                      _updateCities(_nriCountry!, v);
                    }
                  });
                }),
                if (_nriState == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter State Name *', _nriStateCtrl, required: true),
                ],
              ],
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _dropField('City *', _withOthers(_cityNames), _nriCity, (v) {
                  setState(() {
                    _nriCity = v;
                    if (v != 'Others') _nriCityCtrl.clear();
                  });
                }),
                if (_nriCity == 'Others') ...[
                  const SizedBox(height: 12),
                  _textField('Enter City Name *', _nriCityCtrl, required: true),
                ],
              ],
            ),

          ]),

          const SizedBox(height: 24),

          _row(isMobile, [

            _textField('Zip / Postal Code *', _nriZipCtrl, required: true, maxLength: 10),

            _textField('Door No & Street Name *', _curStreetCtrl, required: true),

          ]),

          const SizedBox(height: 24),

          _textField('Full Address *', _nriFullAddressCtrl, required: true, maxLines: 3),

        ],

      ]),

    );

  }



  Widget _buildDataVerificationCard() {
    final isTa = Localizations.localeOf(context).languageCode == 'ta';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isDataVerified ? Colors.green.shade300 : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: _isDataVerified ? Colors.green.shade700 : const Color(0xFF5D1712),
              ),
              const SizedBox(width: 8),
              Text(
                isTa ? 'சரிபார்க்கப்பட்ட தரவு நிலை' : 'Verified Data Status',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: _darkBrown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            isTa
                ? 'அனைத்து உறுப்பினர் விவரங்களையும் சரிபார்த்துவிட்டீர்களா?'
                : 'Have you checked and verified all member details?',
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              InkWell(
                onTap: () => setState(() => _isDataVerified = true),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _isDataVerified ? Colors.green.shade50 : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _isDataVerified ? Colors.green.shade400 : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: _isDataVerified,
                        onChanged: (_) => setState(() => _isDataVerified = true),
                        activeColor: Colors.green.shade700,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isTa ? 'ஆம்' : 'Yes',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _isDataVerified ? Colors.green.shade800 : _darkBrown,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              InkWell(
                onTap: () => setState(() => _isDataVerified = false),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: !_isDataVerified ? Colors.red.shade50 : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: !_isDataVerified ? Colors.red.shade300 : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Checkbox(
                        value: !_isDataVerified,
                        onChanged: (_) => setState(() => _isDataVerified = false),
                        activeColor: Colors.red.shade700,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isTa ? 'இல்லை' : 'No',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: !_isDataVerified ? Colors.red.shade800 : _darkBrown,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentsSection(bool isMobile) {
    final isTa = Localizations.localeOf(context).languageCode == 'ta';
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
      child: Column(children: [
        _row(isMobile, [
          _fileUploadField(
            '${AppLocalizations.of(context)?.passportPhotoLabel ?? 'Passport Photo'} *',
            _memberImage,
            (file) => setState(() {
              _memberImage = file;
              _removeMemberImage = false;
              _photoError = false;
            }),
            isImageOnly: true,
            hasError: _photoError && !_hasValidMemberPhoto,
            errorText: isTa ? 'பாஸ்போர்ட் புகைப்படம் அவசியம்' : 'Passport Photo is required',
            onRemoved: () {
              setState(() {
                _memberImage = null;
                _removeMemberImage = true;
                _photoError = true;
              });
            },
          ),
          _fileUploadField(
            AppLocalizations.of(context)?.communityCertificateLabel ?? 'Community Certificate',
            _communityCert,
            (file) => setState(() {
              _communityCert = file;
              _removeCommunityCert = false;
            }),
            isImageOnly: false,
            onRemoved: () {
              setState(() {
                _communityCert = null;
                _removeCommunityCert = true;
              });
            },
          ),
        ]),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'Note: File Size should be below 2MB. (JPG, JPEG, PNG only)',
            style: TextStyle(color: Colors.grey[600], fontSize: 11, fontStyle: FontStyle.italic),
          ),
        ),
      ]),
    );
  }

  Widget _fileUploadField(
    String label,
    dynamic file,
    ValueChanged<dynamic> onPicked, {
    bool isImageOnly = false,
    bool hasError = false,
    String? errorText,
    VoidCallback? onRemoved,
  }) {
    String fileName = AppLocalizations.of(context)?.chooseFile ?? 'Choose file...';
    Widget? previewWidget;
    bool hasFile = false;

    if (file != null) {
      if (file is String && file.isNotEmpty && file != 'null' && file != 'None') {
        hasFile = true;
        final cleanName = file.split('?').first.split('/').last.split('\\').last;
        final existingPrefix = AppLocalizations.of(context)?.existingFile ?? "Existing file: ";
        fileName = '$existingPrefix$cleanName';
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
          final imageUrl = _buildDocumentUrl(file);
          previewWidget = ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Image.network(
              imageUrl,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => const Icon(Icons.insert_drive_file, size: 28, color: _gold),
            ),
          );
        }
      } else if (file is XFile) {
        hasFile = true;
        fileName = file.name;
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
                      errorBuilder: (c, e, s) => const Icon(Icons.image, size: 28, color: _gold),
                    ),
                  );
                }
                return const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(Icons.image, size: 28, color: _gold),
                );
              },
            );
          } else {
            previewWidget = ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.file(File(file.path), width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.image, size: 28, color: _gold)),
            );
          }
        }
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildLabelText(label),
      const SizedBox(height: 8),
      Container(
        constraints: const BoxConstraints(minHeight: 62),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: hasError ? Colors.red.shade600 : Colors.grey.shade300),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: InkWell(
                onTap: () => _handleFileSelection(onPicked, isImageOnly: isImageOnly),
                borderRadius: BorderRadius.circular(6),
                child: Row(
                  children: [
                    if (previewWidget != null) ...[
                      previewWidget,
                      const SizedBox(width: 12),
                    ] else ...[
                      const Icon(Icons.upload_file, size: 18, color: _gold),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        fileName,
                        style: TextStyle(
                          fontSize: 13,
                          color: hasFile ? Colors.black87 : Colors.grey.shade600,
                          fontWeight: hasFile ? FontWeight.w500 : FontWeight.normal,
                        ),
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
                  onTap: () => _previewDocumentFile(file, docType: isImageOnly ? 'photo' : 'certificate'),
                  child: Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      shape: BoxShape.circle,
                      border: Border.all(color: _gold.withOpacity(0.5)),
                    ),
                    child: const Icon(Icons.visibility_outlined, color: _darkBrown, size: 16),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: 'Download',
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _downloadDocumentFile(file, docType: isImageOnly ? 'photo' : 'certificate'),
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
              if (onRemoved != null) ...[
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Remove',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: onRemoved,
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
          ],
        ),
      ),
      if (hasError && errorText != null) ...[
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Text(
            errorText,
            style: TextStyle(fontSize: 12, color: Colors.red.shade700),
          ),
        ),
      ],
    ]);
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
    final memberId = (widget.userData['Id'] ?? widget.userId).toString().trim();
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

  Future<({String name, Uint8List bytes})?> _resolveDocumentBytes(dynamic file, {String? docType}) async {
    if (file is XFile) {
      final bytes = await file.readAsBytes();
      return (name: file.name, bytes: bytes);
    }
    if (file is fp_pkg.PlatformFile) {
      if (file.bytes != null) {
        return (name: file.name, bytes: file.bytes!);
      }
      if (!kIsWeb && file.path != null) {
        final bytes = await File(file.path!).readAsBytes();
        return (name: file.name, bytes: bytes);
      }
    }
    if (file is String) {
      final trimmed = file.trim();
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

  Future<void> _downloadDocumentFile(dynamic file, {String? docType}) async {
    try {
      final resolved = await _resolveDocumentBytes(file, docType: docType);
      if (resolved == null) {
        if (file is String) {
          final trimmed = file.trim();
          if (trimmed.isNotEmpty && trimmed != 'null' && trimmed != 'None' && trimmed != 'No image') {
            final cleanName = trimmed.split('?').first.split('/').last.split('\\').last;
            final memberId = (widget.userData['Id'] ?? widget.userId).toString().trim();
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

  Future<void> _previewDocumentFile(dynamic file, {String? docType}) async {
    try {
      final resolved = await _resolveDocumentBytes(file, docType: docType);
      String? fallbackUrl;
      String? fallbackName;
      if (resolved == null && file is String) {
        final trimmed = file.trim();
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
                        color: isPdf ? Colors.red : _gold,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          displayName,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _darkBrown),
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
                                backgroundColor: _darkBrown,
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
                        onPressed: () => _downloadDocumentFile(file, docType: docType),
                        icon: const Icon(Icons.download_outlined, size: 18),
                        label: const Text('Download'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _darkBrown,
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



  Future<void> _handleFileSelection(ValueChanged<dynamic> onPicked, {bool isImageOnly = false}) async {
    if (isImageOnly) {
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
                              onPicked(captured);
                            }
                          } else {
                            _pickImageFromSource(img_picker.ImageSource.camera, onPicked);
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
                          _pickFile(onPicked, isImageOnly: true);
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
      await _pickFile(onPicked, isImageOnly: false);
    }
  }

  Future<void> _pickImageFromSource(img_picker.ImageSource source, ValueChanged<dynamic> onPicked) async {
    try {
      final picker = img_picker.ImagePicker();
      final picked = await picker.pickImage(
        source: source,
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
        onPicked(picked);
      }
    } catch (e) {
      debugPrint('Error capturing photo from camera: $e');
    }
  }

  Future<void> _pickFile(ValueChanged<dynamic> onPicked, {bool isImageOnly = false}) async {

    try {

      final allowedExtensions = isImageOnly 
          ? ['jpg', 'jpeg', 'png', 'webp'] 
          : ['jpg', 'jpeg', 'png', 'pdf'];

      final result = await fp_pkg.FilePicker.pickFiles(

        type: fp_pkg.FileType.custom,

        allowedExtensions: allowedExtensions,

        withData: true, // Crucial for Web

      );

      

      if (result != null && result.files.isNotEmpty) {

        final file = result.files.single;



        final ext = (file.extension ?? file.name.split('.').last).toLowerCase();

        if (!allowedExtensions.contains(ext)) {

          if (mounted) {

            showStatusDialog(

              context,

              title: 'Validation Error',

              message: isImageOnly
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



        if (kIsWeb) {
          if (file.bytes != null || file.path != null) {
            onPicked(file.bytes != null ? XFile.fromData(file.bytes!, name: file.name) : XFile(file.path!, name: file.name));
          }
        } else {

          if (file.path != null) {

            onPicked(XFile(file.path!, name: file.name));

          }

        }

      }

    } catch (e) {

      debugPrint('Error picking file: $e');

    }

  }



  Widget _buildAddressSection(bool isMobile) {

    return Container(

      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),

      child: Column(children: [

        _row(isMobile, [

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dropField('District *', _districts, _district, (v) {
                setState(() {
                  _district = v;
                  _taluk = null;
                  _panchayat = null;
                  _village = null;
                  _manualDistrictCtrl.clear();
                  _manualTalukCtrl.clear();
                  _manualPanchayatCtrl.clear();
                  _manualVillageCtrl.clear();
                  if (_currSameAsNative) _currSameAsNative = false;
                  if (v == 'Others') {
                    _taluks = ['Others'];
                    _panchayats = ['Others'];
                    _villages = ['Others'];
                  } else {
                    _taluks = [];
                    _panchayats = [];
                    _villages = [];
                  }
                });
                if (v != null && v != 'Others') _fetchTaluks(v);
              }),
              if (_district == 'Others') ...[
                const SizedBox(height: 12),
                _textField('Enter District *', _manualDistrictCtrl, required: true),
              ],
            ],
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dropField('Taluk *', _taluks, _taluk, (v) {
                setState(() {
                  _taluk = v;
                  _panchayat = null;
                  _village = null;
                  _manualTalukCtrl.clear();
                  _manualPanchayatCtrl.clear();
                  _manualVillageCtrl.clear();
                  if (_currSameAsNative) _currSameAsNative = false;
                  if (v == 'Others') {
                    _panchayats = ['Others'];
                    _villages = ['Others'];
                  } else {
                    _panchayats = [];
                    _villages = [];
                  }
                });
                if (v != null && v != 'Others') _fetchPanchayats(v);
              }),
              if (_taluk == 'Others') ...[
                const SizedBox(height: 12),
                _textField('Enter Taluk *', _manualTalukCtrl, required: true),
              ],
            ],
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dropField('Panchayat *', _panchayats, _panchayat, (v) {
                setState(() {
                  _panchayat = v;
                  _village = null;
                  _manualPanchayatCtrl.clear();
                  _manualVillageCtrl.clear();
                  if (_currSameAsNative) _currSameAsNative = false;
                  if (v == 'Others') {
                    _villages = ['Others'];
                  } else {
                    _villages = [];
                  }
                });
                if (v != null && v != 'Others') _fetchVillages(v);
              }),
              if (_panchayat == 'Others') ...[
                const SizedBox(height: 12),
                _textField('Enter Panchayat *', _manualPanchayatCtrl, required: true),
              ],
            ],
          ),

        ]),

        _row(isMobile, [

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dropField('Village *', _villages, _village, (v) {
                setState(() {
                  _village = v;
                  if (v != 'Others') _manualVillageCtrl.clear();
                  if (_currSameAsNative) _currSameAsNative = false;
                });
              }),
              if (_village == 'Others') ...[
                const SizedBox(height: 12),
                _textField('Enter Village *', _manualVillageCtrl, required: true),
              ],
            ],
          ),

          _textField('Door No & Street Name *', _streetCtrl, required: true),

          _textField('Pin Code *', _pincodeCtrl, inputType: TextInputType.number, required: true,

            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)]),

        ]),

      ]),

    );

  }



  Widget _row(bool isMobile, List<Widget> children) {

    if (isMobile) {

      return Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: children.map((w) => Padding(padding: const EdgeInsets.only(bottom: 12), child: w is Expanded ? w.child : w)).toList()

      );

    }

    return Row(

      crossAxisAlignment: CrossAxisAlignment.start,

      children: children.asMap().entries.map((entry) {

        final i = entry.key;

        final w = entry.value;

        return Expanded(

          child: Padding(

            padding: EdgeInsets.only(right: i < children.length - 1 ? 16 : 0),

            child: w is Expanded ? w.child : w,

          ),

        );

      }).toList(),

    );

  }



  Widget _textField(String label, TextEditingController ctrl, {TextInputType? inputType, bool required = false, List<TextInputFormatter>? inputFormatters, Widget? suffix, int maxLines = 1, int? maxLength}) {

    List<TextInputFormatter>? formatters = inputFormatters;

    if ((label.contains('Name') || label.contains('Thottam') || label.contains('Valuvu')) && !label.contains('Street') && !label.contains('Village')) {

      formatters = (formatters?.toList() ?? [])..add(FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s\.]')));

    }



    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      _buildLabelText(label),

      const SizedBox(height: 8),

      TextFormField(
        key: identical(ctrl, _emailCtrl) ? _emailFieldKey : null,
        controller: ctrl,

        autovalidateMode: AutovalidateMode.onUserInteraction,

        keyboardType: inputType,

        inputFormatters: formatters,

        maxLines: maxLines,

        maxLength: maxLength ?? 254,

        decoration: InputDecoration(

          counterText: "",

          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),

          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),

          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),

          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _darkBrown)),

          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.red.shade600, width: 1.5)),

          focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.red.shade700, width: 2)),

          errorStyle: TextStyle(color: Colors.red.shade700, fontSize: 12),

          errorMaxLines: 3,

          filled: true, fillColor: Colors.white,

          isDense: true,

          suffixIcon: suffix,

        ),

        validator: (v) {

          final val = v ?? '';

          if (val.isNotEmpty && val.trim().isEmpty) return 'Cannot contain only spaces';

          if (val != val.trim()) return 'Leading or trailing spaces are not allowed';

          if (label.contains('Email') && val.trim().isNotEmpty) {
            final trimmedEmail = val.trim();
            if (RegExp(r'[A-Z]').hasMatch(trimmedEmail)) return 'Email must be in lowercase only';
            if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(trimmedEmail)) return 'Invalid email';
            if (identical(ctrl, _emailCtrl) && _emailServerError != null) return _emailServerError;
          }

          if (label.contains('Name') && !label.contains('Street') && !label.contains('Village')) {

            if (required && val.trim().isEmpty) return 'Required';

            if (val.trim().isNotEmpty && val.trim().length < 3) return 'Name must be at least 3 characters';

            if (val.trim().isNotEmpty && !RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(val.trim())) return 'Only letters, spaces, and dots allowed';
            if (val.trim().isNotEmpty && !RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Name must contain at least one letter';

          }

          if ((label.contains('Thottam') || label.contains('Valuvu')) && val.trim().isNotEmpty) {

            if (!RegExp(r'^[a-zA-Z\s\.]+$').hasMatch(val.trim())) return 'Only letters, spaces, and dots allowed';
            if (!RegExp(r'[a-zA-Z]').hasMatch(val.trim())) return 'Must contain at least one letter';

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

            if (identical(ctrl, _nriZipCtrl) && _curAddressType == 'NRI') {
              final nriErr = _validateNriPostalCode(val, _nriCountry, _nriState, _nriCity);
              if (nriErr != null) return nriErr;
            } else if (identical(ctrl, _curPincodeCtrl) && _curAddressType == 'OtherState') {
              final pinErr = _validateOtherStatePin(val, _curState, _curDistrict);
              if (pinErr != null) return pinErr;
            } else {
              if (!RegExp(r'^[0-9]+$').hasMatch(val)) return 'Only numbers allowed';

              if (label.toLowerCase().contains('pin code') && val.length != 6) return 'Pin Code must be 6 digits';

              if (int.tryParse(val) == 0) return 'Invalid PIN code';

              final bool isTamilNaduPin = identical(ctrl, _pincodeCtrl) ||
                  (identical(ctrl, _curPincodeCtrl) && _curAddressType == 'TamilNadu');

              if (isTamilNaduPin && (!val.startsWith('6') || RegExp(r'^(\d)\1{5}$').hasMatch(val))) {
                return !val.startsWith('6')
                    ? 'Tamil Nadu PIN code must start with 6'
                    : 'Invalid PIN code';
              }
            }

          }

          if (required && val.trim().isEmpty) return 'Required';

          return null;

        },

      ),

    ]);

  }



  String? _validateOtherStatePin(String pin, String? state, String? city) {
    final effectiveState = state == 'Others' ? _manualCurStateCtrl.text.trim() : state;
    final effectiveCity = city == 'Others' ? _manualCurrDistrictCtrl.text.trim() : city;
    return PostalCodeValidator.validateIndianPin(pin, state: effectiveState, city: effectiveCity);
  }

  String? _validateNriPostalCode(String zip, String? country, String? state, String? city) {
    final effectiveCountry = country == 'Others' ? _nriCountryCtrl.text.trim() : country;
    final effectiveState = state == 'Others' ? _nriStateCtrl.text.trim() : state;
    final effectiveCity = city == 'Others' ? _nriCityCtrl.text.trim() : city;
    return PostalCodeValidator.validateNriPostalCode(
      zip,
      country: effectiveCountry,
      state: effectiveState,
      city: effectiveCity,
    );
  }

  Future<void> _checkPhoneExistence(String phone) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/check-existence'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'phone': phone,
          'family_id': widget.userData['Familymembershipid']?.toString(),
          'exclude_id': int.tryParse((widget.userData['Id'] ?? widget.userId)?.toString() ?? ''),
        }),
      );
      if (response.statusCode == 200 && mounted && _phoneCtrl.text.trim() == phone) {
        final data = jsonDecode(response.body);
        if (data['phone_exists'] == true) {
          setState(() {
            _phoneServerError = 'Phone number already registered to another family';
            _lastPhoneErrorValue = phone;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _phoneFieldKey.currentState?.validate();
          });
        } else if (_phoneServerError != null) {
          setState(() {
            _phoneServerError = null;
            _lastPhoneErrorValue = null;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _phoneFieldKey.currentState?.validate();
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _checkEmailExistence(String email) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/check-existence'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim(),
          'exclude_id': int.tryParse((widget.userData['Id'] ?? widget.userId)?.toString() ?? ''),
        }),
      );
      if (response.statusCode == 200 && mounted && _emailCtrl.text.trim() == email.trim()) {
        final data = jsonDecode(response.body);
        if (data['email_exists'] == true) {
          setState(() {
            _emailServerError = 'Email already registered';
            _lastEmailErrorValue = email.trim();
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _emailFieldKey.currentState?.validate();
          });
        } else if (_emailServerError != null) {
          setState(() {
            _emailServerError = null;
            _lastEmailErrorValue = null;
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _emailFieldKey.currentState?.validate();
          });
        }
      }
    } catch (_) {}
  }

  Widget _intlPhoneField(String label, TextEditingController ctrl, {bool required = false}) {

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      _buildLabelText(label),

      const SizedBox(height: 8),

      CustomPhoneField(

        fieldKey: identical(ctrl, _phoneCtrl) ? _phoneFieldKey : null,

        focusNode: identical(ctrl, _phoneCtrl) ? _phoneFocusNode : null,

        errorText: identical(ctrl, _phoneCtrl) ? _phoneServerError : null,

        label: '',

        controller: ctrl,

        initialCountryCode: _phoneCountryCode,

        onCountryChanged: (c) {

          setState(() {

            _phoneCountryCode = c.code;

            ctrl.clear();

            if (_whatsappSameAsPhone) {

              _whatsappCountryCode = c.code;

              _whatsappCtrl.clear();

            }

          });

        },

        validator: (v) {

          final val = ctrl.text;

          if (required && val.isEmpty) return 'Required';

          if (identical(ctrl, _phoneCtrl) && _phoneServerError != null) {
            return _phoneServerError;
          }

          return null;

        },

      ),

    ]);

  }



  Widget _dropField(String label, List<String> items, String? value, ValueChanged<String?> onChanged) {

    String? matchedValue = value;

    if (value != null && value.isNotEmpty) {

      final valTrimmed = value.trim().toLowerCase();

      try {

        matchedValue = items.firstWhere((item) => item.trim().toLowerCase() == valTrimmed);

      } catch (_) {

        matchedValue = value;

      }

    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      _buildLabelText(label),

      const SizedBox(height: 8),

      CustomDropdownSearch(

        label: '',

        dropdownItems: items,

        value: matchedValue,

        onChanged: onChanged,

        validator: label.contains('*')
            ? (val) => (val == null || val.trim().isEmpty) ? 'Required' : null
            : null,

      ),

    ]);

  }

  Widget _readOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabelText(label),
        const SizedBox(height: 8),
        TextFormField(
          key: ValueKey('readonly_${label}_$value'),
          initialValue: value,
          readOnly: true,
          enableInteractiveSelection: false,
          style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w500),
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
            filled: true,
            fillColor: Colors.grey.shade100,
            isDense: true,
          ),
        ),
      ],
    );
  }



  Widget _dateField(String label, TextEditingController ctrl) {

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

      _buildLabelText(label),

      const SizedBox(height: 8),

      TextFormField(
        key: identical(ctrl, _emailCtrl) ? _emailFieldKey : null,
        controller: ctrl,

        readOnly: true,

        autovalidateMode: AutovalidateMode.onUserInteraction,

        validator: label.contains('*')
            ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
            : null,

        decoration: InputDecoration(

          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),

          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),

          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),

          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _darkBrown)),

          errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.red.shade600, width: 1.5)),

          focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.red.shade700, width: 2)),

          errorStyle: TextStyle(color: Colors.red.shade700, fontSize: 12),

          filled: true, fillColor: Colors.white, isDense: true,

          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18, color: _darkBrown),

        ),

        onTap: () async {

          final picked = await showDatePicker(context: context, initialDate: DateTime.tryParse(ctrl.text) ?? DateTime.now(), firstDate: DateTime(1900), lastDate: DateTime.now());

          if (picked != null) ctrl.text = '${picked.year}-${picked.month.toString().padLeft(2,'0')}-${picked.day.toString().padLeft(2,'0')}';

        },

      ),

    ]);

  }



  Widget _radioField(String label, List<String> options, String? value, ValueChanged<String?> onChanged) {

    return FormField<String>(
      key: ValueKey('radio_${label}_$value'),
      initialValue: value,
      validator: label.contains('*')
          ? (_) => (value == null || value.trim().isEmpty) ? 'Please select an option' : null
          : null,
      builder: (field) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          _buildLabelText(label),

          const SizedBox(height: 8),

          Container(
            padding: field.hasError ? const EdgeInsets.symmetric(horizontal: 8, vertical: 6) : EdgeInsets.zero,
            decoration: field.hasError
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade600, width: 1.5),
                    color: Colors.red.shade50.withOpacity(0.35),
                  )
                : null,
            child: Wrap(

              spacing: 16,

              runSpacing: 8,

              children: options.map((o) => Row(mainAxisSize: MainAxisSize.min, children: [

                SizedBox(

                  width: 24,

                  height: 24,

                  child: Radio<String>(

                    value: o, 

                    groupValue: value, 

                    onChanged: (v) {
                      field.didChange(v);
                      onChanged(v);
                    }, 

                    activeColor: _darkBrown, 

                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,

                    visualDensity: const VisualDensity(horizontal: -4, vertical: -4),

                  ),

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

                    return Text(display, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _darkBrown));

                  }

                ),

              ])).toList(),

            ),
          ),
          if (field.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text(field.errorText!, style: TextStyle(color: Colors.red.shade700, fontSize: 12)),
            ),

        ]);
      },
    );

  }

  Widget _buildLabelText(String label) {

    bool hasAsterisk = label.contains('*');

    String baseLabel = label.replaceAll('*', '').trim();

    String translatedLabel = baseLabel;

    

    final loc = AppLocalizations.of(context);

    if (loc != null) {

      if (baseLabel == 'Relationship') translatedLabel = loc.relationshipHeader ?? baseLabel;

      else if (baseLabel == 'Name') translatedLabel = loc.nameHeader ?? baseLabel;

      else if (baseLabel == 'Phone Number') translatedLabel = loc.phoneNumberLabel ?? baseLabel;

      else if (baseLabel == 'Date Of Birth') translatedLabel = loc.dateOfBirthLabel ?? baseLabel;

      else if (baseLabel == 'Gender') translatedLabel = loc.genderHeader ?? baseLabel;

      else if (baseLabel == 'Blood Group') translatedLabel = loc.bloodGroupLabel ?? baseLabel;

      else if (baseLabel == 'Email') translatedLabel = loc.emailLabel ?? baseLabel;

      else if (baseLabel == 'WhatsApp Number') translatedLabel = loc.whatsappNumberLabel ?? baseLabel;

      else if (baseLabel == 'Married') translatedLabel = loc.marriedStatusLabel ?? baseLabel;

      else if (baseLabel == 'Alive Status') translatedLabel = loc.aliveStatusLabel ?? baseLabel;

      else if (baseLabel == 'Valuvu') translatedLabel = loc.valuvuLabel ?? baseLabel;

      else if (baseLabel == 'Thottam') translatedLabel = loc.thottamLabel ?? baseLabel;

      else if (baseLabel == 'Kulam') translatedLabel = loc.kulamLabel ?? baseLabel;

      else if (baseLabel == 'Education') translatedLabel = loc.educationLabel ?? baseLabel;

      else if (baseLabel == 'Profession') translatedLabel = loc.professionLabel ?? baseLabel;

      else if (baseLabel == 'District') translatedLabel = loc.districtHeader ?? baseLabel;

      else if (baseLabel == 'Taluk') translatedLabel = loc.talukHeader ?? baseLabel;

      else if (baseLabel == 'Panchayat') translatedLabel = loc.panchayatHeader ?? baseLabel;

      else if (baseLabel == 'Village') translatedLabel = loc.villageUpperHeader ?? baseLabel;

      else if (baseLabel == 'Door No & Street Name') translatedLabel = loc.streetNameLabel ?? baseLabel;

      else if (baseLabel == 'Pin Code' || baseLabel == 'Zip / Postal Code') translatedLabel = loc.pincodeLabel ?? baseLabel;

      else if (baseLabel == 'Current Address Type') translatedLabel = loc.currentAddressTypeLabel ?? baseLabel;

      else if (baseLabel == 'State') translatedLabel = loc.stateLabel ?? baseLabel;

      else if (baseLabel == 'Country') translatedLabel = loc.countryLabel ?? baseLabel;

      else if (baseLabel == 'City') translatedLabel = loc.cityVillageLabel ?? baseLabel;

      else if (baseLabel == 'Full Address') translatedLabel = loc.fullAddressLabel ?? baseLabel;

      else if (baseLabel == 'Passport Photo' || baseLabel == 'Passport size photo') translatedLabel = loc.passportPhotoLabel ?? baseLabel;

    }



    if (hasAsterisk) {

      return Text.rich(

        TextSpan(

          text: '$translatedLabel ',

          children: const [

            TextSpan(text: '*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),

          ],

        ),

        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _darkBrown),

      );

    }

    return Text(translatedLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _darkBrown));

  }



  Widget _buildSystemRoleSection(bool isMobile) {
    final isTa = Localizations.localeOf(context).languageCode == 'ta';
    final bool isMgr = _targetSystemRole == 1 || _targetSystemRole == 4;
    final bool isCoord = _targetSystemRole == 2;
    final Color roleColor = isMgr
        ? const Color(0xFF6A1B9A)
        : (isCoord ? Colors.orange.shade800 : _darkBrown);
    final String roleLabel = isMgr
        ? (isTa ? 'மேலாளர் (MANAGER)' : 'MANAGER')
        : (isCoord
            ? (isTa ? 'ஒருங்கிணைப்பாளர் (COORDINATOR)' : 'COORDINATOR')
            : (isTa ? 'உறுப்பினர் (MEMBER)' : 'MEMBER'));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: roleColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.manage_accounts_outlined, color: roleColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTa ? 'உறுப்பினர் பதவி (System Role)' : 'System Role',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _darkBrown),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: roleColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: roleColor.withOpacity(0.35)),
                  ),
                  child: Text(
                    roleLabel,
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: roleColor),
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF6A1B9A),
              side: const BorderSide(color: Color(0xFF6A1B9A)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onPressed: () async {
              final fmid = (widget.userData['Familymembershipid'] ?? widget.userData['familymembershipid'] ?? 'N/A').toString();
              final updatedRole = await UpdateMemberRoleDialog.show(
                context,
                targetMemberId: widget.userId,
                familyId: fmid,
                memberName: _nameCtrl.text.trim().isNotEmpty
                    ? _nameCtrl.text.trim()
                    : (widget.userData['Name']?.toString() ?? 'Member'),
                mobile: _phoneCtrl.text.trim(),
                currentRole: _targetSystemRole,
                requesterId: widget.requesterId,
                requesterRole: widget.userRole,
              );
              if (updatedRole != null && mounted) {
                setState(() => _targetSystemRole = updatedRole);
              }
            },
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: Text(
              isTa ? 'பதவியை மாற்று' : 'Change Role',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembershipTypeSection(bool isMobile) {

    final isTa = Localizations.localeOf(context).languageCode == 'ta';

        final bool hasAssignedId = _privilegeId != null && _privilegeId!.isNotEmpty;
    final String displayBadgeId = hasAssignedId
        ? _privilegeId!
        : (_nextPrivilegeId != null && _nextPrivilegeId!.isNotEmpty
            ? _nextPrivilegeId!
            : (isTa ? 'அடுத்த சிறப்பு எண்' : 'Next PRV ID'));



    return Container(

      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(

        color: _isPrivilege ? const Color(0xFFFFFDF5) : Colors.white,

        borderRadius: BorderRadius.circular(12),

        border: Border.all(

          color: _isPrivilege ? const Color(0xFFC49A3C) : Colors.grey.shade300,

          width: _isPrivilege ? 1.5 : 1.0,

        ),

        boxShadow: [

          BoxShadow(

            color: Colors.black.withOpacity(0.04),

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

                  color: _isPrivilege ? const Color(0xFFFFF8E1) : const Color(0xFF5D1712).withOpacity(0.1),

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

                      isTa ? 'உறுப்பினர் வகை (Membership Type)' : 'Membership Type Selection',

                      style: const TextStyle(

                        fontSize: 15,

                        fontWeight: FontWeight.bold,

                        color: _darkBrown,

                      ),

                    ),

                    Text(

                      isTa

                          ? 'வழக்கமான அல்லது சிறப்பு உறுப்பினர் வகையைத் தேர்ந்தெடுக்கவும்.'

                          : 'Choose whether this member is a Standard or Privileged member.',

                      style: const TextStyle(fontSize: 12, color: Colors.black54),

                    ),

                  ],

                ),

              ),

            ],

          ),

          const SizedBox(height: 16),

          isMobile

              ? Column(

                  children: [

                    _buildStandardMemberOption(isTa),

                    const SizedBox(height: 12),

                    _buildPrivilegeMemberOption(isTa, displayBadgeId, hasAssignedId),

                  ],

                )

              : Row(

                  children: [

                    Expanded(child: _buildStandardMemberOption(isTa)),

                    const SizedBox(width: 12),

                    Expanded(child: _buildPrivilegeMemberOption(isTa, displayBadgeId, hasAssignedId)),

                  ],

                ),

        ],

      ),

    );

  }



  Widget _buildStandardMemberOption(bool isTa) {

    return InkWell(

      onTap: () => setState(() => _isPrivilege = false),

      borderRadius: BorderRadius.circular(10),

      child: Container(

        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),

        decoration: BoxDecoration(

          color: !_isPrivilege ? const Color(0xFF5D1712).withOpacity(0.08) : Colors.grey.shade50,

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

                    isTa ? 'வழக்கமான உறுப்பினர் (Standard Member)' : 'Standard Member (Non-Privilege)',

                    style: TextStyle(

                      fontWeight: FontWeight.bold,

                      fontSize: 13.5,

                      color: !_isPrivilege ? const Color(0xFF5D1712) : Colors.black87,

                    ),

                  ),

                  Text(

                    isTa ? 'நிரந்தர எண் மட்டுமே (Privilege எண் மறைக்கப்படும்)' : 'Permanent Member ID only (Privileged ID hidden)',

                    style: const TextStyle(fontSize: 11, color: Colors.black54),

                  ),

                ],

              ),

            ),

          ],

        ),

      ),

    );

  }



  Widget _buildPrivilegeMemberOption(bool isTa, String displayBadgeId, bool hasAssignedId) {

    return InkWell(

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

                        isTa ? 'சிறப்பு உறுப்பினர் (Privilege Member)' : 'Privilege Member',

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

                        child: Text(

                          displayBadgeId,

                          style: const TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.white),

                        ),

                      ),

                    ],

                  ),

                  Text(

                    hasAssignedId ? (isTa ? 'நிரந்தர எண் + சிறப்பு எண் ($displayBadgeId)' : 'Dual ID: Permanent + Privilege ID ($displayBadgeId)') : (isTa ? 'நிரந்தர எண் + புதிய சிறப்பு எண் ($displayBadgeId ஒதுக்கப்படும்)' : 'Dual ID: Permanent + Next Privilege ID ($displayBadgeId)'),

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

    );

  }



}

