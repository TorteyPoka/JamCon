import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ============ CONFIG ============
const kBkash = '01793418776'; // personal number for now -> replace with merchant API later
const kBg = Color(0xFF0B0B1A);
const kPurple = Color(0xFF7C4DFF);
const kCyan = Color(0xFF00E5FF);
const kGrad = LinearGradient(colors: [kPurple, kCyan]);

// ============ MODELS ============
class Studio {
  final String id, owner;
  String name, location;
  int rate; // price per shift (BDT)
  double rating;
  List<String> shifts;
  Studio(this.id, this.name, this.location, this.owner, this.rate, this.rating,
      {List<String>? shifts})
      : shifts = shifts ?? ['10am - 1pm', '1pm - 4pm', '4pm - 7pm', '7pm - 10pm'];
}

class Booking {
  final String id, studioId, studioName, artist, date, shift, code, method, trx;
  final int total;
  String status; // Pending, Confirmed, Completed, Rejected
  Booking(this.id, this.studioId, this.studioName, this.artist, this.date, this.shift,
      this.total, this.method, this.trx, this.code,
      {this.status = 'Pending'});
  int get paid30 => (total * 0.3).round();
  int get due70 => total - paid30;
}

// ============ SIMPLE STORE (no packages needed) ============
class Store extends ChangeNotifier {
  String role = 'artist', user = '';
  Studio? myStudio;

  final studios = <Studio>[
    Studio('s1', 'Echo Chamber Studio', 'Dhanmondi, Dhaka', 'demo', 1500, 4.8),
    Studio('s2', 'Soundwave Jam Room', 'Uttara, Dhaka', 'demo2', 1200, 4.5),
    Studio('s3', 'Beat Box Arena', 'Gulshan, Dhaka', 'demo3', 2000, 4.9),
  ];
  final bookings = <Booking>[];

  void login(String r, String name) {
    role = r;
    user = name;
    if (r == 'studio') {
      myStudio = studios.firstWhere((s) => s.owner == name.toLowerCase(), orElse: () {
        final s = Studio('s${studios.length + 1}', '$name Studio', 'Dhaka',
            name.toLowerCase(), 1500, 0);
        studios.add(s);
        return s;
      });
    }
  }

  bool isBooked(String studioId, String date, String shift) => bookings.any((b) =>
      b.studioId == studioId &&
      b.date == date &&
      b.shift == shift &&
      b.status != 'Rejected');

  void book(Studio s, String date, String shift, String method, String trx) {
    final code = (100000 + Random().nextInt(900000)).toString();
    bookings.add(Booking(DateTime.now().toString(), s.id, s.name, user, date, shift,
        s.rate, method, trx, code));
    notifyListeners();
  }

  void setStatus(Booking b, String status) {
    b.status = status;
    notifyListeners();
  }

  void refresh() => notifyListeners();
}

final store = Store();

// ============ HELPERS ============
String two(int n) => n.toString().padLeft(2, '0');
String fmtDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

void snack(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class Glass extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Glass({super.key, required this.child, this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white12),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onTap,
              child: Padding(padding: const EdgeInsets.all(16), child: child)),
        ),
      );
}

class GradButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const GradButton(this.text, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? 0.4 : 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(gradient: kGrad, borderRadius: BorderRadius.circular(30)),
            child: Text(text,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black)),
          ),
        ),
      );
}

// fade + slide in animation for list items
Widget fadeIn(Widget child, int i) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 400 + i * 120),
      builder: (_, v, c) => Opacity(
          opacity: v, child: Transform.translate(offset: Offset(0, 30 * (1 - v)), child: c)),
      child: child,
    );

// ============ APP ============
void main() => runApp(const JamCon());

class JamCon extends StatelessWidget {
  const JamCon({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'JamCon',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: kBg,
          colorScheme: const ColorScheme.dark(primary: kPurple, secondary: kCyan),
          appBarTheme: const AppBarTheme(backgroundColor: kBg, elevation: 0),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white10,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          ),
        ),
        home: const LoginPage(),
      );
}

