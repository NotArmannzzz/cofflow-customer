part of 'main.dart';

String _rupiah(num v) {
  final s = v.round().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
    buf.write(s[i]);
  }
  return 'Rp$buf';
}

String _shortDate(DateTime? d) {
  if (d == null) return '';
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

const Map<String, Color> _tierColors = {
  'bronze': Color(0xFFB0793F),
  'silver': Color(0xFF9EA4AA),
  'gold': kBrandAccent,
};

String _percent(double v) =>
    '${v.toString().replaceFirst(RegExp(r'\.0$'), '').replaceAll('.', ',')}%';

/// Home membership card. Shows the customer's own level and what the next one
/// gives; falls back to a general invitation until [summary] is loaded.
class _MembershipCard extends StatelessWidget {
  const _MembershipCard({required this.summary, required this.onTap});

  final LoyaltySummary? summary;
  final VoidCallback onTap;

  double _discountOf(String? tier) {
    for (final t in summary?.tiers ?? const <TierThreshold>[]) {
      if (t.tier == tier) return t.discountPercent;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final tierColor = _tierColors[s?.tier] ?? kBrandAccent;
    final tierLabel = kTierLabels[s?.tier] ?? s?.tier ?? '';
    final nextLabel = kTierLabels[s?.nextTier] ?? s?.nextTier;
    final current = _discountOf(s?.tier);
    final next = _discountOf(s?.nextTier);

    final String headline;
    if (s == null) {
      headline = 'Makin sering pesan, makin besar potongannya';
    } else if (nextLabel == null) {
      headline = 'Kamu sudah di level tertinggi';
    } else if (next > current) {
      headline = '${s.pointsToNextTier} poin lagi untuk potongan ${_percent(next)}';
    } else {
      headline = '${s.pointsToNextTier} poin lagi menuju $nextLabel';
    }

    final detail = current > 0
        ? 'Potongan ${_percent(current)} sudah aktif di keranjangmu'
        : 'Pesan lewat aplikasi, poin masuk otomatis';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Material(
        color: kBrandDark,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(children: [
            Positioned(
              right: -14,
              bottom: -22,
              child: Icon(LucideIcons.coffee,
                  size: 110, color: kBrandAccent.withValues(alpha: 0.14)),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(LucideIcons.award, size: 18, color: tierColor),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(s == null ? 'Flow Membership' : 'Member $tierLabel',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: tierColor, fontSize: 13, fontWeight: FontWeight.bold)),
                  ),
                  if (s != null)
                    Text('  ·  ${s.lifetimePoints} poin',
                        style: const TextStyle(color: Colors.white70, fontSize: 13)),
                ]),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(right: 32),
                  child: Text(headline,
                      style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 22,
                          height: 1.25,
                          fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 6),
                Text(detail,
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12, height: 1.4)),
                if (s != null && nextLabel != null) ...[
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(100),
                    child: LinearProgressIndicator(
                      value: s.progress,
                      minHeight: 8,
                      backgroundColor: Colors.white12,
                      color: kBrandAccent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text(tierLabel,
                        style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    Text(nextLabel,
                        style: const TextStyle(
                            color: kBrandAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ]),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                  decoration: BoxDecoration(
                      color: kBrandAccent, borderRadius: BorderRadius.circular(100)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Text('Lihat keuntungan',
                        style: TextStyle(
                            color: kBrandDark, fontSize: 12, fontWeight: FontWeight.bold)),
                    SizedBox(width: 6),
                    Icon(LucideIcons.chevronRight, size: 16, color: kBrandDark),
                  ]),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// LOYALTY — poin, tier, benefit, dan riwayat
// ─────────────────────────────────────────────────────────
class LoyaltyScreen extends StatefulWidget {
  const LoyaltyScreen({super.key});
  @override
  State<LoyaltyScreen> createState() => _LoyaltyScreenState();
}

class _LoyaltyScreenState extends State<LoyaltyScreen> {
  LoyaltySummary? _summary;
  List<PointHistory> _history = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _summary == null;
      _error = null;
    });
    try {
      final results = await Future.wait([
        LoyaltyService.summary(),
        LoyaltyService.history(),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as LoyaltySummary;
        _history = results[1] as List<PointHistory>;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBrandLight,
      body: Column(children: [
        const _SubPageHeader(title: 'poin & member.'),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: kBrandDark))
              : _error != null
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Text(_error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.grey)),
                      ),
                      TextButton(onPressed: _load, child: const Text('Coba lagi')),
                    ]))
                  : RefreshIndicator(
                      color: kBrandDark,
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          _memberCard(_summary!),
                          if (!_summary!.enabled) ...[
                            const SizedBox(height: 12),
                            const Text(
                                'Program poin sedang tidak aktif. Perolehan poin dan diskon tier dijeda.',
                                style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                          ],
                          const SizedBox(height: 28),
                          _sectionTitle('Level Member & Benefit'),
                          const SizedBox(height: 12),
                          ..._summary!.tiers.map(_tierTile),
                          const SizedBox(height: 16),
                          _howToEarn(_summary!),
                          const SizedBox(height: 28),
                          _sectionTitle('Riwayat Poin'),
                          const SizedBox(height: 16),
                          ..._historyList(),
                        ],
                      ),
                    ),
        ),
      ]),
    );
  }

  Widget _sectionTitle(String t) => Text(t,
      style: GoogleFonts.plusJakartaSans(
          fontSize: 18, fontWeight: FontWeight.bold, color: kBrandDark));

  Widget _memberCard(LoyaltySummary s) {
    final tierColor = _tierColors[s.tier] ?? kBrandAccent;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: kBrandDark, borderRadius: BorderRadius.circular(28)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
                color: tierColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: tierColor)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(LucideIcons.award, size: 14, color: tierColor),
              const SizedBox(width: 6),
              Text('MEMBER ${(kTierLabels[s.tier] ?? s.tier).toUpperCase()}',
                  style: TextStyle(
                      color: tierColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 20),
        const Text('POIN',
            style: TextStyle(
                color: Colors.white54,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 2)),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${s.lifetimePoints}',
              style: GoogleFonts.plusJakartaSans(
                  color: Colors.white, fontSize: 44, fontWeight: FontWeight.bold, height: 1)),
          const SizedBox(width: 8),
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text('poin', style: TextStyle(color: Colors.white70)),
          ),
        ]),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(100),
          child: LinearProgressIndicator(
            value: s.progress,
            minHeight: 8,
            backgroundColor: Colors.white12,
            color: kBrandAccent,
          ),
        ),
        const SizedBox(height: 8),
        Text(
            s.nextTier == null
                ? 'Kamu sudah di level tertinggi'
                : '${s.pointsToNextTier} poin lagi menuju ${kTierLabels[s.nextTier] ?? s.nextTier}',
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ]),
    );
  }

  Widget _tierTile(TierThreshold t) {
    final current = _summary!.tier == t.tier;
    final reached = _summary!.lifetimePoints >= t.threshold;
    final color = _tierColors[t.tier] ?? kBrandAccent;
    final benefits = [
      if (t.discountPercent > 0)
        'Potongan ${_percent(t.discountPercent)} per transaksi di aplikasi',
      ...t.benefits.map((benefit) => benefit.description.isEmpty
          ? benefit.title
          : '${benefit.title}\n${benefit.description}'),
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: current ? color : const Color(0xFFF1F1F1), width: current ? 2 : 1)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: color.withValues(alpha: reached ? 0.2 : 0.08),
              borderRadius: BorderRadius.circular(14)),
          child: Icon(reached ? LucideIcons.award : LucideIcons.lock,
              size: 20, color: reached ? color : Colors.grey),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(kTierLabels[t.tier] ?? t.tier,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15, color: kBrandDark)),
              const SizedBox(width: 8),
              if (current)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: kBrandDark, borderRadius: BorderRadius.circular(100)),
                  child: const Text('LEVEL KAMU',
                      style: TextStyle(
                          color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                ),
            ]),
            Text(
                t.threshold == 0
                    ? 'Otomatis saat daftar'
                    : 'Total poin didapat ≥ ${t.threshold}',
                style: const TextStyle(color: Colors.grey, fontSize: 11)),
            const SizedBox(height: 8),
            ...benefits.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(LucideIcons.check, size: 12, color: Colors.green),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(b,
                            style: const TextStyle(fontSize: 12, color: kBrandDark))),
                  ]),
                )),
          ]),
        ),
      ]),
    );
  }

  Widget _howToEarn(LoyaltySummary s) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: kBrandAccent.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Cara dapat poin',
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15, color: kBrandDark)),
          const SizedBox(height: 4),
          const Text('Poin masuk otomatis, tidak perlu diklaim.',
              style: TextStyle(fontSize: 12, color: kBrandDark)),
          const SizedBox(height: 18),
          _earnStep(1, 'Pesan lewat aplikasi',
              'Pilih menu berlabel "+poin". Umumnya, tiap item seharga ${_rupiah(s.minItemPrice)} ke atas memberi 1 poin.'),
          _earnStep(2, 'Tunggu pesanan selesai',
              'Poin langsung masuk begitu pesananmu selesai.'),
          _earnStep(3, 'Naik level',
              'Makin banyak poin, makin tinggi levelmu. Belanja tidak mengurangi poin.'),
          _earnStep(4, 'Nikmati potongannya',
              'Kalau levelmu punya potongan, harga di keranjang langsung berkurang.'),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: const Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: 'Contoh: ', style: TextStyle(fontWeight: FontWeight.bold)),
                TextSpan(text: 'pesan 3 item berlabel "+1 poin", kamu dapat '),
                TextSpan(
                    text: '3 poin', style: TextStyle(fontWeight: FontWeight.bold)),
                TextSpan(text: '.'),
              ]),
              style: TextStyle(fontSize: 12, height: 1.5, color: kBrandDark),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Tambahan seperti topping, pesanan langsung di kasir, dan pesanan yang dibatalkan tidak mendapat poin.',
            style: TextStyle(fontSize: 11, height: 1.5, color: Colors.black54),
          ),
        ]),
      );

  Widget _earnStep(int number, String title, String description) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: kBrandDark, shape: BoxShape.circle),
            child: Text('$number',
                style: const TextStyle(
                    color: kBrandAccent, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13, color: kBrandDark)),
              const SizedBox(height: 2),
              Text(description,
                  style: const TextStyle(fontSize: 12, height: 1.5, color: kBrandDark)),
            ]),
          ),
        ]),
      );

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Text(text,
            textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
      );

  List<Widget> _historyList() {
    if (_history.isEmpty) {
      return [_empty('Belum ada riwayat poin.\nPoin masuk saat pesananmu selesai.')];
    }
    return _history.map((h) {
      final plus = h.points >= 0;
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF1F1F1))),
        child: Row(children: [
          Icon(
              h.type == 'redeem'
                  ? LucideIcons.gift
                  : h.type == 'adjust'
                      ? LucideIcons.slidersHorizontal
                      : LucideIcons.plusCircle,
              size: 18,
              color: plus ? Colors.green : Colors.redAccent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.description,
                  style: const TextStyle(fontSize: 13, color: kBrandDark)),
              Text(_shortDate(h.createdAt),
                  style: const TextStyle(fontSize: 10, color: Colors.grey)),
            ]),
          ),
          Text('${plus ? '+' : ''}${h.points}',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: plus ? Colors.green : Colors.redAccent)),
        ]),
      );
    }).toList();
  }
}

