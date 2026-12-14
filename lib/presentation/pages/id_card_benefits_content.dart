import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/api_config.dart';
import '../../utils/download_helper.dart';
import '../../utils/notification_helper.dart';

class IdCardBenefitsContent extends StatefulWidget {
  const IdCardBenefitsContent({super.key});

  @override
  State<IdCardBenefitsContent> createState() => _IdCardBenefitsContentState();
}

class _IdCardBenefitsContentState extends State<IdCardBenefitsContent> {
  bool _isTamil = true;
  bool _isDownloadingIdCard = false;
  int _imageTimestamp = DateTime.now().millisecondsSinceEpoch;
  Map<String, dynamic>? _userData;
  int? _userId;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('userId');
      if (userId != null) {
        _userId = userId;
        final res = await http.get(Uri.parse('${ApiConfig.baseUrl}/api/user-details/$userId'));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          if (mounted) {
            setState(() {
              _userData = data['data'];
              _imageTimestamp = DateTime.now().millisecondsSinceEpoch;
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching user data for ID card: $e');
    }
  }

  Future<void> _downloadIdCard() async {
    if (_userId == null || _isDownloadingIdCard) return;
    setState(() => _isDownloadingIdCard = true);
    try {
      final url = '${ApiConfig.baseUrl}/api/download-id-card/$_userId?origin=${ApiConfig.webOrigin}';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final fallbackId = (_userData?['Familymembershipid'] ?? _userId).toString();
        String fileName = 'ID_Card_$fallbackId.pdf';
        final disposition = response.headers['content-disposition'];
        if (disposition != null) {
          final match = RegExp(r'filename="?([^"]+)"?').firstMatch(disposition);
          if (match != null && match.group(1) != null && match.group(1)!.trim().isNotEmpty) {
            fileName = match.group(1)!.trim();
          }
        }

        if (kIsWeb) {
          downloadFileBytes(response.bodyBytes, fileName, mimeType: 'application/pdf');
          if (mounted) {
            NotificationHelper.showSuccess(
              context,
              _isTamil ? 'அடையாள அட்டை பதிவிறக்கப்பட்டது.' : 'ID Card downloaded successfully.',
            );
          }
        } else {
          final savedPath = await FilePicker.saveFile(
            dialogTitle: 'Save ID Card',
            fileName: fileName,
            type: FileType.custom,
            allowedExtensions: ['pdf'],
            bytes: response.bodyBytes,
          );
          if (savedPath != null && savedPath.isNotEmpty) {
            if (!Platform.isAndroid && !Platform.isIOS && !savedPath.startsWith('content://')) {
              await File(savedPath).writeAsBytes(response.bodyBytes);
            }
            if (mounted) {
              NotificationHelper.showSuccess(
                context,
                _isTamil ? 'அடையாள அட்டை சாதனத்தில் சேமிக்கப்பட்டது.' : 'ID Card saved to device.',
              );
            }
          }
        }
      } else {
        if (mounted) {
          NotificationHelper.showError(
            context,
            _isTamil ? 'அடையாள அட்டையைப் பதிவிறக்க முடியவில்லை.' : 'Failed to download ID Card.',
          );
        }
      }
    } catch (e) {
      debugPrint('Error downloading ID card: $e');
      if (mounted) {
        NotificationHelper.showError(
          context,
          _isTamil ? 'அடையாள அட்டையைப் பதிவிறக்க முடியவில்லை.' : 'Could not download ID Card.',
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloadingIdCard = false);
    }
  }

  final List<Map<String, dynamic>> _benefits = [
    {
      'icon': Icons.warning_amber_rounded,
      'en': {
        'title': 'Emergency Response Support',
        'desc': 'Provides immediate identification and quick support for safety and crisis management.',
      },
      'ta': {
        'title': 'அவசர கால உதவி ஆதரவு',
        'desc': 'பாதுகாப்பு மற்றும் பேரிடர் மேலாண்மைக்கு உடனடி அடையாளத்தையும் விரைவான ஆதரவையும் வழங்குகிறது.',
      }
    },
    {
      'icon': Icons.fingerprint,
      'en': {
        'title': 'Unified ID Card System',
        'desc': 'Streamlines identification and connectivity across the entire organization or community.',
      },
      'ta': {
        'title': 'ஒருங்கிணைந்த அடையாள அட்டை',
        'desc': 'ஒட்டுமொத்த சமூகம் மற்றும் அமைப்பிற்குள் தடையற்ற அடையாளப்படுத்தலையும் இணைப்பையும் எளிதாக்குகிறது.',
      }
    },
    {
      'icon': Icons.qr_code_2,
      'en': {
        'title': 'QR Code with Family Details',
        'desc': 'Advanced digital integration for quick and secure access to essential kinship information.',
      },
      'ta': {
        'title': 'குடும்ப விவரங்களுடன் QR குறியீடு',
        'desc': 'அத்தியாவசிய குடும்ப விவரங்களை விரைவாகவும் பாதுகாப்பாகவும் அணுக உதவும் மேம்பட்ட டிஜிட்டல் ஒருங்கிணைப்பு.',
      }
    },
    {
      'icon': Icons.local_offer_outlined,
      'en': {
        'title': 'Business Offers & Discounts',
        'desc': 'Acts as a premium membership pass for exclusive economic benefits and discounts.',
      },
      'ta': {
        'title': 'பிரத்யேக வணிக சலுகைகள் & தள்ளுபடிகள்',
        'desc': 'பிரத்யேக பொருளாதார நன்மைகள் மற்றும் தள்ளுபடிகளைப் பெற ஒரு பிரீமியம் உறுப்பினர் அட்டையாகச் செயல்படுகிறது.',
      }
    },

    {
      'icon': Icons.local_fire_department_outlined,
      'en': {
        'title': 'Temple Pooja Initiatives',
        'desc': 'Facilitates seamless participation, priority bookings, and recognition in traditional community activities.',
      },
      'ta': {
        'title': 'கோயில் பூஜை வழிபாட்டு முன்னுரிமை',
        'desc': 'பாரம்பரிய சமூக மற்றும் ஆன்மீக வழிபாடுகளில் தடையற்ற பங்கேற்பு மற்றும் முன்னுரிமையை வழங்குகிறது.',
      }
    },
    {
      'icon': Icons.campaign_outlined,
      'en': {
        'title': 'Business Promotion Tools',
        'desc': 'Serves as an influential tool for networking, professional visibility, and business growth.',
      },
      'ta': {
        'title': 'வணிக மேம்பாட்டு வாய்ப்புகள்',
        'desc': 'சமூக உறவுகள், தொழில்முறை அங்கீகாரம் மற்றும் வணிக வளர்ச்சிக்கு ஒரு சிறந்த கருவியாக அமைகிறது.',
      }
    },
    {
      'icon': Icons.grass,
      'en': {
        'title': 'Agricultural Resources & Support',
        'desc': 'Connects agrarian members directly to sector-specific modern resources, guidance, and aid.',
      },
      'ta': {
        'title': 'விவசாய ஆதரவு மற்றும் வழிகாட்டுதல்',
        'desc': 'விவசாயப் பெருமக்களை நேரடியாக நவீன விவசாய வளங்கள், வழிகாட்டுதல் மற்றும் உதவிகளுடன் இணைக்கிறது.',
      }
    },
    {
      'icon': Icons.school_outlined,
      'en': {
        'title': 'Education Support & Career Guidance',
        'desc': 'Identifies students and young professionals for targeted academic scholarships and mentorship.',
      },
      'ta': {
        'title': 'கல்வி உதவி & தொழில் வழிகாட்டுதல்',
        'desc': 'மாணவச் செல்வங்கள் மற்றும் இளம் பட்டதாரிகளை அடையாளம் கண்டு பிரத்யேக கல்வி உதவித்தொகை மற்றும் வழிகாட்டுதலை வழங்குகிறது.',
      }
    },
    {
      'icon': Icons.work_outline,
      'en': {
        'title': 'Employment Assistance & Support',
        'desc': 'Validates member status for community-driven job placements, references, and assistance.',
      },
      'ta': {
        'title': 'வேலைவாய்ப்பு ஆதரவு மற்றும் வழிகாட்டல்',
        'desc': 'சமூக அளவிலான வேலைவாய்ப்பு, பரிந்துரைகள் மற்றும் உதவிக்கு உறுப்பினரின் தகுதியை உறுதிப்படுத்துகிறது.',
      }
    },
    {
      'icon': Icons.health_and_safety_outlined,
      'en': {
        'title': 'Group Insurance Benefits',
        'desc': 'Links the cardholder to collective medical security, health benefits, and life cover.',
      },
      'ta': {
        'title': 'குழு காப்பீட்டுத் திட்டம்',
        'desc': 'அட்டைதாரர்களை கூட்டு மருத்துவப் பாதுகாப்பு, சுகாதார நன்மைகள் மற்றும் ஆயுள் காப்பீட்டுடன் இணைக்கிறது.',
      }
    },
    {
      'icon': Icons.water_drop_outlined,
      'en': {
        'title': 'Water Welfare & Ecological Renewal',
        'desc': 'Directs contributions and volunteer efforts to community-driven pond renovations and water body revival.',
      },
      'ta': {
        'title': 'நீர்வழித் தடம் & குளம் சீரமைப்பு',
        'desc': 'சமூக அளவிலான குளம் சீரமைப்பு மற்றும் நீர்நிலை மீட்புப் பணிகளுக்கு பங்களிப்புகளையும் தன்னார்வ முயற்சிகளையும் வழிநடத்துகிறது.',
      }
    }
  ];

  @override
  Widget build(BuildContext context) {
    final langKey = _isTamil ? 'ta' : 'en';

    return Stack(
      children: [
        // Background watermark image
        Positioned.fill(
          child: Opacity(
            opacity: 0.15, // Increased opacity so it is visible
            child: Image.asset(
              'assets/images/perumal kovil.png',
              fit: BoxFit.cover,
            ),
          ),
        ),
        
        SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header & Language Toggle
              MediaQuery.of(context).size.width > 800
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(width: 40, height: 2, color: const Color(0xFFC49A3C)),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    _isTamil ? 'சிறப்புச் சலுகைகள்' : 'EXCLUSIVE PRIVILEGES',
                                    style: const TextStyle(
                                      color: const Color(0xFFC49A3C),
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2.0,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _isTamil ? 'அடையாள அட்டை நன்மைகள்' : 'Advantages of the ID Card',
                              style: TextStyle(
                                fontSize: MediaQuery.of(context).size.width > 600 ? 42 : 28, // Responsive font size
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF2D1B18),
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 32),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_userId != null)
                            ElevatedButton.icon(
                              onPressed: _isDownloadingIdCard ? null : _downloadIdCard,
                              icon: _isDownloadingIdCard
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.file_download_outlined, size: 18),
                              label: Text(_isTamil ? 'அடையாள அட்டையைப் பதிவிறக்க' : 'Download ID Card', style: const TextStyle(fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5D1712),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                            ),
                          const SizedBox(width: 16),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.language, size: 18),
                            label: Text(_isTamil ? 'English' : 'தமிழ்', style: const TextStyle(fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF2D1B18),
                              side: BorderSide(color: const Color(0xFFC49A3C).withOpacity(0.5)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            onPressed: () {
                              setState(() {
                                _isTamil = !_isTamil;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(width: 40, height: 2, color: const Color(0xFFC49A3C)),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  _isTamil ? 'சிறப்புச் சலுகைகள்' : 'EXCLUSIVE PRIVILEGES',
                                  style: const TextStyle(
                                    color: const Color(0xFFC49A3C),
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 2.0,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _isTamil ? 'அடையாள அட்டை நன்மைகள்' : 'Advantages of the ID Card',
                            style: TextStyle(
                              fontSize: 28, // Responsive font size
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF2D1B18),
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_userId != null) ...[
                            ElevatedButton.icon(
                              onPressed: _isDownloadingIdCard ? null : _downloadIdCard,
                              icon: _isDownloadingIdCard
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                    )
                                  : const Icon(Icons.file_download_outlined, size: 18),
                              label: Text(_isTamil ? 'அடையாள அட்டையைப் பதிவிறக்க' : 'Download ID Card', style: const TextStyle(fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF5D1712),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          OutlinedButton.icon(
                            icon: const Icon(Icons.language, size: 18),
                            label: Text(_isTamil ? 'English' : 'தமிழ்', style: const TextStyle(fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF2D1B18),
                              side: BorderSide(color: const Color(0xFFC49A3C).withOpacity(0.5)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            ),
                            onPressed: () {
                              setState(() {
                                _isTamil = !_isTamil;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
              const SizedBox(height: 32),
              
              // Hero Section (Text + Flip Card)
              LayoutBuilder(
                builder: (context, constraints) {
                  Widget textSection = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isTamil 
                          ? 'பூந்துறை காடைகுல அடையாள அட்டை என்பது வெறும் அடையாளம் மட்டுமல்ல; இது கூட்டுப் பாதுகாப்பு, சமூகச் செழிப்பு மற்றும் பண்பாட்டுப் பாதுகாப்பிற்கான ஒரு நுழைவாயிலாகும். நமது உறுப்பினர்களை ஆதரிப்பதற்காக வடிவமைக்கப்பட்ட பதினொரு முக்கிய நன்மைகளை இங்கே ஆராயுங்கள்.' 
                          : 'The Poondurai Kaadai ID Card is more than an identity; it is a gateway to collective security, community prosperity, and cultural preservation. Explore the eleven core benefits designed to support and elevate our members.',
                        style: const TextStyle(
                          fontSize: 18,
                          height: 1.6,
                          color: Colors.black87,
                        ),
                      ),

                    ],
                  );

                  final bool isUserDisabled = _userData != null && (_userData!['is_disabled'] == true || _userData!['is_disabled'] == 1 || _userData!['is_disabled']?.toString().toLowerCase() == 'true');
                  final String? disabledReason = _userData != null ? _userData!['disabled_reason']?.toString() : null;

                  Widget cardSection = Column(
                    children: [
                      if (isUserDisabled)
                        Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red.shade300, width: 1.5),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.block, color: Colors.red, size: 28),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _isTamil
                                        ? 'உங்கள் அடையாள அட்டை நிர்வாகியினால் முடக்கப்பட்டிருக்கிறது. அடையாள அட்டை விவரங்கள் காண்பிக்கப்படாது.'
                                        : 'Your ID Card has been disabled by the manager. ID Card details will not be populated.',
                                      style: TextStyle(color: Colors.red.shade900, fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                    if (disabledReason != null && disabledReason.trim().isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        _isTamil
                                          ? 'காரணம்: ${disabledReason.trim()}'
                                          : 'Reason: ${disabledReason.trim()}',
                                        style: TextStyle(color: Colors.red.shade800, fontSize: 13, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      _FlipCard(userData: _userData, imageTimestamp: _imageTimestamp),
                    ],
                  );

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      textSection,
                      const SizedBox(height: 48),
                      Center(child: cardSection),
                    ],
                  );
                },
              ),
              
              const SizedBox(height: 64),
              
              // Grid of benefits
              LayoutBuilder(
                builder: (context, constraints) {
                  int crossAxisCount = constraints.maxWidth > 1100 ? 3 : (constraints.maxWidth > 700 ? 2 : 1);
                  
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 24,
                      mainAxisSpacing: 24,
                      mainAxisExtent: 280, // Increased height to prevent text overflow on mobile
                    ),
                    itemCount: _benefits.length,
                    itemBuilder: (context, index) {
                      final item = _benefits[index];
                      final data = item[langKey] as Map<String, dynamic>;
                      
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFC49A3C).withOpacity(0.2)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFC49A3C).withOpacity(0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            )
                          ],
                        ),
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [const Color(0xFF8B1D1D), const Color(0xFF2D1B18)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF8B1D1D).withOpacity(0.3),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    item['icon'] as IconData,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                Text(
                                  (index + 1).toString().padLeft(2, '0'),
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.grey.shade300,
                                  ),
                                )
                              ],
                            ),
                            const SizedBox(height: 24),
                            Text(
                              data['title'],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF2D1B18),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              data['desc'],
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                                height: 1.4,
                              ),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 48),


              const SizedBox(height: 48),
            ],
          ),
        ),
      ],
    );
  }
}

