part of 'main.dart';

const _divisions = {
  'Dhaka': 'ঢাকা',
  'Chattogram': 'চট্টগ্রাম',
  'Rajshahi': 'রাজশাহী',
  'Khulna': 'খুলনা',
  'Barishal': 'বরিশাল',
  'Sylhet': 'সিলেট',
  'Rangpur': 'রংপুর',
  'Mymensingh': 'ময়মনসিংহ',
};

String _profileDate(DateTime date) {
  const months = [
    ('Jan', 'জানু'),
    ('Feb', 'ফেব্রু'),
    ('Mar', 'মার্চ'),
    ('Apr', 'এপ্রি'),
    ('May', 'মে'),
    ('Jun', 'জুন'),
    ('Jul', 'জুল'),
    ('Aug', 'আগ'),
    ('Sep', 'সেপ্ট'),
    ('Oct', 'অক্টো'),
    ('Nov', 'নভে'),
    ('Dec', 'ডিসে')
  ];
  final month = months[date.month - 1];
  return '${date.day} ${tr(month.$1, month.$2)} ${date.year}';
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar(
      {required this.name, required this.photo, required this.size});
  final String name;
  final int? photo;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Theme.of(context).colorScheme.primary)),
      child: ClipOval(
          child: AnimatedSwitcher(
              duration: _still(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                      scale: animation.drive(Tween(begin: .86, end: 1.0)),
                      child: child)),
              child: DecoratedBox(
                  key: ValueKey(photo),
                  decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [
                    ShohayColors.crimson,
                    ShohayColors.crimsonDark
                  ])),
                  child: SizedBox.expand(
                      child: photo == null
                          ? Center(
                              child: Text(name.isEmpty ? '' : name.characters.first.toUpperCase(), style: TextStyle(color: Colors.white, fontSize: size * .39, fontWeight: FontWeight.bold)))
                          : CustomPaint(painter: _Portrait(photo!)))))));
}

