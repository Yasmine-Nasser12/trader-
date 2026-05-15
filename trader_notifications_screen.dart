import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '/providers/theme_provider.dart';

// ══════════════════════════════════════════════════════════════════════════════
//  TraderNotificationsScreen
//  Animations ported 1:1 from DriverNotificationsScreen:
//  • Page entry:       fade + slide y(0.04→0) easeOut 450ms
//  • Title header:     spring slide y(-0.6→0) + fade, delay 100ms
//  • Group labels:     fade, Today delay 250ms / Earlier delay 700ms
//  • Cards stagger:    spring slide x(-0.12→0) + fade, delay 300ms + i*120ms
//  • Timeline dots:    spring scale 0→1 bounce, delay 500ms + i*120ms
//  • Live dot pulse:   scale 1→1.3→1 + opacity 2s loop (for running items)
//  • Progress bar:     animated 0→value 1500ms easeInOut, delay 800ms
//  • Truck icon wobble: ±5° rotation 3s loop
//  • whileTap:         _PressScale 0.92
//  • _SpringCurve:     custom physics spring (stiffness/damping/mass)
// ══════════════════════════════════════════════════════════════════════════════

// ── Spring curve (same as driver) ────────────────────────────────────────────
class _SpringCurve extends Curve {
  final double stiffness, damping, mass;
  const _SpringCurve(
      {required this.stiffness, required this.damping, required this.mass});

  @override
  double transformInternal(double t) {
    final omega0 = math.sqrt(stiffness / mass);
    final zeta   = damping / (2 * math.sqrt(stiffness * mass));
    if (zeta < 1) {
      final omegaD = omega0 * math.sqrt(1 - zeta * zeta);
      return 1 -
          math.exp(-zeta * omega0 * t) *
              (math.cos(omegaD * t) +
                  (zeta * omega0 / omegaD) * math.sin(omegaD * t));
    }
    return 1 - math.exp(-omega0 * t) * (1 + omega0 * t);
  }
}

// ── Press scale ───────────────────────────────────────────────────────────────
class _PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const _PressScale(
      {required this.child, this.onTap, this.scale = 0.92});

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
    _anim = Tween<double>(begin: 1.0, end: widget.scale)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => _ctrl.forward(),
        onTapUp: (_) { _ctrl.reverse(); widget.onTap?.call(); },
        onTapCancel: () => _ctrl.reverse(),
        child: ScaleTransition(scale: _anim, child: widget.child),
      );
}

// ══════════════════════════════════════════════════════════════════════════════
//  DATA MODEL
// ══════════════════════════════════════════════════════════════════════════════
enum _NotifType { actionRequired, update, completed }

class _TraderNotif {
  final String? time;
  final String group, badge, title, body, btnText;
  final _NotifType type;
  final IconData icon;
  final bool hasProgress;
  final double progress;
  const _TraderNotif({
    this.time,
    required this.group,
    required this.type,
    required this.badge,
    required this.icon,
    required this.title,
    required this.body,
    required this.btnText,
    this.hasProgress = false,
    this.progress = -1.0,
  });
}

const _kNotifs = [
  _TraderNotif(
    time: '2:45 PM', group: 'Today',
    type: _NotifType.actionRequired, badge: 'Action Required',
    icon: Icons.check_circle_outline_rounded,
    title: 'Driver accepted shipment',
    body: 'Driver Ahmed has accepted your shipment #SH-4521 from Cairo to Alexandria',
    btnText: 'Track Shipment',
    hasProgress: true, progress: 0.47),
  _TraderNotif(
    time: '11:20 AM', group: 'Today',
    type: _NotifType.update, badge: 'Update',
    icon: Icons.inventory_2_outlined,
    title: 'Shipment in transit',
    body: 'Your shipment #SH-4518 is now on the way to Giza. Expected delivery: 3:00 PM',
    btnText: 'Track Shipment',
    hasProgress: true, progress: 1.0),
  _TraderNotif(
    time: null, group: 'Earlier',
    type: _NotifType.completed, badge: 'Completed',
    icon: Icons.description_outlined,
    title: 'Invoice generated',
    body: 'Invoice #INV-8845 for 850 EGP is ready. Payment processed successfully',
    btnText: 'View Invoice'),
  _TraderNotif(
    time: '2 days ago', group: 'Earlier',
    type: _NotifType.completed, badge: 'Completed',
    icon: Icons.attach_money_rounded,
    title: 'Payment completed',
    body: 'Payment of 1,200 EGP has been processed for shipment #SH-4507',
    btnText: 'View Invoice'),
];

