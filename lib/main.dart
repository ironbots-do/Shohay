// Shohay: Frontend-only demo with sample data and in-memory posts.
// No backend, database, API or AI code.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';
import 'navigation/screen_catalog.dart';
import 'theme/app_theme.dart';
import 'widgets/shared_widgets.dart';

part 'profile.dart';

const groups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

// Conservative rule: same ABO group; Rh-negative may give to Rh-positive.
// The hospital must always confirm by cross-match.
bool canDonate(String donor, String patient) {
  String abo(String g) => g.substring(0, g.length - 1);
  return abo(donor) == abo(patient) &&
      (donor.endsWith('-') || patient.endsWith('+'));
}

bool _isValidBangladeshPhone(String value) {
  final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
  return (digits.length == 11 && digits.startsWith('01')) ||
      (digits.length == 13 && digits.startsWith('8801'));
}

class Donor {
  const Donor(this.name, this.group, this.km, {this.available = true});
  final String name;
  final String group;
  final double km;
  final bool available;
}

const donors = [
  Donor('Donor A', 'B+', 2.1),
  Donor('Donor B', 'O+', 3.4),
  Donor('Donor C', 'A+', 4.0, available: false),
  Donor('Donor B', 'B-', 5.2),
  Donor('Donor E', 'O-', 6.0),
  Donor('Donor F', 'AB+', 6.8, available: false),
  Donor('Donor G', 'A-', 7.5),
  Donor('Donor H', 'AB-', 8.1),
];

enum DonorAvailability { available, busy, unavailable }

class DonorProfile {
  const DonorProfile({
    required this.name,
    required this.age,
    required this.weightKg,
    required this.gender,
    required this.bloodGroup,
    required this.area,
    required this.lastDonationAt,
    required this.healthAnswers,
    this.division = '',
    this.district = '',
    this.road = '',
    this.photo,
    this.availability = DonorAvailability.available,
  });

  final String name;
  final int age;
  final double weightKg;
  final String gender;
  final String bloodGroup;
  final String area;
  final DateTime? lastDonationAt;
  final String division, district, road;
  final int? photo;
  final List<bool> healthAnswers;
  final DonorAvailability availability;

  factory DonorProfile.sample(String name) => DonorProfile(
        name: name.trim().isEmpty || name == 'Donor'
            ? 'Rahim Uddin'
            : name.trim(),
        age: 24,
        weightKg: 68,
        gender: 'Man',
        bloodGroup: 'B+',
        area: 'Dhanmondi',
        division: 'Dhaka',
        district: 'Dhaka',
        road: 'House 12, Road 5',
        lastDonationAt: null,
        healthAnswers: List<bool>.filled(5, false),
      );

  DonorProfile copyWith({
    String? name,
    int? age,
    double? weightKg,
    String? gender,
    String? bloodGroup,
    String? area,
    String? division,
    String? district,
    String? road,
    int? photo,
    bool replacePhoto = false,
    List<bool>? healthAnswers,
    DonorAvailability? availability,
    DateTime? lastDonationAt,
    bool replaceLastDonationAt = false,
  }) =>
      DonorProfile(
        name: name ?? this.name,
        age: age ?? this.age,
        weightKg: weightKg ?? this.weightKg,
        gender: gender ?? this.gender,
        bloodGroup: bloodGroup ?? this.bloodGroup,
        area: area ?? this.area,
        division: division ?? this.division,
        district: district ?? this.district,
        road: road ?? this.road,
        photo: replacePhoto ? photo : this.photo,
        lastDonationAt:
            replaceLastDonationAt ? lastDonationAt : this.lastDonationAt,
        healthAnswers: healthAnswers ?? this.healthAnswers,
        availability: availability ?? this.availability,
      );
}

class DonorDonation {
  const DonorDonation({
    required this.id,
    required this.hospital,
    required this.group,
    required this.donatedAt,
    this.isSample = false,
  });

  final String id;
  final String hospital;
  final String group;
  final DateTime donatedAt;
  final bool isSample;
}

class DemoReport {
  const DemoReport({
    required this.reportedUser,
    required this.reason,
    required this.details,
    required this.createdAt,
  });

  final String reportedUser;
  final String reason;
  final String details;
  final DateTime createdAt;
}

class DemoHospitalProfile {
  const DemoHospitalProfile({
    required this.name,
    required this.licenseId,
    required this.contactName,
    required this.phone,
    required this.area,
    this.demoApproved = false,
  });

  final String name;
  final String licenseId;
  final String contactName;
  final String phone;
  final String area;
  final bool demoApproved;

  DemoHospitalProfile copyWith({bool? demoApproved}) => DemoHospitalProfile(
        name: name,
        licenseId: licenseId,
        contactName: contactName,
        phone: phone,
        area: area,
        demoApproved: demoApproved ?? this.demoApproved,
      );
}

class DemoHospitalCheckIn {
  const DemoHospitalCheckIn({
    required this.donorName,
    required this.bloodGroup,
    required this.checkedInAt,
  });

  final String donorName;
  final String bloodGroup;
  final DateTime checkedInAt;
}

class DemoHospitalCamp {
  const DemoHospitalCamp({
    required this.id,
    required this.title,
    required this.area,
    required this.date,
    required this.time,
  });

  final String id;
  final String title;
  final String area;
  final String date;
  final String time;
}

final ValueNotifier<DonorProfile?> donorProfile = ValueNotifier(null);
String? _profileSessionName;

void _startProfileSession(String name) {
  if (donorProfile.value == null || _profileSessionName != name) {
    donorProfile.value = DonorProfile.sample(name);
    _profileSessionName = name;
  }
}

final ValueNotifier<BloodRequestPost?> activeDonorRequest = ValueNotifier(null);
final ValueNotifier<bool> largeTextMode = ValueNotifier(false);
final ValueNotifier<bool> sampleAlertsEnabled = ValueNotifier(true);
final ValueNotifier<bool> adminWideDemo = ValueNotifier(false);
final ValueNotifier<Set<String>> blockedDemoUsers =
    ValueNotifier({'Donor C', 'Donor F'});
int _alertRadiusKm = 5;
int _dailyAlertLimit = 3;
final ValueNotifier<List<DemoReport>> demoReports = ValueNotifier([]);
final ValueNotifier<DemoHospitalProfile?> hospitalDemoProfile =
    ValueNotifier(null);
const _initialHospitalStock = {
  'A+': 3,
  'A-': 1,
  'B+': 4,
  'B-': 1,
  'AB+': 1,
  'AB-': 0,
  'O+': 2,
  'O-': 1,
};
final hospitalDemoStock =
    ValueNotifier<Map<String, int>>({..._initialHospitalStock});
final ValueNotifier<List<DemoHospitalCheckIn>> hospitalDemoCheckIns =
    ValueNotifier<List<DemoHospitalCheckIn>>([]);
final ValueNotifier<List<DemoHospitalCamp>> hospitalDemoCamps =
    ValueNotifier<List<DemoHospitalCamp>>([]);
final ValueNotifier<List<DonorDonation>> donorDonationHistory = ValueNotifier([
  DonorDonation(
    id: 'sample-donation-1',
    hospital: 'City General Hospital',
    group: 'B+',
    donatedAt: DateTime.now().subtract(const Duration(days: 180)),
    isSample: true,
  ),
  DonorDonation(
    id: 'sample-donation-2',
    hospital: 'Town Blood Clinic',
    group: 'B+',
    donatedAt: DateTime.now().subtract(const Duration(days: 360)),
    isSample: true,
  ),
  DonorDonation(
    id: 'sample-donation-3',
    hospital: 'Dhaka Medical College Hospital',
    group: 'B+',
    donatedAt: DateTime.now().subtract(const Duration(days: 540)),
    isSample: true,
  ),
]);

bool donorMayDonate(DonorProfile profile) {
  final daysSinceDonation = profile.lastDonationAt == null
      ? null
      : DateTime.now().difference(profile.lastDonationAt!).inDays;
  return profile.age >= 18 &&
      profile.age <= 65 &&
      profile.weightKg >= 50 &&
      (daysSinceDonation == null || daysSinceDonation >= 90) &&
      !profile.healthAnswers.any((answer) => answer);
}

class BloodRequestPost {
  const BloodRequestPost({
    required this.id,
    required this.requester,
    required this.group,
    required this.units,
    required this.hospital,
    required this.createdAt,
    this.component = 'Whole blood',
    this.urgency = 'Emergency',
    this.location,
    this.contactNumber,
    this.details,
    this.scheduledAt,
    this.isSample = false,
    this.fulfilled = false,
  });

  final String id;
  final String requester;
  final String group;
  final int units;
  final String hospital;
  final DateTime createdAt;
  final String component;
  final String urgency;
  final String? location;
  final String? contactNumber;
  final String? details;
  final DateTime? scheduledAt;
  final bool isSample;
  final bool fulfilled;
}

final ValueNotifier<BloodRequestPost?> activeBloodRequest = ValueNotifier(null);

final bloodRequestFeed = ValueNotifier<List<BloodRequestPost>>([
  BloodRequestPost(
    id: 'sample-1',
    requester: 'Rahim Uddin',
    group: 'B+',
    units: 2,
    hospital: 'City General Hospital',
    location: 'Dhanmondi, Dhaka',
    createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
    isSample: true,
  ),
  BloodRequestPost(
    id: 'sample-2',
    requester: 'Nusrat Jahan',
    group: 'O-',
    units: 1,
    hospital: 'Dhaka Medical College Hospital',
    location: 'Secretariat Road, Dhaka',
    createdAt: DateTime.now().subtract(const Duration(minutes: 38)),
    isSample: true,
  ),
  BloodRequestPost(
    id: 'sample-3',
    requester: 'Tanvir Ahmed',
    group: 'A+',
    units: 3,
    hospital: 'Square Hospital',
    location: 'Panthapath, Dhaka',
    createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    isSample: true,
  ),
  BloodRequestPost(
    id: 'sample-4',
    requester: 'Sadia Islam',
    group: 'AB-',
    units: 2,
    hospital: 'Evercare Hospital Dhaka',
    location: 'Bashundhara, Dhaka',
    createdAt: DateTime.now().subtract(const Duration(hours: 5)),
    isSample: true,
  ),
  BloodRequestPost(
    id: 'sample-5',
    requester: 'Rahim Ahmed',
    group: 'A-',
    units: 1,
    hospital: 'Dhaka Medical College Hospital',
    location: 'Shahbag, Dhaka',
    createdAt: DateTime.now().subtract(const Duration(hours: 7)),
    urgency: '24 hours',
    fulfilled: true,
    isSample: true,
  ),
  BloodRequestPost(
    id: 'sample-6',
    requester: 'Nusrat Jahan',
    group: 'O+',
    units: 2,
    hospital: 'Square Hospital',
    location: 'Panthapath, Dhaka',
    createdAt: DateTime.now().subtract(const Duration(hours: 9)),
    urgency: 'Emergency',
    isSample: true,
  ),
  BloodRequestPost(
    id: 'sample-7',
    requester: 'Tanvir Hasan',
    group: 'AB+',
    units: 1,
    hospital: 'Kuwait Bangladesh Friendship Hospital',
    location: 'Uttara, Dhaka',
    createdAt: DateTime.now().subtract(const Duration(hours: 12)),
    urgency: 'Schedule',
    isSample: true,
  ),
  BloodRequestPost(
    id: 'sample-8',
    requester: 'Shila Akter',
    group: 'B-',
    units: 2,
    hospital: 'Ibn Sina Specialized Hospital',
    location: 'Mirpur, Dhaka',
    createdAt: DateTime.now().subtract(const Duration(hours: 16)),
    urgency: '24 hours',
    isSample: true,
  ),
]);

String postTime(DateTime createdAt) {
  final elapsed = DateTime.now().difference(createdAt);
  if (elapsed.inMinutes < 1) return tr('Just now', 'এইমাত্র');
  if (elapsed.inHours < 1) {
    return tr('${elapsed.inMinutes} min ago', '${elapsed.inMinutes} মিনিট আগে');
  }
  if (elapsed.inDays < 1) {
    return tr('${elapsed.inHours} hr ago', '${elapsed.inHours} ঘণ্টা আগে');
  }
  return tr('${elapsed.inDays} days ago', '${elapsed.inDays} দিন আগে');
}

String _requestDateTime(DateTime value) {
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$day/$month/${value.year} · $hour:$minute';
}

String _requestComponentBengali(String value) => switch (value) {
      'Whole blood' => 'সম্পূর্ণ রক্ত',
      'Platelets' => 'প্লাটিলেট',
      'Plasma' => 'প্লাজমা',
      _ => value,
    };

String _requestUrgencyBengali(String value) => switch (value) {
      'Emergency' => 'জরুরি',
      '24 hours' => '২৪ ঘণ্টা',
      'Schedule' => 'সময় নির্ধারণ',
      _ => value,
    };

String _donorHospitalName(String value) => tr(
      value,
      switch (value) {
        'City General Hospital' => 'সিটি জেনারেল হাসপাতাল',
        'Dhaka Medical College Hospital' => 'ঢাকা মেডিকেল কলেজ হাসপাতাল',
        'Square Hospital' => 'স্কয়ার হাসপাতাল',
        'Evercare Hospital Dhaka' => 'এভারকেয়ার হাসপাতাল ঢাকা',
        'Town Blood Clinic' => 'টাউন ব্লাড ক্লিনিক',
        'Town Blood Bank' => 'টাউন ব্লাড ব্যাংক',
        _ => value,
      },
    );

String _donorAreaName(String value) => tr(value, _bengaliArea(value));

void main() => runApp(const ShohayApp());

class _ShohayScrollBehavior extends MaterialScrollBehavior {
  const _ShohayScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics());

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
      };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}

class ShohayApp extends StatelessWidget {
  const ShohayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation:
          Listenable.merge([darkMode, bangla, largeTextMode, adminWideDemo]),
      builder: (context, _) {
        final dark = darkMode.value;
        return MaterialApp(
          title: 'Shohay',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          scrollBehavior: const _ShohayScrollBehavior(),
          // Regular screens stay phone-sized; the admin preview can expand.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(largeTextMode.value ? 1.15 : 1),
            ),
            child: ColoredBox(
              color: const Color(0xFF3A040E),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: adminWideDemo.value ? 1240 : 430,
                  ),
                  child: Background(child: child!),
                ),
              ),
            ),
          ),
          home: const SplashScreen(),
        );
      },
    );
  }
}

/// Rebuilds a screen when the theme or language changes.
class Live extends StatelessWidget {
  const Live(this.builder, {super.key});
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: Listenable.merge(
            [darkMode, bangla, largeTextMode, sampleAlertsEnabled]),
        builder: (context, _) => builder(context),
      );
}

class Background extends StatelessWidget {
  const Background({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? ShohayColors.darkBackground
            : ShohayColors.paleRose,
      ),
      child: CustomPaint(painter: WavePainter(), child: child),
    );
  }
}

/// Soft waves kept in the top corners, so they never cover text or buttons.
class WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final soft = Paint()..color = red.withAlpha(16);
    final strong = Paint()..color = red.withAlpha(32);
    canvas.drawPath(
      Path()
        ..lineTo(size.width * 0.50, 0)
        ..quadraticBezierTo(size.width * 0.22, 20, 0, 130)
        ..close(),
      soft,
    );
    canvas.drawPath(
      Path()
        ..lineTo(size.width * 0.34, 0)
        ..quadraticBezierTo(size.width * 0.14, 14, 0, 82)
        ..close(),
      strong,
    );
    canvas.drawCircle(Offset(size.width + 12, size.height * 0.42), 46, soft);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

void go(BuildContext context, Widget screen) {
  Navigator.of(context).push(_route(context, screen));
}

void note(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

bool _still(BuildContext context) => MediaQuery.disableAnimationsOf(context);

PageRoute<void> _route(BuildContext context, Widget screen) {
  final still = _still(context);
  return PageRouteBuilder<void>(
    transitionDuration: Duration(milliseconds: still ? 0 : 220),
    reverseTransitionDuration: Duration(milliseconds: still ? 0 : 160),
    pageBuilder: (_, __, ___) => screen,
    transitionsBuilder: (context, animation, _, child) {
      if (_still(context)) return child;
      final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
          opacity: eased,
          child: SlideTransition(
            position: eased
                .drive(Tween(begin: const Offset(0, .018), end: Offset.zero)),
            child: child,
          ));
    },
  );
}

// Animate only the incoming child. Rapid tab changes never stack old pages.
class _Appear extends StatelessWidget {
  const _Appear({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final still = _still(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: still ? 1.0 : 0.0, end: 1.0),
      curve: Curves.easeOut,
      duration: const Duration(milliseconds: 170),
      child: child,
      builder: (_, value, child) =>
          Opacity(opacity: still ? 1 : value, child: child),
    );
  }
}

class _Breathing extends StatefulWidget {
  const _Breathing({required this.child});
  final Widget child;
  @override
  State<_Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<_Breathing>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1150));
  late final scale = controller
      .drive(CurveTween(curve: Curves.easeInOut))
      .drive(Tween<double>(begin: 1, end: 1.035));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still(context) || ModalRoute.of(context)?.isCurrent == false) {
      controller.stop();
      if (_still(context)) controller.value = 0;
    } else if (!controller.isAnimating) {
      controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
      scale: scale, child: RepaintBoundary(child: widget.child));
}

abstract final class _NavLayout {
  static const height = 104.0;
  static const barTop = 30.0;
  static const diameter = 52.0;
  static const centerY = barTop - 4;

  static double bottomInset(BuildContext context) =>
      height + MediaQuery.paddingOf(context).bottom + 20;
}

class _LiquidNavBar extends StatefulWidget {
  const _LiquidNavBar({
    required this.selected,
    required this.hasUnreadAlerts,
    required this.onSelect,
  });

  final int selected;
  final bool hasUnreadAlerts;
  final ValueChanged<int> onSelect;

  @override
  State<_LiquidNavBar> createState() => _LiquidNavBarState();
}

class _LiquidNavBarState extends State<_LiquidNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
  );
  List<double> _centers = const [];
  double _barWidth = 0;
  int _oldIcon = 0;
  double _startX = 0;

  @override
  void didUpdateWidget(covariant _LiquidNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_centers.isEmpty || oldWidget.selected == widget.selected) return;
    _oldIcon = oldWidget.selected;
    _startX = _controller.value;
    final target = _centers[widget.selected];
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.animateTo(target,
          duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
    } else {
      _controller.animateWith(SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 220, damping: 19),
        _startX,
        target,
        _controller.velocity,
      ));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _layout(double width) {
    if (width == _barWidth) return;
    _barWidth = width;
    _centers = List<double>.generate(5, (index) => width * (index + .5) / 5);
    _controller.value = _centers[widget.selected.clamp(0, 4)];
    _startX = _controller.value;
    _oldIcon = widget.selected;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = [
      (tr('Home', 'হোম'), Icons.home_outlined),
      (tr('Feed', 'ফিড'), Icons.dynamic_feed_outlined),
      (tr('SOS', 'জরুরি'), Icons.sos_outlined),
      (tr('Alerts', 'সতর্কতা'), Icons.notifications_outlined),
      (tr('More', 'আরও'), Icons.grid_view_rounded),
    ];
    return SafeArea(
      top: false,
      child: SizedBox(
        height: _NavLayout.height,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              _layout(constraints.maxWidth);
              final tabWidth = constraints.maxWidth / items.length;
              return AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final x = _controller.value;
                  final travel = _centers[widget.selected] - _startX;
                  final progress = travel == 0
                      ? 1.0
                      : ((x - _startX) / travel).clamp(0.0, 1.0);
                  final incoming = ((progress - .5) * 2).clamp(0.0, 1.0);
                  Widget icon(int index) => Icon(items[index].$2,
                      color: Colors.white, size: index == 2 ? 25 : 23);
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _LiquidNavPainter(
                              circleX: x,
                              barColor: theme.brightness == Brightness.dark
                                  ? ShohayColors.darkCard
                                  : Colors.white,
                              accent: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        top: _NavLayout.barTop,
                        bottom: 8,
                        child: Row(children: [
                          for (var i = 0; i < items.length; i++)
                            Expanded(
                                child: _LiquidNavItem(
                              label: items[i].$1,
                              icon: items[i].$2,
                              selected: widget.selected == i,
                              opacity:
                                  ((_centers[i] - x).abs() / (.7 * tabWidth))
                                      .clamp(0.0, 1.0),
                              hasUnread: i == 3 && widget.hasUnreadAlerts,
                              onTap: () => widget.onSelect(i),
                            )),
                        ]),
                      ),
                      Positioned(
                        left: x - _NavLayout.diameter / 2,
                        top: _NavLayout.centerY - _NavLayout.diameter / 2,
                        width: _NavLayout.diameter,
                        height: _NavLayout.diameter,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Color(0xFFD4163A), Color(0xFFA00B26)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                            child:
                                Stack(alignment: Alignment.center, children: [
                              if (progress < .4)
                                Opacity(
                                    opacity: 1 - progress / .4,
                                    child: icon(_oldIcon)),
                              Opacity(
                                  opacity: incoming,
                                  child: Transform.scale(
                                    scale: .7 + .3 * incoming,
                                    child: icon(widget.selected),
                                  )),
                            ]),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LiquidNavItem extends StatefulWidget {
  const _LiquidNavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.opacity,
    required this.hasUnread,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final double opacity;
  final bool hasUnread;
  final VoidCallback onTap;

  @override
  State<_LiquidNavItem> createState() => _LiquidNavItemState();
}

class _LiquidNavItemState extends State<_LiquidNavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: SizedBox(
          height: 84,
          child: AnimatedScale(
            scale: _pressed ? 0.94 : 1,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 130),
            curve: Curves.easeOutBack,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                    child: SizedBox(
                  height: 48,
                  child: Center(
                    child: Opacity(
                      opacity: widget.opacity,
                      child: Transform.translate(
                        offset: Offset(0, 6 * (1 - widget.opacity)),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              widget.icon,
                              color: theme.colorScheme.onSurfaceVariant,
                              size: 24,
                            ),
                            if (widget.hasUnread)
                              Positioned(
                                right: -3,
                                top: -2,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: accent,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: theme.colorScheme.surface,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                )),
                const SizedBox(height: 2),
                Text(
                  widget.label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        widget.selected ? FontWeight.bold : FontWeight.w500,
                    color: Color.lerp(accent,
                        theme.colorScheme.onSurfaceVariant, widget.opacity),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidNavPainter extends CustomPainter {
  const _LiquidNavPainter({
    required this.circleX,
    required this.barColor,
    required this.accent,
  });

  final double circleX;
  final Color barColor;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    const barTop = _NavLayout.barTop;
    const barBottom = 96.0;
    const corner = 28.0;
    const radius = 34.0;
    const shoulder = 18.0;
    const centerY = _NavLayout.centerY;
    final width = size.width;
    final center = circleX.clamp(0.0, width);
    final notchBottom = Offset(center, centerY + radius);
    final notchedBar = Path();

    // Construct each half in coordinates measured inward from its outer edge.
    // Inside the corner region, lower the corner crown toward the scoop floor
    // rather than doubling back along the top edge to reach the shoulder.
    void half(double span, {required bool left}) {
      final scoop = math.max(0.0, span - radius);
      final available = math.max(0.0, scoop - corner);
      final length = math.min(shoulder, available);
      final crown = math.min(corner, span * .5);
      final coverage = (1 - scoop / corner).clamp(0.0, 1.0);
      final blend = coverage * coverage * (3 - 2 * coverage);
      final crownY = barTop + (centerY + radius - barTop) * blend;
      final sideY = math.min(barBottom - corner, crownY + corner);
      final joinX = math.max(crown, scoop);
      final reach = span - joinX;
      // A quarter-circle cubic at full width, flattening to a horizontal
      // tangent where a compressed scoop meets the rounded end.
      const k = .55228475;
      final joinY = centerY + (crownY - centerY) * (1 - length / shoulder);
      Offset point(double x, double y) => Offset(left ? x : width - x, y);
      final side = point(0, sideY);
      final crownPoint = point(crown, crownY);
      final lip = point(joinX - length, crownY);
      final join = point(joinX, joinY);
      final shoulderControl = point(joinX - length * .35, crownY);
      final opening = length / shoulder;
      final scoopControl = point(joinX + k * reach * (1 - opening),
          joinY + k * (centerY + radius - joinY) * opening);
      final lipControl = point(
          joinX - length * .08 * (1 - opening),
          joinY -
              length *
                  .08 *
                  (centerY + radius - joinY) /
                  math.max(1.0, reach) *
                  opening);
      final floorControl = point(span - k * reach, notchBottom.dy);
      void cubic(Offset a, Offset b, Offset end) =>
          notchedBar.cubicTo(a.dx, a.dy, b.dx, b.dy, end.dx, end.dy);
      final cornerControl = point(0, crownY);
      if (left) {
        notchedBar.moveTo(side.dx, side.dy);
        notchedBar.quadraticBezierTo(
            cornerControl.dx, cornerControl.dy, crownPoint.dx, crownPoint.dy);
        notchedBar.lineTo(lip.dx, lip.dy);
        cubic(shoulderControl, lipControl, join);
        cubic(scoopControl, floorControl, notchBottom);
      } else {
        cubic(floorControl, scoopControl, join);
        cubic(lipControl, shoulderControl, lip);
        notchedBar.lineTo(crownPoint.dx, crownPoint.dy);
        notchedBar.quadraticBezierTo(
            cornerControl.dx, cornerControl.dy, side.dx, side.dy);
      }
    }

    half(center, left: true);
    half(width - center, left: false);
    notchedBar
      ..lineTo(width, barBottom - corner)
      ..quadraticBezierTo(width, barBottom, width - corner, barBottom)
      ..lineTo(corner, barBottom)
      ..quadraticBezierTo(0, barBottom, 0, barBottom - corner)
      ..close();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawShadow(notchedBar, Colors.black.withAlpha(25), 18, false);
    canvas.drawPath(notchedBar, Paint()..color = barColor);
    canvas.drawPath(
      notchedBar,
      Paint()
        ..color = accent.withAlpha(70)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LiquidNavPainter oldDelegate) =>
      oldDelegate.circleX != circleX ||
      oldDelegate.barColor != barColor ||
      oldDelegate.accent != accent;
}

Widget _input(String label, Widget field) => Builder(
      builder: (context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 5),
              child: Text(
                label,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Semantics(
              label: label,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? ShohayColors.darkCard
                      : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF60414A)
                        : const Color(0xFFF2D6DC),
                  ),
                ),
                child: field,
              ),
            ),
          ],
        ),
      ),
    );

InputDecoration _inputBorder([String? hint]) => InputDecoration(
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: InputBorder.none,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: ShohayColors.crimson,
          width: 1.5,
        ),
      ),
    );

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      _Appear(child: ShohayInfoCard(child: child));
}

class MainButton extends StatelessWidget {
  const MainButton(
    this.label,
    this.onTap, {
    super.key,
    this.enabled = true,
  });
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) => _PressFeedback(
        child: ShohayPrimaryButton(
          label: label,
          onPressed: onTap,
          enabled: enabled,
        ),
      );
}

class SideButton extends StatelessWidget {
  const SideButton(this.label, this.onTap, {super.key});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ShohaySecondaryButton(
        label: label,
        onPressed: onTap,
      );
}

class Toggles extends StatelessWidget {
  const Toggles({super.key});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => bangla.value = !bangla.value,
            child: Text(bangla.value ? 'English' : 'বাংলা'),
          ),
          IconButton(
            tooltip: tr('Change theme', 'থিম বদলান'),
            onPressed: () => darkMode.value = !darkMode.value,
            icon: Icon(darkMode.value ? Icons.light_mode : Icons.dark_mode),
          ),
        ],
      );
}

/// A standard page with a title and a scrolling body.
class Screen extends StatelessWidget {
  const Screen({super.key, required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ShohayScaffold(
        title: title,
        body: ListView(
          padding: const EdgeInsets.all(ShohaySpacing.md),
          children: children,
        ),
      );
}

class _HomeStat extends StatelessWidget {
  const _HomeStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 82,
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: ShohayColors.crimson,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.signUp = false});
  final bool signUp;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();
  bool hidden = true;
  String? socialSignInLoading;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  void submit() {
    if (!form.currentState!.validate()) return;
    _continueAfterLogin();
  }

  void _continueAfterLogin({String? demoName}) {
    final raw = email.text.split('@').first.split(RegExp(r'[._0-9]+')).first;
    final name = demoName ??
        (raw.isEmpty
            ? 'Donor'
            : raw[0].toUpperCase() + raw.substring(1).toLowerCase());
    Navigator.of(context).pushAndRemoveUntil(
      _route(context, LanguageScreen(name: name)),
      (route) => false,
    );
  }

  Future<void> _demoSocialSignIn(String provider) async {
    if (socialSignInLoading != null) return;
    setState(() => socialSignInLoading = provider);
    note(
      context,
      tr(
        'Demo sign-in (no real account used)',
        'ডেমো সাইন-ইন (কোনো আসল অ্যাকাউন্ট ব্যবহার হয় না)',
      ),
    );
    await Future<void>.delayed(const Duration(seconds: 1));
    if (!mounted) return;
    setState(() => socialSignInLoading = null);
    _continueAfterLogin(demoName: 'Donor');
  }

