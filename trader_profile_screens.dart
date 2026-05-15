import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '/providers/theme_provider.dart';
import '/providers/user_provider.dart';

// ═══════════════════════════════════════════════════════════════════════════
//  TRADER PROFILE SCREENS — trader_profile_screen.dart
//  ✅ Full Driver-matching animation system applied
//  ✅ Trader structure & layout preserved exactly
//  ✅ Logout dialog matches Driver's custom _LogoutDialog
//  ✅ Spring curve, ring, pulse, wobble, stagger — all ported
// ═══════════════════════════════════════════════════════════════════════════

// ─── local palette (matches Driver palette) ──────────────────────────────
const Color _kBg      = Color(0xFF0D1F2D);
const Color _kCard    = Color(0xFF152232);
const Color _kPrimary = Color(0xFF00D5BE);
const Color _kMuted   = Color(0xFF4A6572);
const Color _kDeep    = Color(0xFF0A1828);
const Color _kBorder  = Color(0xFF1A3550);
const Color _kOrange  = Color(0xFFFF8C00);
const Color _kRed     = Color(0xFFFF476D);

// ══════════════════════════════════════════════════════════════════════════
//  _SpringCurve — exact copy from Driver
// ══════════════════════════════════════════════════════════════════════════
class _SpringCurve extends Curve {
  final double stiffness, damping, mass;
  const _SpringCurve(
      {required this.stiffness,
      required this.damping,
      required this.mass});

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
    } else {
      return 1 - math.exp(-omega0 * t) * (1 + omega0 * t);
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  _PressScale — exact copy from Driver (scale: 0.92 default)
// ══════════════════════════════════════════════════════════════════════════
class _PressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final double scale;
  const _PressScale(
      {required this.child, required this.onTap, this.scale = 0.92});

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
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => _ctrl.forward(),
        onTapUp: (_) {
          _ctrl.reverse();
          widget.onTap();
        },
        onTapCancel: () => _ctrl.reverse(),
        child: ScaleTransition(scale: _anim, child: widget.child),
      );
}

// ══════════════════════════════════════════════════════════════════════════
//  TRADER PROFILE SCREEN  (matches DriverProfileScreen animation system)
// ══════════════════════════════════════════════════════════════════════════
class TraderProfileScreen extends StatefulWidget {
  const TraderProfileScreen({super.key});

  @override
  State<TraderProfileScreen> createState() => _TraderProfileScreenState();
}

