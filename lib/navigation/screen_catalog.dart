import '../l10n/app_localizations.dart';

enum ScreenSection {
  firstRun,
  bloodRequest,
  donor,
  directoryCommunity,
  hospital,
  admin,
}

class ScreenCatalogEntry {
  const ScreenCatalogEntry({
    required this.number,
    required this.section,
    required this.english,
    required this.bengali,
  });

  final int number;
  final ScreenSection section;
  final String english;
  final String bengali;
}

const screenCatalog = [
  ScreenCatalogEntry(
    number: 1,
    section: ScreenSection.firstRun,
    english: 'Splash',
    bengali: 'স্প্ল্যাশ',
  ),
  ScreenCatalogEntry(
    number: 2,
    section: ScreenSection.firstRun,
    english: 'Language',
    bengali: 'ভাষা',
  ),
  ScreenCatalogEntry(
    number: 3,
    section: ScreenSection.firstRun,
    english: 'Onboarding',
    bengali: 'পরিচিতি',
  ),
  ScreenCatalogEntry(
    number: 4,
    section: ScreenSection.firstRun,
    english: 'Phone number',
    bengali: 'ফোন নম্বর',
  ),
  ScreenCatalogEntry(
    number: 5,
    section: ScreenSection.firstRun,
    english: 'OTP',
    bengali: 'ওটিপি',
  ),
  ScreenCatalogEntry(
    number: 6,
    section: ScreenSection.firstRun,
    english: 'Role choice',
    bengali: 'ভূমিকা নির্বাচন',
  ),
  ScreenCatalogEntry(
    number: 7,
    section: ScreenSection.firstRun,
    english: 'Permissions',
    bengali: 'অনুমতি',
  ),
  ScreenCatalogEntry(
    number: 8,
    section: ScreenSection.bloodRequest,
    english: 'Home',
    bengali: 'হোম',
  ),
  ScreenCatalogEntry(
    number: 9,
    section: ScreenSection.bloodRequest,
    english: 'SOS request form',
    bengali: 'জরুরি রক্তের অনুরোধ',
  ),
  ScreenCatalogEntry(
    number: 10,
    section: ScreenSection.bloodRequest,
    english: 'Review and post',
    bengali: 'যাচাই ও পোস্ট',
  ),
  ScreenCatalogEntry(
    number: 11,
    section: ScreenSection.bloodRequest,
    english: 'Live status',
    bengali: 'লাইভ অবস্থা',
  ),
  ScreenCatalogEntry(
    number: 12,
    section: ScreenSection.bloodRequest,
    english: 'Matched donors',
    bengali: 'মিলে যাওয়া দাতা',
  ),
  ScreenCatalogEntry(
    number: 13,
    section: ScreenSection.bloodRequest,
    english: 'Request fulfilled and rating',
    bengali: 'অনুরোধ পূরণ ও রেটিং',
  ),
  ScreenCatalogEntry(
    number: 14,
    section: ScreenSection.bloodRequest,
    english: 'Expired or no response',
    bengali: 'মেয়াদ শেষ বা উত্তর নেই',
  ),
  ScreenCatalogEntry(
    number: 15,
    section: ScreenSection.bloodRequest,
    english: 'SOS broadcast',
    bengali: 'জরুরি সম্প্রচার',
  ),
  ScreenCatalogEntry(
    number: 16,
    section: ScreenSection.bloodRequest,
    english: 'Feed',
    bengali: 'ফিড',
  ),
  ScreenCatalogEntry(
    number: 17,
    section: ScreenSection.bloodRequest,
    english: 'Search',
    bengali: 'খুঁজুন',
  ),
  ScreenCatalogEntry(
    number: 18,
    section: ScreenSection.donor,
    english: 'Donor profile setup',
    bengali: 'দাতা প্রোফাইল তৈরি',
  ),
  ScreenCatalogEntry(
    number: 19,
    section: ScreenSection.donor,
    english: 'Health questions',
    bengali: 'স্বাস্থ্যবিষয়ক প্রশ্ন',
  ),
  ScreenCatalogEntry(
    number: 20,
    section: ScreenSection.donor,
    english: 'Not eligible yet',
    bengali: 'এখনো যোগ্য নন',
  ),
  ScreenCatalogEntry(
    number: 21,
    section: ScreenSection.donor,
    english: 'Donor home',
    bengali: 'দাতার হোম',
  ),
  ScreenCatalogEntry(
    number: 22,
    section: ScreenSection.donor,
    english: 'Request details and respond',
    bengali: 'অনুরোধের বিবরণ ও সাড়া',
  ),
  ScreenCatalogEntry(
    number: 23,
    section: ScreenSection.donor,
    english: 'Accepted and check-in',
    bengali: 'গ্রহণ ও চেক-ইন',
  ),
  ScreenCatalogEntry(
    number: 24,
    section: ScreenSection.donor,
    english: 'Thank you and certificate',
    bengali: 'ধন্যবাদ ও সনদ',
  ),
  ScreenCatalogEntry(
    number: 25,
    section: ScreenSection.donor,
    english: 'History and profile',
    bengali: 'ইতিহাস ও প্রোফাইল',
  ),
  ScreenCatalogEntry(
    number: 26,
    section: ScreenSection.donor,
    english: 'Medical info checker',
    bengali: 'স্বাস্থ্যতথ্য যাচাই',
  ),
  ScreenCatalogEntry(
    number: 27,
    section: ScreenSection.directoryCommunity,
    english: 'Find donors',
    bengali: 'দাতা খুঁজুন',
  ),
  ScreenCatalogEntry(
    number: 28,
    section: ScreenSection.directoryCommunity,
    english: 'Hospitals and banks',
    bengali: 'হাসপাতাল ও ব্লাড ব্যাংক',
  ),
  ScreenCatalogEntry(
    number: 29,
    section: ScreenSection.directoryCommunity,
    english: 'Donation camps and events',
    bengali: 'রক্তদান ক্যাম্প ও অনুষ্ঠান',
  ),
  ScreenCatalogEntry(
    number: 30,
    section: ScreenSection.directoryCommunity,
    english: 'Notifications and alerts',
    bengali: 'বিজ্ঞপ্তি ও সতর্কতা',
  ),
  ScreenCatalogEntry(
    number: 31,
    section: ScreenSection.directoryCommunity,
    english: 'Chats',
    bengali: 'চ্যাট',
  ),
  ScreenCatalogEntry(
    number: 32,
    section: ScreenSection.directoryCommunity,
    english: 'Voice call',
    bengali: 'ভয়েস কল',
  ),
  ScreenCatalogEntry(
    number: 33,
    section: ScreenSection.directoryCommunity,
    english: 'Settings',
    bengali: 'সেটিংস',
  ),
  ScreenCatalogEntry(
    number: 34,
    section: ScreenSection.directoryCommunity,
    english: 'Privacy and consent',
    bengali: 'গোপনীয়তা ও সম্মতি',
  ),
  ScreenCatalogEntry(
    number: 35,
    section: ScreenSection.directoryCommunity,
    english: 'Learn',
    bengali: 'জানুন',
  ),
  ScreenCatalogEntry(
    number: 36,
    section: ScreenSection.directoryCommunity,
    english: 'Report a problem',
    bengali: 'সমস্যা জানান',
  ),
  ScreenCatalogEntry(
    number: 37,
    section: ScreenSection.hospital,
    english: 'Register your hospital',
    bengali: 'হাসপাতাল নিবন্ধন',
  ),
  ScreenCatalogEntry(
    number: 38,
    section: ScreenSection.hospital,
    english: 'Hospital dashboard',
    bengali: 'হাসপাতাল ড্যাশবোর্ড',
  ),
  ScreenCatalogEntry(
    number: 39,
    section: ScreenSection.hospital,
    english: 'Update stock',
    bengali: 'রক্তের মজুত হালনাগাদ',
  ),
  ScreenCatalogEntry(
    number: 40,
    section: ScreenSection.hospital,
    english: 'Donor check-in',
    bengali: 'দাতা চেক-ইন',
  ),
  ScreenCatalogEntry(
    number: 41,
    section: ScreenSection.hospital,
    english: 'Create a camp',
    bengali: 'ক্যাম্প তৈরি',
  ),
  ScreenCatalogEntry(
    number: 42,
    section: ScreenSection.admin,
    english: 'Admin dashboard',
    bengali: 'অ্যাডমিন ড্যাশবোর্ড',
  ),
];

String screenSectionTitle(ScreenSection section) => switch (section) {
      ScreenSection.firstRun => tr('First run', 'প্রথমবার ব্যবহার'),
      ScreenSection.bloodRequest => tr('Blood requests', 'রক্তের অনুরোধ'),
      ScreenSection.donor => tr('Donor side', 'দাতা বিভাগ'),
      ScreenSection.directoryCommunity =>
        tr('Directory and community', 'ডিরেক্টরি ও কমিউনিটি'),
      ScreenSection.hospital => tr('Hospital portal', 'হাসপাতাল পোর্টাল'),
      ScreenSection.admin => tr('Admin', 'অ্যাডমিন'),
    };