  bool remember = false;
  bool get night => darkMode.value;
  Widget entry(bool secret) => FormField<String>(
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (_) => secret
            ? (password.text.length >= 6 ? null : 'password')
            : (email.text.contains('@') ? null : 'email'),
        builder: (state) => Column(
          children: [
            DecoratedBox(
              decoration: cardDecoration(),
              child: TextField(
                controller: secret ? password : email,
                keyboardType: secret
                    ? TextInputType.visiblePassword
                    : TextInputType.emailAddress,
                textInputAction:
                    secret ? TextInputAction.done : TextInputAction.next,
                obscureText: secret && hidden,
                autocorrect: false,
                onChanged: state.didChange,
                onSubmitted: secret ? (_) => submit() : null,
                style: TextStyle(color: ink, fontSize: 15),
                decoration: InputDecoration(
                  hintText: secret
                      ? tr('Password', 'পাসওয়ার্ড')
                      : tr('Email', 'ইমেইল'),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 13,
                    horizontal: 16,
                  ),
                  border: InputBorder.none,
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(36),
                    borderSide: BorderSide(color: ink),
                  ),
                  prefixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 18),
                      Icon(
                        secret ? Icons.lock_outline : Icons.person_outline,
                        color: ink,
                      ),
                      Container(
                        width: 1,
                        height: 22,
                        margin: const EdgeInsets.symmetric(horizontal: 12),
                        color: night ? Colors.white38 : const Color(0xffa65a69),
                      ),
                    ],
                  ),
                  suffixIcon: secret
                      ? IconButton(
                          tooltip: hidden
                              ? tr('Show password', 'পাসওয়ার্ড দেখুন')
                              : tr('Hide password', 'পাসওয়ার্ড লুকান'),
                          icon: Icon(
                            hidden
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: ink,
                          ),
                          onPressed: () => setState(() => hidden = !hidden),
                        )
                      : null,
                ),
              ),
            ),
            if (state.hasError)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    secret
                        ? tr('At least 6 characters', 'কমপক্ষে ৬ অক্ষর')
                        : tr('Enter a valid email', 'সঠিক ইমেইল লিখুন'),
                    style: TextStyle(color: ink, fontSize: 12),
                  ),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Live(
        (context) => Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) {
                final logo = (box.maxWidth * .31).clamp(85.0, 145.0).toDouble();
                final small = TextStyle(
                  fontSize: 12,
                  color: ink,
                  fontWeight: FontWeight.w600,
                );
                return SingleChildScrollView(
                  physics: Theme.of(context).platform == TargetPlatform.iOS
                      ? const BouncingScrollPhysics()
                      : const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: CustomPaint(
                      painter: _LoginArt(night),
                      child: Form(
                        key: form,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 12, top: 4),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: DecoratedBox(
                                  decoration: cardDecoration(),
                                  child: IntrinsicWidth(child: Toggles()),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: double.infinity,
                              height: logo * .92,
                              child: CustomPaint(
                                painter: _Pulse(night),
                                child: Center(
                                  child: Container(
                                    width: logo,
                                    clipBehavior: Clip.antiAlias,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        logo * .34,
                                      ),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x55cf1834),
                                          blurRadius: 18,
                                          offset: Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: Image.asset(
                                      night
                                          ? 'assets/logo_dark.png'
                                          : 'assets/logo_light.png',
                                      width: logo,
                                      height: logo * .92,
                                      fit: BoxFit.fill,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: box.maxWidth * .09,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    tr('Shohay', 'সহায়'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 40,
                                      height: bangla.value ? 1.25 : 1.1,
                                      fontWeight: FontWeight.w900,
                                      color: ink,
                                    ),
                                  ),
                                  Center(
                                    child: Container(
                                      margin: const EdgeInsets.only(
                                        top: 0,
                                        bottom: 10,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: night
                                            ? const Color(0xff750513)
                                            : const Color(0xfffad3db),
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: Text(
                                        tr(
                                          'Your Drop Their Hope',
                                          'আপনার রক্ত, তাদের আশা',
                                        ),
                                        textAlign: TextAlign.center,
                                        style: small.copyWith(
                                          fontSize: 14,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                  ),
                                  entry(false),
                                  const SizedBox(height: 10),
                                  entry(true),
                                  if (!widget.signUp)
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.all(4),
                                          ),
                                          onPressed: () {
                                            setState(
                                                () => remember = !remember);
                                            if (remember)
                                              note(
                                                context,
                                                tr(
                                                  'Demo only. Nothing is saved.',
                                                  'শুধু ডেমো। কিছু সংরক্ষণ করা হয় না।',
                                                ),
                                              );
                                          },
                                          icon: Icon(
                                            remember
                                                ? Icons.check_box
                                                : Icons.check_box_outline_blank,
                                            color: ink,
                                            size: 20,
                                          ),
                                          label: Text(
                                            tr('Remember Me', 'মনে রাখুন'),
                                            style: small,
                                          ),
                                        ),
                                        TextButton(
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.all(4),
                                          ),
                                          onPressed: () => note(
                                            context,
                                            tr(
                                              'Password reset is unavailable in this demo.',
                                              'এই ডেমোতে পাসওয়ার্ড পরিবর্তন করা যায় না।',
                                            ),
                                          ),
                                          child: Text(
                                            tr(
                                              'Forgot Password?',
                                              'পাসওয়ার্ড ভুলেছেন?',
                                            ),
                                            style: small,
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    const SizedBox(height: 14),
                                  DecoratedBox(
                                    decoration: cardDecoration(action: true),
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size(0, 48),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 7,
                                        ),
                                      ),
                                      onPressed: submit,
                                      child: Row(
                                        children: [
                                          const SizedBox(width: 32),
                                          Expanded(
                                            child: Text(
                                              widget.signUp
                                                  ? tr(
                                                      'Create Account',
                                                      'অ্যাকাউন্ট খুলুন',
                                                    )
                                                  : tr('Login', 'লগইন'),
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const CircleAvatar(
                                            radius: 16,
                                            backgroundColor: Color(0x33ffffff),
                                            child: Icon(
                                              Icons.arrow_forward,
                                              color: Colors.white,
                                              size: 20,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: ink,
                                      side: BorderSide(
                                        color: night
                                            ? const Color(0xffef7084)
                                            : ink,
                                      ),
                                    ),
                                    onPressed: () => widget.signUp
                                        ? Navigator.of(context).pop()
                                        : go(
                                            context,
                                            const LoginScreen(signUp: true),
                                          ),
                                    icon: Icon(
                                      widget.signUp
                                          ? Icons.arrow_back
                                          : Icons.person_add_alt,
                                    ),
                                    label: Text(
                                      widget.signUp
                                          ? tr('Back to login', 'লগইনে ফিরুন')
                                          : tr(
                                              'Create Account',
                                              'অ্যাকাউন্ট খুলুন',
                                            ),
                                    ),
                                  ),
                                  if (!widget.signUp) ...[
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Divider(
                                              color: night
                                                  ? const Color(0xffef7084)
                                                  : ShohayColors.crimson,
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                            ),
                                            child: Text(
                                              tr(
                                                'OR CONTINUE WITH',
                                                'অথবা এভাবে চালিয়ে যান',
                                              ),
                                              style: small.copyWith(
                                                fontSize: 10,
                                                letterSpacing:
                                                    bangla.value ? 0 : .7,
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Divider(
                                              color: night
                                                  ? const Color(0xffef7084)
                                                  : ShohayColors.crimson,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _DemoSocialButton(
                                            provider: 'Google',
                                            loading:
                                                socialSignInLoading == 'Google',
                                            disabled:
                                                socialSignInLoading != null,
                                            night: night,
                                            onPressed: () =>
                                                _demoSocialSignIn('Google'),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: _DemoSocialButton(
                                            provider: 'Discord',
                                            loading: socialSignInLoading ==
                                                'Discord',
                                            disabled:
                                                socialSignInLoading != null,
                                            night: night,
                                            onPressed: () =>
                                                _demoSocialSignIn('Discord'),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: _DemoSocialButton(
                                            provider: 'Facebook',
                                            loading: socialSignInLoading ==
                                                'Facebook',
                                            disabled:
                                                socialSignInLoading != null,
                                            night: night,
                                            onPressed: () =>
                                                _demoSocialSignIn('Facebook'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  TextButton.icon(
                                    onPressed: () =>
                                        go(context, const RequestScreen()),
                                    icon: Icon(
                                      Icons.emergency,
                                      color: ink,
                                      size: 18,
                                    ),
                                    label: Text(
                                      tr(
                                        'Emergency? Request without login',
                                        'জরুরি? লগইন ছাড়াই অনুরোধ করুন',
                                      ),
                                      textAlign: TextAlign.center,
                                      style: small,
                                    ),
                                  ),
                                  Text(
                                    tr(
                                      'Demo only. Do not enter a real password.',
                                      'শুধু ডেমো। আসল পাসওয়ার্ড দেবেন না।',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: small.copyWith(
                                      fontWeight: FontWeight.normal,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    tr(
                                      'DONATE   •   SUPPORT   •   SAVE LIVES',
                                      'রক্ত দিন   •   পাশে থাকুন   •   জীবন বাঁচান',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: small.copyWith(
                                      fontSize: 10,
                                      letterSpacing: bangla.value ? 0 : 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 48),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
}

class _DemoSocialButton extends StatelessWidget {
  const _DemoSocialButton({
    required this.provider,
    required this.loading,
    required this.disabled,
    required this.night,
    required this.onPressed,
  });

  final String provider;
  final bool loading;
  final bool disabled;
  final bool night;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final semanticLabel = tr(
      'Continue with $provider (Demo)',
      'ডেমোতে $provider দিয়ে চালিয়ে যান',
    );
    final outline = night ? const Color(0xffef7084) : ShohayColors.crimson;
    return Tooltip(
      message: semanticLabel,
      child: Semantics(
        button: true,
        label: semanticLabel,
        child: _PressFeedback(
          child: SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: disabled ? null : onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: night ? Colors.white : ink,
                side: BorderSide(color: outline),
                shape: const StadiumBorder(),
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: loading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(outline),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(18, 18),
                          painter: _SocialBrandPainter(provider),
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            provider,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SocialBrandPainter extends CustomPainter {
  const _SocialBrandPainter(this.provider);

  final String provider;

  @override
  void paint(Canvas canvas, Size size) {
    if (provider == 'Google') {
      final rect = Rect.fromCircle(
        center: Offset(size.width / 2, size.height / 2),
        radius: size.width * .36,
      );
      final colors = [
        const Color(0xff4285F4),
        const Color(0xff34A853),
        const Color(0xffFBBC05),
        const Color(0xffEA4335),
      ];
      for (var index = 0; index < colors.length; index++) {
        canvas.drawArc(
          rect,
          -math.pi / 4 + index * math.pi / 2,
          math.pi / 2,
          false,
          Paint()
            ..color = colors[index]
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.butt,
        );
      }
      canvas.drawLine(
        Offset(size.width * .48, size.height * .5),
        Offset(size.width * .96, size.height * .5),
        Paint()
          ..color = const Color(0xff4285F4)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.square,
      );
    } else if (provider == 'Discord') {
      final controller = Path()
        ..moveTo(size.width * .29, size.height * .2)
        ..quadraticBezierTo(size.width * .5, size.height * .08,
            size.width * .71, size.height * .2)
        ..lineTo(size.width * .9, size.height * .72)
        ..quadraticBezierTo(size.width * .94, size.height * .94,
            size.width * .72, size.height * .86)
        ..lineTo(size.width * .61, size.height * .75)
        ..lineTo(size.width * .39, size.height * .75)
        ..lineTo(size.width * .28, size.height * .86)
        ..quadraticBezierTo(size.width * .06, size.height * .94,
            size.width * .1, size.height * .72)
        ..close();
      canvas.drawPath(
        controller,
        Paint()..color = const Color(0xff5865F2),
      );
      final eyePaint = Paint()..color = Colors.white;
      canvas
        ..drawCircle(Offset(size.width * .38, size.height * .52), 1.4, eyePaint)
        ..drawCircle(
            Offset(size.width * .62, size.height * .52), 1.4, eyePaint);
    } else {
      final painter = TextPainter(
        text: const TextSpan(
          text: 'f',
          style: TextStyle(
            color: Color(0xff1877F2),
            fontSize: 19,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(canvas, Offset(size.width * .28, -1));
    }
  }

  @override
  bool shouldRepaint(_SocialBrandPainter oldDelegate) =>
      oldDelegate.provider != provider;
}

class _Pulse extends CustomPainter {
  const _Pulse(this.night);
  final bool night;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 104);
    final line = Path()
      ..moveTo(18, 60)
      ..lineTo(72, 60)
      ..lineTo(77, 52)
      ..lineTo(83, 69)
      ..lineTo(93, 34)
      ..lineTo(99, 78)
      ..lineTo(105, 53)
      ..lineTo(109, 60)
      ..lineTo(250, 60)
      ..lineTo(255, 51)
      ..lineTo(260, 74)
      ..lineTo(266, 44)
      ..lineTo(271, 65)
      ..lineTo(287, 65)
      ..cubicTo(260, 47, 281, 33, 287, 47)
      ..cubicTo(294, 32, 312, 48, 287, 65)
      ..moveTo(294, 60)
      ..lineTo(345, 60);
    final c = night ? const Color(0xfffc2544) : const Color(0xffcf3046);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(
        colors: [c.withAlpha(0), c, c, c.withAlpha(0)],
        stops: const [0, .14, .86, 1],
      ).createShader(const Rect.fromLTRB(18, 0, 345, 104));
    if (night) {
      canvas.drawPath(
        line,
        pen..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      pen.maskFilter = null;
    }
    canvas.drawPath(line, pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Pulse oldDelegate) => oldDelegate.night != night;
}

class _FirstRunScaffold extends StatelessWidget {
  const _FirstRunScaffold({
    required this.child,
    this.onSkip,
    this.onBack,
  });

  final Widget child;
  final VoidCallback? onSkip;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Live(
        (context) {
          final theme = Theme.of(context);
          final foreground = theme.colorScheme.onSurface;
          final background = theme.brightness == Brightness.dark
              ? ShohayColors.darkBackground
              : ShohayColors.paleRose;
          return Scaffold(
            backgroundColor: background,
            body: SafeArea(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _FirstRunArtwork(
                          isDark: theme.brightness == Brightness.dark,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 8, 2),
                        child: Row(
                          children: [
                            if (onBack != null)
                              IconButton(
                                tooltip: tr('Back', 'ফিরে যান'),
                                onPressed: onBack,
                                icon: const Icon(Icons.arrow_back),
                              ),
                            CustomPaint(
                              size: const Size(38, 28),
                              painter: _FirstRunEcg(foreground),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              tr('Shohay', 'সহায়'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: foreground,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const Spacer(),
                            StatusChip(label: tr('Demo', 'ডেমো')),
                            IconButton(
                              tooltip: tr('Toggle dark mode', 'ডার্ক মোড'),
                              onPressed: () => darkMode.value = !darkMode.value,
                              icon: Icon(
                                darkMode.value
                                    ? Icons.light_mode_outlined
                                    : Icons.dark_mode_outlined,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (onSkip != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 14),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? ShohayColors.darkCard.withAlpha(235)
                                    : Colors.white.withAlpha(245),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: _PressFeedback(
                                child: TextButton(
                                  onPressed: onSkip,
                                  child: Text(
                                    tr(
                                      'Skip in demo mode',
                                      'ডেমো মোডে এড়িয়ে যান',
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Expanded(child: child),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _FirstRunArtwork extends CustomPainter {
  const _FirstRunArtwork({required this.isDark, this.community = false});

  final bool isDark;
  final bool community;

  @override
  void paint(Canvas canvas, Size size) {
    final crimson = isDark
        ? ShohayColors.darkCrimson.withAlpha(30)
        : ShohayColors.crimson.withAlpha(22);
    final wavePaint = Paint()..color = crimson;
    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * .64, 0)
      ..cubicTo(size.width * .46, size.height * .035, size.width * .31,
          size.height * .12, 0, size.height * .18)
      ..close();
    canvas.drawPath(topWave, wavePaint);
    if (community) {
      final accent = isDark ? ShohayColors.crimsonDark : ShohayColors.crimson;
      canvas.save();
      canvas.scale(.68, .58);
      canvas.drawPath(topWave, Paint()..color = accent);
      canvas.restore();
      for (final center in [
        Offset(size.width - 6, 23),
        Offset(-3, size.height * .46),
        Offset(size.width + 2, size.height * .80),
      ]) {
        canvas.drawOval(Rect.fromCenter(center: center, width: 29, height: 20),
            Paint()..color = accent.withAlpha(140));
        canvas.drawOval(Rect.fromCenter(center: center, width: 15, height: 9),
            Paint()..color = ShohayColors.crimsonDark.withAlpha(160));
      }
    }

    final bottomWave = Path()
      ..moveTo(size.width, size.height)
      ..lineTo(size.width * .43, size.height)
      ..cubicTo(size.width * .64, size.height * .96, size.width * .76,
          size.height * .90, size.width, size.height * .86)
      ..close();
    canvas.drawPath(bottomWave, wavePaint);

    final cellPaint = Paint()
      ..color = isDark
          ? ShohayColors.darkCrimson.withAlpha(42)
          : ShohayColors.crimson.withAlpha(34);
    canvas
      ..drawCircle(Offset(size.width * .94, size.height * .28), 13, cellPaint)
      ..drawCircle(Offset(size.width * .045, size.height * .63), 9, cellPaint)
      ..drawCircle(Offset(size.width * .89, size.height * .74), 17, cellPaint);

    final ecg = Path()
      ..moveTo(size.width * .70, size.height * .105)
      ..lineTo(size.width * .82, size.height * .105)
      ..lineTo(size.width * .85, size.height * .075)
      ..lineTo(size.width * .88, size.height * .145)
      ..lineTo(size.width * .92, size.height * .055)
      ..lineTo(size.width * .95, size.height * .105)
      ..lineTo(size.width, size.height * .105);
    canvas.drawPath(
      ecg,
      Paint()
        ..color = isDark
            ? ShohayColors.darkCrimson.withAlpha(90)
            : ShohayColors.crimson.withAlpha(74)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_FirstRunArtwork oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.community != community;
}

class _FirstRunEcg extends CustomPainter {
  const _FirstRunEcg(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * .55)
      ..lineTo(size.width * .28, size.height * .55)
      ..lineTo(size.width * .39, size.height * .20)
      ..lineTo(size.width * .53, size.height * .90)
      ..lineTo(size.width * .66, size.height * .05)
      ..lineTo(size.width * .77, size.height * .55)
      ..lineTo(size.width, size.height * .55);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_FirstRunEcg oldDelegate) => oldDelegate.color != color;
}

String _bengaliArea(String area) => switch (area) {
      'Dhanmondi, Dhaka' => 'ধানমন্ডি, ঢাকা',
      'Mirpur, Dhaka' => 'মিরপুর, ঢাকা',
      'Uttara, Dhaka' => 'উত্তরা, ঢাকা',
      'Gulshan, Dhaka' => 'গুলশান, ঢাকা',
      'Secretariat Road, Dhaka' => 'সচিবালয় সড়ক, ঢাকা',
      'Panthapath, Dhaka' => 'পান্থপথ, ঢাকা',
      'Bashundhara, Dhaka' => 'বসুন্ধরা, ঢাকা',
      _ => area,
    };

class _PressFeedback extends StatefulWidget {
  const _PressFeedback({required this.child});

  final Widget child;

  @override
  State<_PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<_PressFeedback> {
  bool pressed = false;

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => setState(() => pressed = true),
        onPointerUp: (_) => setState(() => pressed = false),
        onPointerCancel: (_) => setState(() => pressed = false),
        child: AnimatedScale(
          scale: pressed ? .96 : 1,
          duration: _still(context)
              ? Duration.zero
              : const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

class _StaggeredEntrance extends StatefulWidget {
  const _StaggeredEntrance({
    required this.child,
    this.delay = Duration.zero,
  });

  final Widget child;
  final Duration delay;

  @override
  State<_StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<_StaggeredEntrance> {
  bool visible = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(widget.delay, () {
      if (mounted) setState(() => visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_still(context)) return widget.child;
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, .035),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

class _SplashEcgPainter extends CustomPainter {
  const _SplashEcgPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height * .58)
      ..lineTo(size.width * .22, size.height * .58)
      ..lineTo(size.width * .30, size.height * .58)
      ..lineTo(size.width * .34, size.height * .34)
      ..lineTo(size.width * .38, size.height * .88)
      ..lineTo(size.width * .44, size.height * .08)
      ..lineTo(size.width * .50, size.height * .70)
      ..lineTo(size.width * .55, size.height * .58)
      ..lineTo(size.width, size.height * .58);
    final metrics = path.computeMetrics().toList(growable: false);
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    canvas.drawPath(
      metric.extractPath(
        0,
        metric.length * progress.clamp(0.0, 1.0).toDouble(),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SplashEcgPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  );
  late final AnimationController _float = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  Timer? _continueTimer;

  @override
  void initState() {
    super.initState();
    _draw.forward();
    _continueTimer = Timer(const Duration(milliseconds: 2500), _continue);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_still(context)) {
      _draw.value = 1;
      _float.stop();
    } else if (!_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  void _continue() {
    if (!mounted) return;
    _continueTimer?.cancel();
    Navigator.of(context).pushReplacement(_route(context, const LoginScreen()));
  }

  @override
  void dispose() {
    _continueTimer?.cancel();
    _draw.dispose();
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _FirstRunScaffold(
        onSkip: _continue,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
          children: [
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 80),
              child: SizedBox(
                width: double.infinity,
                height: 82,
                child: AnimatedBuilder(
                  animation: _draw,
                  builder: (context, _) => CustomPaint(
                    painter: _SplashEcgPainter(
                      progress: _draw.value,
                      color: ShohayColors.crimson,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: _float,
              builder: (context, _) {
                return Transform.translate(
                  offset: Offset(0, math.sin(_float.value * math.pi * 2) * 5),
                  child: Column(
                    children: [
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? ShohayColors.darkCard
                              : const Color(0xFFFFDCE2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: ShohayColors.crimson.withAlpha(90),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.water_drop_rounded,
                          color: ShohayColors.crimson,
                          size: 66,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Shohay',
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .displaySmall
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'সহায়',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr('Your Drop, Your Hope', 'আপনার রক্ত, আপনার আশা'),
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        tr(
                          'DONATE · SUPPORT · SAVE LIVES',
                          'রক্ত দিন · পাশে থাকুন · জীবন বাঁচান',
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: ShohayColors.crimson,
                              fontWeight: FontWeight.bold,
                              letterSpacing: bangla.value ? 0 : 1.1,
                            ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            Center(child: StatusChip(label: tr('Demo', 'ডেমো'))),
          ],
        ),
      );
}

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => _FirstRunScaffold(
        onSkip: () => _skipToHome(context, name),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            _StaggeredEntrance(
              child: Text(
                tr('Choose your language', 'ভাষা বেছে নিন'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            const SizedBox(height: 20),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 90),
              child: Panel(
                child: Column(
                  children: [
                    ChoiceChip(
                      label: const Text('বাংলা'),
                      selected: bangla.value,
                      onSelected: (_) => bangla.value = true,
                    ),
                    const SizedBox(height: 12),
                    ChoiceChip(
                      label: const Text('English'),
                      selected: !bangla.value,
                      onSelected: (_) => bangla.value = false,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr(
                        'You can change this later.',
                        'পরে সেটিংস থেকে ভাষা বদলাতে পারবেন।',
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _PressFeedback(
              child: MainButton(
                tr('Continue', 'চালিয়ে যান'),
                () => go(context, OnboardingScreen(name: name)),
              ),
            ),
          ],
        ),
      );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.name});

  final String name;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int page = 0;

  static const _slides = [
    (
      'Find donors',
      'দাতা খুঁজুন',
      'See compatible sample donors near your area.',
      'আপনার এলাকার কাছাকাছি উপযুক্ত নমুনা দাতাদের দেখুন।',
      Icons.search,
    ),
    (
      'Post a request',
      'অনুরোধ পোস্ট করুন',
      'Share a blood request with the local demo feed.',
      'স্থানীয় ডেমো ফিডে রক্তের অনুরোধ শেয়ার করুন।',
      Icons.campaign_outlined,
    ),
    (
      'Save lives',
      'জীবন বাঁচান',
      'A small act of donation can bring hope.',
      'রক্তদানের ছোট্ট উদ্যোগও আশার আলো হতে পারে।',
      Icons.favorite_outline,
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (page < _slides.length - 1) {
      _pages.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } else {
      go(context, PhoneNumberScreen(name: widget.name));
    }
  }

  @override
  Widget build(BuildContext context) => _FirstRunScaffold(
        onSkip: () => _skipToHome(context, widget.name),
        onBack: () => Navigator.of(context).maybePop(),
        child: LayoutBuilder(
          builder: (context, viewport) {
            final pageHeight =
                (viewport.maxHeight - 182).clamp(240.0, 500.0).toDouble();
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: viewport.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: Column(
                    children: [
                      SizedBox(
                        height: pageHeight,
                        child: PageView.builder(
                          controller: _pages,
                          itemCount: _slides.length,
                          onPageChanged: (value) =>
                              setState(() => page = value),
                          itemBuilder: (context, index) {
                            final slide = _slides[index];
                            return _StaggeredEntrance(
                              delay: Duration(milliseconds: 60 + index * 30),
                              child: Center(
                                child: Panel(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        slide.$5,
                                        size: 64,
                                        color: ShohayColors.crimson,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        tr(slide.$1, slide.$2),
                                        textAlign: TextAlign.center,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(
                                                fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        tr(slide.$3, slide.$4),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var index = 0; index < _slides.length; index++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: index == page ? 22 : 8,
                              height: 8,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: index == page
                                    ? ShohayColors.crimson
                                    : ShohayColors.crimson.withAlpha(70),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _PressFeedback(
                        child: MainButton(
                          page == _slides.length - 1
                              ? tr('Get started', 'শুরু করুন')
                              : tr('Next', 'পরবর্তী'),
                          _next,
                        ),
                      ),
                      _PressFeedback(
                        child: SideButton(
                          tr(
                            'Emergency: request blood now',
                            'জরুরি: এখনই রক্তের অনুরোধ করুন',
                          ),
                          () => go(context, const RequestScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
}

class PhoneNumberScreen extends StatefulWidget {
  const PhoneNumberScreen({super.key, required this.name});

  final String name;

  @override
  State<PhoneNumberScreen> createState() => _PhoneNumberScreenState();
}

class _PhoneNumberScreenState extends State<PhoneNumberScreen> {
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _FirstRunScaffold(
        onSkip: () => _skipToHome(context, widget.name),
        onBack: () => Navigator.of(context).maybePop(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            _StaggeredEntrance(
              child: Text(
                tr('Your phone number', 'আপনার ফোন নম্বর'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            const SizedBox(height: 14),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 70),
              child: Panel(
                child: Text(tr(
                  'Your number stays hidden until you become a donor. This demo does not send an SMS.',
                  'আপনি দাতা না হওয়া পর্যন্ত নম্বরটি গোপন থাকবে। এই ডেমো কোনো এসএমএস পাঠায় না।',
                )),
              ),
            ),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 140),
              child: TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                maxLength: 18,
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface),
                decoration: _firstRunInput(
                  context,
                  tr('Phone number (+880)', 'ফোন নম্বর (+880)'),
                  hint: '+880 1XXX XXX XXX',
                ),
              ),
            ),
            const SizedBox(height: 10),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 210),
              child: _PressFeedback(
                child: MainButton(
                  tr('Send code', 'কোড পাঠান'),
                  () {
                    final phone = _phone.text.trim();
                    if (phone.isEmpty) {
                      note(
                        context,
                        tr('Enter a phone number.', 'ফোন নম্বর লিখুন।'),
                      );
                      return;
                    }
                    go(
                      context,
                      OtpScreen(name: widget.name, phone: phone),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      );
}

InputDecoration _firstRunInput(
  BuildContext context,
  String label, {
  String? hint,
}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Theme.of(context).brightness == Brightness.dark
          ? ShohayColors.darkCard
          : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFF2D6DC)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF60414A)
              : const Color(0xFFF2D6DC),
        ),
      ),
    );

class OtpScreen extends StatefulWidget {
  const OtpScreen({
    super.key,
    required this.name,
    required this.phone,
  });

  final String name;
  final String phone;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _code = TextEditingController();
  Timer? _resendTimer;
  int secondsRemaining = 30;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _resendTimer?.cancel();
    secondsRemaining = 30;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsRemaining <= 1) {
        timer.cancel();
        if (mounted) setState(() => secondsRemaining = 0);
      } else if (mounted) {
        setState(() => secondsRemaining--);
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _FirstRunScaffold(
        onSkip: () => _skipToHome(context, widget.name),
        onBack: () => Navigator.of(context).maybePop(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            _StaggeredEntrance(
              child: Text(
                tr('Enter the code', 'কোড লিখুন'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            const SizedBox(height: 8),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 70),
              child: Text(
                tr('Demo code sent to ${widget.phone}',
                    '${widget.phone}-এ ডেমো কোড পাঠানো হয়েছে'),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            Center(child: StatusChip(label: tr('Demo', 'ডেমো'))),
            const SizedBox(height: 12),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 130),
              child: Panel(
                child: Text(tr(
                  'Any code works in this demo. No SMS is sent.',
                  'এই ডেমোতে যেকোনো কোড কাজ করবে। কোনো এসএমএস পাঠানো হয় না।',
                )),
              ),
            ),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 190),
              child: TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontSize: 24,
                  letterSpacing: 8,
                ),
                decoration: _firstRunInput(
                  context,
                  tr('6-digit code', '৬ সংখ্যার কোড'),
                ),
              ),
            ),
            TextButton(
              onPressed: secondsRemaining == 0
                  ? () {
                      _startCountdown();
                      note(
                        context,
                        tr('Demo code resent.', 'ডেমো কোড আবার পাঠানো হয়েছে।'),
                      );
                    }
                  : null,
              child: Text(
                secondsRemaining == 0
                    ? tr('Resend code', 'কোড আবার পাঠান')
                    : tr(
                        'Resend in $secondsRemaining s',
                        '$secondsRemaining সেকেন্ড পরে আবার পাঠান',
                      ),
              ),
            ),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 240),
              child: _PressFeedback(
                child: MainButton(
                  tr('Verify', 'যাচাই করুন'),
                  () => go(context, RoleChoiceScreen(name: widget.name)),
                ),
              ),
            ),
            _PressFeedback(
              child: SideButton(
                tr('Change number', 'নম্বর বদলান'),
                () => Navigator.of(context).maybePop(),
              ),
            ),
          ],
        ),
      );
}

enum _FirstRunRole { blood, donor, hospital }

class RoleChoiceScreen extends StatefulWidget {
  const RoleChoiceScreen({super.key, required this.name});

  final String name;

  @override
  State<RoleChoiceScreen> createState() => _RoleChoiceScreenState();
}

class _RoleChoiceScreenState extends State<RoleChoiceScreen> {
  _FirstRunRole role = _FirstRunRole.blood;

  @override
  Widget build(BuildContext context) {
    final options = [
      (
        _FirstRunRole.blood,
        tr('I need blood', 'আমার রক্ত দরকার'),
        Icons.bloodtype_outlined,
        tr('Request blood or browse the feed.',
            'রক্তের অনুরোধ করুন বা ফিড দেখুন।'),
      ),
      (
        _FirstRunRole.donor,
        tr('I want to donate', 'আমি রক্ত দিতে চাই'),
        Icons.volunteer_activism_outlined,
        tr('Set up a donor profile.', 'দাতার প্রোফাইল তৈরি করুন।'),
      ),
      (
        _FirstRunRole.hospital,
        tr('Hospital or blood bank', 'হাসপাতাল বা ব্লাড ব্যাংক'),
        Icons.local_hospital_outlined,
        tr('Needs verification', 'যাচাই প্রয়োজন'),
      ),
    ];
    return _FirstRunScaffold(
      onSkip: () => _skipToHome(context, widget.name),
      onBack: () => Navigator.of(context).maybePop(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          _StaggeredEntrance(
            child: Text(
              tr('How can we help?', 'আমরা কীভাবে সাহায্য করতে পারি?'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          const SizedBox(height: 12),
          for (var index = 0; index < options.length; index++)
            _StaggeredEntrance(
              delay: Duration(milliseconds: 70 + index * 65),
              child: Panel(
                child: ListTile(
                  selected: role == options[index].$1,
                  onTap: () => setState(() => role = options[index].$1),
                  leading: Icon(
                    role == options[index].$1
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: role == options[index].$1
                        ? ShohayColors.crimson
                        : Theme.of(context).colorScheme.onSurface,
                  ),
                  title: Text(options[index].$2),
                  subtitle: Text(options[index].$4),
                  trailing: Icon(options[index].$3),
                ),
              ),
            ),
          _StaggeredEntrance(
            delay: const Duration(milliseconds: 260),
            child: _PressFeedback(
              child: MainButton(
                tr('Continue', 'চালিয়ে যান'),
                () => go(
                  context,
                  PermissionsScreen(name: widget.name, role: role),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({
    super.key,
    required this.name,
    required this.role,
  });

  final String name;
  final _FirstRunRole role;

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  bool locationEnabled = false;
  bool notificationsEnabled = false;
  bool agreed = false;
  String areaEnglish = 'Dhanmondi, Dhaka';

  Future<void> _chooseArea() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('Choose an area', 'এলাকা বেছে নিন')),
        children: [
          for (final option in [
            ('Dhanmondi, Dhaka', 'ধানমন্ডি, ঢাকা'),
            ('Mirpur, Dhaka', 'মিরপুর, ঢাকা'),
            ('Uttara, Dhaka', 'উত্তরা, ঢাকা'),
            ('Gulshan, Dhaka', 'গুলশান, ঢাকা'),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option.$1),
              child: Text(tr(option.$1, option.$2)),
            ),
        ],
      ),
    );
    if (selected != null && mounted) {
      setState(() => areaEnglish = selected);
    }
  }

  void _continue() {
    final Widget destination = switch (widget.role) {
      _FirstRunRole.blood => HomeShell(name: widget.name),
      _FirstRunRole.donor => DonorProfileSetupScreen(name: widget.name),
      _FirstRunRole.hospital =>
        HospitalRegistrationScreen(contactName: widget.name),
    };
    if (widget.role != _FirstRunRole.hospital)
      _startProfileSession(widget.name);
    Navigator.of(context).pushAndRemoveUntil(
      _route(context, destination),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) => _FirstRunScaffold(
        onSkip: () => _skipToHome(context, widget.name),
        onBack: () => Navigator.of(context).maybePop(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            _StaggeredEntrance(
              child: Text(
                tr('Two quick permissions', 'দুটি প্রয়োজনীয় অনুমতি'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 80),
              child: Panel(
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: locationEnabled,
                      onChanged: (value) =>
                          setState(() => locationEnabled = value),
                      title: Text(tr('Location', 'অবস্থান')),
                      subtitle: Text(tr(
                        'Demo preference only; no device permission is requested.',
                        'শুধু ডেমো পছন্দ; ডিভাইসের অনুমতি চাওয়া হয় না।',
                      )),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: notificationsEnabled,
                      onChanged: (value) =>
                          setState(() => notificationsEnabled = value),
                      title: Text(tr('Notifications', 'বিজ্ঞপ্তি')),
                      subtitle: Text(tr(
                        'Demo preference only; no notification is sent.',
                        'শুধু ডেমো পছন্দ; কোনো বিজ্ঞপ্তি পাঠানো হয় না।',
                      )),
                    ),
                  ],
                ),
              ),
            ),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 150),
              child: Panel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.place_outlined),
                  title:
                      Text(tr('Choose area manually', 'নিজে এলাকা বেছে নিন')),
                  subtitle: Text(
                    '${tr(areaEnglish, _bengaliArea(areaEnglish))} · '
                    '${tr('sample', 'নমুনা')}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _chooseArea,
                ),
              ),
            ),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 210),
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: agreed,
                onChanged: (value) => setState(() => agreed = value ?? false),
                title: Text(tr('I agree', 'আমি সম্মত')),
                activeColor: ShohayColors.crimson,
              ),
            ),
            _StaggeredEntrance(
              delay: const Duration(milliseconds: 260),
              child: _PressFeedback(
                child: MainButton(
                  tr('Allow and continue', 'অনুমতি দিয়ে চালিয়ে যান'),
                  _continue,
                  enabled: agreed,
                ),
              ),
            ),
          ],
        ),
      );
}

void _skipToHome(BuildContext context, String name) {
  _startProfileSession(name);
  Navigator.of(context).pushAndRemoveUntil(
    _route(context, HomeShell(name: name)),
    (route) => false,
  );
}

class _LoginArt extends CustomPainter {
  const _LoginArt(this.night);
  final bool night;
  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.save();
    canvas.clipRect(area);
    canvas.drawRect(
      area,
      Paint()
        ..shader = RadialGradient(
          radius: 1.1,
          colors: night
              ? const [Color(0xff110407), Color(0xff270509)]
              : const [Color(0xfffffafa), Color(0xfffadbe2)],
        ).createShader(area),
    );
    // Scale sideways only. The footer waves stay in the reserved 48px band.
    canvas.scale(size.width / 360, 1);
    final h = size.height;
    void ribbon(Path path, bool bright) {
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: bright
                ? const [
                    Color(0xffff4758),
                    Color(0xffbd0014),
                    Color(0xffff3448),
                    Color(0xff900011),
                  ]
                : [
                    const Color(0xffbc0013),
                    night ? const Color(0xff380005) : const Color(0xff79000b),
                    const Color(0xffeb152c),
                  ],
          ).createShader(path.getBounds()),
      );
    }

    ribbon(
      Path()
        ..moveTo(0, 104)
        ..cubicTo(67, 85, 36, 23, 153, 0)
        ..lineTo(0, 0)
        ..close(),
      true,
    );
    ribbon(
      Path()
        ..moveTo(0, 64)
        ..cubicTo(55, 56, 70, 16, 121, 0)
        ..lineTo(0, 0)
        ..close(),
      false,
    );
    ribbon(
      Path()
        ..moveTo(0, 37)
        ..quadraticBezierTo(48, 31, 58, 0)
        ..lineTo(0, 0)
        ..close(),
      true,
    );
    ribbon(
      Path()
        ..moveTo(0, h - 47)
        ..cubicTo(122, h + 38, 272, h - 37, 360, h - 46)
        ..lineTo(360, h)
        ..lineTo(0, h)
        ..close(),
      true,
    );
    ribbon(
      Path()
        ..moveTo(0, h - 37)
        ..cubicTo(203, h + 58, 264, h - 49, 360, h - 22)
        ..lineTo(360, h)
        ..lineTo(0, h)
        ..close(),
      false,
    );

    void cell(double x, double y, double r, double angle) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.scale(1, .62);
      final disc = Rect.fromCircle(center: Offset.zero, radius: r);
      canvas.drawOval(
        disc,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-.08, -.23),
            radius: .62,
            stops: [0, .36, .54, .68, .86, 1],
            colors: [
              Color(0xff920010),
              Color(0xffae071c),
              Color(0xffea253a),
              Color(0xffff6170),
              Color(0xffc5041c),
              Color(0xff850010),
            ],
          ).createShader(disc),
      );
      canvas.drawOval(
        disc,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0x88ffc3ce), Color(0x00f91428), Color(0x77960010)],
          ).createShader(disc),
      );
      canvas.restore();
    }

    // Keep the central 82% free around all form labels.
    cell(79, 47, 10, .56);
    cell(13, 160, 19, -.74);
    cell(343, 189, 14, .64);
    cell(9, h * .40, 7, -.42);
    cell(358, h * .53, 20, -.7);
    cell(14, h * .72, 12, .71);
    cell(352, h * .82, 22, -.76);
    cell(27, h - 16, 17, .52);
    cell(299, h - 13, 8, -.52);
    final drop = Path()
      ..moveTo(180, h - 43)
      ..cubicTo(178, h - 37, 172, h - 32, 173, h - 28)
      ..cubicTo(174, h - 19, 186, h - 19, 187, h - 28)
      ..cubicTo(188, h - 32, 182, h - 37, 180, h - 43)
      ..close();
    ribbon(drop, true);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LoginArt oldDelegate) => oldDelegate.night != night;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.name});
  final String name;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  bool hasUnreadAlerts = true;
  String feedGroupFilter = 'All';
  String feedUrgencyFilter = 'All';
  String feedAreaFilter = 'All';
  String feedPeriodFilter = 'Any time';

  @override
  void initState() {
    super.initState();
    donorProfile.value ??= DonorProfile.sample(widget.name);
  }

  Future<void> _openFeedFilters(BuildContext context) async {
    var group = feedGroupFilter;
    var urgency = feedUrgencyFilter;
    var area = feedAreaFilter;
    var period = feedPeriodFilter;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, updateSheet) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('Filter requests', 'অনুরোধ ফিল্টার করুন'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(tr('Blood group', 'রক্তের গ্রুপ')),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final option in ['All', ...groups])
                      ChoiceChip(
                        label:
                            Text(tr(option, option == 'All' ? 'সব' : option)),
                        selected: group == option,
                        onSelected: (_) => updateSheet(() => group = option),
                      ),
                  ],
                ),
                Text(tr('Urgency', 'জরুরিতা')),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final option in [
                      'All',
                      'Emergency',
                      '24 hours',
                      'Schedule',
                    ])
                      ChoiceChip(
                        label: Text(
                          option == 'All'
                              ? tr('All', 'সব')
                              : tr(option, _requestUrgencyBengali(option)),
                        ),
                        selected: urgency == option,
                        onSelected: (_) => updateSheet(() => urgency = option),
                      ),
                  ],
                ),
                Text(tr('Area', 'এলাকা')),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final option in [
                      'All',
                      'Dhanmondi',
                      'Mirpur',
                      'Uttara',
                    ])
                      ChoiceChip(
                        label: Text(
                          option == 'All'
                              ? tr('All', 'সব')
                              : tr(
                                  '$option, Dhaka',
                                  _donorAreaName('$option, Dhaka'),
                                ),
                        ),
                        selected: area == option,
                        onSelected: (_) => updateSheet(() => area = option),
                      ),
                  ],
                ),
                Text(tr('Time', 'সময়')),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final option in ['Any time', 'Today'])
                      ChoiceChip(
                        label: Text(tr(
                          option,
                          option == 'Today' ? 'আজ' : 'যেকোনো সময়',
                        )),
                        selected: period == option,
                        onSelected: (_) => updateSheet(() => period = option),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                MainButton(
                  tr('Apply filters', 'ফিল্টার প্রয়োগ করুন'),
                  () {
                    setState(() {
                      feedGroupFilter = group;
                      feedUrgencyFilter = urgency;
                      feedAreaFilter = area;
                      feedPeriodFilter = period;
                    });
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget home(BuildContext context) =>
      ValueListenableBuilder<BloodRequestPost?>(
        valueListenable: activeBloodRequest,
        builder: (context, request, _) => ListView(
          padding:
              EdgeInsets.fromLTRB(20, 16, 20, _NavLayout.bottomInset(context)),
          children: [
            Text(
              tr('Need blood?', 'রক্ত দরকার?'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(tr(
              'Tap once. We alert nearby donors.',
              'একবার চাপুন। কাছের দাতাদের জানানো হবে।',
            )),
            const SizedBox(height: 18),
            MainButton(
              tr('Request blood', 'রক্তের অনুরোধ করুন'),
              () => go(context, RequestScreen(requester: widget.name)),
            ),
            Panel(
              child: request == null
                  ? Row(
                      children: [
                        const Icon(Icons.receipt_long_outlined),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '${tr('Your active request', 'আপনার চলমান অনুরোধ')}\n'
                            '${tr('No active requests.', 'কোনো চলমান অনুরোধ নেই।')}',
                          ),
                        ),
                      ],
                    )
                  : ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.bloodtype_outlined),
                      title: Text(
                        '${request.group} · ${request.units} '
                        '${tr('unit(s)', 'ব্যাগ')}',
                      ),
                      subtitle: Text(
                        '${request.hospital}\n'
                        '${tr('Demo: finding donors', 'ডেমো: দাতা খোঁজা হচ্ছে')}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => go(
                        context,
                        SearchingScreen(request.group, request: request),
                      ),
                    ),
            ),
            SideButton(
              tr('Become a donor', 'রক্তদাতা হোন'),
              () => go(context, const EligibilityScreen()),
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Your impact (sample)', 'আপনার অবদান (নমুনা)'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    runSpacing: 10,
                    children: [
                      _HomeStat(
                        label: tr('Donations', 'রক্তদান'),
                        value: donorDonationHistory.value.length.toString(),
                      ),
                      _HomeStat(
                        label: tr('Lives helped', 'সহায়তা'),
                        value:
                            (donorDonationHistory.value.length * 3).toString(),
                      ),
                      _HomeStat(
                        label: tr('Days until eligible', 'যোগ্য হতে দিন'),
                        value: donorProfile.value?.lastDonationAt == null
                            ? tr('Ready', 'প্রস্তুত')
                            : (90 -
                                    DateTime.now()
                                        .difference(
                                            donorProfile.value!.lastDonationAt!)
                                        .inDays)
                                .clamp(0, 90)
                                .toString(),
                      ),
                      if (donorProfile.value?.lastDonationAt == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            tr(
                              'Record a donation to start the countdown',
                              'কাউন্টডাউন শুরু করতে একটি রক্তদান রেকর্ড করুন',
                            ),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(tr(
                    '90-day eligibility progress · estimate',
                    '৯০ দিনের যোগ্যতার অগ্রগতি · আনুমানিক',
                  )),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: donorProfile.value?.lastDonationAt == null
                        ? 0
                        : (DateTime.now()
                                    .difference(
                                        donorProfile.value!.lastDonationAt!)
                                    .inDays /
                                90)
                            .clamp(0.0, 1.0),
                    color: ShohayColors.crimson,
                    backgroundColor: ShohayColors.crimson.withAlpha(35),
                  ),
                  Text(tr(
                    'Sample estimate only; medical staff decide eligibility.',
                    'শুধু নমুনা অনুমান; যোগ্যতা চিকিৎসাকর্মী নির্ধারণ করবেন।',
                  )),
                ],
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    tr('Recent requests', 'সাম্প্রতিক অনুরোধ'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => tab = 1),
                  child: Text(tr('See all', 'সব দেখুন')),
                ),
              ],
            ),
            for (final recent in bloodRequestFeed.value.take(2))
              Panel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: BloodGroupChip(
                    group: recent.group,
                    selected: false,
                    onSelected: (_) {},
                  ),
                  title: Text('${recent.group} · ${recent.hospital}'),
                  subtitle: Text(
                    '${recent.units} ${tr('unit(s)', 'ব্যাগ')} · ${postTime(recent.createdAt)}',
                  ),
                  onTap: () => go(
                    context,
                    RespondScreen(request: recent),
                  ),
                ),
              ),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: 8,
              runSpacing: 4,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.search, size: 18),
                  label: Text(tr('Search', 'খুঁজুন')),
                  onPressed: () => go(context, const SearchScreen()),
                ),
                ActionChip(
                  avatar: const Icon(Icons.local_hospital_outlined, size: 18),
                  label: Text(tr('Hospitals', 'হাসপাতাল')),
                  onPressed: () => go(context, const HospitalScreen()),
                ),
                ActionChip(
                  avatar: const Icon(Icons.event_outlined, size: 18),
                  label: Text(tr('Camps', 'ক্যাম্প')),
                  onPressed: () => go(context, const CampsEventsScreen()),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              tr('Blood is donated, never bought or sold.',
                  'রক্ত দান করা হয়, কেনাবেচা নয়।'),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );

  Widget feed(BuildContext context) =>
      ValueListenableBuilder<List<BloodRequestPost>>(
        valueListenable: bloodRequestFeed,
        builder: (context, posts, _) => ListView(
          padding:
              EdgeInsets.fromLTRB(20, 20, 20, _NavLayout.bottomInset(context)),
          children: [
            Text(
              tr('Blood request feed', 'রক্তের অনুরোধ ফিড'),
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(color: ink, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(tr(
              'Demo feed only. Requests stay on this device until the app closes.',
              'শুধু ডেমো ফিড। অ্যাপ বন্ধ হলে অনুরোধগুলো মুছে যাবে।',
            )),
            const SizedBox(height: 14),
            MainButton(
              tr('What do you need? · Post a request',
                  'আপনার কী প্রয়োজন? · অনুরোধ পোস্ট করুন'),
              () => go(context, RequestScreen(requester: widget.name)),
            ),
            OutlinedButton.icon(
              onPressed: () => _openFeedFilters(context),
              icon: const Icon(Icons.filter_list),
              label: Text(tr('Filter requests', 'অনুরোধ ফিল্টার করুন')),
            ),
            for (final post in posts.where((post) {
              final matchesGroup =
                  feedGroupFilter == 'All' || post.group == feedGroupFilter;
              final matchesUrgency = feedUrgencyFilter == 'All' ||
                  post.urgency == feedUrgencyFilter;
              final matchesArea = feedAreaFilter == 'All' ||
                  (post.location ?? '').toLowerCase().contains(
                        feedAreaFilter.toLowerCase(),
                      );
              final matchesPeriod = feedPeriodFilter != 'Today' ||
                  DateTime.now().difference(post.createdAt).inDays == 0;
              return matchesGroup &&
                  matchesUrgency &&
                  matchesArea &&
                  matchesPeriod;
            }))
              BloodRequestCard(
                key: ValueKey(post.id),
                post: post,
                onRespond: () => go(context, RespondScreen(request: post)),
              ),
            if (posts.isEmpty)
              Panel(
                child: Text(tr(
                  'No requests yet. Be the first to post.',
                  'এখনো কোনো অনুরোধ নেই। প্রথম অনুরোধটি পোস্ট করুন।',
                )),
              )
            else if (!posts.any((post) =>
                (feedGroupFilter == 'All' || post.group == feedGroupFilter) &&
                (feedUrgencyFilter == 'All' ||
                    post.urgency == feedUrgencyFilter) &&
                (feedAreaFilter == 'All' ||
                    (post.location ?? '').toLowerCase().contains(
                          feedAreaFilter.toLowerCase(),
                        )) &&
                (feedPeriodFilter != 'Today' ||
                    DateTime.now().difference(post.createdAt).inDays == 0)))
              Panel(
                child: Text(tr(
                  'No requests match these filters.',
                  'এই ফিল্টারে কোনো অনুরোধ নেই।',
                )),
              ),
          ],
        ),
      );

  Widget sos(BuildContext context) => SosBroadcastPanel(
        requester: widget.name,
        onSent: (request) => go(
          context,
          SearchingScreen(request.group, request: request),
        ),
      );

  Widget alerts() => ValueListenableBuilder<bool>(
        valueListenable: sampleAlertsEnabled,
        builder: (context, enabled, _) {
          Widget alert({
            required IconData icon,
            required String title,
            required String subtitle,
            required VoidCallback onTap,
          }) =>
              Panel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon),
                  title: Text(title),
                  subtitle: Text(subtitle),
                  trailing: StatusChip(label: tr('Sample', 'নমুনা')),
                  onTap: () {
                    setState(() => hasUnreadAlerts = false);
                    onTap();
                  },
                ),
              );

          final sampleRequest = bloodRequestFeed.value.first;
          return ListView(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, _NavLayout.bottomInset(context)),
            children: [
              Text(
                tr('Notifications', 'বিজ্ঞপ্তি'),
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(color: ink, fontWeight: FontWeight.bold),
              ),
              if (!enabled)
                Panel(
                  child: Text(tr(
                    'Sample alerts are turned off. Enable them in Settings to preview notifications.',
                    'নমুনা বিজ্ঞপ্তি বন্ধ আছে। প্রিভিউ দেখতে সেটিংসে চালু করুন।',
                  )),
                )
              else ...[
                alert(
                  icon: Icons.bloodtype_outlined,
                  title: tr('Emergency: B+ near you',
                      'জরুরি: কাছাকাছি B+ রক্ত দরকার'),
                  subtitle: tr('Dhanmondi, Dhaka · 2 km (sample)',
                      'ধানমন্ডি, ঢাকা · ২ কিমি (নমুনা)'),
                  onTap: () => go(
                    context,
                    RespondScreen(request: sampleRequest),
                  ),
                ),
                alert(
                  icon: Icons.volunteer_activism_outlined,
                  title: tr('Donor A accepted', 'দাতা A রাজি হয়েছেন'),
                  subtitle: tr('Tap to see the contact preview.',
                      'যোগাযোগের প্রিভিউ দেখতে চাপ দিন।'),
                  onTap: () => go(
                    context,
                    AcceptedScreen(request: sampleRequest),
                  ),
                ),
                alert(
                  icon: Icons.task_alt_outlined,
                  title: tr('Request fulfilled', 'অনুরোধ পূরণ হয়েছে'),
                  subtitle: tr('Thank your donors.', 'দাতাদের ধন্যবাদ জানান।'),
                  onTap: () => go(
                    context,
                    FulfilledScreen(request: sampleRequest),
                  ),
                ),
                alert(
                  icon: Icons.health_and_safety_outlined,
                  title: tr('Donation reminder', 'রক্তদানের স্মরণিকা'),
                  subtitle: tr('Check your eligibility before donating.',
                      'রক্তদানের আগে যোগ্যতা যাচাই করুন।'),
                  onTap: () => go(context, const EligibilityScreen()),
                ),
                alert(
                  icon: Icons.favorite_border,
                  title: tr('Thank you for donating', 'রক্তদানের জন্য ধন্যবাদ'),
                  subtitle: tr('View your sample donation history.',
                      'নমুনা রক্তদানের ইতিহাস দেখুন।'),
                  onTap: () => go(
                    context,
                    DonorHistoryScreen(name: widget.name),
                  ),
                ),
                alert(
                  icon: Icons.event_outlined,
                  title: tr('Donation camp nearby', 'কাছাকাছি রক্তদান ক্যাম্প'),
                  subtitle: tr(
                    'Uttara, Dhaka · Friday (sample)',
                    'উত্তরা, ঢাকা · শুক্রবার (নমুনা)',
                  ),
                  onTap: () => go(context, const CampsEventsScreen()),
                ),
                alert(
                  icon: Icons.health_and_safety_outlined,
                  title: tr('You may donate again soon',
                      'শিগগির আবার রক্ত দিতে পারেন'),
                  subtitle: tr(
                    'Check with medical staff before donating (sample).',
                    'রক্তদানের আগে চিকিৎসাকর্মীর সঙ্গে কথা বলুন (নমুনা)।',
                  ),
                  onTap: () => go(context, const EligibilityScreen()),
                ),
              ],
              SideButton(
                tr('Notification settings', 'বিজ্ঞপ্তির সেটিংস'),
                () => go(context, const SettingsScreen()),
              ),
              Text(tr(
                'Sample alerts only. No push notifications are sent.',
                'শুধু নমুনা বিজ্ঞপ্তি। কোনো পুশ বিজ্ঞপ্তি পাঠানো হয় না।',
              )),
            ],
          );
        },
      );

  void openCatalogEntry(ScreenCatalogEntry entry) {
    switch (entry.number) {
      case 1:
        go(context, const SplashScreen());
      case 2:
        go(context, LanguageScreen(name: widget.name));
      case 3:
        go(context, OnboardingScreen(name: widget.name));
      case 4:
        go(context, PhoneNumberScreen(name: widget.name));
      case 5:
        go(
          context,
          OtpScreen(name: widget.name, phone: '+880 1712345678'),
        );
      case 6:
        go(context, RoleChoiceScreen(name: widget.name));
      case 7:
        go(
          context,
          PermissionsScreen(name: widget.name, role: _FirstRunRole.blood),
        );
      case 8:
        Navigator.of(context).pop();
        setState(() => tab = 0);
      case 9:
        go(context, RequestScreen(requester: widget.name));
      case 10:
        go(
          context,
          ReviewScreen(
            'B+',
            1,
            'City General Hospital',
            requester: widget.name,
            location: 'Dhanmondi, Dhaka',
          ),
        );
      case 11:
        go(context, const SearchingScreen('B+'));
      case 12:
        go(
          context,
          MatchedDonorsScreen(request: bloodRequestFeed.value.first),
        );
      case 13:
        go(context, FulfilledScreen(request: bloodRequestFeed.value.first));
      case 14:
        go(context, ExpiredScreen(request: bloodRequestFeed.value.first));
      case 15:
        Navigator.of(context).pop();
        setState(() => tab = 2);
      case 16:
        Navigator.of(context).pop();
        setState(() => tab = 1);
      case 17:
        go(context, const SearchScreen());
      case 18:
        go(context, DonorProfileSetupScreen(name: widget.name));
      case 19:
        go(context, const DonorHealthQuestionsScreen());
      case 20:
        go(context, const DonorNotEligibleScreen());
      case 21:
        go(context, DonorHomeScreen(name: widget.name));
      case 22:
        go(context, RespondScreen(request: bloodRequestFeed.value.first));
      case 23:
        go(
          context,
          AcceptedScreen(
            responding: true,
            request: bloodRequestFeed.value.first,
          ),
        );
      case 24:
        go(context, const DonorThankYouScreen());
      case 25:
        go(context, DonorHistoryScreen(name: widget.name));
      case 26:
        go(context, const EligibilityScreen());
      case 28:
        go(context, const HospitalScreen());
      case 29:
        go(context, const CampsEventsScreen());
      case 30:
        go(context, const NotificationsScreen());
      case 31:
        go(context, const ChatScreen());
      case 32:
        go(context, const VoiceCallScreen());
      case 33:
        go(context, const SettingsScreen());
      case 34:
        go(context, const PrivacyScreen());
      case 35:
        go(context, const LearnScreen());
      case 36:
        go(context, const ReportScreen());
      case 37:
        go(context, HospitalRegistrationScreen(contactName: widget.name));
      case 38:
        go(context, HospitalDashboardScreen());
      case 39:
        go(context, const HospitalStockScreen());
      case 40:
        go(context, const HospitalCheckInScreen());
      case 41:
        go(context, const HospitalCampCreateScreen());
      case 42:
        go(context, const AdminDashboardScreen());
      default:
        go(context, DemoPlaceholderScreen(entry: entry));
    }
  }

  Widget more(BuildContext context) => _MoreMenu(
        active: tab == 4,
        onOpenScreen: openCatalogEntry,
        onOpenProfile: () => go(context, ProfileScreen(name: widget.name)),
        onOpenRequestHistory: () =>
            go(context, MyRequestsHistoryScreen(name: widget.name)),
        onLogOut: () => Navigator.of(context)
            .pushReplacement(_route(context, const LoginScreen())),
      );

  @override
  Widget build(BuildContext context) => Live((context) {
        final showTopBar = tab == 0 || tab == 1;
        return Background(
          child: Scaffold(
            body: Stack(fit: StackFit.expand, children: [
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    if (showTopBar)
                      _HomeTopBar(
                        name: widget.name,
                        onProfile: () =>
                            go(context, ProfileScreen(name: widget.name)),
                        onSearch: () => go(context, const SearchScreen()),
                        onAlerts: () => setState(() {
                          hasUnreadAlerts = false;
                          tab = 3;
                        }),
                      ),
                    Expanded(
                      child: IndexedStack(
                        index: tab,
                        children: [
                          home(context),
                          feed(context),
                          sos(context),
                          alerts(),
                          more(context),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Align(
                  alignment: Alignment.bottomCenter,
                  child: _LiquidNavBar(
                    selected: tab,
                    hasUnreadAlerts: hasUnreadAlerts,
                    onSelect: (index) => setState(() {
                      tab = index;
                      if (index == 3) hasUnreadAlerts = false;
                    }),
                  )),
            ]),
          ),
        );
      });
}

class SosBroadcastPanel extends StatefulWidget {
  const SosBroadcastPanel({
    super.key,
    required this.requester,
    required this.onSent,
  });

  final String requester;
  final ValueChanged<BloodRequestPost> onSent;

  @override
  State<SosBroadcastPanel> createState() => _SosBroadcastPanelState();
}

class _SosBroadcastPanelState extends State<SosBroadcastPanel>
    with SingleTickerProviderStateMixin {
  final TextEditingController phone =
      TextEditingController(text: '+880 1700000000');
  final TextEditingController noteController = TextEditingController();
  late final AnimationController burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && pending != null) {
        widget.onSent(pending!);
        pending = null;
      }
    });

  String group = 'B+';
  int radiusKm = 5;
  bool locationEnabled = true;
  bool sending = false;
  BloodRequestPost? pending;

  @override
  void dispose() {
    phone.dispose();
    noteController.dispose();
    burst.dispose();
    super.dispose();
  }

  void send() {
    if (!locationEnabled) {
      note(
        context,
        tr(
          'Enable the simulated location before sending an SOS.',
          'জরুরি বার্তা পাঠাতে নমুনা অবস্থান চালু করুন।',
        ),
      );
      return;
    }
    if (!_isValidBangladeshPhone(phone.text)) {
      note(
        context,
        tr('Enter a valid sample Bangladesh number.',
            'সঠিক নমুনা বাংলাদেশি নম্বর লিখুন।'),
      );
      return;
    }
    if (sending) return;

    final radiusEnglish = '$radiusKm km radius (sample)';
    final radiusBengali = '$radiusKm কিমি পরিসর (নমুনা)';
    final request = BloodRequestPost(
      id: 'sos-${DateTime.now().microsecondsSinceEpoch}',
      requester: widget.requester,
      group: group,
      units: 1,
      hospital: tr('Nearest hospital (sample)', 'নিকটস্থ হাসপাতাল (নমুনা)'),
      createdAt: DateTime.now(),
      urgency: 'Emergency',
      location: 'Dhanmondi, Dhaka (sample)',
      contactNumber: phone.text.trim(),
      details: noteController.text.trim().isEmpty
          ? tr('SOS · $radiusEnglish', 'জরুরি · $radiusBengali')
          : '${noteController.text.trim()} · '
              '${tr(radiusEnglish, radiusBengali)}',
    );
    pending = request;
    activeBloodRequest.value = request;
    bloodRequestFeed.value = [request, ...bloodRequestFeed.value];
    setState(() => sending = true);
    if (MediaQuery.disableAnimationsOf(context)) {
      widget.onSent(request);
      pending = null;
    } else {
      burst.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(
                20, 20, 20, _NavLayout.bottomInset(context)),
            children: [
              Text(
                tr('SOS broadcast', 'জরুরি সম্প্রচার'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Panel(
                child: Text(tr(
                  'Demo broadcast only. No emergency service is contacted.',
                  'শুধু ডেমো সম্প্রচার। কোনো জরুরি পরিষেবায় যোগাযোগ করা হয় না।',
                )),
              ),
              Text(tr('Blood group', 'রক্তের গ্রুপ')),
              GroupPicker(group, (value) => setState(() => group = value)),
              _input(
                tr('Contact number (sample)', 'যোগাযোগের নম্বর (নমুনা)'),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: _inputBorder('+880 1XXX XXX XXX'),
                ),
              ),
              _input(
                tr('Optional note', 'ঐচ্ছিক নোট'),
                TextField(
                  controller: noteController,
                  maxLines: 2,
                  decoration: _inputBorder(
                    tr('Add a short sample note', 'ছোট নমুনা নোট লিখুন'),
                  ),
                ),
              ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(tr(
                        'Attach simulated location',
                        'নমুনা অবস্থান যুক্ত করুন',
                      )),
                      value: locationEnabled,
                      onChanged: (value) =>
                          setState(() => locationEnabled = value),
                    ),
                    if (locationEnabled)
                      StatusChip(
                        label: tr(
                          'Dhanmondi, Dhaka · GPS sample',
                          'ধানমন্ডি, ঢাকা · জিপিএস নমুনা',
                        ),
                      )
                    else
                      Text(
                        tr(
                          'Enable the sample location to send an SOS.',
                          'জরুরি বার্তা পাঠাতে নমুনা অবস্থান চালু করুন।',
                        ),
                      ),
                  ],
                ),
              ),
              Text(tr('Alert radius', 'সতর্কতার পরিসর')),
              Wrap(
                spacing: 8,
                children: [
                  for (final value in [5, 10, 20])
                    ChoiceChip(
                      label: Text('$value km'),
                      selected: radiusKm == value,
                      onSelected: (_) => setState(() => radiusKm = value),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: _Breathing(
                  child: SizedBox(
                    width: 166,
                    height: 166,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: red,
                        foregroundColor: Colors.white,
                        shape: const CircleBorder(),
                      ),
                      onPressed: send,
                      child: Text(
                        tr('SEND SOS', 'জরুরি পাঠান'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tr(
                  'Everything here is simulated. No calls, messages or GPS requests are made.',
                  'এখানে সবকিছু অনুকরণ করা হয়। কোনো কল, বার্তা বা জিপিএস অনুরোধ করা হয় না।',
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          if (sending && burst.isAnimating)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: burst,
                  builder: (context, _) => RepaintBoundary(
                    child: CustomPaint(
                      painter: _SosBurstPainter(progress: burst.value),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
}

class _SosBurstPainter extends CustomPainter {
  const _SosBurstPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .68);
    for (var index = 0; index < 40; index++) {
      final angle = math.pi * 2 * index / 40;
      final travel = 34 + progress * (112 + (index % 7) * 12);
      final offset = Offset(
        math.cos(angle) * travel,
        math.sin(angle) * travel + progress * progress * 48,
      );
      final paint = Paint()
        ..color = ShohayColors.crimson.withAlpha(
          ((1 - progress) * 220).round().clamp(0, 255),
        );
      final radius = 4.0 + index % 7;
      canvas.drawCircle(center + offset, radius * (1 - progress * .45), paint);
    }
  }

  @override
  bool shouldRepaint(_SosBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.name,
    required this.onProfile,
    required this.onSearch,
    required this.onAlerts,
  });

  final String name;
  final VoidCallback onProfile;
  final VoidCallback onSearch;
  final VoidCallback onAlerts;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<DonorProfile?>(
      valueListenable: donorProfile,
      builder: (context, stored, _) {
        final profile = stored ?? DonorProfile.sample(name);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: tr('Open profile', 'প্রোফাইল খুলুন'),
                child: InkWell(
                  onTap: onProfile,
                  customBorder: const CircleBorder(),
                  child: _ProfileAvatar(
                      name: profile.name, photo: profile.photo, size: 40),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr('Hello, ${profile.name}', 'স্বাগতম, ${profile.name}'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(color: ink, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: tr('Search donors', 'দাতা খুঁজুন'),
                onPressed: onSearch,
                icon: const Icon(Icons.search),
              ),
              IconButton(
                tooltip: tr('Open alerts', 'সতর্কতা খুলুন'),
                onPressed: onAlerts,
                icon: const Icon(Icons.notifications_outlined),
              ),
            ],
          ),
        );
      });
}

class _MoreAction {
  const _MoreAction(this.english, this.bengali, this.icon, [this.screenNumber]);

  final String english;
  final String bengali;
  final IconData icon;
  final int? screenNumber;
}

class _MoreSection {
  const _MoreSection(this.english, this.bengali, this.actions);

  final String english;
  final String bengali;
  final List<_MoreAction> actions;
}

const _moreSections = [
  _MoreSection('Blood requests', 'রক্তের অনুরোধ', [
    _MoreAction('New request', 'নতুন অনুরোধ', Icons.add_circle_outline, 9),
    _MoreAction('My active request', 'আমার চলমান অনুরোধ', Icons.radar, 11),
    _MoreAction('Matched donors', 'মিলে যাওয়া দাতা', Icons.people_outline, 12),
    _MoreAction('Request feed', 'অনুরোধ ফিড', Icons.dynamic_feed_outlined, 16),
    _MoreAction('Search', 'খুঁজুন', Icons.search, 17),
  ]),
  _MoreSection('Donor tools', 'দাতার টুলস', [
    _MoreAction('Donor home', 'দাতার হোম', Icons.bloodtype_outlined, 21),
    _MoreAction(
      'Donor profile',
      'দাতা প্রোফাইল',
      Icons.person_outline,
      18,
    ),
    _MoreAction(
      'Eligibility check',
      'যোগ্যতা যাচাই',
      Icons.health_and_safety_outlined,
      26,
    ),
    _MoreAction(
      'Health questions',
      'স্বাস্থ্যবিষয়ক প্রশ্ন',
      Icons.fact_check_outlined,
      19,
    ),
    _MoreAction(
      'My donations and certificate',
      'আমার রক্তদান ও সনদ',
      Icons.workspace_premium_outlined,
      25,
    ),
    _MoreAction('Hospitals', 'হাসপাতাল', Icons.local_hospital_outlined, 28),
    _MoreAction(
        'Other Donation', 'অন্যান্য দান', Icons.volunteer_activism_outlined),
  ]),
  _MoreSection('Hospital portal', 'হাসপাতাল পোর্টাল', [
    _MoreAction(
      'Register hospital',
      'হাসপাতাল নিবন্ধন',
      Icons.app_registration_outlined,
      37,
    ),
    _MoreAction(
      'Hospital dashboard',
      'হাসপাতাল ড্যাশবোর্ড',
      Icons.dashboard_outlined,
      38,
    ),
    _MoreAction(
      'Update sample stock',
      'নমুনা মজুত হালনাগাদ',
      Icons.inventory_2_outlined,
      39,
    ),
    _MoreAction(
      'Donor check-in',
      'দাতা চেক-ইন',
      Icons.how_to_reg_outlined,
      40,
    ),
    _MoreAction(
      'Create a camp',
      'ক্যাম্প তৈরি',
      Icons.event_available_outlined,
      41,
    ),
  ]),
  _MoreSection('Community', 'কমিউনিটি', [
    _MoreAction('Donation camps', 'রক্তদান ক্যাম্প', Icons.event_outlined, 29),
    _MoreAction('Notifications', 'বিজ্ঞপ্তি', Icons.notifications_outlined, 30),
    _MoreAction('Chats', 'চ্যাট', Icons.chat_bubble_outline, 31),
    _MoreAction('Voice call', 'ভয়েস কল', Icons.call_outlined, 32),
    _MoreAction('Learn', 'জানুন', Icons.menu_book_outlined, 35),
    _MoreAction('Report a problem', 'সমস্যা জানান', Icons.flag_outlined, 36),
  ]),
  _MoreSection('Account and help', 'অ্যাকাউন্ট ও সহায়তা', [
    _MoreAction('Donation history', 'রক্তদানের ইতিহাস', Icons.history, 25),
    _MoreAction('Settings', 'সেটিংস', Icons.settings_outlined, 33),
    _MoreAction('Privacy', 'গোপনীয়তা', Icons.shield_outlined, 34),
  ]),
  _MoreSection('Admin demo', 'অ্যাডমিন ডেমো', [
    _MoreAction(
      'Admin dashboard preview',
      'অ্যাডমিন ড্যাশবোর্ড প্রিভিউ',
      Icons.admin_panel_settings_outlined,
      42,
    ),
  ]),
];

String _sampleRequesterName(String value) => tr(
    value,
    switch (value) {
      'Rahim Uddin' => 'রহিম উদ্দিন',
      'Nusrat Jahan' => 'নুসরাত জাহান',
      'Tanvir Ahmed' => 'তানভীর আহমেদ',
      'Sadia Islam' => 'সাদিয়া ইসলাম',
      'Mehedi Hasan' => 'মেহেদী হাসান',
      'Farhana Akter' => 'ফারহানা আক্তার',
      _ => value,
    });

class _MoreMenu extends StatefulWidget {
  const _MoreMenu({
    required this.active,
    required this.onOpenScreen,
    required this.onOpenProfile,
    required this.onOpenRequestHistory,
    required this.onLogOut,
  });

  final bool active;
  final ValueChanged<ScreenCatalogEntry> onOpenScreen;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenRequestHistory;
  final VoidCallback onLogOut;

  @override
  State<_MoreMenu> createState() => _MoreMenuState();
}

class _MoreMenuState extends State<_MoreMenu>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didUpdateWidget(covariant _MoreMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.active && widget.active) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _entrance.value = 1;
      } else {
        _entrance.forward(from: 0);
      }
    }
    if (oldWidget.active && !widget.active) {
      _entrance.stop();
      _entrance.value = 0;
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding:
            EdgeInsets.fromLTRB(18, 14, 18, _NavLayout.bottomInset(context)),
        children: [
          Text(
            tr('More', 'আরও'),
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(color: ink, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          for (var sectionIndex = 0;
              sectionIndex < _moreSections.length;
              sectionIndex++)
            _animatedSection(context, sectionIndex),
          _animatedSection(
            context,
            _moreSections.length,
            child: Column(
              children: [
                Panel(
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(tr('Dark mode', 'ডার্ক মোড')),
                        value: darkMode.value,
                        onChanged: (value) => darkMode.value = value,
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(tr('বাংলা', 'বাংলা')),
                        value: bangla.value,
                        onChanged: (value) => bangla.value = value,
                      ),
                    ],
                  ),
                ),
                SideButton(
                  tr('My request history', 'আমার অনুরোধের ইতিহাস'),
                  widget.onOpenRequestHistory,
                ),
                SideButton(
                  tr('Profile', 'প্রোফাইল'),
                  widget.onOpenProfile,
                ),
                SideButton(
                  tr('Log out', 'লগ আউট'),
                  widget.onLogOut,
                ),
              ],
            ),
          ),
        ],
      );

  Widget _animatedSection(
    BuildContext context,
    int index, {
    Widget? child,
  }) {
    final start = (index * 0.1).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
    final progress = CurvedAnimation(
      parent: _entrance,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    final content = child ??
        _MoreSectionCard(
          section: _moreSections[index],
          onOpen: (screen) => widget.onOpenScreen(
            screenCatalog.firstWhere((entry) => entry.number == screen),
          ),
        );
    return FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.12),
          end: Offset.zero,
        ).animate(progress),
        child: content,
      ),
    );
  }
}

class _MoreSectionCard extends StatelessWidget {
  const _MoreSectionCard({required this.section, required this.onOpen});

  final _MoreSection section;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) => Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                tr(section.english, section.bengali),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            for (final action in section.actions)
              Opacity(
                  opacity: action.screenNumber == null ? .6 : 1,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(action.icon),
                    title: Text(tr(action.english, action.bengali)),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (action.screenNumber == null)
                        StatusChip(label: tr('Coming soon', 'শীঘ্রই আসছে')),
                      const Icon(Icons.chevron_right),
                    ]),
                    onTap: () {
                      final screen = action.screenNumber;
                      if (screen != null) {
                        onOpen(screen);
                      } else {
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(
                              duration: const Duration(seconds: 2),
                              content: Text(tr('Coming soon', 'শীঘ্রই আসছে'))));
                      }
                    },
                  )),
          ],
        ),
      );
}

class DemoPlaceholderScreen extends StatelessWidget {
  const DemoPlaceholderScreen({super.key, required this.entry});

  final ScreenCatalogEntry entry;

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: '${entry.number.toString().padLeft(2, '0')} · '
              '${tr(entry.english, entry.bengali)}',
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(label: tr('Demo preview', 'ডেমো প্রিভিউ')),
                  const SizedBox(height: 12),
                  Text(tr(
                    'This screen is listed in the product flow and will be implemented in a later step.',
                    'এই স্ক্রিনটি অ্যাপের প্রবাহে রয়েছে এবং পরবর্তী ধাপে তৈরি করা হবে।',
                  )),
                  const SizedBox(height: 8),
                  Text(tr(
                    'Frontend demo only. No information is sent or saved.',
                    'শুধু ফ্রন্টএন্ড ডেমো। কোনো তথ্য পাঠানো বা সংরক্ষণ করা হয় না।',
                  )),
                ],
              ),
            ),
          ],
        ),
      );
}

class MyRequestsHistoryScreen extends StatelessWidget {
  const MyRequestsHistoryScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<List<BloodRequestPost>>(
          valueListenable: bloodRequestFeed,
          builder: (context, posts, _) {
            final mine = posts
                .where((post) => post.requester == name && !post.isSample)
                .toList();
            return Screen(
              title: tr('My request history', 'আমার অনুরোধের ইতিহাস'),
              children: [
                Panel(
                  child: Text(tr(
                    'Only requests created in this demo session appear here.',
                    'এই ডেমো সেশনে তৈরি অনুরোধগুলোই এখানে দেখা যাবে।',
                  )),
                ),
                if (mine.isEmpty)
                  Panel(
                    child: Text(tr(
                      'You have not posted a request in this session.',
                      'এই সেশনে আপনি কোনো অনুরোধ পোস্ট করেননি।',
                    )),
                  ),
                for (final request in mine)
                  Panel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: BloodGroupChip(
                        group: request.group,
                        selected: false,
                        onSelected: (_) {},
                      ),
                      title: Text('${request.hospital} · ${request.units}'),
                      subtitle: Text(
                        '${tr(request.urgency, _requestUrgencyBengali(request.urgency))} · '
                        '${postTime(request.createdAt)} · '
                        '${tr('Demo', 'ডেমো')}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => go(
                        context,
                        SearchingScreen(request.group, request: request),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      );
}

class GroupPicker extends StatelessWidget {
  const GroupPicker(this.selected, this.onPick, {super.key});
  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final g in groups)
            BloodGroupChip(
              group: g,
              selected: g == selected,
              onSelected: (isSelected) {
                if (isSelected) onPick(g);
              },
            ),
        ],
      );
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController searchController = TextEditingController();
  final List<String> recentSearches = [];
  String filter = 'B+';
  bool withinFiveKm = true;
  bool availableOnly = true;
  bool showMap = true;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) {
          final query = searchController.text.trim().toLowerCase();
          final found = donors
              .where((donor) =>
                  canDonate(donor.group, filter) &&
                  (!withinFiveKm || donor.km <= 5) &&
                  (!availableOnly || donor.available) &&
                  (query.isEmpty || donor.name.toLowerCase().contains(query)))
              .toList();
          const hospitals = [
            'Dhaka Medical College Hospital',
            'Square Hospital',
            'Evercare Hospital Dhaka',
            'Kuwait Bangladesh Friendship Hospital',
          ];
          final foundHospitals = query.isEmpty
              ? <String>[]
              : hospitals
                  .where((hospital) => hospital.toLowerCase().contains(query))
                  .toList();
          final foundRequests = query.isEmpty
              ? <BloodRequestPost>[]
              : bloodRequestFeed.value
                  .where((post) =>
                      '${post.requester} ${post.group} ${post.hospital} ${post.location ?? ''}'
                          .toLowerCase()
                          .contains(query))
                  .toList();
          final dark = Theme.of(context).brightness == Brightness.dark;
          return Screen(
            title: tr('Search', 'খুঁজুন'),
            children: [
              Panel(
                child: Row(
                  children: [
                    StatusChip(label: tr('Demo', 'ডেমো')),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(tr(
                        'Sample donors near a selected area.',
                        'নির্বাচিত এলাকার কাছাকাছি নমুনা দাতা।',
                      )),
                    ),
                  ],
                ),
              ),
              TextField(
                controller: searchController,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                onSubmitted: (value) {
                  final normalized = value.trim();
                  if (normalized.isEmpty) return;
                  setState(() {
                    recentSearches.remove(normalized);
                    recentSearches.insert(0, normalized);
                    if (recentSearches.length > 5) recentSearches.removeLast();
                  });
                },
                decoration: _inputBorder(
                  tr('Search donors, hospitals or requests',
                      'দাতা, হাসপাতাল বা অনুরোধ খুঁজুন'),
                ).copyWith(prefixIcon: const Icon(Icons.search)),
              ),
              if (recentSearches.isNotEmpty) ...[
                Text(tr('Recent searches', 'সাম্প্রতিক অনুসন্ধান')),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final recent in recentSearches)
                      ActionChip(
                        label: Text(recent),
                        onPressed: () => setState(() {
                          searchController.text = recent;
                        }),
                      ),
                  ],
                ),
              ],
              if (query.isNotEmpty) ...[
                for (final donor in found)
                  Panel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(child: Text(donor.group)),
                      title: Text(donor.name),
                      subtitle: Text(
                        '${donor.km} km · ${tr('sample donor', 'নমুনা দাতা')}',
                      ),
                      onTap: () => note(
                        context,
                        tr(
                          'Donor contact is hidden in this demo.',
                          'এই ডেমোতে দাতার যোগাযোগের তথ্য গোপন।',
                        ),
                      ),
                    ),
                  ),
                for (final hospital in foundHospitals)
                  Panel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.local_hospital_outlined),
                      title: Text(hospital),
                      subtitle: Text(tr('Sample hospital', 'নমুনা হাসপাতাল')),
                      onTap: () => go(context, const HospitalScreen()),
                    ),
                  ),
                for (final post in foundRequests)
                  Panel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.bloodtype_outlined),
                      title: Text('${post.group} · ${post.requester}'),
                      subtitle: Text(
                        '${post.hospital} · ${tr('Sample request', 'নমুনা অনুরোধ')}',
                      ),
                      onTap: () => go(
                          context, SearchingScreen(post.group, request: post)),
                    ),
                  ),
              ],
              Text(tr('Patient blood group', 'রোগীর রক্তের গ্রুপ')),
              GroupPicker(filter, (group) => setState(() => filter = group)),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: Text(tr('Within 5 km', '৫ কিমির মধ্যে')),
                    selected: withinFiveKm,
                    onSelected: (value) => setState(() => withinFiveKm = value),
                  ),
                  FilterChip(
                    label: Text(tr('Available', 'উপলভ্য')),
                    selected: availableOnly,
                    onSelected: (value) =>
                        setState(() => availableOnly = value),
                  ),
                ],
              ),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: true,
                    label: Text(tr('Map', 'মানচিত্র')),
                    icon: const Icon(Icons.map_outlined),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text(tr('List', 'তালিকা')),
                    icon: const Icon(Icons.list),
                  ),
                ],
                selected: {showMap},
                onSelectionChanged: (value) =>
                    setState(() => showMap = value.first),
              ),
              if (showMap)
                Panel(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 210,
                        width: double.infinity,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _SampleDonorMapPainter(
                                    surface: dark
                                        ? const Color(0xFF3A282D)
                                        : const Color(0xFFE9EFE9),
                                    road: dark
                                        ? const Color(0xFF624A50)
                                        : Colors.white,
                                  ),
                                ),
                              ),
                              Center(
                                child: Icon(
                                  Icons.location_on,
                                  size: 36,
                                  color: ShohayColors.crimson,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(tr(
                        'Approximate sample map · exact locations are hidden.',
                        'আনুমানিক নমুনা মানচিত্র · সঠিক অবস্থান গোপন।',
                      )),
                    ],
                  ),
                )
              else if (found.isNotEmpty)
                for (final donor in found)
                  Panel(
                    key: ValueKey(donor.name),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        foregroundColor:
                            Theme.of(context).colorScheme.onPrimary,
                        child: Text(donor.group),
                      ),
                      title: Text(donor.name),
                      subtitle: Text(
                        '${donor.km} km · '
                        '${tr('sample distance', 'নমুনা দূরত্ব')}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StatusChip(
                            label: donor.available
                                ? tr('Available', 'উপলভ্য')
                                : tr('Busy', 'ব্যস্ত'),
                          ),
                          IconButton(
                            tooltip: tr('Report donor', 'দাতা সম্পর্কে জানান'),
                            onPressed: () => go(
                              context,
                              ReportScreen(reportedUser: donor.name),
                            ),
                            icon: const Icon(Icons.flag_outlined),
                          ),
                        ],
                      ),
                      onTap: () => note(
                        context,
                        tr(
                          'Donor contact is hidden in this demo.',
                          'এই ডেমোতে দাতার যোগাযোগের তথ্য গোপন।',
                        ),
                      ),
                    ),
                  )
              else
                Panel(
                  child: Text(tr(
                    'No sample donors match these filters.',
                    'এই ফিল্টারে কোনো নমুনা দাতা মেলেনি।',
                  )),
                ),
              MainButton(
                tr('Alert matching donors (demo)',
                    'মিল থাকা দাতাদের জানান (ডেমো)'),
                () => note(
                  context,
                  tr(
                    'Demo alert preview only. No donor is notified.',
                    'শুধু ডেমো বিজ্ঞপ্তি প্রিভিউ। কোনো দাতাকে জানানো হয় না।',
                  ),
                ),
              ),
              Panel(
                child: Text(tr(
                  'Sample donors only. The hospital confirms compatibility.',
                  'শুধু নমুনা দাতা। রক্তের মিল হাসপাতাল নিশ্চিত করবে।',
                )),
              ),
            ],
          );
        },
      );
}

class BloodRequestCard extends StatefulWidget {
  const BloodRequestCard({
    super.key,
    required this.post,
    required this.onRespond,
  });

  final BloodRequestPost post;
  final VoidCallback onRespond;

  @override
  State<BloodRequestCard> createState() => _BloodRequestCardState();
}

class _BloodRequestCardState extends State<BloodRequestCard> {
  bool supported = false;

  void _showSampleLocation(BuildContext context, String location) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text(tr('Approximate sample location', 'আনুমানিক নমুনা অবস্থান')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 170,
              width: double.infinity,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CustomPaint(
                  painter: _SampleDonorMapPainter(
                    surface: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF3A282D)
                        : const Color(0xFFE9EFE9),
                    road: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF624A50)
                        : Colors.white,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.location_on,
                      color: ShohayColors.crimson,
                      size: 36,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(location, textAlign: TextAlign.center),
            Text(tr(
              'Illustration only; exact locations are not shown.',
              'শুধু চিত্র; সঠিক অবস্থান দেখানো হয় না।',
            )),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close', 'বন্ধ করুন')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: red,
                foregroundColor: Colors.white,
                child: Text(post.requester.characters.first.toUpperCase()),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _sampleRequesterName(post.requester),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (post.fulfilled)
                      StatusChip(
                        label: tr('Fulfilled', 'পূরণ হয়েছে'),
                        tone: StatusTone.success,
                      )
                    else
                      Wrap(
                        spacing: ShohaySpacing.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            postTime(post.createdAt),
                            style: TextStyle(
                              color: ink.withAlpha(170),
                              fontSize: 12,
                            ),
                          ),
                          StatusChip(
                            label: post.isSample
                                ? tr('Sample', 'নমুনা')
                                : tr('Demo', 'ডেমো'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            tr('Blood needed: ${post.group}', 'রক্ত প্রয়োজন: ${post.group}'),
            style: TextStyle(
              color: ink,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${post.units} ${tr('unit(s) needed', 'ব্যাগ প্রয়োজন')}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            '${tr(post.component, _requestComponentBengali(post.component))} · '
            '${tr(post.urgency, _requestUrgencyBengali(post.urgency))}',
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.local_hospital_outlined, size: 19, color: ink),
              const SizedBox(width: 8),
              Expanded(child: Text(post.hospital)),
            ],
          ),
          if (post.location != null) ...[
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on_outlined, size: 19, color: ink),
                const SizedBox(width: 8),
                Expanded(child: Text(post.location!)),
              ],
            ),
          ],
          const Divider(height: 24),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => setState(() => supported = !supported),
                icon: Icon(supported ? Icons.favorite : Icons.favorite_border),
                label: Text(supported
                    ? tr('Supported', 'সমর্থন করেছেন')
                    : tr('Support', 'সমর্থন করুন')),
              ),
              TextButton.icon(
                onPressed: widget.onRespond,
                icon: const Icon(Icons.volunteer_activism),
                label: Text(tr('I can help', 'আমি সাহায্য করব')),
              ),
              TextButton.icon(
                onPressed: () =>
                    go(context, ReportScreen(reportedUser: post.requester)),
                icon: const Icon(Icons.flag_outlined),
                label:
                    Text(tr('Report this request', 'এই অনুরোধ সম্পর্কে জানান')),
              ),
              if (post.location != null)
                TextButton.icon(
                  onPressed: () => _showSampleLocation(context, post.location!),
                  icon: const Icon(Icons.location_on_outlined),
                  label: Text(tr('View location', 'অবস্থান দেখুন')),
                ),
              IconButton(
                tooltip: tr('Share on WhatsApp', 'WhatsApp-এ শেয়ার করুন'),
                onPressed: () => shareRequestOnWhatsApp(
                  context,
                  group: post.group,
                  units: post.units,
                  hospital: post.hospital,
                  location: post.location,
                  component: post.component,
                  urgency: post.urgency,
                ),
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class RequestScreen extends StatefulWidget {
  const RequestScreen({
    super.key,
    this.requester = 'Community member',
    this.initialPost,
    this.initialUrgency = 'Emergency',
  });

  final String requester;
  final BloodRequestPost? initialPost;
  final String initialUrgency;

  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen> {
  late String group;
  late int units;
  late String component;
  late String urgency;
  DateTime? scheduledAt;
  late final TextEditingController hospital;
  late final TextEditingController phone;
  late final TextEditingController location;
  late final TextEditingController details;
  late bool attachLocation;
  bool requisitionSlipAttached = false;

  static const _components = [
    ('Whole blood', 'সম্পূর্ণ রক্ত'),
    ('Platelets', 'প্লাটিলেট'),
    ('Plasma', 'প্লাজমা'),
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPost;
    group = initial?.group ?? 'B+';
    units = initial?.units ?? 2;
    component = initial?.component ?? 'Whole blood';
    urgency = initial?.urgency ?? widget.initialUrgency;
    scheduledAt = initial?.scheduledAt;
    hospital = TextEditingController(
      text: initial?.hospital ?? 'City General Hospital (sample)',
    );
    phone = TextEditingController(text: initial?.contactNumber ?? '');
    location = TextEditingController(text: initial?.location ?? '');
    details = TextEditingController(text: initial?.details ?? '');
    attachLocation = initial?.location != null;
  }

  @override
  void dispose() {
    hospital.dispose();
    phone.dispose();
    location.dispose();
    details.dispose();
    super.dispose();
  }

  void attachSampleLocation() {
    setState(() {
      attachLocation = true;
      location.text = tr(
        'Dhanmondi, Dhaka (sample)',
        'ধানমন্ডি, ঢাকা (নমুনা)',
      );
    });
    note(
      context,
      tr('Demo location attached: Dhanmondi, Dhaka.',
          'ডেমো অবস্থান যুক্ত হয়েছে: ধানমন্ডি, ঢাকা।'),
    );
  }

  Future<void> chooseSchedule() async {
    final now = DateTime.now();
    final options = [
      (
        now.add(const Duration(hours: 3)),
        'In 3 hours (sample)',
        '৩ ঘণ্টা পরে (নমুনা)',
      ),
      (
        DateTime(now.year, now.month, now.day + 1, 9),
        'Tomorrow, 9:00 AM (sample)',
        'আগামীকাল সকাল ৯টা (নমুনা)',
      ),
      (
        DateTime(now.year, now.month, now.day + 1, 18),
        'Tomorrow, 6:00 PM (sample)',
        'আগামীকাল সন্ধ্যা ৬টা (নমুনা)',
      ),
    ];
    final selected = await showDialog<DateTime>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('Choose a sample time', 'নমুনা সময় বেছে নিন')),
        children: [
          for (final option in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option.$1),
              child: Text(tr(option.$2, option.$3)),
            ),
        ],
      ),
    );
    if (selected != null && mounted) setState(() => scheduledAt = selected);
  }

  String get scheduleLabel {
    final value = scheduledAt;
    if (value == null) return tr('Choose date and time', 'তারিখ ও সময় বাছুন');
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$day/$month/${value.year} · $hour:$minute';
  }

  bool get validBangladeshNumber => _isValidBangladeshPhone(phone.text);

  void review() {
    if (hospital.text.trim().isEmpty || !validBangladeshNumber) {
      note(
        context,
        tr(
          'Add a hospital and a valid Bangladesh number.',
          'হাসপাতাল ও সঠিক বাংলাদেশি নম্বর দিন।',
        ),
      );
      return;
    }
    if (attachLocation && location.text.trim().isEmpty) {
      note(
          context,
          tr('Add a location or turn it off.',
              'অবস্থান লিখুন অথবা এটি বন্ধ করুন।'));
      return;
    }
    if (urgency == 'Schedule' && scheduledAt == null) {
      note(context, tr('Choose a date and time.', 'তারিখ ও সময় বেছে নিন।'));
      return;
    }
    go(
      context,
      ReviewScreen(
        group,
        units,
        hospital.text.trim(),
        requester: widget.requester,
        component: component,
        urgency: urgency,
        location: attachLocation ? location.text.trim() : null,
        contactNumber: phone.text.trim(),
        details: details.text.trim().isEmpty ? null : details.text.trim(),
        scheduledAt: scheduledAt,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('SOS request form', 'জরুরি রক্তের অনুরোধ'),
          children: [
            Panel(
              child: Text(
                tr(
                  'Choose the blood group and what the patient needs.',
                  'রক্তের গ্রুপ ও রোগীর প্রয়োজন বেছে নিন।',
                ),
              ),
            ),
            Text(tr('Blood group', 'রক্তের গ্রুপ')),
            GroupPicker(group, (g) => setState(() => group = g)),
            const SizedBox(height: 12),
            Text(tr('Component', 'রক্তের উপাদান')),
            Wrap(
              spacing: 8,
              children: [
                for (final option in _components)
                  ChoiceChip(
                    label: Text(tr(option.$1, option.$2)),
                    selected: component == option.$1,
                    onSelected: (_) => setState(() => component = option.$1),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Panel(
              child: Row(
                children: [
                  Expanded(child: Text(tr('Units needed', 'কত ব্যাগ'))),
                  IconButton(
                    onPressed: units > 1 ? () => setState(() => units--) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Text('$units'),
                  IconButton(
                    onPressed:
                        units < 10 ? () => setState(() => units++) : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
            _input(
              tr('Hospital', 'হাসপাতাল'),
              TextField(controller: hospital, decoration: _inputBorder()),
            ),
            _input(
              tr('Contact number', 'যোগাযোগের নম্বর'),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: _inputBorder('+880 1XXX XXX XXX'),
              ),
            ),
            Text(tr('Urgency', 'জরুরিতা')),
            Wrap(
              spacing: 8,
              children: [
                for (final option in [
                  ('Emergency', 'জরুরি'),
                  ('24 hours', '২৪ ঘণ্টা'),
                  ('Schedule', 'সময় নির্ধারণ'),
                ])
                  ChoiceChip(
                    label: Text(tr(option.$1, option.$2)),
                    selected: urgency == option.$1,
                    onSelected: (_) => setState(() => urgency = option.$1),
                  ),
              ],
            ),
            if (urgency == 'Schedule')
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(scheduleLabel),
                trailing: const Icon(Icons.chevron_right),
                onTap: chooseSchedule,
              ),
            _input(
              tr('Patient details (optional)', 'রোগীর তথ্য (ঐচ্ছিক)'),
              TextField(
                controller: details,
                maxLines: 2,
                decoration: _inputBorder(
                  tr('Reason or helpful note', 'কারণ বা সহায়ক তথ্য'),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(
                () => requisitionSlipAttached = !requisitionSlipAttached,
              ),
              icon: Icon(
                requisitionSlipAttached
                    ? Icons.check_circle_outline
                    : Icons.attach_file,
              ),
              label: Text(
                requisitionSlipAttached
                    ? tr('Sample slip attached (Demo)',
                        'নমুনা স্লিপ যুক্ত হয়েছে (ডেমো)')
                    : tr('Attach a requisition slip (Demo)',
                        'রিকুইজিশন স্লিপ যুক্ত করুন (ডেমো)'),
              ),
            ),
            Text(tr(
              'Preview control only; no file is opened or uploaded.',
              'শুধু প্রিভিউ নিয়ন্ত্রণ; কোনো ফাইল খোলা বা আপলোড হয় না।',
            )),
            Panel(
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('Attach location', 'অবস্থান যুক্ত করুন')),
                    subtitle: Text(tr(
                        'Location is shared only if you choose to share this request.',
                        'আপনি অনুরোধটি শেয়ার করলেই শুধু অবস্থান শেয়ার হবে।')),
                    value: attachLocation,
                    onChanged: (value) =>
                        setState(() => attachLocation = value),
                  ),
                  if (attachLocation) ...[
                    TextField(
                      controller: location,
                      keyboardType: TextInputType.text,
                      decoration: _inputBorder(
                        tr('Address or map link', 'ঠিকানা বা ম্যাপ লিংক'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: attachSampleLocation,
                      icon: const Icon(Icons.my_location),
                      label: Text(
                        tr(
                          'Attach sample location (Demo)',
                          'নমুনা অবস্থান যুক্ত করুন (ডেমো)',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            MainButton(
              tr('Review request', 'অনুরোধ যাচাই করুন'),
              review,
            ),
          ],
        ),
      );
}

class ReviewScreen extends StatelessWidget {
  const ReviewScreen(
    this.group,
    this.units,
    this.hospital, {
    super.key,
    required this.requester,
    this.component = 'Whole blood',
    this.urgency = 'Emergency',
    this.location,
    this.contactNumber,
    this.details,
    this.scheduledAt,
  });
  final String group;
  final int units;
  final String hospital;
  final String requester;
  final String component;
  final String urgency;
  final String? location;
  final String? contactNumber;
  final String? details;
  final DateTime? scheduledAt;

  void postRequest(BuildContext context) {
    final now = DateTime.now();
    final request = BloodRequestPost(
      id: 'request-${now.microsecondsSinceEpoch}',
      requester: requester,
      group: group,
      units: units,
      hospital: hospital,
      component: component,
      urgency: urgency,
      location: location,
      contactNumber: contactNumber,
      details: details,
      scheduledAt: scheduledAt,
      createdAt: now,
    );
    bloodRequestFeed.value = [request, ...bloodRequestFeed.value];
    activeBloodRequest.value = request;
    go(context, SearchingScreen(group, request: request));
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Check before sending', 'পাঠানোর আগে দেখুন'),
          children: [
            Panel(
              child: Text(
                [
                  '$group · $units ${tr('unit(s)', 'ব্যাগ')}',
                  tr(component, _requestComponentBengali(component)),
                  tr(urgency, _requestUrgencyBengali(urgency)),
                  hospital,
                  if (scheduledAt != null)
                    '${tr('Scheduled', 'সময়')}: '
                        '${_requestDateTime(scheduledAt!)}',
                  if (location != null)
                    '${tr('Location', 'অবস্থান')}: $location',
                  if (details != null) details!,
                  tr(
                    'Your contact number stays hidden until you accept a matched donor.',
                    'মিলে যাওয়া দাতাকে গ্রহণ না করা পর্যন্ত আপনার নম্বর গোপন থাকবে।',
                  ),
                ].join('\n'),
              ),
            ),
            MainButton(
              tr('Post & alert donors (demo)',
                  'পোস্ট করে দাতাদের জানান (ডেমো)'),
              () => postRequest(context),
            ),
            SideButton(
              tr('Share on WhatsApp', 'WhatsApp-এ শেয়ার করুন'),
              () => shareRequestOnWhatsApp(
                context,
                group: group,
                units: units,
                hospital: hospital,
                location: location,
                component: component,
                urgency: urgency,
              ),
            ),
            SideButton(tr('Edit', 'সংশোধন'), () => Navigator.of(context).pop()),
          ],
        ),
      );
}

Future<void> shareRequestOnWhatsApp(
  BuildContext context, {
  required String group,
  required int units,
  required String hospital,
  String? location,
  String component = 'Whole blood',
  String urgency = 'Emergency',
}) async {
  final message = [
    tr('Blood request', 'রক্তের অনুরোধ'),
    '${tr('Blood group', 'রক্তের গ্রুপ')}: $group',
    '${tr('Units needed', 'প্রয়োজনীয় ব্যাগ')}: $units',
    '${tr('Component', 'উপাদান')}: '
        '${tr(component, _requestComponentBengali(component))}',
    '${tr('Urgency', 'জরুরিতা')}: '
        '${tr(urgency, _requestUrgencyBengali(urgency))}',
    '${tr('Hospital', 'হাসপাতাল')}: $hospital',
    if (location != null) '${tr('Location', 'অবস্থান')}: $location',
  ].join('\n');
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(tr('WhatsApp share (demo)', 'WhatsApp শেয়ার (ডেমো)')),
      content: Text(
        '$message\n\n${tr('No message is sent in this demo.', 'এই ডেমোতে কোনো বার্তা পাঠানো হয় না।')}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(tr('Close', 'বন্ধ করুন')),
        ),
      ],
    ),
  );
}

class SearchingScreen extends StatefulWidget {
  const SearchingScreen(this.group, {super.key, this.request});

  final String group;
  final BloodRequestPost? request;

  @override
  State<SearchingScreen> createState() => _SearchingScreenState();
}

class _SearchingScreenState extends State<SearchingScreen> {
  Timer? _statusTimer;
  int _statusPhase = 0;
  bool _donationReceived = false;

  @override
  void initState() {
    super.initState();
    _statusTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        if (_statusPhase < 2) _statusPhase++;
      });
      if (_statusPhase >= 2) timer.cancel();
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live((context) {
        final current = widget.request ??
            bloodRequestFeed.value.firstWhere(
              (post) => post.group == widget.group,
              orElse: () => bloodRequestFeed.value.first,
            );
        final matches = donors
            .where(
              (donor) =>
                  donor.available && canDonate(donor.group, current.group),
            )
            .take(2)
            .toList();
        return Screen(
          title: tr('Live status', 'সরাসরি অবস্থা'),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('Finding ${current.group} donors',
                              '${current.group} দাতা খোঁজা হচ্ছে'),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                      StatusChip(label: tr('Demo', 'ডেমো')),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(tr(
                    'Request posted · ${postTime(current.createdAt)}',
                    'অনুরোধ পোস্ট হয়েছে · ${postTime(current.createdAt)}',
                  )),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      SizedBox(
                        width: 62,
                        height: 62,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: 0,
                            end: _donationReceived ? 1 : 0,
                          ),
                          duration: const Duration(milliseconds: 650),
                          curve: Curves.easeOutCubic,
                          builder: (context, value, _) =>
                              CircularProgressIndicator(
                            value: value,
                            color: ShohayColors.crimson,
                            backgroundColor: ShohayColors.crimson.withAlpha(35),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tr(
                              '12 alerted, 3 replied (sample)',
                              '১২ জনকে জানানো হয়েছে, ৩ জন উত্তর দিয়েছেন (নমুনা)',
                            )),
                            const SizedBox(height: 6),
                            LinearProgressIndicator(
                              value: _donationReceived ? 1 : 0,
                              color: ShohayColors.crimson,
                              backgroundColor:
                                  ShohayColors.crimson.withAlpha(35),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(tr(
                    '${_donationReceived ? current.units : 0} of ${current.units} unit(s) covered',
                    '${_donationReceived ? current.units : 0}/${current.units} ব্যাগের ব্যবস্থা হয়েছে',
                  )),
                  const SizedBox(height: 10),
                  Text(
                    '${current.group} · ${tr(current.component, _requestComponentBengali(current.component))}\n'
                    '${current.hospital}\n'
                    '${tr(current.urgency, _requestUrgencyBengali(current.urgency))}',
                  ),
                ],
              ),
            ),
            for (var index = 0; index < matches.length; index++)
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: ShohayColors.paleRose,
                        foregroundColor: ShohayColors.crimson,
                        child: Text(matches[index].group),
                      ),
                      title: Text(matches[index].name),
                      subtitle: Text(
                        '${matches[index].group} · ${matches[index].km} km',
                      ),
                      trailing: StatusChip(
                        label: index == 0
                            ? _statusPhase >= 2
                                ? tr('On the way', 'পথে আছেন')
                                : _statusPhase == 1
                                    ? tr('Accepted', 'গ্রহণ করেছেন')
                                    : tr('Alerted', 'জানানো হয়েছে')
                            : tr('Accepted · backup', 'গ্রহণ করেছেন · বিকল্প'),
                        tone: index == 0 && _statusPhase > 0
                            ? StatusTone.success
                            : StatusTone.neutral,
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: () => _showDonorContactPreview(
                            context,
                            matches[index],
                            chat: false,
                          ),
                          icon: const Icon(Icons.call_outlined),
                          label: Text(tr('Call (Demo)', 'কল (ডেমো)')),
                        ),
                        TextButton.icon(
                          onPressed: () => _showDonorContactPreview(
                            context,
                            matches[index],
                            chat: true,
                          ),
                          icon: const Icon(Icons.chat_bubble_outline),
                          label: Text(tr('Chat (Demo)', 'চ্যাট (ডেমো)')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('Share this request (Demo)',
                        'এই অনুরোধ শেয়ার করুন (ডেমো)'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => shareRequestOnWhatsApp(
                          context,
                          group: current.group,
                          units: current.units,
                          hospital: current.hospital,
                          location: current.location,
                          component: current.component,
                          urgency: current.urgency,
                        ),
                        icon: const Icon(Icons.chat),
                        label: const Text('WhatsApp'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            _showDemoShareOption(context, 'Messenger'),
                        icon: const Icon(Icons.send_outlined),
                        label: const Text('Messenger'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _showDemoShareOption(context, 'SMS'),
                        icon: const Icon(Icons.sms_outlined),
                        label: const Text('SMS'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            MainButton(
              tr('View matched donors', 'মিলে যাওয়া দাতা দেখুন'),
              () => go(context, MatchedDonorsScreen(request: current)),
            ),
            MainButton(
              tr('Mark donation received', 'রক্ত গ্রহণ নিশ্চিত করুন'),
              () => setState(() => _donationReceived = true),
            ),
            SideButton(
              tr('Edit request', 'অনুরোধ সম্পাদনা করুন'),
              () => go(
                context,
                RequestScreen(
                  requester: current.requester,
                  initialPost: current,
                ),
              ),
            ),
            SideButton(
              tr('Cancel request', 'অনুরোধ বাতিল করুন'),
              () {
                if (activeBloodRequest.value?.id == current.id) {
                  activeBloodRequest.value = null;
                }
                go(context, ExpiredScreen(request: current));
              },
            ),
          ],
        );
      });
}

void _showDemoShareOption(BuildContext context, String channel) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr(
          '$channel share preview (Demo)', '$channel শেয়ার প্রিভিউ (ডেমো)')),
      content: Text(tr(
        'This is a preview only. Nothing is sent or opened.',
        'শুধু প্রিভিউ। কিছু পাঠানো বা খোলা হয় না।',
      )),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Close', 'বন্ধ করুন')),
        ),
      ],
    ),
  );
}

void _showDonorContactPreview(
  BuildContext context,
  Donor donor, {
  required bool chat,
}) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
          chat ? tr('Sample chat', 'নমুনা চ্যাট') : tr('Demo call', 'ডেমো কল')),
      content: Text(
        chat
            ? tr(
                'Sample donor ${donor.name}. No message is sent.',
                'নমুনা দাতা ${donor.name}। কোনো বার্তা পাঠানো হয় না।',
              )
            : tr(
                'Calling ${donor.name} is simulated. No phone call is made.',
                '${donor.name}-কে কল ডেমো হিসেবে দেখানো হচ্ছে। কোনো ফোন করা হয় না।',
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Close', 'বন্ধ করুন')),
        ),
      ],
    ),
  );
}