class _TraderProfileScreenState extends State<TraderProfileScreen>
    with TickerProviderStateMixin {

  // ── Controllers — mirrors Driver exactly ──
  late AnimationController _pageCtrl;
  late AnimationController _avatarCtrl;
  late AnimationController _ringCtrl;
  late AnimationController _headerCtrl;
  late AnimationController _statsCtrl;
  late AnimationController _counterCtrl;
  late AnimationController _btnCtrl;
  final List<AnimationController> _itemCtrls  = [];

  // ── Animations ──
  late Animation<double> _pageFade;
  late Animation<Offset> _pageSlide;
  late Animation<double> _avatarScale;
  late Animation<double> _ringAngle;
  late Animation<double> _nameFade;
  late Animation<Offset> _nameSlide;
  late Animation<double> _roleFade;
  late Animation<Offset> _roleSlide;
  late Animation<double> _btnScale;

  final List<Animation<double>> _statsFade  = [];
  final List<Animation<Offset>> _statsSlide = [];
  final List<Animation<double>> _itemFades  = [];
  final List<Animation<Offset>> _itemSlides = [];

  // Counter animations (Trader-specific)
  late Animation<int> _totalCount;
  late Animation<int> _activeCount;
  late Animation<int> _completedCount;
  late Animation<int> _driversCount;

  static const int _optionCount = 9;

  @override
  void initState() {
    super.initState();

    // ── Page fade+slide (Driver pattern) ──
    _pageCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 550))
      ..forward();
    _pageFade  = CurvedAnimation(parent: _pageCtrl, curve: Curves.easeOut);
    _pageSlide = Tween<Offset>(
            begin: const Offset(0, -0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _pageCtrl, curve: Curves.easeOut));

    // ── Avatar elasticOut bounce (Driver pattern) ──
    _avatarCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _avatarScale = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _avatarCtrl, curve: Curves.elasticOut));
    Future.delayed(const Duration(milliseconds: 150),
        () { if (mounted) _avatarCtrl.forward(); });

    // ── Rotating sweep-gradient ring (Driver pattern) ──
    _ringCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 30))
      ..repeat();
    _ringAngle = Tween<double>(begin: 0, end: 2 * math.pi).animate(_ringCtrl);

    // ── Header name/role staggered (Driver pattern) ──
    _headerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _nameFade  = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _headerCtrl,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _nameSlide = Tween<Offset>(
            begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _headerCtrl,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _roleFade  = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _headerCtrl,
            curve: const Interval(0.3, 1.0, curve: Curves.easeOut)));
    _roleSlide = Tween<Offset>(
            begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(CurvedAnimation(parent: _headerCtrl,
            curve: const Interval(0.3, 1.0, curve: Curves.easeOut)));
    Future.delayed(const Duration(milliseconds: 300),
        () { if (mounted) _headerCtrl.forward(); });

    // ── Stats row stagger (Driver pattern, 4 items) ──
    _statsCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    for (int i = 0; i < 4; i++) {
      final start = i * 0.18;
      final end   = (start + 0.5).clamp(0.0, 1.0);
      _statsFade.add(Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: _statsCtrl,
              curve: Interval(start, end, curve: Curves.easeOut))));
      _statsSlide.add(
          Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
              .animate(CurvedAnimation(parent: _statsCtrl,
                  curve: Interval(start, end, curve: Curves.easeOut))));
    }
    Future.delayed(const Duration(milliseconds: 400),
        () { if (mounted) _statsCtrl.forward(); });

    // ── Counter animation (Trader-specific, like Driver's stats anim) ──
    _counterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _totalCount     = IntTween(begin: 0, end: 70).animate(
        CurvedAnimation(parent: _counterCtrl, curve: Curves.easeOut));
    _activeCount    = IntTween(begin: 0, end: 12).animate(
        CurvedAnimation(parent: _counterCtrl, curve: Curves.easeOut));
    _completedCount = IntTween(begin: 0, end: 50).animate(
        CurvedAnimation(parent: _counterCtrl, curve: Curves.easeOut));
    _driversCount   = IntTween(begin: 0, end: 45).animate(
        CurvedAnimation(parent: _counterCtrl, curve: Curves.easeOut));
    Future.delayed(const Duration(milliseconds: 400),
        () { if (mounted) _counterCtrl.forward(); });

    // ── Back/share button elasticOut (Driver pattern) ──
    _btnCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();
    _btnScale = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _btnCtrl, curve: Curves.elasticOut));

    // ── Option rows stagger (Driver settings pattern, 9 items) ──
    for (int i = 0; i < _optionCount; i++) {
      final c = AnimationController(
          vsync: this, duration: const Duration(milliseconds: 350));
      _itemCtrls.add(c);
      _itemFades.add(CurvedAnimation(parent: c, curve: Curves.easeOut));
      _itemSlides.add(
          Tween<Offset>(begin: const Offset(0.08, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: c, curve: Curves.easeOut)));
      Future.delayed(Duration(milliseconds: 500 + i * 60),
          () { if (mounted) c.forward(); });
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _avatarCtrl.dispose();
    _ringCtrl.dispose();
    _headerCtrl.dispose();
    _statsCtrl.dispose();
    _counterCtrl.dispose();
    _btnCtrl.dispose();
    for (final c in _itemCtrls) c.dispose();
    super.dispose();
  }

  Widget _animatedItem(int i, Widget child) {
    final fade  = i < _itemFades.length  ? _itemFades[i]  : const AlwaysStoppedAnimation(1.0);
    final slide = i < _itemSlides.length ? _itemSlides[i] : const AlwaysStoppedAnimation(Offset.zero);
    return FadeTransition(
        opacity: fade,
        child: SlideTransition(position: slide, child: child));
  }

  // ── Theme helpers ──
  Color _bg(bool isDark)     => isDark ? const Color(0xFF0D1F2D) : const Color(0xFFF5F8FA);
  Color _card(bool isDark)   => isDark ? const Color(0xFF152232) : Colors.white;
  Color _text(bool isDark)   => isDark ? Colors.white : const Color(0xFF1A2A3A);
  Color _muted(bool isDark)  => isDark ? const Color(0xFF5F7E97) : const Color(0xFF8A9BB0);
  Color _border(bool isDark) => isDark ? const Color(0xFF1A3550) : const Color(0xFFE2EAF0);

  @override
  Widget build(BuildContext context) {
    final isDark   = context.watch<ThemeProvider>().isDark;
    final user     = context.watch<UserProvider>();
    final name     = user.fullName.isNotEmpty ? user.fullName : 'Maro Ahmed';
    final email    = user.email.isNotEmpty ? user.email : 'Trader@truckmate.com';
    final initials = name.trim().split(' ').take(2)
        .map((w) => w[0].toUpperCase()).join();

    final kBg     = _bg(isDark);
    final kCard   = _card(isDark);
    final kText   = _text(isDark);
    final kMuted  = _muted(isDark);
    final kBorder = _border(isDark);

    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: ScaleTransition(
          scale: _btnScale,
          child: _PressScale(
            onTap: () => Navigator.pop(context),
            child: Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: kCard,
                shape: BoxShape.circle,
                border: Border.all(color: kBorder),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: _kPrimary, size: 16),
            ),
          ),
        ),
        title: FadeTransition(
          opacity: _nameFade,
          child: Text('Profile',
              style: TextStyle(
                  color: kText,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
        ),
        centerTitle: true,
      ),
      body: FadeTransition(
        opacity: _pageFade,
        child: SlideTransition(
          position: _pageSlide,
          child: Stack(children: [

            // ── Background radial glow (Trader's original pattern) ──
            Positioned(
              top: 120, left: -8,
              child: Container(
                width: 369, height: 280,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(200),
                  gradient: RadialGradient(
                    colors: [
                      _kPrimary.withOpacity(0.07),
                      const Color(0xFF00D3F2).withOpacity(0.04),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),

            SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                const SizedBox(height: 8),

                // ── Animated Avatar with rotating ring (Driver pattern) ──
                ScaleTransition(
                  scale: _avatarScale,
                  child: _AnimatedAvatarRing(
                      initials: initials, ringAngle: _ringAngle),
                ),
                const SizedBox(height: 12),

                // ── Name — staggered slide (Driver pattern) ──
                FadeTransition(
                  opacity: _nameFade,
                  child: SlideTransition(
                    position: _nameSlide,
                    child: Text(name,
                        style: TextStyle(
                            color: kText,
                            fontSize: 22,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 4),

                FadeTransition(
                  opacity: _roleFade,
                  child: SlideTransition(
                    position: _roleSlide,
                    child: Text(email,
                        style: TextStyle(color: kMuted, fontSize: 13)),
                  ),
                ),
                const SizedBox(height: 6),

                FadeTransition(
                  opacity: _roleFade,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: _kPrimary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kPrimary.withOpacity(0.3)),
                    ),
                    child: const Text('Trader',
                        style: TextStyle(
                            color: _kPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Stats row with counter + stagger (Driver + Trader blend) ──
                AnimatedBuilder(
                  animation: _counterCtrl,
                  builder: (_, __) => Container(
                    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                    decoration: BoxDecoration(
                      color: kCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kBorder),
                      boxShadow: isDark ? [] : [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12, offset: const Offset(0, 4))
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(0, Icons.inventory_2_outlined,
                            '${_totalCount.value}', 'Total Ships', kCard, kMuted, isDark),
                        _buildStatItem(1, Icons.access_time,
                            '${_activeCount.value}', 'Active', kCard, kMuted, isDark),
                        _buildStatItem(2, Icons.check_circle_outline,
                            '${_completedCount.value}', 'Completed', kCard, kMuted, isDark),
                        _buildStatItem(3, Icons.people_outline,
                            '${_driversCount.value}', 'Drivers', kCard, kMuted, isDark),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Option rows: staggered (Driver Settings pattern) ──
                _animatedItem(0, _MenuItem(
                  icon: Icons.person_outline,
                  title: 'Your profile',
                  kCard: kCard, kText: kText,
                  kMuted: kMuted, kBorder: kBorder,
                  onTap: () => Navigator.pushNamed(context, '/trader_details'),
                )),
                _animatedItem(1, _MenuItem(
                  icon: Icons.payment_outlined,
                  title: 'Payment Methods',
                  kCard: kCard, kText: kText,
                  kMuted: kMuted, kBorder: kBorder,
                  onTap: () {},
                )),
                _animatedItem(2, _DarkModeItem(
                    kCard: kCard, kText: kText, kBorder: kBorder)),
                _animatedItem(3, _MenuItem(
                  icon: Icons.language_outlined,
                  title: 'Language',
                  kCard: kCard, kText: kText,
                  kMuted: kMuted, kBorder: kBorder,
                  onTap: () {},
                )),
                _animatedItem(4, _MenuItem(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'My Wallet',
                  kCard: kCard, kText: kText,
                  kMuted: kMuted, kBorder: kBorder,
                  onTap: () => Navigator.pushNamed(context, '/my_wallet'),
                )),
                _animatedItem(5, _MenuItem(
                  icon: Icons.person_add_outlined,
                  title: 'Invite Friends',
                  kCard: kCard, kText: kText,
                  kMuted: kMuted, kBorder: kBorder,
                  onTap: () {},
                )),
                _animatedItem(6, _MenuItem(
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  kCard: kCard, kText: kText,
                  kMuted: kMuted, kBorder: kBorder,
                  onTap: () => Navigator.pushNamed(context, '/trader_advanced_settings'),
                )),
                _animatedItem(7, _MenuItem(
                  icon: Icons.help_outline,
                  title: 'Support Setting',
                  kCard: kCard, kText: kText,
                  kMuted: kMuted, kBorder: kBorder,
                  onTap: () {},
                )),
                _animatedItem(8, _MenuItem(
                  icon: Icons.logout_rounded,
                  title: 'Log out',
                  kCard: kCard, kText: kText,
                  kMuted: kMuted, kBorder: kBorder,
                  isLogout: true,
                  onTap: () => _confirmLogout(context),
                )),
                const SizedBox(height: 30),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildStatItem(int i, IconData icon, String value, String label,
      Color kCard, Color kMuted, bool isDark) {
    final fade  = i < _statsFade.length  ? _statsFade[i]  : const AlwaysStoppedAnimation(1.0);
    final slide = i < _statsSlide.length ? _statsSlide[i] : const AlwaysStoppedAnimation(Offset.zero);
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: Column(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: _kPrimary.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: _kPrimary.withOpacity(0.25)),
              boxShadow: isDark ? [] : [
                BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8)
              ],
            ),
            child: Icon(icon, color: _kPrimary, size: 20),
          ),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  color: _kPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(color: kMuted, fontSize: 11)),
        ]),
      ),
    );
  }

  // ── Logout dialog: Driver's _LogoutDialog style ──
  void _confirmLogout(BuildContext context) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (_, __, ___) {
        final isDark = context.read<ThemeProvider>().isDark;
        final kCard   = _card(isDark);
        final kText   = _text(isDark);
        final kMuted  = _muted(isDark);
        final kBorder = _border(isDark);
        return _LogoutDialog(
            kCard: kCard, kText: kText,
            kMuted: kMuted, kBorder: kBorder);
      },
      transitionBuilder: (_, anim, __, child) {
        final curved =
            CurvedAnimation(parent: anim, curve: Curves.easeOutBack);
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
              scale: Tween(begin: 0.85, end: 1.0).animate(curved),
              child: child),
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  Animated Avatar Ring — exact Driver port
// ══════════════════════════════════════════════════════════════════════════
class _AnimatedAvatarRing extends StatelessWidget {
  final String initials;
  final Animation<double> ringAngle;
  const _AnimatedAvatarRing(
      {required this.initials, required this.ringAngle});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96, height: 96,
      child: Stack(alignment: Alignment.center, children: [
        AnimatedBuilder(
          animation: ringAngle,
          builder: (_, __) => Transform.rotate(
            angle: ringAngle.value,
            child: Container(
              width: 96, height: 96,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    Color(0xFF009689),
                    Color(0xFF00BBA7),
                    Color(0xFF00B8DB),
                    Color(0xFF009689),
                  ],
                ),
              ),
            ),
          ),
        ),
        Container(
          width: 90, height: 90,
          decoration: const BoxDecoration(
              shape: BoxShape.circle, color: Color(0xFF192C3D)),
          child: Center(
            child: Container(
              width: 80, height: 80,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  // Trader uses orange/magenta gradient (original)
                  colors: [Color(0xFFFF8A00), Color(0xFFE52EE5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              alignment: Alignment.center,
              child: Text(initials,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 26)),
            ),
          ),
        ),
        Positioned(
          bottom: 2, right: 2,
          child: Container(
            width: 22, height: 22,
            decoration: BoxDecoration(
              color: _kPrimary,
              shape: BoxShape.circle,
              border: Border.all(color: _kBg, width: 2),
            ),
            child: const Icon(Icons.camera_alt, color: Colors.white, size: 12),
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  _LogoutDialog — Driver's custom dialog ported for Trader
// ══════════════════════════════════════════════════════════════════════════
class _LogoutDialog extends StatefulWidget {
  final Color kCard, kText, kMuted, kBorder;
  const _LogoutDialog(
      {required this.kCard,
      required this.kText,
      required this.kMuted,
      required this.kBorder});

  @override
  State<_LogoutDialog> createState() => _LogoutDialogState();
}

class _LogoutDialogState extends State<_LogoutDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _iconCtrl;
  late Animation<double> _iconScale;
  late Animation<double> _iconRotate;
  late Animation<double> _pulseOpacity;

  @override
  void initState() {
    super.initState();
    _iconCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat();
    _iconScale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.12), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.12, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _iconCtrl, curve: Curves.easeInOut));
    _iconRotate = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.06), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 0.06, end: -0.06), weight: 40),
      TweenSequenceItem(tween: Tween(begin: -0.06, end: 0.0), weight: 40),
    ]).animate(CurvedAnimation(parent: _iconCtrl, curve: Curves.easeInOut));
    _pulseOpacity = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 0.35, end: 0.0), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 0.35), weight: 50),
    ]).animate(_iconCtrl);
  }

  @override
  void dispose() {
    _iconCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        decoration: BoxDecoration(
          color: widget.kCard,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: widget.kBorder),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [

          // ── Animated icon (pulse + wobble) ──
          SizedBox(
            width: 80, height: 80,
            child: Stack(alignment: Alignment.center, children: [
              AnimatedBuilder(
                animation: _pulseOpacity,
                builder: (_, __) => Opacity(
                  opacity: _pulseOpacity.value,
                  child: Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _kRed.withOpacity(0.25),
                    ),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _iconCtrl,
                builder: (_, __) => Transform.rotate(
                  angle: _iconRotate.value,
                  child: Transform.scale(
                    scale: _iconScale.value,
                    child: Container(
                      width: 62, height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _kRed.withOpacity(0.15),
                        border: Border.all(
                            color: _kRed.withOpacity(0.5), width: 1.5),
                      ),
                      child: const Icon(Icons.logout_rounded,
                          color: _kRed, size: 28),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 20),

          Text('Logout',
              style: TextStyle(
                  color: widget.kText,
                  fontSize: 22,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('Are you sure you want to log out?',
              textAlign: TextAlign.center,
              style: TextStyle(color: widget.kMuted, fontSize: 14)),
          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: _kBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: widget.kBorder),
            ),
            child: Text(
              "You'll need to sign in again to access your account",
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: widget.kMuted, fontSize: 12, height: 1.5),
            ),
          ),
          const SizedBox(height: 20),

          Row(children: [
            // Cancel
            Expanded(
              child: _PressScale(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: _kBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _kPrimary.withOpacity(0.5)),
                  ),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.close_rounded, color: _kPrimary, size: 18),
                        SizedBox(width: 6),
                        Text('Cancel',
                            style: TextStyle(
                                color: _kPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700)),
                      ]),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Logout
            Expanded(
              child: _PressScale(
                onTap: () async {
                  Navigator.pop(context);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('isLoggedIn', false);
                  await prefs.remove('role');
                  if (context.mounted) {
                    Navigator.pushNamedAndRemoveUntil(
                        context, '/login', (r) => false);
                  }
                },
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFFFF2D55), _kRed]),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                          color: _kRed.withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4))
                    ],
                  ),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.logout_rounded,
                            color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Text('Logout',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700)),
                      ]),
                ),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  TRADER DETAILS SCREEN  (About + Shipments tabs)