// ============ LOGIN ============
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  late final AnimationController pulse =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))
        ..repeat(reverse: true);
  final name = TextEditingController();
  String role = 'artist';

  @override
  void dispose() {
    pulse.dispose();
    super.dispose();
  }

  void enter() {
    if (name.text.trim().isEmpty) return snack(context, 'Enter your name');
    store.login(role, name.text.trim());
    Navigator.pushReplacement(context,
        MaterialPageRoute(builder: (_) => role == 'artist' ? const ArtistHome() : const StudioHome()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1A0B3B), kBg])),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                ScaleTransition(
                  scale: Tween(begin: 0.9, end: 1.1).animate(
                      CurvedAnimation(parent: pulse, curve: Curves.easeInOut)),
                  child: ShaderMask(
                    shaderCallback: (r) => kGrad.createShader(r),
                    child: const Icon(Icons.graphic_eq, size: 110, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 10),
                const Text('JamCon',
                    style: TextStyle(fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: 2)),
                const Text('Jamming Connection', style: TextStyle(color: Colors.white54)),
                const SizedBox(height: 40),
                TextField(
                    controller: name,
                    decoration: const InputDecoration(
                        hintText: 'Your name', prefixIcon: Icon(Icons.person))),
                const SizedBox(height: 16),
                Row(children: [
                  for (final r in ['artist', 'studio'])
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => role = r),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: role == r ? kGrad : null,
                            color: role == r ? null : Colors.white10,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(children: [
                            Icon(r == 'artist' ? Icons.mic : Icons.meeting_room,
                                color: role == r ? Colors.black : Colors.white),
                            Text(r == 'artist' ? 'Artist' : 'Studio',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: role == r ? Colors.black : Colors.white)),
                          ]),
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 24),
                GradButton('Enter the Jam', enter),
                const SizedBox(height: 8),
                const Text('Demo mode: studio owners can log in with any name',
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
              ]),
            ),
          ),
        ),
      );
}

// ============ ARTIST ============
class ArtistHome extends StatefulWidget {
  const ArtistHome({super.key});
  @override
  State<ArtistHome> createState() => _ArtistHomeState();
}

class _ArtistHomeState extends State<ArtistHome> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('Hey, ${store.user} 🎸'),
          actions: [
            IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () => Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => const LoginPage())))
          ],
        ),
        body: tab == 0 ? const StudiosTab() : const ArtistBookings(),
        bottomNavigationBar: NavigationBar(
          backgroundColor: const Color(0xFF14142B),
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.search), label: 'Find Studios'),
            NavigationDestination(icon: Icon(Icons.event_note), label: 'My Bookings'),
          ],
        ),
      );
}

class StudiosTab extends StatefulWidget {
  const StudiosTab({super.key});
  @override
  State<StudiosTab> createState() => _StudiosTabState();
}

class _StudiosTabState extends State<StudiosTab> {
  String q = '';
  @override
  Widget build(BuildContext context) {
    final list = store.studios
        .where((s) => (s.name + s.location).toLowerCase().contains(q.toLowerCase()))
        .toList();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        TextField(
            onChanged: (v) => setState(() => q = v),
            decoration: const InputDecoration(
                hintText: 'Search studio or area...', prefixIcon: Icon(Icons.search))),
        const SizedBox(height: 16),
        Expanded(
          child: ListView.builder(
            itemCount: list.length,
            itemBuilder: (_, i) {
              final s = list[i];
              return fadeIn(
                  Glass(
                    onTap: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => StudioDetail(s))),
                    child: Row(children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                            gradient: kGrad, borderRadius: BorderRadius.circular(16)),
                        child: const Icon(Icons.music_note, color: Colors.black, size: 30),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.name,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        Text(s.location, style: const TextStyle(color: Colors.white54)),
                        Text('৳${s.rate} / shift', style: const TextStyle(color: kCyan)),
                      ])),
                      Column(children: [
                        const Icon(Icons.star, color: Colors.amber, size: 18),
                        Text(s.rating == 0 ? 'New' : s.rating.toString()),
                      ]),
                    ]),
                  ),
                  i);
            },
          ),
        ),
      ]),
    );
  }
}

class StudioDetail extends StatefulWidget {
  final Studio s;
  const StudioDetail(this.s, {super.key});
  @override
  State<StudioDetail> createState() => _StudioDetailState();
}