class MatchedDonorsScreen extends StatefulWidget {
  const MatchedDonorsScreen({super.key, required this.request});

  final BloodRequestPost request;

  @override
  State<MatchedDonorsScreen> createState() => _MatchedDonorsScreenState();
}

class _MatchedDonorsScreenState extends State<MatchedDonorsScreen> {
  bool showMap = false;

  @override
  Widget build(BuildContext context) {
    final matches = donors
        .where(
          (donor) =>
              donor.available && canDonate(donor.group, widget.request.group),
        )
        .toList();
    return Live(
      (context) => Screen(
        title: tr('Matched donors', 'মিলে যাওয়া দাতা'),
        children: [
          Panel(
            child: Text(tr(
              'Compatible sample donors near your selected area. Exact locations are hidden.',
              'আপনার নির্বাচিত এলাকার কাছাকাছি উপযুক্ত নমুনা দাতা। সঠিক অবস্থান গোপন।',
            )),
          ),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text(tr('List', 'তালিকা')),
                icon: const Icon(Icons.list),
              ),
              ButtonSegment(
                value: true,
                label: Text(tr('Map', 'মানচিত্র')),
                icon: const Icon(Icons.map_outlined),
              ),
            ],
            selected: {showMap},
            onSelectionChanged: (value) =>
                setState(() => showMap = value.first),
          ),
          if (showMap)
            Panel(
              child: Column(
                children: [
                  SizedBox(
                    height: 220,
                    width: double.infinity,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: CustomPaint(
                        painter: _SampleDonorMapPainter(
                          surface:
                              Theme.of(context).brightness == Brightness.dark
                                  ? const Color(0xFF3A282D)
                                  : const Color(0xFFE9EFE9),
                          road: Theme.of(context).brightness == Brightness.dark
                              ? const Color(0xFF624A50)
                              : Colors.white,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.location_on,
                            size: 36,
                            color: ShohayColors.crimson,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(tr(
                    'Approximate sample map · exact locations are hidden.',
                    'আনুমানিক নমুনা মানচিত্র · সঠিক অবস্থান গোপন।',
                  )),
                ],
              ),
            )
          else if (matches.isNotEmpty)
            for (final donor in matches)
              Panel(
                child: Column(
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: ShohayColors.paleRose,
                        foregroundColor: ShohayColors.crimson,
                        child: Text(donor.group),
                      ),
                      title: Text(donor.name),
                      subtitle: Text(
                        '${donor.group} · ${donor.km} km · '
                        '${tr('sample distance', 'নমুনা দূরত্ব')}',
                      ),
                      trailing: StatusChip(
                        label: donor == matches.first
                            ? tr('Accepted · backup', 'গ্রহণ · বিকল্প')
                            : tr('Matched', 'মিলেছে'),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        tr('Contact details unlock after acceptance.',
                            'গ্রহণের পর যোগাযোগের তথ্য দেখা যাবে।'),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              )
          else
            Panel(
              child: Text(tr(
                'No available sample donors match this request.',
                'এই অনুরোধের সঙ্গে মেলে এমন উপলভ্য নমুনা দাতা নেই।',
              )),
            ),
          SideButton(
            tr('Report a donor', 'দাতা সম্পর্কে জানান'),
            () => go(context, const ReportScreen(reportedUser: 'Donor A')),
          ),
        ],
      ),
    );
  }
}

class _SampleDonorMapPainter extends CustomPainter {
  const _SampleDonorMapPainter({
    required this.surface,
    required this.road,
  });