//  ✅ Driver animation system applied — spring ring, elasticOut avatar,
//     staggered stats, animated tab underline, staggered content rows
// ══════════════════════════════════════════════════════════════════════════
class TraderDetailsScreen extends StatefulWidget {
  const TraderDetailsScreen({super.key});

  @override
  State<TraderDetailsScreen> createState() => _TraderDetailsScreenState();
}

class _TraderDetailsScreenState extends State<TraderDetailsScreen>
    with TickerProviderStateMixin {

  int _tab = 0;

  late AnimationController _pageCtrl;
  late AnimationController _avatarCtrl;
  late AnimationController _ringCtrl;
  late AnimationController _headerCtrl;
  late AnimationController _statsCtrl;
  late AnimationController _counterCtrl;
  late AnimationController _tabContentCtrl;
  late AnimationController _btnCtrl;

  late Animation<double> _pageFade;
  late Animation<Offset> _pageSlide;
  late Animation<double> _avatarScale;
  late Animation<double> _ringAngle;
  late Animation<double> _nameFade;
  late Animation<Offset> _nameSlide;
  late Animation<double> _roleFade;
  late Animation<Offset> _roleSlide;
  late Animation<double> _tabFade;
  late Animation<Offset> _tabSlide;
  late Animation<double> _btnScale;

  late Animation<int> _tripsCount;
  late Animation<int> _completedCount;

  final List<Animation<double>> _statsFade  = [];
  final List<Animation<Offset>> _statsSlide = [];

  @override
  void initState() {
    super.initState();

    _pageCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 550))
      ..forward();
    _pageFade  = CurvedAnimation(parent: _pageCtrl, curve: Curves.easeOut);
    _pageSlide = Tween<Offset>(
            begin: const Offset(0, -0.04), end: Offset.zero)
        .animate(CurvedAnimation(parent: _pageCtrl, curve: Curves.easeOut));

    _avatarCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));
    _avatarScale = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _avatarCtrl, curve: Curves.elasticOut));
    Future.delayed(const Duration(milliseconds: 150),
        () { if (mounted) _avatarCtrl.forward(); });

    _ringCtrl = AnimationController(
        vsync: this, duration: const Duration(seconds: 30))
      ..repeat();
    _ringAngle = Tween<double>(begin: 0, end: 2 * math.pi).animate(_ringCtrl);

    _headerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _nameFade  = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _headerCtrl,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _nameSlide = Tween<Offset>(
            begin: const Offset(0, 0.3), end: Offset.zero)
        .animate(CurvedAnimation(parent: _headerCtrl,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _roleFade  = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _headerCtrl,
            curve: const Interval(0.3, 1.0, curve: Curves.easeOut)));
    _roleSlide = Tween<Offset>(
            begin: const Offset(0, 0.4), end: Offset.zero)
        .animate(CurvedAnimation(parent: _headerCtrl,
            curve: const Interval(0.3, 1.0, curve: Curves.easeOut)));
    Future.delayed(const Duration(milliseconds: 300),
        () { if (mounted) _headerCtrl.forward(); });

    _statsCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    for (int i = 0; i < 4; i++) {
      final start = i * 0.18;
      final end   = (start + 0.5).clamp(0.0, 1.0);
      _statsFade.add(Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: _statsCtrl,
              curve: Interval(start, end, curve: Curves.easeOut))));
      _statsSlide.add(
          Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
              .animate(CurvedAnimation(parent: _statsCtrl,
                  curve: Interval(start, end, curve: Curves.easeOut))));
    }
    Future.delayed(const Duration(milliseconds: 400),
        () { if (mounted) _statsCtrl.forward(); });

    _counterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _tripsCount     = IntTween(begin: 0, end: 70).animate(
        CurvedAnimation(parent: _counterCtrl, curve: Curves.easeOut));
    _completedCount = IntTween(begin: 0, end: 50).animate(
        CurvedAnimation(parent: _counterCtrl, curve: Curves.easeOut));
    Future.delayed(const Duration(milliseconds: 400),
        () { if (mounted) _counterCtrl.forward(); });

    _tabContentCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350))
      ..forward();
    _tabFade  = CurvedAnimation(parent: _tabContentCtrl, curve: Curves.easeOut);
    _tabSlide = Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _tabContentCtrl, curve: Curves.easeOut));

    _btnCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..forward();
    _btnScale = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _btnCtrl, curve: Curves.elasticOut));
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _avatarCtrl.dispose();
    _ringCtrl.dispose();
    _headerCtrl.dispose();
    _statsCtrl.dispose();
    _counterCtrl.dispose();
    _tabContentCtrl.dispose();
    _btnCtrl.dispose();
    super.dispose();
  }

  void _switchTab(int tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    _tabContentCtrl.forward(from: 0);
  }

  Color _bg(bool isDark)     => isDark ? const Color(0xFF0A1520) : const Color(0xFFF5F8FA);
  Color _card(bool isDark)   => isDark ? const Color(0xFF0F2030) : Colors.white;
  Color _text(bool isDark)   => isDark ? Colors.white : const Color(0xFF1A2A3A);
  Color _muted(bool isDark)  => isDark ? Colors.grey : const Color(0xFF8A9BB0);
  Color _border(bool isDark) => isDark ? const Color(0xFF1A3550) : const Color(0xFFE2EAF0);

  @override
  Widget build(BuildContext context) {
    final isDark   = context.watch<ThemeProvider>().isDark;
    final user     = context.watch<UserProvider>();
    final name     = user.fullName.isNotEmpty ? user.fullName : 'Maro Ahmed';
    final initials = name.trim().split(' ').take(2)
        .map((w) => w[0].toUpperCase()).join();

    final kBg     = _bg(isDark);
    final kCard   = _card(isDark);
    final kText   = _text(isDark);
    final kMuted  = _muted(isDark);
    final kBorder = _border(isDark);

    return Scaffold(
      backgroundColor: kBg,
      body: FadeTransition(
        opacity: _pageFade,
        child: SlideTransition(
          position: _pageSlide,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(children: [

                // ── Back + Share buttons ──
                ScaleTransition(
                  scale: _btnScale,
                  child: Row(children: [
                    _PressScale(
                      onTap: () => Navigator.pop(context),
                      child: _BackBtn(kCard: kCard, kBorder: kBorder),
                    ),
                    const Spacer(),
                    _PressScale(
                      onTap: () {},
                      child: _IconBtn(
                          icon: Icons.share_outlined,
                          kCard: kCard, kBorder: kBorder),
                    ),
                  ]),
                ),
                const SizedBox(height: 20),

                // ── Rotating ring avatar ──
                ScaleTransition(
                  scale: _avatarScale,
                  child: _AnimatedAvatarRing(
                      initials: initials, ringAngle: _ringAngle),
                ),
                const SizedBox(height: 12),

                FadeTransition(
                  opacity: _nameFade,
                  child: SlideTransition(
                    position: _nameSlide,
                    child: Text(name,
                        style: TextStyle(
                            color: kText,
                            fontSize: 22,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(height: 4),
                FadeTransition(
                  opacity: _roleFade,
                  child: SlideTransition(
                    position: _roleSlide,
                    child: Text('Trader',
                        style: TextStyle(color: kMuted, fontSize: 14)),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Stats with counter + stagger ──
                AnimatedBuilder(
                  animation: _counterCtrl,
                  builder: (_, __) => Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 16, horizontal: 8),
                    decoration: BoxDecoration(
                      color: kCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kBorder),
                      boxShadow: isDark ? [] : [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4))
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStat(0, Icons.inventory_2_outlined,
                            '${_tripsCount.value}', 'Total Ships', kMuted, isDark),
                        _buildStat(1, Icons.access_time,
                            '12', 'Active', kMuted, isDark),
                        _buildStat(2, Icons.check_circle_outline,
                            '${_completedCount.value}', 'Completed', kMuted, isDark),
                        _buildStat(3, Icons.people_outline,
                            '45', 'Drivers', kMuted, isDark),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // ── Animated tab buttons (Driver pattern) ──
                Row(children: [
                  _AnimatedTabBtn(
                      label: 'About',
                      active: _tab == 0,
                      onTap: () => _switchTab(0)),
                  const SizedBox(width: 24),
                  _AnimatedTabBtn(
                      label: 'Shipments',
                      active: _tab == 1,
                      onTap: () => _switchTab(1)),
                ]),
                Divider(height: 1, color: kBorder),
                const SizedBox(height: 20),

                // ── Tab content fade+slide ──
                FadeTransition(
                  opacity: _tabFade,
                  child: SlideTransition(
                    position: _tabSlide,
                    child: _tab == 0
                        ? _AboutTab(
                            kCard: kCard, kText: kText,
                            kMuted: kMuted, kBorder: kBorder,
                            isDark: isDark, user: user)
                        : _ShipmentsTab(
                            kCard: kCard, kText: kText,
                            kMuted: kMuted, kBorder: kBorder,
                            kTeal: _kPrimary, isDark: isDark),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStat(int i, IconData icon, String value,
      String label, Color kMuted, bool isDark) {
    final fade  = i < _statsFade.length  ? _statsFade[i]  : const AlwaysStoppedAnimation(1.0);
    final slide = i < _statsSlide.length ? _statsSlide[i] : const AlwaysStoppedAnimation(Offset.zero);
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: Column(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: _kPrimary.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: _kPrimary.withOpacity(0.25)),
              boxShadow: isDark ? [] : [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)
              ],
            ),
            child: Icon(icon, color: _kPrimary, size: 20),
          ),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  color: _kPrimary, fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: kMuted, fontSize: 11)),
        ]),
      ),
    );
  }
}

// ── Animated tab button (Driver's _AnimatedTabBtn) ─────────────────────
class _AnimatedTabBtn extends StatefulWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _AnimatedTabBtn(
      {required this.label, required this.active, required this.onTap});

  @override
  State<_AnimatedTabBtn> createState() => _AnimatedTabBtnState();
}

class _AnimatedTabBtnState extends State<_AnimatedTabBtn>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _underlineW;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 250));
    _underlineW = Tween<double>(begin: 0.0, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    if (widget.active) _ctrl.value = 1.0;
  }

  @override
  void didUpdateWidget(_AnimatedTabBtn old) {
    super.didUpdateWidget(old);
    if (widget.active != old.active) {
      widget.active ? _ctrl.forward() : _ctrl.reverse();
    }
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final kText  = isDark ? Colors.white : const Color(0xFF1A2A3A);
    final kMuted = isDark ? Colors.grey : const Color(0xFF8A9BB0);
    return GestureDetector(
      onTap: widget.onTap,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: TextStyle(
              color: widget.active ? kText : kMuted,
              fontSize: 15,
              fontWeight:
                  widget.active ? FontWeight.w700 : FontWeight.w400,
            ),
            child: Text(widget.label),
          ),
        ),
        AnimatedBuilder(
          animation: _underlineW,
          builder: (_, __) => ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: Container(
              height: 2,
              width: (widget.label.length * 8.5) * _underlineW.value,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF009689), _kPrimary, Color(0xFF00B8DB)],
                ),
                boxShadow: widget.active
                    ? [BoxShadow(
                        color: _kPrimary.withOpacity(0.6),
                        blurRadius: 8)]
                    : null,
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  About Tab — staggered rows (Driver _AboutTab pattern)
// ══════════════════════════════════════════════════════════════════════════
class _AboutTab extends StatefulWidget {
  final Color kCard, kText, kMuted, kBorder;
  final bool isDark;
  final UserProvider user;
  const _AboutTab(
      {required this.kCard,
      required this.kText,
      required this.kMuted,
      required this.kBorder,
      required this.isDark,
      required this.user});

