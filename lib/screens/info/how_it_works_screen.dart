// lib/screens/info/how_it_works_screen.dart
//
// "Jinsi Inavyofanya Kazi" — Tanzanian car dealer financing explained
// Step-by-step visual journey: visit → choose → deposit → credit → monthly
//
import 'dart:math' as math;
import 'package:flutter/material.dart';

const _kNavy       = Color(0xFF0A0F1E);
const _kTeal       = Color(0xFF00C9A7);
const _kTealDark   = Color(0xFF00897B);
const _kGold       = Color(0xFFFFBE0B);
const _kSlate      = Color(0xFF1E2A3A);
const _kSlateLight = Color(0xFF2D3E52);
const _kTextDim    = Color(0xFF8899AA);
const _kWhite90    = Color(0xE6FFFFFF);

// Each step in the financing journey
class _Step {
  final IconData icon;
  final Color accent;
  final String number;
  final String title;
  final String description;
  final String? tag; // optional badge text

  const _Step({
    required this.icon,
    required this.accent,
    required this.number,
    required this.title,
    required this.description,
    this.tag,
  });
}

const _steps = [
  _Step(
    icon: Icons.storefront_rounded,
    accent: _kTeal,
    number: '01',
    title: 'Tembelea Ofisi ya Dealer',
    description:
        'Nenda ofisi ya dealer wetu aliye karibu nawe. Watakuonyesha magari yote yaliyopo na kukusaidia kuchagua gari inayokufaa kulingana na bajeti na mahitaji yako.',
    tag: 'Hatua ya Kwanza',
  ),
  _Step(
    icon: Icons.directions_car_rounded,
    accent: Color(0xFF7C4DFF),
    number: '02',
    title: 'Chagua Gari Lako',
    description:
        'Chagua gari unayopenda. Dealer ataandaa mpango wa malipo (payment plan) unaofaa hali yako ya kipato — hakuna shinikizo, chagua kwa utulivu.',
  ),
  _Step(
    icon: Icons.payments_rounded,
    accent: _kGold,
    number: '03',
    title: 'Lipa Asilimia 50 Awali',
    description:
        'Lipa nusu ya bei ya gari (50%) kama malipo ya awali (down payment). Hii ndiyo uthibitisho wako wa agizo na gari litahifadhiwa kwako mara moja.',
    tag: 'Down Payment',
  ),
  _Step(
    icon: Icons.account_balance_rounded,
    accent: Color(0xFF00B4D8),
    number: '04',
    title: 'Muunganisho na Kampuni ya Mkopo',
    description:
        'Dealer atakuunganisha na kampuni ya mkopo (credit company) inayochukua salio lako la deni. Hii inakuwezesha kupata gari sasa hivi hata kabla ya kulipa kiasi chote.',
    tag: 'Credit Partner',
  ),
  _Step(
    icon: Icons.calendar_month_rounded,
    accent: Color(0xFF4CAF50),
    number: '05',
    title: 'Malipo ya Kila Mwezi',
    description:
        'Lipa salio linalobaki kwa awamu za kila mwezi kwa muda ulioafikiana (kawaida miezi 12–48). Kampuni ya mkopo inashughulikia hili moja kwa moja.',
  ),
  _Step(
    icon: Icons.shield_rounded,
    accent: Color(0xFFFF7043),
    number: '06',
    title: 'Bima ya Kila Mwaka',
    description:
        'Bima (insurance) inalipwa mara moja kwa mwaka. Malipo haya yamegawanywa katika vipande vidogo ambavyo vinajumuishwa kwenye mpango wako wa kila mwezi — hauumii mara moja.',
    tag: 'Insurance',
  ),
];

class HowItWorksScreen extends StatefulWidget {
  const HowItWorksScreen({super.key});

  @override
  State<HowItWorksScreen> createState() => _HowItWorksScreenState();
}