  final Color surface;
  final Color road;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = surface);
    final majorRoad = Paint()
      ..color = road
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    final minorRoad = Paint()
      ..color = road.withAlpha(190)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(
        Offset(size.width * .08, size.height * .18),
        Offset(size.width * .93, size.height * .82),
        majorRoad,
      )
      ..drawLine(
        Offset(size.width * .1, size.height * .78),
        Offset(size.width * .88, size.height * .20),
        majorRoad,
      )
      ..drawLine(
        Offset(size.width * .5, 0),
        Offset(size.width * .42, size.height),
        minorRoad,
      )
      ..drawLine(
        Offset(0, size.height * .49),
        Offset(size.width, size.height * .55),
        minorRoad,
      );
    final markerPaint = Paint()..color = ShohayColors.crimson;
    canvas
      ..drawCircle(Offset(size.width * .22, size.height * .34), 7, markerPaint)
      ..drawCircle(Offset(size.width * .75, size.height * .68), 7, markerPaint);
  }

  @override
  bool shouldRepaint(_SampleDonorMapPainter oldDelegate) =>
      oldDelegate.surface != surface || oldDelegate.road != road;
}

class FulfilledScreen extends StatefulWidget {
  const FulfilledScreen({super.key, required this.request});

  final BloodRequestPost request;