// ─────────────────────────────────────────────────────────
// NOTIFICATIONS — /notifications
// ─────────────────────────────────────────────────────────
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await NotificationService.fetch();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _markAll() async {
    try {
      await NotificationService.markAllRead();
      if (!mounted) return;
      setState(() {
        for (final n in _items) {
          n.isRead = true;
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  void _open(AppNotification n) {
    if (!n.isRead) {
      setState(() => n.isRead = true);
      NotificationService.markRead(n.id).catchError((_) {});
    }
    if (n.type == 'points_earned' || n.type == 'tier_up') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const LoyaltyScreen()));
    }
  }

  IconData _icon(String type) => switch (type) {
        'order_status' => LucideIcons.receipt,
        'payment_confirmed' => LucideIcons.creditCard,
        'points_earned' => LucideIcons.star,
        'tier_up' => LucideIcons.award,
        _ => LucideIcons.bell,
      };

  @override
  Widget build(BuildContext context) {
    final hasUnread = _items.any((n) => !n.isRead);
    return Scaffold(
      backgroundColor: kBrandLight,
      body: Column(children: [
        Stack(children: [
          const _SubPageHeader(title: 'notifikasi.'),
          if (hasUnread)
            Positioned(
              right: 12,
              bottom: 22,
              child: TextButton(
                onPressed: _markAll,
                child: const Text('Tandai dibaca',
                    style: TextStyle(color: kBrandDark, fontSize: 12)),
              ),
            ),
        ]),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: kBrandDark))
              : _error != null
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error!, style: const TextStyle(color: Colors.grey)),
                      TextButton(
                          onPressed: () {
                            setState(() => _loading = true);
                            _load();
                          },
                          child: const Text('Coba lagi')),
                    ]))
                  : RefreshIndicator(
                      color: kBrandDark,
                      onRefresh: _load,
                      child: _items.isEmpty
                          ? ListView(children: [
                              const SizedBox(height: 120),
                              Icon(LucideIcons.bellOff,
                                  size: 56, color: Colors.grey.shade300),
                              const SizedBox(height: 12),
                              const Text('Belum ada notifikasi',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey)),
                            ])
                          : ListView.builder(
                              padding: const EdgeInsets.all(20),
                              itemCount: _items.length,
                              itemBuilder: (_, i) {
                                final n = _items[i];
                                return GestureDetector(
                                  onTap: () => _open(n),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                        color: n.isRead
                                            ? Colors.white
                                            : kBrandAccent.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(18),
                                        border:
                                            Border.all(color: const Color(0xFFF1F1F1))),
                                    child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(10),
                                            decoration: BoxDecoration(
                                                color: kBrandDark,
                                                borderRadius: BorderRadius.circular(12)),
                                            child: Icon(_icon(n.type),
                                                size: 16, color: kBrandAccent),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(n.title,
                                                      style: TextStyle(
                                                          fontWeight: n.isRead
                                                              ? FontWeight.w600
                                                              : FontWeight.bold,
                                                          color: kBrandDark)),
                                                  const SizedBox(height: 2),
                                                  Text(n.body,
                                                      style: const TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.black54)),
                                                  const SizedBox(height: 4),
                                                  Text(_shortDate(n.createdAt),
                                                      style: const TextStyle(
                                                          fontSize: 10,
                                                          color: Colors.grey)),
                                                ]),
                                          ),
                                          if (!n.isRead)
                                            Container(
                                              margin: const EdgeInsets.only(top: 4),
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                  color: Colors.redAccent,
                                                  shape: BoxShape.circle),
                                            ),
                                        ]),
                                  ),
                                );
                              },
                            ),
                    ),
        ),
      ]),
    );
  }
}
