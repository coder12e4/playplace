/// Driver-only translations. This is deliberately not registered on GetMaterialApp,
/// so Admin and Super Admin screens keep their existing language.
class DriverLocalization {
  DriverLocalization._();
  static const Map<String, Map<String, String>> _values = {
  "en": {
    "dashboard": "Driver dashboard",
    "manual": "Driver manual",
    "routes": "Bus routes",
    "performance": "Performance & calendar",
    "language": "Language",
    "signOut": "Sign out",
    "signOutTitle": "Sign out of PlayPlace?",
    "signOutBody": "Are you sure you want to sign out of your driver account? You will need your email and password to sign in again.",
    "cancel": "Cancel",
    "journey": "YOUR JOURNEY,",
    "slogan": "Drive smarter.\nArrive on time.",
    "live": "Live location",
    "routeSub": "View & run routes",
    "performanceSub": "Trips & calendar",
    "menu": "Open driver menu"
  },
  "ml": {
    "dashboard": "ഡ്രൈവർ ഡാഷ്ബോർഡ്",
    "manual": "ഡ്രൈവർ മാനുവൽ",
    "routes": "ബസ് റൂട്ടുകൾ",
    "performance": "പ്രകടനവും കലണ്ടറും",
    "language": "ഭാഷ",
    "signOut": "പുറത്തുകടക്കുക",
    "signOutTitle": "PlayPlace-ൽ നിന്ന് പുറത്തുകടക്കണോ?",
    "signOutBody": "ഡ്രൈവർ അക്കൗണ്ടിൽ നിന്ന് പുറത്തുകടക്കണമെന്ന് ഉറപ്പാണോ? വീണ്ടും പ്രവേശിക്കാൻ ഇമെയിലും പാസ്‌വേഡും ആവശ്യമാണ്.",
    "cancel": "റദ്ദാക്കുക",
    "journey": "നിങ്ങളുടെ യാത്ര,",
    "slogan": "സുരക്ഷിതമായി ഓടിക്കൂ.\nസമയത്ത് എത്തൂ.",
    "live": "തത്സമയ ലൊക്കേഷൻ",
    "routeSub": "റൂട്ടുകൾ കാണുക, യാത്ര ചെയ്യുക",
    "performanceSub": "യാത്രകളും കലണ്ടറും",
    "menu": "ഡ്രൈവർ മെനു തുറക്കുക"
  },
  "hi": {
    "dashboard": "ड्राइवर डैशबोर्ड",
    "manual": "ड्राइवर मैनुअल",
    "routes": "बस रूट",
    "performance": "प्रदर्शन और कैलेंडर",
    "language": "भाषा",
    "signOut": "साइन आउट",
    "signOutTitle": "PlayPlace से साइन आउट करें?",
    "signOutBody": "क्या आप अपने ड्राइवर खाते से साइन आउट करना चाहते हैं? दोबारा साइन इन करने के लिए ईमेल और पासवर्ड चाहिए।",
    "cancel": "रद्द करें",
    "journey": "आपकी यात्रा,",
    "slogan": "समझदारी से चलाएँ।\nसमय पर पहुँचें।",
    "live": "लाइव लोकेशन",
    "routeSub": "रूट देखें और चलाएँ",
    "performanceSub": "यात्राएँ और कैलेंडर",
    "menu": "ड्राइवर मेनू खोलें"
  },
  "ar": {
    "dashboard": "لوحة السائق",
    "manual": "دليل السائق",
    "routes": "مسارات الحافلات",
    "performance": "الأداء والتقويم",
    "language": "اللغة",
    "signOut": "تسجيل الخروج",
    "signOutTitle": "هل تريد تسجيل الخروج من PlayPlace؟",
    "signOutBody": "هل تريد تسجيل الخروج من حساب السائق؟ ستحتاج إلى بريدك الإلكتروني وكلمة المرور لتسجيل الدخول مرة أخرى.",
    "cancel": "إلغاء",
    "journey": "رحلتك،",
    "slogan": "قد بذكاء.\nصل في الوقت المحدد.",
    "live": "الموقع المباشر",
    "routeSub": "عرض المسارات وتشغيلها",
    "performanceSub": "الرحلات والتقويم",
    "menu": "فتح قائمة السائق"
  },
  "ta": {
    "dashboard": "ஓட்டுநர் முகப்பு",
    "manual": "ஓட்டுநர் கையேடு",
    "routes": "பேருந்து வழித்தடங்கள்",
    "performance": "செயல்திறன் மற்றும் நாட்காட்டி",
    "language": "மொழி",
    "signOut": "வெளியேறு",
    "signOutTitle": "PlayPlace-இலிருந்து வெளியேறவா?",
    "signOutBody": "உங்கள் ஓட்டுநர் கணக்கிலிருந்து வெளியேற விரும்புகிறீர்களா? மீண்டும் உள்நுழைய மின்னஞ்சலும் கடவுச்சொல்லும் தேவைப்படும்.",
    "cancel": "ரத்துசெய்",
    "journey": "உங்கள் பயணம்,",
    "slogan": "புத்திசாலித்தனமாக ஓட்டுங்கள்.\nசரியான நேரத்தில் சேருங்கள்.",
    "live": "நேரடி இருப்பிடம்",
    "routeSub": "வழித்தடங்களைப் பார்க்கவும் இயக்கவும்",
    "performanceSub": "பயணங்களும் நாட்காட்டியும்",
    "menu": "ஓட்டுநர் பட்டியலைத் திற"
  }
};
  static String text(String language, String key) =>
      _values[language]?[key] ?? _values['en']![key] ?? key;
  static const supportedLanguages = <String, String>{
    'ml': 'മലയാളം', 'en': 'English', 'ar': 'العربية', 'hi': 'हिन्दी', 'ta': 'தமிழ்',
  };
}