  @override
  State<FulfilledScreen> createState() => _FulfilledScreenState();
}

class _FulfilledScreenState extends State<FulfilledScreen> {
  final _feedback = TextEditingController();
  int rating = 0;
  bool thanksSent = false;

  @override
  void dispose() {
    _feedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Request fulfilled', 'অনুরোধ পূরণ হয়েছে'),
          children: [
            Panel(
              child: Column(
                children: [
                  const Icon(
                    Icons.favorite,
                    color: ShohayColors.crimson,
                    size: 44,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      '${widget.request.units} unit(s) confirmed.',
                      '${widget.request.units} ব্যাগ নিশ্চিত হয়েছে।',
                    ),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    '${widget.request.group} · ${widget.request.hospital}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  StatusChip(label: tr('Demo', 'ডেমো')),
                ],
              ),
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('How was the donor?', 'দাতা কেমন ছিলেন?'),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (var star = 1; star <= 5; star++)
                        IconButton(
                          tooltip: tr('$star star(s)', '$star তারা'),
                          onPressed: () => setState(() => rating = star),
                          icon: Icon(
                            star <= rating ? Icons.star : Icons.star_border,
                            color: ShohayColors.crimson,
                          ),
                        ),
                    ],
                  ),
                  TextField(
                    controller: _feedback,
                    maxLines: 3,
                    decoration: _firstRunInput(
                      context,
                      tr('Feedback (optional)', 'মতামত (ঐচ্ছিক)'),
                    ),
                  ),
                ],
              ),
            ),
            MainButton(
              thanksSent
                  ? tr('Thanks sent (Demo)', 'ধন্যবাদ পাঠানো হয়েছে (ডেমো)')
                  : tr('Send thanks', 'ধন্যবাদ জানান'),
              () {
                activeBloodRequest.value = null;
                setState(() => thanksSent = true);
              },
            ),
            SideButton(
              tr('Report a problem', 'সমস্যা জানান'),
              () => go(context, const ReportScreen()),
            ),
            SideButton(
              tr('Back to home', 'হোমে ফিরুন'),
              () => Navigator.of(context).popUntil((route) => route.isFirst),
            ),
          ],
        ),
      );
}

class ExpiredScreen extends StatelessWidget {
  const ExpiredScreen({super.key, required this.request});

  final BloodRequestPost request;

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Still need blood?', 'এখনো রক্ত দরকার?'),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(
                      label: tr('Demo · no response', 'ডেমো · উত্তর নেই')),
                  const SizedBox(height: 10),
                  Text(
                    '${request.group} · ${request.units} ${tr('unit(s)', 'ব্যাগ')}\n'
                    '${request.hospital}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(tr(
                    'This sample request expired without a confirmed match.',
                    'নিশ্চিত দাতা না পাওয়ায় এই নমুনা অনুরোধের সময় শেষ হয়েছে।',
                  )),
                ],
              ),
            ),
            MainButton(
              tr('Repost and widen radius', 'আবার পোস্ট করে এলাকা বাড়ান'),
              () => go(
                context,
                RequestScreen(
                  requester: request.requester,
                  initialPost: request,
                  initialUrgency: 'Emergency',
                ),
              ),
            ),
            SideButton(
              tr('Call nearby blood banks', 'কাছের ব্লাড ব্যাংক দেখুন'),
              () => go(context, const HospitalScreen()),
            ),
            SideButton(
              tr('Share request link (Demo)', 'অনুরোধ শেয়ার করুন (ডেমো)'),
              () => shareRequestOnWhatsApp(
                context,
                group: request.group,
                units: request.units,
                hospital: request.hospital,
                location: request.location,
                component: request.component,
                urgency: request.urgency,
              ),
            ),
            SideButton(
              tr('Back to home', 'হোমে ফিরুন'),
              () => Navigator.of(context).popUntil((route) => route.isFirst),
            ),
          ],
        ),
      );
}

class AcceptedScreen extends StatefulWidget {
  const AcceptedScreen({
    super.key,
    this.responding = false,
    this.request,
  });

  final bool responding;
  final BloodRequestPost? request;

  @override
  State<AcceptedScreen> createState() => _AcceptedScreenState();
}

class _AcceptedScreenState extends State<AcceptedScreen> {
  bool arrived = false;

  @override
  void initState() {
    super.initState();
    if (widget.responding) activeDonorRequest.value = widget.request;
  }

  void preview(bool chat) {
    bool sent = false;
    showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
              builder: (context, update) => AlertDialog(
                scrollable: true,
                title: Text(chat
                    ? tr('Sample chat', 'নমুনা কথোপকথন')
                    : tr('Demo call', 'ডেমো কল')),
                content: Text(!chat
                    ? tr('Simulated connection. No real call is made.',
                        'নমুনা সংযোগ। আসলে কোনো কল করা হয় না।')
                    : sent
                        ? tr(
                            'You: Shall we meet at reception?\nSample reply: Yes, see you there.',
                            'আপনি: রিসেপশনে দেখা হবে?\nনমুনা উত্তর: হ্যাঁ, সেখানেই দেখা হবে।')
                        : tr(
                            'Sample message: Shall we meet at reception? Nothing is sent.',
                            'নমুনা বার্তা: রিসেপশনে দেখা হবে? কোনো বার্তা পাঠানো হয় না।')),
                actions: [
                  if (chat && !sent)
                    TextButton(
                        onPressed: () => update(() => sent = true),
                        child: Text(tr('Preview reply', 'নমুনা উত্তর দেখুন'))),
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(chat
                          ? tr('Close', 'বন্ধ করুন')
                          : tr('End demo call', 'ডেমো কল শেষ করুন'))),
                ],
              ),
            ));
  }

  void showDirections() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Directions (sample)', 'দিকনির্দেশনা (নমুনা)')),
        content: Text(
          '${_donorHospitalName(widget.request?.hospital ?? 'City General Hospital')}\n'
          '${_donorAreaName(widget.request?.location ?? 'Dhanmondi, Dhaka')}\n\n'
          '${tr('Demo directions only. No map or location service is opened.', 'শুধু ডেমো দিকনির্দেশনা। কোনো মানচিত্র বা অবস্থান সেবা খোলা হয় না।')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close', 'বন্ধ করুন')),
          ),
        ],
      ),
    );
  }

  void markDonationComplete() {
    final request = widget.request;
    final profile = donorProfile.value;
    final donatedAt = DateTime.now();
    if (request != null) {
      donorDonationHistory.value = [
        DonorDonation(
          id: 'donation-${DateTime.now().microsecondsSinceEpoch}',
          hospital: request.hospital,
          group: request.group,
          donatedAt: donatedAt,
        ),
        ...donorDonationHistory.value,
      ];
    }
    if (profile != null) {
      donorProfile.value = profile.copyWith(
        lastDonationAt: donatedAt,
        replaceLastDonationAt: true,
        availability: DonorAvailability.unavailable,
      );
    }
    activeDonorRequest.value = null;
    Navigator.of(context).pushReplacement(
      _route(context, DonorThankYouScreen(request: request)),
    );
  }

  void cannotAttend() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(tr('Backup contact (demo)', 'বিকল্প দাতা যোগাযোগ (ডেমো)')),
        content: Text(tr(
          'No one is notified in this demo. You can return to the sample donor requests.',
          'এই ডেমোতে কাউকে জানানো হয় না। নমুনা দাতার অনুরোধে ফিরে যেতে পারেন।',
        )),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              activeDonorRequest.value = null;
              final name = donorProfile.value?.name ?? 'Donor';
              Navigator.of(context).pushAndRemoveUntil(
                _route(context, DonorHomeScreen(name: name)),
                (route) => false,
              );
            },
            child: Text(tr('Back to donor home', 'দাতার হোমে ফিরুন')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: widget.responding
              ? tr('Request accepted', 'অনুরোধ গ্রহণ করেছেন')
              : tr('Donor accepted', 'দাতা রাজি হয়েছেন'),
          children: widget.responding
              ? [
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusChip(label: tr('Demo', 'ডেমো')),
                        const SizedBox(height: 8),
                        Text(
                          widget.request == null
                              ? tr(
                                  'You accepted a sample request.',
                                  'আপনি একটি নমুনা অনুরোধ গ্রহণ করেছেন।',
                                )
                              : '${widget.request!.units} ${tr('unit(s)', 'ব্যাগ')} · ${widget.request!.group} · ${_donorHospitalName(widget.request!.hospital)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.check_circle,
                              color: ShohayColors.crimson),
                          title: Text(
                              tr('1. You accepted', '১. আপনি গ্রহণ করেছেন')),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            arrived
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: ShohayColors.crimson,
                          ),
                          title: Text(tr(
                              '2. Arrive at hospital', '২. হাসপাতালে পৌঁছান')),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.radio_button_unchecked,
                              color: arrived
                                  ? ShohayColors.crimson
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant),
                          title: Text(tr('3. Donation confirmed by staff',
                              '৩. কর্মীরা রক্তদান নিশ্চিত করবেন')),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(
                      height: 8), // Panel already has an 8px bottom margin.
                  Row(children: [
                    Expanded(
                        child: _ChoicePill(tr('Call (Demo)', 'কল (ডেমো)'),
                            () => preview(false),
                            icon: Icons.call_outlined)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _ChoicePill(tr('Chat (Demo)', 'চ্যাট (ডেমো)'),
                            () => preview(true),
                            icon: Icons.chat_outlined)),
                  ]),
                  const SizedBox(height: 12),
                  _ChoicePill(
                    tr('Directions to hospital', 'হাসপাতালের দিকনির্দেশনা'),
                    showDirections,
                  ),
                  const SizedBox(height: 12),
                  _ChoicePill(
                    arrived
                        ? tr('Preview staff confirmation (demo)',
                            'কর্মী নিশ্চিতকরণের প্রিভিউ (ডেমো)')
                        : tr('I have arrived', 'আমি পৌঁছেছি'),
                    arrived
                        ? markDonationComplete
                        : () => setState(() => arrived = true),
                    selected: true,
                  ),
                  const SizedBox(height: 12),
                  _ChoicePill(
                    tr("I can't make it, alert backup",
                        'যেতে পারব না, বিকল্প দাতাকে জানান'),
                    cannotAttend,
                  ),
                ]
              : [
                  Panel(
                    child: Text(tr(
                      'A sample donor accepted. Contact details remain hidden in this demo.',
                      'একজন নমুনা দাতা রাজি হয়েছেন। এই ডেমোতে যোগাযোগের তথ্য গোপন থাকে।',
                    )),
                  ),
                  MainButton(
                    tr('Call (demo)', 'কল (ডেমো)'),
                    () => preview(false),
                  ),
                  SideButton(
                    tr('Chat (demo)', 'মেসেজ (ডেমো)'),
                    () => preview(true),
                  ),
                  SideButton(
                    tr('Done', 'শেষ'),
                    () => Navigator.of(context).popUntil((r) => r.isFirst),
                  ),
                ],
        ),
      );
}

class RespondScreen extends StatelessWidget {
  const RespondScreen({super.key, required this.request});

  final BloodRequestPost request;

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title:
              tr('${request.group} needed', '${request.group} রক্ত প্রয়োজন'),
          children: [
            Panel(
              child: Text([
                '${request.units} ${tr('unit(s) needed', 'ব্যাগ প্রয়োজন')}',
                _donorHospitalName(request.hospital),
                if (request.location != null) _donorAreaName(request.location!),
                tr(
                  'Contact unlocks only if you accept.',
                  'রাজি হলেই যোগাযোগের তথ্য দেখা যাবে।',
                ),
              ].join('\n')),
            ),
            Panel(
              child: Text(tr(
                'Sample request · Your response is a demo and is not sent to anyone.',
                'নমুনা অনুরোধ · আপনার সাড়া ডেমো, কাউকে পাঠানো হয় না।',
              )),
            ),
            MainButton(
              tr('Accept, I can donate', 'আমি রক্ত দিতে পারব'),
              () {
                activeDonorRequest.value = request;
                Navigator.of(context).pushReplacement(
                  _route(
                    context,
                    AcceptedScreen(responding: true, request: request),
                  ),
                );
              },
            ),
            SideButton(
                tr('Decline', 'পারব না'), () => Navigator.of(context).pop()),
          ],
        ),
      );
}

class EligibilityScreen extends StatefulWidget {
  const EligibilityScreen({super.key});