  @override
  State<_AboutTab> createState() => _AboutTabState();
}

class _AboutTabState extends State<_AboutTab> with TickerProviderStateMixin {
  late AnimationController _masterCtrl;
  final List<Animation<double>> _fades  = [];
  final List<Animation<Offset>> _slides = [];

  @override
  void initState() {
    super.initState();
    _masterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..forward();
    for (int i = 0; i < 5; i++) {
      final start = (i * 0.15).clamp(0.0, 0.70);
      final end   = (start + 0.35).clamp(0.0, 1.0);
      _fades.add(Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: _masterCtrl,
              curve: Interval(start, end, curve: Curves.easeOut))));
      _slides.add(
          Tween<Offset>(begin: const Offset(0.15, 0), end: Offset.zero)
              .animate(CurvedAnimation(parent: _masterCtrl,
                  curve: Interval(start, end, curve: Curves.easeOut))));
    }
  }

  @override
  void dispose() { _masterCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    final name  = u.fullName.isNotEmpty ? u.fullName  : 'Maro Ahmed Sameh';
    final email = u.email.isNotEmpty    ? u.email     : 'Maroahmed@truckmate.com';
    final phone = u.phone.isNotEmpty    ? u.phone     : '+2 01284892003';

    final items = <String, String>{
      'Full Name':       name,
      'Business Name':   'Smith Logistics Co.',
      'Email':           email,
      'Phone Number':    phone,
      'Total Shipments': '70 Shipments',
    };

    final keys   = items.keys.toList();
    final values = items.values.toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Trader Information',
          style: TextStyle(
              color: widget.kText, fontSize: 16, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: widget.kCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: widget.kBorder),
            boxShadow: widget.isDark ? [] : [
              BoxShadow(
                  color: Colors.black.withOpacity(0.04), blurRadius: 10)
            ]),
        child: Column(
          children: List.generate(keys.length, (i) {
            final fade  = i < _fades.length  ? _fades[i]  : const AlwaysStoppedAnimation(1.0);
            final slide = i < _slides.length ? _slides[i] : const AlwaysStoppedAnimation(Offset.zero);
            final isLast = i == keys.length - 1;
            return FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: slide,
                child: Column(children: [
                  Padding(
                    padding: EdgeInsets.only(
                        top: i == 0 ? 0 : 16, bottom: isLast ? 0 : 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 120,
                          child: Text(keys[i],
                              style: TextStyle(
                                  color: widget.kMuted, fontSize: 13)),
                        ),
                        Flexible(
                          child: Text(values[i],
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                  color: widget.kText,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast)
                    Divider(height: 1, color: widget.kBorder),
                ]),
              ),
            );
          }),
        ),
      ),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  Shipments Tab — staggered cards (Driver _ShipmentsTab pattern)