class _StudioDetailState extends State<StudioDetail> {
  final dates = List.generate(14, (i) => DateTime.now().add(Duration(days: i)));
  int d = 0;
  String? shift;

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final date = fmtDate(dates[d]);
    final w = (MediaQuery.of(context).size.width - 52) / 2;
    return Scaffold(
      appBar: AppBar(title: Text(s.name)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('📍 ${s.location}   •   ৳${s.rate} per shift',
            style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 20),
        const Text('Pick a date', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: dates.length,
            itemBuilder: (_, i) => GestureDetector(
              onTap: () => setState(() {
                d = i;
                shift = null;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 62,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  gradient: d == i ? kGrad : null,
                  color: d == i ? null : Colors.white10,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(days[dates[i].weekday - 1],
                      style: TextStyle(color: d == i ? Colors.black : Colors.white54)),
                  Text('${dates[i].day}',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: d == i ? Colors.black : Colors.white)),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text('Pick a shift', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final sh in s.shifts)
            Builder(builder: (_) {
              final booked = store.isBooked(s.id, date, sh);
              final sel = shift == sh;
              return GestureDetector(
                onTap: booked ? null : () => setState(() => shift = sh),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: w,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    gradient: sel ? kGrad : null,
                    color: sel ? null : (booked ? Colors.white10 : Colors.white12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: booked ? Colors.transparent : kPurple),
                  ),
                  child: Column(children: [
                    Text(sh,
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: sel ? Colors.black : (booked ? Colors.white30 : Colors.white))),
                    Text(booked ? 'Booked' : 'Available',
                        style: TextStyle(
                            fontSize: 12,
                            color: sel ? Colors.black : (booked ? Colors.redAccent : kCyan))),
                  ]),
                ),
              );
            }),
        ]),
        const SizedBox(height: 30),
        GradButton(
            'Continue to Payment',
            shift == null
                ? null
                : () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => PaymentPage(s, date, shift!)))),
      ]),
    );
  }
}

class PaymentPage extends StatefulWidget {
  final Studio s;
  final String date, shift;
  const PaymentPage(this.s, this.date, this.shift, {super.key});
  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String method = 'bKash';
  final trx = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    final now = (s.rate * 0.3).round();
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm & Pay')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text('${widget.date}  •  ${widget.shift}', style: const TextStyle(color: Colors.white70)),
          const Divider(height: 28),
          row('Total', '৳${s.rate}'),
          row('Pay now (30%)', '৳$now', color: kCyan),
          row('Pay at studio after session (70%)', '৳${s.rate - now}'),
        ])),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final m in ['bKash', 'Nagad', 'Rocket'])
            ChoiceChip(
                label: Text(m), selected: method == m, onSelected: (_) => setState(() => method = m)),
        ]),
        const SizedBox(height: 16),
        Glass(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Send ৳$now via $method (Send Money) to:'),
          Row(children: [
            const Text(kBkash,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kCyan)),
            IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () {
                  Clipboard.setData(const ClipboardData(text: kBkash));
                  snack(context, 'Number copied');
                })
          ]),
        ])),
        TextField(
            controller: trx,
            decoration: const InputDecoration(
                hintText: 'Enter Transaction ID (TrxID)', prefixIcon: Icon(Icons.receipt_long))),
        const SizedBox(height: 20),
        GradButton('Submit Booking', () {
          if (trx.text.trim().length < 6) return snack(context, 'Enter a valid TrxID');
          store.book(s, widget.date, widget.shift, method, trx.text.trim());
          Navigator.popUntil(context, (r) => r.isFirst);
          snack(context, 'Booking sent! Waiting for studio to verify payment.');
        }),
      ]),
    );
  }

  Widget row(String a, String b, {Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text(a)),
          Text(b, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ]),
      );
}

class ArtistBookings extends StatelessWidget {
  const ArtistBookings({super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: store,
        builder: (_, __) {
          final list = store.bookings.where((b) => b.artist == store.user).toList().reversed.toList();
          if (list.isEmpty) return const Center(child: Text('No bookings yet 🎶'));
          return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              itemBuilder: (_, i) => BookingCard(list[i], studioView: false));
        },
      );
}

// ============ SHARED BOOKING CARD ============
class BookingCard extends StatelessWidget {
  final Booking b;
  final bool studioView;
  const BookingCard(this.b, {super.key, required this.studioView});

  Color get statusColor => {
        'Pending': Colors.orange,
        'Confirmed': kCyan,
        'Completed': Colors.greenAccent,
        'Rejected': Colors.redAccent
      }[b.status]!;