  @override
  State<EligibilityScreen> createState() => _EligibilityScreenState();
}

class _EligibilityScreenState extends State<EligibilityScreen> {
  final age = TextEditingController();
  final weight = TextEditingController();
  final days = TextEditingController();
  bool unwell = false;
  bool? passed;

  @override
  void initState() {
    super.initState();
    final profile = donorProfile.value;
    if (profile != null) {
      age.text = profile.age.toString();
      weight.text = profile.weightKg.toString();
      if (profile.lastDonationAt != null)
        days.text = DateUtils.dateOnly(DateTime.now())
            .difference(DateUtils.dateOnly(profile.lastDonationAt!))
            .inDays
            .toString();
    }
  }

  @override
  void dispose() {
    age.dispose();
    weight.dispose();
    days.dispose();
    super.dispose();
  }

  void check() {
    FocusScope.of(context).unfocus();
    final a = int.tryParse(age.text);
    final w = double.tryParse(weight.text);
    final d = days.text.trim().isEmpty ? 9999 : int.tryParse(days.text);
    if (a == null || w == null || d == null) {
      note(
          context,
          tr('Enter age and weight using English digits. Days are optional.',
              'ইংরেজি সংখ্যায় বয়স ও ওজন লিখুন। দিনের ঘর খালি রাখতে পারেন।'));
      return;
    }
    setState(
        () => passed = a >= 18 && a <= 65 && w >= 50 && d >= 90 && !unwell);
  }

  Widget number(TextEditingController c, String label) => _input(
      label,
      TextField(
        controller: c,
        keyboardType: TextInputType.number,
        onChanged: (_) => setState(() => passed = null),
        decoration: _inputBorder(),
      ));

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Eligibility check', 'যোগ্যতা যাচাই'),
          children: [
            number(age, tr('Age', 'বয়স')),
            number(weight, tr('Weight (kg)', 'ওজন (কেজি)')),
            number(
                days,
                tr('Days since last donation (blank if never)',
                    'শেষ রক্তদানের পর কত দিন (না দিলে খালি)')),
            SwitchListTile(
              title: Text(tr('Recent illness or medication?',
                  'সম্প্রতি অসুস্থতা বা ওষুধ?')),
              value: unwell,
              onChanged: (v) => setState(() {
                unwell = v;
                passed = null;
              }),
            ),
            if (passed != null)
              Panel(
                child: Text(passed!
                    ? tr('You may be eligible. Medical staff decide.',
                        'আপনি যোগ্য হতে পারেন। চূড়ান্ত সিদ্ধান্ত চিকিৎসাকর্মীর।')
                    : tr('Please wait and ask a doctor.',
                        'অপেক্ষা করুন এবং চিকিৎসকের পরামর্শ নিন।')),
              ),
            MainButton(tr('Check', 'যাচাই করুন'), check),
            Text(tr('Demo preview. Nothing is saved.',
                'ডেমো। কোনো তথ্য সংরক্ষণ হয় না।')),
          ],
        ),
      );
}

String _donorGenderLabel(String gender) => switch (gender) {
      'Woman' => tr('Female', 'নারী'),
      'Man' => tr('Male', 'পুরুষ'),
      'Other' => tr('Other', 'অন্যান্য'),
      _ => tr('Prefer not to say', 'উল্লেখ করতে চাই না'),
    };

DateTime? _parseDonorDate(String value) {
  final match =
      RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$').firstMatch(value.trim());
  if (match == null) return null;
  final day = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final year = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  if (date.day != day || date.month != month || date.year != year) return null;
  if (date.isAfter(DateTime.now())) return null;
  return date;
}

class DonorProfileSetupScreen extends StatefulWidget {
  const DonorProfileSetupScreen({super.key, required this.name});

  final String name;

  @override
  State<DonorProfileSetupScreen> createState() =>
      _DonorProfileSetupScreenState();
}

class _DonorProfileSetupScreenState extends State<DonorProfileSetupScreen> {
  late final TextEditingController name;
  late final TextEditingController age;
  late final TextEditingController weight;
  late final TextEditingController area;
  late final TextEditingController lastDonation;
  late String gender;
  late String group;
  late bool unknownGroup;
  late bool neverDonated;
  bool samplePhotoAttached = false;

  @override
  void initState() {
    super.initState();
    final existing = donorProfile.value;
    samplePhotoAttached = existing?.photo != null;
    name = TextEditingController(text: existing?.name ?? widget.name);
    age = TextEditingController(text: existing?.age.toString() ?? '');
    weight = TextEditingController(text: existing?.weightKg.toString() ?? '');
    area = TextEditingController(text: existing?.area ?? '');
    lastDonation = TextEditingController();
    gender = existing?.gender ?? 'Prefer not to say';
    unknownGroup = existing?.bloodGroup == 'Unknown';
    group = groups.contains(existing?.bloodGroup) ? existing!.bloodGroup : '';
    neverDonated = existing?.lastDonationAt == null;
    if (!neverDonated) {
      final date = existing!.lastDonationAt!;
      lastDonation.text =
          '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    }
  }

  @override
  void dispose() {
    name.dispose();
    age.dispose();
    weight.dispose();
    area.dispose();
    lastDonation.dispose();
    super.dispose();
  }

  void continueToHealthQuestions() {
    final parsedAge = int.tryParse(age.text.trim());
    final parsedWeight = double.tryParse(weight.text.trim());
    if (name.text.trim().isEmpty ||
        parsedAge == null ||
        parsedWeight == null ||
        area.text.trim().isEmpty ||
        (!unknownGroup && !groups.contains(group))) {
      note(
        context,
        tr('Enter your details, choose a blood group or unknown, and add your area.',
            'তথ্য লিখুন, রক্তের গ্রুপ বা অজানা নির্বাচন করুন এবং এলাকা দিন।'),
      );
      return;
    }
    if (parsedAge < 18 || parsedAge > 65 || parsedWeight < 50) {
      note(
        context,
        tr(
          'Demo profile requirements: age 18–65 and weight at least 50 kg.',
          'ডেমো প্রোফাইলের শর্ত: বয়স ১৮–৬৫ এবং ওজন কমপক্ষে ৫০ কেজি।',
        ),
      );
      return;
    }
    if (!neverDonated && _parseDonorDate(lastDonation.text) == null) {
      note(
        context,
        tr('Enter a valid past date as DD/MM/YYYY.',
            'অতীতের সঠিক তারিখ দিন: DD/MM/YYYY।'),
      );
      return;
    }
    final previous = donorProfile.value;
    donorProfile.value =
        (previous ?? DonorProfile.sample(widget.name)).copyWith(
      photo: samplePhotoAttached ? previous?.photo ?? 0 : null,
      replacePhoto: true,
      replaceLastDonationAt: true,
      name: name.text.trim(),
      age: parsedAge,
      weightKg: parsedWeight,
      gender: gender,
      bloodGroup: unknownGroup ? 'Unknown' : group,
      area: area.text.trim(),
      lastDonationAt: neverDonated ? null : _parseDonorDate(lastDonation.text),
      healthAnswers: previous?.healthAnswers ?? const [],
      availability: previous?.availability ?? DonorAvailability.available,
    );
    go(context, const DonorHealthQuestionsScreen());
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Your donor profile', 'আপনার দাতা প্রোফাইল'),
          children: [
            Panel(
              child: Row(
                children: [
                  StatusChip(label: tr('Demo', 'ডেমো')),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('Step 1 of 2 · Optional · Demo data stays in memory.',
                          '২টির মধ্যে ধাপ ১ · ঐচ্ছিক · ডেমো তথ্য মেমরিতে থাকে।'),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () =>
                    setState(() => samplePhotoAttached = !samplePhotoAttached),
                child: Row(
                  children: [
                    Icon(
                      samplePhotoAttached
                          ? Icons.check_circle_outline
                          : Icons.add_a_photo_outlined,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        samplePhotoAttached
                            ? tr('Sample photo selected (Demo)',
                                'নমুনা ছবি বেছে নেওয়া হয়েছে (ডেমো)')
                            : tr('Add optional profile photo (Demo)',
                                'ঐচ্ছিক প্রোফাইল ছবি যোগ করুন (ডেমো)'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _input(
              tr('Name', 'নাম'),
              TextField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: _inputBorder(tr('Your name', 'আপনার নাম')),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: _input(
                    tr('Age (18–65)', 'বয়স (১৮–৬৫)'),
                    TextField(
                      controller: age,
                      keyboardType: TextInputType.number,
                      decoration: _inputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _input(
                    tr('Weight (min. 50 kg)', 'ওজন (কমপক্ষে ৫০ কেজি)'),
                    TextField(
                      controller: weight,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: _inputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            _input(
              tr('Gender', 'লিঙ্গ'),
              DropdownButtonFormField<String>(
                initialValue: gender,
                decoration: _inputBorder(),
                items: [
                  for (final option in [
                    'Woman',
                    'Man',
                    'Other',
                    'Prefer not to say',
                  ])
                    DropdownMenuItem(
                      value: option,
                      child: Text(_donorGenderLabel(option)),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => gender = value);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                tr('Blood group', 'রক্তের গ্রুপ'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (!unknownGroup)
              GroupPicker(
                group,
                (value) => setState(() {
                  group = value;
                  unknownGroup = false;
                }),
              ),
            const SizedBox(height: 8),
            FilterChip(
              label: Text(tr(
                'I don’t know my group yet',
                'আমি এখনো রক্তের গ্রুপ জানি না',
              )),
              selected: unknownGroup,
              onSelected: (value) => setState(() => unknownGroup = value),
            ),
            _input(
              tr('Area or upazila', 'এলাকা বা উপজেলা'),
              TextField(
                controller: area,
                decoration: _inputBorder(tr('e.g. Dhanmondi, Dhaka (sample)',
                    'যেমন ধানমন্ডি, ঢাকা (নমুনা)')),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Never donated before', 'আগে কখনো রক্ত দিইনি')),
              value: neverDonated,
              onChanged: (value) => setState(() => neverDonated = value),
            ),
            if (!neverDonated)
              _input(
                tr('Last donation date', 'শেষ রক্তদানের তারিখ'),
                TextField(
                  controller: lastDonation,
                  keyboardType: TextInputType.datetime,
                  decoration: _inputBorder('DD/MM/YYYY'),
                ),
              ),
            MainButton(
              tr('Next: health questions', 'পরবর্তী: স্বাস্থ্যবিষয়ক প্রশ্ন'),
              continueToHealthQuestions,
            ),
            SideButton(
              tr('Continue with sample details (Demo)',
                  'নমুনা তথ্য দিয়ে এগিয়ে যান (ডেমো)'),
              () {
                donorProfile.value = DonorProfile.sample(widget.name);
                go(context, const DonorHealthQuestionsScreen());
              },
            ),
          ],
        ),
      );
}

const _donorHealthQuestions = [
  ('Recent fever or illness?', 'সম্প্রতি জ্বর বা অসুস্থতা?'),
  ('Recent surgery or tattoo?', 'সম্প্রতি অস্ত্রোপচার বা ট্যাটু?'),
  ('Taking medication right now?', 'এখন কোনো ওষুধ নিচ্ছেন?'),
  (
    'Pregnancy, recent childbirth or breastfeeding?',
    'গর্ভাবস্থা, সাম্প্রতিক সন্তান জন্ম বা বুকের দুধ খাওয়ানো?'
  ),
  (
    'Chronic condition or recent travel that staff should know about?',
    'দীর্ঘমেয়াদি অসুস্থতা বা সাম্প্রতিক ভ্রমণ সম্পর্কে কর্মীদের জানানো দরকার?'
  ),
];

class DonorHealthQuestionsScreen extends StatefulWidget {
  const DonorHealthQuestionsScreen({super.key});

  @override
  State<DonorHealthQuestionsScreen> createState() =>
      _DonorHealthQuestionsScreenState();
}

class _DonorHealthQuestionsScreenState
    extends State<DonorHealthQuestionsScreen> {
  final answers = List<bool?>.filled(_donorHealthQuestions.length, null);

  void finish() {
    if (answers.any((answer) => answer == null)) {
      note(
        context,
        tr('Please answer each question.', 'প্রতিটি প্রশ্নের উত্তর দিন।'),
      );
      return;
    }
    final current = donorProfile.value ?? DonorProfile.sample('Donor');
    final updated = current.copyWith(
        healthAnswers:
            answers.map((answer) => answer!).toList(growable: false));
    donorProfile.value = updated;
    go(
      context,
      donorMayDonate(updated)
          ? DonorHomeScreen(name: updated.name)
          : const DonorNotEligibleScreen(),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Health check', 'স্বাস্থ্য যাচাই'),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(label: tr('Demo', 'ডেমো')),
                  const SizedBox(height: 8),
                  Text(tr(
                    'Step 2 of 2 · Answers stay in memory only.',
                    '২টির মধ্যে ধাপ ২ · উত্তর শুধু মেমরিতে থাকে।',
                  )),
                ],
              ),
            ),
            for (var index = 0; index < _donorHealthQuestions.length; index++)
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(
                        _donorHealthQuestions[index].$1,
                        _donorHealthQuestions[index].$2,
                      ),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final answer in [true, false])
                          ChoiceChip(
                            label: Text(
                                answer ? tr('Yes', 'হ্যাঁ') : tr('No', 'না')),
                            selected: answers[index] == answer,
                            onSelected: (_) =>
                                setState(() => answers[index] = answer),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            Panel(
              child: Text(tr(
                'This quick demo check is not medical advice or clearance. Final eligibility is decided by medical staff.',
                'এই সংক্ষিপ্ত ডেমো যাচাই চিকিৎসা পরামর্শ বা অনুমোদন নয়। চূড়ান্ত যোগ্যতা চিকিৎসাকর্মীরা নির্ধারণ করবেন।',
              )),
            ),
            MainButton(tr('Finish', 'শেষ করুন'), finish),
          ],
        ),
      );
}

class DonorNotEligibleScreen extends StatelessWidget {
  const DonorNotEligibleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = donorProfile.value ?? DonorProfile.sample('Donor');
    final messages = <String>[];
    if (profile.age < 18 || profile.age > 65) {
      messages.add(tr(
        'Your age needs a medical staff review.',
        'আপনার বয়স চিকিৎসাকর্মীর পর্যালোচনা প্রয়োজন।',
      ));
    }
    if (profile.weightKg < 50) {
      messages.add(tr(
        'Your weight needs a medical staff review.',
        'আপনার ওজন চিকিৎসাকর্মীর পর্যালোচনা প্রয়োজন।',
      ));
    }
    if (profile.lastDonationAt != null &&
        DateTime.now().difference(profile.lastDonationAt!).inDays < 90) {
      messages.add(tr(
        'There may not have been enough time since your last donation.',
        'শেষ রক্তদানের পর পর্যাপ্ত সময় নাও পেরিয়ে থাকতে পারে।',
      ));
    }
    if (profile.healthAnswers.any((answer) => answer)) {
      messages.add(tr(
        'One or more answers need a medical staff review.',
        'এক বা একাধিক উত্তরের জন্য চিকিৎসাকর্মীর পর্যালোচনা দরকার।',
      ));
    }
    return Live(
      (context) => Screen(
        title: tr('Not eligible yet', 'এখনো যোগ্য নন'),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StatusChip(label: tr('Demo', 'ডেমো')),
                const SizedBox(height: 10),
                Text(
                  tr(
                    'Thank you for wanting to help.',
                    'সাহায্য করতে চাওয়ার জন্য ধন্যবাদ।',
                  ),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(tr(
                  'Please wait before donating and check with medical staff.',
                  'রক্তদানের আগে অপেক্ষা করুন এবং চিকিৎসাকর্মীর পরামর্শ নিন।',
                )),
                if (messages.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final message in messages) Text('• $message'),
                ],
              ],
            ),
          ),
          MainButton(
            tr('Read the eligibility guide', 'যোগ্যতার নির্দেশিকা দেখুন'),
            () => go(context, const EligibilityScreen()),
          ),
          SideButton(
            tr('Update my answers', 'আমার উত্তর হালনাগাদ করুন'),
            () => go(context, const DonorHealthQuestionsScreen()),
          ),
          SideButton(
            tr('Help in another way: share a request',
                'অন্যভাবে সাহায্য করুন: অনুরোধ শেয়ার করুন'),
            () {
              final request = bloodRequestFeed.value.first;
              shareRequestOnWhatsApp(
                context,
                group: request.group,
                units: request.units,
                hospital: request.hospital,
                location: request.location,
              );
            },
          ),
        ],
      ),
    );
  }
}

String _availabilityLabel(DonorAvailability availability) =>
    switch (availability) {
      DonorAvailability.available => tr('Available', 'উপলভ্য'),
      DonorAvailability.busy => tr('Busy', 'ব্যস্ত'),
      DonorAvailability.unavailable => tr('Unavailable', 'অনুপলভ্য'),
    };

class DonorHomeScreen extends StatelessWidget {
  const DonorHomeScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<DonorProfile?>(
          valueListenable: donorProfile,
          builder: (context, storedProfile, _) {
            final profile = storedProfile ?? DonorProfile.sample(name);
            return ValueListenableBuilder<List<BloodRequestPost>>(
              valueListenable: bloodRequestFeed,
              builder: (context, feed, _) {
                final requests = profile.bloodGroup == 'Unknown'
                    ? <BloodRequestPost>[]
                    : feed
                        .where((request) =>
                            canDonate(profile.bloodGroup, request.group))
                        .toList();
                return Screen(
                  title: tr('Donor home', 'দাতার হোম'),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${tr('Hello', 'স্বাগতম')}, ${profile.name}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        StatusChip(label: tr('Demo', 'ডেমো')),
                      ],
                    ),
                    Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  tr('Availability', 'উপলভ্যতা'),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                              StatusChip(
                                  label:
                                      _availabilityLabel(profile.availability)),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final option in DonorAvailability.values)
                                ChoiceChip(
                                  label: Text(_availabilityLabel(option)),
                                  selected: profile.availability == option,
                                  onSelected: (_) => donorProfile.value =
                                      profile.copyWith(availability: option),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Panel(
                      child: Row(
                        children: [
                          Icon(
                            donorMayDonate(profile)
                                ? Icons.verified_outlined
                                : Icons.info_outline,
                            color: ShohayColors.crimson,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(tr(
                              donorMayDonate(profile)
                                  ? 'Quick check complete (demo). Medical staff confirm eligibility before every donation.'
                                  : 'Your pre-screen needs staff review or a wait period before you can respond.',
                              donorMayDonate(profile)
                                  ? 'দ্রুত যাচাই সম্পন্ন (ডেমো)। প্রতিবার রক্তদানের আগে চিকিৎসাকর্মীরা যোগ্যতা নিশ্চিত করবেন।'
                                  : 'সাড়া দেওয়ার আগে চিকিৎসাকর্মীর পর্যালোচনা বা অপেক্ষার সময় প্রয়োজন।',
                            )),
                          ),
                        ],
                      ),
                    ),
                    ValueListenableBuilder<BloodRequestPost?>(
                      valueListenable: activeDonorRequest,
                      builder: (context, activeRequest, _) =>
                          activeRequest == null
                              ? const SizedBox.shrink()
                              : Panel(
                                  child: ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(tr(
                                      'You have an active sample response',
                                      'আপনার একটি সক্রিয় নমুনা সাড়া আছে',
                                    )),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => go(
                                      context,
                                      AcceptedScreen(
                                        responding: true,
                                        request: activeRequest,
                                      ),
                                    ),
                                  ),
                                ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        tr('Nearby requests', 'কাছাকাছি অনুরোধ'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    if (profile.availability != DonorAvailability.available)
                      Panel(
                        child: Text(tr(
                          'You are not marked available. Change your status to Available to respond.',
                          'আপনাকে বর্তমানে উপলভ্য দেখানো হচ্ছে না। সাড়া দিতে উপলভ্য নির্বাচন করুন।',
                        )),
                      )
                    else if (!donorMayDonate(profile))
                      Panel(
                        child: Text(tr(
                          'Your pre-screen needs staff review or a wait period before you can respond.',
                          'সাড়া দেওয়ার আগে চিকিৎসাকর্মীর পর্যালোচনা বা অপেক্ষার সময় প্রয়োজন।',
                        )),
                      )
                    else if (profile.bloodGroup == 'Unknown')
                      Panel(
                        child: Text(tr(
                          'Add your blood group to see compatible sample requests.',
                          'উপযুক্ত নমুনা অনুরোধ দেখতে রক্তের গ্রুপ যোগ করুন।',
                        )),
                      )
                    else if (requests.isEmpty)
                      Panel(
                        child: Text(tr(
                          'No compatible sample requests right now.',
                          'এই মুহূর্তে উপযুক্ত নমুনা অনুরোধ নেই।',
                        )),
                      )
                    else
                      for (final request in requests.take(3))
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      tr(
                                        '${request.group} needed · ${request.units} unit(s)',
                                        '${request.group} প্রয়োজন · ${request.units} ব্যাগ',
                                      ),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  StatusChip(
                                    label: request.isSample
                                        ? tr('Sample', 'নমুনা')
                                        : tr('Demo', 'ডেমো'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${_donorHospitalName(request.hospital)}\n'
                                '${request.location == null ? tr('Area not shared', 'এলাকা শেয়ার করা হয়নি') : _donorAreaName(request.location!)}',
                              ),
                              const SizedBox(height: 8),
                              SideButton(
                                tr('View request', 'অনুরোধ দেখুন'),
                                () => go(
                                    context, RespondScreen(request: request)),
                              ),
                            ],
                          ),
                        ),
                    MainButton(
                      tr('My history and profile', 'আমার ইতিহাস ও প্রোফাইল'),
                      () => go(context, DonorHistoryScreen(name: profile.name)),
                    ),
                    SideButton(
                      tr('Edit profile', 'প্রোফাইল সম্পাদনা'),
                      () => go(
                        context,
                        DonorProfileSetupScreen(name: profile.name),
                      ),
                    ),
                    SideButton(
                      tr('Medical info checker', 'স্বাস্থ্যতথ্য যাচাই'),
                      () => go(context, const EligibilityScreen()),
                    ),
                    Text(tr(
                      'Sample requests only. Availability and responses are not sent or saved remotely.',
                      'শুধু নমুনা অনুরোধ। উপলভ্যতা ও সাড়া দূরবর্তীভাবে পাঠানো বা সংরক্ষণ করা হয় না।',
                    )),
                  ],
                );
              },
            );
          },
        ),
      );
}

class DonorThankYouScreen extends StatelessWidget {
  const DonorThankYouScreen({super.key, this.request});

  final BloodRequestPost? request;

  void showCertificate(BuildContext context) {
    final profile = donorProfile.value ?? DonorProfile.sample('Donor');
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Certificate preview (Demo)', 'সনদের প্রিভিউ (ডেমো)')),
        content: Text(
          '${tr('Volunteer blood donation', 'স্বেচ্ছায় রক্তদান')}\n'
          '${profile.name}\n'
          '${request?.hospital ?? tr('Sample hospital', 'নমুনা হাসপাতাল')}\n'
          '${tr('No certificate is issued or saved.', 'কোনো সনদ তৈরি বা সংরক্ষণ করা হয় না।')}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close', 'বন্ধ করুন')),
          ),
        ],
      ),
    );
  }

  void showAftercare(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Aftercare', 'পরবর্তী যত্ন')),
        content: Text(tr(
          'Follow the hospital staff’s instructions. Rest before leaving, and tell staff if you feel unwell.',
          'হাসপাতালের কর্মীদের নির্দেশনা অনুসরণ করুন। যাওয়ার আগে বিশ্রাম নিন এবং অসুস্থ বোধ করলে কর্মীদের জানান।',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Close', 'বন্ধ করুন')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) {
          final profile = donorProfile.value ?? DonorProfile.sample('Donor');
          return Screen(
            title: tr('Thank you for saving lives',
                'জীবন বাঁচাতে সাহায্যের জন্য ধন্যবাদ'),
            children: [
              Panel(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? ShohayColors.darkCard
                        : const Color(0xFFFFF8E8),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xFF60414A)
                          : const Color(0xFFE6C97A),
                    ),
                  ),
                  child: Column(
                    children: [
                      StatusChip(
                        label: tr('Demo certificate', 'ডেমো সনদ'),
                      ),
                      const SizedBox(height: 12),
                      const Icon(Icons.workspace_premium_outlined,
                          size: 44, color: ShohayColors.crimson),
                      const SizedBox(height: 8),
                      Text(
                        tr('Volunteer blood donation', 'স্বেচ্ছায় রক্তদান'),
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        '${request?.hospital ?? tr('Sample hospital', 'নমুনা হাসপাতাল')}\n'
                        '${tr('Shohay · sample certificate', 'সহায় · নমুনা সনদ')}',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              Panel(
                child: Text(tr(
                  'Your donation may help someone in need. This is a sample certificate, not an official medical record.',
                  'আপনার রক্তদান কারও উপকারে আসতে পারে। এটি নমুনা সনদ, কোনো সরকারি চিকিৎসা নথি নয়।',
                )),
              ),
              MainButton(
                tr('Share certificate (demo)', 'সনদ শেয়ার করুন (ডেমো)'),
                () => showCertificate(context),
              ),
              SideButton(
                tr('Aftercare tips', 'পরবর্তী যত্নের পরামর্শ'),
                () => showAftercare(context),
              ),
              SideButton(
                tr('My history and profile', 'আমার ইতিহাস ও প্রোফাইল'),
                () => go(
                  context,
                  DonorHistoryScreen(name: profile.name),
                ),
              ),
              MainButton(
                tr('Back to donor home', 'দাতার হোমে ফিরুন'),
                () {
                  final name = donorProfile.value?.name ?? 'Donor';
                  Navigator.of(context).pushAndRemoveUntil(
                    _route(context, DonorHomeScreen(name: name)),
                    (route) => false,
                  );
                },
              ),
            ],
          );
        },
      );
}

class DonorHistoryScreen extends StatelessWidget {
  const DonorHistoryScreen({super.key, required this.name});

  final String name;

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<List<DonorDonation>>(
          valueListenable: donorDonationHistory,
          builder: (context, records, _) {
            final profile = donorProfile.value ?? DonorProfile.sample(name);
            return Screen(
              title: tr('My donations', 'আমার রক্তদান'),
              children: [
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('${records.length} donations · sample',
                            '${records.length}টি রক্তদান · নমুনা'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(tr(
                        'History is held in memory and clears when the app closes.',
                        'ইতিহাস মেমরিতে থাকে এবং অ্যাপ বন্ধ হলে মুছে যায়।',
                      )),
                    ],
                  ),
                ),
                for (final record in records)
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${record.group} · ${_donorHospitalName(record.hospital)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            StatusChip(
                              label: record.isSample
                                  ? tr('Sample', 'নমুনা')
                                  : tr('Demo', 'ডেমো'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${tr('Date', 'তারিখ')}: ${_date(record.donatedAt)}',
                        ),
                      ],
                    ),
                  ),
                MainButton(
                  tr('Edit profile and health answers',
                      'প্রোফাইল ও স্বাস্থ্য উত্তর সম্পাদনা'),
                  () => go(
                    context,
                    DonorProfileSetupScreen(name: profile.name),
                  ),
                ),
                SideButton(
                  tr('Medical info checker', 'স্বাস্থ্যতথ্য যাচাই'),
                  () => go(context, const EligibilityScreen()),
                ),
                SideButton(
                  tr('Availability settings', 'উপলভ্যতার সেটিংস'),
                  () => go(context, DonorHomeScreen(name: profile.name)),
                ),
              ],
            );
          },
        ),
      );
}

class HospitalScreen extends StatefulWidget {
  const HospitalScreen({super.key});

  @override
  State<HospitalScreen> createState() => _HospitalScreenState();
}

class _HospitalScreenState extends State<HospitalScreen> {
  String query = '';