class _FlipCard extends StatefulWidget {
  final Map<String, dynamic>? userData;
  final int imageTimestamp;
  const _FlipCard({this.userData, this.imageTimestamp = 0});

  @override
  State<_FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<_FlipCard> {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 24,
      runSpacing: 24,
      alignment: WrapAlignment.center,
      children: [
        _buildCardSide('assets/images/id card front.jpeg', true),
        _buildCardSide('assets/images/id card back.jpeg', false),
      ],
    );
  }

  Widget _buildCardSide(String imagePath, bool isFront) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: AspectRatio(
        aspectRatio: 1581 / 995,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFC49A3C).withOpacity(0.5), width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2D1B18).withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
            image: DecorationImage(
              image: AssetImage(imagePath),
              fit: BoxFit.fill,
            ),
          ),
          child: (widget.userData != null && widget.userData!['is_disabled'] != true && widget.userData!['is_disabled'] != 1 && widget.userData!['is_disabled']?.toString().toLowerCase() != 'true')
              ? (isFront ? _buildFrontContent() : _buildBackContent()) 
              : null,
        ),
      ),
    );
  }

  Widget _buildBackContent() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        
        final String memberId = widget.userData?['Familymembershipid'] ?? widget.userData?['Id']?.toString() ?? '';
        String qrData = '${ApiConfig.webOrigin}/?memberId=$memberId';

        return Stack(
          children: [
            Positioned(
              top: h * 0.08,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: w * 0.28,
                  height: w * 0.28,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: QrImageView(
                      data: qrData,
                      version: QrVersions.auto,
                      errorCorrectionLevel: QrErrorCorrectLevel.H,
                      padding: EdgeInsets.zero,
                      foregroundColor: const Color(0xFFC49A3C), // Gold color
                      embeddedImage: const AssetImage('assets/images/poondurai kaadaikulam image.png'),
                      embeddedImageStyle: QrEmbeddedImageStyle(
                        size: Size(w * 0.07, w * 0.07),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String? _resolveProfileImageUrl() {
    final raw = (widget.userData?['Memberimage'] ?? widget.userData?['memberimage'] ?? '').toString().trim();
    if (raw.isEmpty) return null;
    final lower = raw.toLowerCase();
    if (lower == 'null' || lower == 'none' || lower == 'n/a' || lower == '-') {
      return null;
    }

    String resolved;
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      resolved = raw;
    } else {
      String cleanPath = raw.replaceAll('\\', '/').replaceFirst(RegExp(r'^/+'), '');
      if (cleanPath.startsWith('assets/uploads/')) {
        cleanPath = cleanPath.substring('assets/uploads/'.length);
      } else if (cleanPath.startsWith('uploads/')) {
        cleanPath = cleanPath.substring('uploads/'.length);
      }
      resolved = '${ApiConfig.baseUrl}/assets/uploads/$cleanPath';
    }

    final encoded = Uri.encodeFull(resolved);
    if (widget.imageTimestamp > 0 && !encoded.contains('?')) {
      return '$encoded?t=${widget.imageTimestamp}';
    }
    return encoded;
  }

  Widget _buildDefaultAvatar(double w) {
    return Container(
      color: const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      child: Icon(
        Icons.person,
        size: w * 0.11,
        color: const Color(0xFF94A3B8),
      ),
    );
  }

  Widget _buildFrontContent() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final photoUrl = _resolveProfileImageUrl();

        return Stack(
          children: [
            // Profile Photo Box
            Positioned(
              left: w * 0.1165,
              top: h * 0.3395,
              width: w * 0.1975,
              height: h * 0.3655,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(w * 0.018),
                child: SizedBox.expand(
                  child: photoUrl != null
                      ? Image.network(
                          photoUrl,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          errorBuilder: (context, error, stackTrace) => _buildDefaultAvatar(w),
                        )
                      : _buildDefaultAvatar(w),
                ),
              ),
            ),
            // Member ID Box (below photo)
            Positioned(
              left: w * 0.1175,
              top: h * 0.7400,
              width: w * 0.1950,
              height: h * 0.0880,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: w * 0.01),
                    child: Text(
                      widget.userData?['Familymembershipid']?.toString() ?? '',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: w * 0.035,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                        height: 1.0,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ),
            // Details: Name
            Positioned(
              left: w * 0.4744,
              top: h * 0.3698,
              width: w * 0.5,
              child: Text(
                widget.userData?['Name']?.toString() ?? '',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: w * 0.0442,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Details: Phone
            Positioned(
              left: w * 0.4744,
              top: h * 0.5075,
              width: w * 0.5,
              child: Text(
                widget.userData?['Phonenumber']?.toString() ?? '',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: w * 0.0442,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Details: Blood Group
            Positioned(
              left: w * 0.4744,
              top: h * 0.6532,
              width: w * 0.5,
              child: Text(
                widget.userData?['Bloodgroup']?.toString() ?? '',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: w * 0.0442,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      },
    );
  }
}
