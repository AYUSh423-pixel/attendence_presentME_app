import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_theme.dart';
import 'terms_privacy_screen.dart' deferred as terms_page;

class LandingHomeScreen extends StatefulWidget {
  const LandingHomeScreen({
    super.key,
    required this.onOpenWebApp,
    required this.onOpenTutorial,
  });

  final VoidCallback onOpenWebApp;
  final VoidCallback onOpenTutorial;

  @override
  State<LandingHomeScreen> createState() => _LandingHomeScreenState();
}

class _LandingHomeScreenState extends State<LandingHomeScreen>
    with TickerProviderStateMixin {
  final _scrollCtrl = ScrollController();
  final _programsKey = GlobalKey();
  final _facilitiesKey = GlobalKey();
  final _reviewsKey = GlobalKey();
  final _contactKey = GlobalKey();

  late final AnimationController _loaderCtrl;
  late final AnimationController _curtainCtrl;
  late final AnimationController _heroCtrl;
  late final AnimationController _floatCtrl;
  late final AnimationController _trustAnimCtrl;

  bool _curtainRemoved = false;
  bool _menuOpen = false;
  int _heroSlide = 0;
  int _trustSlide = 0;
  double _scrollOffset = 0;
  Timer? _heroSliderTimer;

  static final _androidReleaseUri = Uri.parse(
    'https://github.com/AYUSh423-pixel/attendence_presentME_app/releases/latest',
  );

  static const _heroSlides = [
    ('Auto Proof', 'GPS + Geofence', 'Explore flow'),
    ('AI Scanner', 'Screenshot to Slots', 'Try scanner'),
    ('Hash Chain', 'SHA-256 Tamper Lock', 'Verify proof'),
  ];

  static const _trustHeadlines = [
    ['Expert', 'Proof-', 'Driven', 'Tracking'],
    ['Smarter', 'Faster', 'Honest', 'Records'],
    ['Never', 'Miss', 'Valid', 'Credit'],
  ];

  static const _trustCaptions = [
    ('Geofence + WorkManager', 'Automatic background campus verification'),
    ('Block & Canteen Map', '60m block circles + canteen exclusion'),
    ('SHA-256 Proof Chain', 'Shareable PNG proof when portals mismatch'),
  ];

  @override
  void initState() {
    super.initState();
    _loaderCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _curtainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _heroCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _trustAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

    _scrollCtrl.addListener(() {
      setState(() => _scrollOffset = _scrollCtrl.offset);
    });

    _loaderCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _curtainCtrl.forward().then((_) {
          if (mounted) setState(() => _curtainRemoved = true);
        });
        _heroCtrl.forward();
      }
    });

    _heroSliderTimer = Timer.periodic(const Duration(milliseconds: 3800), (_) {
      if (mounted) setState(() => _heroSlide = (_heroSlide + 1) % 3);
    });
  }

  @override
  void dispose() {
    _heroSliderTimer?.cancel();
    _scrollCtrl.dispose();
    _loaderCtrl.dispose();
    _curtainCtrl.dispose();
    _heroCtrl.dispose();
    _floatCtrl.dispose();
    _trustAnimCtrl.dispose();
    super.dispose();
  }

  void _downloadAndroid() {
    launchUrl(_androidReleaseUri, mode: LaunchMode.externalApplication);
  }

  void _showAppStoreSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'iOS App Store is coming soon! On iPhone, open this site in Safari '
          'and tap Share → Add to Home Screen.',
        ),
      ),
    );
  }

  void _scrollTo(GlobalKey key) {
    setState(() => _menuOpen = false);
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _changeTrustSlide(int next) {
    setState(() => _trustSlide = (next + 3) % 3);
    _trustAnimCtrl
      ..reset()
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final isWide = screenW >= 768;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Main inset scrollable page
          SingleChildScrollView(
            controller: _scrollCtrl,
            padding: EdgeInsets.all(isWide ? 12 : 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHero(isWide, screenW),
                _buildTrustSection(isWide, screenW),
                _buildProgramsSection(isWide),
                _buildFacilitiesSection(isWide),
                _buildStatsSection(isWide),
                _buildTestimonialsSection(isWide),
                _buildFooter(isWide),
              ],
            ),
          ),

          // Fullscreen Navy Menu Overlay
          if (_menuOpen) _buildMenuOverlay(isWide),

          // Navy Intro Loader Curtain
          if (!_curtainRemoved) _buildLoaderCurtain(),
        ],
      ),
    );
  }

  Widget _buildLoaderCurtain() {
    return AnimatedBuilder(
      animation: Listenable.merge([_loaderCtrl, _curtainCtrl]),
      builder: (context, _) {
        final slideY = Curves.easeInOutCubic.transform(_curtainCtrl.value);
        final h = MediaQuery.of(context).size.height;
        return Transform.translate(
          offset: Offset(0, -slideY * h * 1.05),
          child: Container(
            color: AppTheme.brandDeep,
            alignment: Alignment.center,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_user, color: Colors.white, size: 28),
                    SizedBox(width: 10),
                    Text(
                      'PRESENTME',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 4.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Container(
                  width: 160,
                  height: 2,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: Curves.easeInOutCubic.transform(
                      _loaderCtrl.value,
                    ),
                    child: Container(
                      height: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHero(bool isWide, double screenW) {
    final parallaxY = (_scrollOffset * 0.14).clamp(0.0, 90.0);
    return Container(
      constraints: const BoxConstraints(minHeight: 580),
      height: MediaQuery.of(context).size.height - (isWide ? 24 : 16),
      decoration: BoxDecoration(
        color: AppTheme.brandDeep,
        borderRadius: BorderRadius.circular(32),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle parallax grid / radial glow background
          Positioned(
            left: 0,
            right: 0,
            top: -40 + parallaxY,
            bottom: -40,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF0A1F44),
                    AppTheme.brandDeep,
                    Color(0xFF16438E),
                  ],
                ),
              ),
            ),
          ),
          // Soft gradient scrim
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.65, -0.3),
                  radius: 1.1,
                  colors: [
                    AppTheme.brandLight.withValues(alpha: 0.28),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isWide ? 36 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    if (isWide)
                      Expanded(
                        child: Row(
                          children: [
                            _HeaderNavLink(
                              'Features',
                              () => _scrollTo(_programsKey),
                            ),
                            const SizedBox(width: 24),
                            _HeaderNavLink(
                              'Map & Proof',
                              () => _scrollTo(_facilitiesKey),
                            ),
                            const SizedBox(width: 24),
                            _HeaderNavLink(
                              'Tutorial',
                              widget.onOpenTutorial,
                            ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: Align(
                        alignment:
                            isWide ? Alignment.center : Alignment.centerLeft,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_user,
                              color: Colors.white,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'PRESENTME',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 3.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          if (isWide) ...[
                            TextButton(
                              onPressed: _downloadAndroid,
                              child: const Text(
                                'ANDROID APK',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: _showAppStoreSoon,
                              child: const Text(
                                'APP STORE',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: AppTheme.brandDeep,
                              ),
                              onPressed: widget.onOpenWebApp,
                              child: const Text('WEB APP'),
                            ),
                            const SizedBox(width: 12),
                          ],
                          InkWell(
                            onTap: () => setState(() => _menuOpen = true),
                            borderRadius: BorderRadius.circular(99),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 16,
                                    height: 1.5,
                                    child: ColoredBox(color: Colors.white),
                                  ),
                                  SizedBox(height: 5),
                                  SizedBox(
                                    width: 16,
                                    height: 1.5,
                                    child: ColoredBox(color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // Oversized Hero Title (clip-mask word reveal)
                AnimatedBuilder(
                  animation: _heroCtrl,
                  builder: (context, _) {
                    final words = ['OWN', 'YOUR', 'PROOF'];
                    return Wrap(
                      spacing: isWide ? 24 : 12,
                      children: List.generate(words.length, (i) {
                        final start = (i * 0.14).clamp(0.0, 0.7);
                        final end = (start + 0.65).clamp(0.0, 1.0);
                        final t = Curves.easeOutExpo.transform(
                          ((_heroCtrl.value - start) / (end - start))
                              .clamp(0.0, 1.0),
                        );
                        return ClipRect(
                          child: Transform.translate(
                            offset: Offset(0, (1 - t) * 70),
                            child: Opacity(
                              opacity: t,
                              child: Text(
                                words[i],
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: (screenW * 0.105).clamp(42, 132),
                                  height: 0.9,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -1.5,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),

                const Spacer(),

                // Bottom row: tagline + collection slider + 9K+ / proof card
                Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SHOW UP,\nLEVEL UP.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: isWide ? 36 : 28,
                            height: 0.95,
                            fontWeight: FontWeight.w500,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _PillButton(
                              label: 'Website Access',
                              light: true,
                              onTap: widget.onOpenWebApp,
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white54),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 14,
                                ),
                              ),
                              onPressed: _downloadAndroid,
                              icon: const Icon(Icons.android, size: 18),
                              label: const Text('DOWNLOAD APK'),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white70,
                                side: const BorderSide(color: Colors.white30),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                              ),
                              onPressed: _showAppStoreSoon,
                              icon: const Icon(Icons.apple, size: 18),
                              label: const Text('APP STORE'),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Glass cards cluster
                    Wrap(
                      spacing: 16,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.end,
                      children: [
                        if (isWide)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 350),
                                child: Container(
                                  key: ValueKey(_heroSlide),
                                  width: 260,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.16),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: AppTheme.brandLight
                                              .withValues(alpha: 0.28),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Icon(
                                          _heroSlide == 0
                                              ? Icons.sensors
                                              : _heroSlide == 1
                                                  ? Icons.auto_awesome
                                                  : Icons.lock_outline,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _heroSlides[_heroSlide]
                                                  .$1
                                                  .toUpperCase(),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                                letterSpacing: 1.1,
                                              ),
                                            ),
                                            Text(
                                              _heroSlides[_heroSlide]
                                                  .$2
                                                  .toUpperCase(),
                                              style: TextStyle(
                                                color: Colors.white
                                                    .withValues(alpha: 0.78),
                                                fontSize: 11,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            GestureDetector(
                                              onTap: widget.onOpenTutorial,
                                              child: Text(
                                                '${_heroSlides[_heroSlide].$3} →',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11,
                                                  decoration:
                                                      TextDecoration.underline,
                                                  decorationColor: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _CarouselDots(
                                count: 3,
                                active: _heroSlide,
                                light: true,
                                onSelect: (i) =>
                                    setState(() => _heroSlide = i),
                              ),
                            ],
                          ),
                        AnimatedBuilder(
                          animation: _floatCtrl,
                          builder: (context, child) {
                            final dy = math.sin(_floatCtrl.value * math.pi) * 5;
                            return Transform.translate(
                              offset: Offset(0, dy),
                              child: child,
                            );
                          },
                          child: Container(
                            width: 240,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '100%',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          for (final c in const [
                                            Color(0xFF5790E6),
                                            Color(0xFFC2E029),
                                            Color(0xFF0B6E97),
                                            Colors.white,
                                          ])
                                            Container(
                                              width: 18,
                                              height: 18,
                                              margin: const EdgeInsets.only(
                                                right: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: c,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: AppTheme.brandDeep,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Your own evidence',
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.8),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 68,
                                  height: 82,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: CustomPaint(
                                    painter: _VectorScenePainter(
                                      scene: 2,
                                      animation: _floatCtrl,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrustSection(bool isWide, double screenW) {
    final words = _trustHeadlines[_trustSlide];
    final caption = _trustCaptions[_trustSlide];

    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 40 : 20,
        vertical: isWide ? 80 : 56,
      ),
      child: Column(
        children: [
          Wrap(
            spacing: 20,
            runSpacing: 20,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: const BoxDecoration(
                  color: AppTheme.surfaceOffWhite,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '100%',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.ink,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tamper-evident\nproof chain',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceOffWhite,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          '#01',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Built for serious students',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Zero university portal scraping. You keep cryptographic GPS proof of every class you attend.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF2D333D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),
          Stack(
            alignment: Alignment.center,
            children: [
              // Ghost words 2x2
              AnimatedBuilder(
                animation: _trustAnimCtrl,
                builder: (context, _) {
                  final t = Curves.easeOutExpo.transform(_trustAnimCtrl.value);
                  return Opacity(
                    opacity: t,
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _GhostWord(words[0], screenW, isInk: false),
                            _GhostWord(words[1], screenW, isInk: false),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _GhostWord(words[2], screenW, isInk: true),
                            _GhostWord(words[3], screenW, isInk: false),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              // Tilted 6deg center card
              Transform.rotate(
                angle: 6 * math.pi / 180,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Container(
                    key: ValueKey(_trustSlide),
                    width: isWide ? 250 : 210,
                    height: isWide ? 320 : 270,
                    decoration: BoxDecoration(
                      color: AppTheme.brand,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.brandDeep.withValues(alpha: 0.25),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Expanded(
                          child: CustomPaint(
                            size: const Size(double.infinity, double.infinity),
                            painter: _VectorScenePainter(
                              scene: _trustSlide,
                              animation: _floatCtrl,
                            ),
                          ),
                        ),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.brandDeep.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                caption.$1,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                caption.$2,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 44),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CircleArrowButton(
                isNext: false,
                solid: false,
                onTap: () => _changeTrustSlide(_trustSlide - 1),
              ),
              _CarouselDots(
                count: 3,
                active: _trustSlide,
                light: false,
                onSelect: _changeTrustSlide,
              ),
              _CircleArrowButton(
                isNext: true,
                solid: true,
                onTap: () => _changeTrustSlide(_trustSlide + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgramsSection(bool isWide) {
    const rows = [
      ('01', 'Automatic Background Proof',
          'OS Geofencing + WorkManager checks run quietly during every slot.'),
      ('02', 'AI Timetable Screenshot Import',
          'Upload a timetable photo and extract subjects, teachers, blocks & rooms.'),
      ('03', 'Canteen & Hostel Exclusion Map',
          'Draw block zones on OpenStreetMap and exclude canteen areas.'),
      ('04', 'Portal Dispute & Proof Cards',
          'Compare with your portal P/A and share a SHA-256 PNG card on mismatch.'),
    ];

    return Container(
      key: _programsKey,
      color: AppTheme.surfaceOffWhite,
      padding: EdgeInsets.fromLTRB(
        isWide ? 40 : 20,
        80,
        isWide ? 40 : 20,
        96,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Eyebrow('How it works', light: false),
          const SizedBox(height: 14),
          const Text(
            'Built for\nevery semester',
            style: TextStyle(
              fontSize: 44,
              height: 0.96,
              fontWeight: FontWeight.w500,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 40),
          ...List.generate(rows.length, (i) {
            final row = rows[i];
            return InkWell(
              onTap: widget.onOpenWebApp,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  border: Border(
                    top: const BorderSide(color: AppTheme.hairline),
                    bottom: i == rows.length - 1
                        ? const BorderSide(color: AppTheme.hairline)
                        : BorderSide.none,
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 44,
                      child: Text(
                        row.$1,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2D333D),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.$2,
                            style: TextStyle(
                              fontSize: isWide ? 26 : 20,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.ink,
                              letterSpacing: -0.4,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            row.$3,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF2D333D),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.hairline),
                      ),
                      child: const Icon(Icons.arrow_forward, size: 18),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFacilitiesSection(bool isWide) {
    return Transform.translate(
      offset: const Offset(0, -32),
      child: Container(
        key: _facilitiesKey,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
        ),
        padding: EdgeInsets.fromLTRB(
          isWide ? 40 : 20,
          56,
          isWide ? 40 : 20,
          48,
        ),
        child: Wrap(
          spacing: 36,
          runSpacing: 32,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppTheme.brandDeep,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.map_outlined,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Map Your\nAcademic\nBlocks',
                    style: TextStyle(
                      fontSize: 44,
                      height: 0.96,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.ink,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Pin exact campus blocks on OpenStreetMap and exclude '
                    'canteens or hostels — so your personal proof stays 100% honest.',
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.55,
                      color: Color(0xFF2D333D),
                    ),
                  ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: _FacilityCard(
                          title: 'Block Zones',
                          subtitle:
                              '50–150m green geofence circles around your lecture halls.',
                          color: AppTheme.brandDeep,
                          scene: 0,
                          animation: _floatCtrl,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 24),
                          child: _FacilityCard(
                            title: 'Canteen Exclusion',
                            subtitle:
                                'Red exclusion circles prevent false credit while bunking.',
                            color: AppTheme.accentTeal,
                            scene: 1,
                            animation: _floatCtrl,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection(bool isWide) {
    const stats = [
      ('SHA-256', 'Tamper-evident hash chain'),
      ('75%+', 'Smart skip & attend math'),
      ('0', 'Portal logins or scraping'),
      ('100%', 'Free Android & Web sync'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.brandDeep,
        borderRadius: BorderRadius.circular(32),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 40 : 20,
        vertical: 64,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Eyebrow('By the numbers', light: true),
          const SizedBox(height: 14),
          const Text(
            'An app that\nkeeps receipts',
            style: TextStyle(
              color: Colors.white,
              fontSize: 44,
              height: 0.96,
              fontWeight: FontWeight.w500,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 44),
          Wrap(
            spacing: 24,
            runSpacing: 28,
            children: stats.map((s) {
              return SizedBox(
                width: isWide ? 220 : 148,
                child: Container(
                  padding: const EdgeInsets.only(top: 16),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.$1,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isWide ? 48 : 34,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.$2,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.68),
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTestimonialsSection(bool isWide) {
    const quotes = [
      (
        'The portal marked me absent twice in Lab. Sharing my GPS proof card with distance & hash fixed it in five minutes.',
        'Aarav Mehta',
        'B.Tech CSE, 3rd Year',
      ),
      (
        'Scanning my timetable screenshot saved 20 minutes of typing, and the "can skip N classes" counter keeps me stress-free.',
        'Priya Anand',
        'ECE Undergraduate',
      ),
      (
        'Having a red canteen exclusion circle means my attendance stats are actually real, not inflated.',
        'Rohan Verma',
        'Mechanical Engg.',
      ),
    ];

    return Container(
      key: _reviewsKey,
      color: Colors.white,
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 40 : 20,
        vertical: 72,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Eyebrow('What students say', light: false),
          const SizedBox(height: 14),
          const Text(
            'Trusted on\ncampus',
            style: TextStyle(
              fontSize: 44,
              height: 0.96,
              fontWeight: FontWeight.w500,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 40),
          Wrap(
            spacing: 18,
            runSpacing: 18,
            children: quotes.map((q) {
              return SizedBox(
                width: isWide ? 310 : double.infinity,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceOffWhite,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '“',
                        style: TextStyle(
                          fontSize: 40,
                          height: 0.8,
                          color: AppTheme.brand,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        q.$1,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.only(top: 14),
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: AppTheme.hairline),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              q.$2,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              q.$3,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(bool isWide) {
    return Container(
      key: _contactKey,
      decoration: BoxDecoration(
        color: AppTheme.brandDeep,
        borderRadius: BorderRadius.circular(32),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isWide ? 40 : 20,
        vertical: 52,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.only(bottom: 40),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
              ),
            ),
            child: Wrap(
              spacing: 24,
              runSpacing: 24,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Eyebrow('Get started', light: true),
                    SizedBox(height: 12),
                    Text(
                      'Ready to\ntrack?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        height: 0.92,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -1.2,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _PillButton(
                      label: 'Download Android APK',
                      light: true,
                      onTap: _downloadAndroid,
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                      onPressed: _showAppStoreSoon,
                      icon: const Icon(Icons.apple, size: 18),
                      label: const Text('APP STORE (SOON)'),
                    ),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                      ),
                      onPressed: widget.onOpenWebApp,
                      icon: const Icon(Icons.language, size: 18),
                      label: const Text('WEBSITE ACCESS'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 24,
            runSpacing: 16,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '© 2026 PresentMe. Personal attendance evidence — never touches university portals.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 13,
                ),
              ),
              TextButton(
                onPressed: () async {
                  await terms_page.loadLibrary();
                  if (!mounted) return;
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => terms_page.TermsPrivacyScreen(),
                    ),
                  );
                },
                child: const Text(
                  'Terms, Privacy & Legal',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMenuOverlay(bool isWide) {
    return Positioned.fill(
      child: Material(
        color: AppTheme.brandDeep,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(isWide ? 40 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.verified_user, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'PRESENTME',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 3,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.15),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => setState(() => _menuOpen = false),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const Spacer(),
                _MenuLink('Features', () => _scrollTo(_programsKey)),
                _MenuLink('Map & Proof', () => _scrollTo(_facilitiesKey)),
                _MenuLink('Reviews', () => _scrollTo(_reviewsKey)),
                _MenuLink('Tutorial', () {
                  setState(() => _menuOpen = false);
                  widget.onOpenTutorial();
                }),
                const Spacer(),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _PillButton(
                      label: 'Website Access',
                      light: true,
                      onTap: () {
                        setState(() => _menuOpen = false);
                        widget.onOpenWebApp();
                      },
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                      onPressed: _downloadAndroid,
                      icon: const Icon(Icons.android, size: 18),
                      label: const Text('DOWNLOAD APK'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderNavLink extends StatelessWidget {
  const _HeaderNavLink(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.9),
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _MenuLink extends StatelessWidget {
  const _MenuLink(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 42,
            fontWeight: FontWeight.w500,
            letterSpacing: -1,
          ),
        ),
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text, {required this.light});

  final String text;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: light ? AppTheme.brandLight : AppTheme.brand,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text.toUpperCase(),
          style: TextStyle(
            color: light
                ? Colors.white.withValues(alpha: 0.82)
                : const Color(0xFF374151),
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 2.2,
          ),
        ),
      ],
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.light,
    required this.onTap,
  });

  final String label;
  final bool light;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: light ? Colors.white : AppTheme.ink,
        foregroundColor: light ? AppTheme.brandDeep : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      ),
      onPressed: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward, size: 16),
        ],
      ),
    );
  }
}

class _GhostWord extends StatelessWidget {
  const _GhostWord(this.word, this.screenW, {required this.isInk});

  final String word;
  final double screenW;
  final bool isInk;

  @override
  Widget build(BuildContext context) {
    return Text(
      word.toUpperCase(),
      style: TextStyle(
        color: isInk ? AppTheme.ink : const Color(0xFF64748B),
        fontSize: (screenW * 0.075).clamp(28, 108),
        height: 1.0,
        fontWeight: FontWeight.w600,
        letterSpacing: -1.2,
      ),
    );
  }
}

class _CircleArrowButton extends StatelessWidget {
  const _CircleArrowButton({
    required this.isNext,
    required this.solid,
    required this.onTap,
  });

  final bool isNext;
  final bool solid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: solid ? AppTheme.ink : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: solid ? AppTheme.ink : AppTheme.hairline,
          ),
        ),
        child: Icon(
          isNext ? Icons.arrow_forward : Icons.arrow_back,
          color: solid ? Colors.white : AppTheme.ink,
          size: 20,
        ),
      ),
    );
  }
}

class _CarouselDots extends StatelessWidget {
  const _CarouselDots({
    required this.count,
    required this.active,
    required this.light,
    required this.onSelect,
  });

  final int count;
  final int active;
  final bool light;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (i) {
        final isActive = i == active;
        return GestureDetector(
          onTap: () => onSelect(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: isActive
                  ? (light ? Colors.white : AppTheme.ink)
                  : (light
                      ? Colors.white.withValues(alpha: 0.4)
                      : AppTheme.ghost),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        );
      }),
    );
  }
}

class _VectorScenePainter extends CustomPainter {
  const _VectorScenePainter({required this.scene, this.animation})
      : super(repaint: animation);

  final int scene;
  final Animation<double>? animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation?.value ?? 0.5;
    final pulse = 0.85 + 0.25 * math.sin(t * math.pi);

    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final subtle = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final accent = Paint()
      ..color = const Color(0xFFC2E029)
      ..style = PaintingStyle.fill;

    final cx = size.width / 2;
    final cy = size.height / 2;

    if (scene == 0) {
      // Animated pulsing geofence radar rings + campus pin
      canvas.drawCircle(
        Offset(cx, cy),
        size.shortestSide * 0.36 * pulse,
        subtle,
      );
      canvas.drawCircle(
        Offset(cx, cy),
        size.shortestSide * 0.24 * (1.15 - 0.15 * t),
        stroke,
      );
      final bob = math.sin(t * math.pi) * 4;
      canvas.drawCircle(Offset(cx, cy - 8 - bob), 10, stroke);
      canvas.drawCircle(Offset(cx, cy - 8 - bob), 4, accent);
      canvas.drawPath(
        Path()
          ..moveTo(cx - 9, cy - 3 - bob)
          ..lineTo(cx, cy + 12 - bob)
          ..lineTo(cx + 9, cy - 3 - bob),
        stroke,
      );
    } else if (scene == 1) {
      // Animated campus map grid + pulsing block & red exclusion zone
      for (var i = -2; i <= 2; i++) {
        canvas.drawLine(
          Offset(cx + i * 24, cy - 54),
          Offset(cx + i * 24, cy + 54),
          subtle,
        );
        canvas.drawLine(
          Offset(cx - 64, cy + i * 22),
          Offset(cx + 64, cy + i * 22),
          subtle,
        );
      }
      canvas.drawCircle(Offset(cx - 16, cy - 10), 26 * pulse, stroke);
      final red = Paint()
        ..color = const Color(0xFFFF6B6B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4;
      canvas.drawCircle(Offset(cx + 24, cy + 18), 18, red);
      canvas.drawLine(Offset(cx + 16, cy + 10), Offset(cx + 32, cy + 26), red);
      canvas.drawLine(Offset(cx + 32, cy + 10), Offset(cx + 16, cy + 26), red);
    } else {
      // Animated shield + SHA-256 chain + glowing check
      final s = size.shortestSide * 0.34;
      final shield = Path()
        ..moveTo(cx, cy - s)
        ..lineTo(cx + s * 0.85, cy - s * 0.65)
        ..quadraticBezierTo(cx + s * 0.85, cy + s * 0.45, cx, cy + s)
        ..quadraticBezierTo(cx - s * 0.85, cy + s * 0.45, cx - s * 0.85, cy - s * 0.65)
        ..close();
      canvas.drawPath(shield, stroke);
      canvas.drawPath(
        Path()
          ..moveTo(cx - s * 0.3, cy)
          ..lineTo(cx - s * 0.05, cy + s * 0.28)
          ..lineTo(cx + s * 0.36, cy - s * 0.24),
        stroke,
      );
      canvas.drawCircle(
        Offset(cx, cy - s * 0.45),
        3.5 * pulse,
        accent,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VectorScenePainter oldDelegate) =>
      oldDelegate.scene != scene || oldDelegate.animation != animation;
}

class _FacilityCard extends StatelessWidget {
  const _FacilityCard({
    required this.title,
    required this.subtitle,
    required this.color,
    required this.scene,
    this.animation,
  });

  final String title;
  final String subtitle;
  final Color color;
  final int scene;
  final Animation<double>? animation;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 3 / 4,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(
                size: const Size(double.infinity, double.infinity),
                painter: _VectorScenePainter(
                  scene: scene,
                  animation: animation,
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 11.5,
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
}