  @override
  Widget build(BuildContext context) => Live(
        (context) {
          final hospitals = [
            (
              name: tr(
                'Dhanmondi Community Hospital (sample)',
                'ধানমন্ডি কমিউনিটি হাসপাতাল (নমুনা)',
              ),
              area: tr('Bakshibazar, Dhaka', 'বকশীবাজার, ঢাকা'),
              hours: tr('Open 24 hours', '২৪ ঘণ্টা খোলা'),
            ),
            (
              name: tr(
                'Rose City Blood Center (sample)',
                'রোজ সিটি ব্লাড সেন্টার (নমুনা)',
              ),
              area: tr('Moghbazar, Dhaka', 'মগবাজার, ঢাকা'),
              hours: tr('Open 9 am–8 pm', 'সকাল ৯টা–রাত ৮টা খোলা'),
            ),
            (
              name: tr(
                  'Uttara Blood Bank (sample)', 'উত্তরা ব্লাড ব্যাংক (নমুনা)'),
              area: tr('Uttara, Dhaka', 'উত্তরা, ঢাকা'),
              hours: tr('Open 24 hours', '২৪ ঘণ্টা খোলা'),
            ),
          ].where((hospital) {
            final term = query.trim().toLowerCase();
            return term.isEmpty ||
                hospital.name.toLowerCase().contains(term) ||
                hospital.area.toLowerCase().contains(term);
          }).toList();

          return Screen(
            title: tr('Hospitals and blood banks', 'হাসপাতাল ও ব্লাড ব্যাংক'),
            children: [
              Panel(
                child: TextField(
                  decoration: _inputBorder(
                    tr('Search name or Dhaka area',
                        'নাম বা ঢাকার এলাকা খুঁজুন'),
                  ).copyWith(prefixIcon: const Icon(Icons.search)),
                  onChanged: (value) => setState(() => query = value),
                ),
              ),
              for (final hospital in hospitals)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.local_hospital_outlined),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              hospital.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          StatusChip(label: tr('Sample', 'নমুনা')),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('${hospital.area}\n${hospital.hours}'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          SideButton(
                            tr('Call preview', 'কলের প্রিভিউ'),
                            () => note(
                              context,
                              tr(
                                'Demo only. No phone call is placed.',
                                'শুধু ডেমো। কোনো ফোন কল করা হয় না।',
                              ),
                            ),
                          ),
                          SideButton(
                            tr('Directions preview', 'দিকনির্দেশনার প্রিভিউ'),
                            () => note(
                              context,
                              tr(
                                'Demo directions only. No map app is opened.',
                                'শুধু ডেমো দিকনির্দেশনা। কোনো মানচিত্র অ্যাপ খোলা হয় না।',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (hospitals.isEmpty)
                Panel(
                  child: Text(tr(
                    'No sample hospitals match that search.',
                    'এই খোঁজে কোনো নমুনা হাসপাতাল মেলেনি।',
                  )),
                ),
              Text(tr(
                'Directory details are fictional samples. Confirm availability directly with a hospital.',
                'ডিরেক্টরির তথ্য কাল্পনিক নমুনা। হাসপাতালের সঙ্গে সরাসরি যোগাযোগ করে নিশ্চিত হোন।',
              )),
            ],
          );
        },
      );
}

class HospitalRegistrationScreen extends StatefulWidget {
  const HospitalRegistrationScreen({super.key, this.contactName = ''});

  final String contactName;

  @override
  State<HospitalRegistrationScreen> createState() =>
      _HospitalRegistrationScreenState();
}

class _HospitalRegistrationScreenState
    extends State<HospitalRegistrationScreen> {
  late final TextEditingController hospitalName;
  late final TextEditingController licenseId;
  late final TextEditingController contactName;
  late final TextEditingController phone;
  late final TextEditingController area;
  bool confirmedDemoData = false;
  bool sampleLicenseAttached = false;

  @override
  void initState() {
    super.initState();
    final existing = hospitalDemoProfile.value;
    hospitalName = TextEditingController(text: existing?.name ?? '');
    licenseId = TextEditingController(text: existing?.licenseId ?? '');
    contactName = TextEditingController(
      text: existing?.contactName ?? widget.contactName,
    );
    phone = TextEditingController(text: existing?.phone ?? '');
    area = TextEditingController(text: existing?.area ?? '');
  }

  @override
  void dispose() {
    hospitalName.dispose();
    licenseId.dispose();
    contactName.dispose();
    phone.dispose();
    area.dispose();
    super.dispose();
  }

  void submit() {
    if (hospitalName.text.trim().isEmpty ||
        licenseId.text.trim().isEmpty ||
        contactName.text.trim().isEmpty ||
        area.text.trim().isEmpty ||
        !_isValidBangladeshPhone(phone.text) ||
        !confirmedDemoData) {
      note(
        context,
        tr(
          'Complete each field, use a valid Bangladesh number and confirm the demo notice.',
          'সব তথ্য পূরণ করুন, সঠিক বাংলাদেশি নম্বর দিন এবং ডেমো বিজ্ঞপ্তিতে সম্মতি দিন।',
        ),
      );
      return;
    }

    hospitalDemoProfile.value = DemoHospitalProfile(
      name: hospitalName.text.trim(),
      licenseId: licenseId.text.trim(),
      contactName: contactName.text.trim(),
      phone: phone.text.trim(),
      area: area.text.trim(),
    );
    note(
      context,
      tr(
        'Sample registration saved in memory. No verification was requested.',
        'নমুনা নিবন্ধন মেমরিতে রাখা হয়েছে। কোনো যাচাইয়ের অনুরোধ পাঠানো হয়নি।',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Register hospital or blood bank',
              'হাসপাতাল বা ব্লাড ব্যাংক নিবন্ধন'),
          children: [
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(label: tr('Demo only', 'শুধু ডেমো')),
                  const SizedBox(height: 8),
                  Text(tr(
                    'Use fictional sample details only. This form does not verify a facility or send information.',
                    'শুধু কাল্পনিক নমুনা তথ্য দিন। এই ফর্ম কোনো প্রতিষ্ঠান যাচাই বা তথ্য পাঠায় না।',
                  )),
                ],
              ),
            ),
            _input(
              tr('Hospital or blood bank name',
                  'হাসপাতাল বা ব্লাড ব্যাংকের নাম'),
              TextField(
                controller: hospitalName,
                textCapitalization: TextCapitalization.words,
                decoration: _inputBorder(
                  tr('e.g. Dhanmondi Community Hospital',
                      'যেমন ধানমন্ডি কমিউনিটি হাসপাতাল'),
                ),
              ),
            ),
            _input(
              tr('Sample license or registration ID',
                  'নমুনা লাইসেন্স বা নিবন্ধন নম্বর'),
              TextField(
                controller: licenseId,
                decoration: _inputBorder('HOSP-DEMO-001'),
              ),
            ),
            _input(
              tr('Contact person', 'যোগাযোগের ব্যক্তির নাম'),
              TextField(
                controller: contactName,
                textCapitalization: TextCapitalization.words,
                decoration: _inputBorder(),
              ),
            ),
            _input(
              tr('Contact phone', 'যোগাযোগের ফোন'),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: _inputBorder('+880 1XXX XXX XXX'),
              ),
            ),
            _input(
              tr('Area in Dhaka', 'ঢাকার এলাকা'),
              TextField(
                controller: area,
                textCapitalization: TextCapitalization.words,
                decoration: _inputBorder(
                  tr('e.g. Dhanmondi, Dhaka', 'যেমন ধানমন্ডি, ঢাকা'),
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(
                  () => sampleLicenseAttached = !sampleLicenseAttached),
              icon: Icon(
                sampleLicenseAttached
                    ? Icons.check_circle_outline
                    : Icons.attach_file,
              ),
              label: Text(
                sampleLicenseAttached
                    ? tr('Sample document attached (Demo)',
                        'নমুনা নথি যুক্ত হয়েছে (ডেমো)')
                    : tr('Attach a sample licence (Demo)',
                        'নমুনা লাইসেন্স যুক্ত করুন (ডেমো)'),
              ),
            ),
            Text(tr(
              'No real document is selected or uploaded.',
              'কোনো আসল নথি নির্বাচন বা আপলোড করা হয় না।',
            )),
            Panel(
              child: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: confirmedDemoData,
                onChanged: (value) =>
                    setState(() => confirmedDemoData = value ?? false),
                title: Text(tr(
                  'I understand this is a demo and not official verification.',
                  'আমি বুঝেছি এটি ডেমো, সরকারি যাচাই নয়।',
                )),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ),
            MainButton(
              tr('Save sample registration', 'নমুনা নিবন্ধন সংরক্ষণ'),
              submit,
            ),
            SideButton(
              tr('Open hospital dashboard preview',
                  'হাসপাতাল ড্যাশবোর্ড প্রিভিউ খুলুন'),
              () => go(context, HospitalDashboardScreen()),
            ),
            ValueListenableBuilder<DemoHospitalProfile?>(
              valueListenable: hospitalDemoProfile,
              builder: (context, profile, _) {
                if (profile == null) return const SizedBox.shrink();
                return Panel(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.pending_actions_outlined),
                    title: Text(profile.name),
                    subtitle: Text(
                      profile.demoApproved
                          ? tr(
                              'Demo approved only · not official verification',
                              'শুধু ডেমোতে অনুমোদিত · সরকারি যাচাই নয়',
                            )
                          : tr('Verification pending (demo)',
                              'যাচাই অপেক্ষমাণ (ডেমো)'),
                    ),
                    trailing: StatusChip(
                      label: tr('Sample', 'নমুনা'),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      );
}

class HospitalDashboardScreen extends StatelessWidget {
  const HospitalDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => Live(
        (context) => AnimatedBuilder(
          animation: Listenable.merge([
            hospitalDemoProfile,
            hospitalDemoStock,
            hospitalDemoCheckIns,
            hospitalDemoCamps,
            bloodRequestFeed,
          ]),
          builder: (context, _) {
            final profile = hospitalDemoProfile.value;
            final totalUnits = hospitalDemoStock.value.values.fold<int>(
              0,
              (total, units) => total + units,
            );
            return Screen(
              title: tr('Hospital dashboard', 'হাসপাতাল ড্যাশবোর্ড'),
              children: [
                Panel(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.local_hospital_outlined),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile?.name ??
                                  tr('Sample hospital account',
                                      'নমুনা হাসপাতাল অ্যাকাউন্ট'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              profile == null
                                  ? tr('Not registered (demo)',
                                      'নিবন্ধিত নয় (ডেমো)')
                                  : profile.demoApproved
                                      ? tr(
                                          'Demo approved · not official verification',
                                          'ডেমোতে অনুমোদিত · সরকারি যাচাই নয়',
                                        )
                                      : tr(
                                          'Verification pending (demo)',
                                          'যাচাই অপেক্ষমাণ (ডেমো)',
                                        ),
                            ),
                          ],
                        ),
                      ),
                      StatusChip(label: tr('Demo', 'ডেমো')),
                    ],
                  ),
                ),
                Panel(
                  child: Text(tr(
                    'No patient records or real facility data are connected. Every count and action here is a local sample.',
                    'কোনো রোগীর নথি বা বাস্তব প্রতিষ্ঠানের তথ্য যুক্ত নেই। এখানে সব গণনা ও কার্যক্রম স্থানীয় নমুনা।',
                  )),
                ),
                if (profile == null)
                  MainButton(
                    tr('Register sample hospital', 'নমুনা হাসপাতাল নিবন্ধন'),
                    () => go(context, const HospitalRegistrationScreen()),
                  )
                else
                  SideButton(
                    tr('Edit sample registration', 'নমুনা নিবন্ধন সম্পাদনা'),
                    () => go(
                      context,
                      HospitalRegistrationScreen(
                        contactName: profile.contactName,
                      ),
                    ),
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HospitalMetric(
                      label: tr('Feed requests', 'ফিডের অনুরোধ'),
                      value: bloodRequestFeed.value.length.toString(),
                    ),
                    _HospitalMetric(
                      label: tr('Sample units', 'নমুনা ব্যাগ'),
                      value: totalUnits.toString(),
                    ),
                    _HospitalMetric(
                      label: tr('Check-ins', 'চেক-ইন'),
                      value: hospitalDemoCheckIns.value.length.toString(),
                    ),
                    _HospitalMetric(
                      label: tr('Camps created', 'তৈরি ক্যাম্প'),
                      value: hospitalDemoCamps.value.length.toString(),
                    ),
                  ],
                ),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Sample stock by group',
                            'গ্রুপ অনুযায়ী নমুনা মজুত'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final group in groups)
                            Chip(
                              label: Text(
                                '$group · ${hospitalDemoStock.value[group] ?? 0}',
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                MainButton(
                  tr('Update sample stock', 'নমুনা মজুত হালনাগাদ'),
                  () => go(context, const HospitalStockScreen()),
                ),
                SideButton(
                  tr('Record donor check-in (demo)',
                      'দাতার চেক-ইন নথিভুক্ত করুন (ডেমো)'),
                  () => go(context, const HospitalCheckInScreen()),
                ),
                SideButton(
                  tr('Create a sample camp', 'নমুনা ক্যাম্প তৈরি'),
                  () => go(context, const HospitalCampCreateScreen()),
                ),
              ],
            );
          },
        ),
      );
}

class _HospitalMetric extends StatelessWidget {
  const _HospitalMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 145,
        child: Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: ShohayColors.crimson,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Text(label),
            ],
          ),
        ),
      );
}

class HospitalStockScreen extends StatefulWidget {
  const HospitalStockScreen({super.key});

  @override
  State<HospitalStockScreen> createState() => _HospitalStockScreenState();
}

class _HospitalStockScreenState extends State<HospitalStockScreen> {
  final TextEditingController units = TextEditingController();
  String selectedGroup = groups.first;

  @override
  void initState() {
    super.initState();
    units.text = (hospitalDemoStock.value[selectedGroup] ?? 0).toString();
  }

  @override
  void dispose() {
    units.dispose();
    super.dispose();
  }