class _Portrait extends CustomPainter {
  const _Portrait(this.index);
  final int index;
  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 100, size.height / 100);
    final paint = Paint();
    const shirts = [
      Color(0xff476779),
      Color(0xff913956),
      Color(0xff397569),
      Color(0xff864c33),
      Color(0xff635582),
      Color(0xff486699)
    ];
    const skins = [Color(0xffb87850), Color(0xffefbc91), Color(0xff915b40)];
    c.drawColor(ShohayColors.paleRose, BlendMode.src);
    c.drawOval(
        const Rect.fromLTWH(11, 67, 78, 70), paint..color = shirts[index]);
    c.drawOval(
        Rect.fromLTWH(index.isOdd ? 23 : 27, 13, index.isOdd ? 54 : 46,
            index.isOdd ? 65 : 44),
        paint..color = ShohayColors.maroonText);
    c.drawOval(
        const Rect.fromLTWH(31, 24, 38, 45), paint..color = skins[index % 3]);
    c.drawOval(Rect.fromLTWH(30, 16, index.isOdd ? 29 : 39, 18),
        paint..color = ShohayColors.maroonText);
    for (final x in [42.0, 58.0]) c.drawCircle(Offset(x, 45), 1.6, paint);
    c.drawArc(
        const Rect.fromLTWH(44, 48, 12, 9),
        0,
        math.pi,
        false,
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    c.restore();
  }

  @override
  bool shouldRepaint(_Portrait old) => index != old.index;
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.name});
  final String name;
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final form = GlobalKey<FormState>();
  DonorProfile? draft;
  String age = '', weight = '';
  bool get editing => draft != null;
  void edit(DonorProfile p) => setState(() {
        draft = p;
        age = p.age.toString();
        weight = p.weightKg.toString();
      });
  void save() {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    donorProfile.value = draft!.copyWith(
        name: draft!.name.trim(),
        age: int.parse(age.trim()),
        weightKg: double.parse(weight.trim()));
    setState(() => draft = null);
    note(
        context, tr('Profile saved (Demo)', 'প্রোফাইল সংরক্ষিত হয়েছে (ডেমো)'));
  }

  Future<void> photo(DonorProfile profile) async {
    bool grid = false;
    final result = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => StatefulBuilder(
            builder: (_, refresh) => SafeArea(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                          tr('Demo: no photo is uploaded or stored',
                              'ডেমো: কোনো ছবি আপলোড বা সংরক্ষণ করা হয় না'),
                          style: Theme.of(context).textTheme.titleMedium),
                      if (!grid) ...[
                        for (final action in [
                          (
                            Icons.photo_camera_outlined,
                            tr('Take photo (Demo)', 'ছবি তুলুন (ডেমো)')
                          ),
                          (
                            Icons.photo_library_outlined,
                            tr('Choose from gallery (Demo)',
                                'গ্যালারি থেকে বাছুন (ডেমো)')
                          )
                        ])
                          ListTile(
                              leading: Icon(action.$1),
                              title: Text(action.$2),
                              onTap: () => refresh(() => grid = true)),
                        ListTile(
                            leading: const Icon(Icons.delete_outline),
                            title: Text(tr('Remove photo', 'ছবি সরান')),
                            onTap: () => Navigator.pop(sheet, -1)),
                      ] else
                        GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 3,
                            childAspectRatio: 1.3,
                            children: [
                              for (int i = 0; i < 6; i++)
                                IconButton(
                                    tooltip: tr('Sample avatar ${i + 1}',
                                        'নমুনা অবতার ${i + 1}'),
                                    onPressed: () => Navigator.pop(sheet, i),
                                    icon: _ProfileAvatar(
                                        name: '', photo: i, size: 58)),
                            ]),
                    ])))));
    if (result == null || !mounted) return;
    final next = (draft ?? donorProfile.value ?? profile)
        .copyWith(photo: result < 0 ? null : result, replacePhoto: true);
    if (editing) {
      setState(() => draft = next);
    } else {
      donorProfile.value = next;
    }
  }

  Future<void> pickDate() async {
    final now = DateUtils.dateOnly(DateTime.now()), first = DateTime(2000);
    final old = draft!.lastDonationAt;
    final value = await showDatePicker(
        context: context,
        firstDate: first,
        lastDate: now,
        initialDate:
            old == null || old.isBefore(first) || old.isAfter(now) ? now : old,
        helpText: tr('Last donation date', 'শেষ রক্তদানের তারিখ'),
        cancelText: tr('Cancel', 'বাতিল'),
        confirmText: tr('Select', 'বাছুন'));
    if (mounted && value != null && editing)
      setState(() => draft =
          draft!.copyWith(lastDonationAt: value, replaceLastDonationAt: true));
  }

  Widget field(String label, String initial, ValueChanged<String> change,
          {TextInputType? type,
          String? helper,
          String? hint,
          String? suffix,
          String? Function(String?)? validate}) =>
      Padding(
          padding: const EdgeInsets.only(top: 12),
          child: TextFormField(
              key: ValueKey(label),
              initialValue: initial,
              keyboardType: type,
              onChanged: change,
              validator: validate,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              decoration: InputDecoration(
                  labelText: label,
                  hintText: hint,
                  helperText: helper,
                  helperMaxLines: 3,
                  errorMaxLines: 3,
                  suffixText: suffix,
                  border: const OutlineInputBorder())));
  Widget row(IconData icon, String label, String value) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label, style: Theme.of(context).textTheme.labelMedium),
      subtitle: Text(value.isEmpty ? tr('Add', 'যোগ করুন') : value,
          style: TextStyle(
              color: value.isEmpty ? Theme.of(context).hintColor : ink)));
  Widget card(int index, String title, List<Widget> children) =>
      _StaggeredEntrance(
          delay: Duration(milliseconds: 55 * index),
          child: Panel(
              child: AnimatedSize(
                  duration: _still(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  alignment: Alignment.topCenter,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        ...children
                      ]))));

  @override
  Widget build(BuildContext context) =>
      Live((context) => ValueListenableBuilder<DonorProfile?>(
          valueListenable: donorProfile,
          builder: (_, stored, __) {
            final p = draft ?? stored ?? DonorProfile.sample(widget.name);
            final name = tr('Name', 'নাম'),
                ageLabel = tr('Age', 'বয়স'),
                gender = tr('Gender', 'লিঙ্গ'),
                weightLabel = tr('Weight (kg)', 'ওজন (কেজি)'),
                group = tr('Blood group', 'রক্তের গ্রুপ'),
                date = tr('Last donation date', 'শেষ রক্তদানের তারিখ'),
                never = tr('Never donated', 'কখনো রক্ত দিইনি');
            final known = groups.contains(p.bloodGroup),
                last = p.lastDonationAt;
            final address = [
              _divisions.containsKey(p.division)
                  ? tr(p.division, _divisions[p.division]!)
                  : p.division,
              p.district,
              p.area,
              p.road
            ].where((s) => s.trim().isNotEmpty).join(', ');
            final count = [
              p.name.trim().isNotEmpty,
              p.age > 0,
              p.gender.isNotEmpty,
              p.weightKg > 0,
              p.photo != null,
              known,
              last != null,
              [p.division, p.district, p.area, p.road]
                  .every((s) => s.trim().isNotEmpty)
            ].where((v) => v).length;
            final groupText = known
                ? p.bloodGroup
                : tr('Blood group not set', 'রক্তের গ্রুপ দেওয়া হয়নি');
            return Screen(title: tr('Profile', 'প্রোফাইল'), children: [
              Form(
                  key: form,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _StaggeredEntrance(
                            child: CustomPaint(
                                painter: _FirstRunArtwork(
                                    isDark: darkMode.value, community: true),
                                child: Column(children: [
                                  Semantics(
                                      button: true,
                                      label: tr('Change profile picture',
                                          'প্রোফাইল ছবি বদলান'),
                                      child: InkWell(
                                          customBorder: const CircleBorder(),
                                          onTap: () => photo(p),
                                          child: Stack(children: [
                                            _ProfileAvatar(
                                                name: p.name,
                                                photo: p.photo,
                                                size: 104),
                                            const Positioned(
                                                right: 0,
                                                bottom: 0,
                                                child: CircleAvatar(
                                                    radius: 16,
                                                    backgroundColor:
                                                        ShohayColors.crimson,
                                                    child: Icon(
                                                        Icons
                                                            .camera_alt_outlined,
                                                        color: Colors.white,
                                                        size: 18))),
                                          ]))),
                                  Text(p.name,
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold)),
                                  Text(tr('Donor', 'রক্তদাতা')),
                                  StatusChip(label: groupText),
                                  const SizedBox(height: 8),
                                  Text(tr('Profile $count of 8 complete',
                                      'প্রোফাইলের ৮টির মধ্যে $countটি পূর্ণ')),
                                  TweenAnimationBuilder<double>(
                                      tween: Tween(begin: 0, end: count / 8),
                                      duration: _still(context)
                                          ? Duration.zero
                                          : const Duration(milliseconds: 300),
                                      builder: (_, v, __) =>
                                          LinearProgressIndicator(value: v)),
                                  const SizedBox(height: 12),
                                  if (editing)
                                    Row(children: [
                                      Expanded(
                                          child: _PressFeedback(
                                              child: _ChoicePill(
                                                  tr('Save', 'সংরক্ষণ'), save,
                                                  selected: true))),
                                      const SizedBox(width: 8),
                                      Expanded(
                                          child: _ChoicePill(
                                              tr('Cancel', 'বাতিল'),
                                              () =>
                                                  setState(() => draft = null)))
                                    ])
                                  else
                                    _PressFeedback(
                                        child: _ChoicePill(
                                            tr('Edit profile',
                                                'প্রোফাইল সম্পাদনা'),
                                            () => edit(p))),
                                ]))),
                        const SizedBox(height: 12),
                        Panel(
                            child: Text(
                                tr('Frontend demo profile',
                                    'ফ্রন্টএন্ড ডেমো প্রোফাইল'),
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelSmall)),
                        card(
                            1,
                            tr('Personal information', 'ব্যক্তিগত তথ্য'),
                            editing
                                ? [
                                    field(name, p.name,
                                        (s) => draft = draft!.copyWith(name: s),
                                        validate: (s) {
                                      final n =
                                          (s ?? '').trim().characters.length;
                                      return n < 2 || n > 40
                                          ? tr(
                                              'Enter a name with 2–40 characters',
                                              '২–৪০ অক্ষরের নাম লিখুন')
                                          : null;
                                    }),
                                    field(ageLabel, age, (s) => age = s,
                                        type: TextInputType.number,
                                        helper: tr(
                                            'Donors are usually 18 to 65',
                                            'রক্তদাতাদের বয়স সাধারণত ১৮ থেকে ৬৫'),
                                        validate: (s) {
                                      final n = int.tryParse(s?.trim() ?? '');
                                      return n == null || n < 18 || n > 65
                                          ? tr('Enter an age from 18 to 65',
                                              '১৮ থেকে ৬৫ বছরের বয়স লিখুন')
                                          : null;
                                    }),
                                    Text(gender),
                                    Wrap(spacing: 6, children: [
                                      for (final g in [
                                        'Man',
                                        'Woman',
                                        'Other',
                                        'Prefer not to say'
                                      ])
                                        ChoiceChip(
                                            label: Text(_donorGenderLabel(g)),
                                            selected: p.gender == g,
                                            onSelected: (_) => setState(() =>
                                                draft =
                                                    draft!.copyWith(gender: g)))
                                    ]),
                                    field(
                                        weightLabel, weight, (s) => weight = s,
                                        type: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        suffix: tr('kg', 'কেজি'),
                                        helper: tr(
                                            'Usually 50 kg or more to donate',
                                            'রক্তদানের জন্য সাধারণত ৫০ কেজি বা তার বেশি'),
                                        validate: (s) {
                                      final n =
                                          double.tryParse(s?.trim() ?? '');
                                      return n == null ||
                                              !n.isFinite ||
                                              n < 50 ||
                                              n > 200
                                          ? tr(
                                              'Enter a weight from 50 to 200 kg',
                                              '৫০ থেকে ২০০ কেজির মধ্যে ওজন লিখুন')
                                          : null;
                                    }),
                                  ]
                                : [
                                    row(Icons.person_outline, name, p.name),
                                    row(Icons.cake_outlined, ageLabel,
                                        '${p.age}'),
                                    row(Icons.people_outline, gender,
                                        _donorGenderLabel(p.gender)),
                                    row(Icons.monitor_weight_outlined,
                                        weightLabel, '${p.weightKg}'),
                                  ]),
                        card(2, tr('Blood and donation', 'রক্ত ও রক্তদান'), [
                          Text(group),
                          if (editing)
                            Wrap(spacing: 6, children: [
                              for (final g in [...groups, 'Unknown'])
                                ChoiceChip(
                                    label: Text(g == 'Unknown'
                                        ? tr("I don't know yet", 'এখনো জানি না')
                                        : g),
                                    selected: p.bloodGroup == g,
                                    onSelected: (_) => setState(() =>
                                        draft = draft!.copyWith(bloodGroup: g)))
                            ])
                          else
                            Align(
                                alignment: Alignment.centerLeft,
                                child: StatusChip(label: groupText)),
                          if (editing) ...[
                            OutlinedButton.icon(
                                onPressed: pickDate,
                                icon: const Icon(Icons.calendar_month_outlined),
                                label: Text(
                                    '$date: ${last == null ? never : _profileDate(last)}')),
                            TextButton(
                                onPressed: () => setState(() => draft = draft!
                                    .copyWith(replaceLastDonationAt: true)),
                                child: Text(never))
                          ] else
                            row(Icons.event_outlined, date,
                                last == null ? never : _profileDate(last)),
                          row(
                              Icons.calendar_today_outlined,
                              tr('Estimated next eligible date',
                                  'সম্ভাব্য পরবর্তী রক্তদানের তারিখ'),
                              last == null
                                  ? tr(
                                      'Record a donation to start the countdown',
                                      'দিন গণনা শুরু করতে রক্তদানের তারিখ লিখুন')
                                  : _profileDate(DateTime(
                                      last.year, last.month, last.day + 90))),
                          Text(tr(
                              'Estimate only; medical staff decide eligibility',
                              'এটি কেবল অনুমান; চিকিৎসাকর্মীরাই যোগ্যতা নির্ধারণ করেন।')),
                        ]),
                        card(3, tr('Permanent address', 'স্থায়ী ঠিকানা'), [
                          if (editing) ...[
                            DropdownButtonFormField<String>(
                                initialValue: _divisions.containsKey(p.division)
                                    ? p.division
                                    : null,
                                decoration: InputDecoration(
                                    labelText: tr('Division', 'বিভাগ')),
                                items: [
                                  for (final d in _divisions.entries)
                                    DropdownMenuItem(
                                        value: d.key,
                                        child: Text(tr(d.key, d.value)))
                                ],
                                onChanged: (v) => setState(() =>
                                    draft = draft!.copyWith(division: v))),
                            field(tr('District', 'জেলা'), p.district,
                                (s) => draft = draft!.copyWith(district: s),
                                hint: tr('Dhaka', 'ঢাকা')),
                            field(tr('Area / Upazila', 'এলাকা / উপজেলা'),
                                p.area, (s) => draft = draft!.copyWith(area: s),
                                hint: tr('Dhanmondi', 'ধানমন্ডি')),
                            field(tr('House and road', 'বাড়ি ও রাস্তা'),
                                p.road, (s) => draft = draft!.copyWith(road: s),
                                hint:
                                    tr('House 12, Road 5', 'বাড়ি ১২, রোড ৫')),
                          ] else
                            row(Icons.location_on_outlined,
                                tr('Address', 'ঠিকানা'), address),
                          Text(tr(
                              'Used only inside this demo and never shared.',
                              'শুধু এই ডেমোতে ব্যবহৃত হয়, কখনো শেয়ার করা হয় না।')),
                        ]),
                        SideButton(
                            tr('Eligibility check (demo)',
                                'যোগ্যতা যাচাই (ডেমো)'),
                            () => go(context, const EligibilityScreen())),
                        SideButton(tr('Privacy policy', 'গোপনীয়তা নীতি'),
                            () => go(context, const PrivacyScreen())),
                        SideButton(
                            tr('Log out', 'লগ আউট'),
                            () => Navigator.of(context).pushReplacement(
                                _route(context, const LoginScreen()))),
                      ]))
            ]);
          }));
}
