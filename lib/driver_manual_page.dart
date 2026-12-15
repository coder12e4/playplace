import 'package:flutter/material.dart';

/// Driver help content is intentionally independent of the app's global locale.
class DriverManualPage extends StatefulWidget {
  const DriverManualPage({super.key});

  @override
  State<DriverManualPage> createState() => _DriverManualPageState();
}

class _DriverManualPageState extends State<DriverManualPage> {
  String _language = 'en';

  static const Map<String, Map<String, String>> _content = {
    'en': {
      'title': 'Driver manual',
      'intro': 'Quick help for setting up routes and using PlayPlace on a trip.',
      'routes': '1. Routes and stops',
      'routesBody': 'Open Bus routes. Create a route, set its start and destination, then tap the map to add stops in travel order. Save the route before starting. Review stop names and coordinates carefully.',
      'audio': '2. Voice announcements',
      'audioBody': 'Record an approaching message and an arrived message for each stop. Set the repeat count as needed. If a recording is unavailable, PlayPlace can use the configured text-to-speech message when supported by the device.',
      'trip': '3. Starting and running a trip',
      'tripBody': 'Open a saved route and tap Start / Resume GPS. Keep location enabled and grant the requested location permission. The trip screen shows the next stop, distance, GPS accuracy and trip performance. Pause when needed and use End route when the trip is finished.',
      'offline': '4. Offline use and syncing',
      'offlineBody': 'GPS distance checks and audio files stored on this phone do not need mobile data. Cloud route sharing, account checks and uploading trip events require connectivity. If a change is not confirmed as saved to the cloud, reconnect and refresh before relying on it on another device. Keep the app installed and do not clear its storage; local recordings are stored on this phone.',
      'gps': '5. GPS and notifications',
      'gpsBody': 'Enable the phone location setting and allow PlayPlace location access. Android may ask for notification permission so the tracking notification can be shown. A foreground tracking notification indicates that location tracking is active. GPS accuracy can be reduced indoors, between tall buildings or in bad weather.',
      'trouble': '6. Troubleshooting',
      'troubleBody': 'If GPS does not start: turn on Location, check app permissions, move to an open area and retry. If announcements do not play: check media volume, Bluetooth speaker connection, recording file and text-to-speech language support. If cloud data is missing: restore internet access and refresh. Do not force-stop the app during a trip.',
      'limits': 'Important',
      'limitsBody': 'Background tracking depends on Android permissions, battery settings and device manufacturer restrictions. Swiping the app away is not the same as force-stop, but no app can guarantee tracking after force-stop, a device shutdown, revoked permissions or an operating-system restriction. Always follow road-safety rules and never operate the phone while driving.',
    },
    'ml': {
      'title': 'ഡ്രൈവർ മാനുവൽ',
      'intro': 'റൂട്ട് തയ്യാറാക്കാനും യാത്രയ്ക്കിടെ PlayPlace ഉപയോഗിക്കാനും വേണ്ട സഹായം.',
      'routes': '1. റൂട്ടുകളും സ്റ്റോപ്പുകളും',
      'routesBody': 'Bus routes തുറക്കുക. റൂട്ട് സൃഷ്ടിച്ച് ആരംഭസ്ഥലവും ലക്ഷ്യസ്ഥാനവും തിരഞ്ഞെടുക്കുക. മാപ്പിൽ യാത്രാക്രമത്തിൽ ടാപ്പ് ചെയ്ത് സ്റ്റോപ്പുകൾ ചേർക്കുക. യാത്ര തുടങ്ങുന്നതിന് മുമ്പ് റൂട്ട് സേവ് ചെയ്യുകയും പേരും ലൊക്കേഷനും പരിശോധിക്കുകയും ചെയ്യുക.',
      'audio': '2. ശബ്ദ അറിയിപ്പുകൾ',
      'audioBody': 'ഓരോ സ്റ്റോപ്പിനും സമീപിക്കുന്നതിനും എത്തിച്ചേരുന്നതിനും പ്രത്യേകം ശബ്ദം റെക്കോർഡ് ചെയ്യാം. ആവർത്തന എണ്ണം ക്രമീകരിക്കുക. റെക്കോർഡിംഗ് ലഭ്യമല്ലെങ്കിൽ ഉപകരണത്തിൽ പിന്തുണയുള്ള ടെക്സ്റ്റ്-ടു-സ്പീച്ച് ഉപയോഗിക്കാം.',
      'trip': '3. യാത്ര ആരംഭിക്കൽ',
      'tripBody': 'സേവ് ചെയ്ത റൂട്ട് തുറന്ന് Start / Resume GPS അമർത്തുക. ഫോണിലെ ലൊക്കേഷൻ ഓൺ ചെയ്ത് ആവശ്യമായ അനുമതികൾ നൽകുക. അടുത്ത സ്റ്റോപ്പ്, ദൂരം, GPS കൃത്യത, യാത്രാ പ്രകടനം എന്നിവ സ്ക്രീനിൽ കാണാം. ആവശ്യമെങ്കിൽ Pause ഉപയോഗിക്കുക; യാത്ര കഴിഞ്ഞാൽ End route അമർത്തുക.',
      'offline': '4. ഇന്റർനെറ്റ് ഇല്ലാത്തപ്പോൾ',
      'offlineBody': 'ഫോണിൽ സൂക്ഷിച്ച GPS പോയിന്റുകളും ഓഡിയോ ഫയലുകളും ഉപയോഗിച്ച് ദൂരം പരിശോധിക്കാനും അറിയിപ്പുകൾ നൽകാനും മൊബൈൽ ഡാറ്റ ആവശ്യമില്ല. ക്ലൗഡ് റൂട്ട് പങ്കിടൽ, അക്കൗണ്ട് പരിശോധന, യാത്രാ വിവരങ്ങൾ അപ്‌ലോഡ് ചെയ്യൽ എന്നിവയ്ക്ക് ഇന്റർനെറ്റ് വേണം. ക്ലൗഡിൽ സേവ് ആയെന്ന് ഉറപ്പില്ലെങ്കിൽ നെറ്റ്‌വർക്ക് ലഭിച്ച ശേഷം റിഫ്രഷ് ചെയ്ത് പരിശോധിക്കുക. ആപ്പ് ഡാറ്റ ക്ലിയർ ചെയ്യരുത്.',
      'gps': '5. GPS, അറിയിപ്പുകൾ',
      'gpsBody': 'ഫോണിലെ Location ഓൺ ചെയ്ത് PlayPlace-ന് ലൊക്കേഷൻ അനുമതി നൽകുക. ട്രാക്കിംഗ് അറിയിപ്പ് കാണിക്കാൻ Android notification അനുമതിയും ആവശ്യമായേക്കാം. വീടിനുള്ളിലും ഉയർന്ന കെട്ടിടങ്ങൾക്കിടയിലും GPS കൃത്യത കുറയാം.',
      'trouble': '6. പ്രശ്നപരിഹാരം',
      'troubleBody': 'GPS പ്രവർത്തിക്കുന്നില്ലെങ്കിൽ Location ഓൺ ചെയ്യുക, അനുമതികൾ പരിശോധിക്കുക, തുറന്ന സ്ഥലത്ത് വീണ്ടും ശ്രമിക്കുക. ശബ്ദം കേൾക്കുന്നില്ലെങ്കിൽ മീഡിയ വോള്യം, Bluetooth സ്പീക്കർ, റെക്കോർഡിംഗ്, TTS ഭാഷ എന്നിവ പരിശോധിക്കുക. ക്ലൗഡ് ഡാറ്റ കാണുന്നില്ലെങ്കിൽ ഇന്റർനെറ്റ് ലഭിച്ച ശേഷം റിഫ്രഷ് ചെയ്യുക. യാത്രയ്ക്കിടെ Force stop ചെയ്യരുത്.',
      'limits': 'പ്രധാന അറിയിപ്പ്',
      'limitsBody': 'പശ്ചാത്തല ട്രാക്കിംഗ് Android അനുമതികൾ, ബാറ്ററി ക്രമീകരണങ്ങൾ, ഫോൺ നിർമ്മാതാവിന്റെ നിയന്ത്രണങ്ങൾ എന്നിവയെ ആശ്രയിക്കുന്നു. ആപ്പ് സ്വൈപ്പ് ചെയ്ത് അടയ്ക്കുന്നതും Force stop ചെയ്യുന്നതും വ്യത്യസ്തമാണ്. Force stop, ഫോൺ ഓഫ് ചെയ്യൽ, അനുമതി പിൻവലിക്കൽ എന്നിവയ്ക്കുശേഷം ട്രാക്കിംഗ് ഉറപ്പാക്കാനാവില്ല. ഡ്രൈവിങ്ങിനിടെ ഫോൺ കൈകാര്യം ചെയ്യരുത്.',
    },
    'hi': {
      'title': 'ड्राइवर मैनुअल',
      'intro': 'रूट बनाने और यात्रा के दौरान PlayPlace इस्तेमाल करने के लिए सहायता।',
      'routes': '1. रूट और स्टॉप',
      'routesBody': 'Bus routes खोलें। नया रूट बनाएं, शुरुआती स्थान और गंतव्य चुनें। मानचित्र पर यात्रा के क्रम में टैप करके स्टॉप जोड़ें। यात्रा शुरू करने से पहले रूट सेव करें और नाम व स्थान जांचें।',
      'audio': '2. आवाज़ की घोषणाएँ',
      'audioBody': 'हर स्टॉप के लिए पहुँचने से पहले और पहुँचने पर अलग-अलग संदेश रिकॉर्ड करें। दोहराने की संख्या सेट करें। रिकॉर्डिंग उपलब्ध न होने पर, डिवाइस समर्थन करे तो टेक्स्ट-टू-स्पीच संदेश इस्तेमाल हो सकता है।',
      'trip': '3. यात्रा शुरू करना',
      'tripBody': 'सेव किया हुआ रूट खोलें और Start / Resume GPS दबाएँ। फोन का Location चालू रखें और मांगी गई अनुमति दें। स्क्रीन पर अगला स्टॉप, दूरी, GPS सटीकता और यात्रा प्रदर्शन दिखेगा। जरूरत पड़ने पर Pause करें और यात्रा पूरी होने पर End route दबाएँ।',
      'offline': '4. ऑफलाइन उपयोग और सिंक',
      'offlineBody': 'फोन में सेव GPS स्थानों और ऑडियो फाइलों से दूरी जांचने और घोषणाएँ चलाने के लिए मोबाइल डेटा जरूरी नहीं है। क्लाउड रूट साझा करने, खाते की जांच और यात्रा डेटा अपलोड करने के लिए इंटरनेट चाहिए। क्लाउड में सेव होने की पुष्टि न हो तो इंटरनेट लौटने पर Refresh करें। ऐप का डेटा साफ न करें।',
      'gps': '5. GPS और सूचनाएँ',
      'gpsBody': 'फोन का Location चालू करें और PlayPlace को स्थान की अनुमति दें। ट्रैकिंग सूचना दिखाने के लिए Android notification अनुमति भी मांग सकता है। इमारतों के अंदर या ऊँची इमारतों के बीच GPS कमजोर हो सकता है।',
      'trouble': '6. समस्या समाधान',
      'troubleBody': 'GPS शुरू न हो तो Location और ऐप अनुमतियाँ जांचें, खुली जगह पर जाकर फिर कोशिश करें। आवाज़ न आए तो मीडिया वॉल्यूम, Bluetooth स्पीकर, रिकॉर्डिंग और TTS भाषा जांचें। क्लाउड डेटा न दिखे तो इंटरनेट चालू करके Refresh करें। यात्रा के दौरान Force stop न करें।',
      'limits': 'महत्वपूर्ण',
      'limitsBody': 'बैकग्राउंड ट्रैकिंग Android अनुमतियों, बैटरी सेटिंग और फोन निर्माता की पाबंदियों पर निर्भर करती है। ऐप को हाल की स्क्रीन से हटाना और Force stop करना अलग बातें हैं। Force stop, फोन बंद होने या अनुमति हटने के बाद ट्रैकिंग की गारंटी नहीं है। गाड़ी चलाते समय फोन न चलाएँ।',
    },
    'ar': {
      'title': 'دليل السائق',
      'intro': 'إرشادات سريعة لإعداد المسارات واستخدام PlayPlace أثناء الرحلة.',
      'routes': '١. المسارات والمحطات',
      'routesBody': 'افتح Bus routes. أنشئ مساراً وحدد نقطة البداية والوجهة، ثم اضغط على الخريطة لإضافة المحطات حسب ترتيب الرحلة. احفظ المسار قبل البدء وتحقق من أسماء المحطات ومواقعها.',
      'audio': '٢. الإعلانات الصوتية',
      'audioBody': 'سجّل رسالة للاقتراب ورسالة أخرى عند الوصول لكل محطة. اضبط عدد مرات التكرار. إذا لم يتوفر التسجيل، يمكن استخدام تحويل النص إلى كلام عندما يدعمه الجهاز.',
      'trip': '٣. بدء الرحلة',
      'tripBody': 'افتح مساراً محفوظاً واضغط Start / Resume GPS. فعّل خدمة الموقع وامنح الأذونات المطلوبة. تعرض الشاشة المحطة التالية والمسافة ودقة GPS وأداء الرحلة. استخدم Pause عند الحاجة واضغط End route عند الانتهاء.',
      'offline': '٤. العمل دون إنترنت والمزامنة',
      'offlineBody': 'لا تحتاج فحوصات المسافة عبر GPS والتسجيلات المحفوظة على الهاتف إلى بيانات الهاتف. تتطلب مشاركة المسارات السحابية والتحقق من الحساب ورفع أحداث الرحلة اتصالاً بالإنترنت. إذا لم تتأكد من حفظ التغيير في السحابة، اتصل بالإنترنت ثم حدّث القائمة. لا تمسح بيانات التطبيق.',
      'gps': '٥. GPS والإشعارات',
      'gpsBody': 'فعّل الموقع في الهاتف واسمح لـ PlayPlace بالوصول إليه. قد يطلب Android إذن الإشعارات لعرض إشعار التتبع. قد تضعف دقة GPS داخل المباني أو بين الأبراج العالية.',
      'trouble': '٦. حل المشكلات',
      'troubleBody': 'إذا لم يبدأ GPS، فعّل الموقع وتحقق من الأذونات وانتقل إلى مكان مفتوح ثم أعد المحاولة. إذا لم يعمل الصوت، تحقق من مستوى الصوت ومكبر Bluetooth والتسجيل ودعم لغة تحويل النص إلى كلام. إذا غابت بيانات السحابة، أعد الاتصال بالإنترنت وحدّث الصفحة. لا تستخدم Force stop أثناء الرحلة.',
      'limits': 'مهم',
      'limitsBody': 'يعتمد التتبع في الخلفية على أذونات Android وإعدادات البطارية وقيود الشركة المصنعة. إبعاد التطبيق من شاشة التطبيقات الأخيرة يختلف عن Force stop. لا يمكن ضمان التتبع بعد Force stop أو إيقاف الهاتف أو إلغاء الأذونات. التزم بقواعد السلامة ولا تستخدم الهاتف أثناء القيادة.',
    },
  };

  @override
  Widget build(BuildContext context) {
    final data = _content[_language]!;
    final rtl = _language == 'ar';
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(title: Text(data['title']!)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(data['intro']!, style: Theme.of(context).textTheme.bodyLarge),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'ml', label: Text('മലയാളം')),
                ButtonSegment(value: 'en', label: Text('English')),
                ButtonSegment(value: 'ar', label: Text('العربية')),
                ButtonSegment(value: 'hi', label: Text('हिन्दी')),
              ],
              selected: {_language},
              onSelectionChanged: (value) => setState(() => _language = value.first),
              showSelectedIcon: false,
            ),
            const SizedBox(height: 16),
            for (final key in ['routes', 'audio', 'trip', 'offline', 'gps', 'trouble', 'limits'])
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data[key]!, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(data['${key}Body']!, style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
