// lib/screens/home/car_detail_sheet.dart
import '../../utils/palette.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/models.dart';
import '../../utils/constants.dart';
import '../auth/login_screen.dart';

const _kNavy       = Pal.bg;
const _kNavyMid    = Pal.bgMid;
const _kTeal       = Pal.blue;
const _kTealDark   = Pal.blueDark;
const _kGold       = Pal.gold;
const _kSlate      = Pal.card;
const _kSlateLight = Pal.cardHi;
const _kTextDim    = Pal.textDim;
const _kWhite90    = Pal.text;

// Angle tabs — order matches DB keys
const _kAngleKeys   = ['front', 'rear', 'sides', 'interior'];
const _kAngleLabels = ['Mbele', 'Nyuma', 'Pembeni', 'Ndani'];
const _kAngleIcons  = [
  Icons.directions_car_rounded,
  Icons.directions_car_outlined,
  Icons.airline_seat_recline_normal_rounded,
  Icons.weekend_rounded,
];

class CarDetailSheet extends StatefulWidget {
  final Car car;
  final bool isGuest;
  final bool isWishlisted;
  final VoidCallback onLogin;
  final VoidCallback onApplyLoan;
  final VoidCallback onToggleWishlist;

  const CarDetailSheet({
    super.key,
    required this.car,
    required this.isGuest,
    required this.onLogin,
    required this.onApplyLoan,
    required this.onToggleWishlist,
    this.isWishlisted = false,
  });

  @override
  State<CarDetailSheet> createState() => _CarDetailSheetState();
}

class _CarDetailSheetState extends State<CarDetailSheet> {
  final _pageCtrl = PageController();
  int _currentPage = 0;
  int _activeAngle = 0;

  // Feature 5: Share helpers
  String get _shareText {
    final c = widget.car;
    final price = 'TZS ${c.price.toStringAsFixed(0).replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}';
    return '🚗 *${c.year} ${c.make} ${c.model}*\n'
           '💰 Bei: $price\n'
           '📍 ${c.condition} · ${c.category}\n'
           '\nAngalia zaidi kwenye Gari Polepole! 👉 https://garipolepole.co.tz/cars/${c.id}';
  }