  void verify(BuildContext context) {
    final c = TextEditingController();
    showDialog(
        context: context,
        builder: (_) => AlertDialog(
              title: const Text('Verify session'),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Ask artist for their booking code.\nCollect ৳${b.due70} (70%) now.'),
                const SizedBox(height: 10),
                TextField(
                    controller: c,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: '6-digit code')),
              ]),
              actions: [
                TextButton(
                    onPressed: () {
                      if (c.text.trim() == b.code) {
                        store.setStatus(b, 'Completed');
                        Navigator.pop(context);
                        snack(context, 'Session verified ✅');
                      } else {
                        snack(context, 'Wrong code ❌');
                      }
                    },
                    child: const Text('Verify'))
              ],
            ));
  }

  @override
  Widget build(BuildContext context) => Glass(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(
                child: Text(studioView ? '🎤 ${b.artist}' : b.studioName,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
              child: Text(b.status, style: TextStyle(color: statusColor, fontSize: 12)),
            ),
          ]),
          const SizedBox(height: 6),
          Text('${b.date}  •  ${b.shift}', style: const TextStyle(color: Colors.white70)),
          Text('Paid ৳${b.paid30} via ${b.method} (TrxID: ${b.trx})   •   Due ৳${b.due70}',
              style: const TextStyle(color: Colors.white54, fontSize: 12)),
          if (!studioView && b.status == 'Confirmed')
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  gradient: kGrad, borderRadius: BorderRadius.circular(14)),
              child: Text('Show this code at the studio:  ${b.code}',
                  style: const TextStyle(
                      color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          if (studioView && b.status == 'Pending')
            Row(children: [
              TextButton(
                  onPressed: () => store.setStatus(b, 'Confirmed'),
                  child: const Text('✅ Payment received')),
              TextButton(
                  onPressed: () => store.setStatus(b, 'Rejected'),
                  child: const Text('Reject', style: TextStyle(color: Colors.redAccent))),
            ]),
          if (studioView && b.status == 'Confirmed')
            TextButton(onPressed: () => verify(context), child: const Text('🔑 Verify session')),
        ]),
      );
}

// ============ STUDIO ============
class StudioHome extends StatefulWidget {
  const StudioHome({super.key});
  @override
  State<StudioHome> createState() => _StudioHomeState();
}

class _StudioHomeState extends State<StudioHome> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(store.myStudio!.name),
          actions: [
            IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () => Navigator.pushReplacement(
                    context, MaterialPageRoute(builder: (_) => const LoginPage())))
          ],
        ),
        body: tab == 0 ? const StudioBookings() : const StudioSettings(),
        bottomNavigationBar: NavigationBar(
          backgroundColor: const Color(0xFF14142B),
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.inbox), label: 'Bookings'),
            NavigationDestination(icon: Icon(Icons.tune), label: 'Shifts & Price'),
          ],
        ),
      );
}

class StudioBookings extends StatelessWidget {
  const StudioBookings({super.key});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: store,
        builder: (_, __) {
          final list = store.bookings
              .where((b) => b.studioId == store.myStudio!.id)
              .toList()
              .reversed
              .toList();
          final earned = list
              .where((b) => b.status != 'Rejected' && b.status != 'Pending')
              .fold<int>(0, (t, b) => t + (b.status == 'Completed' ? b.total : b.paid30));
          return Column(children: [
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(18),
              decoration:
                  BoxDecoration(gradient: kGrad, borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Total earnings',
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                Text('৳$earned',
                    style: const TextStyle(
                        color: Colors.black, fontSize: 24, fontWeight: FontWeight.w900)),
              ]),
            ),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('No bookings yet'))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: list.length,
                      itemBuilder: (_, i) => BookingCard(list[i], studioView: true)),
            ),
          ]);
        },
      );
}

class StudioSettings extends StatefulWidget {
  const StudioSettings({super.key});
  @override
  State<StudioSettings> createState() => _StudioSettingsState();
}

class _StudioSettingsState extends State<StudioSettings> {
  final s = store.myStudio!;
  late final rate = TextEditingController(text: s.rate.toString());
  final newShift = TextEditingController();

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Price per shift (৳)', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
            controller: rate,
            keyboardType: TextInputType.number,
            onChanged: (v) => s.rate = int.tryParse(v) ?? s.rate),
        const SizedBox(height: 24),
        const Text('Daily shifts (applied to every day of every month)',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        for (final sh in List.of(s.shifts))
          Glass(
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(sh),
            IconButton(
                icon: const Icon(Icons.delete, color: Colors.redAccent),
                onPressed: () => setState(() => s.shifts.remove(sh))),
          ])),
        Row(children: [
          Expanded(
              child: TextField(
                  controller: newShift,
                  decoration: const InputDecoration(hintText: 'e.g. 10pm - 1am'))),
          IconButton(
              icon: const Icon(Icons.add_circle, color: kCyan, size: 34),
              onPressed: () {
                if (newShift.text.trim().isEmpty) return;
                setState(() => s.shifts.add(newShift.text.trim()));
                newShift.clear();
              }),
        ]),
      ]);
}