class _HowItWorksScreenState extends State<HowItWorksScreen>
    with TickerProviderStateMixin {
  late final AnimationController _bgCtrl;
  late final AnimationController _entryCtrl;
  late final Animation<double> _entryFade;

  @override
  void initState() {
    super.initState();
    _bgCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 14))
      ..repeat(reverse: true);
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _entryFade = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _entryCtrl.forward();
  }

  @override
  void dispose() {
    _bgCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kNavy,
      body: Stack(
        children: [
          _AnimatedMesh(controller: _bgCtrl),
          SafeArea(
            child: FadeTransition(
              opacity: _entryFade,
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  // ── App bar ──────────────────────────────────────────────
                  SliverToBoxAdapter(child: _buildAppBar(context)),

                  // ── Hero ─────────────────────────────────────────────────
                  SliverToBoxAdapter(child: _buildHero()),

                  // ── Cost breakdown banner ─────────────────────────────────
                  SliverToBoxAdapter(child: _buildCostBreakdown()),

                  // ── Steps ────────────────────────────────────────────────
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _StepCard(
                          step: _steps[i],
                          isLast: i == _steps.length - 1,
                          delay: Duration(milliseconds: 80 * i),
                        ),
                        childCount: _steps.length,
                      ),
                    ),
                  ),

                  // ── FAQ teaser ────────────────────────────────────────────
                  SliverToBoxAdapter(child: _buildFaqTeaser()),
                  const SliverToBoxAdapter(child: SizedBox(height: 48)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: _kWhite90, size: 18),
          ),
          const Expanded(
            child: Text(
              'Jinsi Inavyofanya Kazi',
              style: TextStyle(
                color: _kWhite90,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: _kTeal.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _kTeal.withOpacity(0.3)),
            ),
            child: const Text(
              'Tanzania 🇹🇿',
              style: TextStyle(
                  color: _kTeal, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D2137), Color(0xFF07201F)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kTeal.withOpacity(0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_kTeal, _kTealDark]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.directions_car_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lipa Kidogo Kidogo',
                        style: TextStyle(
                            color: _kWhite90,
                            fontSize: 18,
                            fontWeight: FontWeight.w900)),
                    SizedBox(height: 2),
                    Text('Pata Gari Lako Leo',
                        style: TextStyle(color: _kTeal, fontSize: 13)),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Text(
              'Gari Polepole inakuwezesha kupata gari la ndoto yako bila kulazimika kulipa kiasi chote mara moja. '
              'Tumefanya kazi na madiler wa Tanzania na kampuni za mkopo ili kuleta mfumo rahisi na wa kuaminiwa.',
              style: TextStyle(
                  color: _kTextDim, fontSize: 13, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCostBreakdown() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: _kGold.withOpacity(0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kGold.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            const Icon(Icons.calculate_rounded, color: _kGold, size: 20),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Muundo wa Malipo',
                      style: TextStyle(
                          color: _kGold,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                  SizedBox(height: 6),
                  _CostRow('Malipo ya Awali', '50% ya bei ya gari'),
                  _CostRow('Salio la Mkopo', '50% iliyobaki'),
                  _CostRow('Malipo ya Kila Mwezi', 'Salio ÷ miezi + mkopo'),
                  _CostRow('Bima (Insurance)', 'Mara moja / mwaka'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqTeaser() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _kSlate,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _kSlateLight),
        ),
        child: Row(
          children: [
            const Icon(Icons.help_outline_rounded, color: _kTeal, size: 22),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Una Maswali?',
                      style: TextStyle(
                          color: _kWhite90,
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                  SizedBox(height: 4),
                  Text(
                    'Wasiliana na dealer wako wa karibu au piga simu msaada wetu.',
                    style: TextStyle(color: _kTextDim, fontSize: 12, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: _kTextDim, size: 14),
          ],
        ),
      ),
    );
  }
}

// ── Cost row inside breakdown banner ──────────────────────────────────────────
class _CostRow extends StatelessWidget {
  final String label, value;
  const _CostRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: _kGold.withOpacity(0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w500)),
          Text(value,
              style: const TextStyle(
                  color: _kGold, fontSize: 11, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ── Animated step card ─────────────────────────────────────────────────────────
class _StepCard extends StatefulWidget {
  final _Step step;
  final bool isLast;
  final Duration delay;
  const _StepCard(
      {required this.step, required this.isLast, required this.delay});

  @override
  State<_StepCard> createState() => _StepCardState();
}

class _StepCardState extends State<_StepCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fade  = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween(begin: const Offset(0, 0.12), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    Future.delayed(widget.delay, () { if (mounted) _ctrl.forward(); });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final s = widget.step;
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Timeline column
              SizedBox(
                width: 56,
                child: Column(
                  children: [
                    const SizedBox(height: 4),
                    // Icon circle
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: s.accent.withOpacity(0.12),
                        border: Border.all(color: s.accent.withOpacity(0.35), width: 1.5),
                      ),
                      child: Icon(s.icon, color: s.accent, size: 20),
                    ),
                    // Line connecting to next
                    if (!widget.isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                s.accent.withOpacity(0.4),
                                s.accent.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      )
                    else
                      const SizedBox(height: 24),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            s.number,
                            style: TextStyle(
                              color: s.accent.withOpacity(0.5),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                            ),
                          ),
                          if (s.tag != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: s.accent.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: s.accent.withOpacity(0.3), width: 1),
                              ),
                              child: Text(s.tag!,
                                  style: TextStyle(
                                      color: s.accent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5)),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(s.title,
                          style: const TextStyle(
                              color: _kWhite90,
                              fontSize: 15,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 7),
                      Text(s.description,
                          style: const TextStyle(
                              color: _kTextDim, fontSize: 13, height: 1.6)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Animated mesh background ──────────────────────────────────────────────────
class _AnimatedMesh extends StatelessWidget {
  final AnimationController controller;
  const _AnimatedMesh({required this.controller});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: controller,
        builder: (_, __) => CustomPaint(
          painter: _MeshPainter(controller.value),
          child: const SizedBox.expand(),
        ),
      );
}

class _MeshPainter extends CustomPainter {
  final double t;
  _MeshPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_kNavy, Color(0xFF080D18)],
      ).createShader(Offset.zero & size));
    _orb(canvas, size,
        cx: size.width * (0.1 + 0.1 * math.sin(t * math.pi * 2)),
        cy: size.height * (0.15 + 0.07 * math.cos(t * math.pi * 2)),
        r: size.width * 0.5, color: _kTeal.withOpacity(0.05));
    _orb(canvas, size,
        cx: size.width * (0.9 + 0.07 * math.cos(t * math.pi * 2)),
        cy: size.height * (0.5 + 0.08 * math.sin(t * math.pi * 2 + 1)),
        r: size.width * 0.4, color: const Color(0xFF1565C0).withOpacity(0.06));
    final gp = Paint()..color = Colors.white.withOpacity(0.018)..strokeWidth = 0.5;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gp);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gp);
    }
  }

  void _orb(Canvas canvas, Size size,
      {required double cx, required double cy,
      required double r, required Color color}) {
    canvas.drawCircle(Offset(cx, cy), r, Paint()
      ..shader = RadialGradient(colors: [color, Colors.transparent])
          .createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)));
  }

  @override
  bool shouldRepaint(_MeshPainter old) => old.t != t;
}