  void _shareOnWhatsApp() async {
    final encoded = Uri.encodeComponent(_shareText);
    final uri = Uri.parse('https://wa.me/?text=$encoded');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('WhatsApp haipatikani kwenye kifaa hiki'),
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  void _copyLink() {
    final c = widget.car;
    final link = 'https://garipolepole.co.tz/cars/${c.id}';
    Clipboard.setData(ClipboardData(text: link));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('🔗 Kiungo kimekopwa!'),
        backgroundColor: Pal.blue,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 1),
      ));
    }
  }

  /// Returns images for the active angle tab.
  /// Strategy 1: filter by angle field (preferred — requires angle column in DB).
  /// Falls back to full image list if no angle-tagged images exist.
  List<String> _imagesForAngle(int angleIndex) {
    final key = _kAngleKeys[angleIndex];

    // Strategy 1 — angle-tagged images
    final byAngle = widget.car.images
        .where((i) => i.angle == key)
        .map((i) => i.imageUrl)
        .where((url) => url.isNotEmpty)
        .toList();

    if (byAngle.isNotEmpty) return byAngle;

    // Fallback — show all images on every tab if none are angle-tagged
    final all = widget.car.imageUrls.where((u) => u.isNotEmpty).toList();
    if (all.isNotEmpty) return all;

    // Last resort — primary image only
    if (widget.car.primaryImageUrl.isNotEmpty) {
      return [widget.car.primaryImageUrl];
    }
    return [];
  }

  void _onAngleTap(int angle) {
    if (_activeAngle == angle) return;
    setState(() {
      _activeAngle = angle;
      _currentPage = 0;
    });
    _pageCtrl.jumpToPage(0);
  }

  void _onPageChanged(int page) => setState(() => _currentPage = page);

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.97,
      minChildSize: 0.5,
      builder: (_, sc) => Container(
        decoration: const BoxDecoration(
          color: _kNavyMid,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: ListView(
          controller: sc,
          padding: EdgeInsets.zero,
          children: [
            // Drag handle
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: _kSlateLight,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),

            _buildCarousel(),
            _buildDotIndicator(),
            _buildAngleTabs(),

            const SizedBox(height: 20),

            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                widget.car.fullName.toUpperCase(),
                style: const TextStyle(
                  color: _kWhite90,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.3,
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Price + Year pills
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                _InfoPill(
                  label: 'BEI',
                  value: AppFormat.currency(widget.car.price),
                ),
                const SizedBox(width: 12),
                _InfoPill(
                  label: 'MWAKA',
                  value: '${widget.car.year}',
                ),
              ]),
            ),

            const SizedBox(height: 16),

            // Specs card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: _kSlate,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _kSlateLight),
                ),
                child: Column(children: [
                  _SpecRow('Hali',           widget.car.condition),
                  _div,
                  _SpecRow('Gearbox',        widget.car.transmission),
                  _div,
                  _SpecRow('Mafuta',         widget.car.fuelType),
                  _div,
                  _SpecRow('Malipo ya Kwanza',
                      AppFormat.currency(widget.car.upfrontAmount)),
                  if (widget.car.engineSize != null) ...[
                    _div,
                    _SpecRow('Injini', widget.car.engineSize!),
                  ],
                  if (widget.car.mileage > 0) ...[
                    _div,
                    _SpecRow('Mileage',
                        '${widget.car.mileage.toStringAsFixed(0)} km'),
                  ],
                ]),
              ),
            ),

            // Dealer chip
            if (widget.car.dealer != null) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: _kSlate,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _kSlateLight),
                  ),
                  child: Row(children: [
                    const Icon(Icons.storefront_rounded,
                        color: _kTeal, size: 16),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.car.dealer!.businessName,
                              style: const TextStyle(
                                color: _kWhite90,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              widget.car.dealer!.region,
                              style: const TextStyle(
                                  color: _kTextDim, fontSize: 11),
                            ),
                          ]),
                    ),
                    if (widget.car.dealer!.isVerified)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _kTeal.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('✓ Verified',
                            style: TextStyle(
                                color: _kTeal,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                      ),
                  ]),
                ),
              ),
            ],

            // Description
            if (widget.car.description != null &&
                widget.car.description!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _kSlate,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _kSlateLight),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Maelezo',
                            style: TextStyle(
                                color: _kTextDim,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(
                          widget.car.description!,
                          style: const TextStyle(
                              color: _kWhite90,
                              fontSize: 13,
                              height: 1.5),
                        ),
                      ]),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // ── Action row: Wishlist + Share ────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                // Wishlist toggle
                GestureDetector(
                  onTap: () {
                    widget.onToggleWishlist();
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(widget.isWishlisted
                          ? 'Imeondolewa kwenye vipenzi'
                          : '❤️ Imeongezwa kwenye vipenzi'),
                      backgroundColor: widget.isWishlisted ? _kSlateLight : Colors.redAccent,
                      behavior: SnackBarBehavior.floating,
                      duration: const Duration(seconds: 1),
                    ));
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                      color: widget.isWishlisted
                          ? Colors.redAccent.withOpacity(0.15)
                          : _kSlate,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                        color: widget.isWishlisted ? Colors.redAccent.withOpacity(0.5) : _kSlateLight),
                    ),
                    child: Icon(
                      widget.isWishlisted ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      color: widget.isWishlisted ? Colors.redAccent : _kTextDim, size: 22),
                  ),
                ),
                const SizedBox(width: 10),
                // WhatsApp share
                GestureDetector(
                  onTap: _shareOnWhatsApp,
                  child: Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFF25D366).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFF25D366).withOpacity(0.4)),
                    ),
                    child: const Icon(Icons.share_rounded, color: Color(0xFF25D366), size: 20),
                  ),
                ),
                const SizedBox(width: 10),
                // Copy link
                GestureDetector(
                  onTap: _copyLink,
                  child: Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                      color: _kSlate,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: _kSlateLight),
                    ),
                    child: const Icon(Icons.link_rounded, color: _kTextDim, size: 20),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 12),

            // ── Primary CTA ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: widget.isGuest
                  ? _TealButton(
                      label: 'INGIA KUAGIZA',
                      onTap: () { Navigator.pop(context); widget.onLogin(); })
                  : _TealButton(
                      label: 'AGIZA SASA',
                      onTap: () => Navigator.pop(context)),
            ),

            const SizedBox(height: 10),

            // ── Bank loan CTA ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GestureDetector(
                onTap: widget.onApplyLoan,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _kSlateLight, width: 1.5),
                  ),
                  child: const Center(child: Text(
                    '💳  OMBA MKOPO WA MAGARI',
                    style: TextStyle(color: _kWhite90, fontSize: 13, fontWeight: FontWeight.w700),
                  )),
                ),
              ),
            ),

            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  // ── Carousel ──────────────────────────────────────────────────────────────
  Widget _buildCarousel() {
    final images = _imagesForAngle(_activeAngle);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 240,
          child: images.isEmpty
              ? _emptyCarImage()
              : PageView.builder(
                  controller: _pageCtrl,
                  onPageChanged: _onPageChanged,
                  itemCount: images.length,
                  itemBuilder: (_, i) => InteractiveViewer(
                    minScale: 1.0,
                    maxScale: 4.0,
                    child: Image.network(
                      images[i],
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: 240,
                      errorBuilder: (_, __, ___) => _emptyCarImage(),
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: _kSlate,
                          child: const Center(
                            child: CircularProgressIndicator(
                                color: _kTeal, strokeWidth: 2),
                          ),
                        );
                      },
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _emptyCarImage() => Container(
        color: _kTeal.withOpacity(0.07),
        child: const Center(
          child: Icon(Icons.directions_car_rounded, color: _kTeal, size: 80),
        ),
      );

  // ── Dot indicator ─────────────────────────────────────────────────────────
  Widget _buildDotIndicator() {
    final images = _imagesForAngle(_activeAngle);
    if (images.length <= 1) return const SizedBox(height: 12);

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(images.length, (i) {
          final active = i == _currentPage;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: active ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: active ? _kTeal : _kSlateLight,
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }),
      ),
    );
  }

  // ── Angle tabs ────────────────────────────────────────────────────────────
  Widget _buildAngleTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(
        children: List.generate(_kAngleLabels.length, (i) {
          final active = _activeAngle == i;
          final count = widget.car.imagesByAngle(_kAngleKeys[i]).length;
          return Expanded(
            child: GestureDetector(
              onTap: () => _onAngleTap(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: EdgeInsets.only(
                    right: i < _kAngleLabels.length - 1 ? 8 : 0),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: active
                      ? _kTeal.withOpacity(0.15)
                      : _kSlate,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: active
                        ? _kTeal.withOpacity(0.6)
                        : _kSlateLight,
                    width: active ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _kAngleIcons[i],
                      color: active ? _kTeal : _kTextDim,
                      size: 16,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _kAngleLabels[i],
                      style: TextStyle(
                        color: active ? _kTeal : _kTextDim,
                        fontSize: 10,
                        fontWeight: active
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                    // Show image count badge per tab
                    if (count > 0) ...[
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: active
                              ? _kTeal.withOpacity(0.3)
                              : _kSlateLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            color: active ? _kTeal : _kTextDim,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  static const _div = Divider(height: 1, color: _kSlateLight);
}

// ── Info Pill ─────────────────────────────────────────────────────────────────
class _InfoPill extends StatelessWidget {
  final String label, value;
  const _InfoPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
          decoration: BoxDecoration(
            color: _kSlate,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _kSlateLight),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: _kTextDim,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.7)),
                const SizedBox(height: 4),
                Text(value,
                    style: const TextStyle(
                        color: _kWhite90,
                        fontSize: 15,
                        fontWeight: FontWeight.w800)),
              ]),
        ),
      );
}

// ── Spec Row ──────────────────────────────────────────────────────────────────
class _SpecRow extends StatelessWidget {
  final String label, value;
  const _SpecRow(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style:
                    const TextStyle(color: _kTextDim, fontSize: 13)),
            Text(value,
                style: const TextStyle(
                    color: _kWhite90,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

// ── Teal CTA button ───────────────────────────────────────────────────────────
class _TealButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TealButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            gradient:
                const LinearGradient(colors: [_kTeal, _kTealDark]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                  color: _kTeal.withOpacity(0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 6)),
            ],
          ),
          child: Center(
            child: Text(label,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1)),
          ),
        ),
      );
}