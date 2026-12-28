import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../theme/app_settings_provider.dart';

/// Lightweight UI string localization matching the FAMA website's
/// English ('en'), Luganda ('lg'), and Kiswahili ('sw') dictionaries.
class AppStrings {
  static String tr(BuildContext context, String key) {
    final code = context.watch<AppSettingsProvider>().languageCode;
    return of(code, key);
  }

  static String read(BuildContext context, String key) {
    final code = context.read<AppSettingsProvider>().languageCode;
    return of(code, key);
  }

  static String of(String code, String key) {
    final table = _translations[code];
    if (table != null && table.containsKey(key)) {
      return table[key]!;
    }
    return key;
  }

  static const Map<String, Map<String, String>> _translations = {
    'lg': {
      'Home': 'Awaka',
      'Dashboard': 'Awaka',
      'Market': 'Akatale',
      'Marketplace': 'Akatale',
      'Nearby': 'Abakuli Okumpi',
      'Requests': 'Ebyensaba',
      'My Requests': 'Ebyensaba',
      'Profile': 'Ennimiro Yange',
      'My Farm Profile': 'Ebikwata ku Nnimiro',
      'Ask FAMA AI': 'Buuza FAMA AI',
      'Ask FAMA': 'Buuza FAMA',
      'Services': 'Emirimu',
      'Specialists': 'Abamanyi',
      'Outlets': 'Effirika',
      'Stock': 'Ebintu',
      'Ads': 'Matangazo',
      'Farm': 'Nnimiro',
      'Upgrades': 'Okukula',
      'Get Started Free': 'Tandika ku Bwereere',
      'Log In': 'Yingira',
      'Sign Out': 'Vaamu',
      "Uganda's #1 Digital Agri-Marketplace":
          "Akatale k'Obulimi aka Digital Akasooka mu Uganda",
      'Farming Made Smarter & Simpler':
          'Obulimi Obwangu era Obujjuvu bw’Amagezi',
      'Connect with verified extension workers, licensed agro-dealers, and quality farm inputs':
          "Yunga n'abamanyi b'obulimi abakakasibwa, abatunda ebikozesebwa abakakasibwa, n'ebikozesebwa eby'omutindo",
      'Register as a Farmer': 'Wewandiise nga Omulimi',
      'Already a Member? Log In': 'Oli Mumemba? Yingira',
      'Farmers': 'Abalimi',
      'Extension Workers': "Abamanyi b'Obulimi",
      'Agro-Dealers': 'Abatunda Ebikozesebwa',
      'Start AI Consultation': 'Tandika okubuuza AI',
      'Describe a crop disease, yellowing leaves, or sick livestock for instant agricultural diagnostic advice.':
          "Nnyonnyola obulwadde bw'ebirime, amakoola agamyufu, oba ebisolo ebirwadde ofune amagezi mangu.",
      'Find Specialists': 'Noonya Abamanyi',
      'Book a verified agronomist or veterinary specialist near your district.':
          "Funa omumanyi w'obulimi oba omusawo w'ebisolo akakasibwa okumpi naawe.",
      'Browse Marketplace': 'Laba Akatale',
      'Buy certified seeds, fertilizers, and farm inputs or explore services.':
          "Gula embuto ezikakasiddwa, eddagala, n'ebikozesebwa eby'ennimiro.",
      'Recent Requests': 'Ebyensaba Ebyakaweerezebwa',
      'View All': 'Laba Byonna',
      'No active requests yet': 'Tewali byensaba kati',
      'Dispatched': 'Kiweerezeddwa',
      'Waiting': 'Kilindirira',
      'Assigned': 'Kuweereddwa',
      'Done': 'Kiwedde',
      'Past chats': 'Emboozi Ezaayita',
      'New Chat': 'Emboozi Empya',
      'Describe the problem...': 'Nnyonnyola obuzibu...',
      'Submit Service Request': "Weereza Okusaba kw'Omukugu",
      'View My Requests': 'Laba Ebyensaba',
      'Request sent to FAMA Admin!':
          'Okusaba kwo kuweerezeddwa eri Abakulira FAMA!',
      'Auto-dispatched to': 'Kiweerezeddwa mu bwangu eri',
      'My Outlets': 'Effirika Zange',
      'My Outlets & Products': "Effirika Zange n'Ebintu",
      'Inventory & Stock': "Ebintu n'Omugigi",
      'Ad Management': 'Okukola ku Matangazo',
      'My Services': 'Emirimu Gyange',
      'Incoming Requests': 'Ebyensaba Ebijja',
      'Assigned Requests': 'Ebyensaba Ebikuwereddwa',
      'Subscription Plans': 'Enteekateeka z’Okusasula',
      'Language': 'Olulimi',
      'Profile Completeness': "Obujjuvu bw'Ebikwata ku Nnimiro",
      'Quick Actions': 'Emirimu gy’Amangu',
      'More': 'Okwongerako',
      'Admin Dashboard': "Awaka y'Abakulira",
      'Plans': 'Enteekateeka',
      'Service Requests': 'Ebyensaba',
      'Upgrade Requests': "Ebyensaba by'Okukula",
      'Market Listings': 'Ebyatangazibwa mu Katale',
      'Product Requests': "Ebyensaba by'Ebintu",
      'Ad Requests': "Ebyensaba by'Matangazo",
      'Service Listings': 'Emirimu Egyatangazibwa',
      'Tags': 'Ebikwakku',
      'Extension Services': "Emirimu gy'Obulimi",
      'Audit Logs': "Ekitabo ky'Ebikolwa",
      'Admin tools are managed on the FAMA website':
          'Ebikozesebwa by’Abakulira bifugibwa ku webusayiti ya FAMA',
      'Admin work is handled on the desktop website. Use the links below to open the admin dashboard.':
          'Emirimu y’Abakulira ekolebwa ku webusayiti ya desktop. Kozesa emikisa ego wansi okuggulawo awaka y’abakulira.',
      'View all admin links': 'Laba emikisa gyonna gy’Abakulira',
    },
    'sw': {
      'Home': 'Nyumbani',
      'Dashboard': 'Dashibodi',
      'Market': 'Soko',
      'Marketplace': 'Soko',
      'Nearby': 'Karibu Nawe',
      'Requests': 'Maombi',
      'My Requests': 'Maombi Yangu',
      'Profile': 'Shamba Langu',
      'My Farm Profile': 'Wasifu wa Shamba Langu',
      'Ask FAMA AI': 'Uliza FAMA AI',
      'Ask FAMA': 'Uliza FAMA',
      'Services': 'Huduma',
      'Specialists': 'Wataalamu',
      'Outlets': 'Maduka',
      'Stock': 'Bidhaa',
      'Ads': 'Matangazo',
      'Farm': 'Shamba',
      'Upgrades': 'Uboreshaji',
      'Get Started Free': 'Anza Bure',
      'Log In': 'Ingia',
      'Sign Out': 'Ondoka',
      "Uganda's #1 Digital Agri-Marketplace":
          'Soko Kuu la Kilimo la Kidijitali nchini Uganda',
      'Farming Made Smarter & Simpler': 'Kilimo cha Kisasa na Rahisi Zaidi',
      'Connect with verified extension workers, licensed agro-dealers, and quality farm inputs':
          'Ungana na maafisa ugani waliothibitishwa, wauzaji wa pembejeo walioidhinishwa, na pembejeo bora',
      'Register as a Farmer': 'Jisajili kama Mkulima',
      'Already a Member? Log In': 'Tayari ni Mwanachama? Ingia',
      'Farmers': 'Wakulima',
      'Extension Workers': 'Maafisa Ugani',
      'Agro-Dealers': 'Wauzaji Pembejeo',
      'Start AI Consultation': 'Anza Ushauri wa AI',
      'Describe a crop disease, yellowing leaves, or sick livestock for instant agricultural diagnostic advice.':
          'Eleza ugonjwa wa mazao, majani yanayogeuka njano, au mifugo wagonjwa kwa ushauri wa papo hapo.',
      'Find Specialists': 'Tafuta Wataalamu',
      'Book a verified agronomist or veterinary specialist near your district.':
          'Pata mtaalamu wa kilimo au daktari wa mifugo karibu na wilaya yako.',
      'Browse Marketplace': 'Vinjari Soko',
      'Buy certified seeds, fertilizers, and farm inputs or explore services.':
          'Nunua mbegu bora, mbolea, na pembejeo za kilimo au huduma.',
      'Recent Requests': 'Maombi ya Hivi Karibuni',
      'View All': 'Tazama Yote',
      'No active requests yet': 'Hakuna maombi bado',
      'Dispatched': 'Imepangiwa',
      'Waiting': 'Inasubiri',
      'Assigned': 'Imekabidhiwa',
      'Done': 'Imekamilika',
      'Past chats': 'Mazungumzo Yaliyopita',
      'New Chat': 'Mazungumzo Mapya',
      'Describe the problem...': 'Eleza tatizo...',
      'Submit Service Request': 'Tuma Ombi la Huduma',
      'View My Requests': 'Angalia Maombi Yangu',
      'Request sent to FAMA Admin!': 'Ombi limetumwa kwa Msimamizi wa FAMA!',
      'Auto-dispatched to': 'Imetumwa kiotomatiki kwa',
      'My Outlets': 'Maduka Yangu',
      'My Outlets & Products': 'Maduka na Bidhaa Zangu',
      'Inventory & Stock': 'Hesabu ya Bidhaa',
      'Ad Management': 'Usimamizi wa Matangazo',
      'My Services': 'Huduma Zangu',
      'Incoming Requests': 'Maombi Yanayoingia',
      'Assigned Requests': 'Maombi Yaliyokabidhiwa',
      'Subscription Plans': 'Mipango ya Usajili',
      'Language': 'Lugha',
      'Profile Completeness': 'Ukamilifu wa Wasifu',
      'Quick Actions': 'Vitendo vya Haraka',
      'More': 'Zaidi',
      'Admin Dashboard': 'Dashibodi ya Msimamizi',
      'Plans': 'Mipango',
      'Service Requests': 'Maombi ya Huduma',
      'Upgrade Requests': 'Maombi ya Kuboresha',
      'Market Listings': 'Orodha ya Soko',
      'Product Requests': 'Maombi ya Bidhaa',
      'Ad Requests': 'Maombi ya Matangazo',
      'Service Listings': 'Orodha ya Huduma',
      'Tags': 'Lebo',
      'Extension Services': 'Huduma za Ugani',
      'Audit Logs': 'Kumbukumbu za Ukaguzi',
      'Admin tools are managed on the FAMA website':
          'Zana za msimamizi zinasimamiwa kwenye tovuti ya FAMA',
      'Admin work is handled on the desktop website. Use the links below to open the admin dashboard.':
          'Kazi za msimamizi hufanywa kwenye tovuti ya kompyuta. Tumia viungo hapa chini kufungua dashibodi ya msimamizi.',
      'View all admin links': 'Tazama viungo vyote vya msimamizi',
    },
  };
}
