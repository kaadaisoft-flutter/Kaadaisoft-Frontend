/// Country- and location-aware postal / PIN code validation shared across forms.
class PostalCodeValidator {
  static const Set<String> _dummyNumericCodes = {
    '1234',
    '4321',
    '12345',
    '54321',
    '123456',
    '654321',
    '012345',
    '543210',
    '234567',
    '765432',
  };

  static const Map<String, List<String>> _indianStatePrefixes = {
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

  static const Map<String, List<String>> _indianCityPrefixes = {
    'bengaluru': ['560'],
    'bangalore': ['560'],
    'chennai': ['600'],
    'mumbai': ['400'],
    'new delhi': ['110'],
    'delhi': ['110'],
    'hyderabad': ['500'],
    'kolkata': ['700'],
    'pune': ['411'],
    'ahmedabad': ['380'],
    'coimbatore': ['641'],
    'erode': ['638'],
    'salem': ['636'],
    'madurai': ['625'],
    'tiruchirappalli': ['620'],
    'trichy': ['620'],
  };

  /// Validates an Indian 6-digit PIN code against format, dummy patterns,
  /// optional [state] prefixes, and optional [city] prefixes.
  static String? validateIndianPin(String pin, {String? state, String? city}) {
    final p = pin.trim();
    if (p.isEmpty) return null;
    if (!RegExp(r'^\d+$').hasMatch(p)) return 'Only numbers allowed';
    if (p.length != 6) return 'Pin Code must be 6 digits';
    if (!RegExp(r'^[1-8]').hasMatch(p)) return 'Invalid Indian PIN code';
    if (RegExp(r'^(\d)\1{5}$').hasMatch(p) || _dummyNumericCodes.contains(p)) {
      return 'Invalid PIN code';
    }

    final s = (state ?? '').trim().toLowerCase();
    if (s.isNotEmpty) {
      List<String>? matchedPrefixes;
      for (final entry in _indianStatePrefixes.entries) {
        if (s.contains(entry.key)) {
          matchedPrefixes = entry.value;
          break;
        }
      }
      if (matchedPrefixes != null &&
          !matchedPrefixes.any((pre) => p.startsWith(pre))) {
        return 'Invalid PIN code for ${state!.trim()}';
      }
    }

    final c = (city ?? '').trim().toLowerCase();
    if (c.isNotEmpty) {
      final cityPrefixes = _indianCityPrefixes[c];
      if (cityPrefixes != null &&
          !cityPrefixes.any((pre) => p.startsWith(pre))) {
        return 'Invalid PIN code for ${city!.trim()}';
      }
    }
    return null;
  }

  /// Validates an NRI / international postal code against the selected
  /// [country], [state], and [city].
  static String? validateNriPostalCode(
    String zip, {
    String? country,
    String? state,
    String? city,
  }) {
    final z = zip.trim();
    if (z.isEmpty) return null;

    if (!RegExp(r'\d').hasMatch(z)) {
      return 'Postal / PIN code must contain numbers';
    }

    if (RegExp(r'^(\d)\1{3,}$').hasMatch(z) || _dummyNumericCodes.contains(z)) {
      return 'Invalid postal / PIN code';
    }

    final c = (country ?? '').trim().toLowerCase();
    if (c == 'india') {
      return validateIndianPin(z, state: state, city: city);
    }

    if (c == 'united states' || c == 'usa' || c == 'us') {
      if (!RegExp(r'^\d{5}(-\d{4})?$').hasMatch(z)) {
        return 'Enter a valid 5-digit US ZIP code';
      }
    } else if (c == 'singapore' ||
        c == 'china' ||
        c == 'russia' ||
        c == 'romania' ||
        c == 'colombia' ||
        c == 'belarus' ||
        c == 'kazakhstan') {
      if (!RegExp(r'^\d{6}$').hasMatch(z)) {
        return 'Enter a valid 6-digit postal code';
      }
    } else if (c == 'japan') {
      if (!RegExp(r'^\d{3}-?\d{4}$').hasMatch(z)) {
        return 'Enter a valid 7-digit Japanese postal code';
      }
    } else if (c == 'australia' ||
        c == 'new zealand' ||
        c == 'switzerland' ||
        c == 'austria' ||
        c == 'belgium' ||
        c == 'denmark' ||
        c == 'norway' ||
        c == 'south africa' ||
        c == 'philippines' ||
        c == 'hungary' ||
        c == 'bangladesh') {
      if (!RegExp(r'^\d{4}$').hasMatch(z)) {
        return 'Enter a valid 4-digit postal code';
      }
    } else if (c == 'canada') {
      if (!RegExp(r'^[A-Za-z]\d[A-Za-z][ -]?\d[A-Za-z]\d$').hasMatch(z)) {
        return 'Enter a valid Canadian postal code';
      }
    } else if (c == 'united kingdom' || c == 'uk' || c == 'great britain') {
      if (!RegExp(r'^[A-Za-z]{1,2}\d[A-Za-z\d]?\s?\d[A-Za-z]{2}$')
          .hasMatch(z)) {
        return 'Enter a valid UK postcode';
      }
    } else if (c == 'malaysia' ||
        c == 'germany' ||
        c == 'france' ||
        c == 'italy' ||
        c == 'spain' ||
        c == 'sri lanka' ||
        c == 'thailand' ||
        c == 'indonesia' ||
        c == 'south korea' ||
        c == 'saudi arabia' ||
        c == 'uae' ||
        c == 'united arab emirates' ||
        c == 'kuwait' ||
        c == 'pakistan' ||
        c == 'mexico' ||
        c == 'turkey' ||
        c == 'vietnam' ||
        c == 'finland' ||
        c == 'sweden' ||
        c == 'ukraine') {
      if (!RegExp(r'^\d{5}$').hasMatch(z)) {
        return 'Enter a valid 5-digit postal code';
      }
    } else if (c == 'netherlands') {
      if (!RegExp(r'^\d{4}\s?[A-Za-z]{2}$').hasMatch(z)) {
        return 'Enter a valid Dutch postal code';
      }
    } else if (c == 'brazil') {
      if (!RegExp(r'^\d{5}-?\d{3}$').hasMatch(z)) {
        return 'Enter a valid Brazilian postal code';
      }
    } else if (c == 'ireland') {
      if (!RegExp(r'^[A-Za-z]\d{2}\s?[A-Za-z0-9]{4}$').hasMatch(z)) {
        return 'Enter a valid Irish Eircode';
      }
    } else if (RegExp(r'^\d+$').hasMatch(z) && (z.length < 4 || z.length > 6)) {
      return 'Postal code must be 4 to 6 digits';
    } else if (!RegExp(r'^[A-Za-z0-9\s\-]{3,10}$').hasMatch(z)) {
      return 'Enter a valid postal code';
    }
    return null;
  }
}