// ══════════════════════════════════════════════════════════════════════════
class _ShipmentsTab extends StatefulWidget {
  final Color kCard, kText, kMuted, kBorder, kTeal;
  final bool isDark;
  const _ShipmentsTab(
      {required this.kCard,
      required this.kText,
      required this.kMuted,
      required this.kBorder,
      required this.kTeal,
      required this.isDark});

  @override
  State<_ShipmentsTab> createState() => _ShipmentsTabState();
}

class _ShipmentsTabState extends State<_ShipmentsTab>
    with TickerProviderStateMixin {
  late AnimationController _masterCtrl;
  final List<Animation<double>> _fades  = [];
  final List<Animation<Offset>> _slides = [];

  static const _shipments = [
    (id: '#2145', type: 'Heavy Duty',   from: 'Cairo',      to: 'Fayoum',     price: '\$220', status: 'Completed', duration: '3h 45m', km: 380),
    (id: '#2144', type: 'Medium Truck', from: 'Cairo',      to: 'Maadi',      price: '\$310', status: 'Pending',   duration: '4h 15m', km: 50),
    (id: '#2143', type: 'Heavy Duty',   from: 'Alexandria', to: 'Cairo',      price: '\$450', status: 'Completed', duration: '3h 30m', km: 385),
  ];

  @override
  void initState() {
    super.initState();
    _masterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..forward();
    for (int i = 0; i < 3; i++) {
      final start = i * 0.25;
      final end   = (start + 0.5).clamp(0.0, 1.0);
      _fades.add(Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: _masterCtrl,
              curve: Interval(start, end, curve: Curves.easeOut))));
      _slides.add(
          Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
              .animate(CurvedAnimation(parent: _masterCtrl,
                  curve: Interval(start, end, curve: Curves.easeOut))));
    }
  }

  @override
  void dispose() { _masterCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Shipments',
            style: TextStyle(
                color: widget.kText, fontSize: 16, fontWeight: FontWeight.w700)),
        const Spacer(),
        GestureDetector(
          onTap: () => Navigator.pushNamed(context, '/trips'),
          child: const Text('View All',
              style: TextStyle(
                  color: _kPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ),
      ]),
      const SizedBox(height: 12),
      ...List.generate(_shipments.length, (i) {
        final s     = _shipments[i];
        final fade  = i < _fades.length  ? _fades[i]  : const AlwaysStoppedAnimation(1.0);
        final slide = i < _slides.length ? _slides[i] : const AlwaysStoppedAnimation(Offset.zero);
        final isCompleted = s.status == 'Completed';
        final statusColor = isCompleted ? _kPrimary : _kOrange;

        return FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: slide,
            child: _PressScale(
              onTap: () {},
              child: Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: widget.kCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: widget.kBorder),
                  boxShadow: widget.isDark ? [] : [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8)
                  ],
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Row(children: [
                    Text('Shipment ${s.id}',
                        style: const TextStyle(
                            color: _kPrimary, fontSize: 12)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: statusColor.withOpacity(0.3)),
                      ),
                      child: Text(s.status,
                          style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w600)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Text(s.type,
                      style: TextStyle(
                          color: widget.kText,
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.location_on_outlined,
                        color: _kPrimary, size: 14),
                    const SizedBox(width: 4),
                    Text('${s.from} → ${s.to}',
                        style:
                            TextStyle(color: widget.kMuted, fontSize: 13)),
                  ]),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(s.price,
                          style: TextStyle(
                              color: widget.kText,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      Row(children: [
                        Icon(Icons.access_time,
                            color: widget.kMuted, size: 14),
                        const SizedBox(width: 4),
                        Text(s.duration,
                            style: TextStyle(
                                color: widget.kMuted, fontSize: 11)),
                        const SizedBox(width: 10),
                        Icon(Icons.trending_up_rounded,
                            color: widget.kMuted, size: 14),
                        const SizedBox(width: 4),
                        Text('${s.km} km',
                            style: TextStyle(
                                color: widget.kMuted, fontSize: 11)),
                      ]),
                    ],
                  ),
                ]),
              ),
            ),
          ),
        );
      }),
    ]);
  }
}