// ══════════════════════════════════════════════════════════════════════════════
//  SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class TraderNotificationsScreen extends StatefulWidget {
  const TraderNotificationsScreen({super.key});

  @override
  State<TraderNotificationsScreen> createState() =>
      _TraderNotificationsScreenState();
}

class _TraderNotificationsScreenState
    extends State<TraderNotificationsScreen> with TickerProviderStateMixin {

  // Page
  late AnimationController _pageCtrl;
  late Animation<double>   _pageFade;
  late Animation<Offset>   _pageSlide;

  // Header title (spring slide same as driver)
  late AnimationController _headerCtrl;
  late Animation<double>   _headerFade;
  late Animation<Offset>   _headerSlide;

  // Group labels
  late AnimationController _todayLabelCtrl;
  late Animation<double>   _todayLabelFade;
  late AnimationController _earlierLabelCtrl;
  late Animation<double>   _earlierLabelFade;

  // Cards stagger (spring x slide same as driver)
  final List<AnimationController> _cardCtrls  = [];
  final List<Animation<double>>   _cardFades  = [];
  final List<Animation<Offset>>   _cardSlides = [];

  // Timeline dots (spring scale bounce same as driver)
  final List<AnimationController> _dotCtrls  = [];
  final List<Animation<double>>   _dotScales = [];

  // Live pulse (same as driver running dot)
  late AnimationController _pulseCtrl;
  late Animation<double>   _pulseScale;
  late Animation<double>   _pulseOpacity;

  // Progress bars
  late AnimationController _progressCtrl1;
  late Animation<double>   _progressAnim1;
  late AnimationController _progressCtrl2;
  late Animation<double>   _progressAnim2;

  // Truck wobble (same as driver)
  late AnimationController _wobbleCtrl;
  late Animation<double>   _wobbleAngle;

  static const int _kTotal = 4;
  static const int _kDelayChildren = 300;
  static const int _kStaggerMs    = 120;

  Color _typeColor(_NotifType t) {
    switch (t) {
      case _NotifType.actionRequired: return const Color(0xFFFF8904);
      case _NotifType.update:         return const Color(0xFF3B82F6);
      case _NotifType.completed:      return const Color(0xFF00D5BE);
    }
  }

  @override
  void initState() {
    super.initState();

    // Page
    _pageCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 450))
      ..forward();
    _pageFade  = CurvedAnimation(parent: _pageCtrl, curve: Curves.easeOut);
    _pageSlide = Tween<Offset>(
            begin: const Offset(0, 0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _pageCtrl, curve: Curves.easeOut));

    // Header spring slide (same as driver)
    _headerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _headerFade  = CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);
    _headerSlide = Tween<Offset>(
            begin: const Offset(0, -0.6), end: Offset.zero)
        .animate(CurvedAnimation(parent: _headerCtrl,
            curve: const _SpringCurve(
                stiffness: 120, damping: 18, mass: 0.5)));
    Future.delayed(const Duration(milliseconds: 100),
        () { if (mounted) _headerCtrl.forward(); });

    // Group labels (same delays as driver)
    _todayLabelCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _todayLabelFade = CurvedAnimation(
        parent: _todayLabelCtrl, curve: Curves.easeOut);
    Future.delayed(const Duration(milliseconds: 250),
        () { if (mounted) _todayLabelCtrl.forward(); });

    _earlierLabelCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _earlierLabelFade = CurvedAnimation(
        parent: _earlierLabelCtrl, curve: Curves.easeOut);
    Future.delayed(const Duration(milliseconds: 700),
        () { if (mounted) _earlierLabelCtrl.forward(); });

    // Cards: spring x slide (same as driver)
    for (int i = 0; i < _kTotal; i++) {
      final c = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 700));
      _cardCtrls.add(c);
      _cardFades.add(CurvedAnimation(parent: c, curve: Curves.easeOut));
      _cardSlides.add(
          Tween<Offset>(begin: const Offset(-0.12, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: c,
                  curve: const _SpringCurve(
                      stiffness: 120, damping: 18, mass: 0.8))));
      Future.delayed(
          Duration(milliseconds: _kDelayChildren + i * _kStaggerMs),
          () { if (mounted) c.forward(); });
    }

    // Dots: spring scale bounce (same as driver)
    for (int i = 0; i < _kTotal; i++) {
      final c = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 500));
      _dotCtrls.add(c);
      _dotScales.add(Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: c,
              curve: const _SpringCurve(
                  stiffness: 200, damping: 15, mass: 1.0))));
      Future.delayed(
          Duration(milliseconds: _kDelayChildren + i * _kStaggerMs + 200),
          () { if (mounted) c.forward(); });
    }

    // Pulse (same as driver)
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat();
    _pulseScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.3), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.3, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
    _pulseOpacity = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.6, end: 0.2), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 0.2, end: 0.6), weight: 50),
    ]).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));

    // Progress bars (same as driver)
    _progressCtrl1 = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));
    _progressAnim1 = Tween<double>(begin: 0.0, end: 0.47).animate(
        CurvedAnimation(parent: _progressCtrl1,
            curve: const Cubic(0.4, 0.0, 0.2, 1.0)));
    Future.delayed(const Duration(milliseconds: 800),
        () { if (mounted) _progressCtrl1.forward(); });

    _progressCtrl2 = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));
    _progressAnim2 = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _progressCtrl2,
            curve: const Cubic(0.4, 0.0, 0.2, 1.0)));
    Future.delayed(const Duration(milliseconds: 1000),
        () { if (mounted) _progressCtrl2.forward(); });

    // Wobble (same as driver)
    _wobbleCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 3000))
      ..repeat();
    _wobbleAngle = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 0.0, end: 5.0 * math.pi / 180), weight: 25),
      TweenSequenceItem(
          tween: Tween(
              begin: 5.0 * math.pi / 180, end: -5.0 * math.pi / 180),
          weight: 50),
      TweenSequenceItem(
          tween: Tween(begin: -5.0 * math.pi / 180, end: 0.0), weight: 25),
    ]).animate(
        CurvedAnimation(parent: _wobbleCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _headerCtrl.dispose();
    _todayLabelCtrl.dispose();
    _earlierLabelCtrl.dispose();
    for (final c in _cardCtrls) c.dispose();
    for (final c in _dotCtrls)  c.dispose();
    _pulseCtrl.dispose();
    _progressCtrl1.dispose();
    _progressCtrl2.dispose();
    _wobbleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final kBg    = isDark ? const Color(0xFF0D1F2D) : const Color(0xFFEFF6F5);
    final kCard  = isDark ? const Color(0xFF0F1C2E) : Colors.white;
    final kText  = isDark ? Colors.white : const Color(0xFF0A1628);
    final kMuted = isDark
        ? Colors.white.withOpacity(0.45)
        : const Color(0xFF8A9BB0);
    final kBorder = isDark ? const Color(0xFF1A3550) : const Color(0xFFE2EAF0);
    final kDeep   = isDark ? const Color(0xFF0A1520) : const Color(0xFFF0F7F6);

    final today   = _kNotifs.asMap().entries
        .where((e) => e.value.group == 'Today').toList();
    final earlier = _kNotifs.asMap().entries
        .where((e) => e.value.group == 'Earlier').toList();

    return Scaffold(
      backgroundColor: kBg,
      body: FadeTransition(
        opacity: _pageFade,
        child: SlideTransition(
          position: _pageSlide,
          child: SafeArea(
            child: Column(children: [

              // ── Header ──
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(children: [
                  _PressScale(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 38, height: 38,
                      decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: kBorder),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded,
                          color: Color(0xFF00D5BE), size: 16),
                    ),
                  ),
                  const SizedBox(width: 14),
                  FadeTransition(
                    opacity: _headerFade,
                    child: SlideTransition(
                      position: _headerSlide,
                      child: Text('Notifications',
                          style: TextStyle(
                              color: kText, fontSize: 22,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 16),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Container(
                    decoration: BoxDecoration(
                        color: kCard,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: kBorder),
                        boxShadow: isDark ? [] : [
                          BoxShadow(color: Colors.black.withOpacity(0.04),
                              blurRadius: 12, offset: const Offset(0, 4))
                        ]),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        // ── Today ──
                        FadeTransition(
                          opacity: _todayLabelFade,
                          child: Text('Today',
                              style: TextStyle(
                                  color: kText, fontSize: 16,
                                  fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 16),
                        ...today.map((e) {
                          final i     = e.key;
                          final notif = e.value;
                          final isLast = i == today.last.key;
                          return _buildNotifItem(
                            i: i,
                            notif: notif,
                            isLast: isLast,
                            isDark: isDark,
                            kCard: kCard,
                            kDeep: kDeep,
                            kText: kText,
                            kMuted: kMuted,
                            kBorder: kBorder,
                          );
                        }),
                        const SizedBox(height: 24),

                        // ── Earlier ──
                        FadeTransition(
                          opacity: _earlierLabelFade,
                          child: Text('Earlier',
                              style: TextStyle(
                                  color: kText, fontSize: 16,
                                  fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 16),
                        ...earlier.map((e) {
                          final i     = e.key;
                          final notif = e.value;
                          final isLast = i == earlier.last.key;
                          return _buildNotifItem(
                            i: i,
                            notif: notif,
                            isLast: isLast,
                            isDark: isDark,
                            kCard: kCard,
                            kDeep: kDeep,
                            kText: kText,
                            kMuted: kMuted,
                            kBorder: kBorder,
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildNotifItem({
    required int i,
    required _TraderNotif notif,
    required bool isLast,
    required bool isDark,
    required Color kCard,
    required Color kDeep,
    required Color kText,
    required Color kMuted,
    required Color kBorder,
  }) {
    final color     = _typeColor(notif.type);
    final cardFade  = i < _cardFades.length  ? _cardFades[i]  : const AlwaysStoppedAnimation(1.0);
    final cardSlide = i < _cardSlides.length ? _cardSlides[i] : const AlwaysStoppedAnimation(Offset.zero);
    final dotScale  = i < _dotScales.length  ? _dotScales[i]  : const AlwaysStoppedAnimation(1.0);
    final isRunning = notif.hasProgress && notif.progress < 1.0 && notif.progress > 0;
    final isComplete = notif.progress == 1.0;
    final progressAnim = i == 0 ? _progressAnim1 : _progressAnim2;
    final isFilled  = notif.type == _NotifType.actionRequired;

    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // ── Timeline column (same structure as driver) ──
        SizedBox(
          width: 24,
          child: Column(children: [
            ScaleTransition(
              scale: dotScale,
              child: SizedBox(
                width: 24, height: 24,
                child: Stack(alignment: Alignment.center, children: [
                  // Pulse ring for active items
                  if (isRunning)
                    AnimatedBuilder(
                      animation: _pulseCtrl,
                      builder: (_, __) => Transform.scale(
                        scale: _pulseScale.value,
                        child: Opacity(
                          opacity: _pulseOpacity.value,
                          child: Container(
                            width: 24, height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: color.withOpacity(0.6),
                              boxShadow: [BoxShadow(
                                color: color.withOpacity(0.5),
                                blurRadius: 12, spreadRadius: 2)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  Container(
                    width: 24, height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withOpacity(0.3),
                      border: Border.all(color: color, width: 1.6),
                    ),
                    child: Center(
                      child: isRunning
                          ? AnimatedBuilder(
                              animation: _pulseCtrl,
                              builder: (_, __) => Transform.scale(
                                scale: _pulseScale.value * 0.9,
                                child: Container(
                                  width: 8, height: 8,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: color),
                                ),
                              ),
                            )
                          : Container(
                              width: 8, height: 8,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle, color: color),
                            ),
                    ),
                  ),
                ]),
              ),
            ),
            if (!isLast)
              Expanded(
                child: Container(
                  width: 2,
                  color: const Color(0xFF00D5BE).withOpacity(0.2),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 12),

        // ── Notification card (spring x slide — same as driver) ──
        Expanded(
          child: FadeTransition(
            opacity: cardFade,
            child: SlideTransition(
              position: cardSlide,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (notif.time != null) ...[
                      Text(notif.time!,
                          style: TextStyle(
                              color: kMuted.withOpacity(0.7),
                              fontSize: 11)),
                      const SizedBox(height: 6),
                    ],
                    _PressScale(
                      onTap: () {},
                      child: Container(
                        decoration: BoxDecoration(
                          color: kDeep,
                          borderRadius: BorderRadius.circular(18),
                          border: isDark
                              ? Border.all(
                                  color: const Color(0xFF00D5BE).withOpacity(0.1),
                                  width: 0.8)
                              : Border.all(color: color.withOpacity(0.15)),
                          boxShadow: isDark ? [] : [
                            BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 4))
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            // Badge + progress bar (same as driver)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                              child: Row(children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                      color: color.withOpacity(
                                          isDark ? 0.15 : 0.12),
                                      borderRadius:
                                          BorderRadius.circular(20),
                                      border: isDark
                                          ? Border.all(
                                              color: color.withOpacity(0.4),
                                              width: 0.8)
                                          : null),
                                  child: Text(notif.badge,
                                      style: TextStyle(
                                          color: color, fontSize: 11,
                                          fontWeight: FontWeight.w600)),
                                ),
                                if (notif.hasProgress) ...[
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius:
                                          BorderRadius.circular(99),
                                      child: AnimatedBuilder(
                                        animation: progressAnim,
                                        builder: (_, __) =>
                                            LinearProgressIndicator(
                                          value: progressAnim.value,
                                          minHeight: 4,
                                          backgroundColor:
                                              Colors.white.withOpacity(0.1),
                                          valueColor:
                                              AlwaysStoppedAnimation(color),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  AnimatedBuilder(
                                    animation: progressAnim,
                                    builder: (_, __) => Text(
                                      '${(progressAnim.value * 100).round()}%',
                                      style: TextStyle(
                                          color: color, fontSize: 11,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              ]),
                            ),

                            // Card body (same structure as driver)
                            Container(
                              margin: const EdgeInsets.all(10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                  color: kCard,
                                  borderRadius: BorderRadius.circular(12)),
                              child: Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  // Icon: wobble for active, static otherwise
                                  isRunning
                                      ? AnimatedBuilder(
                                          animation: _wobbleAngle,
                                          builder: (_, child) =>
                                              Transform.rotate(
                                            angle: _wobbleAngle.value,
                                            child: child,
                                          ),
                                          child: Container(
                                            width: 40, height: 40,
                                            decoration: BoxDecoration(
                                                color:
                                                    color.withOpacity(0.12),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        12)),
                                            child: Icon(notif.icon,
                                                color: color, size: 20)),
                                        )
                                      : Container(
                                          width: 40, height: 40,
                                          decoration: BoxDecoration(
                                              color: color.withOpacity(0.12),
                                              borderRadius:
                                                  BorderRadius.circular(12)),
                                          child: Icon(notif.icon,
                                              color: color, size: 20)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(notif.title,
                                            style: TextStyle(
                                                color: kText,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600)),
                                        const SizedBox(height: 4),
                                        Text(notif.body,
                                            style: TextStyle(
                                                color: isDark
                                                    ? Colors.white
                                                        .withOpacity(0.55)
                                                    : const Color(0xFF6B8096),
                                                fontSize: 12,
                                                height: 1.5)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Action button
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                              child: isFilled
                                  ? _PressScale(
                                      onTap: () {},
                                      child: Container(
                                        width: double.infinity,
                                        height: 44,
                                        decoration: BoxDecoration(
                                            color: color,
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                        alignment: Alignment.center,
                                        child: Text(notif.btnText,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14)),
                                      ))
                                  : Align(
                                      alignment: Alignment.centerLeft,
                                      child: _PressScale(
                                        onTap: () {},
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 7),
                                          decoration: BoxDecoration(
                                            color: color.withOpacity(
                                                isDark ? 0.12 : 0.10),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                                color: color.withOpacity(
                                                    isDark ? 0.3 : 0.4),
                                                width: 0.8),
                                          ),
                                          child: Text(notif.btnText,
                                              style: TextStyle(
                                                  color: color,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 13)),
                                        ),
                                      )),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}