  void save() {
    final count = int.tryParse(units.text.trim());
    if (count == null || count < 0) {
      note(
        context,
        tr('Enter a whole number of 0 or more.',
            '০ বা তার বেশি পূর্ণসংখ্যা লিখুন।'),
      );
      return;
    }

    hospitalDemoStock.value = {
      ...hospitalDemoStock.value,
      selectedGroup: count,
    };
    note(
      context,
      tr(
        'Sample stock updated in memory only.',
        'নমুনা মজুত শুধু মেমরিতে হালনাগাদ হয়েছে।',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<Map<String, int>>(
          valueListenable: hospitalDemoStock,
          builder: (context, stock, _) => Screen(
            title: tr('Update sample stock', 'নমুনা মজুত হালনাগাদ'),
            children: [
              Panel(
                child: Text(tr(
                  'Sample inventory only. These values are not real blood availability and are not shared with patients.',
                  'শুধু নমুনা মজুত। এগুলো বাস্তব রক্তের প্রাপ্যতা নয় এবং রোগীদের সঙ্গে শেয়ার হয় না।',
                )),
              ),
              _input(
                tr('Blood group', 'রক্তের গ্রুপ'),
                DropdownButtonFormField<String>(
                  initialValue: selectedGroup,
                  decoration: _inputBorder(),
                  items: [
                    for (final group in groups)
                      DropdownMenuItem(value: group, child: Text(group)),
                  ],
                  onChanged: (group) {
                    if (group == null) return;
                    setState(() {
                      selectedGroup = group;
                      units.text = (stock[group] ?? 0).toString();
                    });
                  },
                ),
              ),
              _input(
                tr('Sample units', 'নমুনা ব্যাগ'),
                TextField(
                  controller: units,
                  keyboardType: TextInputType.number,
                  decoration: _inputBorder(
                    tr('Enter 0 or more', '০ বা তার বেশি লিখুন'),
                  ),
                ),
              ),
              MainButton(
                tr('Save sample stock', 'নমুনা মজুত সংরক্ষণ'),
                save,
              ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Current sample inventory', 'বর্তমান নমুনা মজুত'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    for (final group in groups)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(group),
                        trailing: StatusChip(
                          label:
                              '${stock[group] ?? 0} ${tr('units · sample', 'ব্যাগ · নমুনা')}',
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

class HospitalCheckInScreen extends StatefulWidget {
  const HospitalCheckInScreen({super.key});

  @override
  State<HospitalCheckInScreen> createState() => _HospitalCheckInScreenState();
}

class _HospitalCheckInScreenState extends State<HospitalCheckInScreen> {
  String donorName = donors.first.name;

  String get donorGroup =>
      donors.firstWhere((donor) => donor.name == donorName).group;

  void checkIn() {
    hospitalDemoCheckIns.value = [
      DemoHospitalCheckIn(
        donorName: donorName,
        bloodGroup: donorGroup,
        checkedInAt: DateTime.now(),
      ),
      ...hospitalDemoCheckIns.value,
    ];
    note(
      context,
      tr(
        'Sample check-in added to this session only.',
        'নমুনা চেক-ইন শুধু এই সেশনে যোগ হয়েছে।',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<List<DemoHospitalCheckIn>>(
          valueListenable: hospitalDemoCheckIns,
          builder: (context, checkIns, _) => Screen(
            title: tr('Donor check-in (demo)', 'দাতা চেক-ইন (ডেমো)'),
            children: [
              Panel(
                child: Text(tr(
                  'This records a sample arrival only. It is not consent, medical screening, donation confirmation or a patient record.',
                  'এটি শুধু নমুনা আগমন নথিভুক্ত করে। এটি সম্মতি, স্বাস্থ্য যাচাই, রক্তদান নিশ্চিতকরণ বা রোগীর নথি নয়।',
                )),
              ),
              _input(
                tr('Choose sample donor', 'নমুনা দাতা বেছে নিন'),
                DropdownButtonFormField<String>(
                  initialValue: donorName,
                  decoration: _inputBorder(),
                  items: [
                    for (final donor in donors)
                      DropdownMenuItem(
                        value: donor.name,
                        child: Text('${donor.name} · ${donor.group}'),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => donorName = value);
                  },
                ),
              ),
              MainButton(
                tr('Record sample arrival', 'নমুনা আগমন নথিভুক্ত করুন'),
                checkIn,
              ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Recent demo check-ins', 'সাম্প্রতিক ডেমো চেক-ইন'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    if (checkIns.isEmpty)
                      Text(tr(
                        'No check-ins recorded in this session.',
                        'এই সেশনে কোনো চেক-ইন নেই।',
                      ))
                    else
                      for (final entry in checkIns.take(8))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.person_pin_circle_outlined),
                          title: Text(entry.donorName),
                          subtitle: Text(
                            '${entry.bloodGroup} · '
                            '${TimeOfDay.fromDateTime(entry.checkedInAt).format(context)}',
                          ),
                          trailing: StatusChip(
                            label: tr('Demo', 'ডেমো'),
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

class HospitalCampCreateScreen extends StatefulWidget {
  const HospitalCampCreateScreen({super.key});

  @override
  State<HospitalCampCreateScreen> createState() =>
      _HospitalCampCreateScreenState();
}

class _HospitalCampCreateScreenState extends State<HospitalCampCreateScreen> {
  final TextEditingController title = TextEditingController();
  final TextEditingController area = TextEditingController();
  final TextEditingController date = TextEditingController();
  final TextEditingController time = TextEditingController();

  @override
  void dispose() {
    title.dispose();
    area.dispose();
    date.dispose();
    time.dispose();
    super.dispose();
  }

  void createCamp() {
    if (title.text.trim().isEmpty ||
        area.text.trim().isEmpty ||
        date.text.trim().isEmpty ||
        time.text.trim().isEmpty) {
      note(
        context,
        tr('Complete all camp fields.', 'ক্যাম্পের সব তথ্য পূরণ করুন।'),
      );
      return;
    }

    hospitalDemoCamps.value = [
      DemoHospitalCamp(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: title.text.trim(),
        area: area.text.trim(),
        date: date.text.trim(),
        time: time.text.trim(),
      ),
      ...hospitalDemoCamps.value,
    ];
    title.clear();
    area.clear();
    date.clear();
    time.clear();
    note(
      context,
      tr(
        'Sample camp added in memory. No event was published.',
        'নমুনা ক্যাম্প মেমরিতে যোগ হয়েছে। কোনো অনুষ্ঠান প্রকাশ করা হয়নি।',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<List<DemoHospitalCamp>>(
          valueListenable: hospitalDemoCamps,
          builder: (context, camps, _) => Screen(
            title: tr('Create a sample camp', 'নমুনা ক্যাম্প তৈরি'),
            children: [
              Panel(
                child: Text(tr(
                  'Create a local event preview. It will not be published, registered or shared.',
                  'স্থানীয় অনুষ্ঠান প্রিভিউ তৈরি করুন। এটি প্রকাশ, নিবন্ধন বা শেয়ার হবে না।',
                )),
              ),
              _input(
                tr('Camp name', 'ক্যাম্পের নাম'),
                TextField(
                  controller: title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _inputBorder(
                    tr('Community camp (sample)', 'কমিউনিটি ক্যাম্প (নমুনা)'),
                  ),
                ),
              ),
              _input(
                tr('Area in Dhaka', 'ঢাকার এলাকা'),
                TextField(
                  controller: area,
                  textCapitalization: TextCapitalization.words,
                  decoration: _inputBorder(
                    tr('e.g. Mirpur, Dhaka', 'যেমন মিরপুর, ঢাকা'),
                  ),
                ),
              ),
              _input(
                tr('Date', 'তারিখ'),
                TextField(
                  controller: date,
                  decoration: _inputBorder(
                    tr('e.g. 15 Dec 2026', 'যেমন ১৫ ডিসেম্বর ২০২৬'),
                  ),
                ),
              ),
              _input(
                tr('Time', 'সময়'),
                TextField(
                  controller: time,
                  decoration: _inputBorder(
                    tr('e.g. 10 am–3 pm', 'যেমন সকাল ১০টা–বিকেল ৩টা'),
                  ),
                ),
              ),
              MainButton(
                tr('Add camp preview', 'ক্যাম্প প্রিভিউ যোগ করুন'),
                createCamp,
              ),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('Created in this session', 'এই সেশনে তৈরি'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    if (camps.isEmpty)
                      Text(tr(
                        'No hospital camps created yet.',
                        'এখনো কোনো হাসপাতাল ক্যাম্প তৈরি হয়নি।',
                      ))
                    else
                      for (final camp in camps)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.event_outlined),
                          title: Text(camp.title),
                          subtitle: Text(
                            '${camp.area} · ${camp.date} · ${camp.time}',
                          ),
                          trailing: StatusChip(
                            label: tr('Sample', 'নমুনা'),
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

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _broadcastController = TextEditingController();
  String _selectedSection = 'Dashboard';
  final GlobalKey _overviewKey = GlobalKey();
  final GlobalKey _searchSectionKey = GlobalKey();
  final GlobalKey _hospitalSectionKey = GlobalKey();
  final GlobalKey _reportsSectionKey = GlobalKey();
  final GlobalKey _broadcastSectionKey = GlobalKey();
  final GlobalKey _exportSectionKey = GlobalKey();

  void _selectSection(String section, BuildContext context) {
    setState(() => _selectedSection = section);
    final target = switch (section) {
      'Users' || 'Requests' => _searchSectionKey,
      'Reports' => _reportsSectionKey,
      'Hospitals' => _hospitalSectionKey,
      'Broadcast' => _broadcastSectionKey,
      'Export' => _exportSectionKey,
      _ => _overviewKey,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final targetContext = target.currentContext;
      if (targetContext == null) return;
      Scrollable.ensureVisible(
        targetContext,
        duration:
            _still(context) ? Duration.zero : const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) adminWideDemo.value = true;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      adminWideDemo.value = false;
    });
    _searchController.dispose();
    _broadcastController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => AnimatedBuilder(
          animation: Listenable.merge([
            hospitalDemoProfile,
            hospitalDemoStock,
            hospitalDemoCheckIns,
            hospitalDemoCamps,
            bloodRequestFeed,
            demoReports,
            blockedDemoUsers,
          ]),
          builder: (context, _) {
            final profile = hospitalDemoProfile.value;
            final pendingVerification =
                profile != null && !profile.demoApproved;
            final dashboard = Screen(
              title:
                  tr('Admin dashboard preview', 'অ্যাডমিন ড্যাশবোর্ড প্রিভিউ'),
              children: [
                Panel(
                  key: _overviewKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusChip(
                          label: tr('Demo · no admin access',
                              'ডেমো · অ্যাডমিন প্রবেশাধিকার নেই')),
                      const SizedBox(height: 8),
                      Text(tr(
                        'This is a public frontend preview, not a protected admin tool. It has no real user data and cannot moderate live accounts.',
                        'এটি উন্মুক্ত ফ্রন্টএন্ড প্রিভিউ, সুরক্ষিত অ্যাডমিন টুল নয়। এখানে বাস্তব ব্যবহারকারীর তথ্য নেই এবং সক্রিয় অ্যাকাউন্ট পরিচালনা করা যায় না।',
                      )),
                    ],
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _HospitalMetric(
                      label: tr('Active donors', 'সক্রিয় দাতা'),
                      value: '120',
                    ),
                    _HospitalMetric(
                      label: tr('Requests fulfilled', 'পূরণ হওয়া অনুরোধ'),
                      value: '18 / 24',
                    ),
                    _HospitalMetric(
                      label: tr('Median response', 'মাঝারি সাড়ার সময়'),
                      value: '14 min',
                    ),
                    _HospitalMetric(
                      label: tr('Areas covered', 'সেবার এলাকা'),
                      value: '3',
                    ),
                  ],
                ),
                Panel(
                  key: _searchSectionKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('User and request search (sample)',
                            'ব্যবহারকারী ও অনুরোধ খুঁজুন (নমুনা)'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: _inputBorder(
                          tr('Search sample names or requests',
                              'নমুনা নাম বা অনুরোধ খুঁজুন'),
                        ),
                      ),
                      ..._adminSearchResults(_searchController.text)
                          .map((result) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.search),
                                title: Text(result),
                                subtitle: Text(
                                  tr('Sample result', 'নমুনা ফলাফল'),
                                ),
                              )),
                      if (_searchController.text.isNotEmpty &&
                          _adminSearchResults(_searchController.text).isEmpty)
                        Text(tr(
                          'No sample results found.',
                          'কোনো নমুনা ফলাফল পাওয়া যায়নি।',
                        )),
                      Text(tr(
                        'Search is local to this screen; no live accounts are queried.',
                        'অনুসন্ধান শুধু এই স্ক্রিনে; কোনো সক্রিয় অ্যাকাউন্ট খোঁজা হয় না।',
                      )),
                    ],
                  ),
                ),
                Panel(
                  key: _hospitalSectionKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Hospital verification sample',
                            'হাসপাতাল যাচাইয়ের নমুনা'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      if (profile == null)
                        Text(tr(
                          'No sample hospital registration has been submitted.',
                          'কোনো নমুনা হাসপাতাল নিবন্ধন জমা হয়নি।',
                        ))
                      else ...[
                        Text(
                          '${profile.name} · ${profile.area}\n'
                          '${profile.demoApproved ? tr('Demo approved; not official', 'ডেমোতে অনুমোদিত; সরকারি নয়') : tr('Pending demo review', 'ডেমো পর্যালোচনা অপেক্ষমাণ')}',
                        ),
                        const SizedBox(height: 8),
                        MainButton(
                          pendingVerification
                              ? tr('Approve in demo only',
                                  'শুধু ডেমোতে অনুমোদন করুন')
                              : tr('Return to pending (demo)',
                                  'ডেমোতে অপেক্ষমাণ করুন'),
                          () => hospitalDemoProfile.value = profile.copyWith(
                            demoApproved: !profile.demoApproved,
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => note(
                                context,
                                tr(
                                  'Sample document preview only; no file is opened.',
                                  'শুধু নমুনা নথির প্রিভিউ; কোনো ফাইল খোলা হয় না।',
                                ),
                              ),
                              icon: const Icon(Icons.description_outlined),
                              label: Text(tr(
                                'View document (sample)',
                                'নথি দেখুন (নমুনা)',
                              )),
                            ),
                            TextButton(
                              onPressed: () => hospitalDemoProfile.value =
                                  profile.copyWith(demoApproved: false),
                              child: Text(
                                  tr('Reject (Demo)', 'প্রত্যাখ্যান (ডেমো)')),
                            ),
                          ],
                        ),
                      ],
                      SideButton(
                        tr('Open registration preview',
                            'নিবন্ধন প্রিভিউ খুলুন'),
                        () => go(
                          context,
                          HospitalRegistrationScreen(
                            contactName: profile?.contactName ?? 'Demo Admin',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Panel(
                  key: _reportsSectionKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Recent report samples', 'সাম্প্রতিক রিপোর্ট নমুনা'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      if (demoReports.value.isEmpty)
                        Text(tr(
                          'No reports have been added during this session.',
                          'এই সেশনে কোনো রিপোর্ট যোগ হয়নি।',
                        ))
                      else
                        for (final report in demoReports.value.reversed.take(5))
                          Column(
                            children: [
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.flag_outlined),
                                title: Text(
                                  '${report.reportedUser} · ${tr(report.reason, _reportReasonBengali(report.reason))}',
                                ),
                                subtitle: Text(tr(
                                  'Demo report · not sent',
                                  'ডেমো রিপোর্ট · পাঠানো হয়নি',
                                )),
                              ),
                              Wrap(
                                spacing: 4,
                                children: [
                                  for (final action in [
                                    'Review',
                                    'Suspend',
                                    'Ban',
                                    'Remove',
                                    'Dismiss',
                                  ])
                                    TextButton(
                                      onPressed: () => note(
                                        context,
                                        tr(
                                          '$action recorded in demo only.',
                                          'ডেমোতেই $action নথিভুক্ত হয়েছে।',
                                        ),
                                      ),
                                      child: Text(tr(
                                        action,
                                        action == 'Review'
                                            ? 'পর্যালোচনা'
                                            : action == 'Suspend'
                                                ? 'সাময়িক বন্ধ'
                                                : action == 'Ban'
                                                    ? 'নিষিদ্ধ'
                                                    : action == 'Remove'
                                                        ? 'সরান'
                                                        : 'বাতিল',
                                      )),
                                    ),
                                ],
                              ),
                            ],
                          ),
                    ],
                  ),
                ),
                Panel(
                  key: _broadcastSectionKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Broadcast alert (Demo)', 'সতর্কতা পাঠান (ডেমো)'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextField(
                        controller: _broadcastController,
                        decoration: _inputBorder(
                          tr('Sample alert message', 'নমুনা সতর্কবার্তা'),
                        ),
                      ),
                      MainButton(
                        tr('Preview broadcast', 'সম্প্রচারের প্রিভিউ'),
                        () => note(
                          context,
                          tr(
                            'Demo broadcast preview only. Nothing was sent.',
                            'শুধু ডেমো সম্প্রচারের প্রিভিউ। কিছু পাঠানো হয়নি।',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SideButton(
                  key: _exportSectionKey,
                  tr('Export report (Demo)', 'রিপোর্ট রপ্তানি (ডেমো)'),
                  () => note(
                    context,
                    tr(
                      'Export preview only. No file was generated.',
                      'শুধু রপ্তানি প্রিভিউ। কোনো ফাইল তৈরি হয়নি।',
                    ),
                  ),
                ),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('Secure login screen (Demo)',
                            'নিরাপদ প্রবেশ (ডেমো)'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(tr(
                        'Visual preview only; this public frontend has no admin authentication.',
                        'শুধু ভিজ্যুয়াল প্রিভিউ; এই উন্মুক্ত ফ্রন্টএন্ডে অ্যাডমিন লগইন নেই।',
                      )),
                      TextField(
                        decoration: _inputBorder(
                          tr('Admin email (sample)', 'অ্যাডমিন ইমেইল (নমুনা)'),
                        ),
                        keyboardType: TextInputType.emailAddress,
                      ),
                      TextField(
                        decoration: _inputBorder(
                          tr('Password (sample)', 'পাসওয়ার্ড (নমুনা)'),
                        ),
                        obscureText: true,
                      ),
                      TextField(
                        decoration: _inputBorder(
                          tr('One-time code (sample)', 'একবারের কোড (নমুনা)'),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      MainButton(
                        tr('Sign in (Demo)', 'প্রবেশ করুন (ডেমো)'),
                        () => note(
                          context,
                          tr(
                            'Demo only. No sign-in was performed.',
                            'শুধু ডেমো। কোনো লগইন করা হয়নি।',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SideButton(
                  tr('Review sample stock', 'নমুনা মজুত দেখুন'),
                  () => go(context, const HospitalStockScreen()),
                ),
                SideButton(
                  tr('Return to hospital dashboard',
                      'হাসপাতাল ড্যাশবোর্ডে ফিরুন'),
                  () => go(context, const HospitalDashboardScreen()),
                ),
              ],
            );
            if (MediaQuery.sizeOf(context).width < 800) return dashboard;
            final sections = [
              ('Dashboard', 'ড্যাশবোর্ড'),
              ('Users', 'ব্যবহারকারী'),
              ('Requests', 'অনুরোধ'),
              ('Reports', 'রিপোর্ট'),
              ('Hospitals', 'হাসপাতাল'),
              ('Broadcast', 'সম্প্রচার'),
              ('Export', 'রপ্তানি'),
            ];
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 190,
                  child: Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          tr('Admin demo', 'অ্যাডমিন ডেমো'),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        for (final section in sections)
                          ListTile(
                            selected: _selectedSection == section.$1,
                            title: Text(tr(section.$1, section.$2)),
                            onTap: () => _selectSection(section.$1, context),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: dashboard),
              ],
            );
          },
        ),
      );
}

List<String> _adminSearchResults(String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return const [];
  final entries = [
    for (final donor in donors)
      '${donor.name} · ${donor.group} · ${donor.km} km',
    for (final request in bloodRequestFeed.value)
      '${request.requester} · ${request.group} · ${request.hospital}',
    for (final report in demoReports.value)
      '${report.reportedUser} · ${report.reason}',
  ];
  return entries
      .where((entry) => entry.toLowerCase().contains(normalized))
      .take(8)
      .toList();
}

String _reportReasonBengali(String reason) => switch (reason) {
      'Fake request' => 'ভুয়া অনুরোধ',
      'Asked for money' => 'টাকা চেয়েছে',
      'Suspicious request' => 'সন্দেহজনক অনুরোধ',
      'Harassment' => 'হয়রানি',
      'Spam' => 'স্প্যাম',
      'Incorrect information' => 'ভুল তথ্য',
      'Other' => 'অন্যান্য',
      _ => reason,
    };

class _SampleCamp {
  const _SampleCamp({
    required this.id,
    required this.title,
    required this.area,
    required this.date,
    required this.host,
  });

  final String id;
  final String title;
  final String area;
  final String date;
  final String host;
}

class CampsEventsScreen extends StatefulWidget {
  const CampsEventsScreen({super.key});

  @override
  State<CampsEventsScreen> createState() => _CampsEventsScreenState();
}

class _CampsEventsScreenState extends State<CampsEventsScreen> {
  final Set<String> registered = {};

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<List<DemoHospitalCamp>>(
          valueListenable: hospitalDemoCamps,
          builder: (context, hospitalCamps, _) {
            final events = [
              _SampleCamp(
                id: 'camp-dhanmondi',
                title: tr(
                  'Community blood donation camp',
                  'কমিউনিটি রক্তদান ক্যাম্প',
                ),
                area: tr('Dhanmondi, Dhaka', 'ধানমন্ডি, ঢাকা'),
                date: tr(
                  'Friday · 10 am–4 pm (sample)',
                  'শুক্রবার · সকাল ১০টা–বিকেল ৪টা (নমুনা)',
                ),
                host: tr('Shohay Community (sample)', 'সহায় কমিউনিটি (নমুনা)'),
              ),
              _SampleCamp(
                id: 'camp-uttara',
                title: tr(
                    'University donor meet-up', 'বিশ্ববিদ্যালয় দাতা সমাবেশ'),
                area: tr('Uttara, Dhaka', 'উত্তরা, ঢাকা'),
                date: tr(
                  'Next Tuesday · 11 am–3 pm (sample)',
                  'আগামী মঙ্গলবার · সকাল ১১টা–বিকেল ৩টা (নমুনা)',
                ),
                host: tr(
                    'Volunteer Circle (sample)', 'ভলান্টিয়ার সার্কেল (নমুনা)'),
              ),
            ];
            events.addAll(
              hospitalCamps.map(
                (camp) => _SampleCamp(
                  id: camp.id,
                  title:
                      '${camp.title} (${tr('hospital demo', 'হাসপাতাল ডেমো')})',
                  area: camp.area,
                  date: '${camp.date} · ${camp.time}',
                  host: tr('Hospital-created sample', 'হাসপাতালের তৈরি নমুনা'),
                ),
              ),
            );

            return Screen(
              title:
                  tr('Donation camps and events', 'রক্তদান ক্যাম্প ও অনুষ্ঠান'),
              children: [
                Panel(
                  child: Text(tr(
                    'Explore sample events around Dhaka. Registration is a local demo preview only.',
                    'ঢাকার আশেপাশের নমুনা অনুষ্ঠান দেখুন। নিবন্ধন শুধু স্থানীয় ডেমো প্রিভিউ।',
                  )),
                ),
                for (final event in events)
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.event_outlined),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                event.title,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            StatusChip(label: tr('Sample', 'নমুনা')),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('${event.area}\n${event.date}\n${event.host}'),
                        const SizedBox(height: 10),
                        MainButton(
                          registered.contains(event.id)
                              ? tr('Interest noted (demo)',
                                  'আগ্রহ নথিভুক্ত (ডেমো)')
                              : tr('Register interest (demo)',
                                  'আগ্রহ জানান (ডেমো)'),
                          () => setState(() {
                            if (!registered.add(event.id)) {
                              registered.remove(event.id);
                            }
                          }),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      );
}

class _ChatMessage {
  const _ChatMessage(this.english, this.bengali, {this.fromMe = false});

  final String english;
  final String bengali;
  final bool fromMe;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController composer = TextEditingController();
  final Map<String, List<_ChatMessage>> messages = {
    'Donor A': [
      const _ChatMessage(
        'I can help. Is the request still active?',
        'আমি সাহায্য করতে পারি। অনুরোধটি কি এখনো সক্রিয়?',
      ),
    ],
    'Donor B': [
      const _ChatMessage(
        'Please share the hospital area.',
        'হাসপাতালের এলাকাটি জানাবেন।',
      ),
    ],
  };
  String selectedContact = 'Donor A';

  @override
  void dispose() {
    composer.dispose();
    super.dispose();
  }

  void send(String contact) {
    final text = composer.text.trim();
    if (text.isEmpty) return;
    setState(() {
      messages.putIfAbsent(contact, () => []);
      messages[contact]!.add(_ChatMessage(text, text, fromMe: true));
      composer.clear();
    });
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<Set<String>>(
          valueListenable: blockedDemoUsers,
          builder: (context, blocked, _) {
            final contacts = ['Donor A', 'Donor B']
                .where((contact) => !blocked.contains(contact))
                .toList();
            final activeContact = contacts.isEmpty
                ? null
                : contacts.contains(selectedContact)
                    ? selectedContact
                    : contacts.first;

            return Screen(
              title: tr('Demo chat', 'ডেমো চ্যাট'),
              children: [
                Panel(
                  child: Text(tr(
                    'Messages stay in memory on this screen. No message is sent to another person.',
                    'বার্তাগুলো এই স্ক্রিনের মেমরিতে থাকে। অন্য কারও কাছে বার্তা পাঠানো হয় না।',
                  )),
                ),
                if (activeContact != null) ...[
                  DropdownButtonFormField<String>(
                    initialValue: activeContact,
                    decoration: InputDecoration(
                      labelText: tr('Sample contact', 'নমুনা যোগাযোগ'),
                    ),
                    items: contacts
                        .map((contact) => DropdownMenuItem(
                              value: contact,
                              child: Text(contact),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => selectedContact = value);
                      }
                    },
                  ),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final message in messages[activeContact] ??
                            const <_ChatMessage>[])
                          Align(
                            alignment: message.fromMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 280),
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: message.fromMe
                                    ? Theme.of(context)
                                        .colorScheme
                                        .primaryContainer
                                    : Theme.of(context).colorScheme.surface,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                tr(message.english, message.bengali),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextField(
                    controller: composer,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => send(activeContact),
                    decoration: _inputBorder(
                      tr('Write a demo message', 'ডেমো বার্তা লিখুন'),
                    ),
                  ),
                  MainButton(
                    tr('Send in demo', 'ডেমোতে পাঠান'),
                    () => send(activeContact),
                  ),
                  SideButton(
                    tr('Voice call preview', 'ভয়েস কলের প্রিভিউ'),
                    () => go(
                      context,
                      VoiceCallScreen(contact: activeContact),
                    ),
                  ),
                  SideButton(
                    tr(
                      'Block this sample contact',
                      'এই নমুনা যোগাযোগ ব্লক করুন',
                    ),
                    () => blockedDemoUsers.value = {
                      ...blockedDemoUsers.value,
                      activeContact,
                    },
                  ),
                  SideButton(
                    tr('Report this contact', 'এই যোগাযোগ সম্পর্কে জানান'),
                    () => go(
                      context,
                      ReportScreen(reportedUser: activeContact),
                    ),
                  ),
                ] else
                  Column(
                    children: [
                      Panel(
                        child: Text(tr(
                          'All sample contacts are blocked.',
                          'সব নমুনা যোগাযোগ ব্লক করা হয়েছে।',
                        )),
                      ),
                      MainButton(
                        tr('Unblock sample contacts',
                            'নমুনা যোগাযোগ আনব্লক করুন'),
                        () => blockedDemoUsers.value =
                            blocked.difference({'Donor A', 'Donor B'}),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      );
}

class VoiceCallScreen extends StatefulWidget {
  const VoiceCallScreen({super.key, this.contact = 'Donor A'});

  final String contact;

  @override
  State<VoiceCallScreen> createState() => _VoiceCallScreenState();
}

class _VoiceCallScreenState extends State<VoiceCallScreen> {
  bool previewActive = false;
  bool muted = false;
  bool speakerOn = false;
  int elapsedSeconds = 0;
  Timer? _callTimer;

  void _toggleCall() {
    if (previewActive) {
      _callTimer?.cancel();
      setState(() {
        previewActive = false;
        elapsedSeconds = 0;
        muted = false;
        speakerOn = false;
      });
      return;
    }

    setState(() {
      previewActive = true;
      elapsedSeconds = 0;
    });
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && previewActive) {
        setState(() => elapsedSeconds++);
      }
    });
  }

  @override
  void dispose() {
    _callTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Voice call preview', 'ভয়েস কলের প্রিভিউ'),
          children: [
            Panel(
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 34,
                    child: Icon(Icons.person_outline, size: 36),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.contact,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  StatusChip(
                    label: previewActive
                        ? tr('Demo preview active', 'ডেমো প্রিভিউ চালু')
                        : tr('Not connected', 'সংযোগ করা হয়নি'),
                  ),
                  if (previewActive) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${(elapsedSeconds ~/ 60).toString().padLeft(2, '0')}:'
                      '${(elapsedSeconds % 60).toString().padLeft(2, '0')}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                ],
              ),
            ),
            Panel(
              child: Text(tr(
                'This screen simulates call controls only. It never requests microphone access or transmits audio.',
                'এই স্ক্রিনে শুধু কলের নিয়ন্ত্রণ অনুকরণ করা হয়। মাইক্রোফোনের অনুমতি চাওয়া বা অডিও পাঠানো হয় না।',
              )),
            ),
            MainButton(
              previewActive
                  ? tr('End demo call', 'ডেমো কল শেষ করুন')
                  : tr('Start demo call', 'ডেমো কল শুরু করুন'),
              _toggleCall,
            ),
            if (previewActive)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                children: [
                  FilterChip(
                    label: Text(tr('Mute', 'নিঃশব্দ')),
                    selected: muted,
                    onSelected: (value) => setState(() => muted = value),
                  ),
                  FilterChip(
                    label: Text(tr('Speaker', 'স্পিকার')),
                    selected: speakerOn,
                    onSelected: (value) => setState(() => speakerOn = value),
                  ),
                ],
              ),
            SideButton(
              tr('Message instead (Demo)', 'পরিবর্তে বার্তা (ডেমো)'),
              () => go(context, const ChatScreen()),
            ),
          ],
        ),
      );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) => Live(
        (context) => ValueListenableBuilder<bool>(
          valueListenable: sampleAlertsEnabled,
          builder: (context, enabled, _) => Screen(
            title: tr('Notifications', 'বিজ্ঞপ্তি'),
            children: [
              if (!enabled)
                Panel(
                  child: Text(tr(
                    'Sample alerts are turned off. Enable them in Settings to preview notifications.',
                    'নমুনা বিজ্ঞপ্তি বন্ধ আছে। প্রিভিউ দেখতে সেটিংসে চালু করুন।',
                  )),
                )
              else ...[
                _notification(
                  context,
                  Icons.bloodtype_outlined,
                  tr('Emergency: B+ near you', 'জরুরি: কাছাকাছি B+ রক্ত দরকার'),
                  tr('Dhanmondi, Dhaka · 2 km (sample)',
                      'ধানমন্ডি, ঢাকা · ২ কিমি (নমুনা)'),
                  () => go(
                    context,
                    RespondScreen(request: bloodRequestFeed.value.first),
                  ),
                ),
                _notification(
                  context,
                  Icons.volunteer_activism_outlined,
                  tr('Donor A accepted', 'দাতা A রাজি হয়েছেন'),
                  tr('Contact preview (sample)', 'যোগাযোগের প্রিভিউ (নমুনা)'),
                  () => go(
                    context,
                    AcceptedScreen(request: bloodRequestFeed.value.first),
                  ),
                ),
                _notification(
                  context,
                  Icons.task_alt_outlined,
                  tr('Request fulfilled', 'অনুরোধ পূরণ হয়েছে'),
                  tr('Thank your donors.', 'দাতাদের ধন্যবাদ জানান।'),
                  () => go(
                    context,
                    FulfilledScreen(request: bloodRequestFeed.value.first),
                  ),
                ),
                _notification(
                  context,
                  Icons.health_and_safety_outlined,
                  tr('Donation reminder', 'রক্তদানের স্মরণিকা'),
                  tr('Check your eligibility before donating.',
                      'রক্তদানের আগে যোগ্যতা যাচাই করুন।'),
                  () => go(context, const EligibilityScreen()),
                ),
                _notification(
                  context,
                  Icons.favorite_border,
                  tr('Thank you for donating', 'রক্তদানের জন্য ধন্যবাদ'),
                  tr('View your sample donation history.',
                      'নমুনা রক্তদানের ইতিহাস দেখুন।'),
                  () => go(
                    context,
                    DonorHistoryScreen(
                      name: donorProfile.value?.name ?? 'Donor',
                    ),
                  ),
                ),
                _notification(
                  context,
                  Icons.event_outlined,
                  tr('Donation camp nearby', 'কাছাকাছি রক্তদান ক্যাম্প'),
                  tr(
                    'Uttara, Dhaka · Friday (sample)',
                    'উত্তরা, ঢাকা · শুক্রবার (নমুনা)',
                  ),
                  () => go(context, const CampsEventsScreen()),
                ),
                _notification(
                  context,
                  Icons.health_and_safety_outlined,
                  tr('You may donate again soon',
                      'শিগগির আবার রক্ত দিতে পারেন'),
                  tr(
                    'Check with medical staff before donating (sample).',
                    'রক্তদানের আগে চিকিৎসাকর্মীর সঙ্গে কথা বলুন (নমুনা)।',
                  ),
                  () => go(context, const EligibilityScreen()),
                ),
              ],
              SideButton(
                tr('Notification settings', 'বিজ্ঞপ্তির সেটিংস'),
                () => go(context, const SettingsScreen()),
              ),
              Text(tr(
                'Sample alerts only. No push notifications are sent.',
                'শুধু নমুনা বিজ্ঞপ্তি। কোনো পুশ বিজ্ঞপ্তি পাঠানো হয় না।',
              )),
            ],
          ),
        ),
      );

  Widget _notification(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) =>
      Panel(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: StatusChip(label: tr('Sample', 'নমুনা')),
          onTap: onTap,
        ),
      );
}

class _CommunityPage extends StatelessWidget {
  const _CommunityPage(
      {required this.title, required this.children, required this.footer});
  final String title;
  final List<Widget> children;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final color = dark ? ShohayColors.darkCrimson : ShohayColors.crimson;
    final pulse =
        CustomPaint(size: const Size(38, 24), painter: _FirstRunEcg(color));
    return Scaffold(
      backgroundColor:
          dark ? ShohayColors.darkBackground : ShohayColors.paleRose,
      body: SafeArea(
          child: CustomPaint(
        painter: _FirstRunArtwork(isDark: dark, community: true),
        child: CustomScrollView(slivers: [
          SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              sliver: SliverList.list(children: [
                Row(children: [
                  const BackButton(),
                  const Spacer(),
                  pulse,
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                              dark
                                  ? 'assets/logo_dark.png'
                                  : 'assets/logo_light.png',
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover))),
                  pulse,
                  const Spacer(),
                  SizedBox(
                      width: 48,
                      child:
                          Icon(Icons.favorite_border, size: 18, color: color)),
                ]),
                Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                                color: ink, fontWeight: FontWeight.bold))),
                ...children,
              ])),
          SliverFillRemaining(
              hasScrollBody: false,
              child: Align(
                  alignment: Alignment.bottomCenter,
                  child: ClipPath(
                      clipper: const _FooterWave(),
                      child: ColoredBox(
                          color: dark
                              ? ShohayColors.crimsonDark
                              : ShohayColors.crimson,
                          child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 32, 20, 20),
                              child: SizedBox(
                                  width: double.infinity, child: footer)))))),
        ]),
      )),
    );
  }
}

class _FooterWave extends CustomClipper<Path> {
  const _FooterWave();
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 18)
    ..cubicTo(size.width * .4, -12, size.width * .66, 34, size.width, 8)
    ..lineTo(size.width, size.height)
    ..lineTo(0, size.height)
    ..close();
  @override
  bool shouldReclip(_FooterWave oldClipper) => false;
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill(this.label, this.onTap,
      {this.selected = false, this.icon, this.white = false});
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  final IconData? icon;
  final bool white;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
        decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: selected
                ? null
                : white || !dark
                    ? Colors.white
                    : ShohayColors.darkCard,
            gradient: selected
                ? const LinearGradient(
                    colors: [ShohayColors.crimson, ShohayColors.crimsonDark])
                : null),
        child: OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                foregroundColor: selected
                    ? Colors.white
                    : white
                        ? ShohayColors.maroonText
                        : ink,
                side: BorderSide(
                    color:
                        dark ? ShohayColors.darkCrimson : ShohayColors.crimson),
                shape: const StadiumBorder()),
            child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18),
                    const SizedBox(width: 6)
                  ],
                  Flexible(
                      child: Text(label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.bold))),
                ])));
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _logout() => Navigator.of(context)
      .pushAndRemoveUntil(_route(context, const LoginScreen()), (_) => false);

  Future<void> _confirmDeleteDemoData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Delete demo data?', 'ডেমো তথ্য মুছবেন?')),
        content: Text(tr(
          'This clears user-created sample data from this session only.',
          'এতে শুধু এই সেশনের তৈরি নমুনা তথ্য মুছে যাবে।',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('Cancel', 'বাতিল')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr('Delete demo data', 'ডেমো তথ্য মুছুন')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    donorProfile.value = null;
    activeDonorRequest.value = null;
    activeBloodRequest.value = null;
    blockedDemoUsers.value = {};
    demoReports.value = [];
    hospitalDemoProfile.value = null;
    hospitalDemoCheckIns.value = [];
    hospitalDemoCamps.value = [];
    bloodRequestFeed.value =
        bloodRequestFeed.value.where((post) => post.isSample).toList();
    donorDonationHistory.value = donorDonationHistory.value
        .where((donation) => donation.isSample)
        .toList();
    hospitalDemoStock.value = {..._initialHospitalStock};
    _alertRadiusKm = 5;
    _dailyAlertLimit = 3;
    largeTextMode.value = false;
    sampleAlertsEnabled.value = true;
    if (mounted) _logout();
  }

  void _editAlerts() {
    showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => StatefulBuilder(
            builder: (_, refresh) => SafeArea(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(tr('Alerts (Demo)', 'বিজ্ঞপ্তি (ডেমো)'),
                              style: Theme.of(context).textTheme.titleLarge),
                          Text(tr('Radius', 'পরিসর')),
                          Wrap(spacing: 8, children: [
                            for (final r in [5, 10, 20])
                              ChoiceChip(
                                  label: Text(tr('$r km', '$r কিমি')),
                                  selected: r == _alertRadiusKm,
                                  onSelected: (_) {
                                    setState(() => _alertRadiusKm = r);
                                    refresh(() {});
                                  })
                          ]),
                          Text(
                              tr('Daily alert limit', 'দৈনিক বিজ্ঞপ্তির সীমা')),
                          Wrap(spacing: 8, children: [
                            for (final n in [1, 2, 3, 4, 5])
                              ChoiceChip(
                                  label: Text('$n'),
                                  selected: n == _dailyAlertLimit,
                                  onSelected: (_) {
                                    setState(() => _dailyAlertLimit = n);
                                    refresh(() {});
                                  })
                          ]),
                          SwitchListTile(
                              title:
                                  Text(tr('Sample alerts', 'নমুনা বিজ্ঞপ্তি')),
                              value: sampleAlertsEnabled.value,
                              onChanged: (v) =>
                                  refresh(() => sampleAlertsEnabled.value = v)),
                          TextButton(
                              onPressed: () => Navigator.pop(sheet),
                              child: Text(tr('Done', 'শেষ'))),
                        ])))));
  }

  @override
  Widget build(BuildContext context) => Live((context) {
        Widget options(String title, List<Widget> pills) => Panel(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Row(children: [
                    for (var i = 0; i < pills.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(child: pills[i])
                    ]
                  ])
                ]));
        return _CommunityPage(
            title: tr('Settings', 'সেটিংস'),
            children: [
              options(tr('Language', 'ভাষা'), [
                _ChoicePill('বাংলা', () => bangla.value = true,
                    selected: bangla.value),
                _ChoicePill('English', () => bangla.value = false,
                    selected: !bangla.value)
              ]),
              options(tr('Appearance', 'প্রদর্শন'), [
                _ChoicePill(tr('Light', 'হালকা'), () => darkMode.value = false,
                    selected: !darkMode.value),
                _ChoicePill(tr('Dark', 'গাঢ়'), () => darkMode.value = true,
                    selected: darkMode.value),
                _ChoicePill(tr('Large text', 'বড় লেখা'),
                    () => largeTextMode.value = !largeTextMode.value,
                    selected: largeTextMode.value)
              ]),
              Panel(
                  child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: _editAlerts,
                      title: Text(tr('Alerts (Demo)', 'বিজ্ঞপ্তি (ডেমো)')),
                      subtitle: Text([
                        tr('Radius $_alertRadiusKm km · Quiet hours 11 pm–7 am',
                            'পরিসর $_alertRadiusKm কিমি · নীরব সময় রাত ১১টা–সকাল ৭টা'),
                        tr('Categories: emergency, camps, reminders',
                            'ধরন: জরুরি, ক্যাম্প, স্মরণিকা'),
                        tr('Daily alert limit: $_dailyAlertLimit',
                            'দৈনিক বিজ্ঞপ্তির সীমা: $_dailyAlertLimit')
                      ].join('\n')))),
              for (final action in <(String, VoidCallback)>[
                (
                  tr('Privacy and consent', 'গোপনীয়তা ও সম্মতি'),
                  () => go(context, const PrivacyScreen())
                ),
                (
                  tr('Blocked users', 'ব্লক করা ব্যবহারকারী'),
                  () => go(context, const _BlockedUsersScreen())
                ),
                (
                  tr('Account recovery', 'অ্যাকাউন্ট পুনরুদ্ধার'),
                  () => go(context, const _RecoveryScreen())
                ),
                (tr('Log out', 'লগ আউট'), _logout),
              ])
                Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _ChoicePill(action.$1, action.$2)),
            ],
            footer: _ChoicePill(
                tr('Delete account and my data',
                    'অ্যাকাউন্ট ও আমার তথ্য মুছুন'),
                _confirmDeleteDemoData,
                white: true));
      });
}

class _BlockedUsersScreen extends StatelessWidget {
  const _BlockedUsersScreen();
  @override
  Widget build(BuildContext context) =>
      Live((context) => ValueListenableBuilder<Set<String>>(
          valueListenable: blockedDemoUsers,
          builder: (_, users, __) => Screen(
                  title: tr('Blocked users', 'ব্লক করা ব্যবহারকারী'),
                  children: [
                    if (users.isEmpty)
                      Text(tr('No users blocked.', 'কাউকে ব্লক করা হয়নি।')),
                    for (final user in users)
                      Panel(
                          child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              title:
                                  Text(tr('$user (sample)', '$user (নমুনা)')),
                              trailing: TextButton(
                                  child: Text(tr('Unblock', 'আনব্লক')),
                                  onPressed: () => blockedDemoUsers.value = {
                                        ...users
                                      }..remove(user)))),
                  ])));
}

class _RecoveryScreen extends StatelessWidget {
  const _RecoveryScreen();
  @override
  Widget build(BuildContext context) => Live((context) =>
      Screen(title: tr('Account recovery', 'অ্যাকাউন্ট পুনরুদ্ধার'), children: [
        Panel(
            child: Text(tr('Email recovery link (Demo)',
                'ইমেইলে পুনরুদ্ধার লিংক (ডেমো)'))),
        Panel(
            child: Text(tr(
                'SMS recovery code (Demo)', 'এসএমএসে পুনরুদ্ধার কোড (ডেমো)'))),
        Text(tr('Sample options only. No link or code is sent.',
            'শুধু নমুনা বিকল্প। কোনো লিংক বা কোড পাঠানো হয় না।')),
      ]));
}

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});
  @override
  Widget build(BuildContext context) => Live((context) {
        final lessons = [
          (
            tr('Who can donate?', 'কারা রক্ত দিতে পারেন?'),
            tr('Usually adults 18–65, about 50 kg or more, in good health.',
                'সাধারণত ১৮–৬৫ বছর বয়সী সুস্থ প্রাপ্তবয়স্করা, যাঁদের ওজন প্রায় ৫০ কেজি বা তার বেশি।')
          ),
          (
            tr('Myth: donating makes you permanently weak',
                'ভুল ধারণা: রক্ত দিলে স্থায়ী দুর্বলতা হয়'),
            tr('Fact: healthy donors recover. Rest and drink fluids.',
                'সত্য: সুস্থ দাতারা সেরে ওঠেন। বিশ্রাম নিন ও তরল পান করুন।')
          ),
          (
            tr('Aftercare', 'রক্তদানের পর যত্ন'),
            tr('Rest briefly, drink water, avoid heavy lifting that day. Tell staff if you feel unwell.',
                'কিছুক্ষণ বিশ্রাম নিন, পানি পান করুন ও সেদিন ভারী জিনিস তোলা এড়িয়ে চলুন। অসুস্থ লাগলে কর্মীদের জানান।')
          ),
          (
            tr('Never pay for blood', 'রক্তের জন্য কখনো টাকা দেবেন না'),
            tr('Report any payment request.', 'কেউ টাকা চাইলে অভিযোগ জানান।')
          ),
        ];
        return _CommunityPage(
            title: tr('Learn', 'জানুন'),
            children: [
              for (var i = 0; i < lessons.length; i++)
                _StaggeredEntrance(
                    delay: Duration(milliseconds: 70 * i),
                    child: Panel(
                        child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(lessons[i].$1,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            subtitle: Text(lessons[i].$2),
                            onTap: i == 3
                                ? () => go(
                                    context,
                                    const ReportScreen(
                                        initialReason: 'Asked for money'))
                                : null))),
            ],
            footer: Text(
                tr('Medical staff make the final decision.',
                    'চিকিৎসাকর্মীরাই চূড়ান্ত সিদ্ধান্ত নেন।'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)));
      });
}

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, this.reportedUser, this.initialReason});
  final String? reportedUser;
  final String? initialReason;
  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  late String? reason = widget.initialReason;
  String details = '';
  bool block = false;
  bool sent = false;
  Future<void> submit() async {
    if (reason == null || sent) return;
    final user = widget.reportedUser ?? 'Donor A';
    demoReports.value = [
      ...demoReports.value,
      DemoReport(
          reportedUser: user,
          reason: reason!,
          details: details.trim(),
          createdAt: DateTime.now())
    ];
    if (block) blockedDemoUsers.value = {...blockedDemoUsers.value, user};
    FocusScope.of(context).unfocus();
    setState(() => sent = true);
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (mounted && ModalRoute.of(context)?.isCurrent == true)
      Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Live((context) => _CommunityPage(
      title: tr('Report a problem', 'সমস্যা জানান'),
      children: [
        for (final item in [
          ('Fake request', 'ভুয়া অনুরোধ'),
          ('Asked for money', 'টাকা চেয়েছে'),
          ('Harassment', 'হয়রানি'),
          ('Spam', 'স্প্যাম')
        ])
          Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PressFeedback(
                  child: _ChoicePill(tr(item.$1, item.$2),
                      sent ? null : () => setState(() => reason = item.$1),
                      selected: reason == item.$1))),
        TextField(
            minLines: 2,
            maxLines: 4,
            enabled: !sent,
            onChanged: (v) => details = v,
            decoration: InputDecoration(
                filled: true,
                fillColor:
                    darkMode.value ? ShohayColors.darkCard : Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(ShohayRadii.card)),
                hintText:
                    tr('Add details (optional)', 'বিস্তারিত লিখুন (ঐচ্ছিক)'))),
        CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title:
                Text(tr('Block this user too', 'এই ব্যবহারকারীকেও ব্লক করুন')),
            value: block,
            onChanged: sent ? null : (v) => setState(() => block = v ?? false)),
      ],
      footer: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (reason == null)
          Text(tr('Choose a reason', 'একটি কারণ বেছে নিন'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white)),
        if (sent)
          Text(
              tr('Report sent (Demo). Thank you.',
                  'অভিযোগ পাঠানো হয়েছে (ডেমো)। ধন্যবাদ।'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white))
        else
          _ChoicePill(tr('Send report →', 'অভিযোগ পাঠান →'),
              reason == null ? null : submit,
              selected: reason != null),
      ])));
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => Live(
        (context) => Screen(
          title: tr('Privacy Policy', 'গোপনীয়তা নীতি'),
          children: [
            Panel(
              child: Text(tr(
                'This frontend-only demo may hold the sample details you enter in memory while it is open. It does not send them to a server or save them remotely. Closing the app clears session data.\n\n'
                    'A location is a fixed sample or text you choose to attach. It is not read from your device; no location permission is requested. Contact details are shown only in clearly marked demo previews.\n\n'
                    'You can clear user-created session data from Settings. For a real service, verify hospital details and share only information needed to coordinate care.',
                'এই ফ্রন্টএন্ড ডেমো খোলা থাকা অবস্থায় আপনার দেওয়া নমুনা তথ্য মেমরিতে রাখতে পারে। এগুলো সার্ভারে পাঠানো বা দূর থেকে সংরক্ষণ করা হয় না। অ্যাপ বন্ধ করলে সেশনের তথ্য মুছে যায়।\n\n'
                    'অবস্থান একটি নির্দিষ্ট নমুনা বা আপনার যুক্ত করা লেখা। এটি ডিভাইস থেকে পড়া হয় না; অবস্থানের অনুমতি চাওয়া হয় না। যোগাযোগের তথ্য শুধু স্পষ্টভাবে চিহ্নিত ডেমো প্রিভিউতে দেখানো হয়।\n\n'
                    'সেটিংস থেকে সেশনে তৈরি তথ্য মুছতে পারবেন। বাস্তব সেবায় হাসপাতালের তথ্য যাচাই করুন এবং চিকিৎসার সমন্বয়ে প্রয়োজনীয় তথ্যই শেয়ার করুন।',
              )),
            ),
          ],
        ),
      );
}