// ══════════════════════════════════════════════════════════════════════════
//  SHARED SMALL WIDGETS
// ══════════════════════════════════════════════════════════════════════════
class _BackBtn extends StatelessWidget {
  final Color kCard, kBorder;
  const _BackBtn({required this.kCard, required this.kBorder});

  @override
  Widget build(BuildContext context) => Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kBorder),
        ),
        child: const Icon(Icons.arrow_back_ios_new_rounded,
            color: _kPrimary, size: 16),
      );
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final Color kCard, kBorder;
  const _IconBtn(
      {required this.icon,
      required this.kCard,
      required this.kBorder});

  @override
  Widget build(BuildContext context) => Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kBorder),
        ),
        child: Icon(icon, color: _kPrimary, size: 18),
      );
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color kCard, kText, kMuted, kBorder;
  final VoidCallback onTap;
  final bool isLogout;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.kCard,
    required this.kText,
    required this.kMuted,
    required this.kBorder,
    required this.onTap,
    this.isLogout = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isLogout ? _kRed : _kPrimary;
    return _PressScale(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder),
        ),
        child: Row(children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 14),
          Expanded(child: Text(title,
              style: TextStyle(
                  color: isLogout ? _kRed : kText,
                  fontSize: 14))),
          Icon(Icons.arrow_forward_ios_rounded,
              color: kMuted, size: 14),
        ]),
      ),
    );
  }
}

class _DarkModeItem extends StatelessWidget {
  final Color kCard, kText, kBorder;
  const _DarkModeItem(
      {required this.kCard, required this.kText, required this.kBorder});

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kBorder),
      ),
      child: Row(children: [
        const Icon(Icons.dark_mode_outlined, color: _kPrimary, size: 22),
        const SizedBox(width: 14),
        Expanded(child: Text('Dark Mode',
            style: TextStyle(color: kText, fontSize: 14))),
        Switch(
          value: isDark,
          onChanged: (_) => context.read<ThemeProvider>().toggleTheme(),
          activeColor: _kPrimary,
          activeTrackColor: _kPrimary.withOpacity(0.3),
          inactiveThumbColor: Colors.grey[400],
          inactiveTrackColor: Colors.grey[300],
        ),
      ]),
    );
  }
}