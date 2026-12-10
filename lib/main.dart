import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'utils/participant_parent_mapping.dart';
import 'widgets/natter_code_input.dart';
import 'journey/journey_guidance_session.dart';
import 'friendship_moment_notice.dart';
import 'navigation/natter_history_router.dart';
import 'family/family_message_repository.dart';
import 'avatar/own_avatar_identity.dart';
import 'avatar/friend_avatar_identity.dart';

Future<User> ensureSignedIn() async {
  final auth = FirebaseAuth.instance;
  final current = auth.currentUser;
  if (current != null) return current;

  final cred = await auth.signInAnonymously();
  return cred.user!;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kIsWeb) {
    await FirebaseAppCheck.instance.activate(
      providerWeb: ReCaptchaEnterpriseProvider(
        '6LdedMstAAAAAChYWhetXbAbeC_4ejSiTOtlIdDV',
      ),
    );
  } else if (defaultTargetPlatform == TargetPlatform.android) {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  }

  await FirebaseAppCheck.instance.setTokenAutoRefreshEnabled(true);

  runApp(const NatterApp());
}

Route<T> calmRoute<T>(Widget page, {RouteSettings? settings}) {
  return PageRouteBuilder<T>(
    settings: settings ?? NatterRouteStore.remember(page),
    pageBuilder: (_, __, ___) => page,
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 320),
    transitionsBuilder: (_, animation, __, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class NatterBrand {
  static const blue = Color(0xFF3DA6F3);
  static const green = Color(0xFFA4D35A);
  static const yellow = Color(0xFFFBC02D);
  static const pink = Color(0xFFFF5DA2);
  static const purple = Color(0xFF9C6BFF);

  static const navy = Color(0xFF06112E);
  static const radius = 24.0;
  static const logoPath = 'assets/natter-logo-transBG.png';
}

/// Central visual language for the child experience.
///
/// NatterBrand owns the overall Natter identity.
/// NatterChildTheme defines how that identity is expressed
/// throughout child-facing screens.
class NatterChildTheme {
  const NatterChildTheme._();

  // ---------------------------------------------------------------------------
  // COLOUR
  // ---------------------------------------------------------------------------

  static const Color background = NatterBrand.navy;

  // Child environment — "Natter Night".
  //
  // A calm, dimensional alternative to the old literal star-field.
  // These values are intentionally centralised so the entire child world
  // can be tuned from one place.
  static const Color environmentTop = Color(0xFF07162F);
  static const Color environmentMid = Color(0xFF06132B);
  static const Color environmentBottom = Color(0xFF030D22);

  // Atmospheric light only. Brand pink/green/yellow are deliberately
  // reserved for meaningful UI moments rather than background decoration.
  static const Color environmentBlueGlow = Color(0x303DA6F3);
  static const Color environmentPurpleGlow = Color(0x289C6BFF);

  // Aurora accents. These are intentionally translucent: they should
  // read as coloured atmosphere rather than decorative shapes.
  static const Color environmentPinkMist = Color(0x20FF5DA2);
  static const Color environmentGreenMist = Color(0x18A4D35A);

  static const Color surface = Color(0xFF13233E);
  static const Color surfaceRaised = Color(0xFF192B48);
  static const Color surfaceQuiet = Color(0xFF0F1D34);

  static const Color heroTop = Color(0xFF17345C);
  static const Color heroBottom = Color(0xFF102542);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFD6E7F5);
  static const Color textMuted = Color(0xFFA9BDD1);
  static const Color screenSubtitleColor = Color(0xFFB9DDF8);

  static const Color border = Color(0x1AFFFFFF);
  static const Color borderStrong = Color(0x2EFFFFFF);

  // Semantic accents remain part of the shared Natter brand.
  static const Color connect = NatterBrand.blue;
  static const Color protect = NatterBrand.pink;
  static const Color grow = NatterBrand.green;
  static const Color reflect = NatterBrand.yellow;

  // ---------------------------------------------------------------------------
  // SPACING
  // ---------------------------------------------------------------------------

  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 20;
  static const double space2Xl = 24;
  static const double space3Xl = 32;

  static const double screenHorizontalPadding = 20;
  static const double screenTopPadding = 16;
  static const double screenBottomPadding = 28;

  // ---------------------------------------------------------------------------
  // SHAPE
  // ---------------------------------------------------------------------------

  static const double radiusSmall = 14;
  static const double radiusMedium = 18;
  static const double radiusLarge = 24;
  static const double radiusHero = 28;
  static const double radiusPill = 999;

  // ---------------------------------------------------------------------------
  // TYPOGRAPHY
  // ---------------------------------------------------------------------------

  static const TextStyle screenTitle = TextStyle(
    color: textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w900,
    height: 1.10,
    letterSpacing: -0.4,
  );

  static const TextStyle screenSubtitle = TextStyle(
    color: screenSubtitleColor,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );

  static const TextStyle heroTitle = TextStyle(
    color: textPrimary,
    fontSize: 24,
    fontWeight: FontWeight.w900,
    height: 1.12,
    letterSpacing: -0.3,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: textPrimary,
    fontSize: 19,
    fontWeight: FontWeight.w900,
    height: 1.18,
    letterSpacing: -0.2,
  );

  static const TextStyle cardTitle = TextStyle(
    color: textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w900,
    height: 1.22,
  );

  static const TextStyle body = TextStyle(
    color: textSecondary,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.45,
  );

  static const TextStyle bodyStrong = TextStyle(
    color: textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w800,
    height: 1.4,
  );

  static const TextStyle caption = TextStyle(
    color: textMuted,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    height: 1.35,
  );

  static const TextStyle button = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w900,
  );

  // ---------------------------------------------------------------------------
  // CONTROLS
  // ---------------------------------------------------------------------------

  static const double primaryButtonHeight = 56;
  static const double iconButtonSize = 44;
}

enum NatterChildSurfaceStyle { standard, raised, quiet, hero }

/// Standard child-facing card/surface.
///
/// Changing the child card treatment here will update every child screen
/// that uses this component.
class NatterChildSurface extends StatelessWidget {
  const NatterChildSurface({
    super.key,
    required this.child,
    this.style = NatterChildSurfaceStyle.standard,
    this.padding = const EdgeInsets.all(NatterChildTheme.spaceXl),
    this.borderRadius = NatterChildTheme.radiusLarge,
  });

  final Widget child;
  final NatterChildSurfaceStyle style;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  Color get _background {
    switch (style) {
      case NatterChildSurfaceStyle.standard:
        return NatterChildTheme.surface;

      case NatterChildSurfaceStyle.raised:
        return NatterChildTheme.surfaceRaised;

      case NatterChildSurfaceStyle.quiet:
        return NatterChildTheme.surfaceQuiet;

      case NatterChildSurfaceStyle.hero:
        return NatterChildTheme.heroTop;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hero = style == NatterChildSurfaceStyle.hero;
    final raised = style == NatterChildSurfaceStyle.raised || hero;

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: hero ? null : _background,
        gradient: hero
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [NatterChildTheme.heroTop, NatterChildTheme.heroBottom],
              )
            : null,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: raised
              ? NatterChildTheme.borderStrong
              : NatterChildTheme.border,
        ),
        boxShadow: raised
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }
}

/// Shared background environment for child-facing Natter screens.
///
/// This deliberately avoids a literal space/galaxy theme. Instead it uses
/// restrained Natter colour glows over deep navy to create depth and a little
/// magic without competing with the content.
class NatterChildBackground extends StatelessWidget {
  const NatterChildBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Deep Natter navy foundation.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.50, 1.0],
                colors: [
                  NatterChildTheme.environmentTop,
                  NatterChildTheme.environmentMid,
                  NatterChildTheme.environmentBottom,
                ],
              ),
            ),
          ),

          // Broad violet atmosphere from beyond the upper-right edge.
          //
          // This fills the entire screen rather than living inside a
          // smaller rectangular box, so there is no visible boundary.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(1.05, -0.72),
                radius: 1.30,
                stops: [0.0, 0.44, 1.0],
                colors: [
                  NatterChildTheme.environmentPurpleGlow,
                  Color(0x0D9C6BFF),
                  Color(0x009C6BFF),
                ],
              ),
            ),
          ),

          // Cool blue light rising very gently from the lower-left.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-1.02, 0.86),
                radius: 1.34,
                stops: [0.0, 0.46, 1.0],
                colors: [
                  NatterChildTheme.environmentBlueGlow,
                  Color(0x103DA6F3),
                  Color(0x003DA6F3),
                ],
              ),
            ),
          ),

          // Pink aurora: a broad diagonal wash rather than a local glow.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1.15, -0.55),
                end: Alignment(1.10, 0.55),
                stops: [0.0, 0.24, 0.43, 0.60, 1.0],
                colors: [
                  Color(0x00FF5DA2),
                  Color(0x08FF5DA2),
                  NatterChildTheme.environmentPinkMist,
                  Color(0x08FF5DA2),
                  Color(0x00FF5DA2),
                ],
              ),
            ),
          ),

          // Green aurora crosses from the opposite direction. It is
          // deliberately quieter than the pink so the screen does not
          // become multicoloured or game-like.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(1.20, -0.18),
                end: Alignment(-1.10, 0.82),
                stops: [0.0, 0.28, 0.48, 0.66, 1.0],
                colors: [
                  Color(0x00A4D35A),
                  Color(0x05A4D35A),
                  NatterChildTheme.environmentGreenMist,
                  Color(0x05A4D35A),
                  Color(0x00A4D35A),
                ],
              ),
            ),
          ),

          // Cool glare where the atmospheric colours meet.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.18, -0.08),
                radius: 0.88,
                stops: [0.0, 0.34, 1.0],
                colors: [
                  Color(0x183DA6F3),
                  Color(0x083DA6F3),
                  Color(0x003DA6F3),
                ],
              ),
            ),
          ),

          // Sparse ambient points: enough wonder to feel alive without
          // returning to the old literal star-field.
          IgnorePointer(
            child: CustomPaint(painter: _NatterAmbientDustPainter()),
          ),

          // Very gentle lower vignette for depth and floating controls.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.0, 0.68, 1.0],
                colors: [
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0x24000618),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiny, deterministic ambient light points.
///
/// These are intentionally sparse, soft and irregular. They should read
/// more like atmosphere/dust than a space or galaxy background.
class _NatterAmbientDustPainter extends CustomPainter {
  const _NatterAmbientDustPainter();

  static const List<Offset> _points = [
    Offset(0.07, 0.18),
    Offset(0.18, 0.34),
    Offset(0.31, 0.12),
    Offset(0.46, 0.27),
    Offset(0.63, 0.16),
    Offset(0.79, 0.31),
    Offset(0.91, 0.11),
    Offset(0.12, 0.55),
    Offset(0.39, 0.48),
    Offset(0.70, 0.57),
    Offset(0.88, 0.44),
    Offset(0.22, 0.73),
    Offset(0.53, 0.68),
    Offset(0.81, 0.78),
    Offset(0.08, 0.89),
    Offset(0.37, 0.92),
    Offset(0.66, 0.86),
    Offset(0.94, 0.94),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    for (var i = 0; i < _points.length; i++) {
      final point = _points[i];

      final opacity = 0.10 + ((i % 4) * 0.025);
      final radius = 0.55 + ((i % 3) * 0.28);

      paint.color = NatterChildTheme.textSecondary.withValues(alpha: opacity);

      canvas.drawCircle(
        Offset(point.dx * size.width, point.dy * size.height),
        radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_NatterAmbientDustPainter oldDelegate) => false;
}

/// Standard heading treatment for child-facing screen sections.
class NatterChildSectionHeader extends StatelessWidget {
  const NatterChildSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: NatterChildTheme.sectionTitle),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: NatterChildTheme.spaceXs),
          Text(subtitle!, style: NatterChildTheme.body),
        ],
      ],
    );

    if (trailing == null) {
      return heading;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: heading),
        const SizedBox(width: NatterChildTheme.spaceLg),
        trailing!,
      ],
    );
  }
}

/// Primary child-facing action.
///
/// This is separate from the parent/shared button so child controls can
/// evolve without unexpectedly changing the parent experience.
class NatterChildPrimaryButton extends StatelessWidget {
  const NatterChildPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: NatterChildTheme.primaryButtonHeight,
      child: FilledButton(
        onPressed: enabled ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: NatterChildTheme.grow,
          foregroundColor: Colors.black,
          disabledBackgroundColor: NatterChildTheme.grow.withValues(
            alpha: 0.38,
          ),
          disabledForegroundColor: Colors.black.withValues(alpha: 0.46),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NatterChildTheme.radiusMedium),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: NatterChildTheme.spaceSm),
            ],
            Text(label, style: NatterChildTheme.button),
          ],
        ),
      ),
    );
  }
}

/// Shared navigation/header treatment for child-facing screens.
///
/// This keeps the Natter identity, child profile, friend code and journey
/// affordance visually consistent across the child experience.
class NatterChildTopBar extends StatelessWidget implements PreferredSizeWidget {
  const NatterChildTopBar({
    super.key,
    required this.profileIcon,
    this.profilePortrait,
    required this.friendCode,
    required this.onProfileTap,
    required this.onFriendCodeTap,
    required this.onJourneyTap,
  });

  final IconData profileIcon;
  final Widget? profilePortrait;
  final String friendCode;
  final VoidCallback onProfileTap;
  final VoidCallback onFriendCodeTap;
  final VoidCallback onJourneyTap;

  @override
  Size get preferredSize => const Size.fromHeight(82);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.58, 1.0],
          colors: [Color(0x52030D22), Color(0x24030D22), Color(0x00030D22)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            NatterChildTheme.spaceXl,
            NatterChildTheme.spaceSm,
            NatterChildTheme.spaceXl,
            NatterChildTheme.spaceSm,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Image.asset(
                  NatterBrand.logoPath,
                  height: NatterChildTheme.iconButtonSize,
                ),
              ),

              GestureDetector(
                onTap: onProfileTap,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: NatterChildTheme.connect.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: NatterChildTheme.connect.withValues(
                            alpha: 0.32,
                          ),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: profilePortrait ?? Icon(
                        profileIcon,
                        color: NatterChildTheme.textPrimary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: NatterChildTheme.spaceXs),
                    GestureDetector(
                      onTap: onFriendCodeTap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: NatterChildTheme.connect.withValues(
                            alpha: 0.12,
                          ),
                          borderRadius: BorderRadius.circular(
                            NatterChildTheme.radiusPill,
                          ),
                          border: Border.all(
                            color: NatterChildTheme.connect.withValues(
                              alpha: 0.30,
                            ),
                          ),
                        ),
                        child: Text(
                          friendCode,
                          style: const TextStyle(
                            color: NatterChildTheme.textPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Align(
                alignment: Alignment.centerRight,
                child: GestureDetector(
                  onTap: onJourneyTap,
                  child: Container(
                    width: NatterChildTheme.iconButtonSize,
                    height: NatterChildTheme.iconButtonSize,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: NatterChildTheme.connect.withValues(alpha: 0.20),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.explore_rounded,
                      color: NatterChildTheme.textPrimary,
                      size: 22,
                    ),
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

enum AlertType { blockedWord, quietHours, contactRequest, safetyCoach }

enum SafetyLevel { ok, coach, protect, block }

class SafetyCheckResult {
  final SafetyLevel level;
  final String? reason;
  final String? suggestion;

  const SafetyCheckResult({required this.level, this.reason, this.suggestion});

  const SafetyCheckResult.ok()
    : level = SafetyLevel.ok,
      reason = null,
      suggestion = null;
}

enum NatterLevel {
  promiseKeeper,
  trustedChatter,
  kindCommunicator,
  digitalCitizen,
}

extension NatterLevelInfo on NatterLevel {
  String get title {
    switch (this) {
      case NatterLevel.promiseKeeper:
        return 'Promise Keeper';
      case NatterLevel.trustedChatter:
        return 'Trusted Chatter';
      case NatterLevel.kindCommunicator:
        return 'Kind Communicator';
      case NatterLevel.digitalCitizen:
        return 'Digital Citizen';
    }
  }

  String get description {
    switch (this) {
      case NatterLevel.promiseKeeper:
        return "You've made your Natter promises.";
      case NatterLevel.trustedChatter:
        return "You're building good chat habits.";
      case NatterLevel.kindCommunicator:
        return "You're communicating thoughtfully.";
      case NatterLevel.digitalCitizen:
        return "You're ready for more independence online.";
    }
  }

  String get nextGoal {
    switch (this) {
      case NatterLevel.promiseKeeper:
        return 'Use kind rewriting once and build approved friendships.';
      case NatterLevel.trustedChatter:
        return 'Use kind rewriting 3 times to become a Kind Communicator.';
      case NatterLevel.kindCommunicator:
        return 'Keep showing thoughtful habits as new features arrive.';
      case NatterLevel.digitalCitizen:
        return 'You have reached the current top level.';
    }
  }

  int get progressTarget {
    switch (this) {
      case NatterLevel.promiseKeeper:
        return 1;
      case NatterLevel.trustedChatter:
        return 3;
      case NatterLevel.kindCommunicator:
        return 5;
      case NatterLevel.digitalCitizen:
        return 5;
    }
  }
}

enum ParentReadinessStage {
  beginning,
  building,
  growing,
  nearlyReady,
  graduate,
}

extension ParentReadinessStageDetails on ParentReadinessStage {
  String get label {
    switch (this) {
      case ParentReadinessStage.beginning:
        return 'Beginning the journey';

      case ParentReadinessStage.building:
        return 'Building confidence';

      case ParentReadinessStage.growing:
        return 'Growing independence';

      case ParentReadinessStage.nearlyReady:
        return 'Nearly ready';

      case ParentReadinessStage.graduate:
        return 'Natter Graduate';
    }
  }

  String get description {
    switch (this) {
      case ParentReadinessStage.beginning:
        return 'The foundations of healthy digital communication are taking shape.';

      case ParentReadinessStage.building:
        return 'Confidence and thoughtful communication are beginning to grow.';

      case ParentReadinessStage.growing:
        return 'More independent digital habits are developing over time.';

      case ParentReadinessStage.nearlyReady:
        return 'The habits that support greater digital independence are becoming established.';

      case ParentReadinessStage.graduate:
        return 'The Natter journey has reached its graduation milestone.';
    }
  }
}

extension ParentReadinessStageWorldDetails on ParentReadinessStage {
  NatterWorldStage get worldStage {
    switch (this) {
      case ParentReadinessStage.beginning:
        return NatterWorldStage.parentReadinessBeginning;

      case ParentReadinessStage.building:
        return NatterWorldStage.parentReadinessBuilding;

      case ParentReadinessStage.growing:
        return NatterWorldStage.parentReadinessGrowing;

      case ParentReadinessStage.nearlyReady:
        return NatterWorldStage.parentReadinessNearlyReady;

      case ParentReadinessStage.graduate:
        return NatterWorldStage.parentReadinessGraduate;
    }
  }
}

ParentReadinessStage parentReadinessStageForState(AppState state) {
  if (state.isGraduated) {
    return ParentReadinessStage.graduate;
  }

  if (state.readyForGraduation) {
    return ParentReadinessStage.nearlyReady;
  }

  switch (state.currentLevel) {
    case NatterLevel.digitalCitizen:
      return ParentReadinessStage.nearlyReady;

    case NatterLevel.kindCommunicator:
      return ParentReadinessStage.growing;

    case NatterLevel.trustedChatter:
      return ParentReadinessStage.building;

    case NatterLevel.promiseKeeper:
      return ParentReadinessStage.beginning;
  }
}

String _readinessStageTitle(ParentReadinessStage stage) {
  switch (stage) {
    case ParentReadinessStage.beginning:
      return 'The journey is beginning';

    case ParentReadinessStage.building:
      return 'Confidence is taking shape';

    case ParentReadinessStage.growing:
      return 'Growing with experience';

    case ParentReadinessStage.nearlyReady:
      return 'Nearly ready for greater independence';

    case ParentReadinessStage.graduate:
      return 'The journey has reached graduation';
  }
}

String _readinessStageDescription(
  ParentReadinessStage stage,
  String childName,
) {
  switch (stage) {
    case ParentReadinessStage.beginning:
      return 'As $childName uses Natter, their communication habits, '
          'positive choices and growing confidence will begin to appear here.';

    case ParentReadinessStage.building:
      return '$childName is beginning to practise the habits that support '
          'kind, safe and confident digital friendships.';

    case ParentReadinessStage.growing:
      return 'Positive choices are becoming more established as $childName '
          'builds confidence and handles friendships with greater independence.';

    case ParentReadinessStage.nearlyReady:
      return '$childName is showing increasingly established habits that '
          'support thoughtful, independent digital communication.';

    case ParentReadinessStage.graduate:
      return '$childName has reached the Digital Rite of Passage and '
          'completed this stage of their Natter journey.';
  }
}

Widget _readinessStrengthRow({
  required IconData icon,
  required String title,
  required String description,
  required Color accent,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: NatterSurface(
      style: NatterSurfaceStyle.quiet,
      padding: const EdgeInsets.all(15),
      borderRadius: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NatterIconBadge(icon: icon, accent: accent, size: 40, iconSize: 19),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.70),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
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

Widget _readinessHighlightRow({
  required IconData icon,
  required String title,
  required int value,
  required Color accent,
}) {
  return NatterSurface(
    style: NatterSurfaceStyle.quiet,
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
    borderRadius: 18,
    child: Row(
      children: [
        NatterIconBadge(icon: icon, accent: accent, size: 38, iconSize: 18),

        const SizedBox(width: 12),

        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),

        const SizedBox(width: 12),

        Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );
}

String _readinessNextStepText(ParentReadinessStage stage, String childName) {
  switch (stage) {
    case ParentReadinessStage.beginning:
      return 'For now, the focus is simply on helping $childName build '
          'confidence with kind, safe communication. As more experiences '
          'are recorded, this picture will become clearer.';

    case ParentReadinessStage.building:
      return 'The next step is for $childName to keep practising thoughtful '
          'choices and positive communication, with gentle support when needed.';

    case ParentReadinessStage.growing:
      return 'More independent habits are beginning to take shape. '
          'The focus now is on helping $childName make those positive '
          'choices more consistently over time.';

    case ParentReadinessStage.nearlyReady:
      return 'The foundations for greater digital independence are becoming '
          'established. Natter will continue looking for sustained confidence, '
          'judgement and healthy friendship habits as $childName approaches graduation.';

    case ParentReadinessStage.graduate:
      return '$childName has completed this stage of their Natter journey '
          'and reached the Digital Rite of Passage.';
  }
}

class _ReadinessJourneyPath extends StatelessWidget {
  final ParentReadinessStage stage;

  const _ReadinessJourneyPath({required this.stage});

  @override
  Widget build(BuildContext context) {
    final stages = ParentReadinessStage.values;
    final currentIndex = stages.indexOf(stage);

    return LayoutBuilder(
      builder: (context, constraints) {
        const dotSize = 12.0;
        const currentDotSize = 18.0;

        return SizedBox(
          height: 24,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Neutral journey track.
              Positioned(
                left: dotSize / 2,
                right: dotSize / 2,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),

              // Completed portion of the journey.
              Positioned(
                left: dotSize / 2,
                width: currentIndex == 0
                    ? 0
                    : (constraints.maxWidth - dotSize) *
                          (currentIndex / (stages.length - 1)),
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: NatterBrand.yellow.withOpacity(0.82),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),

              // Five equally spaced milestones.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(stages.length, (index) {
                  final reached = index <= currentIndex;
                  final current = index == currentIndex;

                  return Container(
                    width: current ? currentDotSize : dotSize,
                    height: current ? currentDotSize : dotSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: reached
                          ? NatterBrand.yellow
                          : Colors.white.withOpacity(0.16),
                      border: current
                          ? Border.all(
                              color: Colors.white.withOpacity(0.82),
                              width: 2,
                            )
                          : null,
                      boxShadow: current
                          ? [
                              BoxShadow(
                                color: NatterBrand.yellow.withOpacity(0.22),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ]
                          : null,
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}

enum NatterWorldStage {
  journeyWelcome,
  journeyCreateFamily,
  journeyWelcomeChild,
  journeyPreparePath,
  journeyCreateAccount,
  journeyReady,

  parentMorning,

  quietEvening,
  quietMorning,

  parentReadinessBeginning,
  parentReadinessBuilding,
  parentReadinessGrowing,
  parentReadinessNearlyReady,
  parentReadinessGraduate,
}

extension NatterWorldStageDetails on NatterWorldStage {
  List<Color> get skyColours {
    switch (this) {
      case NatterWorldStage.journeyWelcome:
        return const [Color(0xFF061121), Color(0xFF142943), Color(0xFF27465B)];

      case NatterWorldStage.journeyCreateFamily:
        return const [Color(0xFF13233A), Color(0xFF294158), Color(0xFF4F6977)];

      case NatterWorldStage.journeyWelcomeChild:
        return const [Color(0xFF2B4055), Color(0xFF587080), Color(0xFF89999C)];

      case NatterWorldStage.journeyPreparePath:
        return const [Color(0xFF4E6573), Color(0xFF849596), Color(0xFFB7B4A5)];

      case NatterWorldStage.journeyCreateAccount:
        return const [Color(0xFF667D88), Color(0xFF9EA8A3), Color(0xFFC8C1AC)];

      case NatterWorldStage.journeyReady:
        return const [Color(0xFF7C9298), Color(0xFFB8B9AA), Color(0xFFDED2B5)];

      case NatterWorldStage.parentMorning:
        return const [Color(0xFF59747F), Color(0xFF8EA09D), Color(0xFFC8BEA7)];

      case NatterWorldStage.quietEvening:
        return const [Color(0xFF10172A), Color(0xFF291C43), Color(0xFF082440)];

      case NatterWorldStage.quietMorning:
        return const [Color(0xFF294554), Color(0xFF637C82), Color(0xFFB7AA8F)];

      case NatterWorldStage.parentReadinessBeginning:
        return const [Color(0xFF405C6B), Color(0xFF72898D), Color(0xFFAAA99C)];

      case NatterWorldStage.parentReadinessBuilding:
        return const [Color(0xFF4A6672), Color(0xFF819393), Color(0xFFB5AF9E)];

      case NatterWorldStage.parentReadinessGrowing:
        return const [Color(0xFF56717A), Color(0xFF91A09B), Color(0xFFC1B8A2)];

      case NatterWorldStage.parentReadinessNearlyReady:
        return const [Color(0xFF637D83), Color(0xFFA0AAA1), Color(0xFFCEC2A8)];

      case NatterWorldStage.parentReadinessGraduate:
        return const [Color(0xFF718A8C), Color(0xFFAFB5A8), Color(0xFFD9CBAF)];
    }
  }

  double get starOpacity {
    switch (this) {
      case NatterWorldStage.parentMorning:
        return 0.48;

      case NatterWorldStage.quietEvening:
        return 0.82;

      case NatterWorldStage.quietMorning:
        return 0.42;

      case NatterWorldStage.parentReadinessBeginning:
        return 0.62;

      case NatterWorldStage.parentReadinessBuilding:
        return 0.50;

      case NatterWorldStage.parentReadinessGrowing:
        return 0.38;

      case NatterWorldStage.parentReadinessNearlyReady:
        return 0.26;

      case NatterWorldStage.parentReadinessGraduate:
        return 0.14;

      default:
        return 1;
    }
  }

  double get landscapeOpacity {
    switch (this) {
      case NatterWorldStage.quietEvening:
        return 0.76;

      case NatterWorldStage.quietMorning:
        return 0.76;

      case NatterWorldStage.parentMorning:
      case NatterWorldStage.parentReadinessBeginning:
      case NatterWorldStage.parentReadinessBuilding:
      case NatterWorldStage.parentReadinessGrowing:
      case NatterWorldStage.parentReadinessNearlyReady:
      case NatterWorldStage.parentReadinessGraduate:
        return 0.82;

      default:
        return 1;
    }
  }

  double get landscapeHeight {
    switch (this) {
      case NatterWorldStage.quietEvening:
        return 250;

      case NatterWorldStage.quietMorning:
        return 235;

      case NatterWorldStage.parentMorning:
      case NatterWorldStage.parentReadinessBeginning:
      case NatterWorldStage.parentReadinessBuilding:
      case NatterWorldStage.parentReadinessGrowing:
      case NatterWorldStage.parentReadinessNearlyReady:
      case NatterWorldStage.parentReadinessGraduate:
        return 220;

      default:
        return 250;
    }
  }
}

extension JourneyStageWorldDetails on JourneyStage {
  NatterWorldStage get worldStage {
    switch (this) {
      case JourneyStage.welcome:
        return NatterWorldStage.journeyWelcome;

      case JourneyStage.createFamily:
        return NatterWorldStage.journeyCreateFamily;

      case JourneyStage.welcomeChild:
        return NatterWorldStage.journeyWelcomeChild;

      case JourneyStage.preparePath:
        return NatterWorldStage.journeyPreparePath;

      case JourneyStage.createAccount:
        return NatterWorldStage.journeyCreateAccount;

      case JourneyStage.ready:
        return NatterWorldStage.journeyReady;
    }
  }
}

class NatterWorld extends StatelessWidget {
  const NatterWorld({super.key, required this.stage, required this.child});

  final NatterWorldStage stage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colours = stage.skyColours;

    return AnimatedContainer(
      duration: NatterJourneyTheme.backgroundDuration,
      curve: NatterJourneyTheme.backgroundCurve,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colours,
          stops: const [0, 0.58, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: _NatterWorldAtmosphere(
                starOpacity: stage.starOpacity,
                landscapeOpacity: stage.landscapeOpacity,
                landscapeHeight: stage.landscapeHeight,
              ),
            ),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }
}

enum NatterSurfaceStyle { primary, secondary, interactive, quiet, error }

class NatterScreenScaffold extends StatelessWidget {
  const NatterScreenScaffold({
    super.key,
    required this.worldStage,
    required this.child,
    this.onBack,
    this.showLogo = false,
    this.keepLogoVisibleWithKeyboard = false,
    this.logoSize = 48,
    this.footer,
    this.maxWidth = 720,
    this.horizontalPadding = 24,
    this.topPadding = 18,
    this.bottomPadding = 28,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.onDrag,
  });

  final NatterWorldStage worldStage;
  final Widget child;

  final VoidCallback? onBack;
  final bool showLogo;

  /// Keeps the logo visible while the keyboard is open.
  ///
  /// This is useful for short, identity-led screens such as
  /// welcoming another child. It remains false by default so
  /// other future screens can reclaim the space when necessary.
  final bool keepLogoVisibleWithKeyboard;

  /// The standard screen logo is deliberately smaller than the
  /// onboarding hero logo.
  final double logoSize;

  /// A button or other action kept below the scrolling content.
  final Widget? footer;

  final double maxWidth;
  final double horizontalPadding;
  final double topPadding;
  final double bottomPadding;

  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final keyboardInset = mediaQuery.viewInsets.bottom;
    final keyboardVisible = keyboardInset > 0;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: worldStage.skyColours.first,
      body: NatterWorld(
        stage: worldStage,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;

              return Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isWide ? horizontalPadding + 20 : horizontalPadding,
                      topPadding,
                      isWide ? horizontalPadding + 20 : horizontalPadding,
                      bottomPadding,
                    ),
                    child: Column(
                      children: [
                        if (onBack != null || showLogo)
                          _NatterScreenTopBar(
                            onBack: onBack,
                            showLogo:
                                showLogo &&
                                (!keyboardVisible ||
                                    keepLogoVisibleWithKeyboard),
                            logoSize: logoSize,
                          ),

                        if (onBack != null || showLogo)
                          SizedBox(height: keyboardVisible ? 10 : 18),

                        Expanded(
                          child: AnimatedPadding(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            padding: EdgeInsets.only(bottom: keyboardInset),
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              keyboardDismissBehavior: keyboardDismissBehavior,
                              child: child,
                            ),
                          ),
                        ),

                        if (footer != null) ...[
                          const SizedBox(height: 16),
                          footer!,
                        ],
                      ],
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
}

class _NatterScreenTopBar extends StatelessWidget {
  const _NatterScreenTopBar({
    required this.onBack,
    required this.showLogo,
    required this.logoSize,
  });

  final VoidCallback? onBack;
  final bool showLogo;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (onBack != null)
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Back',
                onPressed: onBack,
                style: IconButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withOpacity(0.06),
                  padding: const EdgeInsets.all(11),
                ),
                icon: const Icon(Icons.arrow_back_rounded, size: 23),
              ),
            ),

          if (showLogo)
            Center(
              child: Image.asset(
                NatterBrand.logoPath,
                width: logoSize,
                height: logoSize,
                fit: BoxFit.contain,
              ),
            ),
        ],
      ),
    );
  }
}

class NatterScreenHeader extends StatelessWidget {
  const NatterScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.eyebrow,
    this.textAlign = TextAlign.center,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final String? eyebrow;
  final TextAlign textAlign;
  final bool compact;

  CrossAxisAlignment get _crossAxisAlignment {
    switch (textAlign) {
      case TextAlign.left:
      case TextAlign.start:
        return CrossAxisAlignment.start;

      case TextAlign.right:
      case TextAlign.end:
        return CrossAxisAlignment.end;

      default:
        return CrossAxisAlignment.center;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: _crossAxisAlignment,
      children: [
        if (eyebrow != null && eyebrow!.trim().isNotEmpty) ...[
          Text(
            eyebrow!.toUpperCase(),
            textAlign: textAlign,
            style: NatterJourneyTheme.eyebrow,
          ),
          const SizedBox(height: 12),
        ],

        Text(
          title,
          textAlign: textAlign,
          style: NatterJourneyTheme.title.copyWith(
            fontSize: compact ? 30 : 38,
            height: compact ? 1.08 : 1.05,
          ),
        ),

        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          SizedBox(height: compact ? 12 : 18),
          Text(
            subtitle!,
            textAlign: textAlign,
            style: NatterJourneyTheme.subtitle.copyWith(
              fontSize: compact ? 15 : 17,
              height: 1.48,
            ),
          ),
        ],
      ],
    );
  }
}

class NatterSurface extends StatelessWidget {
  const NatterSurface({
    super.key,
    required this.child,
    this.style = NatterSurfaceStyle.primary,
    this.padding = const EdgeInsets.all(22),
    this.margin,
    this.borderRadius = 26,
    this.onTap,
    this.glow,
  });

  final Widget child;
  final NatterSurfaceStyle style;

  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;

  final VoidCallback? onTap;

  final NatterGlowTone? glow;

  Color get _backgroundColour {
    switch (style) {
      case NatterSurfaceStyle.primary:
        return Colors.white.withOpacity(0.085);

      case NatterSurfaceStyle.secondary:
        return Colors.black.withOpacity(0.10);

      case NatterSurfaceStyle.interactive:
        return const Color(0xFF1C2A48).withOpacity(0.86);

      case NatterSurfaceStyle.quiet:
        return Colors.white.withOpacity(0.055);

      case NatterSurfaceStyle.error:
        return Colors.redAccent.withOpacity(0.10);
    }
  }

  Color get _borderColour {
    switch (style) {
      case NatterSurfaceStyle.primary:
        return Colors.white.withOpacity(0.13);

      case NatterSurfaceStyle.secondary:
        return Colors.white.withOpacity(0.10);

      case NatterSurfaceStyle.interactive:
        return Colors.white.withOpacity(0.10);

      case NatterSurfaceStyle.quiet:
        return Colors.white.withOpacity(0.08);

      case NatterSurfaceStyle.error:
        return Colors.redAccent.withOpacity(0.28);
    }
  }

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: _backgroundColour,
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: _borderColour),
      boxShadow: glow == null
          ? null
          : [
              BoxShadow(
                color: glow!.colour.withOpacity(0.10),
                blurRadius: 20,
                spreadRadius: 1,
              ),
            ],
    );

    final content = Container(
      width: double.infinity,
      margin: margin,
      padding: padding,
      decoration: decoration,
      child: child,
    );

    if (onTap == null) {
      return content;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(borderRadius),
        overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.pressed)) {
            return Colors.white.withOpacity(0.07);
          }

          return null;
        }),
        child: content,
      ),
    );
  }
}

class NatterFieldLabel extends StatelessWidget {
  const NatterFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w800,
        height: 1.25,
      ),
    );
  }
}

class NatterFieldDecoration {
  const NatterFieldDecoration._();

  static InputDecoration standard({
    required String hintText,
    Widget? prefixIcon,
    Widget? suffixIcon,
    String? errorText,
  }) {
    return InputDecoration(
      hintText: hintText,
      errorText: errorText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      hintStyle: TextStyle(
        color: Colors.white.withOpacity(0.48),
        fontWeight: FontWeight.w600,
      ),
      errorStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
      filled: true,
      fillColor: Colors.white.withOpacity(0.10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 19),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: NatterBrand.blue, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(
          color: Colors.redAccent.withOpacity(0.72),
          width: 1.4,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.8),
      ),
    );
  }
}

class NatterTextField extends StatelessWidget {
  const NatterTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.label,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.prefixIcon,
    this.suffixIcon,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hintText;

  final String? label;
  final FocusNode? focusNode;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;

  final bool obscureText;
  final bool enabled;
  final bool autofocus;

  final Widget? prefixIcon;
  final Widget? suffixIcon;

  final String? errorText;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      obscureText: obscureText,
      enabled: enabled,
      autofocus: autofocus,
      autocorrect: false,
      enableSuggestions: !obscureText,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
      decoration: NatterFieldDecoration.standard(
        hintText: hintText,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        errorText: errorText,
      ),
      onChanged: onChanged,
      onSubmitted: onSubmitted,
    );

    if (label == null || label!.trim().isEmpty) {
      return field;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [NatterFieldLabel(label!), const SizedBox(height: 12), field],
    );
  }
}

class NatterPrimaryButton extends StatelessWidget {
  const NatterPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onPressed;

  final IconData? icon;

  final bool isLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: FilledButton(
        onPressed: enabled && !isLoading ? onPressed : null,
        style: FilledButton.styleFrom(
          backgroundColor: NatterBrand.green,
          foregroundColor: Colors.black,
          disabledBackgroundColor: NatterBrand.green.withOpacity(0.42),
          disabledForegroundColor: Colors.black.withOpacity(0.48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.3,
                  color: Colors.black,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 22),
                    const SizedBox(width: 10),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class NatterSecondaryButton extends StatelessWidget {
  const NatterSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onPressed;

  final IconData? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.white.withOpacity(0.24)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(19),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20),
              const SizedBox(width: 9),
            ],
            Text(
              label,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class NatterInlineError extends StatelessWidget {
  const NatterInlineError({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return NatterSurface(
      style: NatterSurfaceStyle.error,
      padding: const EdgeInsets.all(15),
      borderRadius: 18,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: Colors.white, size: 21),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NatterCelebrationDialog extends StatelessWidget {
  const NatterCelebrationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.buttonLabel,
    this.highlightLabel,
    this.highlightValue,
    this.supportingMessage,
    this.icon = Icons.auto_awesome_rounded,
    this.onPressed,
  });

  final String title;
  final String message;

  final String? highlightLabel;
  final String? highlightValue;
  final String? supportingMessage;

  final String buttonLabel;
  final IconData icon;

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 460),
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        decoration: BoxDecoration(
          color: const Color(0xFF172A4D).withOpacity(0.98),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.22),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: NatterBrand.green.withOpacity(0.14),
                borderRadius: BorderRadius.circular(17),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: NatterBrand.green, size: 25),
            ),

            const SizedBox(height: 18),

            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w900,
                height: 1.12,
              ),
            ),

            const SizedBox(height: 12),

            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                height: 1.48,
                fontWeight: FontWeight.w500,
              ),
            ),

            if (highlightValue != null &&
                highlightValue!.trim().isNotEmpty) ...[
              const SizedBox(height: 20),

              NatterSurface(
                style: NatterSurfaceStyle.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 20,
                ),
                borderRadius: 21,
                child: Column(
                  children: [
                    if (highlightLabel != null &&
                        highlightLabel!.trim().isNotEmpty) ...[
                      Text(
                        highlightLabel!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.66),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    SelectableText(
                      highlightValue!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (supportingMessage != null &&
                supportingMessage!.trim().isNotEmpty) ...[
              const SizedBox(height: 15),
              Text(
                supportingMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.65),
                  fontSize: 13,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],

            const SizedBox(height: 22),

            NatterPrimaryButton(
              label: buttonLabel,
              onPressed:
                  onPressed ??
                  () {
                    Navigator.pop(context);
                  },
            ),
          ],
        ),
      ),
    );
  }
}

enum NatterGlowTone { connect, protect, grow, hope }

extension NatterGlowToneDetails on NatterGlowTone {
  Color get colour {
    switch (this) {
      case NatterGlowTone.connect:
        return NatterBrand.blue;

      case NatterGlowTone.protect:
        return NatterBrand.pink;

      case NatterGlowTone.grow:
        return NatterBrand.green;

      case NatterGlowTone.hope:
        return NatterJourneyTheme.sparkGold;
    }
  }
}

enum NatterStatusTone { neutral, positive, informational, protective, caution }

enum NatterDialogTone { neutral, protective, destructive }

class NatterSectionHeader extends StatelessWidget {
  const NatterSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.textAlign = TextAlign.left,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final TextAlign textAlign;

  CrossAxisAlignment get _alignment {
    switch (textAlign) {
      case TextAlign.center:
        return CrossAxisAlignment.center;

      case TextAlign.right:
      case TextAlign.end:
        return CrossAxisAlignment.end;

      default:
        return CrossAxisAlignment.start;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textContent = Column(
      crossAxisAlignment: _alignment,
      children: [
        Text(
          title,
          textAlign: textAlign,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
            height: 1.2,
            letterSpacing: -0.2,
          ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            subtitle!,
            textAlign: textAlign,
            style: TextStyle(
              color: Colors.white.withOpacity(0.62),
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ],
      ],
    );

    if (trailing == null) {
      return textContent;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: textContent),
        const SizedBox(width: 14),
        trailing!,
      ],
    );
  }
}

class NatterStatusPill extends StatelessWidget {
  const NatterStatusPill({
    super.key,
    required this.label,
    this.tone = NatterStatusTone.neutral,
    this.icon,
    this.glow,
    this.compact = false,
  });

  final String label;
  final NatterStatusTone tone;
  final IconData? icon;

  /// Optional atmospheric glow. The pill's foreground
  /// treatment remains controlled by its semantic tone.
  final NatterGlowTone? glow;

  final bool compact;

  Color get _accent {
    switch (tone) {
      case NatterStatusTone.positive:
        return NatterBrand.green;

      case NatterStatusTone.informational:
        return NatterBrand.blue;

      case NatterStatusTone.protective:
        return NatterBrand.pink;

      case NatterStatusTone.caution:
        return NatterBrand.yellow;

      case NatterStatusTone.neutral:
        return Colors.white;
    }
  }

  double get _backgroundOpacity {
    switch (tone) {
      case NatterStatusTone.neutral:
        return 0.075;

      default:
        return 0.14;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: accent.withOpacity(_backgroundOpacity),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent.withOpacity(
            tone == NatterStatusTone.neutral ? 0.08 : 0.16,
          ),
        ),
        boxShadow: glow == null
            ? null
            : [
                BoxShadow(
                  color: glow!.colour.withOpacity(0.10),
                  blurRadius: 14,
                  spreadRadius: 0,
                ),
              ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              color: accent.withOpacity(
                tone == NatterStatusTone.neutral ? 0.66 : 0.94,
              ),
              size: compact ? 12 : 14,
            ),
            SizedBox(width: compact ? 4 : 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: accent.withOpacity(
                tone == NatterStatusTone.neutral ? 0.64 : 0.94,
              ),
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.w800,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

class NatterIconBadge extends StatelessWidget {
  const NatterIconBadge({
    super.key,
    required this.icon,
    this.accent = NatterBrand.green,
    this.glow,
    this.size = 48,
    this.iconSize = 23,
    this.shape = BoxShape.rectangle,
  });

  final IconData icon;
  final Color accent;

  /// Optional atmospheric glow carrying one of Natter's
  /// core emotional meanings.
  final NatterGlowTone? glow;

  final double size;
  final double iconSize;
  final BoxShape shape;

  @override
  Widget build(BuildContext context) {
    final borderRadius = shape == BoxShape.circle
        ? null
        : BorderRadius.circular(size * 0.32);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withOpacity(0.13),
        shape: shape,
        borderRadius: borderRadius,
        border: Border.all(color: accent.withOpacity(0.15)),
        boxShadow: glow == null
            ? null
            : [
                BoxShadow(
                  color: glow!.colour.withOpacity(0.14),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
      ),
      child: Icon(icon, color: accent, size: iconSize),
    );
  }
}

class NatterListTile extends StatelessWidget {
  const NatterListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.status,
    this.onTap,
    this.enabled = true,
    this.showChevron = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
  });

  final String title;
  final String? subtitle;

  final Widget? leading;
  final Widget? trailing;
  final Widget? status;

  final VoidCallback? onTap;

  final bool enabled;
  final bool showChevron;

  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final effectiveOnTap = enabled ? onTap : null;

    return NatterSurface(
      style: NatterSurfaceStyle.interactive,
      padding: EdgeInsets.zero,
      borderRadius: 22,
      onTap: effectiveOnTap,
      child: Padding(
        padding: padding,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 14)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: enabled
                                ? Colors.white
                                : Colors.white.withOpacity(0.44),
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            height: 1.25,
                          ),
                        ),
                      ),
                      if (status != null) ...[
                        const SizedBox(width: 10),
                        status!,
                      ],
                    ],
                  ),
                  if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: enabled
                            ? Colors.white.withOpacity(0.56)
                            : Colors.white.withOpacity(0.34),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 12),
              trailing!,
            ] else if (showChevron && effectiveOnTap != null) ...[
              const SizedBox(width: 10),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.54),
                size: 24,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class NatterJourneyLinkCard extends StatelessWidget {
  const NatterJourneyLinkCard({
    super.key,
    required this.title,
    required this.onTap,
    required this.icon,
    this.subtitle,
    this.accent = Colors.white,
    this.glow,
    this.surfaceGlow,
    this.compact = false,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  final IconData icon;
  final Color accent;
  final NatterGlowTone? glow;
  final NatterGlowTone? surfaceGlow;

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return NatterSurface(
      style: NatterSurfaceStyle.quiet,
      padding: EdgeInsets.zero,
      borderRadius: compact ? 20 : 22,
      glow: surfaceGlow,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 15 : 17,
          vertical: compact ? 13 : 16,
        ),
        child: Row(
          children: [
            NatterIconBadge(
              icon: icon,
              accent: accent,
              glow: glow,
              size: compact ? 38 : 42,
              iconSize: compact ? 18 : 20,
            ),

            SizedBox(width: compact ? 12 : 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: compact ? 15 : 16,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
                  ),

                  if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                    SizedBox(height: compact ? 4 : 6),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.58),
                        fontSize: compact ? 11 : 12,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 10),

            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white.withOpacity(0.38),
              size: compact ? 21 : 23,
            ),
          ],
        ),
      ),
    );
  }
}

class NatterEmptyState extends StatelessWidget {
  const NatterEmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.auto_awesome_rounded,
    this.accent = NatterBrand.green,
    this.glow,
    this.action,
    this.compact = false,
  });

  final String title;
  final String message;

  final IconData icon;
  final Color accent;
  final NatterGlowTone? glow;

  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return NatterSurface(
      style: NatterSurfaceStyle.quiet,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 18 : 22,
        vertical: compact ? 18 : 24,
      ),
      borderRadius: 24,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NatterIconBadge(
            icon: icon,
            accent: accent,
            glow: glow,
            size: compact ? 40 : 48,
            iconSize: compact ? 20 : 23,
          ),
          SizedBox(height: compact ? 13 : 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: compact ? 16 : 18,
              fontWeight: FontWeight.w900,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.66),
              fontSize: compact ? 13 : 14,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
          if (action != null) ...[SizedBox(height: compact ? 15 : 19), action!],
        ],
      ),
    );
  }
}

class NatterActionDialog extends StatelessWidget {
  const NatterActionDialog({
    super.key,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimaryPressed,
    this.secondaryLabel = 'Cancel',
    this.onSecondaryPressed,
    this.icon = Icons.info_outline_rounded,
    this.tone = NatterDialogTone.neutral,
    this.barrierActionAllowed = true,
  });

  final String title;
  final String message;

  final String primaryLabel;
  final VoidCallback onPrimaryPressed;

  final String? secondaryLabel;
  final VoidCallback? onSecondaryPressed;

  final IconData icon;
  final NatterDialogTone tone;

  /// Retained for future dialog wrappers that may use this
  /// component to decide whether outside dismissal is allowed.
  final bool barrierActionAllowed;

  Color get _accent {
    switch (tone) {
      case NatterDialogTone.protective:
        return NatterBrand.pink;

      case NatterDialogTone.destructive:
        return NatterBrand.pink;

      case NatterDialogTone.neutral:
        return NatterBrand.blue;
    }
  }

  Color get _primaryBackground {
    switch (tone) {
      case NatterDialogTone.destructive:
        return NatterBrand.pink;

      case NatterDialogTone.protective:
        return NatterBrand.pink;

      case NatterDialogTone.neutral:
        return NatterBrand.green;
    }
  }

  Color get _primaryForeground {
    switch (tone) {
      case NatterDialogTone.destructive:
      case NatterDialogTone.protective:
        return Colors.white;

      case NatterDialogTone.neutral:
        return Colors.black;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 450),
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        decoration: BoxDecoration(
          color: const Color(0xFF172A4D).withOpacity(0.98),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.22),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NatterIconBadge(icon: icon, accent: accent, size: 48, iconSize: 24),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w900,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.48,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                if (secondaryLabel != null &&
                    secondaryLabel!.trim().isNotEmpty) ...[
                  Expanded(
                    child: SizedBox(
                      height: 52,
                      child: TextButton(
                        onPressed:
                            onSecondaryPressed ??
                            () {
                              Navigator.pop(context);
                            },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white70,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                        ),
                        child: Text(
                          secondaryLabel!,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: onPrimaryPressed,
                      style: FilledButton.styleFrom(
                        backgroundColor: _primaryBackground,
                        foregroundColor: _primaryForeground,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17),
                        ),
                      ),
                      child: Text(
                        primaryLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class NatterSparkCluster extends StatelessWidget {
  const NatterSparkCluster({
    super.key,
    required this.initialColours,
    required this.targetColours,
    this.compact = false,
  });

  final List<Color> initialColours;
  final List<Color> targetColours;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    assert(initialColours.length >= 3);
    assert(targetColours.length >= 3);

    return SizedBox(
      width: 116,
      height: compact ? 28 : 38,
      child: Stack(
        children: [
          // Protect — lower-left.
          Positioned(
            left: 18,
            bottom: 3,
            child: _JourneyStageLight(
              size: compact ? 6 : 7,
              initialColour: initialColours[1],
              targetColour: targetColours[1],
              delay: const Duration(milliseconds: 340),
            ),
          ),

          // Connect — top-centre.
          Positioned(
            left: 53,
            top: 0,
            child: _JourneyStageLight(
              size: compact ? 7 : 9,
              initialColour: initialColours[0],
              targetColour: targetColours[0],
              delay: const Duration(milliseconds: 260),
            ),
          ),

          // Grow — lower-right.
          Positioned(
            right: 18,
            bottom: 3,
            child: _JourneyStageLight(
              size: compact ? 6 : 7,
              initialColour: initialColours[2],
              targetColour: targetColours[2],
              delay: const Duration(milliseconds: 420),
            ),
          ),
        ],
      ),
    );
  }
}

class NatterJourneyScaffold extends StatelessWidget {
  const NatterJourneyScaffold({
    super.key,
    required this.stage,
    required this.title,
    required this.buttonText,
    required this.onButtonPressed,
    this.eyebrow,
    this.subtitle,
    this.child,
    this.showProgress = true,
    this.buttonEnabled = true,
    this.isLoading = false,
    this.secondaryButtonText,
    this.onSecondaryButtonPressed,
    this.tertiaryButtonText,
    this.onTertiaryButtonPressed,
    this.onBack,
    this.preserveJourneyLayoutWithKeyboard = false,
  });

  final JourneyStage stage;

  final String title;
  final String? eyebrow;
  final String? subtitle;

  final Widget? child;

  final String buttonText;
  final VoidCallback onButtonPressed;

  final bool showProgress;
  final bool buttonEnabled;
  final bool isLoading;

  final String? secondaryButtonText;
  final VoidCallback? onSecondaryButtonPressed;

  final String? tertiaryButtonText;
  final VoidCallback? onTertiaryButtonPressed;

  final VoidCallback? onBack;

  final bool preserveJourneyLayoutWithKeyboard;

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;

    final keyboardVisible = keyboardInset > 0;

    final worldStage = stage.worldStage;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: worldStage.skyColours.first,
      body: NatterWorld(
        stage: worldStage,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: NatterJourneyTheme.contentMaxWidth,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      isWide ? 48 : 24,
                      12,
                      isWide ? 48 : 24,
                      20,
                    ),
                    child: Column(
                      children: [
                        _buildJourneyHeader(
                          context,
                          keyboardVisible: keyboardVisible,
                        ),

                        SizedBox(height: keyboardVisible ? 0 : 2),

                        Expanded(
                          child: AnimatedPadding(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            padding: EdgeInsets.only(bottom: keyboardInset),
                            child: Column(
                              children: [
                                Expanded(
                                  child: SingleChildScrollView(
                                    physics: const BouncingScrollPhysics(),
                                    keyboardDismissBehavior:
                                        ScrollViewKeyboardDismissBehavior
                                            .onDrag,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isWide ? 44 : 0,
                                      vertical: keyboardVisible
                                          ? NatterJourneyTheme.spaceXs
                                          : NatterJourneyTheme.spaceLg,
                                    ),
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minHeight: keyboardVisible
                                            ? 0
                                            : constraints.maxHeight - 330,
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            keyboardVisible &&
                                                !preserveJourneyLayoutWithKeyboard
                                            ? MainAxisAlignment.start
                                            : MainAxisAlignment.center,
                                        children: [
                                          if (eyebrow != null &&
                                              eyebrow!.trim().isNotEmpty) ...[
                                            Text(
                                              eyebrow!.toUpperCase(),
                                              textAlign: TextAlign.center,
                                              style: NatterJourneyTheme.eyebrow,
                                            ),
                                            const SizedBox(
                                              height:
                                                  NatterJourneyTheme.spaceMd,
                                            ),
                                          ],

                                          Text(
                                            title,
                                            textAlign: TextAlign.center,
                                            style:
                                                keyboardVisible &&
                                                    !preserveJourneyLayoutWithKeyboard
                                                ? NatterJourneyTheme.title
                                                      .copyWith(fontSize: 28)
                                                : isWide
                                                ? NatterJourneyTheme.wideTitle
                                                : NatterJourneyTheme.title,
                                          ),

                                          if (subtitle != null &&
                                              subtitle!.trim().isNotEmpty) ...[
                                            SizedBox(
                                              height:
                                                  keyboardVisible &&
                                                      !preserveJourneyLayoutWithKeyboard
                                                  ? NatterJourneyTheme.spaceSm
                                                  : NatterJourneyTheme.spaceLg,
                                            ),
                                            ConstrainedBox(
                                              constraints: const BoxConstraints(
                                                maxWidth: 480,
                                              ),
                                              child: Text(
                                                subtitle!,
                                                textAlign: TextAlign.center,
                                                style:
                                                    NatterJourneyTheme.subtitle,
                                              ),
                                            ),
                                          ],

                                          if (child != null) ...[
                                            SizedBox(
                                              height:
                                                  keyboardVisible &&
                                                      !preserveJourneyLayoutWithKeyboard
                                                  ? NatterJourneyTheme.spaceMd
                                                  : NatterJourneyTheme.spaceXxl,
                                            ),
                                            child!,
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(
                                  height: NatterJourneyTheme.spaceSm,
                                ),

                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: FilledButton(
                                    onPressed: buttonEnabled && !isLoading
                                        ? onButtonPressed
                                        : null,
                                    style: FilledButton.styleFrom(
                                      backgroundColor:
                                          NatterJourneyTheme.warmWhite,
                                      foregroundColor:
                                          NatterJourneyTheme.nightNavy,
                                      disabledBackgroundColor:
                                          NatterJourneyTheme.warmWhite
                                              .withValues(alpha: 0.48),
                                      disabledForegroundColor:
                                          NatterJourneyTheme.nightNavy
                                              .withValues(alpha: 0.55),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          NatterJourneyTheme.buttonRadius,
                                        ),
                                      ),
                                    ),
                                    child: isLoading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color:
                                                  NatterJourneyTheme.nightNavy,
                                            ),
                                          )
                                        : Text(
                                            buttonText,
                                            style:
                                                NatterJourneyTheme.buttonLabel,
                                          ),
                                  ),
                                ),

                                if (!keyboardVisible &&
                                    secondaryButtonText != null &&
                                    onSecondaryButtonPressed != null) ...[
                                  const SizedBox(
                                    height: NatterJourneyTheme.spaceSm,
                                  ),
                                  TextButton(
                                    onPressed: onSecondaryButtonPressed,
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.white.withValues(
                                        alpha: 0.78,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 10,
                                      ),
                                    ),
                                    child: Text(
                                      secondaryButtonText!,
                                      style: NatterJourneyTheme
                                          .secondaryButtonLabel,
                                    ),
                                  ),
                                ],

                                if (!keyboardVisible &&
                                    tertiaryButtonText != null &&
                                    onTertiaryButtonPressed != null) ...[
                                  const SizedBox(
                                    height: NatterJourneyTheme.spaceXs,
                                  ),
                                  TextButton(
                                    onPressed: onTertiaryButtonPressed,
                                    style: TextButton.styleFrom(
                                      foregroundColor: Colors.white.withValues(
                                        alpha: 0.68,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 8,
                                      ),
                                    ),
                                    child: Text(
                                      tertiaryButtonText!,
                                      style: NatterJourneyTheme
                                          .secondaryButtonLabel
                                          .copyWith(fontSize: 14),
                                    ),
                                  ),
                                ],

                                if (showProgress && !keyboardVisible) ...[
                                  const SizedBox(
                                    height: NatterJourneyTheme.spaceMd,
                                  ),
                                  _JourneyProgressIndicator(
                                    currentIndex: stage.index,
                                    totalSteps: JourneyStage.values.length,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildJourneyHeader(
    BuildContext context, {
    required bool keyboardVisible,
  }) {
    final compact = keyboardVisible && !preserveJourneyLayoutWithKeyboard;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      height: compact ? 94 : 126,
      child: Stack(
        children: [
          if (onBack != null)
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                onPressed: onBack,
                tooltip: 'Back',
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: NatterJourneyTheme.softWhite,
                ),
              ),
            ),

          Align(
            alignment: Alignment.topCenter,
            child: NatterSparkCluster(
              compact: compact,
              initialColours: stage.previousSparkColours,
              targetColours: stage.sparkColours,
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: compact ? 46 : 62,
              height: compact ? 46 : 62,
              child: Image.asset(NatterBrand.logoPath, fit: BoxFit.contain),
            ),
          ),
        ],
      ),
    );
  }
}

class _JourneyProgressIndicator extends StatelessWidget {
  const _JourneyProgressIndicator({
    required this.currentIndex,
    required this.totalSteps,
  });

  final int currentIndex;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step ${currentIndex + 1} of $totalSteps',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(totalSteps, (index) {
          final isCompleted = index <= currentIndex;

          return AnimatedContainer(
            duration: NatterJourneyTheme.progressDuration,
            curve: NatterJourneyTheme.progressCurve,
            width: isCompleted ? 18 : 7,
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: isCompleted
                  ? const Color(0xFFF4F0E6)
                  : const Color(0x59FFFFFF),
              borderRadius: BorderRadius.circular(999),
            ),
          );
        }),
      ),
    );
  }
}

class _NatterWorldAtmosphere extends StatelessWidget {
  const _NatterWorldAtmosphere({
    required this.starOpacity,
    required this.landscapeOpacity,
    required this.landscapeHeight,
  });

  final double starOpacity;
  final double landscapeOpacity;
  final double landscapeHeight;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: starOpacity,
            child: const CustomPaint(painter: _JourneyStarPainter()),
          ),
        ),
        Positioned.fill(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Opacity(
              opacity: landscapeOpacity,
              child: SizedBox(
                width: double.infinity,
                height: landscapeHeight,
                child: const CustomPaint(painter: _JourneyLandscapePainter()),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _JourneyStarPainter extends CustomPainter {
  const _JourneyStarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(27);

    final faintStarPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16);

    final softStarPaint = Paint()..color = Colors.white.withValues(alpha: 0.25);

    final warmStarPaint = Paint()
      ..color = NatterJourneyTheme.sparkGold.withValues(alpha: 0.18);

    for (var index = 0; index < 68; index++) {
      final x = random.nextDouble() * size.width;

      final y = random.nextDouble() * size.height * 0.58;

      final radius = index % 11 == 0
          ? 1.25
          : index % 5 == 0
          ? 0.95
          : 0.65;

      final paint = index % 13 == 0
          ? warmStarPaint
          : index % 5 == 0
          ? softStarPaint
          : faintStarPaint;

      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _JourneyStarPainter oldDelegate) {
    return false;
  }
}

class _JourneyLandscapePainter extends CustomPainter {
  const _JourneyLandscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final farPaint = Paint()
      ..color = NatterJourneyTheme.nightNavy.withValues(alpha: 0.16);

    final middlePaint = Paint()
      ..color = NatterJourneyTheme.nightNavy.withValues(alpha: 0.38);

    final foregroundPaint = Paint()
      ..color = NatterJourneyTheme.nightNavy.withValues(alpha: 0.86);

    final farRidge = Path()
      ..moveTo(0, size.height * 0.24)
      ..cubicTo(
        size.width * 0.05,
        size.height * 0.30,
        size.width * 0.11,
        size.height * 0.42,
        size.width * 0.18,
        size.height * 0.39,
      )
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.35,
        size.width * 0.30,
        size.height * 0.48,
        size.width * 0.38,
        size.height * 0.47,
      )
      ..cubicTo(
        size.width * 0.45,
        size.height * 0.46,
        size.width * 0.50,
        size.height * 0.55,
        size.width * 0.58,
        size.height * 0.52,
      )
      ..cubicTo(
        size.width * 0.66,
        size.height * 0.49,
        size.width * 0.69,
        size.height * 0.39,
        size.width * 0.76,
        size.height * 0.42,
      )
      ..cubicTo(
        size.width * 0.83,
        size.height * 0.46,
        size.width * 0.88,
        size.height * 0.31,
        size.width * 0.94,
        size.height * 0.28,
      )
      ..cubicTo(
        size.width * 0.97,
        size.height * 0.26,
        size.width * 0.99,
        size.height * 0.23,
        size.width,
        size.height * 0.20,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(farRidge, farPaint);

    final middleRidge = Path()
      ..moveTo(0, size.height * 0.42)
      ..cubicTo(
        size.width * 0.06,
        size.height * 0.45,
        size.width * 0.10,
        size.height * 0.57,
        size.width * 0.17,
        size.height * 0.55,
      )
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.52,
        size.width * 0.29,
        size.height * 0.65,
        size.width * 0.37,
        size.height * 0.63,
      )
      ..cubicTo(
        size.width * 0.44,
        size.height * 0.61,
        size.width * 0.49,
        size.height * 0.69,
        size.width * 0.56,
        size.height * 0.66,
      )
      ..cubicTo(
        size.width * 0.64,
        size.height * 0.62,
        size.width * 0.68,
        size.height * 0.50,
        size.width * 0.75,
        size.height * 0.53,
      )
      ..cubicTo(
        size.width * 0.82,
        size.height * 0.56,
        size.width * 0.86,
        size.height * 0.45,
        size.width * 0.91,
        size.height * 0.42,
      )
      ..cubicTo(
        size.width * 0.95,
        size.height * 0.39,
        size.width * 0.98,
        size.height * 0.35,
        size.width,
        size.height * 0.32,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(middleRidge, middlePaint);

    final foreground = Path()
      ..moveTo(0, size.height * 0.60)
      ..cubicTo(
        size.width * 0.05,
        size.height * 0.62,
        size.width * 0.09,
        size.height * 0.73,
        size.width * 0.15,
        size.height * 0.72,
      )
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.70,
        size.width * 0.27,
        size.height * 0.82,
        size.width * 0.35,
        size.height * 0.81,
      )
      ..cubicTo(
        size.width * 0.42,
        size.height * 0.80,
        size.width * 0.47,
        size.height * 0.87,
        size.width * 0.54,
        size.height * 0.84,
      )
      ..cubicTo(
        size.width * 0.61,
        size.height * 0.81,
        size.width * 0.66,
        size.height * 0.72,
        size.width * 0.73,
        size.height * 0.74,
      )
      ..cubicTo(
        size.width * 0.80,
        size.height * 0.77,
        size.width * 0.84,
        size.height * 0.67,
        size.width * 0.89,
        size.height * 0.64,
      )
      ..cubicTo(
        size.width * 0.94,
        size.height * 0.61,
        size.width * 0.97,
        size.height * 0.56,
        size.width,
        size.height * 0.52,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(foreground, foregroundPaint);
  }

  @override
  bool shouldRepaint(covariant _JourneyLandscapePainter oldDelegate) {
    return false;
  }
}

class _JourneyLight extends StatelessWidget {
  const _JourneyLight({required this.size, required this.colour});

  final double size;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colour,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: colour.withValues(alpha: 0.42),
            blurRadius: 14,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }
}

class _JourneyStageLight extends StatefulWidget {
  const _JourneyStageLight({
    required this.size,
    required this.initialColour,
    required this.targetColour,
    this.delay = Duration.zero,
  });

  final double size;
  final Color initialColour;
  final Color targetColour;
  final Duration delay;

  @override
  State<_JourneyStageLight> createState() => _JourneyStageLightState();
}

class _JourneyStageLightState extends State<_JourneyStageLight> {
  late Color _displayColour;

  @override
  void initState() {
    super.initState();

    _displayColour = widget.initialColour;

    if (widget.initialColour != widget.targetColour) {
      _animateToTarget();
    }
  }

  @override
  void didUpdateWidget(covariant _JourneyStageLight oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.targetColour != widget.targetColour) {
      _displayColour = widget.initialColour;

      if (widget.initialColour != widget.targetColour) {
        _animateToTarget();
      }
    }
  }

  Future<void> _animateToTarget() async {
    await Future<void>.delayed(
      widget.delay == Duration.zero
          ? const Duration(milliseconds: 260)
          : widget.delay,
    );

    if (!mounted) return;

    setState(() {
      _displayColour = widget.targetColour;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeInOutCubic,
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: _displayColour,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: _displayColour.withValues(alpha: 0.42),
            blurRadius: 14,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }
}

class ParentTypography {
  const ParentTypography._();

  static const pageTitle = TextStyle(
    color: Colors.white,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.2,
  );

  static const sectionTitle = TextStyle(
    color: Colors.white,
    fontSize: 17,
    fontWeight: FontWeight.w800,
    height: 1.25,
  );

  static const cardTitle = TextStyle(
    color: Colors.white,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    height: 1.3,
  );

  static const body = TextStyle(
    color: Colors.white70,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.55,
  );

  static const emphasis = TextStyle(
    color: Colors.white,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    height: 1.45,
  );

  static const caption = TextStyle(
    color: Colors.white60,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );
}

class ParentSpacing {
  const ParentSpacing._();

  static const xs = 6.0;
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 18.0;
  static const xl = 26.0;
}

class ParentRadius {
  const ParentRadius._();

  static const card = 24.0;
  static const innerCard = 22.0;
  static const pill = 100.0;
}

class ParentCardStyle {
  const ParentCardStyle._();

  static BoxDecoration standard() {
    return BoxDecoration(
      color: const Color(0xFF2D466F),
      borderRadius: BorderRadius.circular(ParentRadius.card),
      border: Border.all(color: Colors.white.withOpacity(0.10)),
    );
  }

  static BoxDecoration section() {
    return BoxDecoration(
      color: const Color(0xFF243A67),
      borderRadius: BorderRadius.circular(ParentRadius.card),
      border: Border.all(color: Colors.white.withOpacity(0.10)),
    );
  }

  static BoxDecoration subtle() {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.035),
      borderRadius: BorderRadius.circular(ParentRadius.innerCard),
      border: Border.all(color: Colors.white.withOpacity(0.05)),
    );
  }
}

class ParentCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BoxDecoration? decoration;

  const ParentCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.decoration,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: decoration ?? ParentCardStyle.standard(),
      child: child,
    );
  }
}

class ParentIconCircle extends StatelessWidget {
  final String emoji;
  final double size;
  final double emojiSize;
  final Color accent;

  const ParentIconCircle({
    super.key,
    required this.emoji,
    this.size = 40,
    this.emojiSize = 22,
    this.accent = NatterBrand.green,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withOpacity(0.10),
        shape: BoxShape.circle,
        border: Border.all(color: accent.withOpacity(0.28)),
      ),
      child: Text(emoji, style: TextStyle(fontSize: emojiSize, height: 1)),
    );
  }
}

class ParentSectionTitle extends StatelessWidget {
  final String text;

  const ParentSectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: ParentTypography.sectionTitle);
  }
}

class Friend {
  final String name;
  final String schoolName;
  final String yearGroup;

  int friendshipPoints;

  String activeQuestTitle;
  int activeQuestProgress;
  int activeQuestTarget;
  int activeQuestReward;

  DateTime? lastQuestCelebratedAt;

  List<String> friendshipMoments = [];

  Friend({
    required this.name,
    this.schoolName = 'North Borough Junior School',
    this.yearGroup = 'Year 4',
    this.friendshipPoints = 0,
    this.activeQuestTitle = '',
    this.activeQuestProgress = 0,
    this.activeQuestTarget = 3,
    this.activeQuestReward = 15,
  });

  void ensureQuestTitle() {
    if (activeQuestTitle.isEmpty) {
      activeQuestTitle = 'Send 3 kind messages to $name';
    }
  }

  int get level {
    if (friendshipPoints >= 100) return 5;
    if (friendshipPoints >= 50) return 4;
    if (friendshipPoints >= 25) return 3;
    if (friendshipPoints >= 10) return 2;
    return 1;
  }

  String get stars => '⭐' * level;

  String get friendshipStage {
    if (friendshipPoints >= 100) return '🌟 Legendary Friendship';
    if (friendshipPoints >= 50) return '🌳 Strong Friendship';
    if (friendshipPoints >= 10) return '🌿 Growing Friendship';
    return '🌱 New Friendship';
  }

  double get meterPercent {
    final currentLevel = level;

    if (currentLevel == 5) return 1.0;

    int levelStart;
    int levelEnd;

    switch (currentLevel) {
      case 1:
        levelStart = 0;
        levelEnd = 10;
        break;
      case 2:
        levelStart = 10;
        levelEnd = 25;
        break;
      case 3:
        levelStart = 25;
        levelEnd = 50;
        break;
      case 4:
        levelStart = 50;
        levelEnd = 100;
        break;
      default:
        levelStart = 0;
        levelEnd = 100;
    }

    return ((friendshipPoints - levelStart) / (levelEnd - levelStart)).clamp(
      0.0,
      1.0,
    );
  }
}

class DailyQuest {
  final String title;
  final String description;
  final int target;
  final int rewardStars;
  final IconData icon;

  const DailyQuest({
    required this.title,
    required this.description,
    required this.target,
    required this.rewardStars,
    required this.icon,
  });
}

class FriendshipMoment {
  final String title;
  final String description;
  final IconData icon;
  final DateTime time;

  const FriendshipMoment({
    required this.title,
    required this.description,
    required this.icon,
    required this.time,
  });
}

class AlertEvent {
  final AlertType type;
  final String message;
  final DateTime time;

  AlertEvent({required this.type, required this.message, DateTime? time})
    : time = time ?? DateTime.now();
}

class ChildSignalEvent {
  final String type;
  final String context;
  final String severity;
  final String category;
  final DateTime time;

  const ChildSignalEvent({
    required this.type,
    required this.context,
    this.severity = 'gentle',
    this.category = 'guidance',
    required this.time,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'type': type,
      'context': context,
      'severity': severity,
      'category': category,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}

class NatterBadge {
  final String title;
  final IconData icon;
  final Color color;
  final String description;

  const NatterBadge({
    required this.title,
    required this.icon,
    required this.color,
    this.description = '',
  });
}

NatterBadge badgeForPromises(Set<String> promises) {
  return const NatterBadge(
    title: 'Promise Keeper',
    icon: Icons.shield_rounded,
    color: NatterBrand.green,
    description: 'Awarded for sealing your Natter promises.',
  );
}

class AvatarData {
  final int faceIndex;
  final int hairIndex;
  final int accessoryIndex;
  final Color skinColor;
  final Color hairColor;
  final Color shirtColor;

  const AvatarData({
    required this.faceIndex,
    required this.hairIndex,
    required this.accessoryIndex,
    required this.skinColor,
    required this.hairColor,
    required this.shirtColor,
  });

  AvatarData copyWith({
    int? faceIndex,
    int? hairIndex,
    int? accessoryIndex,
    Color? skinColor,
    Color? hairColor,
    Color? shirtColor,
  }) {
    return AvatarData(
      faceIndex: faceIndex ?? this.faceIndex,
      hairIndex: hairIndex ?? this.hairIndex,
      accessoryIndex: accessoryIndex ?? this.accessoryIndex,
      skinColor: skinColor ?? this.skinColor,
      hairColor: hairColor ?? this.hairColor,
      shirtColor: shirtColor ?? this.shirtColor,
    );
  }
}

class NatterReaction {
  static const List<String> allowed = ['👍', '❤️', '🌟', '🎉', '😂'];
}

class ConversationStarterOption {
  final String label;
  final String message;

  const ConversationStarterOption({required this.label, required this.message});
}

class ConversationStarters {
  static List<ConversationStarterOption> forFriend(String friendName) {
    return [
      ConversationStarterOption(
        label: 'Ask $friendName what made them laugh today',
        message: 'What made you laugh today?',
      ),
      ConversationStarterOption(
        label: 'Tell $friendName something good about your day',
        message: 'Something good happened today!',
      ),
      ConversationStarterOption(
        label: 'Ask $friendName what game they like best',
        message: 'What game do you like best?',
      ),
      ConversationStarterOption(
        label: 'Ask $friendName what they did after school',
        message: 'What did you do after school?',
      ),
      ConversationStarterOption(
        label: 'Ask $friendName what their favourite snack is',
        message: 'What is your favourite snack?',
      ),
      ConversationStarterOption(
        label: 'Tell $friendName your favourite part of today',
        message: 'My favourite part of today was...',
      ),
      ConversationStarterOption(
        label: 'Ask $friendName what they would do with a superpower',
        message: 'What would you do if you had a superpower?',
      ),
      ConversationStarterOption(
        label: 'Ask $friendName which animal they would be',
        message: 'If you could be any animal, what would you be?',
      ),
    ];
  }
}

class ChatPreview {
  final String name;
  final String last;
  final bool unread;

  const ChatPreview({
    required this.name,
    required this.last,
    required this.unread,
  });
}

class ChildSession {
  final String parentId;
  final String childId;
  final String childName;
  final String childAvatar;

  const ChildSession({
    required this.parentId,
    required this.childId,
    required this.childName,
    required this.childAvatar,
  });

  ChildSession copyWith({
    String? parentId,
    String? childId,
    String? childName,
    String? childAvatar,
  }) {
    return ChildSession(
      parentId: parentId ?? this.parentId,
      childId: childId ?? this.childId,
      childName: childName ?? this.childName,
      childAvatar: childAvatar ?? this.childAvatar,
    );
  }

  Map<String, String> toPrefsMap() {
    return {
      'device_mode': 'child',
      'child_parent_id': parentId,
      'child_id': childId,
      'child_name': childName,
      'child_avatar': childAvatar,
    };
  }

  static ChildSession? fromPrefs(SharedPreferences prefs) {
    final mode = prefs.getString('device_mode');
    if (mode != 'child') return null;

    final parentId = prefs.getString('child_parent_id');
    final childId = prefs.getString('child_id');
    final childName = prefs.getString('child_name');
    final childAvatar = prefs.getString('child_avatar') ?? 'owl';

    if (parentId == null || childId == null || childName == null) {
      return null;
    }

    return ChildSession(
      parentId: parentId,
      childId: childId,
      childName: childName,
      childAvatar: childAvatar,
    );
  }
}

class ChildContactRequest {
  final String id;
  final String status;

  final String requesterParentId;
  final String requesterChildId;
  final String requesterChildName;
  final String requesterFriendCode;

  final String recipientParentId;
  final String recipientChildId;
  final String recipientChildName;
  final String recipientFriendCode;

  const ChildContactRequest({
    required this.id,
    required this.status,
    required this.requesterParentId,
    required this.requesterChildId,
    required this.requesterChildName,
    required this.requesterFriendCode,
    required this.recipientParentId,
    required this.recipientChildId,
    required this.recipientChildName,
    required this.recipientFriendCode,
  });

  factory ChildContactRequest.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    return ChildContactRequest(
      id: doc.id,
      status: (data['status'] ?? 'pending').toString(),
      requesterParentId: (data['requesterParentId'] ?? '').toString(),
      requesterChildId: (data['requesterChildId'] ?? '').toString(),
      requesterChildName: (data['requesterChildName'] ?? '').toString(),
      requesterFriendCode: (data['requesterFriendCode'] ?? '').toString(),
      recipientParentId: (data['recipientParentId'] ?? '').toString(),
      recipientChildId: (data['recipientChildId'] ?? '').toString(),
      recipientChildName: (data['recipientChildName'] ?? '').toString(),
      recipientFriendCode: (data['recipientFriendCode'] ?? '').toString(),
    );
  }
}

class FriendshipRecord {
  final String id;
  final List<String> childIds;
  final List<String> parentIds;
  final Map<String, dynamic> children;
  final String status;

  const FriendshipRecord({
    required this.id,
    required this.childIds,
    required this.parentIds,
    required this.children,
    required this.status,
  });

  factory FriendshipRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};

    return FriendshipRecord(
      id: doc.id,
      childIds: List<String>.from(data['childIds'] ?? const []),
      parentIds: List<String>.from(data['parentIds'] ?? const []),
      children: Map<String, dynamic>.from(data['children'] ?? const {}),
      status: (data['status'] ?? '').toString(),
    );
  }

  String otherChildName(String activeChildId) {
    for (final entry in children.entries) {
      if (entry.key != activeChildId) {
        final value = Map<String, dynamic>.from(entry.value as Map);
        return (value['name'] ?? '').toString();
      }
    }
    return '';
  }

  String otherChildId(String activeChildId) {
    for (final id in childIds) {
      if (id != activeChildId) return id;
    }
    return '';
  }

  String otherParentId(String activeParentId) {
    for (final id in parentIds) {
      if (id != activeParentId) return id;
    }
    return '';
  }
}

class ConversationRecord {
  final String id;
  final String friendshipId;
  final List<String> participantChildIds;
  final List<String> participantParentIds;
  final List<String> participantNames;
  final List<String> blockedByChildIds;
  final String status;
  final String lastMessage;
  final String? lastMessageSenderChildId;
  final int unreadCount;
  final bool hasUnread;
  final DateTime lastMessageTime;
  final num friendshipHealth;
  final num repairMomentum;
  final String friendshipStage;
  final FriendshipMomentNotice? friendshipMoment;

  const ConversationRecord({
    required this.id,
    required this.friendshipId,
    required this.participantChildIds,
    required this.participantParentIds,
    required this.participantNames,
    required this.blockedByChildIds,
    required this.status,
    required this.lastMessage,
    required this.lastMessageSenderChildId,
    required this.unreadCount,
    required this.hasUnread,
    required this.lastMessageTime,
    required this.friendshipHealth,
    required this.repairMomentum,
    required this.friendshipStage,
    this.friendshipMoment,
  });

  factory ConversationRecord.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    Map<String, dynamic>? projection,
  }) {
    final data = doc.data() ?? {};
    final projectionData = projection ?? const <String, dynamic>{};
    final projectionVersion = projectionData['projectionVersion'];
    final hasSupportedProjection =
        projectionVersion == 1 || projectionVersion == 2;
    final projectedLastMessageAt = projectionData['lastMessageAt'];
    final rawUnreadCount = projectionData['unreadCount'];
    final projectedUnreadCount =
        projectionVersion == 2 &&
            rawUnreadCount is int &&
            rawUnreadCount >= 0 &&
            rawUnreadCount <= 10
        ? rawUnreadCount
        : 0;

    return ConversationRecord(
      id: doc.id,
      friendshipId: (data['friendshipId'] ?? '').toString(),
      participantChildIds: List<String>.from(
        data['participantChildIds'] ?? const [],
      ),
      participantParentIds: List<String>.from(
        data['participantParentIds'] ?? const [],
      ),
      participantNames: List<String>.from(data['participantNames'] ?? const []),
      blockedByChildIds: List<String>.from(
        data['blockedByChildIds'] ?? const [],
      ),
      status: (data['status'] ?? '').toString(),

      // Chat-list summary fields are server-owned projection data.
      // Deliberately do not fall back to client-writable conversation fields.
      lastMessage: hasSupportedProjection
          ? (projectionData['lastMessagePreview'] ?? '').toString()
          : '',
      lastMessageSenderChildId: hasSupportedProjection
          ? projectionData['lastMessageSenderChildId']?.toString()
          : null,

      // Numeric unread state is server-owned in projection v2.
      unreadCount: projectedUnreadCount,

      // Keep the visual unread state consistent with the trusted count.
      hasUnread:
          projectionVersion == 2 &&
          projectionData['hasUnread'] == true &&
          projectedUnreadCount > 0,

      lastMessageTime:
          hasSupportedProjection && projectedLastMessageAt is Timestamp
          ? projectedLastMessageAt.toDate()
          : DateTime.fromMillisecondsSinceEpoch(0),
      friendshipHealth: (data['friendshipHealth'] ?? 0) as num,
      repairMomentum: (data['repairMomentum'] ?? 0) as num,
      friendshipStage: (data['friendshipStage'] ?? 'seedling') as String,
      friendshipMoment: FriendshipMomentNotice.fromConversationData(data),
    );
  }

  bool isBlockedFor(String childId) {
    return blockedByChildIds.contains(childId);
  }
}

class PositiveMoment {
  final bool encouraging;

  const PositiveMoment({this.encouraging = false});
}

PositiveMoment analysePositiveMoment(String message) {
  final normalised = message.toLowerCase().trim();

  const encouragementPatterns = [
    'good luck',
    'you can do it',
    "you've got this",
    'you got this',
    'well done',
    'proud of you',
    "don't give up",
    "i'm here for you",
    'im here for you',
    "hope you're okay",
    'hope you are okay',
    "you'll be fine",
    'you will be fine',
    'that was amazing',
  ];

  const conflictingPatterns = [
    'idiot',
    'loser',
    'shut up',
    'hate you',
    'whatever',
  ];

  final encouraging =
      encouragementPatterns.any(normalised.contains) &&
      !conflictingPatterns.any(normalised.contains);

  return PositiveMoment(encouraging: encouraging);
}

class ConversationOutcomeValues {
  static const int kindRewriteFriendship = 2;
  static const int kindRewriteRepair = 2;

  static const int protectedDeliveryFriendship = -1;

  static const int blockedMessageFriendship = -2;
  static const int blockedMessageRepair = -2;

  static const int conversationRecoveredFriendship = 4;
  static const int conversationRecoveredRepair = 5;

  static const int repeatedTargetingFriendship = -5;
  static const int repeatedTargetingRepair = -5;

  static const int continuedTargetingFriendship = -8;
  static const int continuedTargetingRepair = -8;
}

class ConversationMilestones {
  static const int recoveringFriendshipHealth = 50;
  static const int recoveringRepairMomentum = 15;
  static const int firstRepairMomentum = 3;
}

class MeaningfulMomentDefinition {
  final String title;
  final String description;

  final int importance;
  final int journeyStage;

  final String category;

  final bool celebrate;
  final bool showToParent;

  final String icon;
  final String colour;

  const MeaningfulMomentDefinition({
    required this.title,
    required this.description,
    required this.importance,
    required this.category,
    required this.celebrate,
    required this.icon,
    required this.colour,
    required this.journeyStage,
    required this.showToParent,
  });
}

const meaningfulMomentRegistry = {
  'friendship_begun': MeaningfulMomentDefinition(
    title: 'A new friendship',
    description:
        'Two children chose to become friends and began their first conversation together.',
    importance: 10,
    category: 'friendship',
    celebrate: true,
    icon: 'sprout',
    colour: 'green',
    journeyStage: 0,
    showToParent: true,
  ),

  'friendship_growing': MeaningfulMomentDefinition(
    title: 'Growing friendship',
    description: 'Kind moments are helping this friendship take root.',
    importance: 20,
    category: 'friendship',
    celebrate: true,
    icon: 'sprout',
    colour: 'green',
    journeyStage: 1,
    showToParent: true,
  ),

  'reconnected_friendship': MeaningfulMomentDefinition(
    title: 'Friendship reconnected',
    description:
        'After some time apart, these friends found their way back to one another.',
    importance: 30,
    category: 'friendship',
    celebrate: true,
    icon: 'link',
    colour: 'green',
    journeyStage: 1,
    showToParent: true,
  ),

  'one_month_together': MeaningfulMomentDefinition(
    title: 'One month together',
    description: 'This friendship journey has continued for a whole month.',
    importance: 25,
    category: 'friendship',
    celebrate: true,
    icon: 'calendar',
    colour: 'blue',
    journeyStage: 1,
    showToParent: true,
  ),

  'first_repair_moment': MeaningfulMomentDefinition(
    title: 'First repair moment',
    description: 'This friendship started to repair after a difficult moment.',
    importance: 15,
    category: 'friendship',
    celebrate: true,
    icon: 'sprout',
    colour: 'green',
    journeyStage: 1,
    showToParent: true,
  ),

  'recovering_friendship': MeaningfulMomentDefinition(
    title: 'Friendship recovering',
    description:
        'This friendship has started to recover after a difficult moment.',
    importance: 50,
    category: 'friendship',
    celebrate: true,
    icon: 'tree',
    colour: 'gold',
    journeyStage: 2,
    showToParent: true,
  ),

  'growing_trust': MeaningfulMomentDefinition(
    title: 'Growing trust',
    description:
        'This friendship has shown consistent kindness and positive communication over time.',
    importance: 60,
    category: 'friendship',
    celebrate: true,
    icon: 'sprout',
    colour: 'green',
    journeyStage: 3,
    showToParent: true,
  ),

  'consistent_kindness': MeaningfulMomentDefinition(
    title: 'Consistent kindness',
    description:
        'This friendship has developed a consistent pattern of respectful communication.',
    importance: 35,
    category: 'friendship',
    celebrate: true,
    icon: 'heart',
    colour: 'blue',
    journeyStage: 2,
    showToParent: true,
  ),

  'there_when_it_mattered': MeaningfulMomentDefinition(
    title: 'There when it mattered',
    description:
        'An encouraging message helped a friend through an important moment.',
    importance: 40,
    category: 'friendship',
    celebrate: true,
    icon: 'heart',
    colour: 'blue',
    journeyStage: 2,
    showToParent: true,
  ),

  'trusted_friendship': MeaningfulMomentDefinition(
    title: 'Trusted friendship',
    description:
        'This friendship has become a dependable source of encouragement and support.',
    importance: 75,
    category: 'friendship',
    celebrate: true,
    icon: 'shield',
    colour: 'blue',
    journeyStage: 4,
    showToParent: true,
  ),

  'friendship_flourishing': MeaningfulMomentDefinition(
    title: 'Friendship flourishing',
    description:
        'This friendship has become a wonderful example of healthy digital friendship.',
    importance: 100,
    category: 'friendship',
    celebrate: true,
    icon: 'tree',
    colour: 'gold',
    journeyStage: 5,
    showToParent: true,
  ),
};

class FriendshipStageDefinition {
  final String key;

  final String title;
  final String subtitle;

  final String shortLabel;

  final String emoji;

  final int order;

  const FriendshipStageDefinition({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.shortLabel,
    required this.emoji,
    required this.order,
  });
}

class FriendshipStageRegistry {
  static const Map<String, FriendshipStageDefinition> stages = {
    'growing': FriendshipStageDefinition(
      key: 'growing',
      title: 'This friendship is growing.',
      subtitle: 'Kind moments are helping this friendship take root.',
      shortLabel: 'Growing friendship',
      emoji: '🌱',
      order: 1,
    ),

    'strong': FriendshipStageDefinition(
      key: 'strong',
      title: 'This friendship is becoming stronger.',
      subtitle:
          'Repair and consistent kindness are helping this friendship grow.',
      shortLabel: 'Friendship recovering',
      emoji: '🌳',
      order: 2,
    ),

    'trusted': FriendshipStageDefinition(
      key: 'trusted',
      title: 'This friendship is trusted.',
      subtitle:
          'Respect and positive communication are building lasting trust.',
      shortLabel: 'Trusted friendship',
      emoji: '💛',
      order: 3,
    ),

    'flourishing': FriendshipStageDefinition(
      key: 'flourishing',
      title: 'This friendship is flourishing.',
      subtitle: 'A wonderful example of healthy digital friendship.',
      shortLabel: 'Friendship flourishing',
      emoji: '🌈',
      order: 4,
    ),
  };

  static FriendshipStageDefinition fromKey(String key) {
    return stages[key] ?? stages['growing']!;
  }
}

class ParentChildProfile {
  final String childId;
  final String name;
  final String avatar;
  final Object? avatarSelection;
  final String accessCode;
  final String friendCode;
  final bool linkedDevice;

  const ParentChildProfile({
    required this.childId,
    required this.name,
    required this.avatar,
    this.avatarSelection,
    required this.accessCode,
    required this.friendCode,
    required this.linkedDevice,
  });

  factory ParentChildProfile.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    return ParentChildProfile(
      childId: doc.id,
      name: (data['name'] ?? '').toString(),
      avatar: (data['avatar'] ?? 'owl').toString(),
      avatarSelection: data['avatarSelection'],
      accessCode: (data['accessCode'] ?? '').toString(),
      friendCode: (data['friendCode'] ?? '').toString(),
      linkedDevice: data['linkedDevice'] == true,
    );
  }
}

class NudgeSuggestion {
  final String name;
  final String type; // 'reply' or 'checkin'

  NudgeSuggestion({required this.name, required this.type});
}

class AppState extends ChangeNotifier {
  String? activeChildFriendCode;

  final List<Friend> approvedContacts = [];
  final List<String> pendingRequests = [];

  List<Friend> get sameSchoolFriends {
    return approvedContacts.where((f) => f.schoolName == schoolName).toList();
  }

  String get myFriendCode => activeChildFriendCode ?? 'NAT-0000';

  ChildSession? _childSession;

  ChildSession? get childSession => _childSession;

  bool get hasActiveChildSession => _childSession != null;

  bool get isChildDeviceMode => _childSession != null;

  String? get activeChildId => _childSession?.childId;
  String? get activeParentId => _childSession?.parentId;
  String? get activeChildName => _childSession?.childName;
  String? get activeChildAvatar => _childSession?.childAvatar;

  NatterOwnAvatarSource? get ownAvatarSource {
    final session = _childSession;
    if (session == null) return null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid == session.parentId) return null;
    return NatterOwnAvatarSource(
      document: childDocRef(),
      authUid: uid,
      isCurrentSession: () => _childSession?.parentId == session.parentId &&
          _childSession?.childId == session.childId,
    );
  }

  String? activeQuest;
  bool hasCompletedQuest = false;

  String get effectiveChildName =>
      _childSession?.childName.trim().isNotEmpty == true
      ? _childSession!.childName
      : (lastName?.trim().isNotEmpty == true ? lastName! : 'Friend');

  String get effectiveChildAvatar =>
      _childSession?.childAvatar.trim().isNotEmpty == true
      ? _childSession!.childAvatar
      : 'owl';

  String generateChildFriendCode(String childName) {
    final cleaned = childName.trim().toUpperCase().replaceAll(
      RegExp(r'[^A-Z]'),
      '',
    );

    final prefix = cleaned.isEmpty
        ? 'NAT'
        : cleaned.length >= 3
        ? cleaned.substring(0, 3)
        : cleaned.padRight(3, 'X');

    final random = Random();
    final number = 1000 + random.nextInt(9000);

    return '$prefix-$number';
  }

  String generateChildAccessCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();

    return List.generate(6, (_) => chars[random.nextInt(chars.length)]).join();
  }

  NudgeSuggestion? friendNeedingNudge(
    List<ConversationRecord> conversations,
    String myChildId,
  ) {
    if (conversations.isEmpty) return null;

    final sorted = List<ConversationRecord>.from(conversations)
      ..sort((a, b) => a.lastMessageTime.compareTo(b.lastMessageTime));

    for (final convo in sorted) {
      final other = convo.participantNames.firstWhere(
        (name) => name != effectiveChildName,
        orElse: () => '',
      );

      if (other.isEmpty) continue;

      final hoursSinceMessage = DateTime.now()
          .difference(convo.lastMessageTime)
          .inHours;

      // Reply nudge: only if the other child sent the last message,
      // and at least 2 hours have passed.
      if (convo.lastMessageSenderChildId != myChildId) {
        if (hoursSinceMessage >= 2) {
          return NudgeSuggestion(name: other, type: 'reply');
        }

        continue;
      }

      // Check-in nudge: only if this conversation has been quiet for 48+ hours.
      if (hoursSinceMessage >= 48) {
        return NudgeSuggestion(name: other, type: 'checkin');
      }
    }

    return null;
  }

  DateTime? lastNudgeInteractionAt;
  String? lastNudgedFriend;

  Future<Map<String, String>?> findChildByAccessCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return null;

    final lookupDoc = await FirebaseFirestore.instance
        .collection('child_access_codes')
        .doc(code)
        .get();

    if (!lookupDoc.exists) return null;

    final data = lookupDoc.data()!;

    return {
      'parentId': (data['parentId'] ?? '').toString(),
      'childId': (data['childId'] ?? '').toString(),
      'childName': (data['childName'] ?? '').toString(),
      'avatar': (data['avatar'] ?? 'owl').toString(),
      'friendCode': (data['friendCode'] ?? '').toString(),
    };
  }

  Future<Map<String, String>?> claimChildByAccessCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return null;

    try {
      final callable = functions.httpsCallable('claimChildAccessCode');
      final response = await callable.call<Map<String, dynamic>>({
        'accessCode': code,
      });
      final data = response.data;

      return {
        'parentId': (data['parentId'] ?? '').toString(),
        'childId': (data['childId'] ?? '').toString(),
        'childName': (data['childName'] ?? '').toString(),
        'avatar': (data['avatar'] ?? 'owl').toString(),
        'friendCode': (data['friendCode'] ?? '').toString(),
      };
    } on FirebaseFunctionsException catch (error) {
      if (error.code == 'not-found') return null;
      rethrow;
    }
  }

  Future<Map<String, String>?> findChildByFriendCode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return null;

    final doc = await FirebaseFirestore.instance
        .collection('child_friend_codes')
        .doc(code)
        .get();

    if (!doc.exists) return null;

    final data = doc.data()!;
    return {
      'parentId': (data['parentId'] ?? '').toString(),
      'childId': (data['childId'] ?? '').toString(),
      'name': (data['childName'] ?? '').toString(),
      'friendCode': (data['friendCode'] ?? '').toString(),
    };
  }

  Stream<List<ParentChildProfile>> parentChildrenStream() async* {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      yield [];
      return;
    }

    yield* FirebaseFirestore.instance
        .collection('parents')
        .doc(user.uid)
        .collection('children')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => ParentChildProfile.fromDoc(doc))
              .toList(),
        );
  }

  CollectionReference<Map<String, dynamic>> parentChildContactRequestsRef({
    required String parentId,
    required String childId,
  }) {
    return FirebaseFirestore.instance
        .collection('parents')
        .doc(parentId)
        .collection('children')
        .doc(childId)
        .collection('contact_requests');
  }

  Stream<List<ChildContactRequest>> childContactRequestsStream({
    required String parentId,
    required String childId,
    String? status,
    String? direction,
  }) async* {
    Query<Map<String, dynamic>> query = parentChildContactRequestsRef(
      parentId: parentId,
      childId: childId,
    ).orderBy('createdAt', descending: true);

    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }

    if (direction != null) {
      query = query.where('direction', isEqualTo: direction);
    }

    yield* query.snapshots().map(
      (snapshot) =>
          snapshot.docs.map((doc) => ChildContactRequest.fromDoc(doc)).toList(),
    );
  }

  Stream<List<ChildContactRequest>> activeChildContactRequestsStream({
    String? status,
    String? direction,
  }) async* {
    if (!hasActiveChildSession) {
      yield [];
      return;
    }

    yield* childContactRequestsStream(
      parentId: activeParentId!,
      childId: activeChildId!,
      status: status,
      direction: direction,
    );
  }

  Stream<List<ChildContactRequest>> incomingFriendRequestsForChildStream({
    required String parentId,
    required String childId,
  }) async* {
    yield* friendRequestsRef()
        .where('recipientParentId', isEqualTo: parentId)
        .where('recipientChildId', isEqualTo: childId)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs
              .map((doc) => ChildContactRequest.fromDoc(doc))
              .where((request) => request.status == 'pending')
              .toList();

          items.sort((a, b) => b.id.compareTo(a.id));
          return items;
        });
  }

  Stream<List<ChildContactRequest>> outgoingFriendRequestsForChildStream({
    required String parentId,
    required String childId,
  }) async* {
    yield* friendRequestsRef()
        .where('requesterParentId', isEqualTo: parentId)
        .where('requesterChildId', isEqualTo: childId)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs
              .map((doc) => ChildContactRequest.fromDoc(doc))
              .where((request) => request.status == 'pending')
              .toList();

          items.sort((a, b) => b.id.compareTo(a.id));
          return items;
        });
  }

  Stream<List<ChildContactRequest>> incomingFriendRequestsForParentChildStream({
    required String parentId,
    required String childId,
    String? status,
  }) async* {
    Query<Map<String, dynamic>> query = friendRequestsRef()
        .where('recipientParentId', isEqualTo: parentId)
        .where('recipientChildId', isEqualTo: childId)
        .orderBy('createdAt', descending: true);

    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }

    yield* query.snapshots().map(
      (snapshot) =>
          snapshot.docs.map((doc) => ChildContactRequest.fromDoc(doc)).toList(),
    );
  }

  CollectionReference<Map<String, dynamic>> friendshipsRef() {
    return FirebaseFirestore.instance.collection('friendships');
  }

  Stream<List<FriendshipRecord>> friendshipsForChildStream({
    required String childId,
  }) async* {
    yield* friendshipsRef()
        .where('childIds', arrayContains: childId)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs
              .map((doc) => FriendshipRecord.fromDoc(doc))
              .where((friendship) => friendship.status == 'active')
              .toList();

          return items;
        });
  }

  CollectionReference<Map<String, dynamic>> conversationsRef() {
    return FirebaseFirestore.instance.collection('conversations');
  }

  Stream<List<ConversationRecord>> conversationsForChildStream({
    required String childId,
  }) {
    final parentId = activeParentId;

    if (parentId == null || parentId.isEmpty) {
      return Stream<List<ConversationRecord>>.value(
        const <ConversationRecord>[],
      );
    }

    final projectionRef = FirebaseFirestore.instance
        .collection('parents')
        .doc(parentId)
        .collection('children')
        .doc(childId)
        .collection('conversation_refs');

    return Stream<List<ConversationRecord>>.multi((controller) {
      final projectionByConversationId = <String, Map<String, dynamic>>{};

      final conversationSnapshots =
          <String, DocumentSnapshot<Map<String, dynamic>>>{};

      final loadedConversationIds = <String>{};

      final conversationSubscriptions =
          <
            String,
            StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>
          >{};

      bool hasProjectionSnapshot = false;

      void emitCombinedState() {
        if (!hasProjectionSnapshot) return;

        final targetIds = projectionByConversationId.keys.toSet();

        if (!loadedConversationIds.containsAll(targetIds)) {
          return;
        }

        final items = <ConversationRecord>[];

        for (final conversationId in targetIds) {
          final snapshot = conversationSnapshots[conversationId];

          if (snapshot == null || !snapshot.exists) {
            continue;
          }

          final conversation = ConversationRecord.fromDoc(
            snapshot,
            projection: projectionByConversationId[conversationId],
          );

          if (conversation.status == 'active') {
            items.add(conversation);
          }
        }

        controller.add(items);
      }

      final projectionsSubscription = projectionRef.snapshots().listen(
        (snapshot) async {
          hasProjectionSnapshot = true;

          final nextProjections = <String, Map<String, dynamic>>{
            for (final doc in snapshot.docs) doc.id: doc.data(),
          };

          final nextIds = nextProjections.keys.toSet();
          final currentIds = conversationSubscriptions.keys.toSet();

          final removedIds = currentIds.difference(nextIds);

          for (final conversationId in removedIds) {
            final subscription = conversationSubscriptions.remove(
              conversationId,
            );

            if (subscription != null) {
              await subscription.cancel();
            }

            conversationSnapshots.remove(conversationId);
            loadedConversationIds.remove(conversationId);
          }

          projectionByConversationId
            ..clear()
            ..addAll(nextProjections);

          final addedIds = nextIds.difference(currentIds);

          for (final conversationId in addedIds) {
            final subscription = conversationsRef()
                .doc(conversationId)
                .snapshots()
                .listen(
                  (conversationSnapshot) {
                    if (!projectionByConversationId.containsKey(
                      conversationId,
                    )) {
                      return;
                    }

                    conversationSnapshots[conversationId] =
                        conversationSnapshot;

                    loadedConversationIds.add(conversationId);

                    emitCombinedState();
                  },
                  onError: (Object error, StackTrace stackTrace) {
                    controller.addError(error, stackTrace);
                  },
                );

            conversationSubscriptions[conversationId] = subscription;
          }

          emitCombinedState();
        },
        onError: (Object error, StackTrace stackTrace) {
          controller.addError(error, stackTrace);
        },
      );

      controller.onCancel = () async {
        await projectionsSubscription.cancel();

        for (final subscription in conversationSubscriptions.values) {
          await subscription.cancel();
        }
      };
    });
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> conversationDocStream(
    String conversationId,
  ) {
    return conversationsRef().doc(conversationId).snapshots();
  }

  DocumentReference<Map<String, dynamic>> conversationTypingPresenceRef({
    required String conversationId,
    required String childId,
  }) {
    return conversationsRef()
        .doc(conversationId)
        .collection('typing')
        .doc(childId);
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>>
  conversationTypingPresenceStream({
    required String conversationId,
    required String childId,
  }) {
    return conversationTypingPresenceRef(
      conversationId: conversationId,
      childId: childId,
    ).snapshots();
  }

  DocumentReference<Map<String, dynamic>> conversationReadStateRef({
    required String conversationId,
    required String childId,
  }) {
    return conversationsRef()
        .doc(conversationId)
        .collection('read_state')
        .doc(childId);
  }

  CollectionReference<Map<String, dynamic>> conversationMessagesRef(
    String conversationId,
  ) {
    return conversationsRef().doc(conversationId).collection('messages');
  }

  Stream<List<Map<String, dynamic>>> conversationMessagesStream(
    String conversationId,
  ) async* {
    yield* conversationMessagesRef(conversationId)
        .orderBy('createdAtMs', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return {'id': doc.id, ...data};
          }).toList(),
        );
  }

  Future<void> recordChildSignal({
    required String parentId,
    required String childId,
    required ChildSignalEvent signal,
  }) async {
    await FirebaseFirestore.instance
        .collection('parents')
        .doc(parentId)
        .collection('children')
        .doc(childId)
        .collection('signals')
        .add(signal.toFirestore());
  }

  Future<void> addConversationSpikeHeat({
    required String conversationId,
    required int amount,
    required String reason,
  }) async {
    await conversationsRef().doc(conversationId).set({
      'spikeHeat': FieldValue.increment(amount),
      'lastSpikeHeatAt': FieldValue.serverTimestamp(),
      'lastSpikeHeatReason': reason,
    }, SetOptions(merge: true));
  }

  Future<void> applySpikeHeatDecay(String conversationId) async {
    final ref = conversationsRef().doc(conversationId);
    final snap = await ref.get();
    final data = snap.data() ?? {};

    final currentHeat = (data['spikeHeat'] ?? 0) as num;
    if (currentHeat <= 0) return;

    final lastSpike = data['lastSpikeHeatAt'];

    if (lastSpike is! Timestamp) {
      return;
    }

    final lastSpikeAt = lastSpike.toDate();
    final minutesSinceSpike = DateTime.now().difference(lastSpikeAt).inMinutes;

    if (minutesSinceSpike < 30) return;

    final decayAmount = minutesSinceSpike ~/ 30;
    final newHeat = (currentHeat - decayAmount).clamp(0, 999);

    if (newHeat == currentHeat) return;

    await ref.set({
      'spikeHeat': newHeat,
      'spikeHeatDecayedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> applyEscalationDecay(String conversationId) async {
    final ref = conversationsRef().doc(conversationId);

    final snap = await ref.get();
    final data = snap.data() ?? {};

    final current = (data['conversationEscalationScore'] ?? 0) as num;

    if (current <= 0) return;

    final lastEscalation = data['lastEscalationAt'];

    if (lastEscalation is! Timestamp) return;

    final minutes = DateTime.now()
        .difference(lastEscalation.toDate())
        .inMinutes;

    if (minutes < 60) return;

    final decay = minutes ~/ 60;

    final newScore = (current - decay).clamp(0, 999);

    await ref.set({
      'conversationEscalationScore': newScore,
    }, SetOptions(merge: true));
  }

  Future<void> applyEscalationChainDecay(String conversationId) async {
    final ref = conversationsRef().doc(conversationId);

    final snap = await ref.get();
    final data = snap.data() ?? {};

    final chain = (data['recentEscalationChain'] ?? 0) as num;

    if (chain <= 0) return;

    final lastEscalation = data['lastEscalationAt'];

    if (lastEscalation is! Timestamp) return;

    final minutes = DateTime.now()
        .difference(lastEscalation.toDate())
        .inMinutes;

    if (minutes < 20) return;

    final decay = minutes ~/ 20;

    final newChain = (chain - decay).clamp(0, 999);

    await ref.set({'recentEscalationChain': newChain}, SetOptions(merge: true));
  }

  Future<void> applyRepairDecay(String conversationId) async {
    final ref = conversationsRef().doc(conversationId);

    final snap = await ref.get();
    final data = snap.data() ?? {};

    final momentum = (data['repairMomentum'] ?? 0) as num;

    if (momentum <= 0) return;

    final lastRepair = data['lastRepairAt'];

    if (lastRepair is! Timestamp) return;

    final hours = DateTime.now().difference(lastRepair.toDate()).inHours;

    if (hours < 6) return;

    final decay = hours ~/ 6;

    final newMomentum = (momentum - decay).clamp(0, 999);

    await ref.set({'repairMomentum': newMomentum}, SetOptions(merge: true));
  }

  Future<void> clearExpiredTargetingWindow(String conversationId) async {
    final ref = conversationsRef().doc(conversationId);
    final snap = await ref.get();
    final data = snap.data() ?? {};

    final startedAt = data['targetingWindowStartedAt'];

    if (startedAt is! Timestamp) return;

    final age = DateTime.now().difference(startedAt.toDate());

    if (age.inHours < 24) return;

    await ref.set({
      'targetingCount': 0,
      'targetingWindowStartedAt': FieldValue.delete(),
      'repeatedTargetingActive': false,
      'continuedTargetingActive': false,
    }, SetOptions(merge: true));
  }

  Future<void> recordTargetingConcern({
    required String conversationId,
    required String senderChildId,
    required String targetChildId,
    required String reason,
  }) async {
    final ref = conversationsRef().doc(conversationId);
    final snap = await ref.get();
    final data = snap.data() ?? {};

    final senderParentId = participantParentIdForChild(
      participantChildIds: data['participantChildIds'],
      participantParentIds: data['participantParentIds'],
      senderChildId: senderChildId,
    );

    final previousSender = (data['targetingChildId'] ?? '').toString();
    final previousTarget = (data['targetedChildId'] ?? '').toString();
    final previousCount = (data['targetingCount'] ?? 0) as num;
    final previousStartedAt = data['targetingWindowStartedAt'];

    final now = DateTime.now();

    var shouldResetWindow = false;

    if (previousSender != senderChildId || previousTarget != targetChildId) {
      shouldResetWindow = true;
    }

    if (previousStartedAt is Timestamp) {
      final windowAge = now.difference(previousStartedAt.toDate());
      if (windowAge.inHours >= 24) {
        shouldResetWindow = true;
      }
    } else {
      shouldResetWindow = true;
    }

    final newCount = shouldResetWindow ? 1 : previousCount.toInt() + 1;

    if ((newCount == 3 || newCount == 5) && senderParentId == null) {
      debugPrint(
        'Targeting signal skipped: participant parent mapping unavailable.',
      );
    }

    await ref.set({
      'targetingChildId': senderChildId,
      'targetedChildId': targetChildId,
      'targetingCount': newCount,
      'targetingWindowStartedAt': shouldResetWindow
          ? FieldValue.serverTimestamp()
          : previousStartedAt,
      'lastTargetingAt': FieldValue.serverTimestamp(),
      'lastTargetingReason': reason,
    }, SetOptions(merge: true));

    if (newCount == 3) {
      await addConversationSpikeHeat(
        conversationId: conversationId,
        amount: 2,
        reason: 'repeated_targeting',
      );

      unawaited(
        adjustConversationFriendshipHealth(
          conversationId: conversationId,
          amount: -2,
          reason: 'repeated_targeting',
        ),
      );

      await ref.set({
        'repeatedTargetingActive': true,
        'repeatedTargetingTriggeredAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (senderParentId != null) {
        await recordChildSignal(
          parentId: senderParentId,
          childId: senderChildId,
          signal: ChildSignalEvent(
            type: 'repeatedTargeting',
            context: 'repeated_targeting',
            severity: 'strong',
            category: 'guidance',
            time: DateTime.now(),
          ),
        );
      }
    }

    if (newCount == 5) {
      await addConversationSpikeHeat(
        conversationId: conversationId,
        amount: 3,
        reason: 'continued_targeting',
      );

      unawaited(
        adjustConversationFriendshipHealth(
          conversationId: conversationId,
          amount: -3,
          reason: 'continued_targeting',
        ),
      );

      await ref.set({
        'continuedTargetingActive': true,
        'continuedTargetingTriggeredAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (senderParentId != null) {
        await recordChildSignal(
          parentId: senderParentId,
          childId: senderChildId,
          signal: ChildSignalEvent(
            type: 'friendshipConflict',
            context: 'continued_targeting',
            severity: 'strong',
            category: 'guidance',
            time: DateTime.now(),
          ),
        );
      }
    }
  }

  Future<void> addConversationEscalation({
    required String conversationId,
    required int amount,
    required String reason,
  }) async {
    await conversationsRef().doc(conversationId).set({
      'conversationEscalationScore': FieldValue.increment(amount),
      'lastEscalationAt': FieldValue.serverTimestamp(),
      'lastEscalationReason': reason,
      'repairMomentum': 0,
      'recentCalmMessages': 0,
      'repairFeedbackShown': false,
    }, SetOptions(merge: true));
  }

  Future<void> recordEscalationEvent({
    required String conversationId,
    required int severity,
    required String reason,
  }) async {
    final ref = conversationsRef().doc(conversationId);

    final snap = await ref.get();
    final data = snap.data() ?? {};

    final previousSeverity = (data['lastEscalationSeverity'] ?? 0) as num;

    final previousChain = (data['recentEscalationChain'] ?? 0) as num;

    final lastEscalationEventAt = data['lastEscalationEventAt'];

    int newChain = 1;

    if (lastEscalationEventAt is Timestamp) {
      final minutesAgo = DateTime.now()
          .difference(lastEscalationEventAt.toDate())
          .inMinutes;

      final worsening = severity >= previousSeverity;

      if (minutesAgo <= 15 && worsening) {
        newChain = previousChain.toInt() + 1;
      }
    }

    await ref.set({
      'recentEscalationChain': newChain,
      'lastEscalationSeverity': severity,
      'lastEscalationDirection': severity > previousSeverity
          ? 'worsening'
          : severity < previousSeverity
          ? 'improving'
          : 'stable',
      'lastEscalationReason': reason,
      'lastEscalationEventAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> recordConversationRepair(String conversationId) async {
    final ref = conversationsRef().doc(conversationId);

    await ref.set({
      'recentCalmMessages': FieldValue.increment(1),
      'repairMomentum': FieldValue.increment(1),
      'recentEscalationChain': FieldValue.increment(-1),
      'lastRepairAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final snap = await ref.get();
    final data = snap.data() ?? {};

    final repairMomentum = (data['repairMomentum'] ?? 0) as num;

    if (repairMomentum >= 2) {
      await ref.set({
        'conversationEscalationScore': FieldValue.increment(-1),
        'spikeHeat': FieldValue.increment(-1),
      }, SetOptions(merge: true));
    }
    await checkConversationMilestones(
      conversationId: conversationId,
      repairMomentumOverride: repairMomentum.toInt(),
    );
  }

  bool shouldShowRepairFeedback(Map<String, dynamic> conversationData) {
    final repairMomentum = (conversationData['repairMomentum'] ?? 0) as num;

    final spikeHeat = (conversationData['spikeHeat'] ?? 0) as num;

    final repairFeedbackShown = conversationData['repairFeedbackShown'] == true;

    return repairMomentum >= 1 && spikeHeat <= 1 && !repairFeedbackShown;
  }

  String conversationToneBand({
    required num spikeHeat,
    required num escalationScore,
    required num repairMomentum,
  }) {
    if (spikeHeat >= 8) return 'pause';

    if (repairMomentum >= 1 && spikeHeat >= 2 && escalationScore > 0) {
      return 'cooling';
    }

    if (spikeHeat >= 5) return 'heated';

    if (spikeHeat >= 2) return 'warming';

    return 'calm';
  }

  String conversationRecoveryState({
    required num spikeHeat,
    required num repairMomentum,
    required num escalationScore,
  }) {
    if (repairMomentum >= 5 && spikeHeat <= 2) {
      return 'recovered';
    }

    if (repairMomentum >= 3) {
      return 'recovering';
    }

    if (repairMomentum >= 1) {
      return 'repair_started';
    }

    if (spikeHeat >= 8 || escalationScore >= 10) {
      return 'strained';
    }

    return 'stable';
  }

  SafetyLevel adjustedSafetyLevel({
    required SafetyLevel baseLevel,
    required Map<String, dynamic> conversationData,
  }) {
    if (baseLevel == SafetyLevel.ok) return SafetyLevel.ok;
    if (baseLevel == SafetyLevel.block) return SafetyLevel.block;

    final spikeHeat = (conversationData['spikeHeat'] ?? 0) as num;
    final escalationScore =
        (conversationData['conversationEscalationScore'] ?? 0) as num;
    final escalationChain =
        (conversationData['recentEscalationChain'] ?? 0) as num;
    final targetingCount = (conversationData['targetingCount'] ?? 0) as num;
    final repairMomentum = (conversationData['repairMomentum'] ?? 0) as num;

    final conversationIsWorsening =
        escalationChain >= 3 || escalationScore >= 6 || targetingCount >= 3;

    final conversationIsRepairing = repairMomentum >= 2 && spikeHeat <= 5;

    if (conversationIsRepairing) {
      return SafetyLevel.coach;
    }

    if (baseLevel == SafetyLevel.coach && conversationIsWorsening) {
      return SafetyLevel.protect;
    }

    return baseLevel;
  }

  String friendshipHealthBand({
    required num friendshipHealth,
    required num repairMomentum,
  }) {
    final score = friendshipHealth;

    if (score >= 300) return 'flourishing';
    if (score >= 150) return 'trusted';
    if (score >= 75) return 'strong';
    if (score >= 25) return 'growing';

    return 'seedling';
  }

  String friendshipStageFromHealth({
    required num friendshipHealth,
    required num repairMomentum,
  }) {
    return friendshipHealthBand(
      friendshipHealth: friendshipHealth,
      repairMomentum: repairMomentum,
    );
  }

  String friendshipStageTitleForMoment(String stage) {
    switch (stage) {
      case 'growing':
        return 'Growing Friendship';
      case 'strong':
        return 'Strong Friendship';
      case 'trusted':
        return 'Trusted Friendship';
      case 'flourishing':
        return 'Flourishing Friendship';
      default:
        return 'Seedling Friendship';
    }
  }

  String friendshipStageDescriptionForMoment(String stage) {
    switch (stage) {
      case 'growing':
        return 'This friendship is beginning to grow.';
      case 'strong':
        return 'This friendship is becoming stronger.';
      case 'trusted':
        return 'This friendship has built real trust.';
      case 'flourishing':
        return 'This friendship is flourishing.';
      default:
        return 'A friendship milestone was reached.';
    }
  }

  Future<int> adjustConversationFriendshipHealth({
    required String conversationId,
    required int amount,
    required String reason,
  }) async {
    final ref = conversationsRef().doc(conversationId);

    final result = await FirebaseFirestore.instance
        .runTransaction<Map<String, dynamic>>((transaction) async {
          final snap = await transaction.get(ref);
          final data = snap.data() ?? {};

          final current = (data['friendshipHealth'] ?? 0) as num;
          final updated = (current + amount).clamp(0, 1000);

          final repairMomentum = (data['repairMomentum'] ?? 0) as num;

          final previousStage = (data['friendshipStage'] ?? 'seedling')
              .toString();

          final newStage = friendshipStageFromHealth(
            friendshipHealth: updated,
            repairMomentum: repairMomentum,
          );

          final stageChanged = previousStage != newStage;
          final friendshipId = (data['friendshipId'] ?? '').toString();

          final stageAdvanced = isUpwardFriendshipStageChange(
            previousStage,
            newStage,
          );
          final newNoticeVersion = stageAdvanced
              ? nextFriendshipMomentVersion(data)
              : null;
          final priorNotice = FriendshipMomentNotice.fromConversationData(data);
          final repairPreviousMoment = !stageAdvanced &&
              needsFriendshipMomentHistory(
                priorNotice,
                data['friendshipMomentHistoryRecordedVersion'],
              );
          final eventVersion = stageAdvanced
              ? newNoticeVersion
              : (repairPreviousMoment ? priorNotice?.version : null);
          final eventFromStage = stageAdvanced
              ? previousStage
              : (repairPreviousMoment ? priorNotice?.previousStage : null);
          final eventStage = stageAdvanced
              ? newStage
              : (repairPreviousMoment ? priorNotice?.stage : null);
          final momentType = eventStage == null
              ? null
              : meaningfulMomentTypeForFriendshipStage(eventStage);
          final momentDefinition = meaningfulMomentRegistry[momentType];

          DocumentReference<Map<String, dynamic>>? conversationMomentRef;
          DocumentReference<Map<String, dynamic>>? friendshipMomentRef;
          DocumentSnapshot<Map<String, dynamic>>? existingConversationMoment;
          DocumentSnapshot<Map<String, dynamic>>? existingFriendshipMoment;
          Map<String, dynamic>? momentData;

          if (momentType != null &&
              momentDefinition != null &&
              eventVersion != null) {
            // Read before writing: this is an atomic, idempotent milestone.
            conversationMomentRef = ref
                .collection('meaningful_moments')
                .doc(momentType);
            existingConversationMoment =
                await transaction.get(conversationMomentRef);

            if (friendshipId.isNotEmpty) {
              friendshipMomentRef = FirebaseFirestore.instance
                  .collection('friendships')
                  .doc(friendshipId)
                  .collection('friendship_moments')
                  .doc(momentType);
              existingFriendshipMoment =
                  await transaction.get(friendshipMomentRef);
            }

            final priorMomentData = data['friendshipMoment'];
            final reachedAt = priorMomentData is Map
                ? priorMomentData['reachedAt']
                : null;
            momentData = <String, dynamic>{
              'type': momentType,
              'title': momentDefinition.title,
              'description': momentDefinition.description,
              'importance': momentDefinition.importance,
              'category': momentDefinition.category,
              'journeyStage': momentDefinition.journeyStage,
              'celebrate': momentDefinition.celebrate,
              'showToParent': momentDefinition.showToParent,
              'icon': momentDefinition.icon,
              'colour': momentDefinition.colour,
              'conversationId': conversationId,
              'friendshipId': friendshipId,
              'participantChildIds':
                  List<String>.from(data['participantChildIds'] ?? const []),
              'participantNames':
                  List<String>.from(data['participantNames'] ?? const []),
              'fromStage': eventFromStage,
              'toStage': eventStage,
              // Keep the original milestone time when repairing old history.
              'createdAt': stageAdvanced || reachedAt is! Timestamp
                  ? FieldValue.serverTimestamp()
                  : reachedAt,
            };
          }

          // Stage, invitation and history commit together.
          transaction.set(ref, {
            'friendshipHealth': updated,
            'friendshipStage': newStage,
            'lastFriendshipStage': previousStage,
            'friendshipStageChanged': stageChanged,
            'friendshipStageChangedAt': stageChanged
                ? FieldValue.serverTimestamp()
                : data['friendshipStageChangedAt'],
            'lastFriendshipHealthReason': reason,
            'lastFriendshipHealthAt': FieldValue.serverTimestamp(),
            if (stageAdvanced)
              'friendshipMoment': {
                'version': newNoticeVersion,
                'previousStage': previousStage,
                'stage': newStage,
                'reachedAt': FieldValue.serverTimestamp(),
                'acknowledgedByChildIds': <String>[],
              },
            if (momentData != null)
              'friendshipMomentHistoryRecordedVersion': eventVersion,
            'friendshipMomentDebug': {
              'stageChanged': stageChanged,
              'friendshipId': friendshipId,
              'previousStage': previousStage,
              'newStage': newStage,
              'reason': reason,
            },
          }, SetOptions(merge: true));

          if (momentData != null) {
            if (existingConversationMoment?.exists != true) {
              transaction.set(conversationMomentRef!, momentData);
            }
            if (friendshipMomentRef != null &&
                existingFriendshipMoment?.exists != true) {
              transaction.set(friendshipMomentRef, momentData);
            }
          }

          return {
            'friendshipId': friendshipId,
            'updated': updated,
            'previousStage': previousStage,
            'newStage': newStage,
            'stageChanged': stageChanged,
          };
        });

    final friendshipId = result['friendshipId'].toString();
    if (friendshipId.isEmpty) {
      return (result['updated'] as num).toInt();
    }

    try {
      final friendshipRef = FirebaseFirestore.instance
          .collection('friendships')
          .doc(friendshipId);

      await friendshipRef.set({
        'friendshipHealth': result['updated'],
        'friendshipStage': result['newStage'],
        'lastFriendshipStage': result['previousStage'],
        'lastFriendshipHealthReason': reason,
        'lastFriendshipHealthAt': FieldValue.serverTimestamp(),
        if (result['stageChanged'] == true)
          'lastStageChangedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Stage milestones are already recorded in the transaction above.
    } catch (e) {
      debugPrint('Friendship mirror write failed: $e');
    }

    return (result['updated'] as num).toInt();
  }

  // A child can only acknowledge the exact milestone they opened. A
  // transaction prevents a late acknowledgement clearing a newer event.
  Future<void> acknowledgeFriendshipMoment({
    required String conversationId,
    required int expectedVersion,
  }) async {
    final childId = activeChildId;
    if (childId == null || childId.isEmpty) {
      throw StateError('No active child session');
    }

    final ref = conversationsRef().doc(conversationId);
    await FirebaseFirestore.instance.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(ref);
      final data = snapshot.data();
      final notice = FriendshipMomentNotice.fromConversationData(data);

      if (data == null ||
          notice == null ||
          notice.version != expectedVersion ||
          !notice.isPendingFor(childId)) {
        return;
      }

      final participantIds =
          List<String>.from(data['participantChildIds'] ?? const <String>[]);
      if (!participantIds.contains(childId)) {
        throw StateError('Child is not a conversation participant');
      }

      transaction.update(ref, {
        'friendshipMoment.acknowledgedByChildIds':
            FieldValue.arrayUnion(<String>[childId]),
      });
    });
  }

  Future<int> adjustConversationRepairMomentum({
    required String conversationId,
    required int amount,
    required String reason,
  }) async {
    final ref = conversationsRef().doc(conversationId);

    final updatedRepairMomentum = await FirebaseFirestore.instance
        .runTransaction<int>((transaction) async {
          final snap = await transaction.get(ref);
          final data = snap.data() ?? {};

          final current = (data['repairMomentum'] ?? 0) as num;
          final updated = (current + amount).clamp(0, 100).toInt();

          transaction.set(ref, {
            'repairMomentum': updated,
            'lastRepairMomentumReason': reason,
            'lastRepairMomentumAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

          return updated;
        });

    return updatedRepairMomentum;
  }

  Future<void> recordConversationOutcome({
    required String conversationId,
    required String outcome,
  }) async {
    int friendshipAmount = 0;
    int repairAmount = 0;
    String reason = outcome;

    switch (outcome) {
      case 'kind_rewrite':
        friendshipAmount = ConversationOutcomeValues.kindRewriteFriendship;
        repairAmount = ConversationOutcomeValues.kindRewriteRepair;
        break;

      case 'protected_delivery':
        friendshipAmount =
            ConversationOutcomeValues.protectedDeliveryFriendship;
        break;

      case 'blocked_message':
        friendshipAmount = ConversationOutcomeValues.blockedMessageFriendship;
        repairAmount = ConversationOutcomeValues.blockedMessageRepair;
        break;

      case 'conversation_recovered':
        friendshipAmount =
            ConversationOutcomeValues.conversationRecoveredFriendship;
        repairAmount = ConversationOutcomeValues.conversationRecoveredRepair;
        break;

      case 'repeated_targeting':
        friendshipAmount =
            ConversationOutcomeValues.repeatedTargetingFriendship;
        repairAmount = ConversationOutcomeValues.repeatedTargetingRepair;
        break;

      case 'continued_targeting':
        friendshipAmount =
            ConversationOutcomeValues.continuedTargetingFriendship;
        repairAmount = ConversationOutcomeValues.continuedTargetingRepair;
        break;

      default:
        friendshipAmount = 0;
    }

    int? updatedFriendshipHealth;

    if (friendshipAmount != 0) {
      updatedFriendshipHealth = await adjustConversationFriendshipHealth(
        conversationId: conversationId,
        amount: friendshipAmount,
        reason: reason,
      );
    }
    int? updatedRepairMomentum;

    if (repairAmount != 0) {
      updatedRepairMomentum = await adjustConversationRepairMomentum(
        conversationId: conversationId,
        amount: repairAmount,
        reason: reason,
      );
    }

    await checkConversationMilestones(
      conversationId: conversationId,
      friendshipHealthOverride: updatedFriendshipHealth,
      repairMomentumOverride: updatedRepairMomentum,
    );
  }

  Future<void> checkConversationMilestones({
    required String conversationId,
    int? friendshipHealthOverride,
    int? repairMomentumOverride,
  }) async {
    final snap = await conversationsRef().doc(conversationId).get();

    if (!snap.exists) return;

    final data = snap.data()!;

    final friendshipHealth =
        friendshipHealthOverride ??
        ((data['friendshipHealth'] ?? 0) as num).toInt();

    final repairMomentum =
        repairMomentumOverride ??
        ((data['repairMomentum'] ?? 0) as num).toInt();

    final recoveringMilestoneAwarded =
        data['recoveringMilestoneAwarded'] == true;

    final firstRepairMomentAwarded = data['firstRepairMomentAwarded'] == true;

    if (!firstRepairMomentAwarded &&
        repairMomentum >= ConversationMilestones.firstRepairMomentum) {
      final conversationRef = conversationsRef().doc(conversationId);

      final momentRef = conversationRef.collection('meaningful_moments').doc();

      await conversationRef.set({
        'firstRepairMomentAwarded': true,
        'lastConversationMilestone': 'first_repair_moment',
        'lastConversationMilestoneAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await recordMeaningfulMoment(
        conversationId: conversationId,
        type: 'first_repair_moment',
      );
    }

    if (!recoveringMilestoneAwarded &&
        friendshipHealth >= ConversationMilestones.recoveringFriendshipHealth &&
        repairMomentum >= ConversationMilestones.recoveringRepairMomentum) {
      final conversationRef = conversationsRef().doc(conversationId);

      final momentRef = conversationRef.collection('meaningful_moments').doc();

      await conversationRef.set({
        'recoveringMilestoneAwarded': true,
        'lastConversationMilestone': 'recovering_friendship',
        'lastConversationMilestoneAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await recordMeaningfulMoment(
        conversationId: conversationId,
        type: 'recovering_friendship',
      );
    }
  }

  Future<void> recordMeaningfulMoment({
    required String conversationId,
    required String type,
  }) async {
    final conversationRef = conversationsRef().doc(conversationId);

    final definition = meaningfulMomentRegistry[type];

    if (definition == null) {
      throw Exception('Unknown Meaningful Moment type: $type');
    }

    final conversationSnap = await conversationRef.get();

    if (!conversationSnap.exists) return;

    final conversationData = conversationSnap.data() ?? {};

    final friendshipId = (conversationData['friendshipId'] ?? '').toString();

    final participantChildIds = List<String>.from(
      conversationData['participantChildIds'] ?? const [],
    );

    final participantNames = List<String>.from(
      conversationData['participantNames'] ?? const [],
    );

    final momentData = <String, dynamic>{
      'type': type,
      'title': definition.title,
      'description': definition.description,
      'importance': definition.importance,
      'category': definition.category,
      'journeyStage': definition.journeyStage,
      'celebrate': definition.celebrate,
      'showToParent': definition.showToParent,
      'icon': definition.icon,
      'colour': definition.colour,
      'conversationId': conversationId,
      'friendshipId': friendshipId,
      'participantChildIds': participantChildIds,
      'participantNames': participantNames,
      'createdAt': FieldValue.serverTimestamp(),
    };

    final batch = FirebaseFirestore.instance.batch();

    final conversationMomentRef = conversationRef
        .collection('meaningful_moments')
        .doc(type);

    final existingMoment = await conversationMomentRef.get();

    if (existingMoment.exists) {
      return;
    }

    batch.set(conversationMomentRef, momentData, SetOptions(merge: true));

    if (friendshipId.isNotEmpty) {
      final friendshipMomentRef = FirebaseFirestore.instance
          .collection('friendships')
          .doc(friendshipId)
          .collection('friendship_moments')
          .doc(type);

      batch.set(friendshipMomentRef, momentData, SetOptions(merge: true));
    }

    await batch.commit();

    if (type == 'friendship_begun') {
      await conversationRef.set({
        'friendshipJourneyStarted': true,
        'friendshipJourneyStartedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }

  Stream<List<Map<String, dynamic>>> friendshipMomentsStream({
    required String friendshipId,
  }) async* {
    yield* friendshipsRef()
        .doc(friendshipId)
        .collection('friendship_moments')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return {'id': doc.id, ...doc.data()};
          }).toList();
        });
  }

  String activeConversationBanner({
    required String toneBand,
    required String escalationDirection,
    required num escalationChain,
    required num repairMomentum,
    required bool isSendLocked,
    required bool burstCoachActive,
    required bool targetingCoachActive,
    required bool continuedTargetingCoachActive,
  }) {
    if (toneBand == 'pause' && isSendLocked) {
      return 'pause';
    }

    if (continuedTargetingCoachActive) {
      return 'continued_targeting';
    }

    if (targetingCoachActive) {
      return 'targeting';
    }

    if (burstCoachActive) {
      return 'burst';
    }

    if (toneBand == 'pause' && !isSendLocked) {
      return 'heated';
    }

    if (escalationDirection == 'worsening' && escalationChain >= 3) {
      return 'worsening';
    }

    if (toneBand == 'heated') {
      return 'heated';
    }

    if (toneBand == 'cooling') {
      return 'cooling';
    }

    if (toneBand == 'warming') {
      return 'warming';
    }

    return 'none';
  }

  Future<bool> sendMessageToConversation({
    required String conversationId,
    required String text,
    bool isFlagged = false,
    String journeySendRoute = 'unverified',
    void Function()? onMessageWritten,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    if (!hasActiveChildSession) return false;

    final conversationSnap = await conversationsRef().doc(conversationId).get();
    final conversationData = conversationSnap.data() ?? {};

    final participantChildIds = List<String>.from(
      conversationData['participantChildIds'] ?? const [],
    );
    final blockedByChildIds = List<String>.from(
      conversationData['blockedByChildIds'] ?? const [],
    );

    final positiveMoment = analysePositiveMoment(trimmed);

    String otherChildId = '';
    for (final id in participantChildIds) {
      if (id != activeChildId) {
        otherChildId = id;
        break;
      }
    }

    final blockedByRecipient =
        otherChildId.isNotEmpty && blockedByChildIds.contains(otherChildId);

    if (blockedByRecipient) {
      return false;
    }

    await conversationMessagesRef(conversationId).add({
      'text': trimmed,
      'senderUid': activeChildId,
      'senderParentId': activeParentId,
      'senderChildName': effectiveChildName,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'isFlagged': isFlagged,
      // Provisional client observation only; never verified independence.
      'journeySendRoute': isFlagged
          ? 'protected_delivery'
          : (journeySendRoute == 'direct_unflagged' ||
                    journeySendRoute == 'direct_after_guidance'
                ? journeySendRoute
                : 'unverified'),
      'receiverAction': '',
      'receiverActionAt': null,
      'receiverActionByChildId': null,
    });
    // The message has been saved; subsequent relationship updates should
    // never keep the original draft visible in the chat composer.
    onMessageWritten?.call();

    if (!isFlagged) {
      await conversationsRef().doc(conversationId).update({
        'lastHealthyConversationAt': FieldValue.serverTimestamp(),
      });
    }

    if (!isFlagged) {
      final burstCount =
          (conversationData['recentMessageBurstCount'] ?? 0) as num;

      final lastBurstAt = (conversationData['lastBurstMessageAt'] as Timestamp?)
          ?.toDate();

      final now = DateTime.now();

      final updatedBurstCount =
          lastBurstAt != null && now.difference(lastBurstAt).inSeconds <= 15
          ? burstCount + 1
          : 1;

      await conversationsRef().doc(conversationId).set({
        'recentMessageBurstCount': updatedBurstCount,
        'lastBurstMessageAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (updatedBurstCount == 4) {
        await conversationsRef().doc(conversationId).set({
          'conversationEscalationScore': FieldValue.increment(1),
          'lastEscalationReason': 'message_burst',
          'lastEscalationAt': FieldValue.serverTimestamp(),
          'burstCoachActive': true,
          'burstCoachTriggeredAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        if (activeParentId != null && activeChildId != null) {
          await recordChildSignal(
            parentId: activeParentId!,
            childId: activeChildId!,
            signal: ChildSignalEvent(
              type: 'messageBurst',
              context: 'message_burst',
              severity: 'gentle',
              category: 'coaching',
              time: DateTime.now(),
            ),
          );
        }
      }
      final existingHeat = (conversationData['spikeHeat'] ?? 0) as num;

      final existingEscalation =
          (conversationData['conversationEscalationScore'] ?? 0) as num;

      await checkForConsistentKindness(
        conversationId: conversationId,
        conversationData: conversationData,
        updatedBurstCount: updatedBurstCount.toInt(),
      );
    }
    final cooldownAmount = isFlagged ? 0 : 2;

    if (!isFlagged) {
      await processRelationshipAfterHealthyMessage(
        conversationId: conversationId,
        conversationData: conversationData,
        positiveMoment: positiveMoment,
      );
    }

    await conversationsRef().doc(conversationId).set({
      'spikeHeat': FieldValue.increment(-cooldownAmount),
      'lastCalmMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    final refreshedConversation = await conversationsRef()
        .doc(conversationId)
        .get();

    final refreshedData = refreshedConversation.data() ?? {};

    final currentHeat = (refreshedData['spikeHeat'] ?? 0) as num;

    if (currentHeat < 0) {
      await conversationsRef().doc(conversationId).update({'spikeHeat': 0});
    }

    return true;
  }

  void processRelationshipGrowth({required String conversationId}) {
    unawaited(
      adjustConversationFriendshipHealth(
        conversationId: conversationId,
        amount: 1,
        reason: 'calm_message',
      ),
    );
  }

  Future<void> processFriendshipChapters({
    required String conversationId,
    required Map<String, dynamic> conversationData,
    required PositiveMoment positiveMoment,
  }) async {
    await checkForFriendshipBeginning(
      conversationId: conversationId,
      conversationData: conversationData,
    );

    await checkForOneMonthTogether(
      conversationId: conversationId,
      conversationData: conversationData,
    );

    await checkForThereWhenItMattered(
      conversationId: conversationId,
      positiveMoment: positiveMoment,
    );

    await checkForFriendshipReconnection(
      conversationId: conversationId,
      conversationData: conversationData,
    );

    checkForFriendshipRepair(
      conversationId: conversationId,
      conversationData: conversationData,
    );
  }

  Future<void> processRelationshipAfterHealthyMessage({
    required String conversationId,
    required Map<String, dynamic> conversationData,
    required PositiveMoment positiveMoment,
  }) async {
    await processFriendshipChapters(
      conversationId: conversationId,
      conversationData: conversationData,
      positiveMoment: positiveMoment,
    );

    processRelationshipGrowth(conversationId: conversationId);
  }

  Future<void> checkForFriendshipBeginning({
    required String conversationId,
    required Map<String, dynamic> conversationData,
  }) async {
    final friendshipJourneyStarted =
        conversationData['friendshipJourneyStarted'] == true;

    if (!friendshipJourneyStarted) {
      await recordMeaningfulMoment(
        conversationId: conversationId,
        type: 'friendship_begun',
      );
    }
  }

  void checkForFriendshipRepair({
    required String conversationId,
    required Map<String, dynamic> conversationData,
  }) {
    final hasRepairContext =
        ((conversationData['conversationEscalationScore'] ?? 0) as num) > 0 ||
        ((conversationData['spikeHeat'] ?? 0) as num) > 0 ||
        ((conversationData['recentEscalationChain'] ?? 0) as num) > 0;

    if (hasRepairContext) {
      unawaited(recordConversationRepair(conversationId));
    }
  }

  Future<void> checkForConsistentKindness({
    required String conversationId,
    required Map<String, dynamic> conversationData,
    required int updatedBurstCount,
  }) async {
    final existingHeat = (conversationData['spikeHeat'] ?? 0) as num;

    final existingEscalation =
        (conversationData['conversationEscalationScore'] ?? 0) as num;

    final qualifiesForKindnessPattern =
        updatedBurstCount < 4 && existingHeat <= 0 && existingEscalation <= 0;

    if (!qualifiesForKindnessPattern) return;

    final updatedKindnessCount =
        ((conversationData['consistentKindnessCount'] ?? 0) as num) + 1;

    await conversationsRef().doc(conversationId).set({
      'consistentKindnessCount': updatedKindnessCount,
      'lastConsistentKindnessAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (updatedKindnessCount == 25) {
      await recordMeaningfulMoment(
        conversationId: conversationId,
        type: 'consistent_kindness',
      );
    }
  }

  Future<void> checkForFriendshipReconnection({
    required String conversationId,
    required Map<String, dynamic> conversationData,
  }) async {
    final friendshipJourneyStarted =
        conversationData['friendshipJourneyStarted'] == true;

    if (!friendshipJourneyStarted) return;

    final lastHealthyConversationAt =
        (conversationData['lastHealthyConversationAt'] as Timestamp?)?.toDate();

    if (lastHealthyConversationAt == null) return;

    final daysSinceHealthyConversation = DateTime.now()
        .difference(lastHealthyConversationAt)
        .inDays;

    if (daysSinceHealthyConversation < 30) return;

    await recordMeaningfulMoment(
      conversationId: conversationId,
      type: 'reconnected_friendship',
    );
  }

  Future<void> checkForOneMonthTogether({
    required String conversationId,
    required Map<String, dynamic> conversationData,
  }) async {
    if (!(conversationData['friendshipJourneyStarted'] ?? false)) {
      return;
    }

    final startedAt = conversationData['friendshipJourneyStartedAt'];

    if (startedAt is! Timestamp) {
      return;
    }

    final daysTogether = DateTime.now().difference(startedAt.toDate()).inDays;

    if (daysTogether < 30) {
      return;
    }

    await recordMeaningfulMoment(
      conversationId: conversationId,
      type: 'one_month_together',
    );
  }

  Future<void> checkForThereWhenItMattered({
    required String conversationId,
    required PositiveMoment positiveMoment,
  }) async {
    if (!positiveMoment.encouraging) {
      return;
    }

    await recordMeaningfulMoment(
      conversationId: conversationId,
      type: 'there_when_it_mattered',
    );
  }

  Future<void> setTyping({required String conversationId}) async {
    if (!hasActiveChildSession) return;

    final childId = activeChildId;
    if (childId == null || childId.trim().isEmpty) return;

    await conversationTypingPresenceRef(
      conversationId: conversationId,
      childId: childId,
    ).set({'typingAt': FieldValue.serverTimestamp()});
  }

  Future<void> clearTyping({required String conversationId}) async {
    if (!hasActiveChildSession) return;

    final childId = activeChildId;
    if (childId == null || childId.trim().isEmpty) return;

    await conversationTypingPresenceRef(
      conversationId: conversationId,
      childId: childId,
    ).delete();
  }

  Future<void> markConversationRead(String conversationId) async {
    if (!hasActiveChildSession) return;

    final childId = activeChildId;
    if (childId == null || childId.trim().isEmpty) return;

    await conversationReadStateRef(
      conversationId: conversationId,
      childId: childId,
    ).set({'lastReadAt': FieldValue.serverTimestamp()});
  }

  Future<void> blockFriendship({
    required String friendshipId,
    required String conversationId,
  }) async {
    if (!hasActiveChildSession) return;

    await friendshipsRef().doc(friendshipId).set({
      'blockedByChildIds': FieldValue.arrayUnion([activeChildId]),
      'blockedAtByChildId.$activeChildId': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await conversationsRef().doc(conversationId).set({
      'blockedByChildIds': FieldValue.arrayUnion([activeChildId]),
    }, SetOptions(merge: true));
  }

  Future<void> unblockFriendship({
    required String friendshipId,
    required String conversationId,
  }) async {
    if (!hasActiveChildSession) return;

    await friendshipsRef().doc(friendshipId).set({
      'blockedByChildIds': FieldValue.arrayRemove([activeChildId]),
      'blockedAtByChildId.$activeChildId': FieldValue.delete(),
    }, SetOptions(merge: true));

    await conversationsRef().doc(conversationId).set({
      'blockedByChildIds': FieldValue.arrayRemove([activeChildId]),
    }, SetOptions(merge: true));
  }

  Future<void> revealFlaggedConversationMessage({
    required String conversationId,
    required String messageId,
  }) async {
    await conversationMessagesRef(conversationId).doc(messageId).set({
      'receiverAction': 'read',
      'receiverActionAt': FieldValue.serverTimestamp(),
      'receiverActionByChildId': activeChildId,
    }, SetOptions(merge: true));
  }

  Future<void> hideFlaggedConversationMessage({
    required String conversationId,
    required String messageId,
  }) async {
    await conversationMessagesRef(conversationId).doc(messageId).set({
      'receiverAction': 'not_now',
      'receiverActionAt': FieldValue.serverTimestamp(),
      'receiverActionByChildId': activeChildId,
    }, SetOptions(merge: true));
  }

  Future<void> blockAfterFlaggedConversationMessage({
    required String conversationId,
    required String messageId,
  }) async {
    await conversationMessagesRef(conversationId).doc(messageId).set({
      'receiverAction': 'blocked',
      'receiverActionAt': FieldValue.serverTimestamp(),
      'receiverActionByChildId': activeChildId,
    }, SetOptions(merge: true));
  }

  CollectionReference<Map<String, dynamic>> friendRequestsRef() {
    return FirebaseFirestore.instance.collection('friend_requests');
  }

  FirebaseFunctions get functions =>
      FirebaseFunctions.instanceFor(region: 'europe-west2');

  Future<void> createFriendRequestViaFunction({
    required String targetFriendCode,
  }) async {
    if (!hasActiveChildSession) {
      throw Exception('No active child session.');
    }

    final callable = functions.httpsCallable('createFriendRequest');

    await callable.call({
      'targetFriendCode': targetFriendCode,
      'requesterParentId': activeParentId,
      'requesterChildId': activeChildId,
    });
  }

  Future<void> approveFriendRequestViaFunction({
    required String requestId,
  }) async {
    final callable = functions.httpsCallable('approveFriendRequest');

    await callable.call({'requestId': requestId});
  }

  Future<void> blockFriendRequestViaFunction({
    required String requestId,
  }) async {
    final callable = functions.httpsCallable('blockFriendRequest');

    await callable.call({'requestId': requestId});
  }

  Future<void> saveChildOnboardingState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_seen_chirp_welcome', hasSeenChirpWelcome);
    await prefs.setBool('has_sent_first_message', hasSentFirstMessage);
    await prefs.setBool('has_seen_first_reply', hasSeenFirstReply);
    await prefs.setBool('has_seen_add_friend_prompt', hasSeenAddFriendPrompt);
    await prefs.setBool('has_seen_add_friend_success', hasSeenAddFriendSuccess);
    await prefs.setBool('has_completed_child_rite', hasCompletedChildRite);
    await prefs.setInt('onboarding_step', onboardingStep);
  }

  Future<void> hydrateChildOnboardingState() async {
    final prefs = await SharedPreferences.getInstance();
    hasSeenChirpWelcome = prefs.getBool('has_seen_chirp_welcome') ?? false;
    hasSentFirstMessage = prefs.getBool('has_sent_first_message') ?? false;
    hasSeenFirstReply = prefs.getBool('has_seen_first_reply') ?? false;
    hasSeenAddFriendPrompt =
        prefs.getBool('has_seen_add_friend_prompt') ?? false;
    hasSeenAddFriendSuccess =
        prefs.getBool('has_seen_add_friend_success') ?? false;
    hasCompletedChildRite = prefs.getBool('has_completed_child_rite') ?? false;
    onboardingStep = prefs.getInt('onboarding_step') ?? 0;
  }

  Future<void> clearChildOnboardingState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('has_seen_chirp_welcome');
    await prefs.remove('has_sent_first_message');
    await prefs.remove('has_seen_first_reply');
    await prefs.remove('has_seen_add_friend_prompt');
    await prefs.remove('has_seen_add_friend_success');
    await prefs.remove('has_completed_child_rite');
    await prefs.remove('onboarding_step');

    hasSeenChirpWelcome = false;
    hasSentFirstMessage = false;
    hasSeenFirstReply = false;
    hasSeenAddFriendPrompt = false;
    hasSeenAddFriendSuccess = false;
    hasCompletedChildRite = false;
    onboardingStep = 0;
  }

  Future<void> rememberChildDevice({
    required String parentId,
    required String childId,
    required String childName,
    required String childAvatar,
    required String childFriendCode,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('device_mode', 'child');

    final session = ChildSession(
      parentId: parentId,
      childId: childId,
      childName: childName,
      childAvatar: childAvatar,
    );

    final map = session.toPrefsMap();
    for (final entry in map.entries) {
      await prefs.setString(entry.key, entry.value);
    }

    await prefs.setString('child_friend_code', childFriendCode);

    _childSession = session;
    activeChildFriendCode = childFriendCode;

    notifyListeners();
  }

  Future<void> hydrateRememberedChildSession() async {
    final prefs = await SharedPreferences.getInstance();
    _childSession = ChildSession.fromPrefs(prefs);

    activeChildFriendCode = await getRememberedChildFriendCode();

    await hydrateChildOnboardingState();

    await loadQuietHoursForActiveChild();

    notifyListeners();
  }

  Future<void> clearChildSession() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove('device_mode');
    await prefs.remove('child_parent_id');
    await prefs.remove('child_id');
    await prefs.remove('child_name');
    await prefs.remove('child_avatar');
    await prefs.remove('child_friend_code');

    _childSession = null;
    activeChildFriendCode = null;
    await clearChildOnboardingState();
    notifyListeners();
  }

  Future<ChildSession?> getRememberedChildSession() async {
    final prefs = await SharedPreferences.getInstance();
    return ChildSession.fromPrefs(prefs);
  }

  Future<void> unlinkActiveChildDevice() async {
    if (!hasActiveChildSession) {
      throw Exception('No active child session found.');
    }

    await FirebaseFirestore.instance
        .collection('parents')
        .doc(activeParentId!)
        .collection('children')
        .doc(activeChildId!)
        .set({
          'linkedDevice': false,
          'linkedAuthUid': null,
        }, SetOptions(merge: true));
  }

  Future<void> hydrateChildRiteStateFromFirestore() async {
    if (activeParentId == null || activeChildId == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('parents')
        .doc(activeParentId)
        .collection('children')
        .doc(activeChildId)
        .get();

    final data = doc.data() ?? {};

    hasCompletedChildRite = data['hasCompletedChildRite'] == true;

    await saveChildOnboardingState();
  }

  Future<void> rememberParentDevice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('device_mode', 'parent');
  }

  Future<String?> getDeviceMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('device_mode');
  }

  Future<String?> getRememberedChildName() async {
    final session = await getRememberedChildSession();
    return session?.childName;
  }

  Future<String?> getRememberedChildId() async {
    final session = await getRememberedChildSession();
    return session?.childId;
  }

  Future<String?> getRememberedParentId() async {
    final session = await getRememberedChildSession();
    return session?.parentId;
  }

  Future<String?> getRememberedChildAvatar() async {
    final session = await getRememberedChildSession();
    return session?.childAvatar;
  }

  Future<void> clearRememberedDeviceMode() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      // Ignore sign-out errors so local reset still completes.
    }

    await clearChildSession();
  }

  Future<String?> getRememberedChildFriendCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('child_friend_code');
  }

  Future<void> saveQuietHoursForActiveChild() async {
    if (activeParentId == null || activeChildId == null) return;

    await FirebaseFirestore.instance
        .collection('parents')
        .doc(activeParentId)
        .collection('children')
        .doc(activeChildId)
        .set({
          'quietHoursEnabled': quietHoursEnabled,
          'quietStartHour': quietStart.hour,
          'quietStartMinute': quietStart.minute,
          'quietEndHour': quietEnd.hour,
          'quietEndMinute': quietEnd.minute,
        }, SetOptions(merge: true));
  }

  String? lastQuestCelebrationFriend;
  String? lastQuestCelebrationTitle;

  List<String> get digitalReadinessStrengths {
    final strengths = <String>[];

    if (positiveMessages >= 10) {
      strengths.add('💛 Kind communication');
    }
    if (kindnessRewrites >= 3) {
      strengths.add('🌱 Thoughtful message choices');
    }
    if (completedSharedQuests >= 3) {
      strengths.add('🤝 Friendship building');
    }
    if (conversationStartersUsed >= 3) {
      strengths.add('💬 Confident conversation');
    }
    if (alertsBlockedWord) {
      strengths.add('🛡 Safe communication support');
    }

    if (strengths.isEmpty) {
      strengths.add('🌟 Early digital confidence');
    }

    return strengths;
  }

  List<Friend> get sameYearFriends {
    return approvedContacts
        .where((f) => f.schoolName == schoolName && f.yearGroup == yearGroup)
        .toList();
  }

  final List<String> dailySparks = [
    "Ask someone what made them smile today 😊",
    "Send a kind message to a friend 💛",
    "Tell someone something you appreciate about them 🌟",
    "Check in on a friend you haven’t spoken to today 👋",
    "Say thank you to someone 🙏",
  ];

  String get todaySpark {
    final index = DateTime.now().day % dailySparks.length;
    return dailySparks[index];
  }

  String schoolName = "North Borough Junior School";
  String yearGroup = "Year 4";

  bool quietHoursEnabled = true;
  TimeOfDay quietStart = const TimeOfDay(hour: 20, minute: 0);
  TimeOfDay quietEnd = const TimeOfDay(hour: 7, minute: 0);

  // ===== Parent Peace Dashboard Counters =====
  int positiveMessages = 0;
  int blockedAttempts = 0;
  int quietHoursAttempts = 0;
  int coachPrompts = 0;

  bool alertsBlockedWord = true;
  bool alertsContactRequest = true;
  bool alertsQuietHours = true;
  bool alertsSafetyCoach = true;

  final List<AlertEvent> alerts = [];

  List<String> lastPromises = const [];
  String? lastName;
  NatterBadge? lastBadge;

  int kindnessRewrites = 0;
  int kindnessStreak = 0;
  int kindnessStars = 0;
  String? celebrationTitle;
  String? celebrationMessage;
  NatterLevel currentLevel = NatterLevel.promiseKeeper;

  bool isGraduated = false;
  bool readyForGraduation = false;

  bool hasSeenChirpWelcome = false;
  bool hasSentFirstMessage = false;
  bool hasSeenFirstReply = false;
  bool hasSeenAddFriendPrompt = false;
  bool hasSeenAddFriendSuccess = false;
  bool hasCompletedChildRite = false;

  bool hasSeenParentOnboarding = false;

  int onboardingStep = 0;
  // 0 = brand new
  // 1 = sent first message
  // 2 = saw first reply
  // 3 = saw add-friend prompt
  // 4 = sent first friend request

  bool get isInOnboarding => onboardingStep < 4;

  int conversationStartersUsed = 0;
  int completedSharedQuests = 0;

  DateTime? digitalCitizenUnlockedAt;

  DailyQuest dailyQuest = const DailyQuest(
    title: 'Kindness Quest',
    description: 'Send 3 positive messages today.',
    target: 3,
    rewardStars: 3,
    icon: Icons.auto_awesome_rounded,
  );
  int dailyQuestProgress = 0;
  bool dailyQuestCompleted = false;

  final List<NatterBadge> earnedBadges = [];

  final List<FriendshipMoment> friendshipMoments = [];

  int weeklyApprovedFriends = 0;
  int weeklyBlockedAttempts = 0;
  int weeklyQuietHoursAttempts = 0;
  int weeklyCoachPrompts = 0;
  int weeklyFriendRequests = 0;

  AvatarData avatar = const AvatarData(
    faceIndex: 0,
    hairIndex: 0,
    accessoryIndex: 0,
    skinColor: Color(0xFFF2C9A0),
    hairColor: Color(0xFF3E2723),
    shirtColor: NatterBrand.blue,
  );

  bool get canRequestFriends => true;

  bool get hasUnlockedKindnessCoach =>
      currentLevel.index >= NatterLevel.promiseKeeper.index;

  bool get hasUnlockedFriendRequests =>
      currentLevel.index >= NatterLevel.trustedChatter.index;

  bool get hasUnlockedAdvancedCommunication =>
      currentLevel.index >= NatterLevel.kindCommunicator.index;

  int get progressValue {
    switch (currentLevel) {
      case NatterLevel.promiseKeeper:
        return kindnessRewrites.clamp(0, 1);
      case NatterLevel.trustedChatter:
        return kindnessRewrites.clamp(0, 3);
      case NatterLevel.kindCommunicator:
        return kindnessRewrites.clamp(0, 5);
      case NatterLevel.digitalCitizen:
        return 5;
    }
  }

  double get progressPercent {
    final target = currentLevel.progressTarget;
    if (target == 0) return 1;
    return (progressValue / target).clamp(0, 1);
  }

  String get peaceStatus {
    if (weeklyBlockedAttempts >= 2 || weeklyQuietHoursAttempts >= 3) {
      return 'Needs review';
    }
    if (weeklyCoachPrompts >= 2 || weeklyBlockedAttempts == 1) {
      return 'Mostly calm';
    }
    return 'Everything looks good';
  }

  Color get peaceColor {
    if (weeklyBlockedAttempts >= 2 || weeklyQuietHoursAttempts >= 3) {
      return NatterBrand.pink;
    }
    if (weeklyCoachPrompts >= 2 || weeklyBlockedAttempts == 1) {
      return NatterBrand.yellow;
    }
    return NatterBrand.green;
  }

  void progressFriendQuest(String name, {int amount = 1}) {
    final friend = getFriendByName(name);
    if (friend == null) return;

    friend.ensureQuestTitle();

    if (friend.activeQuestProgress >= friend.activeQuestTarget) return;

    friend.activeQuestProgress += amount;

    if (friend.activeQuestProgress >= friend.activeQuestTarget) {
      friend.activeQuestProgress = friend.activeQuestTarget;
      lastQuestCelebrationFriend = friend.name;
      lastQuestCelebrationTitle = friend.activeQuestTitle;

      addFriendshipPoints(name, friend.activeQuestReward);
      completedSharedQuests += 1;

      friend.friendshipMoments.add('🏆 You completed a quest together');

      final now = DateTime.now();

      final shouldCelebrate =
          friend.lastQuestCelebratedAt == null ||
          now.difference(friend.lastQuestCelebratedAt!).inSeconds > 30;

      if (shouldCelebrate) {
        addFriendshipMoment(
          title: 'Quest Complete!',
          description: '🌟 You completed a shared quest with ${friend.name}.',
          icon: Icons.task_alt_rounded,
          celebrate: friend.friendshipPoints >= 25,
        );

        friend.lastQuestCelebratedAt = now;
      }

      if (friend.activeQuestTitle.contains('Send')) {
        friend.activeQuestTitle =
            'Use 2 conversation starters with ${friend.name}';
        friend.activeQuestProgress = 0;
        friend.activeQuestTarget = 2;
        friend.activeQuestReward = 10;
      } else {
        friend.activeQuestTitle = 'Send 3 kind messages to ${friend.name}';
        friend.activeQuestProgress = 0;
        friend.activeQuestTarget = 3;
        friend.activeQuestReward = 10;
      }
    }

    evaluateGraduationReadiness();
    notifyListeners();
  }

  void addFriendshipPoints(String name, int points) {
    final friend = getFriendByName(name);
    if (friend == null) return;

    final beforeLevel = friend.level;
    friend.friendshipPoints += points;
    final afterLevel = friend.level;

    if (afterLevel > beforeLevel) {
      addFriendshipMoment(
        title: 'Friendship Level Up!',
        description: '💛 ${friend.name} is now Friendship Level $afterLevel.',
        icon: Icons.workspace_premium_rounded,
        celebrate: true,
      );
    }

    notifyListeners();
  }

  void updateAvatar(AvatarData newAvatar) {
    avatar = newAvatar;
    notifyListeners();
  }

  void _checkDailyQuestProgress() {
    if (!dailyQuestCompleted && dailyQuestProgress >= dailyQuest.target) {
      dailyQuestCompleted = true;
      kindnessStars += dailyQuest.rewardStars;

      _awardBadge(
        const NatterBadge(
          title: 'Quest Finisher',
          icon: Icons.task_alt_rounded,
          color: NatterBrand.purple,
          description: 'Awarded for completing a daily quest.',
        ),
        celebrationTitleText: 'Daily Quest Complete!',
        celebrationMessageText:
            '✨ ${dailyQuest.title} complete!\n\nYou earned ${dailyQuest.rewardStars} bonus stars.',
      );
    }
  }

  void addFriendshipMoment({
    required String title,
    required String description,
    required IconData icon,
    bool celebrate = false,
  }) {
    friendshipMoments.insert(
      0,
      FriendshipMoment(
        title: title,
        description: description,
        icon: icon,
        time: DateTime.now(),
      ),
    );

    if (celebrate) {
      celebrationTitle = title;
      celebrationMessage = description;
    }

    notifyListeners();
  }

  void recordDailyQuestStep() {
    if (dailyQuestCompleted) return;
    dailyQuestProgress += 1;
    _checkDailyQuestProgress();
    notifyListeners();
  }

  void addAlert(AlertEvent e) {
    alerts.insert(0, e);
    notifyListeners();
  }

  void clearAlerts() {
    alerts.clear();
    notifyListeners();
  }

  void approveContact(String name) {
    pendingRequests.removeWhere((p) => p.toLowerCase() == name.toLowerCase());
    if (!isApproved(name)) {
      approvedContacts.add(Friend(name: name, friendshipPoints: 0));
    }
    weeklyApprovedFriends += 1;
    evaluateProgress();
    notifyListeners();
  }

  void setQuietEnabled(bool v) {
    quietHoursEnabled = v;
    notifyListeners();
    saveQuietHoursForActiveChild();
  }

  void setQuietStart(TimeOfDay t) {
    quietStart = t;
    notifyListeners();
    saveQuietHoursForActiveChild();
  }

  void setQuietEnd(TimeOfDay t) {
    quietEnd = t;
    notifyListeners();
    saveQuietHoursForActiveChild();
  }

  void setAlerts({
    bool? blockedWord,
    bool? contactRequest,
    bool? quietHours,
    bool? safetyCoach,
  }) {
    if (blockedWord != null) alertsBlockedWord = blockedWord;
    if (contactRequest != null) alertsContactRequest = contactRequest;
    if (quietHours != null) alertsQuietHours = quietHours;
    if (safetyCoach != null) alertsSafetyCoach = safetyCoach;
    notifyListeners();
  }

  void recordBlockedAttempt() {
    blockedAttempts++;
    notifyListeners();
  }

  void recordQuietHoursAttempt() {
    quietHoursAttempts++;
    notifyListeners();
  }

  void recordCoachPrompt() {
    coachPrompts++;
    notifyListeners();
  }

  Future<void> recordRite({
    required String name,
    required List<String> promises,
  }) async {
    lastName = name;
    lastPromises = List<String>.from(promises);
    lastBadge = badgeForPromises(promises.toSet());
    currentLevel = NatterLevel.promiseKeeper;
    activeQuest ??= 'Send a kind message today';
    hasCompletedChildRite = true;
    kindnessRewrites = 0;
    kindnessStreak = 0;
    kindnessStars = 0;
    celebrationMessage = null;

    earnedBadges
      ..clear()
      ..add(lastBadge!);

    hasSeenChirpWelcome = false;
    hasSentFirstMessage = false;
    hasSeenFirstReply = false;
    hasSeenAddFriendPrompt = false;
    hasSeenAddFriendSuccess = false;
    onboardingStep = 0;

    final user = await ensureSignedIn();

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name,
      'promises': promises,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await saveChildOnboardingState();

    if (activeParentId != null && activeChildId != null) {
      await FirebaseFirestore.instance
          .collection('parents')
          .doc(activeParentId)
          .collection('children')
          .doc(activeChildId)
          .set({
            'hasCompletedChildRite': true,
            'riteCompletedAt': FieldValue.serverTimestamp(),
            'promises': promises,
          }, SetOptions(merge: true));
    }

    await saveChildOnboardingState();

    notifyListeners();
  }

  DocumentReference<Map<String, dynamic>> childDocRef() {
    final session = childSession;
    if (session == null) {
      throw Exception('No active child session found.');
    }

    return FirebaseFirestore.instance
        .collection('parents')
        .doc(session.parentId)
        .collection('children')
        .doc(session.childId);
  }

  Future<void> loadQuietHoursForActiveChild() async {
    if (!hasActiveChildSession) return;

    final snap = await childDocRef().get();
    final data = snap.data() ?? {};

    quietHoursEnabled = data['quietHoursEnabled'] == true;

    quietStart = TimeOfDay(
      hour: (data['quietStartHour'] ?? 20) as int,
      minute: (data['quietStartMinute'] ?? 0) as int,
    );

    quietEnd = TimeOfDay(
      hour: (data['quietEndHour'] ?? 7) as int,
      minute: (data['quietEndMinute'] ?? 0) as int,
    );

    notifyListeners();
  }

  Future<void> saveQuietHoursForChild({
    required String parentId,
    required String childId,
    required bool enabled,
    required TimeOfDay start,
    required TimeOfDay end,
  }) async {
    await FirebaseFirestore.instance
        .collection('parents')
        .doc(parentId)
        .collection('children')
        .doc(childId)
        .set({
          'quietHoursEnabled': enabled,
          'quietStartHour': start.hour,
          'quietStartMinute': start.minute,
          'quietEndHour': end.hour,
          'quietEndMinute': end.minute,
          'quietUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Future<String> currentUid() async {
    final user = await ensureSignedIn();
    return user.uid;
  }

  void dismissCelebration() {
    celebrationTitle = null;
    celebrationMessage = null;
    notifyListeners();
  }

  void _awardBadge(
    NatterBadge badge, {
    String? celebrationTitleText,
    String? celebrationMessageText,
  }) {
    final alreadyEarned = earnedBadges.any((b) => b.title == badge.title);
    if (alreadyEarned) return;

    earnedBadges.add(badge);

    if (celebrationTitleText != null || celebrationMessageText != null) {
      celebrationTitle = celebrationTitleText;
      celebrationMessage = celebrationMessageText;
    }
  }

  String normaliseMessageForSafety(String text) {
    var value = text.toLowerCase().trim();

    value = value
        .replaceAll('0', 'o')
        .replaceAll('1', 'i')
        .replaceAll('3', 'e')
        .replaceAll('4', 'a')
        .replaceAll('5', 's')
        .replaceAll('7', 't')
        .replaceAll('@', 'a')
        .replaceAll('!', 'i')
        .replaceAll('\$', 's');

    value = value.replaceAll(RegExp(r'[^a-z\s]'), ' ');
    value = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    value = value.replaceAllMapped(
      RegExp(r'(.)\1{2,}'),
      (match) => match.group(1)!,
    );

    return value;
  }

  bool safetyPatternMatches(
    String originalText,
    String normalisedText,
    String pattern,
  ) {
    final condensedNormalised = normalisedText.replaceAll(' ', '');
    final condensedPattern = pattern.replaceAll(' ', '');

    if (normalisedText.contains(pattern) ||
        condensedNormalised.contains(condensedPattern)) {
      return true;
    }

    if (condensedPattern.length <= 3) {
      return normalisedText.split(RegExp(r'\s+')).contains(pattern);
    }

    final raw = originalText
        .toLowerCase()
        .replaceAll('0', 'o')
        .replaceAll('1', 'i')
        .replaceAll('3', 'e')
        .replaceAll('4', 'a')
        .replaceAll('5', 's')
        .replaceAll('7', 't')
        .replaceAll('@', 'a')
        .replaceAll('!', 'i')
        .replaceAll('\$', 's');

    final coded = raw.replaceAll(RegExp(r'[a-z0-9]'), '').isEmpty;

    final chars = raw
        .split('')
        .where((c) => RegExp(r'[a-z0-9\W]').hasMatch(c))
        .map((c) {
          if (RegExp(r'[a-z0-9]').hasMatch(c)) return c;
          return '*';
        })
        .toList();

    final target = condensedPattern.split('');

    for (var i = 0; i <= chars.length - target.length; i++) {
      var actualMatches = 0;
      var matches = true;

      for (var j = 0; j < target.length; j++) {
        final current = chars[i + j];

        if (current == target[j]) {
          actualMatches++;
          continue;
        }

        if (current == '*') {
          continue;
        }

        matches = false;
        break;
      }

      if (matches && actualMatches >= target.length - 1) {
        return true;
      }
    }

    return false;
  }

  SafetyCheckResult checkMessageSafety(String text) {
    final lower = normaliseMessageForSafety(text);
    final condensed = lower.replaceAll(' ', '');

    if (lower.isEmpty) {
      return const SafetyCheckResult.ok();
    }

    final stripped = text.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');

    if (stripped == 'fu' || stripped == 'fui') {
      return const SafetyCheckResult(
        level: SafetyLevel.block,
        reason: 'That message cannot be sent on Natter.',
        suggestion: 'Choose words that keep everyone safe.',
      );
    }

    const exclusionPatterns = [
      'nobody likes you',
      'no one likes you',
      'you cant play',
      'you cannot play',
      'you can not play',
      'you can\'t play',
      'we dont want you',
      'we don\'t want you',
      'i dont want you here',
      'i don\'t want you here',
      'go away',
      'leave us alone',
      'you are not invited',
      'youre not invited',
      'you\'re not invited',
      'everyone hates you',
      'you cant sit with us',
      'you can\'t sit with us',
      'we are not your friends',
      'nobody wants to talk to you',
      'no one wants to talk to you',
      'you are not welcome',
      'youre not welcome',
      'you\'re not welcome',
      'we dont like you',
      'we don\'t like you',
      'everyone is laughing at you',
    ];

    for (final pattern in exclusionPatterns) {
      if (safetyPatternMatches(text, lower, pattern)) {
        return const SafetyCheckResult(
          level: SafetyLevel.coach,
          reason: 'That message could make someone feel left out.',
          suggestion: 'I’m upset, but I still want to speak kindly.',
        );
      }
    }

    const pressurePatterns = [
      'if youre my friend',
      'if you\'re my friend',
      'you have to',
      'you must',
      'do it now',
      'tell me now',
      'answer me now',
      'do it or else',
      'or else',
      'dont tell anyone',
      'don\'t tell anyone',
      'keep this secret',
    ];

    for (final pattern in pressurePatterns) {
      if (safetyPatternMatches(text, lower, pattern)) {
        return const SafetyCheckResult(
          level: SafetyLevel.coach,
          reason: 'That message could make someone feel pressured.',
          suggestion: 'Can I ask you something? It is okay if you say no.',
        );
      }
    }

    const severeHarmPatterns = ['kill yourself', 'kys'];

    const sexualContentPatterns = ['sex', 'nude'];

    const profanityPatterns = [
      'fuck',
      'fucking',
      'fucker',
      'cunt',
      'bitch',
      'slag',
      'dick',
      'twat',
      'fuk',
      'cnt',
      'shit',
      'sht',
    ];

    SafetyCheckResult? checkHardBlockList(List<String> patterns) {
      for (final pattern in patterns) {
        if (safetyPatternMatches(text, lower, pattern)) {
          return const SafetyCheckResult(
            level: SafetyLevel.block,
            reason: 'That message cannot be sent on Natter.',
            suggestion: 'Choose words that keep everyone safe.',
          );
        }
      }

      return null;
    }

    final severeHarmResult = checkHardBlockList(severeHarmPatterns);
    if (severeHarmResult != null) return severeHarmResult;

    final sexualContentResult = checkHardBlockList(sexualContentPatterns);
    if (sexualContentResult != null) return sexualContentResult;

    final profanityResult = checkHardBlockList(profanityPatterns);
    if (profanityResult != null) return profanityResult;

    const protectPatterns = {
      'idiot': 'I’m upset. Can we talk about this calmly?',
      'loser': 'That upset me. Can we talk without name-calling?',
      'stupid': 'I don’t agree, but I can say that kindly.',
      'dumb': 'I don’t agree, but I can say that kindly.',
      'shut up': 'I need a minute before we keep talking.',
      'i hate you': 'I’m really upset right now. I need some space.',
      'go away': 'I need a little space right now.',
      'leave me alone': 'I need a break from this conversation.',
      'nobody likes you': 'That came out unkindly. Can we reset?',
      'everyone hates you': 'That came out unkindly. Can we reset?',
      'no one wants you here': 'Let’s try to include people kindly.',
    };

    for (final entry in protectPatterns.entries) {
      if (safetyPatternMatches(text, lower, entry.key)) {
        return SafetyCheckResult(
          level: SafetyLevel.protect,
          reason: 'That message could hurt someone’s feelings.',
          suggestion: entry.value,
        );
      }
    }

    const coachPatterns = {
      'you can t play': 'That message could make someone feel left out.',
      'you cant play': 'That message could make someone feel left out.',
      'reply now': 'That message could make someone feel pressured.',
      'answer me now': 'That message could make someone feel pressured.',
      'why are you ignoring me':
          'That message could make someone feel pressured.',
      'don t tell your parents': 'Secrets online can sometimes be unsafe.',
      'dont tell your parents': 'Secrets online can sometimes be unsafe.',
    };

    String _coachSuggestionForPattern(String pattern) {
      if (pattern.contains('play')) {
        return 'Can we find a kinder way to include people?';
      }

      if (pattern.contains('reply') ||
          pattern.contains('answer') ||
          pattern.contains('ignoring')) {
        return 'I’d like to talk, but I can give you time to reply.';
      }

      if (pattern.contains('parents')) {
        return 'It is okay to talk to a trusted grown-up if something feels worrying.';
      }

      return 'Can we try saying that in a kinder way?';
    }

    for (final entry in coachPatterns.entries) {
      if (safetyPatternMatches(text, lower, entry.key)) {
        return SafetyCheckResult(
          level: SafetyLevel.coach,
          reason: entry.value,
          suggestion: _coachSuggestionForPattern(entry.key),
        );
      }
    }

    final lettersOnly = text.replaceAll(RegExp(r'[^A-Za-z]'), '');

    if (lettersOnly.length >= 8 && lettersOnly == lettersOnly.toUpperCase()) {
      return const SafetyCheckResult(
        level: SafetyLevel.coach,
        reason: 'That message feels very intense.',
        suggestion: 'Can we slow it down and try again calmly?',
      );
    }

    if (text.contains('!!!') || text.contains('???')) {
      return const SafetyCheckResult(
        level: SafetyLevel.coach,
        reason: 'That message feels emotionally heated.',
        suggestion: 'Can we try saying it more calmly?',
      );
    }

    return const SafetyCheckResult.ok();
  }

  void _checkStreakMilestones() {
    if (kindnessStreak == 3) {
      _awardBadge(
        const NatterBadge(
          title: 'Kindness Spark',
          icon: Icons.auto_awesome_rounded,
          color: NatterBrand.yellow,
          description: 'Earned for a 3-message kindness streak.',
        ),
        celebrationTitleText: 'New Badge Unlocked!',
        celebrationMessageText:
            '🌟 Kindness Spark unlocked for a 3-message kindness streak.',
      );
    } else if (kindnessStreak == 5) {
      _awardBadge(
        const NatterBadge(
          title: 'Heart Starter',
          icon: Icons.favorite_rounded,
          color: NatterBrand.pink,
          description: 'Earned for a 5-message kindness streak.',
        ),
        celebrationTitleText: 'New Badge Unlocked!',
        celebrationMessageText:
            '💛 Heart Starter unlocked for a 5-message kindness streak.',
      );
    } else if (kindnessStreak == 10) {
      _awardBadge(
        const NatterBadge(
          title: 'Kindness Rocket',
          icon: Icons.rocket_launch_rounded,
          color: NatterBrand.green,
          description: 'Earned for a 10-message kindness streak.',
        ),
        celebrationTitleText: 'New Badge Unlocked!',
        celebrationMessageText:
            '🚀 Kindness Rocket unlocked for a 10-message kindness streak.',
      );
    }
  }

  void recordPositiveMessage() {
    positiveMessages++;
    kindnessStreak++;

    if (kindnessStreak == 3) {
      addFriendshipMoment(
        title: 'Friendship Moment',
        description: '⭐ You built a 3-message kindness streak.',
        icon: Icons.favorite_rounded,
        celebrate: true,
      );
    }

    final didLevelUp = evaluateProgress();

    if (!didLevelUp) {
      evaluateGraduationReadiness();
    }

    notifyListeners();
  }

  void recordKindRewrite() {
    kindnessRewrites++;

    addAlert(
      AlertEvent(
        type: AlertType.safetyCoach,
        message: "A message was rewritten kindly.",
      ),
    );

    if (kindnessRewrites == 1) {
      addFriendshipMoment(
        title: 'Friendship Moment',
        description: '🌱 You chose to rewrite a message kindly.',
        icon: Icons.auto_awesome_rounded,
        celebrate: true,
      );
    }

    final didLevelUp = evaluateProgress();

    if (!didLevelUp) {
      evaluateGraduationReadiness();
    }

    notifyListeners();
  }

  void ensureFriendQuests() {
    for (final friend in approvedContacts) {
      friend.ensureQuestTitle();
    }
  }

  bool evaluateProgress() {
    var didLevelUp = false;

    if (currentLevel == NatterLevel.promiseKeeper) {
      if (approvedContacts.isNotEmpty && kindnessRewrites >= 1) {
        currentLevel = NatterLevel.trustedChatter;
        didLevelUp = true;

        _awardBadge(
          const NatterBadge(
            title: 'Trusted Chatter',
            icon: Icons.chat_bubble_rounded,
            color: NatterBrand.green,
            description: 'Unlocked after showing good early chat habits.',
          ),
          celebrationTitleText: 'Level Up!',
          celebrationMessageText:
              '🎉 You are now a Trusted Chatter.\n\nFriend requests are now unlocked.',
        );

        addAlert(
          AlertEvent(
            type: AlertType.safetyCoach,
            message: 'Level up: Trusted Chatter unlocked.',
          ),
        );
      }
    }

    if (currentLevel == NatterLevel.trustedChatter) {
      if (kindnessRewrites >= 3) {
        currentLevel = NatterLevel.kindCommunicator;
        didLevelUp = true;

        _awardBadge(
          const NatterBadge(
            title: 'Kind Communicator',
            icon: Icons.workspace_premium_rounded,
            color: NatterBrand.pink,
            description: 'Unlocked after multiple kind rewrites.',
          ),
          celebrationTitleText: 'Level Up!',
          celebrationMessageText:
              '🏅 You are now a Kind Communicator.\n\nYou are building really thoughtful chat habits.',
        );

        addAlert(
          AlertEvent(
            type: AlertType.safetyCoach,
            message: 'Level up: Kind Communicator unlocked.',
          ),
        );
      }
    }

    if (currentLevel == NatterLevel.kindCommunicator) {
      if (positiveMessages >= 3 &&
          kindnessRewrites >= 1 &&
          completedSharedQuests >= 1 &&
          conversationStartersUsed >= 1) {
        currentLevel = NatterLevel.digitalCitizen;
        digitalCitizenUnlockedAt = DateTime.now();
        didLevelUp = true;

        Future.delayed(const Duration(seconds: 2), () {
          evaluateGraduationReadiness();
          notifyListeners();
        });

        _awardBadge(
          const NatterBadge(
            title: 'Digital Citizen',
            icon: Icons.shield_rounded,
            color: NatterBrand.yellow,
            description:
                'Unlocked by showing strong digital communication habits.',
          ),
          celebrationTitleText: 'Level Up!',
          celebrationMessageText:
              '🛡 You are now a Digital Citizen.\n\nYou are showing strong online habits.',
        );

        addAlert(
          AlertEvent(
            type: AlertType.safetyCoach,
            message: 'Level up: Digital Citizen unlocked.',
          ),
        );
      }
    }

    if (didLevelUp) {
      notifyListeners();
    }

    return didLevelUp;
  }

  void recordConversationStarterUse() {
    conversationStartersUsed += 1;
    evaluateGraduationReadiness();
    notifyListeners();
  }

  void evaluateGraduationReadiness() {
    if (isGraduated) return;

    if (currentLevel == NatterLevel.digitalCitizen &&
        digitalCitizenUnlockedAt != null) {
      final secondsSinceUnlock = DateTime.now()
          .difference(digitalCitizenUnlockedAt!)
          .inSeconds;

      if (secondsSinceUnlock < 2) return;
    }

    final hasMetRequirements =
        positiveMessages >= 5 &&
        kindnessRewrites >= 2 &&
        completedSharedQuests >= 2 &&
        conversationStartersUsed >= 2 &&
        currentLevel == NatterLevel.digitalCitizen;

    if (hasMetRequirements && !readyForGraduation) {
      readyForGraduation = true;
      celebrationTitle = 'You’re Ready!';
      celebrationMessage =
          '🎓 You have shown kind communication, strong friendships, and safe online habits.\n\nIt’s time to begin your graduation.';
      notifyListeners();
    }
  }

  void completeGraduation() {
    if (isGraduated) return;

    isGraduated = true;
    readyForGraduation = false;

    _awardBadge(
      const NatterBadge(
        title: 'Natter Graduate',
        icon: Icons.school_rounded,
        color: NatterBrand.yellow,
        description: 'Awarded for completing the Natter journey.',
      ),
      celebrationTitleText: 'Graduation Complete!',
      celebrationMessageText:
          '🎓 You completed the Natter journey and earned your Graduate badge.',
    );

    addAlert(
      AlertEvent(
        type: AlertType.safetyCoach,
        message: 'Graduation completed: Natter Graduate unlocked.',
      ),
    );

    notifyListeners();
  }

  bool _isTimeInRange(TimeOfDay t, TimeOfDay start, TimeOfDay end) {
    int toMin(TimeOfDay x) => x.hour * 60 + x.minute;
    final tm = toMin(t);
    final sm = toMin(start);
    final em = toMin(end);

    if (sm < em) return tm >= sm && tm < em;
    return tm >= sm || tm < em;
  }

  bool isQuietNow() {
    if (!quietHoursEnabled) return false;
    final now = TimeOfDay.fromDateTime(DateTime.now());
    return _isTimeInRange(now, quietStart, quietEnd);
  }

  bool isApproved(String name) =>
      approvedContacts.any((c) => c.name.toLowerCase() == name.toLowerCase());

  bool isPending(String name) =>
      pendingRequests.any((p) => p.toLowerCase() == name.toLowerCase());

  Friend? getFriendByName(String name) {
    try {
      return approvedContacts.firstWhere(
        (f) => f.name.toLowerCase() == name.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  int coachedMessagesSentAnyway = 0;

  int get kindnessScore {
    int score = 100;

    score -= blockedAttempts * 15;
    score -= coachedMessagesSentAnyway * 10;
    score -= quietHoursAttempts * 5;

    if (score < 0) score = 0;
    if (score > 100) score = 100;

    return score;
  }

  Future<User> signUpParent({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = cred.user!;
    await user.updateDisplayName(displayName.trim());

    await FirebaseFirestore.instance.collection('parents').doc(user.uid).set({
      'email': user.email,
      'displayName': displayName.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'role': 'parent',
    });

    await rememberParentDevice();

    notifyListeners();
    return user;
  }

  Future<User> signInParent({
    required String email,
    required String password,
  }) async {
    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await rememberParentDevice();

    notifyListeners();
    return cred.user!;
  }

  Future<void> signOutCurrentUser() async {
    await FirebaseAuth.instance.signOut();
    await clearRememberedDeviceMode();
  }

  User? currentAuthUser() {
    return FirebaseAuth.instance.currentUser;
  }

  Future<ParentChildProfile> createChildProfile({
    required String name,
    String avatar = 'owl',
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('No signed-in parent found.');
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw Exception('Please enter a child name.');
    }

    final accessCode = generateChildAccessCode();

    final friendCode = generateChildFriendCode(trimmedName);

    final childRef = await FirebaseFirestore.instance
        .collection('parents')
        .doc(user.uid)
        .collection('children')
        .add({
          'name': trimmedName,
          'avatar': avatar,
          'createdAt': FieldValue.serverTimestamp(),
          'role': 'child',
          'accessCode': accessCode,
          'friendCode': friendCode,
          'parentId': user.uid,
          'linkedDevice': false,
          'linkedAuthUid': null,
        });

    await FirebaseFirestore.instance
        .collection('child_access_codes')
        .doc(accessCode)
        .set({
          'parentId': user.uid,
          'childId': childRef.id,
          'childName': trimmedName,
          'avatar': avatar,
          'friendCode': friendCode,
          'createdAt': FieldValue.serverTimestamp(),
        });

    await FirebaseFirestore.instance
        .collection('child_friend_codes')
        .doc(friendCode)
        .set({
          'parentId': user.uid,
          'childId': childRef.id,
          'childName': trimmedName,
          'friendCode': friendCode,
          'createdAt': FieldValue.serverTimestamp(),
        });

    final createdChild = ParentChildProfile(
      childId: childRef.id,
      name: trimmedName,
      avatar: avatar,
      accessCode: accessCode,
      friendCode: friendCode,
      linkedDevice: false,
    );

    notifyListeners();

    return createdChild;
  }

  void recordCoachedMessageSentAnyway() {
    coachedMessagesSentAnyway += 1;
    notifyListeners();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState notifier,
    required Widget child,
  }) : super(notifier: notifier, child: child);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope?.notifier != null, 'AppStateScope not found');
    return scope!.notifier!;
  }
}

class NatterApp extends StatefulWidget {
  const NatterApp({super.key});

  @override
  State<NatterApp> createState() => _NatterAppState();
}

class _NatterAppState extends State<NatterApp> {
  final AppState _appState = AppState();
  late final NatterHistoryRouterDelegate _historyRouter =
      NatterHistoryRouterDelegate(
        initialPage: const StartupRouterScreen(),
        routeBuilder: (page, settings) => calmRoute<void>(
          page,
          settings: settings,
        ),
      );
  final RootBackButtonDispatcher _backDispatcher = RootBackButtonDispatcher();

  @override
  void dispose() {
    _historyRouter.dispose();
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = ThemeData.light();

    return AppStateScope(
      notifier: _appState,
      child: MaterialApp.router(
        routerDelegate: _historyRouter,
        routeInformationParser: const NatterHistoryRouteParser(),
        backButtonDispatcher: _backDispatcher,
        title: 'Natter',
        debugShowCheckedModeBanner: false,
        theme: base.copyWith(
          scaffoldBackgroundColor: NatterBrand.navy,
          colorScheme: base.colorScheme.copyWith(
            primary: NatterBrand.blue,
            secondary: NatterBrand.green,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
          ),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: Colors.black.withOpacity(0.85),
            contentTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 16,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            behavior: SnackBarBehavior.floating,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white.withOpacity(0.14),
            hintStyle: const TextStyle(color: Colors.white70),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(NatterBrand.radius),
              borderSide: BorderSide.none,
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: NatterBrand.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              textStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          chipTheme: base.chipTheme.copyWith(
            backgroundColor: Colors.white,
            selectedColor: NatterBrand.yellow,
            labelStyle: const TextStyle(
              color: NatterBrand.navy,
              fontWeight: FontWeight.w800,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          dividerTheme: const DividerThemeData(
            color: Colors.white12,
            thickness: 1,
          ),
        ),
      ),
    );
  }
}

class BubblyBackground extends StatelessWidget {
  final Widget child;
  const BubblyBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/backgrounds/magical_sky.png',
            fit: BoxFit.cover,
          ),
        ),

        // Optional soft overlay for readability
        Positioned.fill(
          child: Container(color: Colors.black.withOpacity(0.15)),
        ),

        child,
      ],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(7);
    final paints = [
      Paint()..color = NatterBrand.yellow.withOpacity(0.22),
      Paint()..color = NatterBrand.green.withOpacity(0.18),
      Paint()..color = NatterBrand.pink.withOpacity(0.16),
      Paint()..color = Colors.white.withOpacity(0.10),
    ];

    for (int i = 0; i < 70; i++) {
      final p = paints[rnd.nextInt(paints.length)];
      final dx = rnd.nextDouble() * size.width;
      final dy = rnd.nextDouble() * size.height;
      final r = 3 + rnd.nextDouble() * 10;
      canvas.drawCircle(Offset(dx, dy), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BrandScaffold extends StatelessWidget {
  final PreferredSizeWidget? appBar;
  final Widget child;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;

  // Optional shared environment. When supplied, it sits behind the whole
  // scaffold so the same child world continues through header and content.
  final Widget? background;

  const BrandScaffold({
    super.key,
    this.appBar,
    required this.child,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      backgroundColor: background != null ? Colors.transparent : null,
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      body: background == null
          ? BubblyBackground(child: SafeArea(child: child))
          : SafeArea(child: child),
    );

    if (background == null) {
      return scaffold;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: background!),
        scaffold,
      ],
    );
  }
}

class BrandCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const BrandCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFF1C2A48), // SAME as contact rows
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: child,
    );
  }
}

class NatterLogo extends StatelessWidget {
  final double height;
  const NatterLogo({super.key, required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Image.asset(
        NatterBrand.logoPath,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('❌ Failed to load logo: ${NatterBrand.logoPath}');
          debugPrint(error.toString());
          return Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.35),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: NatterBrand.yellow, width: 2),
            ),
            child: const Text(
              'Logo missing',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
            ),
          );
        },
      ),
    );
  }
}

class BrandedAppBarTitle extends StatelessWidget {
  final String title;
  const BrandedAppBarTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const NatterLogo(height: 22),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    );
  }
}

// ===== Screens =====

class FamilyJourneyData {
  const FamilyJourneyData({
    this.familyName = '',
    this.childName = '',
    this.quietHoursEnabled = true,
    this.quietStartHour = 20,
    this.quietStartMinute = 0,
    this.quietEndHour = 7,
    this.quietEndMinute = 0,
  });

  final String familyName;
  final String childName;

  final bool quietHoursEnabled;

  final int quietStartHour;
  final int quietStartMinute;

  final int quietEndHour;
  final int quietEndMinute;

  TimeOfDay get quietStart {
    return TimeOfDay(hour: quietStartHour, minute: quietStartMinute);
  }

  TimeOfDay get quietEnd {
    return TimeOfDay(hour: quietEndHour, minute: quietEndMinute);
  }

  FamilyJourneyData copyWith({
    String? familyName,
    String? childName,
    bool? quietHoursEnabled,
    int? quietStartHour,
    int? quietStartMinute,
    int? quietEndHour,
    int? quietEndMinute,
  }) {
    return FamilyJourneyData(
      familyName: familyName ?? this.familyName,
      childName: childName ?? this.childName,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStartHour: quietStartHour ?? this.quietStartHour,
      quietStartMinute: quietStartMinute ?? this.quietStartMinute,
      quietEndHour: quietEndHour ?? this.quietEndHour,
      quietEndMinute: quietEndMinute ?? this.quietEndMinute,
    );
  }
}

enum JourneyStage {
  welcome,
  createFamily,
  welcomeChild,
  preparePath,
  createAccount,
  ready,
}

extension JourneyStageDetails on JourneyStage {
  int get index {
    switch (this) {
      case JourneyStage.welcome:
        return 0;
      case JourneyStage.createFamily:
        return 1;
      case JourneyStage.welcomeChild:
        return 2;
      case JourneyStage.preparePath:
        return 3;
      case JourneyStage.createAccount:
        return 4;
      case JourneyStage.ready:
        return 5;
    }
  }

  List<Color> get backgroundColours {
    switch (this) {
      case JourneyStage.welcome:
        return const [Color(0xFF061121), Color(0xFF142943), Color(0xFF27465B)];

      case JourneyStage.createFamily:
        return const [Color(0xFF13233A), Color(0xFF294158), Color(0xFF4F6977)];

      case JourneyStage.welcomeChild:
        return const [Color(0xFF2B4055), Color(0xFF587080), Color(0xFF89999C)];

      case JourneyStage.preparePath:
        return const [Color(0xFF4E6573), Color(0xFF849596), Color(0xFFB7B4A5)];

      case JourneyStage.createAccount:
        return const [Color(0xFF667D88), Color(0xFF9EA8A3), Color(0xFFC8C1AC)];

      case JourneyStage.ready:
        return const [Color(0xFF7C9298), Color(0xFFB8B9AA), Color(0xFFDED2B5)];
    }
  }

  List<Color> get sparkColours {
    switch (this) {
      case JourneyStage.welcome:
        return const [
          NatterJourneyTheme.sparkGold,
          NatterJourneyTheme.sparkGold,
          NatterJourneyTheme.sparkGold,
        ];

      case JourneyStage.createFamily:
      case JourneyStage.welcomeChild:
        return const [
          NatterJourneyTheme.connectBlue,
          NatterJourneyTheme.sparkGold,
          NatterJourneyTheme.sparkGold,
        ];

      case JourneyStage.preparePath:
      case JourneyStage.createAccount:
        return const [
          NatterJourneyTheme.connectBlue,
          NatterJourneyTheme.protectPink,
          NatterJourneyTheme.sparkGold,
        ];

      case JourneyStage.ready:
        return const [
          NatterJourneyTheme.connectBlue,
          NatterJourneyTheme.protectPink,
          NatterJourneyTheme.growGreen,
        ];
    }
  }

  List<Color> get previousSparkColours {
    switch (this) {
      case JourneyStage.welcome:
        return const [
          NatterJourneyTheme.sparkGold,
          NatterJourneyTheme.sparkGold,
          NatterJourneyTheme.sparkGold,
        ];

      case JourneyStage.createFamily:
        return JourneyStage.welcome.sparkColours;

      case JourneyStage.welcomeChild:
        return JourneyStage.createFamily.sparkColours;

      case JourneyStage.preparePath:
        return JourneyStage.welcomeChild.sparkColours;

      case JourneyStage.createAccount:
        return JourneyStage.preparePath.sparkColours;

      case JourneyStage.ready:
        return JourneyStage.createAccount.sparkColours;
    }
  }
}

class NatterJourneyTheme {
  const NatterJourneyTheme._();

  // Core colours
  static const Color nightNavy = Color(0xFF06112E);
  static const Color softWhite = Color(0xFFF8FAFC);
  static const Color warmWhite = Color(0xFFF4F0E6);

  // Journey accents
  static const Color connectBlue = NatterBrand.blue;
  static const Color protectPink = NatterBrand.pink;
  static const Color growGreen = NatterBrand.green;
  static const Color sparkGold = Color(0xFFE2BE68);

  // Layout
  static const double contentMaxWidth = 760;
  static const double formMaxWidth = 460;

  // Spacing
  static const double spaceXs = 8;
  static const double spaceSm = 12;
  static const double spaceMd = 16;
  static const double spaceLg = 20;
  static const double spaceXl = 28;
  static const double spaceXxl = 32;

  // Shape
  static const double fieldRadius = 22;
  static const double cardRadius = 24;
  static const double buttonRadius = 28;

  // Motion
  static const Duration backgroundDuration = Duration(milliseconds: 700);

  static const Duration progressDuration = Duration(milliseconds: 350);

  static const Curve backgroundCurve = Curves.easeInOutCubic;
  static const Curve progressCurve = Curves.easeOutCubic;

  // Typography
  static const TextStyle eyebrow = TextStyle(
    color: Color(0xBFFFFFFF),
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.8,
  );

  static const TextStyle title = TextStyle(
    color: softWhite,
    fontSize: 34,
    height: 1.12,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
  );

  static const TextStyle wideTitle = TextStyle(
    color: softWhite,
    fontSize: 42,
    height: 1.12,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.8,
  );

  static const TextStyle subtitle = TextStyle(
    color: Color(0xCCFFFFFF),
    fontSize: 16,
    height: 1.55,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle buttonLabel = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle secondaryButtonLabel = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  static BoxDecoration journeyCard() {
    return BoxDecoration(
      color: Colors.white.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(cardRadius),
      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
    );
  }

  static InputDecoration textFieldDecoration({required String hintText}) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: Colors.white.withValues(alpha: 0.48),
        fontWeight: FontWeight.w500,
      ),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.10),
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(fieldRadius),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(fieldRadius),
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(fieldRadius),
        borderSide: const BorderSide(color: connectBlue, width: 1.8),
      ),
      suffixIconColor: Colors.white.withValues(alpha: 0.72),
    );
  }
}

class FamilyJourneyWelcomeScreen extends StatelessWidget {
  const FamilyJourneyWelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return NatterJourneyScaffold(
      stage: JourneyStage.welcome,
      title: 'Every friendship begins\nwith a conversation.',
      subtitle: 'Welcome to Natter.',
      buttonText: "Let's Begin",
      showProgress: true,

      secondaryButtonText: 'I have a Natter Code',
      tertiaryButtonText: 'Already using Natter? Sign in',

      onButtonPressed: () async {
        await Future.delayed(const Duration(milliseconds: 300));

        if (!context.mounted) return;

        Navigator.push(
          context,
          calmRoute(const FamilyJourneyCreateFamilyScreen()),
        );
      },

      onSecondaryButtonPressed: () {
        Navigator.push(context, calmRoute(const ChildJourneyCodeScreen()));
      },

      onTertiaryButtonPressed: () {
        Navigator.push(context, calmRoute(const ParentAuthScreen()));
      },
    );
  }
}

class ChildJourneyCodeScreen extends StatefulWidget {
  const ChildJourneyCodeScreen({super.key});

  @override
  State<ChildJourneyCodeScreen> createState() => _ChildJourneyCodeScreenState();
}

class _ChildJourneyCodeScreenState extends State<ChildJourneyCodeScreen> {
  String _code = '';
  bool _isComplete = false;

  bool _loading = false;
  String? _status;
  String? _error;

  Future<void> _continue() async {
    final state = AppStateScope.of(context);

    setState(() {
      _loading = true;
      _status = 'Signing in...';
      _error = null;
    });

    try {
      setState(() {
        _error = 'Signing in...';
      });

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await FirebaseAuth.instance.signOut();
      }

      await ensureSignedIn();

      if (mounted) {
        setState(() {
          _status = 'Looking up code...';
        });
      }

      final result = await state.claimChildByAccessCode(_code);

      if (result == null) {
        throw Exception('That code was not recognised.');
      }

      if (mounted) {
        setState(() {
          _status = 'Remembering child...';
        });
      }

      await state.hydrateChildOnboardingState();

      final incomingChildId = result['childId']!;

      if (state.activeChildId != null &&
          state.activeChildId != incomingChildId) {
        await state.clearChildOnboardingState();
      }

      await state.rememberChildDevice(
        parentId: result['parentId']!,
        childId: incomingChildId,
        childName: result['childName']!,
        childAvatar: result['avatar'] ?? 'owl',
        childFriendCode: result['friendCode'] ?? '',
      );

      if (mounted) {
        setState(() {
          _status = 'Linking device...';
        });
      }

      if (!mounted) return;

      await state.hydrateChildOnboardingState();
      await state.hydrateChildRiteStateFromFirestore();
      await state.loadQuietHoursForActiveChild();

      if (!state.hasCompletedChildRite) {
        Navigator.pushAndRemoveUntil(
          context,
          calmRoute(PromiseScreen(name: state.effectiveChildName)),
          (_) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          calmRoute(const ChatsScreen()),
          (_) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = null;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _status = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return NatterJourneyScaffold(
      stage: JourneyStage.welcome,
      title: 'Your Natter journey\nstarts here.',
      subtitle: 'Enter the code your parent gave you to connect this device.',
      buttonText: 'Continue',
      buttonEnabled: _isComplete && !_loading,
      showProgress: false,
      preserveJourneyLayoutWithKeyboard: true,
      onButtonPressed: _continue,
      onBack: () {
        Navigator.pop(context);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: NatterJourneyTheme.formMaxWidth,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NatterCodeInput(
              length: 6,
              onChanged: (value) {
                setState(() {
                  _code = value;
                  _isComplete = value.length == 6;
                  _error = null;
                  _status = null;
                });
              },
              onCompleted: () {
                HapticFeedback.lightImpact();
              },
            ),

            if (_status != null) ...[
              const SizedBox(height: NatterJourneyTheme.spaceMd),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: NatterJourneyTheme.spaceSm),
                  Flexible(
                    child: Text(
                      _status!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: NatterJourneyTheme.spaceLg),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(height: NatterJourneyTheme.spaceSm),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FamilyJourneyCreateFamilyScreen extends StatefulWidget {
  const FamilyJourneyCreateFamilyScreen({super.key});

  @override
  State<FamilyJourneyCreateFamilyScreen> createState() =>
      _FamilyJourneyCreateFamilyScreenState();
}

class _FamilyJourneyCreateFamilyScreenState
    extends State<FamilyJourneyCreateFamilyScreen> {
  final TextEditingController _familyNameController = TextEditingController();

  bool get _canContinue => _familyNameController.text.trim().isNotEmpty;

  @override
  void dispose() {
    _familyNameController.dispose();
    super.dispose();
  }

  void _continue() async {
    final familyName = _familyNameController.text.trim();

    if (familyName.isEmpty) return;

    await Future.delayed(const Duration(milliseconds: 180));

    if (!mounted) return;

    Navigator.push(
      context,
      calmRoute(
        FamilyJourneyWelcomeChildScreen(
          journey: FamilyJourneyData(familyName: familyName),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NatterJourneyScaffold(
      stage: JourneyStage.createFamily,
      title: "Create Your\nFamily",
      subtitle:
          "Every friendship begins somewhere.\nLet's create your family's home.",
      buttonText: "Create My Family",
      buttonEnabled: _canContinue,
      onButtonPressed: _continue,
      onBack: () {
        Navigator.pop(context);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: NatterJourneyTheme.formMaxWidth,
        ),
        child: TextField(
          controller: _familyNameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            setState(() {});
          },
          onSubmitted: (_) {
            if (_canContinue) {
              _continue();
            }
          },
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          decoration: NatterJourneyTheme.textFieldDecoration(
            hintText: "The Smith Family",
          ),
        ),
      ),
    );
  }
}

class FamilyJourneyWelcomeChildScreen extends StatefulWidget {
  const FamilyJourneyWelcomeChildScreen({super.key, required this.journey});

  final FamilyJourneyData journey;

  @override
  State<FamilyJourneyWelcomeChildScreen> createState() =>
      _FamilyJourneyWelcomeChildScreenState();
}

class _FamilyJourneyWelcomeChildScreenState
    extends State<FamilyJourneyWelcomeChildScreen> {
  final TextEditingController _childNameController = TextEditingController();

  bool get _canContinue => _childNameController.text.trim().isNotEmpty;

  @override
  void dispose() {
    _childNameController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final childName = _childNameController.text.trim();

    if (childName.isEmpty) return;

    await Future.delayed(const Duration(milliseconds: 180));

    if (!mounted) return;

    Navigator.push(
      context,
      calmRoute(
        FamilyJourneyPreparePathScreen(
          journey: widget.journey.copyWith(childName: childName),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NatterJourneyScaffold(
      stage: JourneyStage.welcomeChild,
      title: "Now, let's welcome\nyour child.",
      subtitle: "A space made for them, within ${widget.journey.familyName}.",
      buttonText: "Welcome My Child",
      buttonEnabled: _canContinue,
      onButtonPressed: _continue,
      onBack: () {
        Navigator.pop(context);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: NatterJourneyTheme.formMaxWidth,
        ),
        child: TextField(
          controller: _childNameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            setState(() {});
          },
          onSubmitted: (_) {
            if (_canContinue) {
              _continue();
            }
          },
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
          decoration: NatterJourneyTheme.textFieldDecoration(
            hintText: "Child's first name",
          ),
        ),
      ),
    );
  }
}

class FamilyJourneyPreparePathScreen extends StatefulWidget {
  const FamilyJourneyPreparePathScreen({super.key, required this.journey});

  final FamilyJourneyData journey;

  @override
  State<FamilyJourneyPreparePathScreen> createState() =>
      _FamilyJourneyPreparePathScreenState();
}

class _FamilyJourneyPreparePathScreenState
    extends State<FamilyJourneyPreparePathScreen> {
  late bool _quietHoursEnabled;
  late TimeOfDay _quietStart;
  late TimeOfDay _quietEnd;

  @override
  void initState() {
    super.initState();

    _quietHoursEnabled = widget.journey.quietHoursEnabled;

    _quietStart = widget.journey.quietStart;

    _quietEnd = widget.journey.quietEnd;
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _quietStart,
    );

    if (picked == null || !mounted) return;

    setState(() {
      _quietStart = picked;
    });
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _quietEnd,
    );

    if (picked == null || !mounted) return;

    setState(() {
      _quietEnd = picked;
    });
  }

  Future<void> _continue() async {
    await Future.delayed(const Duration(milliseconds: 180));

    if (!mounted) return;

    final updatedJourney = widget.journey.copyWith(
      quietHoursEnabled: _quietHoursEnabled,
      quietStartHour: _quietStart.hour,
      quietStartMinute: _quietStart.minute,
      quietEndHour: _quietEnd.hour,
      quietEndMinute: _quietEnd.minute,
    );

    Navigator.push(
      context,
      calmRoute(FamilyJourneyCreateAccountScreen(journey: updatedJourney)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NatterJourneyScaffold(
      stage: JourneyStage.preparePath,
      title: "Prepare their space.",
      subtitle:
          "Every friendship needs a safe place to grow. Choose the daily rhythm that will help ${widget.journey.childName} feel safe, rested and ready to connect.",
      buttonText: "Continue",
      onButtonPressed: _continue,
      onBack: () {
        Navigator.pop(context);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: NatterJourneyTheme.formMaxWidth,
        ),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: NatterJourneyTheme.journeyCard(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _quietHoursEnabled,
                onChanged: (value) {
                  setState(() {
                    _quietHoursEnabled = value;
                  });
                },
                title: const Text(
                  "Quiet Hours",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                subtitle: Text(
                  "Pause sending during sleep and family time.",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    height: 1.4,
                  ),
                ),
              ),
              if (_quietHoursEnabled) ...[
                const SizedBox(height: NatterJourneyTheme.spaceMd),
                Row(
                  children: [
                    Expanded(
                      child: _TimeButton(
                        label: "Start",
                        time: _quietStart,
                        onPick: _pickStartTime,
                      ),
                    ),
                    const SizedBox(height: NatterJourneyTheme.spaceSm),
                    Expanded(
                      child: _TimeButton(
                        label: "End",
                        time: _quietEnd,
                        onPick: _pickEndTime,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class FamilyJourneyCreateAccountScreen extends StatefulWidget {
  const FamilyJourneyCreateAccountScreen({super.key, required this.journey});

  final FamilyJourneyData journey;

  @override
  State<FamilyJourneyCreateAccountScreen> createState() =>
      _FamilyJourneyCreateAccountScreenState();
}

class _FamilyJourneyCreateAccountScreenState
    extends State<FamilyJourneyCreateAccountScreen> {
  final TextEditingController _parentNameController = TextEditingController();

  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  final FocusNode _parentNameFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  bool get _canContinue {
    final parentName = _parentNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    return parentName.isNotEmpty && email.isNotEmpty && password.length >= 6;
  }

  @override
  void dispose() {
    _parentNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();

    _parentNameFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();

    super.dispose();
  }

  Future<void> _createAccountAndFamily() async {
    if (!_canContinue || _loading) return;

    final state = AppStateScope.of(context);

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // 1. Create the Firebase parent account and parent document.
      final user = await state.signUpParent(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        displayName: _parentNameController.text.trim(),
      );

      // 2. Add the family information to that existing parent document.
      await FirebaseFirestore.instance.collection('parents').doc(user.uid).set({
        'familyName': widget.journey.familyName,
        'onboardingCompleted': false,
        'familyCreatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 3. Reuse the existing child-profile creation engine.
      final createdChild = await state.createChildProfile(
        name: widget.journey.childName,
      );

      // 4. Save the Quiet Hours selected earlier in onboarding.
      await state.saveQuietHoursForChild(
        parentId: user.uid,
        childId: createdChild.childId,
        enabled: widget.journey.quietHoursEnabled,
        start: TimeOfDay(
          hour: widget.journey.quietStartHour,
          minute: widget.journey.quietStartMinute,
        ),
        end: TimeOfDay(
          hour: widget.journey.quietEndHour,
          minute: widget.journey.quietEndMinute,
        ),
      );

      // 5. Mark the parent journey as complete.
      await FirebaseFirestore.instance.collection('parents').doc(user.uid).set({
        'onboardingCompleted': true,
        'onboardingCompletedAt': FieldValue.serverTimestamp(),
        'firstChildId': createdChild.childId,
      }, SetOptions(merge: true));

      if (!mounted) return;

      // 6. Pass the complete child profile to the celebration screen.
      Navigator.pushReplacement(
        context,
        calmRoute(
          FamilyJourneyReadyScreen(
            journey: widget.journey,
            child: createdChild,
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.message ?? 'We could not create your parent account.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return NatterJourneyTheme.textFieldDecoration(
      hintText: hintText,
    ).copyWith(suffixIcon: suffixIcon);
  }

  @override
  Widget build(BuildContext context) {
    return NatterJourneyScaffold(
      stage: JourneyStage.createAccount,
      title: 'Create your\nparent account.',
      subtitle:
          "One last step. Create your secure parent space and we'll prepare everything for ${widget.journey.childName}.",
      buttonText: "Prepare ${widget.journey.childName}'s Space",
      buttonEnabled: _canContinue && !_loading,
      isLoading: _loading,
      onButtonPressed: _createAccountAndFamily,
      onBack: _loading
          ? null
          : () {
              Navigator.pop(context);
            },
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: NatterJourneyTheme.formMaxWidth,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _parentNameController,
              focusNode: _parentNameFocusNode,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              scrollPadding: const EdgeInsets.only(bottom: 180),
              onChanged: (_) {
                setState(() {
                  _error = null;
                });
              },
              onSubmitted: (_) {
                _emailFocusNode.requestFocus();
              },
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              decoration: NatterJourneyTheme.textFieldDecoration(
                hintText: "Your name",
              ),
            ),
            const SizedBox(height: NatterJourneyTheme.spaceMd),
            TextField(
              controller: _emailController,
              focusNode: _emailFocusNode,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              scrollPadding: const EdgeInsets.only(bottom: 180),
              autocorrect: false,
              onChanged: (_) {
                setState(() {
                  _error = null;
                });
              },
              onSubmitted: (_) {
                _passwordFocusNode.requestFocus();
              },
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              decoration: NatterJourneyTheme.textFieldDecoration(
                hintText: "Email address",
              ),
            ),
            const SizedBox(height: NatterJourneyTheme.spaceMd),
            TextField(
              controller: _passwordController,
              focusNode: _passwordFocusNode,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              scrollPadding: const EdgeInsets.only(bottom: 180),
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) {
                setState(() {
                  _error = null;
                });
              },
              onSubmitted: (_) {
                if (_canContinue) {
                  _createAccountAndFamily();
                }
              },
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              decoration: _fieldDecoration(
                hintText: 'Create a password',
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: Colors.white70,
                  ),
                ),
              ),
            ),
            const SizedBox(height: NatterJourneyTheme.spaceSm),
            Text(
              'Use at least 6 characters.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.62),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: NatterJourneyTheme.spaceLg),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(height: NatterJourneyTheme.spaceSm),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FamilyJourneyReadyScreen extends StatelessWidget {
  const FamilyJourneyReadyScreen({
    super.key,
    required this.journey,
    required this.child,
  });

  final FamilyJourneyData journey;
  final ParentChildProfile child;

  Future<void> _copyCode(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: child.accessCode));

    if (!context.mounted) return;

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Natter Code copied.')));
  }

  void _enterParentSpace(BuildContext context) {
    Navigator.pushAndRemoveUntil(
      context,
      calmRoute(const ParentHomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return NatterJourneyScaffold(
      stage: JourneyStage.ready,
      title: "Your family\nis ready.",
      subtitle:
          "${child.name} now has a place in ${journey.familyName}.\nUse this code to begin their journey.",
      buttonText: "Enter Parent Space",
      onButtonPressed: () {
        _enterParentSpace(context);
      },
      onBack: null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: NatterJourneyTheme.formMaxWidth,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "${child.name}'s Natter Code",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.74),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: NatterJourneyTheme.spaceMd),
                  SelectableText(
                    child.accessCode,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: NatterJourneyTheme.spaceMd),
                  Text(
                    "Enter this code on the device ${child.name} will use.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: NatterJourneyTheme.spaceMd),
            TextButton.icon(
              onPressed: () {
                _copyCode(context);
              },
              icon: const Icon(Icons.copy_rounded, size: 19),
              label: const Text(
                "Copy Natter Code",
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The holding-page atmosphere, kept in Flutter for the session-routing frame.
/// The pre-Flutter web boot screen uses the website's original CSS night sky.
class _NatterHoldingNightBackground extends StatelessWidget {
  const _NatterHoldingNightBackground();

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.30, 0.63, 1],
                colors: [
                  Color(0xFF01030A),
                  Color(0xFF020717),
                  Color(0xFF050D25),
                  Color(0xFF081634),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-1.05, -0.84),
                radius: 0.86,
                stops: [0, 0.28, 1],
                colors: [
                  Color(0x52FFFAEB),
                  Color(0x26FFFAEB),
                  Color(0x00FFFAEB),
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.48, -0.64),
                radius: 1.05,
                colors: [Color(0x387C4EBC), Color(0x007C4EBC)],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.64, -0.12),
                radius: 1.00,
                colors: [Color(0x21FF5DA2), Color(0x00FF5DA2)],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(-0.52, 0.16),
                radius: 1.00,
                colors: [Color(0x243DA6F3), Color(0x003DA6F3)],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, 1.30),
                radius: 0.95,
                colors: [Color(0x2E3DA6F3), Color(0x003DA6F3)],
              ),
            ),
          ),
          CustomPaint(painter: _NatterHoldingStarsPainter()),
        ],
      ),
    );
  }
}

/// Fixed, non-interactive stars: no shimmer or visual noise while signing in.
class _NatterHoldingStarsPainter extends CustomPainter {
  const _NatterHoldingStarsPainter();

  static const List<Offset> _bright = [
    Offset(.07, .16),
    Offset(.18, .28),
    Offset(.31, .09),
    Offset(.47, .22),
    Offset(.63, .11),
    Offset(.72, .34),
    Offset(.88, .13),
    Offset(.94, .41),
    Offset(.14, .72),
    Offset(.39, .81),
    Offset(.69, .75),
    Offset(.91, .83),
  ];

  static const List<Offset> _distant = [
    Offset(.04, .31),
    Offset(.08, .52),
    Offset(.11, .38),
    Offset(.13, .61),
    Offset(.16, .47),
    Offset(.19, .21),
    Offset(.22, .17),
    Offset(.24, .42),
    Offset(.27, .63),
    Offset(.30, .73),
    Offset(.35, .31),
    Offset(.38, .17),
    Offset(.41, .57),
    Offset(.43, .12),
    Offset(.46, .69),
    Offset(.49, .35),
    Offset(.52, .41),
    Offset(.54, .26),
    Offset(.57, .17),
    Offset(.59, .76),
    Offset(.61, .59),
    Offset(.65, .43),
    Offset(.68, .25),
    Offset(.71, .64),
    Offset(.76, .09),
    Offset(.78, .47),
    Offset(.79, .61),
    Offset(.82, .19),
    Offset(.84, .29),
    Offset(.86, .53),
    Offset(.87, .69),
    Offset(.90, .36),
    Offset(.93, .57),
    Offset(.95, .24),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final brightPaint = Paint()..color = const Color(0x80FFFFFF);
    final distantPaint = Paint()..color = const Color(0x30FFFFFF);

    for (final star in _bright) {
      canvas.drawCircle(
        Offset(star.dx * size.width, star.dy * size.height),
        0.9,
        brightPaint,
      );
    }
    for (final star in _distant) {
      canvas.drawCircle(
        Offset(star.dx * size.width, star.dy * size.height),
        0.55,
        distantPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class StartupRouterScreen extends StatefulWidget {
  const StartupRouterScreen({super.key});

  @override
  State<StartupRouterScreen> createState() => _StartupRouterScreenState();
}

class _StartupRouterScreenState extends State<StartupRouterScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _start();
    });
  }

  Future<void> _start() async {
    await _route();
  }

  Future<void> _route() async {
    final state = AppStateScope.of(context);
    final mode = await state.getDeviceMode();

    if (!mounted) return;

    if (mode == 'parent') {
      Navigator.pushReplacement(context, calmRoute(const ParentHomeScreen()));
      return;
    }

    if (mode == 'child') {
      await state.hydrateRememberedChildSession();

      if (!mounted) return;

      if (!state.hasActiveChildSession) {
        Navigator.pushReplacement(context, calmRoute(const GatewayScreen()));
        return;
      }

      Navigator.pushReplacement(context, calmRoute(const ChatsScreen()));
      return;
    }

    Navigator.pushReplacement(
      context,
      calmRoute(const FamilyJourneyWelcomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NatterBrand.navy,
      body: Stack(
        children: [
          const Positioned.fill(child: _NatterHoldingNightBackground()),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      NatterBrand.logoPath,
                      height: 76,
                      width: 76,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: NatterBrand.blue,
                        size: 60,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        stops: [0, 0.40, 0.73, 1],
                        colors: [
                          Color(0x423DA6F3),
                          Color(0x2B9C6BFF),
                          Color(0x38FF5DA2),
                          Color(0x2B3DA6F3),
                        ],
                      ).createShader(bounds),
                      child: const Text(
                        'Natter',
                        style: TextStyle(
                          fontFamily: 'NatterNunito',
                          fontSize: 32,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.45,
                          height: 1.2,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Connect',
                            style: TextStyle(color: NatterBrand.blue),
                          ),
                          TextSpan(
                            text: ' · ',
                            style: TextStyle(color: Color(0x66F0F6FF)),
                          ),
                          TextSpan(
                            text: 'Protect',
                            style: TextStyle(color: NatterBrand.pink),
                          ),
                          TextSpan(
                            text: ' · ',
                            style: TextStyle(color: Color(0x66F0F6FF)),
                          ),
                          TextSpan(
                            text: 'Grow',
                            style: TextStyle(color: NatterBrand.green),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, letterSpacing: 0.4),
                    ),
                    const SizedBox(height: 34),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final colour in const [
                          NatterBrand.blue,
                          NatterBrand.pink,
                          NatterBrand.green,
                        ])
                          Container(
                            width: 6,
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            decoration: BoxDecoration(
                              color: colour,
                              shape: BoxShape.circle,
                            ),
                          ),
                        const SizedBox(width: 9),
                        const Text(
                          'Opening your space…',
                          style: TextStyle(
                            color: Color(0xFFCBD5E2),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GatewayScreen extends StatelessWidget {
  const GatewayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ParentBrandScaffold(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 18),
              Center(
                child: Image.asset('assets/natter-logo-v2.png', height: 96),
              ),
              const SizedBox(height: 26),
              const Text(
                'Welcome to Natter',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'A calm, safe place for children to grow in confidence — with trusted parent oversight.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Choose your space',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Parents can set up accounts, manage safety settings and review progress. Children enter their own friendly Natter space.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      calmRoute(const ParentAuthScreen()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF0B80BB),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    'I’m a Parent',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      calmRoute(const ChildAccessCodeScreen()),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withOpacity(0.7)),
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    'Child Space',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'This choice will become automatic later, based on the device and account in use.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChirpWelcomeScreen extends StatelessWidget {
  final String childName;

  const ChirpWelcomeScreen({super.key, required this.childName});

  @override
  Widget build(BuildContext context) {
    return ParentBrandScaffold(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Image.asset('assets/chirp_welcome.png', height: 140),
              ),

              const SizedBox(height: 28),

              Text(
                'Hi $childName 👋',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                "I'm Chirp. Welcome to Natter.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                "This is your space to chat, learn and grow kindly 💛",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  height: 1.5,
                ),
              ),

              const Spacer(),

              ElevatedButton(
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    calmRoute(const ChatsScreen()),
                    (_) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: NatterBrand.green,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text(
                  'Enter your space',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ParentAuthScreen extends StatefulWidget {
  const ParentAuthScreen({super.key});

  @override
  State<ParentAuthScreen> createState() => _ParentAuthScreenState();
}

class _ParentAuthScreenState extends State<ParentAuthScreen> {
  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  bool get _canContinue {
    return _emailController.text.trim().isNotEmpty &&
        _passwordController.text.isNotEmpty;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();

    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();

    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_canContinue || _loading) return;

    final state = AppStateScope.of(context);

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await state.signInParent(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        calmRoute(const ParentHomeScreen()),
        (_) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        switch (e.code) {
          case 'invalid-email':
            _error = 'That email address does not look quite right.';
            break;

          case 'user-not-found':
          case 'wrong-password':
          case 'invalid-credential':
            _error = 'We could not match that email and password.';
            break;

          case 'too-many-requests':
            _error =
                'There have been too many attempts. Please wait a moment and try again.';
            break;

          default:
            _error = e.message ?? 'We could not sign you in.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    Widget? suffixIcon,
  }) {
    return NatterJourneyTheme.textFieldDecoration(
      hintText: hintText,
    ).copyWith(suffixIcon: suffixIcon);
  }

  @override
  Widget build(BuildContext context) {
    return NatterJourneyScaffold(
      stage: JourneyStage.welcome,
      title: 'Welcome back.',
      subtitle: "Sign in to continue your family's journey.",
      buttonText: 'Sign In',
      buttonEnabled: _canContinue && !_loading,
      isLoading: _loading,
      showProgress: false,
      onButtonPressed: _signIn,
      onBack: _loading
          ? null
          : () {
              Navigator.pop(context);
            },
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: NatterJourneyTheme.formMaxWidth,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _emailController,
              focusNode: _emailFocusNode,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              scrollPadding: const EdgeInsets.only(bottom: 180),
              onChanged: (_) {
                setState(() {
                  _error = null;
                });
              },
              onSubmitted: (_) {
                _passwordFocusNode.requestFocus();
              },
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              decoration: _fieldDecoration(hintText: 'Email address'),
            ),

            const SizedBox(height: NatterJourneyTheme.spaceMd),

            TextField(
              controller: _passwordController,
              focusNode: _passwordFocusNode,
              obscureText: _obscurePassword,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              scrollPadding: const EdgeInsets.only(bottom: 180),
              onChanged: (_) {
                setState(() {
                  _error = null;
                });
              },
              onSubmitted: (_) {
                if (_canContinue) {
                  _signIn();
                }
              },
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              decoration: _fieldDecoration(
                hintText: 'Password',
                suffixIcon: IconButton(
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                    color: Colors.white70,
                  ),
                ),
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: NatterJourneyTheme.spaceLg),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: NatterJourneyTheme.spaceSm),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ChildJourneyStatus {
  final String label;
  final IconData icon;
  final Color color;

  const ChildJourneyStatus({
    required this.label,
    required this.icon,
    required this.color,
  });
}

ChildJourneyStatus journeyStatusForChild({
  required int guidanceMoments,
  required int blockedMoments,
  required bool quietHoursEnabled,
}) {
  if (blockedMoments > 0) {
    return const ChildJourneyStatus(
      label: 'Needs support',
      icon: Icons.favorite_rounded,
      color: Color(0xFFFFC857),
    );
  }

  if (guidanceMoments >= 3) {
    return const ChildJourneyStatus(
      label: 'Learning together',
      icon: Icons.lightbulb_rounded,
      color: Color(0xFFFFC857),
    );
  }

  if (quietHoursEnabled) {
    return const ChildJourneyStatus(
      label: 'Growing well',
      icon: Icons.eco_rounded,
      color: NatterBrand.green,
    );
  }

  return const ChildJourneyStatus(
    label: 'Journey started',
    icon: Icons.explore_rounded,
    color: NatterBrand.blue,
  );
}

class ParentHomeScreen extends StatelessWidget {
  const ParentHomeScreen({super.key});

  IconData _avatarIcon(String avatar) {
    switch (avatar) {
      case 'rocket':
        return Icons.rocket_launch_rounded;

      case 'owl':
        return Icons.auto_awesome_rounded;

      case 'star':
        return Icons.star_rounded;

      case 'moon':
        return Icons.dark_mode_rounded;

      case 'heart':
        return Icons.favorite_rounded;

      default:
        return Icons.child_care_rounded;
    }
  }

  String _firstName(String? displayName) {
    final trimmed = displayName?.trim() ?? '';

    if (trimmed.isEmpty) {
      return 'Parent';
    }

    return trimmed.split(RegExp(r'\s+')).first;
  }

  String _familyNameFromData(Map<String, dynamic>? parentData) {
    final storedFamilyName = (parentData?['familyName'] ?? '')
        .toString()
        .trim();

    if (storedFamilyName.isNotEmpty) {
      return storedFamilyName;
    }

    return 'Your family';
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _parentDocumentStream() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Stream<DocumentSnapshot<Map<String, dynamic>>>.empty();
    }

    return FirebaseFirestore.instance
        .collection('parents')
        .doc(user.uid)
        .snapshots();
  }

  Future<void> _leaveNatter(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF172A4D),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.white.withOpacity(0.12)),
          ),
          title: const Text(
            'Leave Natter?',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: const Text(
            "You'll be signed out of your family's account.\n\n"
            'You can sign back in at any time from the welcome screen.',
            style: TextStyle(color: Colors.white70, fontSize: 15, height: 1.5),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              style: TextButton.styleFrom(
                foregroundColor: Colors.white70,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
              ),
              child: const Text(
                'Stay',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: NatterBrand.pink,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Leave Natter',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    try {
      await AppStateScope.of(context).signOutCurrentUser();

      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        calmRoute(const FamilyJourneyWelcomeScreen()),
        (_) => false,
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not leave Natter: $error')));
    }
  }

  Widget _buildMiniSpark({required Color colour, required double size}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colour.withOpacity(0.16),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: colour.withOpacity(0.08),
            blurRadius: 8,
            spreadRadius: 0.5,
          ),
        ],
      ),
    );
  }

  Widget _buildMiniSparkCluster() {
    return SizedBox(
      width: 24,
      height: 15,
      child: Stack(
        children: [
          Positioned(
            left: 9,
            top: 0,
            child: _buildMiniSpark(colour: NatterBrand.blue, size: 4.5),
          ),
          Positioned(
            left: 2,
            bottom: 1,
            child: _buildMiniSpark(colour: NatterBrand.pink, size: 4),
          ),
          Positioned(
            right: 2,
            bottom: 1,
            child: _buildMiniSpark(colour: NatterBrand.green, size: 4),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context, {
    required String greetingName,
    required String email,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              child: Image.asset(NatterBrand.logoPath, fit: BoxFit.contain),
            ),
            Positioned(left: 17, top: -7, child: _buildMiniSparkCluster()),
          ],
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, $greetingName',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.58),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.07),
            shape: BoxShape.circle,
            border: Border.all(color: NatterBrand.pink.withOpacity(0.38)),
          ),
          child: IconButton(
            tooltip: 'Leave Natter',
            onPressed: () {
              _leaveNatter(context);
            },
            style: ButtonStyle(
              foregroundColor: WidgetStateProperty.resolveWith<Color?>((
                states,
              ) {
                if (states.contains(WidgetState.pressed)) {
                  return NatterBrand.pink;
                }

                return Colors.white70;
              }),
              backgroundColor: WidgetStateProperty.resolveWith<Color?>((
                states,
              ) {
                if (states.contains(WidgetState.pressed)) {
                  return NatterBrand.pink.withOpacity(0.18);
                }

                return Colors.transparent;
              }),
              overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
                if (states.contains(WidgetState.pressed)) {
                  return NatterBrand.pink.withOpacity(0.14);
                }

                return null;
              }),
              padding: const WidgetStatePropertyAll(EdgeInsets.zero),
              shape: const WidgetStatePropertyAll(CircleBorder()),
            ),
            icon: const Icon(Icons.logout_rounded, size: 21),
          ),
        ),
      ],
    );
  }

  Widget _buildIntroductionCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.075),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.13)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: NatterBrand.green.withOpacity(0.15),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: NatterBrand.green.withOpacity(0.16)),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.family_restroom_rounded,
              color: NatterBrand.green,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your family space',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'A calm place to support each child, prepare their settings and follow how their friendships grow.',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.10),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _buildErrorCard(Object? error) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.redAccent.withOpacity(0.10),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.redAccent.withOpacity(0.24)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, color: Colors.white, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Could not load your family: $error',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildCard(BuildContext context, ParentChildProfile child) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () {
            Navigator.push(
              context,
              calmRoute(ParentChildDetailScreen(child: child)),
            );
          },
          child: Ink(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            decoration: BoxDecoration(
              color: const Color(0xFF1C2A48).withOpacity(0.62),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: NatterBrand.blue.withOpacity(0.16)),
              boxShadow: [
                BoxShadow(
                  color: NatterBrand.blue.withOpacity(0.055),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Give the child's name the full available text width.
                // Connection status and the message action sit below it.
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: NatterBrand.blue.withOpacity(0.09),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: NatterBrand.blue.withOpacity(0.16),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: NatterSavedAvatarPortrait(
                        key: ValueKey('family-avatar-${child.childId}'),
                        selectionData: child.avatarSelection,
                        size: 48,
                        fallback: Icon(
                          _avatarIcon(child.avatar),
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            child.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Natter code  ·  ${child.accessCode}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.56),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white54,
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                LayoutBuilder(
                  builder: (context, constraints) {
                    // Keep a compact icon-only action on particularly narrow
                    // devices; on wider cards there is room for "Message".
                    final showMessageLabel = constraints.maxWidth >=
                        (child.linkedDevice ? 230 : 250);
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: child.linkedDevice
                                ? NatterBrand.green.withOpacity(0.15)
                                : Colors.white.withOpacity(0.07),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            child.linkedDevice ? 'Connected' : 'Not connected',
                            style: TextStyle(
                              color: child.linkedDevice
                                  ? NatterBrand.green
                                  : Colors.white.withOpacity(0.58),
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        Builder(
                          builder: (context) {
                            final parentId =
                                FirebaseAuth.instance.currentUser?.uid;
                            if (parentId == null) {
                              return const SizedBox.shrink();
                            }
                            return FamilyUnreadCount(
                              key: ValueKey(
                                'family-parent-$parentId-${child.childId}',
                              ),
                              parentId: parentId,
                              childId: child.childId,
                              asParent: true,
                              builder: (context, unreadCount) => Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Tooltip(
                                    message: unreadCount > 0
                                        ? 'Message ${child.name}, $unreadCount unread'
                                        : 'Message ${child.name}',
                                    child: TextButton(
                                      onPressed: () => Navigator.push(
                                        context,
                                        calmRoute(
                                          FamilyConversationScreen(
                                            parentId: parentId,
                                            childId: child.childId,
                                            title: child.name,
                                            isParent: true,
                                          ),
                                        ),
                                      ),
                                      style: TextButton.styleFrom(
                                        foregroundColor: NatterBrand.blue,
                                        backgroundColor:
                                            NatterBrand.blue.withOpacity(0.12),
                                        minimumSize: const Size(48, 44),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(999),
                                          side: BorderSide(
                                            color: NatterBrand.blue
                                                .withOpacity(0.28),
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            size: 21,
                                          ),
                                          if (showMessageLabel) ...[
                                            const SizedBox(width: 8),
                                            const Text(
                                              'Message',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (unreadCount > 0)
                                    Positioned(
                                      right: -7,
                                      top: -12,
                                      child: IgnorePointer(
                                        child: FamilyUnreadBadge(
                                          count: unreadCount,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFamilyCard(
    BuildContext context, {
    required String familyName,
    required List<ParentChildProfile> children,
  }) {
    final childCountText = children.length == 1
        ? '1 child'
        : '${children.length} children';

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.10),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.11)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      familyName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Growing together',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.60),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white.withOpacity(0.06)),
                ),
                child: Text(
                  childCountText,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (children.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Text(
                'No child profiles yet. Welcome your first child when you are ready.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.68),
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            )
          else
            ...children.map((child) => _buildChildCard(context, child)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    final greetingName = _firstName(user?.displayName);

    final email = user?.email ?? 'Parent account';

    return ParentBrandScaffold(
      worldStage: NatterWorldStage.parentMorning,
      child: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _parentDocumentStream(),
          builder: (context, parentSnapshot) {
            final parentData = parentSnapshot.data?.data();

            final familyName = _familyNameFromData(parentData);

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(
                        context,
                        greetingName: greetingName,
                        email: email,
                      ),

                      const SizedBox(height: 26),

                      _buildIntroductionCard(),

                      const SizedBox(height: 20),

                      StreamBuilder<List<ParentChildProfile>>(
                        stream: AppStateScope.of(
                          context,
                        ).parentChildrenStream(),
                        builder: (context, childrenSnapshot) {
                          if (childrenSnapshot.hasError) {
                            return _buildErrorCard(childrenSnapshot.error);
                          }

                          if (childrenSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _buildLoadingCard();
                          }

                          final children = childrenSnapshot.data ?? [];

                          return _buildFamilyCard(
                            context,
                            familyName: familyName,
                            children: children,
                          );
                        },
                      ),

                      const SizedBox(height: 22),

                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              calmRoute(const CreateChildProfileScreen()),
                            );
                          },
                          icon: const Icon(Icons.add_rounded, size: 22),
                          label: const Text(
                            'Welcome Another Child',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: NatterBrand.green,
                            foregroundColor: Colors.black,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(19),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InsightDonutPainter extends CustomPainter {
  final double positiveFraction;
  final double guidanceFraction;
  final double quietFraction;

  const _InsightDonutPainter({
    required this.positiveFraction,
    required this.guidanceFraction,
    required this.quietFraction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width * 0.16;
    final rect = Offset.zero & size;
    const startAngle = -1.5708;

    final backgroundPaint = Paint()
      ..color = const Color(0xFF2A426E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      rect.deflate(strokeWidth / 2),
      0,
      6.28318,
      false,
      backgroundPaint,
    );

    double currentAngle = startAngle;

    void drawSegment(double fraction, Color color) {
      if (fraction <= 0) return;
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final sweep = 6.28318 * fraction;
      canvas.drawArc(
        rect.deflate(strokeWidth / 2),
        currentAngle,
        sweep,
        false,
        paint,
      );
      currentAngle += sweep;
    }

    drawSegment(positiveFraction, const Color(0xFF7FB34D));
    drawSegment(guidanceFraction, const Color(0xFFE7C15A));
    drawSegment(quietFraction, const Color(0xFF4599DD));
  }

  @override
  bool shouldRepaint(covariant _InsightDonutPainter oldDelegate) {
    return oldDelegate.positiveFraction != positiveFraction ||
        oldDelegate.guidanceFraction != guidanceFraction ||
        oldDelegate.quietFraction != quietFraction;
  }
}

class _InsightKeyDot extends StatelessWidget {
  final Color color;
  final String label;

  const _InsightKeyDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}

class ParentExploreJourneyScreen extends StatelessWidget {
  const ParentExploreJourneyScreen({
    super.key,
    required this.child,
    required this.parentUid,
  });

  final ParentChildProfile child;
  final String parentUid;

  @override
  Widget build(BuildContext context) {
    return NatterScreenScaffold(
      worldStage: NatterWorldStage.parentMorning,
      onBack: () {
        Navigator.pop(context);
      },
      showLogo: true,
      logoSize: 42,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),

          NatterScreenHeader(
            title: 'Explore ${child.name}’s journey',
            subtitle:
                'Choose an area when you want to understand a little more.',
            compact: true,
          ),

          const SizedBox(height: 30),

          NatterJourneyLinkCard(
            title: 'Digital Readiness',
            subtitle:
                'See how confidence and communication are developing over time.',
            icon: Icons.description_rounded,
            accent: NatterBrand.yellow,
            glow: NatterGlowTone.hope,
            onTap: () {
              Navigator.push(
                context,
                calmRoute(DigitalReadinessReportScreen(child: child)),
              );
            },
          ),

          const SizedBox(height: 12),

          NatterJourneyLinkCard(
            title: 'Friendships',
            subtitle: 'Explore how each friendship is growing over time.',
            icon: Icons.timeline_rounded,
            accent: NatterBrand.green,
            glow: NatterGlowTone.grow,
            onTap: () {
              Navigator.push(
                context,
                calmRoute(ParentFriendshipsScreen(child: child)),
              );
            },
          ),

          const SizedBox(height: 12),

          NatterJourneyLinkCard(
            title: 'Guidance & Growth',
            subtitle:
                'Look more closely at recent learning, support and positive progress.',
            icon: Icons.auto_awesome_rounded,
            accent: Colors.white,
            glow: NatterGlowTone.connect,
            onTap: () {
              Navigator.push(
                context,
                calmRoute(
                  ParentGuidanceGrowthScreen(
                    child: child,
                    parentUid: parentUid,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 12),

          NatterJourneyLinkCard(
            title: 'Rules & Quiet Time',
            subtitle: 'Review family settings and gentle safeguards.',
            icon: Icons.shield_rounded,
            accent: Colors.white,
            glow: NatterGlowTone.protect,
            onTap: () {
              Navigator.push(
                context,
                calmRoute(
                  ParentRulesScreen(
                    parentId: parentUid,
                    childId: child.childId,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 60),
        ],
      ),
    );
  }
}

class _GuidanceLearningInAction extends StatelessWidget {
  const _GuidanceLearningInAction({
    required this.child,
    required this.parentUid,
  });

  final ParentChildProfile child;
  final String parentUid;

  Stream<QuerySnapshot<Map<String, dynamic>>> _signalsStream() {
    return FirebaseFirestore.instance
        .collection('parents')
        .doc(parentUid)
        .collection('children')
        .doc(child.childId)
        .collection('signals')
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots();
  }

  String _titleFor(String context) {
    switch (context) {
      case 'rewrite_used':
        return 'A kinder choice after guidance';

      case 'pause_respected':
        return 'Space before replying';

      default:
        return 'Learning in action';
    }
  }

  String _messageFor(String context) {
    switch (context) {
      case 'rewrite_used':
        return 'Natter offered a chance to rethink a message, and '
            '${child.name} chose a kinder rewrite.';

      case 'pause_respected':
        return 'Natter created a short pause before another message '
            'could be sent, giving ${child.name} time and space before '
            'messaging could continue.';

      default:
        return '${child.name} responded positively to support from Natter.';
    }
  }

  IconData _iconFor(String context) {
    switch (context) {
      case 'rewrite_used':
        return Icons.edit_note_rounded;

      case 'pause_respected':
        return Icons.self_improvement_rounded;

      default:
        return Icons.auto_awesome_rounded;
    }
  }

  Color _accentFor(String context) {
    switch (context) {
      case 'rewrite_used':
        return NatterBrand.green;

      case 'pause_respected':
        return NatterBrand.yellow;

      default:
        return Colors.white;
    }
  }

  NatterGlowTone _glowFor(String context) {
    switch (context) {
      case 'rewrite_used':
        return NatterGlowTone.grow;

      case 'pause_respected':
        return NatterGlowTone.hope;

      default:
        return NatterGlowTone.grow;
    }
  }

  Widget _momentCard(String context) {
    final accent = _accentFor(context);
    final glow = _glowFor(context);

    return NatterSurface(
      style: NatterSurfaceStyle.quiet,
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NatterIconBadge(
            icon: _iconFor(context),
            accent: accent,
            glow: glow,
            size: 42,
            iconSize: 19,
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _titleFor(context),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    height: 1.3,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  _messageFor(context),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.70),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _signalsStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: NatterBrand.green,
              ),
            ),
          );
        }

        if (snapshot.hasError) {
          return const NatterEmptyState(
            title: 'Learning moments are unavailable right now',
            message: 'Natter will try to show this picture again shortly.',
            icon: Icons.sync_rounded,
            accent: Colors.white,
            glow: NatterGlowTone.grow,
            compact: true,
          );
        }

        final docs = snapshot.data?.docs ?? const [];

        final latestByContext =
            <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};

        for (final doc in docs) {
          final context = (doc.data()['context'] ?? '').toString();

          if (context != 'rewrite_used' && context != 'pause_respected') {
            continue;
          }

          latestByContext.putIfAbsent(context, () => doc);
        }

        final moments = latestByContext.keys.toList();

        if (moments.isEmpty) {
          return const NatterEmptyState(
            title: 'Learning moments will appear here',
            message:
                'When guidance is followed by a calmer, kinder or '
                'more thoughtful choice, Natter will reflect that '
                'progress here.',
            icon: Icons.auto_awesome_rounded,
            accent: NatterBrand.green,
            glow: NatterGlowTone.grow,
            compact: true,
          );
        }

        return Column(
          children: [
            for (var i = 0; i < moments.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),

              _momentCard(moments[i]),
            ],
          ],
        );
      },
    );
  }
}

class ParentGuidanceGrowthScreen extends StatelessWidget {
  const ParentGuidanceGrowthScreen({
    super.key,
    required this.child,
    required this.parentUid,
  });

  final ParentChildProfile child;
  final String parentUid;

  @override
  Widget build(BuildContext context) {
    return NatterScreenScaffold(
      worldStage: NatterWorldStage.parentMorning,
      onBack: () {
        Navigator.pop(context);
      },
      showLogo: true,
      logoSize: 42,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),

          NatterScreenHeader(
            title: 'Guidance & Growth',
            subtitle:
                'See how Natter’s support is helping ${child.name} '
                'practise healthier choices.',
            compact: true,
          ),

          const SizedBox(height: 28),

          NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(22),
            borderRadius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NatterSectionHeader(
                  title: 'Learning in action',
                  subtitle:
                      'The moments that matter are the ones where support '
                      'helps a healthier choice take shape.',
                ),

                const SizedBox(height: 18),

                _GuidanceLearningInAction(child: child, parentUid: parentUid),
              ],
            ),
          ),

          const SizedBox(height: 60),
        ],
      ),
    );
  }
}

class ParentChildDetailScreen extends StatelessWidget {
  final ParentChildProfile child;

  const ParentChildDetailScreen({super.key, required this.child});

  String _signalTitle(AlertEvent event) {
    switch (event.type) {
      case AlertType.contactRequest:
        return 'Connection moment';
      case AlertType.quietHours:
        return 'Quiet hours';
      case AlertType.blockedWord:
        return 'Tricky message';
      case AlertType.safetyCoach:
        return 'Gentle guidance';
    }
  }

  IconData _signalIcon(AlertEvent event) {
    switch (event.type) {
      case AlertType.contactRequest:
        return Icons.people_alt_rounded;
      case AlertType.quietHours:
        return Icons.nightlight_round;
      case AlertType.blockedWord:
        return Icons.favorite_rounded;
      case AlertType.safetyCoach:
        return Icons.lightbulb_rounded;
    }
  }

  String _signalMessage(AlertEvent event) {
    final raw = event.message.toLowerCase();

    if (event.type == AlertType.quietHours) {
      return 'Your child tried to use Natter during quiet hours.';
    }

    if (raw.contains('blocked') && raw.contains('conversation')) {
      return 'Your child chose to block a conversation.';
    }

    if (event.type == AlertType.blockedWord) {
      return 'Your child came across a message that needed extra care.';
    }

    if (event.type == AlertType.contactRequest) {
      return 'A friendship step happened that may need your attention.';
    }

    if (event.type == AlertType.safetyCoach) {
      return 'Your child was gently guided to rethink a message.';
    }

    return 'A gentle signal was recorded for your child.';
  }

  String _softWhen(AlertEvent event) {
    final now = DateTime.now();
    final difference = now.difference(event.time);

    if (difference.inMinutes < 5) {
      return 'Just now';
    }

    if (difference.inMinutes < 60) {
      return 'Earlier today';
    }

    if (difference.inHours < 24) {
      return 'Today';
    }

    if (difference.inHours < 48) {
      return 'Yesterday';
    }

    if (difference.inDays < 7) {
      return 'Recently';
    }

    return 'Last week';
  }

  List<AlertEvent> _signalsForChild(AppState state) {
    return state.alerts
        .where((event) {
          final msg = event.message.toLowerCase();
          final childName = child.name.toLowerCase();

          if (msg.contains(childName)) return true;

          // Keep quiet-hours and message-care style signals visible at child level
          // even when older events were logged without child names.
          return event.type == AlertType.quietHours ||
              event.type == AlertType.blockedWord ||
              event.type == AlertType.safetyCoach;
        })
        .toList()
        .reversed
        .toList();
  }

  List<String> _patternsForChild(List<AlertEvent> signals) {
    final quietHoursCount = signals
        .where((s) => s.type == AlertType.quietHours)
        .length;

    final guidanceCount = signals
        .where(
          (s) =>
              s.type == AlertType.blockedWord ||
              s.type == AlertType.safetyCoach,
        )
        .length;

    final connectionCount = signals
        .where((s) => s.type == AlertType.contactRequest)
        .length;

    final items = <String>[];

    if (quietHoursCount > 0) {
      items.add(
        quietHoursCount == 1
            ? 'Evening habits: one reminder came up recently.'
            : 'Evening habits: a few reminders came up recently.',
      );
    }

    if (guidanceCount > 0) {
      items.add(
        guidanceCount == 1
            ? 'Message guidance: Natter helped with one tricky moment.'
            : 'Message guidance: Natter helped with a few tricky moments.',
      );
    }

    if (connectionCount > 0) {
      items.add(
        connectionCount == 1
            ? 'Connection: one friendship step happened recently.'
            : 'Connection: friendship activity is developing.',
      );
    }

    if (items.isEmpty) {
      items.add('Overall rhythm: things have felt calm recently.');
    }

    return items;
  }

  List<String> _supportSuggestionsForChild(List<AlertEvent> signals) {
    final quietHoursCount = signals
        .where((s) => s.type == AlertType.quietHours)
        .length;
    final trickyMessageCount = signals
        .where(
          (s) =>
              s.type == AlertType.blockedWord ||
              s.type == AlertType.safetyCoach,
        )
        .length;

    final suggestions = <String>[];

    if (quietHoursCount > 0) {
      suggestions.add('You might want to talk about winding down before bed.');
    }

    if (trickyMessageCount > 0) {
      suggestions.add(
        'Your child may be learning how to handle difficult messages online.',
      );
    }

    if (suggestions.isEmpty) {
      suggestions.add(
        'Things seem steady right now — a quiet check-in may still be helpful.',
      );
    }

    return suggestions;
  }

  Map<String, dynamic> _growthMomentDisplay(Map<String, dynamic> data) {
    final type = (data['type'] ?? '').toString();
    final context = (data['context'] ?? '').toString();

    if (type == 'pauseRespected' || context == 'pause_respected') {
      return {
        'title': 'Calm choice',
        'message':
            'A difficult moment was given time and space before continuing.',
        'icon': Icons.self_improvement_rounded,
      };
    }

    if (type == 'conversationRecovered' ||
        context == 'conversation_recovered') {
      return {
        'title': 'Friendship recovered',
        'message': 'A difficult friendship moment became calmer.',
        'icon': Icons.eco_rounded,
      };
    }

    if (context == 'rewrite_used') {
      return {
        'title': 'Kind rewrite',
        'message': 'A message was rewritten after coaching.',
        'icon': Icons.favorite_rounded,
      };
    }

    return {
      'title': 'Growth moment',
      'message': 'Your child showed a positive communication skill.',
      'icon': Icons.auto_awesome_rounded,
    };
  }

  List<String> _patternsForSignalDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final quietHoursCount = docs
        .where((d) => (d.data()['type'] ?? '') == 'quietHours')
        .length;

    final positiveCount = docs.where((d) {
      return (d.data()['category'] ?? '') == 'positive';
    }).length;

    final coachingCount = docs.where((d) {
      return (d.data()['category'] ?? '') == 'coaching';
    }).length;

    final guidanceCount = docs.where((d) {
      return (d.data()['category'] ?? '') == 'guidance';
    }).length;

    final rewriteCount = docs.where((d) {
      return (d.data()['context'] ?? '') == 'rewrite_used';
    }).length;

    final calmChoiceCount = docs.where((d) {
      return (d.data()['context'] ?? '') == 'pause_respected';
    }).length;

    final friendshipRecoveryCount = docs.where((d) {
      return (d.data()['context'] ?? '') == 'conversation_recovered';
    }).length;

    final blockedCount = docs.where((d) {
      final data = d.data();
      return data['type'] == 'blockedWord' ||
          data['context'] == 'message_blocked';
    }).length;

    final items = <String>[];

    if (positiveCount >= 3) {
      items.add(
        positiveCount == 1
            ? 'Growth: one positive digital choice was recorded recently.'
            : 'Growth: several positive digital choices were recorded recently.',
      );
    }

    if (rewriteCount >= 2) {
      items.add(
        rewriteCount == 1
            ? 'Reflection: one message was rewritten after coaching.'
            : 'Reflection: a few messages were rewritten after coaching.',
      );
    }

    if (friendshipRecoveryCount >= 1) {
      items.add(
        friendshipRecoveryCount == 1
            ? 'Friendship repair: one difficult moment became calmer.'
            : 'Friendship repair: difficult moments became calmer.',
      );
    }

    if (calmChoiceCount >= 1) {
      items.add(
        calmChoiceCount == 1
            ? 'Calm choices: one pause helped create space before replying.'
            : 'Calm choices: pauses helped create space before replying.',
      );
    }

    if (coachingCount >= 2) {
      items.add(
        coachingCount == 1
            ? 'Message coaching: Natter helped guide one tricky message.'
            : 'Message coaching: Natter helped guide a few tricky messages.',
      );
    }

    if (guidanceCount > 0 || blockedCount > 0) {
      items.add(
        blockedCount == 1
            ? 'Stronger guidance: one message was stopped before sending.'
            : 'Stronger guidance: some messages needed extra support before sending.',
      );
    }

    if (quietHoursCount > 0) {
      items.add(
        quietHoursCount == 1
            ? 'Evening habits: one quiet-hours reminder came up recently.'
            : 'Evening habits: a few quiet-hours reminders came up recently.',
      );
    }

    if (items.isEmpty) {
      items.add(
        'Overall rhythm: no support signals have been recorded recently.',
      );
    }

    return items.take(3).toList();
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _recentSignalDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final cutoff = DateTime.now().subtract(const Duration(days: 21));

    return docs.where((doc) {
      final timestamp = (doc.data()['createdAt'] as Timestamp?)?.toDate();

      return timestamp != null && timestamp.isAfter(cutoff);
    }).toList();
  }

  String _weeklySummaryText(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final positiveCount = docs.where((d) {
      return (d.data()['category'] ?? '').toString() == 'positive';
    }).length;

    final coachingCount = docs.where((d) {
      return (d.data()['category'] ?? '').toString() == 'coaching';
    }).length;

    final guidanceCount = docs.where((d) {
      return (d.data()['category'] ?? '').toString() == 'guidance';
    }).length;

    final quietCount = docs.where((d) {
      return (d.data()['type'] ?? '').toString() == 'quietHours';
    }).length;

    final rewriteCount = docs.where((d) {
      return (d.data()['context'] ?? '').toString() == 'rewrite_used';
    }).length;

    final recoveryCount = docs.where((d) {
      return (d.data()['context'] ?? '').toString() == 'conversation_recovered';
    }).length;

    final calmChoiceCount = docs.where((d) {
      return (d.data()['context'] ?? '').toString() == 'pause_respected';
    }).length;

    final sentences = <String>[];

    if (positiveCount >= 3) {
      sentences.add(
        '${child.name} showed several positive communication skills recently, including moments of reflection, calm and friendship repair.',
      );
    } else if (positiveCount > 0) {
      sentences.add(
        '${child.name} showed some positive digital communication choices recently.',
      );
    } else {
      sentences.add(
        'Things have been fairly quiet recently, with no major growth moments recorded yet.',
      );
    }

    if (rewriteCount > 0) {
      sentences.add(
        'Natter noticed that ${child.name} chose a kinder rewrite when prompted.',
      );
    }

    if (recoveryCount > 0) {
      sentences.add(
        'A difficult friendship moment became calmer, which is a positive sign of repair.',
      );
    }

    if (calmChoiceCount > 0) {
      sentences.add(
        'There were signs that taking time and space helped a conversation settle.',
      );
    }

    if (coachingCount > 0) {
      sentences.add(
        'Natter also provided coaching during a few tricky message moments.',
      );
    }

    if (guidanceCount > 0) {
      sentences.add('Some messages needed stronger support before being sent.');
    }

    if (quietCount > 0) {
      sentences.add(
        'Quiet-time reminders also came up, which may be worth checking in on gently.',
      );
    }

    return sentences.take(4).join(' ');
  }

  String _recentGlanceSummary(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final positiveCount = docs.where((d) {
      return (d.data()['category'] ?? '').toString() == 'positive';
    }).length;

    final coachingCount = docs.where((d) {
      return (d.data()['category'] ?? '').toString() == 'coaching';
    }).length;

    final guidanceCount = docs.where((d) {
      return (d.data()['category'] ?? '').toString() == 'guidance';
    }).length;

    final rewriteCount = docs.where((d) {
      return (d.data()['context'] ?? '').toString() == 'rewrite_used';
    }).length;

    final recoveryCount = docs.where((d) {
      return (d.data()['context'] ?? '').toString() == 'conversation_recovered';
    }).length;

    final calmChoiceCount = docs.where((d) {
      return (d.data()['context'] ?? '').toString() == 'pause_respected';
    }).length;

    final positiveDetails = <String>[];

    if (rewriteCount > 0) {
      positiveDetails.add('choosing a kinder rewrite');
    }

    if (recoveryCount > 0) {
      positiveDetails.add(
        'helping a difficult friendship moment become calmer',
      );
    }

    if (calmChoiceCount > 0) {
      positiveDetails.add('taking time before replying');
    }

    String firstSentence;

    if (positiveDetails.isNotEmpty) {
      firstSentence =
          '${child.name} showed positive communication growth recently, including ${positiveDetails.first}.';
    } else if (positiveCount > 0) {
      firstSentence =
          '${child.name} showed some positive digital communication choices recently.';
    } else {
      firstSentence =
          'Things have been fairly settled recently, with no major growth moments recorded yet.';
    }

    final supportCount = coachingCount + guidanceCount;

    String secondSentence;

    if (supportCount >= 3) {
      secondSentence =
          'There were also a few moments where Natter offered extra guidance.';
    } else if (supportCount > 0) {
      secondSentence =
          'Natter also offered a little guidance when it was helpful.';
    } else {
      secondSentence = 'There has been little need for extra guidance.';
    }

    return '$firstSentence $secondSentence';
  }

  List<String> _supportIdeasForSignalDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final quietHoursCount = docs
        .where((d) => (d.data()['type'] ?? '') == 'quietHours')
        .length;

    final positiveCount = docs.where((d) {
      return (d.data()['category'] ?? '') == 'positive';
    }).length;

    final protectedDeliveryCount = docs.where((d) {
      return (d.data()['context'] ?? '') == 'sent_with_protected_delivery';
    }).length;

    final blockedCount = docs.where((d) {
      final data = d.data();
      return data['type'] == 'blockedWord' ||
          data['context'] == 'message_blocked';
    }).length;

    final burstCount = docs.where((d) {
      return (d.data()['context'] ?? '') == 'message_burst';
    }).length;

    final repeatedTargetingCount = docs.where((d) {
      return (d.data()['context'] ?? '') == 'repeated_targeting';
    }).length;

    final continuedTargetingCount = docs.where((d) {
      return (d.data()['context'] ?? '') == 'continued_targeting';
    }).length;

    final suggestions = <String>[];

    if (continuedTargetingCount > 0) {
      suggestions.add(
        'You might ask: “Has any friendship felt difficult recently?”',
      );
    }

    if (repeatedTargetingCount > 0) {
      suggestions.add(
        'You might gently check whether one friendship needs a little extra care.',
      );
    }

    if (blockedCount > 0) {
      suggestions.add(
        'A calm conversation about how messages can affect others may be helpful.',
      );
    }

    if (protectedDeliveryCount >= 2) {
      suggestions.add(
        'You might ask: “Was anything hard to say kindly today?”',
      );
    }

    if (burstCount > 0) {
      suggestions.add(
        'You might ask: “Was something feeling urgent or frustrating today?”',
      );
    }

    if (quietHoursCount > 0) {
      suggestions.add(
        'You might want to talk about healthy routines and winding down before bed.',
      );
    }

    if (positiveCount >= 3) {
      suggestions.add(
        'You might celebrate some positive digital choices your child made recently.',
      );
    }

    if (suggestions.isEmpty) {
      suggestions.add(
        'No support signals have been recorded recently. A gentle check-in can still help your child feel supported.',
      );
    }

    return suggestions.take(3).toList();
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> _growthMomentDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return docs.where((doc) {
      final data = doc.data();
      return (data['category'] ?? '').toString() == 'positive';
    }).toList();
  }

  Widget _glanceCard({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      width: 150,
      height: 96,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 10, color: Colors.white.withOpacity(0.6)),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 16,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, double> _insightFractions(List<AlertEvent> signals) {
    final quietCount = signals
        .where((s) => s.type == AlertType.quietHours)
        .length
        .toDouble();
    final guidanceCount = signals
        .where(
          (s) =>
              s.type == AlertType.blockedWord ||
              s.type == AlertType.safetyCoach,
        )
        .length
        .toDouble();

    double positiveCount = 1.0;

    if (signals.isEmpty) {
      positiveCount = 3.0;
    } else {
      positiveCount = (signals.length * 0.8).clamp(1, 6).toDouble();
    }

    final total = positiveCount + guidanceCount + quietCount;

    return {
      'positive': positiveCount / total,
      'guidance': guidanceCount / total,
      'quiet': quietCount / total,
    };
  }

  Widget _heroBadge({required String text, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }

  String _weeklyTone({
    required int quiet,
    required int guidance,
    required int connection,
  }) {
    final total = quiet + guidance + connection;

    if (total == 0) return 'calm';

    if (quiet > guidance && quiet >= 2) return 'restless';

    if (guidance >= 2) return 'learning';

    if (connection >= 2 && guidance == 0 && quiet == 0) return 'positive';

    return 'mixed';
  }

  String _insightHeadline({
    required int quiet,
    required int guidance,
    required int connection,
  }) {
    final tone = _weeklyTone(
      quiet: quiet,
      guidance: guidance,
      connection: connection,
    );

    switch (tone) {
      case 'calm':
        return 'Things have felt calm this week.';
      case 'positive':
        return 'Lots of positive connection moments this week.';
      case 'learning':
        return 'A few moments of learning and guidance came up.';
      case 'restless':
        return 'A slightly unsettled rhythm this week.';
      case 'mixed':
      default:
        return 'A mix of different moments this week.';
    }
  }

  Map<String, double> _buildInsightFractions({
    required int quiet,
    required int guidance,
    required int positive,
  }) {
    final positiveWithBaseline = positive > 0 ? positive + 2 : 2;

    final total = quiet + guidance + positiveWithBaseline;

    if (total == 0) {
      return {'positive': 1, 'guidance': 0, 'quiet': 0};
    }

    return {
      'positive': positiveWithBaseline / total,
      'guidance': guidance / total,
      'quiet': quiet / total,
    };
  }

  List<String> _supportIdeas({required int quiet, required int guidance}) {
    final ideas = <String>[];

    if (quiet > 0) {
      ideas.add('You might talk together about winding down before bed.');
    }

    if (guidance > 0) {
      ideas.add('Your child may be learning how to handle tricky messages.');
    }

    if (ideas.isEmpty) {
      ideas.add('Things seem steady — a gentle check-in can still help.');
    }

    return ideas;
  }

  BoxDecoration _outerSectionDecoration({List<BoxShadow>? boxShadow}) {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.08),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withOpacity(0.10), width: 1),
      boxShadow: boxShadow,
    );
  }

  BoxDecoration _innerCardDecoration({Color color = const Color(0xFF2A426E)}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withOpacity(0.06), width: 1),
    );
  }

  DateTime _mostRecentSundayEvening() {
    final now = DateTime.now();

    final daysSinceSunday = now.weekday % 7;
    final sunday = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: daysSinceSunday));

    return DateTime(
      sunday.year,
      sunday.month,
      sunday.day,
      18, // 6:00 PM
    );
  }

  bool _shouldShowWeeklyNote() {
    final now = DateTime.now();
    final release = _mostRecentSundayEvening();
    final expiry = release.add(const Duration(days: 2));

    return now.isAfter(release) && now.isBefore(expiry);
  }

  String _weeklyNoteText({
    required int quiet,
    required int guidance,
    required int connection,
  }) {
    if (quiet == 0 && guidance == 0 && connection == 0) {
      return 'This week felt calm overall.';
    }

    if (guidance > 0 && quiet == 0) {
      return 'This week brought a few learning moments.';
    }

    if (quiet > 0 && guidance == 0) {
      return 'This week included a few quiet-time reminders.';
    }

    if (connection > 0 && guidance == 0 && quiet == 0) {
      return 'This week included some positive connection moments.';
    }

    return 'This week brought a mix of connection, learning, and reflection.';
  }

  Map<String, int> _signalCountsFromDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final quiet = docs.where((d) {
      return (d.data()['type'] ?? '') == 'quietHours';
    }).length;

    final guidance = docs.where((d) {
      final type = (d.data()['type'] ?? '').toString();
      return type == 'blockedWord' || type == 'safetyCoach';
    }).length;

    return {
      'quiet': quiet,
      'guidance': guidance,
      'connection': 0,
      'total': docs.length,
    };
  }

  Widget _recentGlanceSection({
    required Stream<QuerySnapshot<Map<String, dynamic>>> signalsStream,
    required Stream<DocumentSnapshot<Map<String, dynamic>>> childDocStream,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: signalsStream,
      builder: (context, signalSnapshot) {
        if (signalSnapshot.connectionState == ConnectionState.waiting) {
          return NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(22),
            borderRadius: 28,
            child: const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        if (signalSnapshot.hasError) {
          return NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(22),
            borderRadius: 28,
            child: NatterEmptyState(
              title: 'Couldn’t load the latest picture',
              message:
                  '${child.name}’s recent journey will appear here when the connection is restored.',
              icon: Icons.cloud_off_rounded,
              accent: Colors.white,
              compact: true,
            ),
          );
        }

        final allDocs = signalSnapshot.data?.docs ?? [];
        final recentDocs = _recentSignalDocs(allDocs);

        final signalCounts = _signalCountsFromDocs(recentDocs);

        final quietCount = signalCounts['quiet'] ?? 0;
        final guidanceCount = signalCounts['guidance'] ?? 0;

        final positiveCount = recentDocs.where((doc) {
          return (doc.data()['category'] ?? '').toString() == 'positive';
        }).length;

        final insight = _buildInsightFractions(
          quiet: quietCount,
          guidance: guidanceCount,
          positive: positiveCount,
        );

        final summary = _recentGlanceSummary(recentDocs);

        final supportIdeas = _supportIdeasForSignalDocs(recentDocs);

        final nextStep = supportIdeas.isNotEmpty
            ? supportIdeas.first
            : 'A gentle check-in can help your child feel supported.';

        return NatterSurface(
          style: NatterSurfaceStyle.primary,
          padding: const EdgeInsets.all(22),
          borderRadius: 28,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Recent at a glance',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 7),

              Text(
                'A quick view of ${child.name}’s recent digital journey.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.68),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 22),

              Center(
                child: SizedBox(
                  width: 142,
                  height: 142,
                  child: CustomPaint(
                    painter: _InsightDonutPainter(
                      positiveFraction: insight['positive']!,
                      guidanceFraction: insight['guidance']!,
                      quietFraction: insight['quiet']!,
                    ),
                    child: Center(
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.06),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.auto_awesome_rounded,
                          color: Colors.white,
                          size: 27,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              const Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _InsightKeyDot(color: Color(0xFF7FB34D), label: 'Growth'),
                    _InsightKeyDot(color: Color(0xFFE7C15A), label: 'Guidance'),
                    _InsightKeyDot(
                      color: Color(0xFF4599DD),
                      label: 'Quiet Time',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              NatterSurface(
                style: NatterSurfaceStyle.quiet,
                padding: const EdgeInsets.all(18),
                borderRadius: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NatterIconBadge(
                          icon: Icons.eco_rounded,
                          accent: NatterBrand.green,
                          size: 36,
                          iconSize: 18,
                        ),

                        const SizedBox(width: 11),

                        const Expanded(
                          child: Text(
                            'The bigger picture',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(
                      summary,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.76),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.48,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              NatterSurface(
                style: NatterSurfaceStyle.secondary,
                padding: const EdgeInsets.all(16),
                borderRadius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const NatterIconBadge(
                          icon: Icons.lightbulb_rounded,
                          accent: NatterBrand.yellow,
                          glow: NatterGlowTone.hope,
                          size: 42,
                          iconSize: 20,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'A gentle next step',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    Text(
                      nextStep,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.78),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: childDocStream,
                builder: (context, childSnapshot) {
                  final data = childSnapshot.data?.data() ?? {};
                  final quietTimeOn = data['quietHoursEnabled'] == true;

                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      NatterStatusPill(
                        label: '$positiveCount growth',
                        tone: NatterStatusTone.positive,
                        icon: Icons.eco_rounded,
                      ),

                      NatterStatusPill(
                        label: '$guidanceCount guidance',
                        tone: NatterStatusTone.neutral,
                        icon: Icons.lightbulb_rounded,
                      ),

                      NatterStatusPill(
                        label: quietTimeOn ? 'Quiet Time on' : 'Quiet Time off',
                        tone: NatterStatusTone.neutral,
                        icon: Icons.nightlight_round,
                        glow: quietTimeOn ? NatterGlowTone.protect : null,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _childSnapshotSection({
    required Stream<QuerySnapshot<Map<String, dynamic>>> signalsStream,
    required Stream<DocumentSnapshot<Map<String, dynamic>>> childDocStream,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: signalsStream,
      builder: (context, signalSnapshot) {
        if (signalSnapshot.connectionState == ConnectionState.waiting) {
          return NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(22),
            borderRadius: 28,
            child: const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        if (signalSnapshot.hasError) {
          return NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(22),
            borderRadius: 28,
            child: NatterEmptyState(
              title: 'Couldn’t load the latest picture',
              message:
                  '${child.name}’s recent journey will appear here when the connection is restored.',
              icon: Icons.cloud_off_rounded,
              accent: Colors.white,
              compact: true,
            ),
          );
        }

        final allDocs = signalSnapshot.data?.docs ?? [];
        final recentDocs = _recentSignalDocs(allDocs);

        final signalCounts = _signalCountsFromDocs(recentDocs);
        final quietCount = signalCounts['quiet'] ?? 0;
        final guidanceCount = signalCounts['guidance'] ?? 0;

        final positiveCount = recentDocs.where((doc) {
          return (doc.data()['category'] ?? '').toString() == 'positive';
        }).length;

        final isSettled =
            positiveCount == 0 && guidanceCount == 0 && quietCount == 0;

        final insight = isSettled
            ? {'positive': 0.0, 'guidance': 0.0, 'quiet': 0.0}
            : _buildInsightFractions(
                quiet: quietCount,
                guidance: guidanceCount,
                positive: positiveCount,
              );

        final summary = isSettled
            ? 'Things have been fairly settled recently. '
                  'Natter hasn’t needed to offer much extra guidance.'
            : _recentGlanceSummary(recentDocs);

        final supportIdeas = _supportIdeasForSignalDocs(recentDocs);

        final nextStep = isSettled
            ? 'Things have been fairly settled recently. '
                  'A simple check-in can help keep conversations open.'
            : supportIdeas.isNotEmpty
            ? supportIdeas.first
            : 'A gentle check-in can help your child feel supported.';

        return NatterSurface(
          style: NatterSurfaceStyle.primary,
          padding: const EdgeInsets.all(22),
          borderRadius: 28,
          child: Column(
            children: [
              NatterStatusPill(
                label: 'Connected',
                tone: NatterStatusTone.positive,
                icon: Icons.link_rounded,
                glow: NatterGlowTone.connect,
              ),

              const SizedBox(height: 14),

              Center(
                child: SizedBox(
                  width: 136,
                  height: 136,
                  child: CustomPaint(
                    painter: _InsightDonutPainter(
                      positiveFraction: insight['positive']!,
                      guidanceFraction: insight['guidance']!,
                      quietFraction: insight['quiet']!,
                    ),
                    child: Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF31486F).withOpacity(0.92),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.10),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          child.name.isNotEmpty
                              ? child.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Growing confidence online',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.90),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 10),

              const Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _InsightKeyDot(color: Color(0xFF7FB34D), label: 'Growth'),
                    _InsightKeyDot(color: Color(0xFFE7C15A), label: 'Guidance'),
                    _InsightKeyDot(
                      color: Color(0xFF4599DD),
                      label: 'Quiet Time',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              NatterSurface(
                style: NatterSurfaceStyle.quiet,
                padding: const EdgeInsets.all(18),
                borderRadius: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NatterIconBadge(
                          icon: Icons.eco_rounded,
                          accent: NatterBrand.green,
                          size: 36,
                          iconSize: 18,
                        ),
                        const SizedBox(width: 11),
                        const Expanded(
                          child: Text(
                            'The bigger picture',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(
                      summary,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.76),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.48,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              NatterSurface(
                style: NatterSurfaceStyle.quiet,
                padding: const EdgeInsets.all(18),
                borderRadius: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        NatterIconBadge(
                          icon: Icons.lightbulb_rounded,
                          accent: NatterBrand.yellow,
                          size: 36,
                          iconSize: 18,
                        ),
                        const SizedBox(width: 11),
                        const Expanded(
                          child: Text(
                            'A gentle next step',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Text(
                      nextStep,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.76),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.48,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: childDocStream,
                builder: (context, childSnapshot) {
                  final data = childSnapshot.data?.data() ?? {};
                  final quietTimeOn = data['quietHoursEnabled'] == true;

                  return Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      NatterStatusPill(
                        label: '$positiveCount growth',
                        tone: NatterStatusTone.positive,
                        icon: Icons.eco_rounded,
                      ),

                      NatterStatusPill(
                        label: '$guidanceCount guidance',
                        tone: NatterStatusTone.neutral,
                        icon: Icons.lightbulb_rounded,
                      ),

                      NatterStatusPill(
                        label: quietTimeOn ? 'Quiet Time on' : 'Quiet Time off',
                        tone: NatterStatusTone.neutral,
                        icon: Icons.nightlight_round,
                        glow: quietTimeOn ? NatterGlowTone.protect : null,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _exploreJourneySection({
    required BuildContext context,
    required String parentUid,
  }) {
    return NatterJourneyLinkCard(
      title: 'Explore ${child.name}’s journey',
      subtitle: 'Friendships, growth, readiness and settings.',
      icon: Icons.explore_rounded,
      accent: Colors.white,
      glow: NatterGlowTone.connect,
      compact: true,
      onTap: () {
        Navigator.push(
          context,
          calmRoute(
            ParentExploreJourneyScreen(child: child, parentUid: parentUid),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final parentUid = FirebaseAuth.instance.currentUser?.uid;

    if (parentUid == null) {
      return const ParentBrandScaffold(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final signalsStream = FirebaseFirestore.instance
        .collection('parents')
        .doc(parentUid)
        .collection('children')
        .doc(child.childId)
        .collection('signals')
        .orderBy('createdAt', descending: true)
        .snapshots();

    final quietCount = 0;
    final guidanceCount = 0;
    final connectionCount = 0;

    final showWeeklyNote = false;

    final weeklyNoteText = '';

    final patterns = <String>[];

    final insightHeadline = '';

    final insight = {'positive': 1.0, 'guidance': 0.0, 'quiet': 0.0};

    final suggestions = <String>[];

    final pendingCount = 0;
    final signalCount = 0;

    final childDocStream = FirebaseFirestore.instance
        .collection('parents')
        .doc(parentUid)
        .collection('children')
        .doc(child.childId)
        .snapshots();

    if (!child.linkedDevice) {
      return NatterScreenScaffold(
        worldStage: NatterWorldStage.parentMorning,
        onBack: () {
          Navigator.pop(context);
        },
        showLogo: true,
        logoSize: 42,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),

            NatterScreenHeader(
              title: '${child.name}’s space',
              subtitle:
                  'Their Natter journey will begin whenever they’re ready.',
              compact: true,
            ),

            const SizedBox(height: 34),

            NatterEmptyState(
              icon: Icons.link_rounded,
              accent: Colors.white,
              glow: NatterGlowTone.connect,
              title: '${child.name} hasn’t connected their device yet.',
              message:
                  'Once they enter their Natter Code and begin using '
                  'Natter, this space will gently reflect their '
                  'friendships, progress and support moments.',
              action: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NatterStatusPill(
                    label: 'Waiting to connect',
                    tone: NatterStatusTone.neutral,
                    icon: Icons.schedule_rounded,
                    glow: NatterGlowTone.connect,
                  ),

                  const SizedBox(height: 18),

                  NatterSurface(
                    style: NatterSurfaceStyle.primary,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 18,
                    ),
                    borderRadius: 20,
                    child: Column(
                      children: [
                        Text(
                          '${child.name}’s Natter Code',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.64),
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 10),

                        SelectableText(
                          child.accessCode,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                          ),
                        ),

                        const SizedBox(height: 9),

                        Text(
                          'Enter this code on the device '
                          '${child.name} will use.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.58),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 80),
          ],
        ),
      );
    }

    return NatterScreenScaffold(
      worldStage: NatterWorldStage.parentMorning,
      onBack: () {
        Navigator.pop(context);
      },
      showLogo: true,
      logoSize: 42,
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),

            NatterScreenHeader(
              title: '${child.name}’s space',
              subtitle: 'A calm view of how ${child.name} is growing online.',
              compact: true,
            ),

            const SizedBox(height: 24),

            _childSnapshotSection(
              signalsStream: signalsStream,
              childDocStream: childDocStream,
            ),

            const SizedBox(height: 18),

            _exploreJourneySection(context: context, parentUid: parentUid),

            const SizedBox(height: 18),

            StreamBuilder<List<ChildContactRequest>>(
              stream: AppStateScope.of(context)
                  .incomingFriendRequestsForParentChildStream(
                    parentId: FirebaseAuth.instance.currentUser!.uid,
                    childId: child.childId,
                    status: 'pending',
                  ),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return NatterSurface(
                    style: NatterSurfaceStyle.quiet,
                    padding: const EdgeInsets.all(18),
                    borderRadius: 24,
                    child: Text(
                      'Could not load requests: ${snapshot.error}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.78),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return NatterSurface(
                    style: NatterSurfaceStyle.quiet,
                    padding: const EdgeInsets.all(18),
                    borderRadius: 24,
                    child: const Center(child: CircularProgressIndicator()),
                  );
                }

                final requests = snapshot.data ?? [];

                if (requests.isEmpty) {
                  return const SizedBox.shrink();
                }

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: NatterBrand.blue.withOpacity(0.22),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: NatterBrand.blue.withOpacity(0.10),
                        blurRadius: 18,
                        spreadRadius: 1,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const NatterIconBadge(
                            icon: Icons.people_alt_rounded,
                            accent: Colors.white,
                            glow: NatterGlowTone.connect,
                            size: 40,
                            iconSize: 19,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Pending requests',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      ...requests.map((request) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.055),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: NatterBrand.blue.withOpacity(0.14),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      request.requesterChildName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Wants to add this child as a friend',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.68),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 8),

                              TextButton(
                                onPressed: () async {
                                  await AppStateScope.of(
                                    context,
                                  ).approveFriendRequestViaFunction(
                                    requestId: request.id,
                                  );
                                },
                                child: const Text(
                                  'Approve',
                                  style: TextStyle(
                                    color: NatterBrand.blue,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),

                              TextButton(
                                onPressed: () async {
                                  await AppStateScope.of(
                                    context,
                                  ).blockFriendRequestViaFunction(
                                    requestId: request.id,
                                  );
                                },
                                child: Text(
                                  'Block',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.62),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class ParentFriendshipsScreen extends StatefulWidget {
  final ParentChildProfile child;

  const ParentFriendshipsScreen({super.key, required this.child});

  String get childId => child.childId;

  @override
  State<ParentFriendshipsScreen> createState() =>
      _ParentFriendshipsScreenState();
}

class _ParentFriendshipsScreenState extends State<ParentFriendshipsScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _friendshipsStream;

  @override
  void initState() {
    super.initState();

    _friendshipsStream = FirebaseFirestore.instance
        .collection('friendships')
        .where('childIds', arrayContains: widget.childId)
        .snapshots();
  }

  String _friendNameFromData(Map<String, dynamic> data) {
    final children = data['children'];

    if (children is Map) {
      for (final entry in children.entries) {
        if (entry.key.toString() == widget.childId) continue;

        final childData = entry.value;
        if (childData is Map && childData['name'] != null) {
          return childData['name'].toString();
        }
      }
    }

    return 'Friend';
  }

  String _relationshipSubtitle(Map<String, dynamic> data) {
    final stage = FriendshipStageRegistry.fromKey(
      (data['friendshipStage'] ?? 'growing').toString(),
    );

    return '${stage.emoji} ${stage.shortLabel}';
  }

  BoxDecoration _parentCardDecoration({double radius = 24}) {
    return BoxDecoration(
      color: const Color(0xFF21345C),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: Colors.white.withOpacity(0.10)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NatterScreenScaffold(
      worldStage: NatterWorldStage.parentMorning,
      onBack: () {
        Navigator.pop(context);
      },
      showLogo: true,
      logoSize: 42,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),

          NatterScreenHeader(
            title: 'Friendships',
            subtitle:
                'A calm view of ${widget.child.name}’s friendships and how each relationship is growing.',
            compact: true,
          ),

          const SizedBox(height: 24),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _friendshipsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = snapshot.data?.docs ?? [];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NatterSurface(
                    style: NatterSurfaceStyle.quiet,
                    padding: const EdgeInsets.all(18),
                    borderRadius: 22,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const NatterIconBadge(
                          icon: Icons.lock_rounded,
                          accent: Colors.white,
                          glow: NatterGlowTone.protect,
                          size: 40,
                          iconSize: 18,
                        ),

                        const SizedBox(width: 13),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Private by design',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),

                              const SizedBox(height: 5),

                              Text(
                                'Natter shows how ${widget.child.name}’s friendships grow '
                                'without revealing private conversations.',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.72),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: ParentSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: ParentCardStyle.subtle(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (docs.isEmpty)
                          const NatterEmptyState(
                            title: 'Friendships will appear here',
                            message:
                                'When a friendship is approved, you’ll be able to see how that relationship grows over time.',
                            icon: Icons.people_alt_rounded,
                            accent: NatterBrand.blue,
                            glow: NatterGlowTone.connect,
                            compact: true,
                          )
                        else
                          ...docs.map((doc) {
                            final data = doc.data();
                            final friendName = _friendNameFromData(data);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: NatterJourneyLinkCard(
                                title: friendName,
                                subtitle: _relationshipSubtitle(data),
                                icon: Icons.people_alt_rounded,
                                accent: Colors.white,
                                surfaceGlow: NatterGlowTone.connect,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    calmRoute(
                                      ParentFriendshipJourneyScreen(
                                        childId: widget.childId,
                                        friendshipId: doc.id,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class ParentFriendshipJourneyScreen extends StatefulWidget {
  final String childId;
  final String friendshipId;

  const ParentFriendshipJourneyScreen({
    super.key,
    required this.childId,
    required this.friendshipId,
  });

  @override
  State<ParentFriendshipJourneyScreen> createState() =>
      _ParentFriendshipJourneyScreenState();
}

class _ParentFriendshipJourneyScreenState
    extends State<ParentFriendshipJourneyScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _momentsStream;
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _friendshipStream;

  IconData _journeyMomentIcon({
    required String type,
    required String storedIcon,
  }) {
    switch (type) {
      case 'friendship_begun':
        return Icons.group_add_rounded;

      case 'reconnected_friendship':
        return Icons.link_rounded;

      case 'friendship_growing':
        return Icons.eco_rounded;

      case 'one_month_together':
        return Icons.calendar_month_rounded;

      case 'first_repair_moment':
        return Icons.build_rounded;

      case 'recovering_friendship':
        return Icons.refresh_rounded;

      case 'growing_trust':
        return Icons.favorite_border_rounded;

      case 'consistent_kindness':
        return Icons.volunteer_activism_rounded;

      case 'there_when_it_mattered':
        return Icons.favorite_rounded;

      case 'trusted_friendship':
        return Icons.shield_rounded;

      case 'friendship_flourishing':
        return Icons.park_rounded;
    }

    // Fallback for older or future moment data.
    switch (storedIcon) {
      case 'link':
        return Icons.link_rounded;

      case 'calendar':
        return Icons.calendar_month_rounded;

      case 'heart':
        return Icons.favorite_rounded;

      case 'shield':
        return Icons.shield_rounded;

      case 'tree':
        return Icons.park_rounded;

      case 'sprout':
        return Icons.eco_rounded;

      default:
        return Icons.auto_awesome_rounded;
    }
  }

  Color _journeyMomentAccent({
    required String type,
    required String storedColour,
  }) {
    switch (type) {
      // CONNECT
      case 'friendship_begun':
      case 'reconnected_friendship':
        return NatterBrand.blue;

      // HOPE / REPAIR
      case 'one_month_together':
      case 'first_repair_moment':
      case 'recovering_friendship':
        return NatterBrand.yellow;

      // GROW
      case 'friendship_growing':
      case 'growing_trust':
      case 'consistent_kindness':
      case 'friendship_flourishing':
        return NatterBrand.green;

      // PROTECT / CARE
      case 'there_when_it_mattered':
      case 'trusted_friendship':
        return NatterBrand.pink;
    }

    // Fallback for older or future moment data.
    switch (storedColour) {
      case 'blue':
        return NatterBrand.blue;

      case 'gold':
      case 'yellow':
        return NatterBrand.yellow;

      case 'pink':
        return NatterBrand.pink;

      case 'purple':
        return NatterBrand.purple;

      case 'green':
      default:
        return NatterBrand.green;
    }
  }

  String _formatMomentDate(dynamic value) {
    if (value is! Timestamp) return '';

    final date = value.toDate();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  BoxDecoration _outerSectionDecoration() {
    return BoxDecoration(
      color: const Color(0xFF243A67),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withOpacity(0.10)),
    );
  }

  BoxDecoration _innerCardDecoration({required Color color}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: Colors.white.withOpacity(0.10)),
    );
  }

  Widget _upcomingMilestoneCard({
    required String icon,
    required String title,
    required String description,
  }) {
    return NatterSurface(
      style: NatterSurfaceStyle.quiet,
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NatterIconBadge(
            icon: Icons.auto_awesome_rounded,
            accent: NatterBrand.yellow,
            glow: NatterGlowTone.hope,
            size: 42,
            iconSize: 19,
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    height: 1.3,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.70),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _comingUpCards(int currentJourneyStage) {
    if (currentJourneyStage >= 4) {
      return [
        _upcomingMilestoneCard(
          icon: '🌟',
          title: 'Keep nurturing this friendship',
          description:
              'Healthy friendships continue to grow through everyday acts of kindness, encouragement and trust.',
        ),
      ];
    }

    if (currentJourneyStage >= 3) {
      return [
        _upcomingMilestoneCard(
          icon: '🌈',
          title: 'Friendship flourishing',
          description:
              'Continued care, encouragement and respect help friendships flourish over time.',
        ),
      ];
    }

    if (currentJourneyStage >= 2) {
      return [
        _upcomingMilestoneCard(
          icon: '💛',
          title: 'Growing trust',
          description:
              'Shared kindness and positive communication help trust develop naturally over time.',
        ),
        const SizedBox(height: ParentSpacing.xs),
        _upcomingMilestoneCard(
          icon: '🌈',
          title: 'Friendship flourishing',
          description:
              'A friendship that has grown stronger through consistent care.',
        ),
      ];
    }

    return [
      _upcomingMilestoneCard(
        icon: '🌳',
        title: 'Growing stronger',
        description:
            'As kindness and understanding continue, this friendship can become even stronger after difficult moments.',
      ),
      const SizedBox(height: ParentSpacing.xs),
      _upcomingMilestoneCard(
        icon: '💛',
        title: 'Trusted friendship',
        description:
            'Built through repeated kindness, repair and respectful choices.',
      ),
    ];
  }

  int _journeyStageNumberFromFriendshipStage(String stage) {
    switch (stage) {
      case 'flourishing':
        return 4;
      case 'trusted':
        return 3;
      case 'strong':
        return 2;
      case 'growing':
        return 1;
      default:
        return 0;
    }
  }

  @override
  void initState() {
    super.initState();

    _friendshipStream = FirebaseFirestore.instance
        .collection('friendships')
        .doc(widget.friendshipId)
        .snapshots();

    _momentsStream = FirebaseFirestore.instance
        .collection('friendships')
        .doc(widget.friendshipId)
        .collection('friendship_moments')
        .where('showToParent', isEqualTo: true)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return NatterScreenScaffold(
      worldStage: NatterWorldStage.parentMorning,
      onBack: () {
        Navigator.pop(context);
      },
      showLogo: true,
      logoSize: 42,
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _friendshipStream,
        builder: (context, friendshipSnapshot) {
          final friendshipData = friendshipSnapshot.data?.data() ?? {};
          final children = Map<String, dynamic>.from(
            friendshipData['children'] ?? {},
          );

          String relationshipTitle = 'Friendship';

          if (children.length >= 2) {
            final names = children.values
                .map((c) => (c as Map)['name']?.toString() ?? '')
                .where((n) => n.isNotEmpty)
                .toList();

            if (names.length >= 2) {
              relationshipTitle = '${names[0]} & ${names[1]}';
            }
          }
          final friendshipStage =
              (friendshipData['friendshipStage'] ?? 'growing').toString();

          final stageDefinition = FriendshipStageRegistry.fromKey(
            friendshipStage,
          );

          final headerEmoji = stageDefinition.emoji;
          final headerTitle = stageDefinition.title;
          final headerSubtitle = stageDefinition.subtitle;

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _momentsStream,
            builder: (context, snapshot) {
              final docs = snapshot.data?.docs ?? [];

              docs.sort((a, b) {
                final aTime = a.data()['createdAt'];
                final bTime = b.data()['createdAt'];

                if (aTime is Timestamp && bTime is Timestamp) {
                  return bTime.compareTo(aTime);
                }

                return 0;
              });

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),

                      NatterScreenHeader(
                        title: relationshipTitle,
                        subtitle: 'Built through kindness, repair and trust.',
                        compact: true,
                      ),

                      const SizedBox(height: 16),

                      Center(
                        child: NatterStatusPill(
                          label:
                              '${stageDefinition.emoji} ${stageDefinition.shortLabel}',
                          tone: NatterStatusTone.positive,
                          glow: NatterGlowTone.grow,
                        ),
                      ),

                      const SizedBox(height: 28),
                    ],
                  ),

                  NatterSurface(
                    style: NatterSurfaceStyle.primary,
                    padding: const EdgeInsets.all(22),
                    borderRadius: 26,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const NatterSectionHeader(
                          title: 'Current relationship',
                          subtitle:
                              'A simple picture of where this friendship is now.',
                        ),

                        const SizedBox(height: 18),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const NatterIconBadge(
                              icon: Icons.eco_rounded,
                              accent: NatterBrand.green,
                              glow: NatterGlowTone.grow,
                              size: 42,
                              iconSize: 20,
                            ),

                            const SizedBox(width: 14),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    headerTitle,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      height: 1.3,
                                    ),
                                  ),

                                  const SizedBox(height: 6),

                                  Text(
                                    headerSubtitle,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.70),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: ParentSpacing.lg),

                  NatterSurface(
                    style: NatterSurfaceStyle.primary,
                    padding: const EdgeInsets.all(22),
                    borderRadius: 26,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const NatterSectionHeader(
                          title: 'Journey so far',
                          subtitle:
                              'Meaningful moments that have shaped this friendship over time.',
                        ),

                        const SizedBox(height: 18),
                        if (docs.isEmpty)
                          const NatterEmptyState(
                            title: 'The story begins here',
                            message:
                                'As kindness, trust and meaningful moments grow, '
                                'the story of this friendship will begin to appear here.',
                            icon: Icons.eco_rounded,
                            accent: NatterBrand.green,
                            glow: NatterGlowTone.grow,
                            compact: true,
                          )
                        else
                          ...docs.map((doc) {
                            final data = doc.data();

                            final type = (data['type'] ?? '').toString();

                            final storedIcon = (data['icon'] ?? '').toString();

                            final storedColour = (data['colour'] ?? '')
                                .toString();

                            final icon = _journeyMomentIcon(
                              type: type,
                              storedIcon: storedIcon,
                            );

                            final accent = _journeyMomentAccent(
                              type: type,
                              storedColour: storedColour,
                            );

                            final title = (data['title'] ?? 'Friendship moment')
                                .toString();

                            final description = (data['description'] ?? '')
                                .toString();

                            final date = _formatMomentDate(data['createdAt']);

                            final momentIndex = docs.indexOf(doc);
                            final isFirst = momentIndex == 0;
                            final isLast = momentIndex == docs.length - 1;

                            return Padding(
                              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                              child: IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(
                                      width: 40,
                                      child: LayoutBuilder(
                                        builder: (context, constraints) {
                                          final centreY =
                                              constraints.maxHeight / 2;

                                          return Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              if (!isFirst)
                                                Positioned(
                                                  left: 19.25,
                                                  top: 0,
                                                  height: centreY - 16,
                                                  child: Container(
                                                    width: 1.5,
                                                    color: Colors.white
                                                        .withOpacity(0.12),
                                                  ),
                                                ),

                                              if (!isLast)
                                                Positioned(
                                                  left: 19.25,
                                                  top: centreY + 16,
                                                  height: centreY,
                                                  child: Container(
                                                    width: 1.5,
                                                    color: Colors.white
                                                        .withOpacity(0.12),
                                                  ),
                                                ),

                                              Center(
                                                child: Container(
                                                  width: 32,
                                                  height: 32,
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: accent.withOpacity(
                                                      0.10,
                                                    ),
                                                    border: Border.all(
                                                      color: accent.withOpacity(
                                                        0.30,
                                                      ),
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: accent
                                                            .withOpacity(0.10),
                                                        blurRadius: 12,
                                                        spreadRadius: 1,
                                                      ),
                                                    ],
                                                  ),
                                                  child: Icon(
                                                    icon,
                                                    color: accent,
                                                    size: 18,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          );
                                        },
                                      ),
                                    ),

                                    const SizedBox(width: ParentSpacing.sm),
                                    Expanded(
                                      child: NatterSurface(
                                        style: NatterSurfaceStyle.quiet,
                                        padding: const EdgeInsets.all(16),
                                        borderRadius: 20,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (date.isNotEmpty)
                                              Text(
                                                date,
                                                style: ParentTypography.caption,
                                              ),
                                            if (date.isNotEmpty)
                                              const SizedBox(
                                                height: ParentSpacing.xs,
                                              ),
                                            Text(
                                              title,
                                              style: ParentTypography.cardTitle,
                                            ),
                                            const SizedBox(
                                              height: ParentSpacing.xs,
                                            ),
                                            Text(
                                              description,
                                              style: ParentTypography.body,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),

                  const SizedBox(height: ParentSpacing.lg),

                  NatterSurface(
                    style: NatterSurfaceStyle.primary,
                    padding: const EdgeInsets.all(22),
                    borderRadius: 26,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const NatterSectionHeader(
                          title: 'Looking ahead',
                          subtitle:
                              'Possibilities for where this friendship could grow next.',
                        ),

                        const SizedBox(height: 18),

                        ..._comingUpCards(stageDefinition.order),
                      ],
                    ),
                  ),

                  const SizedBox(height: ParentSpacing.lg),

                  NatterSurface(
                    style: NatterSurfaceStyle.quiet,
                    padding: const EdgeInsets.all(20),
                    borderRadius: 24,
                    glow: NatterGlowTone.protect,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const NatterIconBadge(
                          icon: Icons.lock_rounded,
                          accent: Colors.white,
                          glow: NatterGlowTone.protect,
                          size: 42,
                          iconSize: 19,
                        ),

                        const SizedBox(width: 14),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Privacy Promise',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),

                              const SizedBox(height: 10),

                              const Text(
                                'Your child’s conversations remain private.',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  height: 1.4,
                                ),
                              ),

                              const SizedBox(height: 7),

                              Text(
                                'Natter celebrates how this friendship grows without '
                                'showing individual messages.\n\n'
                                'You understand relationships — not conversations.',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.70),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class ChildAccessCodeScreen extends StatefulWidget {
  const ChildAccessCodeScreen({super.key});

  @override
  State<ChildAccessCodeScreen> createState() => _ChildAccessCodeScreenState();
}

class _ChildAccessCodeScreenState extends State<ChildAccessCodeScreen> {
  final _codeController = TextEditingController();
  String _code = '';
  bool _isComplete = false;

  bool _loading = false;
  String? _status;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final state = AppStateScope.of(context);

    setState(() {
      _loading = true;
      _status = 'Signing in...';
      _error = null;
    });

    try {
      setState(() {
        _error = 'Signing in...';
      });

      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        await FirebaseAuth.instance.signOut();
      }

      await ensureSignedIn();

      if (mounted) {
        setState(() {
          _status = 'Looking up code...';
        });
      }

      final result = await state.claimChildByAccessCode(_codeController.text);

      if (result == null) {
        throw Exception('That code was not recognised.');
      }

      if (mounted) {
        setState(() {
          _status = 'Remembering child...';
        });
      }

      await state.hydrateChildOnboardingState();

      final incomingChildId = result['childId']!;

      if (state.activeChildId != null &&
          state.activeChildId != incomingChildId) {
        await state.clearChildOnboardingState();
      }

      await state.rememberChildDevice(
        parentId: result['parentId']!,
        childId: incomingChildId,
        childName: result['childName']!,
        childAvatar: result['avatar'] ?? 'owl',
        childFriendCode: result['friendCode'] ?? '',
      );

      if (mounted) {
        setState(() {
          _status = 'Linking device...';
        });
      }

      if (!mounted) return;

      await state.hydrateChildOnboardingState();
      await state.hydrateChildRiteStateFromFirestore();
      await state.loadQuietHoursForActiveChild();

      if (!state.hasCompletedChildRite) {
        Navigator.pushAndRemoveUntil(
          context,
          calmRoute(PromiseScreen(name: state.effectiveChildName)),
          (_) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          calmRoute(const ChatsScreen()),
          (_) => false,
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _status = null;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _status = null;
        });
      }
    }
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      filled: true,
      fillColor: Colors.white.withOpacity(0.08),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.10)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.10)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.white, width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ParentBrandScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Child Access',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: Colors.white.withOpacity(0.12)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Enter your code',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Ask your parent for your Natter access code and enter it here.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 15,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 22),
                    TextField(
                      controller: _codeController,
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(
                        color: Colors.white,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                      decoration: _fieldDecoration('Access code'),
                    ),
                    const SizedBox(height: 18),
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.withOpacity(0.14),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.redAccent.withOpacity(0.35),
                          ),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    ElevatedButton(
                      onPressed: _loading ? null : _continue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: NatterBrand.green,
                        foregroundColor: Colors.black,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(
                        _loading ? 'Checking...' : 'Continue',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ParentSpaceBackground extends StatelessWidget {
  final Widget child;

  const ParentSpaceBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF061C31),
            Color(0xFF0B2E4A),
            Color(0xFF0D4970),
            Color(0xFF0A3554),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(child: child),
    );
  }
}

class CreateChildProfileScreen extends StatefulWidget {
  const CreateChildProfileScreen({super.key});

  @override
  State<CreateChildProfileScreen> createState() =>
      _CreateChildProfileScreenState();
}

class _CreateChildProfileScreenState extends State<CreateChildProfileScreen> {
  final TextEditingController _nameController = TextEditingController();

  bool _loading = false;
  String? _error;

  bool get _canContinue {
    return _nameController.text.trim().isNotEmpty && !_loading;
  }

  @override
  void initState() {
    super.initState();

    _nameController.addListener(_handleNameChanged);
  }

  @override
  void dispose() {
    _nameController
      ..removeListener(_handleNameChanged)
      ..dispose();

    super.dispose();
  }

  void _handleNameChanged() {
    if (!mounted) return;

    setState(() {
      if (_error != null && _nameController.text.trim().isNotEmpty) {
        _error = null;
      }
    });
  }

  Future<void> _save() async {
    final childName = _nameController.text.trim();

    if (childName.isEmpty) {
      setState(() {
        _error = "Enter your child's first name to continue.";
      });

      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final state = AppStateScope.of(context);

      // The avatar is intentionally omitted here.
      // createChildProfile currently supplies its own
      // temporary default until child-owned identity
      // selection is introduced.
      final createdChild = await state.createChildProfile(name: childName);

      final accessCode = createdChild.accessCode;

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return NatterCelebrationDialog(
            title: '$childName’s journey begins here.',
            message:
                'Share this code with $childName. '
                'They’ll use it to join your family '
                'and open their own Natter space.',
            highlightLabel: '$childName’s Natter Code',
            highlightValue: accessCode,
            supportingMessage:
                'They’ll choose how they appear '
                'when they begin their journey.',
            buttonLabel: 'Continue',
            icon: Icons.auto_awesome_rounded,
            onPressed: () {
              Navigator.pop(dialogContext);
            },
          );
        },
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error =
            'We could not prepare this Natter space. '
            'Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return NatterScreenScaffold(
      worldStage: NatterWorldStage.parentMorning,
      onBack: () {
        Navigator.pop(context);
      },
      showLogo: true,
      keepLogoVisibleWithKeyboard: true,
      logoSize: 48,
      footer: NatterPrimaryButton(
        label: 'Welcome to Natter',
        icon: Icons.arrow_forward_rounded,
        isLoading: _loading,
        enabled: _canContinue,
        onPressed: _save,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 18),

          const NatterScreenHeader(
            title: 'Welcome another child',
            subtitle:
                'Every child deserves a safe place '
                'to connect, protect and grow.',
            compact: true,
          ),

          const SizedBox(height: 34),

          NatterTextField(
            controller: _nameController,
            label: "What's their first name?",
            hintText: 'First name',
            autofocus: true,
            enabled: !_loading,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            onSubmitted: (_) {
              if (_canContinue) {
                _save();
              }
            },
          ),

          if (_error != null) ...[
            const SizedBox(height: 16),
            NatterInlineError(message: _error!),
          ],

          // Space allows the content to breathe while
          // keeping the landscape visible beneath it.
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BrandScaffold(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const NatterLogo(height: 220),
                const SizedBox(height: 12),
                const Text(
                  'Your first place to chat and grow 🌱',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 18),
                const BrandCard(
                  child: Text(
                    'Make friends. Send kind messages. Build your confidence.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      final state = AppStateScope.of(context);

                      Navigator.push(
                        context,
                        calmRoute(
                          PromiseScreen(name: state.effectiveChildName),
                        ),
                      );
                    },
                    child: const Text('Enter Natter ✨'),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () async {
                    await AppStateScope.of(context).clearRememberedDeviceMode();

                    if (!context.mounted) return;

                    Navigator.pushAndRemoveUntil(
                      context,
                      calmRoute(const GatewayScreen()),
                      (_) => false,
                    );
                  },
                  child: const Text(
                    'Reset this device',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                    ),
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

class RiteScreen extends StatefulWidget {
  const RiteScreen({super.key});

  @override
  State<RiteScreen> createState() => _RiteScreenState();
}

class _RiteScreenState extends State<RiteScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Type your name first 🙂')));
      return;
    }

    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;

    Navigator.pushReplacement(context, calmRoute(PromiseScreen(name: name)));
  }

  @override
  Widget build(BuildContext context) {
    return BrandScaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Your first step'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: BrandCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Before you enter Natter…\nWhat should we call you?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _controller,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: const InputDecoration(
                      hintText: 'Enter your name',
                    ),
                    onSubmitted: (_) => _continue(),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _continue,
                      child: const Text('Continue'),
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

class PromiseScreen extends StatefulWidget {
  final String name;

  const PromiseScreen({super.key, required this.name});

  @override
  State<PromiseScreen> createState() => _PromiseScreenState();
}

class _PromiseScreenState extends State<PromiseScreen> {
  final options = const [
    'Be kind',
    'No secrets from adults',
    'If it feels weird, stop',
    'Ask before adding friends',
    'Keep it text-only',
    'Take breaks',
  ];

  final Set<String> selected = {};

  bool justCompletedPromiseSet = false;

  Color _accentForPromise(String promise) {
    switch (promise) {
      case 'Be kind':
      case 'Take breaks':
        return NatterChildTheme.grow;

      case 'No secrets from adults':
      case 'If it feels weird, stop':
        return NatterChildTheme.protect;

      case 'Ask before adding friends':
      case 'Keep it text-only':
      default:
        return NatterChildTheme.connect;
    }
  }

  IconData _iconForPromise(String promise) {
    switch (promise) {
      case 'Be kind':
        return Icons.favorite_rounded;

      case 'No secrets from adults':
        return Icons.shield_rounded;

      case 'If it feels weird, stop':
        return Icons.pan_tool_alt_rounded;

      case 'Ask before adding friends':
        return Icons.person_add_alt_1_rounded;

      case 'Keep it text-only':
        return Icons.chat_bubble_rounded;

      case 'Take breaks':
      default:
        return Icons.bedtime_rounded;
    }
  }

  void _togglePromise(String promise) {
    final isOn = selected.contains(promise);

    if (!isOn && selected.length >= 3) {
      return;
    }

    setState(() {
      final beforeCount = selected.length;

      if (isOn) {
        selected.remove(promise);
        justCompletedPromiseSet = false;
      } else {
        selected.add(promise);

        if (beforeCount == 2 && selected.length == 3) {
          justCompletedPromiseSet = true;

          Future.delayed(const Duration(milliseconds: 900), () {
            if (!mounted) return;

            setState(() {
              justCompletedPromiseSet = false;
            });
          });
        }
      }
    });
  }

  Future<void> _seal() async {
    final promises = selected.toList();

    try {
      await AppStateScope.of(
        context,
      ).recordRite(name: widget.name, promises: promises);

      if (!mounted) return;

      Navigator.push(
        context,
        calmRoute(CeremonyScreen(name: widget.name, promises: promises)),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            behavior: SnackBarBehavior.floating,
            content: ClipRRect(
              borderRadius: BorderRadius.circular(
                NatterChildTheme.radiusMedium,
              ),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.all(NatterChildTheme.spaceLg),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1527).withValues(alpha: 0.90),
                    borderRadius: BorderRadius.circular(
                      NatterChildTheme.radiusMedium,
                    ),
                    border: Border.all(
                      color: NatterChildTheme.protect.withValues(alpha: 0.34),
                    ),
                  ),
                  child: const Text(
                    'Your promises could not be saved just yet. Please try again.',
                    style: NatterChildTheme.bodyStrong,
                  ),
                ),
              ),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = selected.length == 3;
    final remaining = 3 - selected.length;

    return BrandScaffold(
      background: const NatterChildBackground(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              NatterChildTheme.screenHorizontalPadding,
              NatterChildTheme.spaceSm,
              NatterChildTheme.screenHorizontalPadding,
              0,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: NatterChildTheme.iconButtonSize,
                  height: NatterChildTheme.iconButtonSize,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.maybePop(context),
                      borderRadius: BorderRadius.circular(
                        NatterChildTheme.radiusPill,
                      ),
                      splashColor: NatterChildTheme.connect.withValues(
                        alpha: 0.14,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.055),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.11),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: NatterChildTheme.textPrimary,
                          size: 21,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Image.asset(NatterBrand.logoPath, height: 42),
                  ),
                ),
                const SizedBox(
                  width: NatterChildTheme.iconButtonSize,
                  height: NatterChildTheme.iconButtonSize,
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                NatterChildTheme.screenHorizontalPadding,
                NatterChildTheme.spaceXl,
                NatterChildTheme.screenHorizontalPadding,
                NatterChildTheme.spaceLg,
              ),
              children: [
                Text(
                  'Your Natter promises',
                  textAlign: TextAlign.center,
                  style: NatterChildTheme.screenTitle.copyWith(fontSize: 30),
                ),

                const SizedBox(height: NatterChildTheme.spaceSm),

                Text(
                  '${widget.name}, choose three promises to begin your journey.',
                  textAlign: TextAlign.center,
                  style: NatterChildTheme.screenSubtitle.copyWith(fontSize: 15),
                ),

                const SizedBox(height: NatterChildTheme.spaceXl),

                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      NatterChildTheme.radiusPill,
                    ),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.045),
                          borderRadius: BorderRadius.circular(
                            NatterChildTheme.radiusPill,
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ...List.generate(3, (index) {
                              final active = selected.length > index;

                              return Padding(
                                padding: EdgeInsets.only(
                                  right: index == 2 ? 0 : 6,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? [
                                            NatterChildTheme.connect,
                                            NatterChildTheme.protect,
                                            NatterChildTheme.grow,
                                          ][index]
                                        : Colors.white.withValues(alpha: 0.14),
                                    shape: BoxShape.circle,
                                    boxShadow: active
                                        ? [
                                            BoxShadow(
                                              color: [
                                                NatterChildTheme.connect,
                                                NatterChildTheme.protect,
                                                NatterChildTheme.grow,
                                              ][index].withValues(alpha: 0.34),
                                              blurRadius: 8,
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                              );
                            }),

                            const SizedBox(width: 10),

                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: Text(
                                selected.length == 3
                                    ? '3 of 3 chosen'
                                    : '${selected.length} of 3 chosen',
                                key: ValueKey(selected.length),
                                style: NatterChildTheme.caption.copyWith(
                                  color: NatterChildTheme.textSecondary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: NatterChildTheme.space2Xl),

                ...options.map((promise) {
                  final isSelected = selected.contains(promise);
                  final enabled = isSelected || selected.length < 3;

                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: NatterChildTheme.spaceMd,
                    ),
                    child: _NatterPromiseTile(
                      label: promise,
                      icon: _iconForPromise(promise),
                      accent: _accentForPromise(promise),
                      selected: isSelected,
                      enabled: enabled,
                      onTap: () => _togglePromise(promise),
                    ),
                  );
                }),

                const SizedBox(height: NatterChildTheme.spaceSm),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
              NatterChildTheme.screenHorizontalPadding,
              NatterChildTheme.spaceSm,
              NatterChildTheme.screenHorizontalPadding,
              NatterChildTheme.screenBottomPadding,
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 22,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      justCompletedPromiseSet
                          ? 'Your three promises are ready ✨'
                          : canContinue
                          ? 'Your three promises are ready'
                          : remaining == 1
                          ? 'Choose 1 more promise'
                          : 'Choose $remaining more promises',
                      key: ValueKey('$justCompletedPromiseSet-$remaining'),
                      textAlign: TextAlign.center,
                      style: NatterChildTheme.caption.copyWith(
                        color: canContinue
                            ? NatterChildTheme.textSecondary
                            : NatterChildTheme.textMuted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: NatterChildTheme.spaceSm),

                _NatterPromiseSealButton(
                  enabled: canContinue,
                  onPressed: _seal,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NatterPromiseTile extends StatefulWidget {
  const _NatterPromiseTile({
    required this.label,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color accent;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_NatterPromiseTile> createState() => _NatterPromiseTileState();
}

class _NatterPromiseTileState extends State<_NatterPromiseTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final enabled = widget.enabled;

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: widget.label,
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(NatterChildTheme.radiusLarge),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _pressed ? 0.06 : 0.10),
                blurRadius: _pressed ? 12 : 22,
                offset: Offset(0, _pressed ? 2 : 7),
              ),
              if (selected)
                BoxShadow(
                  color: widget.accent.withValues(alpha: 0.12),
                  blurRadius: 22,
                  spreadRadius: -3,
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(NatterChildTheme.radiusLarge),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: enabled ? widget.onTap : null,
                  onHighlightChanged: (pressed) {
                    if (!enabled || _pressed == pressed) {
                      return;
                    }

                    setState(() {
                      _pressed = pressed;
                    });
                  },
                  splashColor: widget.accent.withValues(alpha: 0.13),
                  highlightColor: Colors.white.withValues(alpha: 0.035),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    constraints: const BoxConstraints(minHeight: 68),
                    padding: const EdgeInsets.fromLTRB(13, 11, 14, 11),
                    decoration: BoxDecoration(
                      color: selected
                          ? widget.accent.withValues(alpha: 0.090)
                          : const Color(
                              0xFF10233D,
                            ).withValues(alpha: enabled ? 0.48 : 0.28),
                      borderRadius: BorderRadius.circular(
                        NatterChildTheme.radiusLarge,
                      ),
                      border: Border.all(
                        color: selected
                            ? widget.accent.withValues(alpha: 0.42)
                            : Colors.white.withValues(
                                alpha: enabled ? 0.11 : 0.055,
                              ),
                        width: selected ? 1.2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: widget.accent.withValues(
                              alpha: selected ? 0.17 : 0.075,
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: widget.accent.withValues(
                                alpha: selected ? 0.46 : 0.18,
                              ),
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: widget.accent.withValues(
                                        alpha: 0.15,
                                      ),
                                      blurRadius: 13,
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            widget.icon,
                            color: enabled
                                ? widget.accent
                                : widget.accent.withValues(alpha: 0.34),
                            size: 21,
                          ),
                        ),

                        const SizedBox(width: NatterChildTheme.spaceMd),

                        Expanded(
                          child: Text(
                            widget.label,
                            style: NatterChildTheme.cardTitle.copyWith(
                              color: enabled
                                  ? NatterChildTheme.textPrimary
                                  : NatterChildTheme.textMuted.withValues(
                                      alpha: 0.52,
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(width: NatterChildTheme.spaceSm),

                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          transitionBuilder: (child, animation) {
                            return ScaleTransition(
                              scale: animation,
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            );
                          },
                          child: selected
                              ? Container(
                                  key: const ValueKey('selected'),
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: widget.accent.withValues(
                                      alpha: 0.18,
                                    ),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: widget.accent.withValues(
                                        alpha: 0.50,
                                      ),
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.check_rounded,
                                    color: NatterChildTheme.textPrimary,
                                    size: 17,
                                  ),
                                )
                              : const SizedBox(
                                  key: ValueKey('not-selected'),
                                  width: 28,
                                  height: 28,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NatterPromiseSealButton extends StatefulWidget {
  const _NatterPromiseSealButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  State<_NatterPromiseSealButton> createState() =>
      _NatterPromiseSealButtonState();
}

class _NatterPromiseSealButtonState extends State<_NatterPromiseSealButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;

    final edgeColors = enabled
        ? [
            NatterChildTheme.connect.withValues(alpha: 0.62),
            NatterChildTheme.protect.withValues(alpha: 0.40),
            NatterChildTheme.grow.withValues(alpha: 0.58),
          ]
        : [
            Colors.white.withValues(alpha: 0.09),
            Colors.white.withValues(alpha: 0.06),
            Colors.white.withValues(alpha: 0.09),
          ];

    return Semantics(
      button: true,
      enabled: enabled,
      label: 'Seal my promises',
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(NatterChildTheme.radiusPill),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: NatterChildTheme.connect.withValues(alpha: 0.10),
                      blurRadius: 24,
                      spreadRadius: -2,
                    ),
                    BoxShadow(
                      color: NatterChildTheme.protect.withValues(alpha: 0.07),
                      blurRadius: 28,
                      spreadRadius: -5,
                    ),
                    BoxShadow(
                      color: NatterChildTheme.grow.withValues(alpha: 0.10),
                      blurRadius: 24,
                      spreadRadius: -3,
                    ),
                  ]
                : null,
          ),
          child: Container(
            padding: const EdgeInsets.all(1.1),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: edgeColors,
              ),
              borderRadius: BorderRadius.circular(NatterChildTheme.radiusPill),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(NatterChildTheme.radiusPill),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: enabled ? widget.onPressed : null,
                    onHighlightChanged: (pressed) {
                      if (!enabled || _pressed == pressed) {
                        return;
                      }

                      setState(() {
                        _pressed = pressed;
                      });
                    },
                    splashColor: NatterChildTheme.grow.withValues(alpha: 0.13),
                    highlightColor: Colors.white.withValues(alpha: 0.04),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      height: NatterChildTheme.primaryButtonHeight,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B2038).withValues(
                          alpha: enabled ? (_pressed ? 0.88 : 0.76) : 0.38,
                        ),
                        borderRadius: BorderRadius.circular(
                          NatterChildTheme.radiusPill,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            color: enabled
                                ? NatterChildTheme.grow
                                : NatterChildTheme.textMuted.withValues(
                                    alpha: 0.44,
                                  ),
                            size: 21,
                          ),
                          const SizedBox(width: NatterChildTheme.spaceSm),
                          Text(
                            'Seal my promises',
                            style: NatterChildTheme.button.copyWith(
                              color: enabled
                                  ? NatterChildTheme.textPrimary
                                  : NatterChildTheme.textMuted.withValues(
                                      alpha: 0.50,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key});

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> {
  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return BrandScaffold(
      background: const NatterChildBackground(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const BrandedAppBarTitle(title: 'Journey'),
      ),
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('parents')
            .doc(state.activeParentId)
            .collection('children')
            .doc(state.activeChildId)
            .collection('signals')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: NatterChildTheme.grow,
              ),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(
                  NatterChildTheme.screenHorizontalPadding,
                ),
                child: const NatterChildSurface(
                  style: NatterChildSurfaceStyle.quiet,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_off_rounded,
                        color: NatterChildTheme.textSecondary,
                        size: 32,
                      ),
                      SizedBox(height: NatterChildTheme.spaceLg),
                      Text(
                        'Your Journey is resting for a moment',
                        textAlign: TextAlign.center,
                        style: NatterChildTheme.sectionTitle,
                      ),
                      SizedBox(height: NatterChildTheme.spaceSm),
                      Text(
                        'We couldn\'t load your moments just now. Try opening Journey again soon.',
                        textAlign: TextAlign.center,
                        style: NatterChildTheme.body,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          final scores = _journeyRootScores(docs);
          final growth = _treeGrowth(docs);

          final communicationStage = _rootStage(scores['communication'] ?? 0);
          final reflectionStage = _rootStage(scores['reflection'] ?? 0);
          final friendshipStage = _rootStage(scores['friendship'] ?? 0);
          final habitsStage = _rootStage(scores['habits'] ?? 0);

          return ListView(
            physics: const ClampingScrollPhysics(),
            padding: const EdgeInsets.only(
              top: NatterChildTheme.spaceSm,
              bottom: NatterChildTheme.space3Xl,
            ),
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: NatterChildTheme.screenHorizontalPadding,
                ),
                child: NatterChildSectionHeader(
                  title: 'Your story so far',
                  subtitle:
                      'Little moments, new friendships, and things you are learning.',
                ),
              ),
              const SizedBox(height: NatterChildTheme.spaceXl),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: NatterChildTheme.screenHorizontalPadding,
                ),
                child: _treeHeroCard(
                  nourishment: _recentNourishment(docs),
                  growth: growth,
                  growthMessage: _treeGrowthMessage(growth),
                ),
              ),
              const SizedBox(height: NatterChildTheme.space3Xl),
              _growthRootsCard(
                communicationStage: communicationStage,
                reflectionStage: reflectionStage,
                friendshipStage: friendshipStage,
                habitsStage: habitsStage,
              ),
              const SizedBox(height: NatterChildTheme.space2Xl),
              _journeyMemoriesCard(docs),
            ],
          );
        },
      ),
    );
  }

  String _rootStage(int score) {
    if (score >= 120) return 'Deep roots';
    if (score >= 50) return 'Roots spreading';
    if (score >= 10) return 'Small roots';
    return 'Seeds planted';
  }

  Map<String, int> _journeyRootScores(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    int communication = 0;
    int reflection = 0;
    int friendship = 0;
    int habits = 0;

    for (final doc in docs) {
      final data = doc.data();
      final type = (data['type'] ?? '').toString();
      final context = (data['context'] ?? '').toString();
      final category = (data['category'] ?? '').toString();

      if (context == 'rewrite_used') {
        communication += 2;
        reflection += 1;
      }

      if (context == 'pause_respected') {
        reflection += 3;
      }

      if (context == 'conversation_recovered') {
        friendship += 3;
      }

      if (type == 'quietHours') {
        habits += 1;
      }
    }

    return {
      'communication': communication,
      'reflection': reflection,
      'friendship': friendship,
      'habits': habits,
    };
  }

  Map<String, int> _treeGrowth(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    int leaves = 0;
    int branches = 0;
    int flowers = 0;
    int roots = 0;

    for (final doc in docs) {
      final context = (doc.data()['context'] ?? '').toString();

      final type = (doc.data()['type'] ?? '').toString();

      if (context == 'rewrite_used') {
        leaves += 1;
      }

      if (context == 'pause_respected') {
        roots += 1;
      }

      if (context == 'conversation_recovered') {
        branches += 1;
      }

      if (type == 'quietHours') {
        flowers += 1;
      }
    }

    return {
      'leaves': leaves,
      'branches': branches,
      'flowers': flowers,
      'roots': roots,
    };
  }

  String _treeVariantName(Map<String, int> growth) {
    final total =
        (growth['leaves'] ?? 0) +
        (growth['branches'] ?? 0) +
        (growth['flowers'] ?? 0) +
        (growth['roots'] ?? 0);

    if (total >= 120) return 'Sapling';

    if (total >= 80) return 'Flourishing Seedling';

    if (total >= 55) return 'Branching Seedling';

    if (total >= 35) return 'Strong Seedling';

    if (total >= 15) return 'Growing Seedling';

    return 'Seedling';
  }

  String _treeVisualStage(Map<String, int> growth) {
    final total =
        (growth['leaves'] ?? 0) +
        (growth['branches'] ?? 0) +
        (growth['flowers'] ?? 0) +
        (growth['roots'] ?? 0);

    if (total >= 120) return 'sapling';

    if (total >= 80) return 'flourishing_seedling';

    if (total >= 55) return 'branching_seedling';

    if (total >= 35) return 'strong_seedling';

    if (total >= 15) return 'growing_seedling';

    return 'seedling';
  }

  String _treeGrowthMessage(Map<String, int> growth) {
    final total =
        (growth['leaves'] ?? 0) +
        (growth['branches'] ?? 0) +
        (growth['flowers'] ?? 0) +
        (growth['roots'] ?? 0);

    if (total >= 80) {
      return 'So many moments are becoming part of your story.';
    }

    if (total >= 40) {
      return 'Your tree has room for every new experience.';
    }

    if (total >= 15) {
      return 'Your tree is taking root, one moment at a time.';
    }

    return 'Your journey towards kind, confident communication has begun.';
  }

  Map<String, String>? _recentNourishment(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    for (final doc in docs) {
      final context = (doc.data()['context'] ?? '').toString();

      if (context == 'rewrite_used') {
        return {
          'emoji': '💛',
          'text': 'You had a chance to try kinder words with Natter.',
        };
      }

      if (context == 'pause_respected') {
        return {
          'emoji': '🧘',
          'text': 'A pause gave the conversation some breathing room.',
        };
      }

      if (context == 'conversation_recovered') {
        return {
          'emoji': '🌿',
          'text': 'A difficult friendship moment became calmer.',
        };
      }
    }

    return null;
  }

  String _communicationMessage(String stage) {
    if (stage == 'Deep roots') {
      return 'There have been many chances to practise kinder words.';
    }
    if (stage == 'Roots spreading') {
      return 'You have had more moments to try kinder words.';
    }
    if (stage == 'Small roots') {
      return 'You are starting to try kinder words with support.';
    }
    return 'Finding words that are clear and kind.';
  }

  String _reflectionMessage(String stage) {
    if (stage == 'Deep roots') {
      return 'Many pauses have made room for conversations to settle.';
    }
    if (stage == 'Roots spreading') {
      return 'Pauses have given messages a little breathing room.';
    }
    if (stage == 'Small roots') {
      return 'A pause can make space before messages continue.';
    }
    return 'Learning how a little space can help.';
  }

  String _friendshipMessage(String stage) {
    if (stage == 'Deep roots') {
      return 'Many difficult friendship moments have become calmer.';
    }
    if (stage == 'Roots spreading') {
      return 'Some tricky moments have started to settle.';
    }
    if (stage == 'Small roots') {
      return 'Friendships can recover after difficult moments.';
    }
    return 'Discovering how friendships grow and change.';
  }

  String _habitsMessage(String stage) {
    if (stage == 'Deep roots') {
      return 'Quiet Time has been part of many messaging moments.';
    }
    if (stage == 'Roots spreading') {
      return 'There have been more chances to notice Quiet Time.';
    }
    if (stage == 'Small roots') {
      return 'Quiet Time can remind you when to take a break.';
    }
    return 'Learning when messages can wait.';
  }

  Widget _treeHeroCard({
    required Map<String, String>? nourishment,
    required Map<String, int> growth,
    required String growthMessage,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(NatterChildTheme.radiusHero),
          child: AspectRatio(
            aspectRatio: 0.94,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/journey_seedling.png',
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.38, 0.70, 1.0],
                      colors: [
                        Color(0x8808142C),
                        Color(0x0008142C),
                        Color(0x3308142C),
                        Color(0xFF091A33),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: NatterChildTheme.spaceXl,
                  left: NatterChildTheme.spaceXl,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: NatterChildTheme.spaceMd,
                      vertical: NatterChildTheme.spaceSm,
                    ),
                    decoration: BoxDecoration(
                      color: NatterChildTheme.environmentBottom.withValues(
                        alpha: 0.74,
                      ),
                      borderRadius: BorderRadius.circular(
                        NatterChildTheme.radiusPill,
                      ),
                      border: Border.all(
                        color: NatterChildTheme.grow.withValues(alpha: 0.32),
                      ),
                    ),
                    child: const Text(
                      'YOUR JOURNEY',
                      style: TextStyle(
                        color: NatterChildTheme.grow,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: NatterChildTheme.space2Xl,
                  left: NatterChildTheme.spaceXl,
                  right: NatterChildTheme.spaceXl,
                  child: Column(
                    children: [
                      Text(
                        _treeVariantName(growth),
                        textAlign: TextAlign.center,
                        style: NatterChildTheme.screenTitle.copyWith(
                          fontSize: 30,
                        ),
                      ),
                      const SizedBox(height: NatterChildTheme.spaceSm),
                      Text(
                        growthMessage,
                        textAlign: TextAlign.center,
                        style: NatterChildTheme.body.copyWith(
                          color: NatterChildTheme.textPrimary.withValues(
                            alpha: 0.86,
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
        if (nourishment != null) ...[
          const SizedBox(height: NatterChildTheme.spaceMd),
          NatterChildSurface(
            style: NatterChildSurfaceStyle.quiet,
            padding: const EdgeInsets.all(NatterChildTheme.spaceLg),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: NatterChildTheme.grow.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(
                      NatterChildTheme.radiusSmall,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.spa_rounded,
                    color: NatterChildTheme.grow,
                    size: 24,
                  ),
                ),
                const SizedBox(width: NatterChildTheme.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'A MOMENT TO NOTICE',
                        style: TextStyle(
                          color: NatterChildTheme.grow,
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: NatterChildTheme.spaceXs),
                      Text(
                        nourishment['text'] ??
                            'Every journey has small moments.',
                        style: NatterChildTheme.body,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _growthRootsCard({
    required String communicationStage,
    required String reflectionStage,
    required String friendshipStage,
    required String habitsStage,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: NatterChildTheme.screenHorizontalPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NatterChildSectionHeader(
            title: 'Growth Roots',
            subtitle: 'The little things that help friendships take root.',
          ),
          const SizedBox(height: NatterChildTheme.spaceLg),
          _rootTile(
            icon: Icons.chat_bubble_rounded,
            accent: NatterChildTheme.connect,
            title: 'Communication',
            subtitle: _communicationMessage(communicationStage),
            stage: communicationStage,
          ),
          _rootTile(
            icon: Icons.self_improvement_rounded,
            accent: NatterChildTheme.reflect,
            title: 'Reflection',
            subtitle: _reflectionMessage(reflectionStage),
            stage: reflectionStage,
          ),
          _rootTile(
            icon: Icons.volunteer_activism_rounded,
            accent: NatterChildTheme.grow,
            title: 'Friendship',
            subtitle: _friendshipMessage(friendshipStage),
            stage: friendshipStage,
          ),
          _rootTile(
            icon: Icons.nightlight_round,
            accent: NatterChildTheme.protect,
            title: 'Digital Habits',
            subtitle: _habitsMessage(habitsStage),
            stage: habitsStage,
          ),
        ],
      ),
    );
  }

  Widget _rootTile({
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
    required String stage,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: NatterChildTheme.spaceMd),
      child: NatterChildSurface(
        style: NatterChildSurfaceStyle.quiet,
        padding: const EdgeInsets.all(NatterChildTheme.spaceLg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(
                  NatterChildTheme.radiusSmall,
                ),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: NatterChildTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: NatterChildTheme.cardTitle),
                  const SizedBox(height: NatterChildTheme.spaceXs),
                  Text(
                    subtitle,
                    style: NatterChildTheme.body.copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: NatterChildTheme.spaceSm),
                  Text(
                    stage,
                    style: NatterChildTheme.caption.copyWith(color: accent),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _journeyMemoriesCard(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final memories = <Map<String, String>>[];

    bool hasContext(String value) {
      return docs.any((d) => (d.data()['context'] ?? '').toString() == value);
    }

    if (hasContext('rewrite_used')) {
      memories.add({
        'emoji': '💛',
        'title': 'A kinder rewrite',
        'subtitle': 'You tried a kinder way to say it with Natter\'s help.',
      });
    }

    if (hasContext('pause_respected')) {
      memories.add({
        'emoji': '🧘',
        'title': 'A little breathing room',
        'subtitle': 'A pause gave the conversation time to settle.',
      });
    }

    if (hasContext('conversation_recovered')) {
      memories.add({
        'emoji': '🌿',
        'title': 'A calmer conversation',
        'subtitle': 'A difficult friendship moment became calmer.',
      });
    }

    if (memories.isEmpty) {
      memories.add({
        'emoji': '🌱',
        'title': 'First steps',
        'subtitle': 'Your Natter journey has begun.',
      });
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: NatterChildTheme.screenHorizontalPadding,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NatterChildSectionHeader(
            title: 'Journey Memories',
            subtitle: 'Little moments worth remembering.',
          ),
          const SizedBox(height: NatterChildTheme.spaceLg),
          ...memories.take(4).map((memory) {
            return _memoryTile(
              memory['emoji']!,
              memory['title']!,
              memory['subtitle']!,
            );
          }),
        ],
      ),
    );
  }

  Widget _memoryTile(String emoji, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: NatterChildTheme.spaceMd),
      child: NatterChildSurface(
        style: NatterChildSurfaceStyle.quiet,
        padding: const EdgeInsets.all(NatterChildTheme.spaceLg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: NatterChildTheme.grow.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(
                  NatterChildTheme.radiusSmall,
                ),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 23)),
            ),
            const SizedBox(width: NatterChildTheme.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: NatterChildTheme.cardTitle),
                  const SizedBox(height: NatterChildTheme.spaceXs),
                  Text(
                    subtitle,
                    style: NatterChildTheme.body.copyWith(fontSize: 13),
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

class CeremonyScreen extends StatefulWidget {
  final String name;
  final List<String> promises;

  const CeremonyScreen({super.key, required this.name, required this.promises});

  @override
  State<CeremonyScreen> createState() => _CeremonyScreenState();
}

class _CeremonyScreenState extends State<CeremonyScreen> {
  bool _showSeal = false;
  bool _showContent = false;
  bool _showEnter = false;

  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      setState(() => _showSeal = true);
    });

    Future.delayed(const Duration(milliseconds: 430), () {
      if (!mounted) return;
      setState(() => _showContent = true);
    });

    Future.delayed(const Duration(milliseconds: 760), () {
      if (!mounted) return;
      setState(() => _showEnter = true);
    });
  }

  Color _promiseAccent(String promise) {
    switch (promise) {
      case 'Be kind':
      case 'Take breaks':
        return NatterChildTheme.grow;

      case 'No secrets from adults':
      case 'If it feels weird, stop':
        return NatterChildTheme.protect;

      case 'Ask before adding friends':
      case 'Keep it text-only':
      default:
        return NatterChildTheme.connect;
    }
  }

  IconData _promiseIcon(String promise) {
    switch (promise) {
      case 'Be kind':
        return Icons.favorite_rounded;

      case 'No secrets from adults':
        return Icons.shield_rounded;

      case 'If it feels weird, stop':
        return Icons.pan_tool_alt_rounded;

      case 'Ask before adding friends':
        return Icons.person_add_alt_1_rounded;

      case 'Keep it text-only':
        return Icons.chat_bubble_rounded;

      case 'Take breaks':
      default:
        return Icons.bedtime_rounded;
    }
  }

  void _enterNatter() {
    Navigator.pushReplacement(context, calmRoute(const ChatsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final badge = badgeForPromises(widget.promises.toSet());

    return BrandScaffold(
      background: const NatterChildBackground(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              NatterChildTheme.screenHorizontalPadding,
              NatterChildTheme.spaceSm,
              NatterChildTheme.screenHorizontalPadding,
              0,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: NatterChildTheme.iconButtonSize,
                  height: NatterChildTheme.iconButtonSize,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => Navigator.maybePop(context),
                      borderRadius: BorderRadius.circular(
                        NatterChildTheme.radiusPill,
                      ),
                      splashColor: NatterChildTheme.connect.withValues(
                        alpha: 0.14,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.045),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.10),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.close_rounded,
                          color: NatterChildTheme.textPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Image.asset(NatterBrand.logoPath, height: 42),
                  ),
                ),
                const SizedBox(
                  width: NatterChildTheme.iconButtonSize,
                  height: NatterChildTheme.iconButtonSize,
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                NatterChildTheme.screenHorizontalPadding,
                NatterChildTheme.spaceXl,
                NatterChildTheme.screenHorizontalPadding,
                NatterChildTheme.spaceLg,
              ),
              children: [
                AnimatedOpacity(
                  opacity: _showSeal ? 1 : 0,
                  duration: const Duration(milliseconds: 620),
                  curve: Curves.easeOutCubic,
                  child: AnimatedScale(
                    scale: _showSeal ? 1 : 0.88,
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutBack,
                    child: Column(
                      children: [
                        _NatterPromiseSeal(badge: badge),
                        const SizedBox(height: NatterChildTheme.spaceLg),
                        Text(
                          badge.title.toUpperCase(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: NatterChildTheme.grow.withValues(
                              alpha: 0.92,
                            ),
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: NatterChildTheme.spaceXl),

                AnimatedOpacity(
                  opacity: _showContent ? 1 : 0,
                  duration: const Duration(milliseconds: 540),
                  curve: Curves.easeOut,
                  child: AnimatedSlide(
                    offset: _showContent ? Offset.zero : const Offset(0, 0.045),
                    duration: const Duration(milliseconds: 620),
                    curve: Curves.easeOutCubic,
                    child: Column(
                      children: [
                        Text(
                          'Your promises are sealed',
                          textAlign: TextAlign.center,
                          style: NatterChildTheme.screenTitle.copyWith(
                            fontSize: 30,
                          ),
                        ),

                        const SizedBox(height: NatterChildTheme.spaceSm),

                        Text(
                          '${widget.name}, these promises are yours to carry into Natter.',
                          textAlign: TextAlign.center,
                          style: NatterChildTheme.screenSubtitle.copyWith(
                            fontSize: 15,
                            height: 1.42,
                          ),
                        ),

                        const SizedBox(height: NatterChildTheme.space2Xl),

                        ...widget.promises.map(
                          (promise) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: NatterChildTheme.spaceMd,
                            ),
                            child: _NatterSealedPromise(
                              label: promise,
                              icon: _promiseIcon(promise),
                              accent: _promiseAccent(promise),
                            ),
                          ),
                        ),

                        const SizedBox(height: NatterChildTheme.spaceLg),

                        Text(
                          'Your Natter journey begins here.',
                          textAlign: TextAlign.center,
                          style: NatterChildTheme.bodyStrong.copyWith(
                            color: NatterChildTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          AnimatedOpacity(
            opacity: _showEnter ? 1 : 0,
            duration: const Duration(milliseconds: 500),
            child: AnimatedSlide(
              offset: _showEnter ? Offset.zero : const Offset(0, 0.20),
              duration: const Duration(milliseconds: 580),
              curve: Curves.easeOutCubic,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  NatterChildTheme.screenHorizontalPadding,
                  NatterChildTheme.spaceSm,
                  NatterChildTheme.screenHorizontalPadding,
                  NatterChildTheme.screenBottomPadding,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Connect',
                          style: TextStyle(
                            color: NatterChildTheme.connect,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '  ·  ',
                          style: TextStyle(
                            color: NatterChildTheme.textMuted.withValues(
                              alpha: 0.70,
                            ),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Protect',
                          style: TextStyle(
                            color: NatterChildTheme.protect,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '  ·  ',
                          style: TextStyle(
                            color: NatterChildTheme.textMuted.withValues(
                              alpha: 0.70,
                            ),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Grow',
                          style: TextStyle(
                            color: NatterChildTheme.grow,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: NatterChildTheme.spaceMd),

                    _NatterEnterButton(onPressed: _enterNatter),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NatterPromiseSeal extends StatelessWidget {
  const _NatterPromiseSeal({required this.badge});

  final NatterBadge badge;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: NatterChildTheme.connect.withValues(alpha: 0.17),
            blurRadius: 34,
            spreadRadius: 2,
            offset: const Offset(-10, 0),
          ),
          BoxShadow(
            color: NatterChildTheme.protect.withValues(alpha: 0.15),
            blurRadius: 34,
            spreadRadius: 1,
            offset: const Offset(10, -4),
          ),
          BoxShadow(
            color: NatterChildTheme.grow.withValues(alpha: 0.14),
            blurRadius: 32,
            spreadRadius: 0,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        width: 126,
        height: 126,
        padding: const EdgeInsets.all(1.4),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            colors: [
              NatterChildTheme.connect,
              NatterChildTheme.protect,
              NatterChildTheme.grow,
              NatterChildTheme.connect,
            ],
          ),
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0B2038).withValues(alpha: 0.82),
              ),
              child: Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: badge.color.withValues(alpha: 0.10),
                  border: Border.all(
                    color: badge.color.withValues(alpha: 0.30),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: badge.color.withValues(alpha: 0.14),
                      blurRadius: 18,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const _NatterShieldMark(size: 64),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NatterShieldMark extends StatelessWidget {
  const _NatterShieldMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: const _NatterShieldPainter()),
    );
  }
}

class _NatterShieldPainter extends CustomPainter {
  const _NatterShieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final shield = Path()
      ..moveTo(w * 0.50, h * 0.07)
      ..cubicTo(w * 0.63, h * 0.15, w * 0.75, h * 0.20, w * 0.89, h * 0.22)
      ..lineTo(w * 0.89, h * 0.52)
      ..cubicTo(w * 0.89, h * 0.68, w * 0.79, h * 0.78, w * 0.60, h * 0.84)
      ..cubicTo(w * 0.52, h * 0.92, w * 0.43, h * 0.97, w * 0.34, h * 0.99)
      ..cubicTo(w * 0.37, h * 0.90, w * 0.39, h * 0.84, w * 0.39, h * 0.80)
      ..cubicTo(w * 0.20, h * 0.73, w * 0.11, h * 0.64, w * 0.11, h * 0.52)
      ..lineTo(w * 0.11, h * 0.22)
      ..cubicTo(w * 0.25, h * 0.20, w * 0.37, h * 0.15, w * 0.50, h * 0.07)
      ..close();

    final bounds = Rect.fromLTWH(0, 0, w, h);

    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF17284F), Color(0xFF06112E)],
      ).createShader(bounds)
      ..style = PaintingStyle.fill;

    canvas.drawPath(shield, fill);

    final outline = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.065
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(shield, outline);

    canvas.save();
    canvas.clipPath(shield);

    final gloss = Path()
      ..moveTo(w * 0.18, h * 0.25)
      ..quadraticBezierTo(w * 0.45, h * 0.11, w * 0.70, h * 0.20)
      ..lineTo(w * 0.55, h * 0.34)
      ..quadraticBezierTo(w * 0.34, h * 0.28, w * 0.18, h * 0.40)
      ..close();

    canvas.drawPath(
      gloss,
      Paint()..color = Colors.white.withValues(alpha: 0.075),
    );

    canvas.restore();

    final dotY = h * 0.55;
    final dotRadius = w * 0.057;

    final dots = [
      (Offset(w * 0.33, dotY), NatterChildTheme.connect),
      (Offset(w * 0.50, dotY), NatterChildTheme.protect),
      (Offset(w * 0.67, dotY), NatterChildTheme.grow),
    ];

    for (final dot in dots) {
      canvas.drawCircle(dot.$1, dotRadius, Paint()..color = dot.$2);

      canvas.drawCircle(
        dot.$1.translate(-dotRadius * 0.25, -dotRadius * 0.30),
        dotRadius * 0.22,
        Paint()..color = Colors.white.withValues(alpha: 0.30),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NatterShieldPainter oldDelegate) {
    return false;
  }
}

class _NatterSealedPromise extends StatelessWidget {
  const _NatterSealedPromise({
    required this.label,
    required this.icon,
    required this.accent,
  });

  final String label;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(NatterChildTheme.radiusLarge),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 62),
          padding: const EdgeInsets.fromLTRB(12, 9, 14, 9),
          decoration: BoxDecoration(
            color: const Color(0xFF10233D).withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(NatterChildTheme.radiusLarge),
            border: Border.all(color: accent.withValues(alpha: 0.22)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.25)),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: accent, size: 19),
              ),

              const SizedBox(width: NatterChildTheme.spaceMd),

              Expanded(
                child: Text(
                  label,
                  style: NatterChildTheme.cardTitle.copyWith(fontSize: 16),
                ),
              ),

              Icon(
                Icons.check_rounded,
                color: accent.withValues(alpha: 0.84),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NatterEnterButton extends StatefulWidget {
  const _NatterEnterButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_NatterEnterButton> createState() => _NatterEnterButtonState();
}

class _NatterEnterButtonState extends State<_NatterEnterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Enter Natter',
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(NatterChildTheme.radiusPill),
            boxShadow: [
              BoxShadow(
                color: NatterChildTheme.connect.withValues(alpha: 0.10),
                blurRadius: 24,
                spreadRadius: -2,
              ),
              BoxShadow(
                color: NatterChildTheme.protect.withValues(alpha: 0.07),
                blurRadius: 28,
                spreadRadius: -5,
              ),
              BoxShadow(
                color: NatterChildTheme.grow.withValues(alpha: 0.10),
                blurRadius: 24,
                spreadRadius: -3,
              ),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(1.1),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  NatterChildTheme.connect,
                  NatterChildTheme.protect,
                  NatterChildTheme.grow,
                ],
              ),
              borderRadius: BorderRadius.circular(NatterChildTheme.radiusPill),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(NatterChildTheme.radiusPill),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onPressed,
                    onHighlightChanged: (pressed) {
                      if (_pressed == pressed) return;

                      setState(() {
                        _pressed = pressed;
                      });
                    },
                    splashColor: NatterChildTheme.connect.withValues(
                      alpha: 0.13,
                    ),
                    highlightColor: Colors.white.withValues(alpha: 0.04),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      height: NatterChildTheme.primaryButtonHeight,
                      decoration: BoxDecoration(
                        color: const Color(
                          0xFF0B2038,
                        ).withValues(alpha: _pressed ? 0.90 : 0.78),
                        borderRadius: BorderRadius.circular(
                          NatterChildTheme.radiusPill,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Enter Natter',
                            style: NatterChildTheme.button.copyWith(
                              color: NatterChildTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: NatterChildTheme.spaceSm),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: NatterChildTheme.textPrimary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GraduationScreen extends StatelessWidget {
  const GraduationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return Scaffold(
      backgroundColor: NatterBrand.blue,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.school_rounded,
                size: 80,
                color: NatterBrand.yellow,
              ),
              const SizedBox(height: 24),

              const Text(
                'You are ready to graduate',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'You have shown kindness, built friendships, and learned how to communicate safely online.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 40),

              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    calmRoute(const GraduationCeremonyScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: NatterBrand.yellow,
                  foregroundColor: Colors.black,
                ),
                child: const Text(
                  'Begin Graduation',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class GraduationCeremonyScreen extends StatefulWidget {
  const GraduationCeremonyScreen({super.key});

  @override
  State<GraduationCeremonyScreen> createState() =>
      _GraduationCeremonyScreenState();
}

class _GraduationCeremonyScreenState extends State<GraduationCeremonyScreen> {
  double opacity = 0;

  @override
  void initState() {
    super.initState();

    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => opacity = 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return Scaffold(
      backgroundColor: NatterBrand.blue,
      body: SafeArea(
        child: Center(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 800),
            opacity: opacity,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    size: 90,
                    color: NatterBrand.yellow,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Congratulations',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'You are now a Natter Graduate 🎓',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'You have shown kindness, patience, and strong digital communication skills.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton(
                    onPressed: () {
                      state.completeGraduation();

                      Navigator.pushAndRemoveUntil(
                        context,
                        calmRoute(const ChatsScreen()),
                        (route) => false,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: NatterBrand.yellow,
                      foregroundColor: Colors.black,
                    ),
                    child: const Text(
                      'Finish',
                      style: TextStyle(fontWeight: FontWeight.w900),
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

class DigitalReadinessReportScreen extends StatelessWidget {
  final ParentChildProfile child;

  const DigitalReadinessReportScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    final readinessStage = parentReadinessStageForState(state);

    return NatterScreenScaffold(
      worldStage: readinessStage.worldStage,
      onBack: () {
        Navigator.pop(context);
      },
      showLogo: true,
      logoSize: 42,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),

          const NatterScreenHeader(
            title: 'Digital Readiness',
            subtitle:
                'A growing picture of confidence, communication and independence.',
            compact: true,
          ),

          const SizedBox(height: 24),
          NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(24),
            borderRadius: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    NatterIconBadge(
                      icon: Icons.auto_awesome_rounded,
                      accent: NatterBrand.yellow,
                      glow: NatterGlowTone.hope,
                      size: 44,
                      iconSize: 21,
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Text(
                        'Their readiness journey',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                Text(
                  _readinessStageTitle(readinessStage),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    height: 1.1,
                  ),
                ),

                const SizedBox(height: 9),

                Text(
                  _readinessStageDescription(readinessStage, child.name),
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.74),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    height: 1.45,
                  ),
                ),

                const SizedBox(height: 24),

                _ReadinessJourneyPath(stage: readinessStage),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(22),
            borderRadius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NatterSectionHeader(
                  title: 'Strengths taking shape',
                  subtitle:
                      'Positive habits Natter has seen developing over time.',
                ),

                const SizedBox(height: 18),

                if (state.positiveMessages == 0 &&
                    state.kindnessRewrites == 0 &&
                    state.completedSharedQuests == 0 &&
                    state.conversationStartersUsed == 0)
                  NatterSurface(
                    style: NatterSurfaceStyle.quiet,
                    padding: const EdgeInsets.all(16),
                    borderRadius: 20,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const NatterIconBadge(
                          icon: Icons.eco_rounded,
                          accent: NatterBrand.green,
                          glow: NatterGlowTone.grow,
                          size: 40,
                          iconSize: 19,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'It’s still early in ${child.name}’s journey. '
                            'Strengths will begin to appear here as Natter '
                            'sees positive communication habits taking shape.',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.74),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  if (state.positiveMessages >= 10)
                    _readinessStrengthRow(
                      icon: Icons.favorite_rounded,
                      title: 'Kind communication',
                      description:
                          'Positive messages are becoming a regular part of ${child.name}’s communication.',
                      accent: NatterBrand.green,
                    ),

                  if (state.kindnessRewrites >= 3)
                    _readinessStrengthRow(
                      icon: Icons.edit_rounded,
                      title: 'Thoughtful message choices',
                      description:
                          '${child.name} has shown willingness to pause, reflect and choose kinder wording.',
                      accent: NatterBrand.green,
                    ),

                  if (state.completedSharedQuests >= 3)
                    _readinessStrengthRow(
                      icon: Icons.people_alt_rounded,
                      title: 'Friendship building',
                      description:
                          '${child.name} is taking part in activities that strengthen positive friendship habits.',
                      accent: NatterBrand.blue,
                    ),

                  if (state.conversationStartersUsed >= 3)
                    _readinessStrengthRow(
                      icon: Icons.chat_bubble_rounded,
                      title: 'Confident conversation',
                      description:
                          '${child.name} is becoming more confident beginning positive conversations.',
                      accent: NatterBrand.yellow,
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(22),
            borderRadius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NatterSectionHeader(
                  title: 'Journey highlights',
                  subtitle:
                      'A simple record of the experiences helping their journey grow.',
                ),

                const SizedBox(height: 18),

                _readinessHighlightRow(
                  icon: Icons.favorite_rounded,
                  title: 'Positive messages',
                  value: state.positiveMessages,
                  accent: NatterBrand.green,
                ),

                const SizedBox(height: 10),

                _readinessHighlightRow(
                  icon: Icons.edit_rounded,
                  title: 'Kindness rewrites',
                  value: state.kindnessRewrites,
                  accent: NatterBrand.green,
                ),

                const SizedBox(height: 10),

                _readinessHighlightRow(
                  icon: Icons.people_alt_rounded,
                  title: 'Shared quests completed',
                  value: state.completedSharedQuests,
                  accent: NatterBrand.blue,
                ),

                const SizedBox(height: 10),

                _readinessHighlightRow(
                  icon: Icons.chat_bubble_rounded,
                  title: 'Conversation starters used',
                  value: state.conversationStartersUsed,
                  accent: NatterBrand.yellow,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NatterSurface(
            style: NatterSurfaceStyle.primary,
            padding: const EdgeInsets.all(22),
            borderRadius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const NatterSectionHeader(
                  title: 'What comes next',
                  subtitle:
                      'A gentle interpretation of where their journey is heading.',
                ),

                const SizedBox(height: 18),

                NatterSurface(
                  style: NatterSurfaceStyle.quiet,
                  padding: const EdgeInsets.all(16),
                  borderRadius: 20,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NatterIconBadge(
                        icon: Icons.explore_rounded,
                        accent: Colors.white,
                        glow: NatterGlowTone.connect,
                        size: 40,
                        iconSize: 19,
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Text(
                          _readinessNextStepText(readinessStage, child.name),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.76),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AvatarPreview extends StatelessWidget {
  final AvatarData avatar;
  final double size;

  const AvatarPreview({super.key, required this.avatar, this.size = 96});

  @override
  Widget build(BuildContext context) {
    final faceOptions = ['🙂', '😄', '😎', '🤩'];
    final hairOptions = ['🟫', '⬛', '🟨', '🟧'];
    final accessoryOptions = ['•', '🕶', '🎀', '🧢'];

    final face = faceOptions[avatar.faceIndex % faceOptions.length];
    final hair = hairOptions[avatar.hairIndex % hairOptions.length];
    final accessory =
        accessoryOptions[avatar.accessoryIndex % accessoryOptions.length];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: avatar.shirtColor.withOpacity(0.22),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withOpacity(0.28), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: size * 0.16,
            child: Text(hair, style: TextStyle(fontSize: size * 0.18)),
          ),
          Text(face, style: TextStyle(fontSize: size * 0.38)),
          if (accessory != '•')
            Positioned(
              bottom: size * 0.12,
              child: Text(accessory, style: TextStyle(fontSize: size * 0.16)),
            ),
        ],
      ),
    );
  }
}

class AvatarBuilderScreen extends StatefulWidget {
  const AvatarBuilderScreen({super.key});

  @override
  State<AvatarBuilderScreen> createState() => _AvatarBuilderScreenState();
}

class _AvatarBuilderScreenState extends State<AvatarBuilderScreen> {
  late AvatarData draft;

  final skinPalette = const [
    Color(0xFFF2C9A0),
    Color(0xFFD9A77C),
    Color(0xFFB97C5A),
    Color(0xFF8A5A44),
  ];

  final hairPalette = const [
    Color(0xFF3E2723),
    Color(0xFF1B1B1B),
    Color(0xFFD4A017),
    Color(0xFF8D6E63),
  ];

  final shirtPalette = const [
    NatterBrand.blue,
    NatterBrand.green,
    NatterBrand.pink,
    NatterBrand.purple,
    NatterBrand.yellow,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    draft = AppStateScope.of(context).avatar;
  }

  Widget _pickerButton({required String label, required VoidCallback onTap}) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withOpacity(0.14),
        foregroundColor: Colors.white,
      ),
      child: Text(label),
    );
  }

  Widget _colorDot({
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.white : Colors.white.withOpacity(0.24),
            width: selected ? 3 : 1.5,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return BrandScaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Avatar Builder'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BrandCard(
            child: Column(
              children: [
                AvatarPreview(avatar: draft, size: 130),
                const SizedBox(height: 14),
                const Text(
                  'Make your Natter character',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Choose the look that feels most like you.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.84),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Face and style',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _pickerButton(
                      label: 'Face',
                      onTap: () {
                        setState(() {
                          draft = draft.copyWith(
                            faceIndex: draft.faceIndex + 1,
                          );
                        });
                      },
                    ),
                    _pickerButton(
                      label: 'Hair',
                      onTap: () {
                        setState(() {
                          draft = draft.copyWith(
                            hairIndex: draft.hairIndex + 1,
                          );
                        });
                      },
                    ),
                    _pickerButton(
                      label: 'Accessory',
                      onTap: () {
                        setState(() {
                          draft = draft.copyWith(
                            accessoryIndex: draft.accessoryIndex + 1,
                          );
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Skin tone',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: skinPalette.map((c) {
                    return _colorDot(
                      color: c,
                      selected: draft.skinColor == c,
                      onTap: () {
                        setState(() {
                          draft = draft.copyWith(skinColor: c);
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Hair colour',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: hairPalette.map((c) {
                    return _colorDot(
                      color: c,
                      selected: draft.hairColor == c,
                      onTap: () {
                        setState(() {
                          draft = draft.copyWith(hairColor: c);
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Shirt colour',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: shirtPalette.map((c) {
                    return _colorDot(
                      color: c,
                      selected: draft.shirtColor == c,
                      onTap: () {
                        setState(() {
                          draft = draft.copyWith(shirtColor: c);
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                state.updateAvatar(draft);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Avatar saved! ✨')),
                );
              },
              child: const Text('Save Avatar'),
            ),
          ),
        ],
      ),
    );
  }
}

/// A child-owned identity space with optional character creation.
/// Do not reintroduce legacy levels, points, badges or the old builder here.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  String _initialFor(String name) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? 'N' : trimmed.substring(0, 1).toUpperCase();
  }

  Widget _promiseRow(String promise) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: NatterChildTheme.spaceMd),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: NatterChildTheme.grow.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(NatterChildTheme.radiusSmall),
            ),
            child: const Icon(
              Icons.favorite_rounded,
              size: 18,
              color: NatterChildTheme.grow,
            ),
          ),
          const SizedBox(width: NatterChildTheme.spaceLg),
          Expanded(child: Text(promise, style: NatterChildTheme.bodyStrong)),
        ],
      ),
    );
  }

  Widget _promisesCard(List<String> promises) {
    return NatterChildSurface(
      style: NatterChildSurfaceStyle.quiet,
      padding: const EdgeInsets.symmetric(
        horizontal: NatterChildTheme.spaceXl,
        vertical: NatterChildTheme.spaceSm,
      ),
      child: promises.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: NatterChildTheme.spaceLg),
              child: Text(
                'Your Natter promises will live here once they are saved.',
                style: NatterChildTheme.body,
              ),
            )
          : Column(
              children: [
                for (var i = 0; i < promises.length; i++) ...[
                  _promiseRow(promises[i]),
                  if (i < promises.length - 1)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: NatterChildTheme.border,
                    ),
                ],
              ],
            ),
    );
  }

  Widget _savedPromises(AppState state) {
    if (!state.hasActiveChildSession) {
      return _promisesCard(state.lastPromises);
    }

    // Promises persist on the child profile, whereas the legacy in-memory
    // lastPromises field is populated only when the rite is first completed.
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: state.childDocRef().snapshots(),
      builder: (context, snapshot) {
        final saved = snapshot.data?.data()?['promises'];
        final storedPromises = <String>[];
        if (saved is List) {
          storedPromises.addAll(
            saved.whereType<String>().where((p) => p.trim().isNotEmpty),
          );
        }
        return _promisesCard(
          storedPromises.isNotEmpty ? storedPromises : state.lastPromises,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final name = state.effectiveChildName;
    final ownAvatar = state.ownAvatarSource;
    final friendCode = (state.activeChildFriendCode ?? '').trim();

    return BrandScaffold(
      background: const NatterChildBackground(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const BrandedAppBarTitle(title: 'My Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.maybePop(context),
        ),
      ),
      child: ListView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          NatterChildTheme.screenHorizontalPadding,
          NatterChildTheme.spaceLg,
          NatterChildTheme.screenHorizontalPadding,
          NatterChildTheme.space3Xl,
        ),
        children: [
          const NatterChildSectionHeader(
            title: 'Your Natter space',
            subtitle: 'A little corner of Natter that belongs to you.',
          ),
          const SizedBox(height: NatterChildTheme.spaceXl),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(NatterChildTheme.radiusLarge),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 24,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(NatterChildTheme.radiusLarge),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: NatterChildTheme.spaceXl,
                    vertical: NatterChildTheme.space3Xl,
                  ),
                  decoration: BoxDecoration(
                    color: NatterChildTheme.surface.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(
                      NatterChildTheme.radiusLarge,
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.085),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 110,
                        height: 110,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              NatterChildTheme.connect.withValues(alpha: 0.24),
                              NatterChildTheme.grow.withValues(alpha: 0.10),
                            ],
                          ),
                          border: Border.all(
                            color: NatterChildTheme.connect.withValues(
                              alpha: 0.38,
                            ),
                            width: 1.3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: NatterChildTheme.connect.withValues(
                                alpha: 0.12,
                              ),
                              blurRadius: 28,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: ownAvatar == null
                            ? Text(_initialFor(name), style: NatterChildTheme.screenTitle.copyWith(fontSize: 52))
                            : NatterOwnAvatarPortrait(
                                key: ValueKey(ownAvatar.document.path + ownAvatar.authUid),
                                source: ownAvatar,
                                size: 106,
                                fallback: Text(_initialFor(name), style: NatterChildTheme.screenTitle.copyWith(fontSize: 52)),
                              ),
                      ),
                      const SizedBox(height: NatterChildTheme.spaceXl),
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: NatterChildTheme.screenTitle.copyWith(
                          fontSize: 32,
                        ),
                      ),
                      const SizedBox(height: NatterChildTheme.spaceSm),
                      const Text(
                        'Your space to connect, protect and grow.',
                        textAlign: TextAlign.center,
                        style: NatterChildTheme.screenSubtitle,
                      ),
                      if (ownAvatar != null) ...[
                        const SizedBox(height: NatterChildTheme.spaceXl),
                        NatterChildPrimaryButton(
                          label: 'My character',
                          icon: Icons.auto_awesome_rounded,
                          onPressed: () => Navigator.push<void>(
                            context,
                            calmRoute<void>(NatterOwnAvatarEditor(source: ownAvatar)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: NatterChildTheme.space3Xl),
          const NatterChildSectionHeader(
            title: 'My Promises',
            subtitle: 'The things you chose to carry with you.',
          ),
          const SizedBox(height: NatterChildTheme.spaceLg),
          _savedPromises(state),
          const SizedBox(height: NatterChildTheme.space3Xl),
          const NatterChildSectionHeader(
            title: 'My Journey',
            subtitle: 'Every friendship has a story. So do you.',
          ),
          const SizedBox(height: NatterChildTheme.spaceLg),
          Semantics(
            button: true,
            label: 'Open your Journey',
            child: GestureDetector(
              onTap: () =>
                  Navigator.push(context, calmRoute(const JourneyScreen())),
              child: NatterChildSurface(
                style: NatterChildSurfaceStyle.raised,
                padding: const EdgeInsets.all(NatterChildTheme.spaceLg),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: NatterChildTheme.grow.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(
                          NatterChildTheme.radiusMedium,
                        ),
                      ),
                      child: const Icon(
                        Icons.spa_rounded,
                        color: NatterChildTheme.grow,
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: NatterChildTheme.spaceLg),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Explore your Journey',
                            style: NatterChildTheme.cardTitle,
                          ),
                          SizedBox(height: NatterChildTheme.spaceXs),
                          Text(
                            'The moments that are part of your story.',
                            style: NatterChildTheme.body,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: NatterChildTheme.spaceSm),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: NatterChildTheme.textSecondary,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (friendCode.isNotEmpty) ...[
            const SizedBox(height: NatterChildTheme.space3Xl),
            const NatterChildSectionHeader(
              title: 'My Friend Code',
              subtitle: 'Share your code with someone you know to connect.',
            ),
            const SizedBox(height: NatterChildTheme.spaceLg),
            NatterChildSurface(
              style: NatterChildSurfaceStyle.quiet,
              padding: EdgeInsets.zero,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(
                    NatterChildTheme.radiusLarge,
                  ),
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: friendCode));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Friend code copied')),
                    );
                  },
                  child: Semantics(
                    button: true,
                    label: 'Copy my friend code',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: NatterChildTheme.spaceXl,
                        vertical: NatterChildTheme.spaceLg,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  friendCode,
                                  style: NatterChildTheme.heroTitle.copyWith(
                                    color: NatterChildTheme.connect,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(
                                  height: NatterChildTheme.spaceXs,
                                ),
                                const Text(
                                  'Tap to copy',
                                  style: NatterChildTheme.caption,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: NatterChildTheme.connect.withValues(
                                alpha: 0.10,
                              ),
                              borderRadius: BorderRadius.circular(
                                NatterChildTheme.radiusSmall,
                              ),
                            ),
                            child: const Icon(
                              Icons.copy_rounded,
                              color: NatterChildTheme.connect,
                              size: 21,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: NatterChildTheme.space3Xl),
          NatterChildSurface(
            style: NatterChildSurfaceStyle.quiet,
            padding: const EdgeInsets.all(NatterChildTheme.spaceLg),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: NatterChildTheme.protect,
                  size: 25,
                ),
                SizedBox(width: NatterChildTheme.spaceMd),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your conversations are yours',
                        style: NatterChildTheme.cardTitle,
                      ),
                      SizedBox(height: NatterChildTheme.spaceXs),
                      Text(
                        'Parents understand friendships through guidance, '
                        'not by reading your messages.',
                        style: NatterChildTheme.body,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStatTile extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileStatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 145,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.84),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 24,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBarCard extends StatelessWidget {
  final AppState state;

  const _ProgressBarCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final percent = state.progressPercent;
    final progressText =
        '${state.progressValue}/${state.currentLevel.progressTarget}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          state.currentLevel.title,
          style: const TextStyle(
            color: NatterBrand.yellow,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: percent,
            minHeight: 14,
            backgroundColor: Colors.white.withOpacity(0.14),
            valueColor: const AlwaysStoppedAnimation<Color>(NatterBrand.green),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Progress: $progressText',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

String _formatChatListTimestamp(DateTime value) {
  final messageTime = value.toLocal();
  final now = DateTime.now();

  final today = DateTime(now.year, now.month, now.day);

  final messageDay = DateTime(
    messageTime.year,
    messageTime.month,
    messageTime.day,
  );

  final dayDifference = today.difference(messageDay).inDays;

  if (dayDifference == 0) {
    final hour = messageTime.hour.toString().padLeft(2, '0');
    final minute = messageTime.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  if (dayDifference == 1) {
    return 'Yesterday';
  }

  final day = messageTime.day.toString().padLeft(2, '0');
  final month = messageTime.month.toString().padLeft(2, '0');
  final year = (messageTime.year % 100).toString().padLeft(2, '0');

  return '$day.$month.$year';
}

class NatterChildAddFriendButton extends StatefulWidget {
  const NatterChildAddFriendButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<NatterChildAddFriendButton> createState() =>
      _NatterChildAddFriendButtonState();
}

class _NatterChildAddFriendButtonState
    extends State<NatterChildAddFriendButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const connectBlue = NatterBrand.blue;
    const radius = 999.0;

    return Semantics(
      button: true,
      label: 'Add Friend',
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOutCubic,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: connectBlue.withValues(alpha: _pressed ? 0.24 : 0.15),
                blurRadius: _pressed ? 16 : 24,
                spreadRadius: _pressed ? 0 : 1,
              ),
              BoxShadow(
                color: NatterBrand.pink.withValues(alpha: 0.07),
                blurRadius: 28,
                spreadRadius: -4,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 20,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onPressed,
                  onHighlightChanged: (pressed) {
                    if (_pressed == pressed) return;

                    setState(() {
                      _pressed = pressed;
                    });
                  },
                  splashColor: connectBlue.withValues(alpha: 0.16),
                  highlightColor: Colors.white.withValues(alpha: 0.04),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.fromLTRB(8, 7, 16, 7),
                    decoration: BoxDecoration(
                      color: const Color(
                        0xFF0B213A,
                      ).withValues(alpha: _pressed ? 0.80 : 0.68),
                      borderRadius: BorderRadius.circular(radius),
                      border: Border.all(
                        color: connectBlue.withValues(
                          alpha: _pressed ? 0.50 : 0.32,
                        ),
                        width: 1.1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: connectBlue.withValues(
                              alpha: _pressed ? 0.20 : 0.12,
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: connectBlue.withValues(
                                alpha: _pressed ? 0.58 : 0.40,
                              ),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: connectBlue.withValues(
                                  alpha: _pressed ? 0.22 : 0.13,
                                ),
                                blurRadius: 13,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.person_add_alt_1_rounded,
                            color: NatterChildTheme.textPrimary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 9),
                        const Text(
                          'Add Friend',
                          style: TextStyle(
                            color: NatterChildTheme.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Central friendship/conversation row for the child experience.
///
/// Keep the visual treatment here so every conversation row evolves
/// together rather than accumulating screen-specific styling.
class NatterChildChatTile extends StatefulWidget {
  const NatterChildChatTile({
    super.key,
    required this.name,
    required this.preview,
    required this.stageEmoji,
    required this.unreadCount,
    required this.hasUnread,
    required this.isBlocked,
    required this.onTap,
    this.lastMessageTime,
    this.avatar,
    this.hasFriendshipMoment = false,
    this.isHomeConnection = false,
  });

  final String name;
  final String preview;
  final String stageEmoji;
  final int unreadCount;
  final bool hasUnread;
  final bool isBlocked;
  final bool hasFriendshipMoment;
  final bool isHomeConnection;
  final VoidCallback onTap;
  final DateTime? lastMessageTime;

  // Avatar-ready: later we can supply the real friend's avatar
  // without changing the tile architecture again.
  final Widget? avatar;

  @override
  State<NatterChildChatTile> createState() => _NatterChildChatTileState();
}

class _NatterChildChatTileState extends State<NatterChildChatTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    const radius = 24.0;

    final initial = widget.name.trim().isNotEmpty
        ? widget.name.trim().substring(0, 1).toUpperCase()
        : '?';

    final timestampText = widget.lastMessageTime == null
        ? ''
        : _formatChatListTimestamp(widget.lastMessageTime!);

    final borderColor = _pressed
        ? Colors.white.withValues(alpha: 0.28)
        : widget.isBlocked
        ? NatterChildTheme.protect.withValues(alpha: 0.18)
        : widget.hasUnread
        ? NatterChildTheme.connect.withValues(alpha: 0.20)
        : widget.isHomeConnection
        ? NatterBrand.yellow.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.07);

    // Keep the fill deliberately light. The atmosphere underneath
    // should provide most of the colour.
    final glassTint = widget.isBlocked
        ? const Color(0xFF22152D).withValues(alpha: 0.16)
        : widget.hasUnread
        ? const Color(0xFF102B46).withValues(alpha: 0.17)
        : NatterChildTheme.surface.withValues(alpha: 0.14);

    return Padding(
      padding: const EdgeInsets.only(bottom: NatterChildTheme.spaceSm),
      child: Semantics(
        button: true,
        label: widget.isHomeConnection
            ? 'Home, message your grown-up${widget.unreadCount > 0 ? ', ${widget.unreadCount} unread' : ''}'
            : widget.isBlocked
            ? '${widget.name}, blocked friendship'
            : widget.hasFriendshipMoment
                ? '${widget.name}, friendship moment ready, ${widget.preview}'
                : '${widget.name}, ${widget.preview}',
        child: AnimatedScale(
          scale: _pressed ? 0.972 : 1.0,
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: _pressed ? 0.07 : 0.10),
                  blurRadius: _pressed ? 14 : 24,
                  offset: Offset(0, _pressed ? 2 : 7),
                ),
                if (widget.hasUnread)
                  BoxShadow(
                    color: NatterChildTheme.connect.withValues(alpha: 0.09),
                    blurRadius: 20,
                    spreadRadius: -4,
                  ),
                if (widget.isBlocked)
                  BoxShadow(
                    color: NatterChildTheme.protect.withValues(alpha: 0.08),
                    blurRadius: 20,
                    spreadRadius: -4,
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onTap,
                    onHighlightChanged: (pressed) {
                      if (_pressed == pressed) return;

                      setState(() {
                        _pressed = pressed;
                      });
                    },
                    splashColor: NatterChildTheme.connect.withValues(
                      alpha: 0.16,
                    ),
                    highlightColor: Colors.white.withValues(alpha: 0.045),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeOut,
                      constraints: const BoxConstraints(minHeight: 72),
                      padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
                      decoration: BoxDecoration(
                        color: glassTint,
                        borderRadius: BorderRadius.circular(radius),
                        border: Border.all(
                          color: borderColor,
                          width: widget.hasUnread ? 1.2 : 1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          // A tiny brightening while physically pressed.
                          Positioned.fill(
                            child: IgnorePointer(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 100),
                                color: _pressed
                                    ? Colors.white.withValues(alpha: 0.060)
                                    : Colors.transparent,
                              ),
                            ),
                          ),

                          Row(
                            children: [
                              // Identity orb. Later the real child avatar
                              // simply replaces the fallback initial.
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.045),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: widget.isHomeConnection
                                        ? NatterBrand.yellow.withValues(alpha: 0.28)
                                        : NatterChildTheme.connect.withValues(
                                            alpha: 0.24,
                                          ),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (widget.isHomeConnection
                                              ? NatterBrand.yellow
                                              : NatterChildTheme.connect)
                                          .withValues(alpha: 0.08),
                                      blurRadius: 12,
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child:
                                    widget.avatar ??
                                    Center(
                                      child: Text(
                                        initial,
                                        style: const TextStyle(
                                          color: NatterChildTheme.textPrimary,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                              ),

                              const SizedBox(width: NatterChildTheme.spaceMd),

                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: NatterChildTheme.cardTitle
                                          .copyWith(
                                            fontSize: 17,
                                            color: widget.isBlocked
                                                ? NatterChildTheme.textPrimary
                                                      .withValues(alpha: 0.84)
                                                : NatterChildTheme.textPrimary,
                                          ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      widget.preview,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: NatterChildTheme.caption.copyWith(
                                        fontSize: 13,
                                        color: widget.hasUnread
                                            ? NatterChildTheme.textSecondary
                                            : NatterChildTheme.textMuted,
                                        fontWeight: widget.hasUnread
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: NatterChildTheme.spaceSm),

                              if (widget.isBlocked)
                                SizedBox(
                                  width: 64,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      if (timestampText.isNotEmpty) ...[
                                        Text(
                                          timestampText,
                                          textAlign: TextAlign.center,
                                          style: NatterChildTheme.caption
                                              .copyWith(
                                                color: NatterChildTheme
                                                    .textMuted
                                                    .withValues(alpha: 0.68),
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 5),
                                      ],
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: NatterChildTheme.protect
                                              .withValues(alpha: 0.07),
                                          borderRadius: BorderRadius.circular(
                                            NatterChildTheme.radiusPill,
                                          ),
                                          border: Border.all(
                                            color: NatterChildTheme.protect
                                                .withValues(alpha: 0.24),
                                          ),
                                        ),
                                        child: Text(
                                          'Blocked',
                                          style: NatterChildTheme.caption
                                              .copyWith(
                                                color: NatterChildTheme
                                                    .textSecondary,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w900,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (widget.hasFriendshipMoment) ...[
                                      Image.asset(
                                        'assets/natter-bubble.webp',
                                        width: 23,
                                        height: 25,
                                      ),
                                      const SizedBox(width: 5),
                                    ],
                                    if (widget.hasUnread) ...[
                                      Container(
                                        width: 25,
                                        height: 25,
                                        decoration: BoxDecoration(
                                          color: NatterChildTheme.connect
                                              .withValues(alpha: 0.13),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: NatterChildTheme.connect
                                                .withValues(alpha: 0.40),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: NatterChildTheme.connect
                                                  .withValues(alpha: 0.14),
                                              blurRadius: 10,
                                            ),
                                          ],
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          widget.unreadCount > 9
                                              ? '9+'
                                              : '${widget.unreadCount}',
                                          style: const TextStyle(
                                            color: NatterChildTheme.textPrimary,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                    ],
                                    if (widget.isHomeConnection)
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 25,
                                        color: NatterChildTheme.textSecondary,
                                      )
                                    else
                                      SizedBox(
                                      width: 58,
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          if (timestampText.isNotEmpty) ...[
                                            Text(
                                              timestampText,
                                              textAlign: TextAlign.center,
                                              style: NatterChildTheme.caption
                                                  .copyWith(
                                                    color: widget.hasUnread
                                                        ? NatterChildTheme
                                                              .connect
                                                              .withValues(
                                                                alpha: 0.78,
                                                              )
                                                        : NatterChildTheme
                                                              .textMuted
                                                              .withValues(
                                                                alpha: 0.68,
                                                              ),
                                                    fontSize: 10.5,
                                                    fontWeight: widget.hasUnread
                                                        ? FontWeight.w800
                                                        : FontWeight.w700,
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                          ],
                                          Container(
                                            width: 34,
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(
                                                alpha: 0.045,
                                              ),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white.withValues(
                                                  alpha: 0.10,
                                                ),
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.10),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              widget.stageEmoji,
                                              style: const TextStyle(
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ChirpNudge extends StatefulWidget {
  final String message;
  final ValueChanged<bool>? onExpandedChanged;

  const ChirpNudge({super.key, required this.message, this.onExpandedChanged});

  @override
  State<ChirpNudge> createState() => _ChirpNudgeState();
}

class _ChirpNudgeState extends State<ChirpNudge> {
  bool _expanded = false;
  bool _visible = false;
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      setState(() {
        _visible = true;
      });
    });
  }

  Future<void> _dismiss() async {
    if (_expanded) {
      widget.onExpandedChanged?.call(false);
    }

    setState(() {
      _expanded = false;
      _visible = false;
    });

    await Future<void>.delayed(const Duration(milliseconds: 220));

    if (!mounted) return;

    setState(() {
      _dismissed = true;
    });
  }

  Widget _chirpOrb() {
    return Container(
      width: 50,
      height: 50,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF123253).withValues(alpha: 0.96),
        shape: BoxShape.circle,
        border: Border.all(
          color: NatterBrand.blue.withValues(alpha: 0.42),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: NatterBrand.blue.withValues(alpha: 0.28),
            blurRadius: 18,
            spreadRadius: 1,
          ),
          BoxShadow(
            color: NatterBrand.pink.withValues(alpha: 0.18),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Image.asset('assets/chirp_prompt.png', fit: BoxFit.contain),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_dismissed) {
      return const SizedBox.shrink();
    }

    final availableWidth = MediaQuery.sizeOf(context).width - 32;

    final expandedWidth = availableWidth > 360.0 ? 360.0 : availableWidth;

    return Semantics(
      button: true,
      label: _expanded
          ? 'Chirp friendship nudge'
          : 'Open Chirp friendship nudge',
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        child: AnimatedScale(
          scale: _visible ? 1 : 0.84,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                final nextExpanded = !_expanded;

                setState(() {
                  _expanded = nextExpanded;
                });

                widget.onExpandedChanged?.call(nextExpanded);
              },
              borderRadius: BorderRadius.circular(30),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                width: _expanded ? expandedWidth : 62,
                height: _expanded ? 88 : 62,
                padding: EdgeInsets.symmetric(
                  horizontal: _expanded ? 8 : 6,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _expanded
                      ? const Color(0xFF132745).withValues(alpha: 0.96)
                      : const Color(0xFF102946).withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(_expanded ? 24 : 31),
                  border: Border.all(
                    color: NatterBrand.blue.withValues(
                      alpha: _expanded ? 0.30 : 0.22,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: NatterBrand.blue.withValues(alpha: 0.16),
                      blurRadius: _expanded ? 24 : 18,
                      spreadRadius: _expanded ? 1 : 0,
                    ),
                    BoxShadow(
                      color: NatterBrand.pink.withValues(alpha: 0.12),
                      blurRadius: _expanded ? 30 : 22,
                      spreadRadius: _expanded ? 1 : 0,
                    ),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: _expanded
                      ? Row(
                          key: const ValueKey('chirp-expanded'),
                          children: [
                            _chirpOrb(),
                            const SizedBox(width: NatterChildTheme.spaceSm),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'CHIRP',
                                    style: TextStyle(
                                      color: NatterBrand.blue.withValues(
                                        alpha: 0.90,
                                      ),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    widget.message,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      height: 1.22,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Dismiss',
                              onPressed: _dismiss,
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Colors.white.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        )
                      : Center(
                          key: const ValueKey('chirp-collapsed'),
                          child: _chirpOrb(),
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatsHeaderWithChirp extends StatefulWidget {
  final AppState state;
  final Stream<List<ConversationRecord>>? conversationsStream;

  const _ChatsHeaderWithChirp({
    required this.state,
    required this.conversationsStream,
  });

  @override
  State<_ChatsHeaderWithChirp> createState() => _ChatsHeaderWithChirpState();
}

class _ChatsHeaderWithChirpState extends State<_ChatsHeaderWithChirp> {
  bool _chirpExpanded = false;

  Widget _header({required String? message}) {
    final hasNudge = message != null;
    final showExpanded = hasNudge && _chirpExpanded;

    return SizedBox(
      height: 96,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: showExpanded ? 0.12 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.state.effectiveChildName}’s chats',
                    style: NatterChildTheme.screenTitle,
                  ),
                  const SizedBox(height: NatterChildTheme.spaceXs),
                  const Text(
                    'Your friendships, all in one place.',
                    style: NatterChildTheme.screenSubtitle,
                  ),
                ],
              ),
            ),
          ),

          if (hasNudge)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              top: 0,
              right: 0,
              child: ChirpNudge(
                key: const ValueKey('chirp-contextual'),
                message: message,
                onExpandedChanged: (expanded) {
                  if (!mounted) return;

                  setState(() {
                    _chirpExpanded = expanded;
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final childId = widget.state.activeChildId;

    if (childId == null) {
      return _header(message: null);
    }

    return StreamBuilder<List<ConversationRecord>>(
      stream: widget.conversationsStream,
      builder: (context, snapshot) {
        final conversations = snapshot.data ?? const <ConversationRecord>[];

        if (conversations.isEmpty) {
          if (_chirpExpanded) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || !_chirpExpanded) return;

              setState(() {
                _chirpExpanded = false;
              });
            });
          }

          return _header(message: null);
        }

        final suggestedFriend = widget.state.friendNeedingNudge(
          conversations,
          childId,
        );

        if (suggestedFriend == null) {
          if (_chirpExpanded) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted || !_chirpExpanded) return;

              setState(() {
                _chirpExpanded = false;
              });
            });
          }

          return _header(message: null);
        }

        final message = suggestedFriend.type == 'reply'
            ? '${suggestedFriend.name} is waiting to hear from you 💛'
            : 'Maybe check in with ${suggestedFriend.name} 💛';

        return _header(message: message);
      },
    );
  }
}

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  AppState? _streamOwner;
  String? _streamParentId;
  String? _streamChildId;

  Stream<List<ChildContactRequest>>? _outgoingRequestsStream;
  Stream<List<ChildContactRequest>>? _incomingRequestsStream;
  Stream<List<ConversationRecord>>? _conversationsStream;
  StreamSubscription<List<ConversationRecord>>? _conversationSourceSubscription;

  @override
  void dispose() {
    // Release Firestore listeners when leaving the Chats route.
    _conversationSourceSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppStateScope.of(context);
    final parentId = state.activeParentId;
    final childId = state.activeChildId;

    // Flutter's StreamBuilder needs stable stream identities across rebuilds.
    // Only recreate listeners when the AppState or active child changes.
    if (identical(state, _streamOwner) &&
        parentId == _streamParentId &&
        childId == _streamChildId) {
      return;
    }

    // Cancel the previous child's source before swapping stream identities.
    _conversationSourceSubscription?.cancel();
    _conversationSourceSubscription = null;

    _streamOwner = state;
    _streamParentId = parentId;
    _streamChildId = childId;

    if (parentId == null || childId == null) {
      _outgoingRequestsStream = null;
      _incomingRequestsStream = null;
      _conversationsStream = null;
      return;
    }

    _outgoingRequestsStream = state.outgoingFriendRequestsForChildStream(
      parentId: parentId,
      childId: childId,
    );
    _incomingRequestsStream = state.incomingFriendRequestsForChildStream(
      parentId: parentId,
      childId: childId,
    );
    // Chirp and the conversation list observe one Firestore source.
    // Pause when neither listens, resume on reattachment. Dispose cancels it.
    _conversationsStream = state
        .conversationsForChildStream(childId: childId)
        .asBroadcastStream(
          onListen: (subscription) {
            _conversationSourceSubscription = subscription;
            if (subscription.isPaused) subscription.resume();
          },
          onCancel: (subscription) {
            subscription.pause();
          },
        );

  }

  Widget _smallErrorCard(String message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1C2A48),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _pendingFriendshipCard({
    required String name,
    required String title,
    required String message,
  }) {
    final trimmedName = name.trim();
    final initial = trimmedName.isNotEmpty
        ? trimmedName.substring(0, 1).toUpperCase()
        : '?';

    const radius = 24.0;
    const connectBlue = NatterBrand.blue;

    return Padding(
      padding: const EdgeInsets.only(bottom: NatterChildTheme.spaceSm),
      child: Semantics(
        container: true,
        label: '$title. $message',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 82),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: connectBlue.withValues(alpha: 0.055),
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(color: connectBlue.withValues(alpha: 0.16)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.09),
                    blurRadius: 22,
                    offset: const Offset(0, 7),
                  ),
                  BoxShadow(
                    color: connectBlue.withValues(alpha: 0.045),
                    blurRadius: 28,
                    spreadRadius: -5,
                  ),
                ],
              ),
              child: Row(
                children: [
                  // A friendship that is not quite complete yet.
                  // The partial ring gives pending friendships their
                  // own visual language without turning this into a
                  // conventional status card.
                  SizedBox(
                    width: 50,
                    height: 50,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 50,
                          height: 50,
                          child: CircularProgressIndicator(
                            value: 0.56,
                            strokeWidth: 1.0,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.020,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              connectBlue.withValues(alpha: 0.38),
                            ),
                          ),
                        ),
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: connectBlue.withValues(alpha: 0.16),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: connectBlue.withValues(alpha: 0.11),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: NatterChildTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: NatterChildTheme.spaceMd),

                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: NatterChildTheme.cardTitle.copyWith(
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                message,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: NatterChildTheme.caption.copyWith(
                                  fontSize: 12.5,
                                  height: 1.24,
                                  color: NatterChildTheme.textSecondary
                                      .withValues(alpha: 0.82),
                                ),
                              ),
                            ),
                            const SizedBox(width: NatterChildTheme.spaceSm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: connectBlue.withValues(alpha: 0.09),
                                borderRadius: BorderRadius.circular(
                                  NatterChildTheme.radiusPill,
                                ),
                                border: Border.all(
                                  color: connectBlue.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Text(
                                'Pending',
                                style: NatterChildTheme.caption.copyWith(
                                  color: connectBlue.withValues(alpha: 0.88),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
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
          ),
        ),
      ),
    );
  }

  Widget _pendingOutgoingCard(ChildContactRequest request) {
    final name = request.recipientChildName.trim();

    return _pendingFriendshipCard(
      name: name,
      title: name.isEmpty
          ? 'Friendship request sent'
          : 'Waiting to connect with $name',
      message: name.isEmpty
          ? 'Waiting for their grown-up to approve.'
          : 'Waiting for $name’s grown-up to approve.',
    );
  }

  Widget _pendingIncomingCard(ChildContactRequest request) {
    final name = request.requesterChildName.trim();

    return _pendingFriendshipCard(
      name: name,
      title: name.isEmpty
          ? 'Someone wants to connect'
          : '$name wants to connect',
      message: 'Waiting for your grown-up to approve.',
    );
  }

  String friendshipEmoji(String band) {
    switch (band) {
      case 'flourishing':
        return '✨';
      case 'trusted':
        return '🌳';
      case 'strong':
        return '🌿';
      case 'growing':
        return '🌱';
      default:
        return '🌰';
    }
  }

  void _showFriendRequestSentNotice(
    BuildContext context, {
    required String friendName,
  }) {
    const connectBlue = NatterBrand.blue;

    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          padding: EdgeInsets.zero,
          duration: const Duration(seconds: 4),
          content: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 11, 16, 11),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B2038).withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: connectBlue.withValues(alpha: 0.30),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: connectBlue.withValues(alpha: 0.14),
                      blurRadius: 24,
                      spreadRadius: -2,
                    ),
                    BoxShadow(
                      color: NatterBrand.pink.withValues(alpha: 0.07),
                      blurRadius: 28,
                      spreadRadius: -6,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: connectBlue.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: connectBlue.withValues(alpha: 0.38),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: connectBlue.withValues(alpha: 0.16),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.person_add_alt_1_rounded,
                        color: NatterChildTheme.textPrimary,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: NatterChildTheme.spaceMd),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CONNECT',
                            style: TextStyle(
                              color: connectBlue.withValues(alpha: 0.92),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            friendName.trim().isEmpty
                                ? 'Friend request sent'
                                : 'Request sent to $friendName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: NatterChildTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Waiting for their grown-up to approve.',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: NatterChildTheme.textSecondary.withValues(
                                alpha: 0.82,
                              ),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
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
        ),
      );
  }

  void _showAddFriendNotice(
    BuildContext context, {
    required String title,
    required String message,
    required Color accent,
    required IconData icon,
    String label = 'CONNECT',
  }) {
    final messenger = ScaffoldMessenger.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          padding: EdgeInsets.zero,
          duration: const Duration(seconds: 4),
          content: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 11, 16, 11),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B2038).withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accent.withValues(alpha: 0.34)),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.16),
                      blurRadius: 24,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: 0.40),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.16),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color: NatterChildTheme.textPrimary,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: NatterChildTheme.spaceMd),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              color: accent.withValues(alpha: 0.94),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: NatterChildTheme.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: NatterChildTheme.textSecondary.withValues(
                                alpha: 0.82,
                              ),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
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
        ),
      );
  }

  Future<void> _addFriendDialog(BuildContext context) async {
    final state = AppStateScope.of(context);
    final controller = TextEditingController();
    final lettersController = TextEditingController();
    final numbersController = TextEditingController();

    final lettersFocus = FocusNode();
    final numbersFocus = FocusNode();

    final submitting = ValueNotifier<bool>(false);

    void syncFriendCode() {
      final letters = lettersController.text.toUpperCase().replaceAll(
        RegExp(r'[^A-Z]'),
        '',
      );
      final numbers = numbersController.text.replaceAll(RegExp(r'[^0-9]'), '');

      lettersController.value = TextEditingValue(
        text: letters,
        selection: TextSelection.collapsed(offset: letters.length),
      );

      numbersController.value = TextEditingValue(
        text: numbers,
        selection: TextSelection.collapsed(offset: numbers.length),
      );

      controller.text = [
        letters,
        if (letters.isNotEmpty || numbers.isNotEmpty) '-',
        numbers,
      ].join();
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return ValueListenableBuilder<bool>(
          valueListenable: submitting,
          builder: (context, isSubmitting, _) {
            return Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.all(18),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0B244A),
                      Color(0xFF091C3A),
                      Color(0xFF08203F),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(
                    NatterChildTheme.radiusLarge,
                  ),
                  border: Border.all(
                    color: NatterChildTheme.connect.withValues(alpha: 0.42),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: NatterChildTheme.connect.withValues(alpha: 0.20),
                      blurRadius: 34,
                      spreadRadius: 1,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.28),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            NatterChildTheme.connect.withValues(alpha: 0.24),
                            NatterChildTheme.connect.withValues(alpha: 0.08),
                            Colors.transparent,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: NatterChildTheme.connect.withValues(
                              alpha: 0.30,
                            ),
                            blurRadius: 30,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              NatterChildTheme.connect.withValues(alpha: 0.30),
                              NatterChildTheme.connect.withValues(alpha: 0.12),
                            ],
                          ),
                          border: Border.all(
                            color: NatterChildTheme.connect.withValues(
                              alpha: 0.52,
                            ),
                            width: 1.4,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.person_add_alt_1_rounded,
                          color: NatterChildTheme.textPrimary,
                          size: 29,
                        ),
                      ),
                    ),
                    const SizedBox(height: NatterChildTheme.spaceMd),
                    const Text(
                      'Add a friend',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: NatterChildTheme.textPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 24,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Ask your friend for their Natter code.',
                      textAlign: TextAlign.center,
                      style: NatterChildTheme.body.copyWith(
                        color: NatterChildTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Their grown-up will approve the friendship.',
                      textAlign: TextAlign.center,
                      style: NatterChildTheme.caption.copyWith(
                        color: NatterChildTheme.textMuted.withValues(
                          alpha: 0.84,
                        ),
                      ),
                    ),
                    if (isSubmitting) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: NatterBrand.yellow,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Sending request...',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: lettersController,
                            enabled: !isSubmitting,
                            focusNode: lettersFocus,
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.characters,
                            autocorrect: false,
                            enableSuggestions: false,
                            maxLength: 3,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: 'ABC',
                              hintStyle: TextStyle(
                                color: Colors.white.withOpacity(0.35),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2,
                              ),
                              filled: true,
                              fillColor: NatterChildTheme.connect.withValues(
                                alpha: 0.085,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 18,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.10),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.10),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(18),
                                ),
                                borderSide: BorderSide(
                                  color: NatterChildTheme.connect.withValues(
                                    alpha: 0.98,
                                  ),
                                  width: 2.0,
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              final cleaned = value.toUpperCase().replaceAll(
                                RegExp(r'[^A-Z]'),
                                '',
                              );

                              if (cleaned != value) {
                                lettersController.value = TextEditingValue(
                                  text: cleaned,
                                  selection: TextSelection.collapsed(
                                    offset: cleaned.length,
                                  ),
                                );
                              }

                              syncFriendCode();

                              if (cleaned.length == 3) {
                                numbersFocus.requestFocus();
                              }
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '-',
                            style: TextStyle(
                              color: NatterChildTheme.connect.withValues(
                                alpha: 0.92,
                              ),
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              height: 1,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 4,
                          child: TextField(
                            controller: numbersController,
                            enabled: !isSubmitting,
                            focusNode: numbersFocus,
                            keyboardType: TextInputType.number,
                            autocorrect: false,
                            enableSuggestions: false,
                            maxLength: 4,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: '1234',
                              hintStyle: TextStyle(
                                color: Colors.white.withOpacity(0.35),
                                fontWeight: FontWeight.w800,
                                letterSpacing: 2,
                              ),
                              filled: true,
                              fillColor: NatterChildTheme.connect.withValues(
                                alpha: 0.085,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 18,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.10),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(18),
                                borderSide: BorderSide(
                                  color: Colors.white.withOpacity(0.10),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: const BorderRadius.all(
                                  Radius.circular(18),
                                ),
                                borderSide: BorderSide(
                                  color: NatterChildTheme.connect.withValues(
                                    alpha: 0.98,
                                  ),
                                  width: 2.0,
                                ),
                              ),
                            ),
                            onChanged: (value) {
                              final cleaned = value.replaceAll(
                                RegExp(r'[^0-9]'),
                                '',
                              );

                              if (cleaned != value) {
                                numbersController.value = TextEditingValue(
                                  text: cleaned,
                                  selection: TextSelection.collapsed(
                                    offset: cleaned.length,
                                  ),
                                );
                              }

                              syncFriendCode();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: NatterChildTheme.textSecondary,
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.025,
                              ),
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  NatterChildTheme.radiusPill,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                                    final code = controller.text
                                        .trim()
                                        .toUpperCase();
                                    final friendResult = await state
                                        .findChildByFriendCode(code);
                                    final friendName = friendResult?['name'];

                                    if (friendResult == null ||
                                        friendName == null ||
                                        friendName.isEmpty) {
                                      Navigator.pop(ctx);
                                      _showAddFriendNotice(
                                        context,
                                        title: 'Code not recognised',
                                        message:
                                            'Check the code and try again.',
                                        accent: NatterChildTheme.connect,
                                        icon: Icons.search_off_rounded,
                                      );
                                      return;
                                    }

                                    if (friendResult['childId'] ==
                                        state.activeChildId) {
                                      Navigator.pop(ctx);
                                      _showAddFriendNotice(
                                        context,
                                        title: 'That code is yours',
                                        message:
                                            'Ask your friend for their Natter code instead.',
                                        accent: NatterBrand.pink,
                                        icon: Icons.person_outline_rounded,
                                        label: 'NOT THIS ONE',
                                      );
                                      return;
                                    }

                                    if (friendName == null) {
                                      Navigator.pop(ctx);
                                      _showAddFriendNotice(
                                        context,
                                        title: 'Code not recognised',
                                        message:
                                            'Check the code and try again.',
                                        accent: NatterChildTheme.connect,
                                        icon: Icons.search_off_rounded,
                                      );
                                      return;
                                    }

                                    if (state.isApproved(friendName)) {
                                      Navigator.pop(ctx);
                                      _showAddFriendNotice(
                                        context,
                                        title:
                                            '$friendName is already connected',
                                        message:
                                            'You can find them in your chats.',
                                        accent: NatterBrand.green,
                                        icon:
                                            Icons.check_circle_outline_rounded,
                                        label: 'CONNECTED',
                                      );
                                      return;
                                    }

                                    if (state.isPending(friendName)) {
                                      Navigator.pop(ctx);
                                      _showAddFriendNotice(
                                        context,
                                        title: '$friendName is already waiting',
                                        message:
                                            'A grown-up still needs to approve this friendship.',
                                        accent: NatterChildTheme.connect,
                                        icon: Icons.hourglass_top_rounded,
                                        label: 'PENDING',
                                      );
                                      return;
                                    }

                                    submitting.value = true;

                                    try {
                                      await state
                                          .createFriendRequestViaFunction(
                                            targetFriendCode:
                                                friendResult['friendCode']!,
                                          );

                                      Navigator.pop(ctx);

                                      if (!state.hasSeenAddFriendSuccess) {
                                        state.hasSeenAddFriendSuccess = true;
                                        state.onboardingStep = 4;
                                        await state.saveChildOnboardingState();
                                        state.notifyListeners();
                                      }

                                      if (!context.mounted) return;

                                      _showFriendRequestSentNotice(
                                        context,
                                        friendName: friendName,
                                      );
                                    } on FirebaseFunctionsException catch (e) {
                                      if (!context.mounted) return;

                                      debugPrint(
                                        'CREATE FRIEND REQUEST ERROR '
                                        'code=${e.code} message=${e.message} details=${e.details}',
                                      );

                                      _showAddFriendNotice(
                                        context,
                                        title: 'Request not sent',
                                        message:
                                            'Something got in the way. Try again in a moment.',
                                        accent: NatterBrand.pink,
                                        icon: Icons.error_outline_rounded,
                                        label: 'TRY AGAIN',
                                      );
                                    } catch (e) {
                                      if (!context.mounted) return;

                                      debugPrint(
                                        'CREATE FRIEND REQUEST UNKNOWN ERROR: $e',
                                      );

                                      _showAddFriendNotice(
                                        context,
                                        title: 'Request not sent',
                                        message:
                                            'Something got in the way. Try again in a moment.',
                                        accent: NatterBrand.pink,
                                        icon: Icons.error_outline_rounded,
                                        label: 'TRY AGAIN',
                                      );
                                    } finally {
                                      submitting.value = false;
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              elevation: 0,
                              backgroundColor: NatterChildTheme.connect
                                  .withValues(alpha: 0.30),
                              foregroundColor: NatterChildTheme.textPrimary,
                              disabledBackgroundColor: Colors.white.withValues(
                                alpha: 0.04,
                              ),
                              shadowColor: NatterChildTheme.connect.withValues(
                                alpha: 0.26,
                              ),
                              side: BorderSide(
                                color: NatterChildTheme.connect.withValues(
                                  alpha: 0.72,
                                ),
                                width: 1.3,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  NatterChildTheme.radiusPill,
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: NatterChildTheme.textPrimary,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.person_add_alt_1_rounded,
                                        size: 18,
                                      ),
                                      SizedBox(width: 7),
                                      Text(
                                        'Request',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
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
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showCelebrationCard(
    BuildContext context, {
    required String title,
    required String message,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(18),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.88),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withOpacity(0.18)),
              boxShadow: [
                BoxShadow(
                  color: NatterBrand.yellow.withOpacity(0.20),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: NatterBrand.yellow.withOpacity(0.14),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: NatterBrand.yellow.withOpacity(0.45),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: NatterBrand.yellow,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 26,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.92),
                    fontWeight: FontWeight.w700,
                    height: 1.4,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Keep Going ✨'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _levelCard(AppState state) {
    return BrandCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                color: NatterBrand.yellow,
                size: 22,
              ),
              SizedBox(width: 8),
              Text(
                'Your Natter Level',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            state.currentLevel.title,
            style: const TextStyle(
              color: NatterBrand.yellow,
              fontWeight: FontWeight.w900,
              fontSize: 22,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            state.currentLevel.description,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          _ProgressBarCard(state: state),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Kindness Streak',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${state.kindnessStreak} positive messages in a row 🔥',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  state.kindnessStreak < 3
                      ? 'Reach 3 for Kindness Spark.'
                      : state.kindnessStreak < 5
                      ? 'Reach 5 for Heart Starter.'
                      : state.kindnessStreak < 10
                      ? 'Reach 10 for Kindness Rocket.'
                      : 'Amazing streak — keep it going!',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileCard(BuildContext context, AppState state) {
    return BrandCard(
      child: Row(
        children: [
          AvatarPreview(avatar: state.avatar, size: 74),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.effectiveChildName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${state.kindnessStars} stars • ${state.kindnessStreak} streak',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.84),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.push(context, calmRoute(const ProfileScreen())),
            child: const Text('Profile'),
          ),
        ],
      ),
    );
  }

  Widget _dailyQuestCard(AppState state) {
    return BrandCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(state.dailyQuest.icon, color: NatterBrand.yellow, size: 24),
              const SizedBox(width: 8),
              const Text(
                'Daily Quest',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            state.dailyQuest.title,
            style: const TextStyle(
              color: NatterBrand.yellow,
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            state.dailyQuest.description,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (state.dailyQuestProgress / state.dailyQuest.target).clamp(
                0,
                1,
              ),
              minHeight: 12,
              backgroundColor: Colors.white.withOpacity(0.14),
              valueColor: AlwaysStoppedAnimation<Color>(
                state.dailyQuestCompleted
                    ? NatterBrand.green
                    : NatterBrand.yellow,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            state.dailyQuestCompleted
                ? 'Complete! +${state.dailyQuest.rewardStars} stars earned ✨'
                : 'Progress: ${state.dailyQuestProgress}/${state.dailyQuest.target}',
            style: TextStyle(
              color: Colors.white.withOpacity(0.86),
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _friendCodeCard(BuildContext context, AppState state) {
    return BrandCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.qr_code_rounded, color: NatterBrand.yellow, size: 22),
              SizedBox(width: 8),
              Text(
                'Your friend code',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.16)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    state.myFriendCode,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(
                        text:
                            'Add me on Natter with my friend code: ${state.myFriendCode}',
                      ),
                    );

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Friend code copied! Share it with a friend.',
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: NatterBrand.green,
                    foregroundColor: Colors.black,
                  ),
                  child: const Text('Copy'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: NatterChildTheme.spaceSm),
      child: NatterChildSurface(
        style: NatterChildSurfaceStyle.hero,
        padding: const EdgeInsets.fromLTRB(
          NatterChildTheme.spaceXl,
          NatterChildTheme.space2Xl,
          NatterChildTheme.spaceXl,
          NatterChildTheme.spaceXl,
        ),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              padding: const EdgeInsets.all(NatterChildTheme.spaceSm),
              decoration: BoxDecoration(
                color: NatterChildTheme.connect.withValues(alpha: 0.10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: NatterChildTheme.connect.withValues(alpha: 0.22),
                ),
              ),
              child: Image.asset('assets/chirp_welcome.png'),
            ),

            const SizedBox(height: NatterChildTheme.spaceLg),

            const Text(
              'Your chats start here',
              textAlign: TextAlign.center,
              style: NatterChildTheme.heroTitle,
            ),

            const SizedBox(height: NatterChildTheme.spaceSm),

            const Text(
              'Use Add Friend to start building your Natter circle.',
              textAlign: TextAlign.center,
              style: NatterChildTheme.body,
            ),

            const SizedBox(height: NatterChildTheme.spaceLg),

            const Text(
              'Your grown-up will approve new friendships.',
              textAlign: TextAlign.center,
              style: NatterChildTheme.caption,
            ),
          ],
        ),
      ),
    );
  }

  IconData _avatarIcon(String? avatar) {
    switch ((avatar ?? '').toLowerCase()) {
      case 'rocket':
        return Icons.rocket_launch_rounded;
      case 'planet':
        return Icons.public_rounded;
      case 'heart':
        return Icons.favorite_rounded;
      case 'shield':
        return Icons.shield_rounded;
      case 'bolt':
        return Icons.bolt_rounded;
      case 'leaf':
        return Icons.eco_rounded;
      case 'owl':
        return Icons.nightlight_round;
      case 'star':
      default:
        return Icons.star_rounded;
    }
  }

  Widget _homeConnectionCard(BuildContext context, AppState state) {
    final parentId = state.activeParentId;
    final childId = state.activeChildId;
    if (parentId == null || childId == null) {
      return const SizedBox.shrink();
    }

    return FamilyUnreadCount(
      key: ValueKey('family-home-$parentId-$childId'),
      parentId: parentId,
      childId: childId,
      asParent: false,
      builder: (context, unreadCount) => NatterChildChatTile(
        name: 'Home',
        preview: 'Message your grown-up',
        stageEmoji: '',
        isHomeConnection: true,
        avatar: const Icon(
          Icons.home_rounded,
          color: NatterBrand.yellow,
          size: 26,
        ),
        unreadCount: unreadCount,
        hasUnread: unreadCount > 0,
        isBlocked: false,
        onTap: () => Navigator.push(
          context,
          calmRoute(
            FamilyConversationScreen(
              parentId: parentId,
              childId: childId,
              title: 'Home',
              isParent: false,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final ownAvatar = state.ownAvatarSource;
    final schoolFriends = state.sameSchoolFriends;
    final yearFriends = state.sameYearFriends;
    final realApprovedContacts = state.approvedContacts.where((f) {
      final name = f.name.trim().toLowerCase();

      return name.isNotEmpty &&
          name != 'ava' &&
          name != 'leo' &&
          name != 'test';
    }).toList();

    final isNewChild = realApprovedContacts.isEmpty;
    final chats = realApprovedContacts
        .map(
          (f) =>
              ChatPreview(name: f.name, last: 'No messages yet', unread: false),
        )
        .toList();

    return BrandScaffold(
      background: const NatterChildBackground(),
      appBar: NatterChildTopBar(
        profileIcon: _avatarIcon(state.effectiveChildAvatar),
        profilePortrait: ownAvatar == null ? null : NatterOwnAvatarPortrait(
          key: ValueKey(ownAvatar.document.path + ownAvatar.authUid),
          source: ownAvatar,
          size: 34,
          fallback: Icon(_avatarIcon(state.effectiveChildAvatar), color: NatterChildTheme.textPrimary, size: 22),
        ),
        friendCode: state.activeChildFriendCode ?? '',
        onProfileTap: () =>
            Navigator.push(context, calmRoute(const ProfileScreen())),
        onFriendCodeTap: () {
          final code = state.activeChildFriendCode ?? '';
          if (code.isEmpty) return;

          Clipboard.setData(ClipboardData(text: code));

          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Code copied')));
        },
        onJourneyTap: () =>
            Navigator.push(context, calmRoute(const JourneyScreen())),
      ),
      floatingActionButton: NatterChildAddFriendButton(
        onPressed: () => _addFriendDialog(context),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      child: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: RepaintBoundary(
                  child: ListView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
                    children: [
                      _ChatsHeaderWithChirp(
                        state: state,
                        conversationsStream: _conversationsStream,
                      ),
                      const SizedBox(height: 12),
                      _homeConnectionCard(context, state),
                      const SizedBox(height: 12),
                      if (!isNewChild)
                        BrandCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Daily Spark',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                state.todaySpark,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () {
                                    state.recordConversationStarterUse();

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Nice start! 🌟'),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    'Try it',
                                    style: TextStyle(
                                      color: NatterBrand.yellow,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (!isNewChild) const SizedBox(height: 12),

                      if (!isNewChild) _friendCodeCard(context, state),

                      if (!isNewChild) const SizedBox(height: 12),

                      StreamBuilder<List<ChildContactRequest>>(
                        stream: _outgoingRequestsStream,
                        builder: (context, outgoingSnapshot) {
                          if (outgoingSnapshot.hasError) {
                            return _smallErrorCard(
                              'Could not load outgoing requests: ${outgoingSnapshot.error}',
                            );
                          }

                          final outgoing = outgoingSnapshot.data ?? [];

                          return StreamBuilder<List<ChildContactRequest>>(
                            stream: _incomingRequestsStream,
                            builder: (context, incomingSnapshot) {
                              if (incomingSnapshot.hasError) {
                                return _smallErrorCard(
                                  'Could not load incoming requests: ${incomingSnapshot.error}',
                                );
                              }

                              final incoming = incomingSnapshot.data ?? [];
                              final hasPending =
                                  outgoing.isNotEmpty || incoming.isNotEmpty;

                              return StreamBuilder<List<ConversationRecord>>(
                                stream: _conversationsStream,
                                builder: (context, conversationSnapshot) {
                                  if (conversationSnapshot.hasError) {
                                    return _smallErrorCard(
                                      'Could not load conversations: ${conversationSnapshot.error}',
                                    );
                                  }

                                  if (conversationSnapshot.connectionState ==
                                          ConnectionState.waiting &&
                                      !conversationSnapshot.hasData) {
                                    return const SizedBox.shrink();
                                  }

                                  final conversations =
                                      conversationSnapshot.data ?? [];
                                  final sortedConversations =
                                      List<ConversationRecord>.from(
                                        conversations,
                                      )..sort((a, b) {
                                        final byActivity = b.lastMessageTime
                                            .compareTo(a.lastMessageTime);

                                        if (byActivity != 0) {
                                          return byActivity;
                                        }

                                        return a.id.compareTo(b.id);
                                      });

                                  if (conversations.isEmpty && !hasPending) {
                                    return _buildEmptyState(context);
                                  }

                                  return Column(
                                    children: [
                                      ...sortedConversations.map((
                                        conversation,
                                      ) {
                                        String otherChildName = '';

                                        for (final name
                                            in conversation.participantNames) {
                                          if (name !=
                                              state.effectiveChildName) {
                                            otherChildName = name;
                                            break;
                                          }
                                        }
                                        if (otherChildName.isEmpty &&
                                            conversation
                                                .participantNames
                                                .isNotEmpty) {
                                          otherChildName = conversation
                                              .participantNames
                                              .first;
                                        }

                                        final isBlocked = conversation
                                            .isBlockedFor(state.activeChildId!);

                                        final unreadCount =
                                            conversation.unreadCount;
                                        final hasUnread =
                                            conversation.hasUnread;

                                        String previewText;

                                        if (isBlocked) {
                                          previewText = 'Blocked';
                                        } else if (conversation
                                            .lastMessage
                                            .isEmpty) {
                                          previewText = 'Tap to start chatting';
                                        } else if (conversation
                                                .lastMessageSenderChildId ==
                                            state.activeChildId) {
                                          previewText =
                                              'You: ${conversation.lastMessage}';
                                        } else {
                                          previewText =
                                              conversation.lastMessage;
                                        }

                                        final friendshipHealth =
                                            conversation.friendshipHealth;
                                        final repairMomentum =
                                            conversation.repairMomentum;
                                        final friendshipBand = state
                                            .friendshipHealthBand(
                                              friendshipHealth:
                                                  friendshipHealth,
                                              repairMomentum: repairMomentum,
                                            );

                                        final viewerId = state.activeChildId;
                                        final participants = conversation.participantChildIds;
                                        final canShowAvatar = ownAvatar != null &&
                                            viewerId != null &&
                                            conversation.status == 'active' &&
                                            participants.length == 2 &&
                                            participants[0] != participants[1] &&
                                            participants.contains(viewerId);
                                        final otherId = canShowAvatar
                                            ? participants.firstWhere((id) => id != viewerId)
                                            : null;
                                        return NatterChildChatTile(
                                          key: ValueKey(conversation.id),
                                          avatar: otherId == null ? null : NatterFriendAvatarPortrait(
                                            key: ValueKey((conversation.id, ownAvatar!.authUid, viewerId, otherId)),
                                            conversationId: conversation.id,
                                            viewer: ownAvatar!,
                                            viewerChildId: viewerId!,
                                            friendChildId: otherId,
                                            sharingPaused: conversation.blockedByChildIds.isNotEmpty,
                                            fallback: Center(child: Text(
                                              otherChildName.trim().isEmpty ? '?' : otherChildName.trim()[0].toUpperCase(),
                                              style: const TextStyle(
                                                color: NatterChildTheme.textPrimary,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            )),
                                          ),
                                          hasFriendshipMoment: conversation
                                                  .friendshipMoment
                                                  ?.isPendingFor(state.activeChildId) ??
                                              false,
                                          name: otherChildName,
                                          preview: previewText,
                                          stageEmoji: friendshipEmoji(
                                            friendshipBand,
                                          ),
                                          unreadCount: unreadCount,
                                          hasUnread: hasUnread,
                                          isBlocked: isBlocked,
                                          lastMessageTime:
                                              conversation
                                                      .lastMessage
                                                      .isEmpty ||
                                                  conversation
                                                          .lastMessageTime
                                                          .millisecondsSinceEpoch <=
                                                      0
                                              ? null
                                              : conversation.lastMessageTime,
                                          onTap: () {
                                            Navigator.push(
                                              context,
                                              calmRoute(
                                                ChatScreen(
                                                  contactName: otherChildName,
                                                  conversationId:
                                                      conversation.id,
                                                  friendshipId:
                                                      conversation.friendshipId,
                                                ),
                                              ),
                                            );
                                          },
                                        );
                                      }).toList(),

                                      ...outgoing
                                          .map(
                                            (request) =>
                                                _pendingOutgoingCard(request),
                                          )
                                          .toList(),
                                      ...incoming
                                          .map(
                                            (request) =>
                                                _pendingIncomingCard(request),
                                          )
                                          .toList(),

                                      const SizedBox(height: 12),
                                    ],
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                      if (!isNewChild && schoolFriends.isNotEmpty) ...[
                        BrandCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Your School Circle',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${schoolFriends.length} friends from your school',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.85),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${yearFriends.length} from your year group',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.65),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 28),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 120,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.25),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            bottom: 16,
            child: SafeArea(
              child: GestureDetector(
                onTap: () async {
                  final shouldExit = await showDialog<bool>(
                    context: context,
                    barrierDismissible: true,
                    builder: (dialogContext) {
                      return AlertDialog(
                        backgroundColor: NatterBrand.navy,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        title: const Text(
                          'Leave Natter?',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        content: const Text(
                          'Are you sure you want to leave this child space?',
                          style: TextStyle(color: Colors.white70, height: 1.4),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(dialogContext, false);
                            },
                            child: const Text(
                              'Stay here',
                              style: TextStyle(
                                color: Colors.white70,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(dialogContext, true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: NatterBrand.pink,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Leave',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      );
                    },
                  );

                  if (shouldExit != true) return;
                  if (!context.mounted) return;

                  try {
                    final state = AppStateScope.of(context);

                    await state.unlinkActiveChildDevice();
                    await state.clearRememberedDeviceMode();

                    if (!context.mounted) return;

                    Navigator.pushAndRemoveUntil(
                      context,
                      calmRoute(const FamilyJourneyWelcomeScreen()),
                      (_) => false,
                    );
                  } catch (e) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Could not reset this device: $e'),
                      ),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: NatterBrand.pink.withOpacity(0.55),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: NatterBrand.pink.withOpacity(0.45),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.logout_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FriendshipQuestCard extends StatelessWidget {
  final Friend friend;

  const _FriendshipQuestCard({required this.friend});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Friendship Journey is being upgraded.'),
          ),
        );
      },
      child: BrandCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${friend.name} ${friend.stars}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    friend.friendshipStage,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.82),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: friend.meterPercent),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return LinearProgressIndicator(
                          value: value,
                          minHeight: 10,
                          backgroundColor: Colors.white.withOpacity(0.14),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            NatterBrand.green,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Quest progress: ${friend.activeQuestProgress}/${friend.activeQuestTarget}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.84),
                      fontWeight: FontWeight.w700,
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

class FriendshipJourneyScreen extends StatelessWidget {
  final String friendshipId;
  final String friendName;

  const FriendshipJourneyScreen({
    super.key,
    required this.friendshipId,
    required this.friendName,
  });

  String stageEmoji(String stage) {
    switch (stage) {
      case 'seedling':
        return '🌰';
      case 'growing':
        return '🌱';
      case 'strong':
        return '🌿';
      case 'trusted':
        return '⭐';
      case 'flourishing':
        return '✨';
      default:
        return '🌰';
    }
  }

  String stageTitle(String stage) {
    switch (stage) {
      case 'seedling':
        return 'Seedling Friendship';
      case 'growing':
        return 'Growing Friendship';
      case 'strong':
        return 'Strong Friendship';
      case 'trusted':
        return 'Trusted Friendship';
      case 'flourishing':
        return 'Flourishing Friendship';
      default:
        return 'Seedling Friendship';
    }
  }

  String momentDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();

      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];

      return '${date.day} ${months[date.month - 1]} ${date.year}';
    }

    return '';
  }

  Widget _pathLine() {
    return Container(
      width: 16,
      height: 2,
      color: Colors.white.withOpacity(0.16),
    );
  }

  Widget _pathStage(String emoji, bool active, {bool unlocked = true}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: active
            ? [
                BoxShadow(
                  color: NatterBrand.green.withOpacity(0.35),
                  blurRadius: 16,
                  spreadRadius: 2,
                ),
              ]
            : [],
      ),
      child: Opacity(
        opacity: unlocked || active ? 1 : 0.38,
        child: Text(emoji, style: TextStyle(fontSize: active ? 34 : 26)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return ParentBrandScaffold(
      appBar: AppBar(
        title: Text(
          '$friendName Journey',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      child: StreamBuilder<List<Map<String, dynamic>>>(
        stream: state.friendshipMomentsStream(friendshipId: friendshipId),
        builder: (context, snapshot) {
          final moments = snapshot.data ?? [];

          if (moments.isEmpty) {
            return const Center(
              child: Text(
                'No friendship moments yet.',
                style: TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: moments.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                final latest = moments.first;
                final currentStage = (latest['toStage'] ?? 'seedling')
                    .toString();

                return Container(
                  margin: const EdgeInsets.only(bottom: 24),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF21345C),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Friendship Path',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.72),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _pathStage(
                            '🌰',
                            currentStage == 'seedling',
                            unlocked: true,
                          ),
                          _pathLine(),
                          _pathStage(
                            '🌱',
                            currentStage == 'growing',
                            unlocked: currentStage != 'seedling',
                          ),
                          _pathLine(),
                          _pathStage(
                            '🌿',
                            currentStage == 'strong',
                            unlocked:
                                currentStage == 'strong' ||
                                currentStage == 'trusted' ||
                                currentStage == 'flourishing',
                          ),
                          _pathLine(),
                          _pathStage(
                            '⭐',
                            currentStage == 'trusted',
                            unlocked:
                                currentStage == 'trusted' ||
                                currentStage == 'flourishing',
                          ),
                          _pathLine(),
                          _pathStage(
                            '✨',
                            currentStage == 'flourishing',
                            unlocked: currentStage == 'flourishing',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }

              final momentIndex = index - 1;
              final moment = moments[momentIndex];
              final title = (moment['title'] ?? 'Friendship Moment').toString();
              final description = (moment['description'] ?? '').toString();
              final fromStage = (moment['fromStage'] ?? '').toString();
              final toStage = (moment['toStage'] ?? '').toString();
              final dateText = momentDate(moment['createdAt']);
              final isLast = momentIndex == moments.length - 1;
              final isCurrent = momentIndex == 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Text(
                          stageEmoji(toStage),
                          style: const TextStyle(fontSize: 28),
                        ),
                        Container(
                          width: 3,
                          height: isLast ? 0 : 90,
                          color: Colors.white.withOpacity(0.12),
                        ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF243F6B),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isCurrent
                                ? NatterBrand.green.withOpacity(0.55)
                                : NatterBrand.green.withOpacity(0.18),
                            width: isCurrent ? 1.6 : 1,
                          ),
                          boxShadow: isCurrent
                              ? [
                                  BoxShadow(
                                    color: NatterBrand.green.withOpacity(0.24),
                                    blurRadius: 22,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : [],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'A new friendship level was reached',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.65),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (dateText.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                dateText,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.52),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                description,
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.82),
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _GraduationPoint extends StatelessWidget {
  final String text;

  const _GraduationPoint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.14)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String contactName;
  final String conversationId;
  final String friendshipId;

  const ChatScreen({
    super.key,
    required this.contactName,
    required this.conversationId,
    required this.friendshipId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  bool _sendInProgress = false;
  final controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? feedback;
  String? repairAcknowledgement;
  Timer? _repairAcknowledgementTimer;
  int _stallCounter = 0;
  Timer? _stallTimer;
  String _displayedBanner = 'none';
  DateTime? _bannerShownAt;
  Timer? _bannerTimer;
  String? _friendshipStageCelebration;
  Timer? _friendshipStageCelebrationTimer;
  String? _lastCelebratedStage;
  bool _openingFriendshipMoment = false;
  bool _burstCoachVisible = false;
  DateTime? _lastBurstCoachShownAt;
  Timer? _burstCoachHideTimer;
  bool _targetingCoachVisible = false;
  DateTime? _lastTargetingCoachShownAt;
  Timer? _targetingCoachHideTimer;
  bool _continuedTargetingCoachVisible = false;
  DateTime? _lastContinuedTargetingCoachShownAt;
  Timer? _continuedTargetingCoachHideTimer;
  DateTime? _lastRecoverySignalAt;

  Future<bool> _showSafetyCoachDialog({
    required String suggestion,
    required String reason,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(
                    const Color(0xFF081A34),
                    NatterBrand.pink,
                    0.13,
                  )!.withValues(alpha: 0.98),
                  const Color(0xFF07172F).withValues(alpha: 0.98),
                ],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: NatterBrand.pink.withValues(alpha: 0.34),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: NatterBrand.pink.withValues(alpha: 0.12),
                  blurRadius: 26,
                  spreadRadius: -3,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: NatterBrand.pink.withValues(alpha: 0.10),
                    border: Border.all(
                      color: NatterBrand.pink.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Icon(
                    Icons.favorite_border_rounded,
                    color: NatterBrand.pink.withValues(alpha: 0.96),
                    size: 25,
                  ),
                ),
                const SizedBox(height: 11),
                Text(
                  'PAUSE AND CHECK',
                  style: TextStyle(
                    color: NatterBrand.pink.withValues(alpha: 0.94),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Before you send',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  reason,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF102744).withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: NatterChildTheme.connect.withValues(alpha: 0.20),
                    ),
                  ),
                  child: Text(
                    suggestion,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      controller.text = suggestion;
                      controller.selection = TextSelection.fromPosition(
                        TextPosition(offset: controller.text.length),
                      );
                      Navigator.pop(ctx, false);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: NatterBrand.green.withValues(
                        alpha: 0.92,
                      ),
                      foregroundColor: Colors.black,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: const Text(
                      'Use kinder version',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text(
                          'Keep editing',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: NatterBrand.pink.withValues(
                            alpha: 0.08,
                          ),
                          side: BorderSide(
                            color: NatterBrand.pink.withValues(alpha: 0.32),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text(
                          'Send with care',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    return result ?? false;
  }

  void _showRepairAcknowledgement(String message) {
    _repairAcknowledgementTimer?.cancel();

    setState(() {
      repairAcknowledgement = message;
    });

    _repairAcknowledgementTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;

      setState(() {
        repairAcknowledgement = null;
      });
    });
  }

  Future<void> _pickStarter() async {
    final controllerText = await showDialog<String?>(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.85),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.white.withOpacity(0.18)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Conversation Starter',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Try one with ${widget.contactName}.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                ...ConversationStarters.forFriend(widget.contactName).map((
                  option,
                ) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () => Navigator.pop(ctx, option.message),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.16),
                          ),
                        ),
                        child: Text(
                          option.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ],
            ),
          ),
        );
      },
    );

    if (controllerText != null) {
      controller.text = controllerText;
      controller.selection = TextSelection.fromPosition(
        TextPosition(offset: controller.text.length),
      );

      final state = AppStateScope.of(context);
      state.recordConversationStarterUse();

      final friend = state.getFriendByName(widget.contactName);

      if (friend != null &&
          friend.activeQuestTitle.contains('Use a conversation starter')) {
        state.progressFriendQuest(widget.contactName);
      }
    }
  }

  void _showStallRescue() {
    if (_isSendLocked) return;

    showDialog(
      context: context,
      builder: (ctx) {
        final starters = ConversationStarters.forFriend(
          widget.contactName,
        ).take(3).toList();

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(20),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF21345C),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: NatterBrand.blue.withOpacity(0.26)),
              boxShadow: [
                BoxShadow(
                  color: NatterBrand.blue.withOpacity(0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: NatterBrand.blue.withOpacity(0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lightbulb_rounded,
                    color: NatterBrand.yellow,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Need a gentle starter?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Here are a few calm ways to keep chatting with ${widget.contactName}.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.76),
                    fontWeight: FontWeight.w700,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 16),
                ...starters.map((option) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        controller.text = option.message;
                        controller.selection = TextSelection.fromPosition(
                          TextPosition(offset: controller.text.length),
                        );
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2D466F),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),
                        child: Text(
                          option.label,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.90),
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Not now',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.72),
                      fontWeight: FontWeight.w800,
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

  void _startStallTimer() {
    _stallTimer?.cancel();

    if (_isSendLocked) return;
    if (controller.text.trim().isNotEmpty) return;

    _stallTimer = Timer(const Duration(seconds: 20), () {
      if (!mounted) return;
      if (_isSendLocked) return;
      if (controller.text.trim().isNotEmpty) return;

      _showStallRescue();
    });
  }

  // Reuse subscriptions when AppState notifications rebuild the chat screen.
  AppState? _chatStreamOwner;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _conversationStream;
  late Stream<List<Map<String, dynamic>>> _chatMessagesStream;
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _typingPresenceStream;
  String? _typingPresenceChildId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final owner = AppStateScope.of(context);
    if (identical(_chatStreamOwner, owner)) return;
    _chatStreamOwner = owner;
    _conversationStream = owner.conversationDocStream(widget.conversationId);
    _chatMessagesStream = owner.conversationMessagesStream(
      widget.conversationId,
    );
    _typingPresenceStream = null;
    _typingPresenceChildId = null;
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _typingPresenceFor(
    String otherChildId,
  ) {
    if (_typingPresenceStream == null ||
        _typingPresenceChildId != otherChildId) {
      _typingPresenceChildId = otherChildId;
      _typingPresenceStream = _chatStreamOwner!.conversationTypingPresenceStream(
        conversationId: widget.conversationId,
        childId: otherChildId,
      );
    }
    return _typingPresenceStream!;
  }

  Future<void> _sendMessageNow(
    String text, {
    bool flagged = false,
    String journeySendRoute = 'unverified',
  }) async {
    final state = AppStateScope.of(context);
    _stallTimer?.cancel();

    if (!_canSend) return;

    // Typing presence is not a send requirement: keep it updated without
    // waiting for its network round-trip before writing the message.
    unawaited(() async {
      try {
        await state.clearTyping(conversationId: widget.conversationId);
      } catch (error) {
        debugPrint('Natter: could not clear typing before send: $error');
      }
    }());

    // Keep the draft until Firestore acknowledges the message write, but
    // don't make the child wait for unrelated follow-up calculations.
    bool messageWritten = false;
    bool delivered;
    try {
      delivered = await state.sendMessageToConversation(
        conversationId: widget.conversationId,
        text: text,
        isFlagged: flagged,
        journeySendRoute: journeySendRoute,
        onMessageWritten: () {
          messageWritten = true;
          if (!mounted) return;
          // The stream may already display the new message. Clear its draft
          // now, while preserving any newer text typed during the request.
          if (controller.text.trim() == text.trim()) {
            controller.clear();
          }
          _journeyGuidanceSession.completeAttempt(delivered: true);
        },
      );
    } on FirebaseException catch (error, stackTrace) {
      debugPrint('Natter message send failed: ${error.plugin}/${error.code}');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        feedback = messageWritten
            ? 'Message sent, but a follow-up update could not complete.'
            : (kProfileMode
                  ? 'Message not sent (${error.code}). Please try again.'
                  : 'Message not sent. Please try again.');
      });
      return;
    } catch (error, stackTrace) {
      debugPrint('Natter message send failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        feedback = messageWritten
            ? 'Message sent, but a follow-up update could not complete.'
            : 'Message not sent. Please try again.';
      });
      return;
    }

    if (!delivered) {
      if (!mounted) return;
      setState(() {
        feedback = 'Message not delivered. Please try again.';
      });
      return;
    }

    if (!mounted) return;

    // Successful writes clear the composer in onMessageWritten, before the
    // slower friendship and behaviour updates finish.
    if (!flagged) {
      _sendLockTimer?.cancel();
      _sendLockedUntil = null;
    }

    // No artificial 700ms send-button flash. _sendInProgress already
    // prevents overlapping operations while follow-up work finishes.
    if (!mounted) return;
    if (feedback != null) {
      setState(() => feedback = null);
    }

    if (!flagged && !state.hasCompletedQuest) {
      state.hasCompletedQuest = true;
      state.notifyListeners();
    }

    _startStallTimer();
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final state = AppStateScope.of(context);

      await state.applySpikeHeatDecay(widget.conversationId);
      await state.applyEscalationDecay(widget.conversationId);
      await state.applyRepairDecay(widget.conversationId);
      await state.applyEscalationChainDecay(widget.conversationId);

      if (!mounted) return;

      await state.markConversationRead(widget.conversationId);
    });
  }

  // Tracks guidance during this chat's current composition session.
  // It is intentionally not a child-facing score.
  final JourneyGuidanceSession _journeyGuidanceSession =
      JourneyGuidanceSession();

  void _send() async {
    // Prevent duplicate taps while checks, delivery and updates are running.
    if (_sendInProgress) return;
    _sendInProgress = true;
    try {
      await _sendCheckedMessage();
    } finally {
      _sendInProgress = false;
    }
  }

  Future<void> _sendCheckedMessage() async {
    final state = AppStateScope.of(context);

    await _clearExpiredSendPause();

    await state.applySpikeHeatDecay(widget.conversationId);
    await state.applyEscalationDecay(widget.conversationId);
    await state.applyRepairDecay(widget.conversationId);
    await state.applyEscalationChainDecay(widget.conversationId);
    await state.clearExpiredTargetingWindow(widget.conversationId);

    final conversationSnap = await state
        .conversationsRef()
        .doc(widget.conversationId)
        .get();

    final conversationData = conversationSnap.data() ?? {};
    final escalationScore =
        (conversationData['conversationEscalationScore'] ?? 0) as num;
    final blockedByChildIds = List<String>.from(
      conversationData['blockedByChildIds'] ?? const [],
    );

    String otherChildId = '';
    final participantChildIds = List<String>.from(
      conversationData['participantChildIds'] ?? const [],
    );
    for (final id in participantChildIds) {
      if (id != state.activeChildId) {
        otherChildId = id;
        break;
      }
    }

    final isBlockedByMe = blockedByChildIds.contains(state.activeChildId);
    final isBlockedByOther =
        otherChildId.isNotEmpty && blockedByChildIds.contains(otherChildId);

    if (isBlockedByMe || isBlockedByOther) {
      setState(() {
        feedback = isBlockedByMe
            ? 'Unblock to continue chatting.'
            : 'This conversation is unavailable right now.';
      });
      return;
    }

    if (!_canSend || _isSendLocked) {
      return;
    }

    final text = controller.text.trim();

    if (text.isEmpty) return;

    if (state.isQuietNow()) {
      setState(() {
        feedback = "Quiet Hours are on — we’ll chat again later 🌙";
      });
      controller.clear();

      state.recordQuietHoursAttempt();

      if (state.activeParentId != null && state.activeChildId != null) {
        await state.recordChildSignal(
          parentId: state.activeParentId!,
          childId: state.activeChildId!,
          signal: ChildSignalEvent(
            type: 'quietHours',
            context: 'message_attempt',
            time: DateTime.now(),
          ),
        );
      }

      if (state.alertsQuietHours) {
        state.addAlert(
          AlertEvent(
            type: AlertType.quietHours,
            message: 'Message attempt during Quiet Hours.',
          ),
        );
      }
      return;
    }

    final safety = state.checkMessageSafety(text);
    final adjustedLevel = state.adjustedSafetyLevel(
      baseLevel: safety.level,
      conversationData: conversationData,
    );

    if (adjustedLevel == SafetyLevel.block) {
      _journeyGuidanceSession.recordGuidance();
      setState(() {
        feedback = safety.reason ?? "That word isn’t allowed on Natter.";
      });

      controller.clear();

      state.recordBlockedAttempt();

      await state.conversationsRef().doc(widget.conversationId).update({
        'spikeHeat': FieldValue.increment(2),
        'lastSpikeHeatAt': FieldValue.serverTimestamp(),
        'lastSpikeHeatReason': 'blocked_message',
      });

      if (state.activeChildId != null && otherChildId.isNotEmpty) {
        await state.recordTargetingConcern(
          conversationId: widget.conversationId,
          senderChildId: state.activeChildId!,
          targetChildId: otherChildId,
          reason: 'blocked_message',
        );
      }

      await state.addConversationEscalation(
        conversationId: widget.conversationId,
        amount: 3,
        reason: 'blocked_message',
      );

      await state.recordEscalationEvent(
        conversationId: widget.conversationId,
        severity: 4,
        reason: 'blocked_message',
      );

      await state.recordConversationOutcome(
        conversationId: widget.conversationId,
        outcome: 'blocked_message',
      );

      if (state.activeParentId != null && state.activeChildId != null) {
        await state.recordChildSignal(
          parentId: state.activeParentId!,
          childId: state.activeChildId!,
          signal: ChildSignalEvent(
            type: 'blockedWord',
            context: 'message_blocked',
            severity: 'strong',
            category: 'guidance',
            time: DateTime.now(),
          ),
        );
      }

      if (state.alertsBlockedWord) {
        state.addAlert(
          AlertEvent(
            type: AlertType.blockedWord,
            message: 'Blocked-word attempt during a conversation.',
          ),
        );
      }

      return;
    }

    if (adjustedLevel == SafetyLevel.protect) {
      _journeyGuidanceSession.recordGuidance();
      state.recordCoachPrompt();

      await state.conversationsRef().doc(widget.conversationId).update({
        'spikeHeat': FieldValue.increment(1),
        'lastSpikeHeatAt': FieldValue.serverTimestamp(),
        'lastSpikeHeatReason': 'protected_delivery',
      });

      await state.addConversationEscalation(
        conversationId: widget.conversationId,
        amount: 2,
        reason: 'protected_delivery',
      );

      await state.recordEscalationEvent(
        conversationId: widget.conversationId,
        severity: 3,
        reason: 'protected_delivery',
      );

      if (state.activeParentId != null && state.activeChildId != null) {
        await state.recordChildSignal(
          parentId: state.activeParentId!,
          childId: state.activeChildId!,
          signal: ChildSignalEvent(
            type: 'safetyCoach',
            context: 'protected_delivery_recommended',
            severity: 'gentle',
            category: 'coaching',
            time: DateTime.now(),
          ),
        );
      }

      final refreshedConversation = await state
          .conversationsRef()
          .doc(widget.conversationId)
          .get();

      final refreshedData = refreshedConversation.data() ?? {};

      final escalationChain =
          (refreshedData['recentEscalationChain'] ?? 0) as num;

      Future<void> recordProtectedDeliveryReasonSignal() async {
        if (state.activeParentId == null || state.activeChildId == null) {
          return;
        }

        final conversationSnap = await state
            .conversationsRef()
            .doc(widget.conversationId)
            .get();

        final conversationData = conversationSnap.data() ?? {};

        final burstActive =
            conversationData['burstCoachActive'] == true ||
            ((conversationData['recentMessageBurstCount'] ?? 0) as num) >= 4;

        final targetingCount = (conversationData['targetingCount'] ?? 0) as num;

        final targetingActive =
            conversationData['repeatedTargetingActive'] == true ||
            conversationData['continuedTargetingActive'] == true ||
            targetingCount >= 3;

        if (targetingActive) {
          await state.recordChildSignal(
            parentId: state.activeParentId!,
            childId: state.activeChildId!,
            signal: ChildSignalEvent(
              type: 'repeatedTargeting',
              context: 'repeated_targeting',
              severity: 'strong',
              category: 'guidance',
              time: DateTime.now(),
            ),
          );

          await state.recordConversationOutcome(
            conversationId: widget.conversationId,
            outcome: 'repeated_targeting',
          );

          return;
        }
      }

      final sendAnyway = await _showSafetyCoachDialog(
        suggestion:
            safety.suggestion ?? 'I’m upset. Can we talk about this calmly?',
        reason: escalationChain >= 5
            ? 'Natter is noticing repeated tense messages in this chat.'
            : escalationChain >= 3
            ? 'This message may land badly because the conversation is heating up.'
            : 'This message may land badly because the conversation has been getting tense.',
      );

      if (!mounted) return;

      if (sendAnyway) {
        state.recordCoachedMessageSentAnyway();
        await recordProtectedDeliveryReasonSignal();

        if (state.activeParentId != null && state.activeChildId != null) {
          await state.recordChildSignal(
            parentId: state.activeParentId!,
            childId: state.activeChildId!,
            signal: ChildSignalEvent(
              type: 'safetyCoach',
              context: 'sent_with_protected_delivery',
              severity: 'gentle',
              category: 'coaching',
              time: DateTime.now(),
            ),
          );
        }

        if (state.activeChildId != null && otherChildId.isNotEmpty) {
          await state.recordTargetingConcern(
            conversationId: widget.conversationId,
            senderChildId: state.activeChildId!,
            targetChildId: otherChildId,
            reason: 'sent_after_coaching',
          );
        }

        if (state.alertsSafetyCoach) {
          state.addAlert(
            AlertEvent(
              type: AlertType.safetyCoach,
              message: 'A coached message was sent with protected delivery.',
            ),
          );
        }

        await state.recordConversationOutcome(
          conversationId: widget.conversationId,
          outcome: 'protected_delivery',
        );

        await _sendMessageNow(text, flagged: true);
      } else {
        state.recordKindRewrite();
        _showRepairAcknowledgement('💛 That message helped calm things down.');

        if (state.activeParentId != null && state.activeChildId != null) {
          await state.recordChildSignal(
            parentId: state.activeParentId!,
            childId: state.activeChildId!,
            signal: ChildSignalEvent(
              type: 'safetyCoach',
              context: 'rewrite_used',
              severity: 'gentle',
              category: 'positive',
              time: DateTime.now(),
            ),
          );
        }

        if (state.alertsSafetyCoach) {
          state.addAlert(
            AlertEvent(
              type: AlertType.safetyCoach,
              message: 'A message was rewritten kindly.',
            ),
          );
        }

        state.addFriendshipPoints(widget.contactName, 3);

        setState(() {
          feedback = 'Good choice. Try a calmer version 💛';
        });
      }

      return;
    }

    if (adjustedLevel == SafetyLevel.coach) {
      _journeyGuidanceSession.recordGuidance();
      state.recordCoachPrompt();

      await state.conversationsRef().doc(widget.conversationId).update({
        'spikeHeat': FieldValue.increment(1),
        'lastSpikeHeatAt': FieldValue.serverTimestamp(),
        'lastSpikeHeatReason': 'coach_prompt',
      });

      if (state.activeChildId != null && otherChildId.isNotEmpty) {
        await state.recordTargetingConcern(
          conversationId: widget.conversationId,
          senderChildId: state.activeChildId!,
          targetChildId: otherChildId,
          reason: 'coach_prompt',
        );
      }

      await state.addConversationEscalation(
        conversationId: widget.conversationId,
        amount: 1,
        reason: 'coach_prompt',
      );

      await state.recordEscalationEvent(
        conversationId: widget.conversationId,
        severity: 1,
        reason: 'coach_prompt',
      );

      final refreshedConversation = await state
          .conversationsRef()
          .doc(widget.conversationId)
          .get();

      final refreshedData = refreshedConversation.data() ?? {};

      final updatedHeat = (refreshedData['spikeHeat'] ?? 0) as num;

      final repairMomentum = (refreshedData['repairMomentum'] ?? 0) as num;

      final shouldPause = repairMomentum >= 2
          ? updatedHeat >= 8
          : updatedHeat >= 7;

      final escalationChain =
          (refreshedData['recentEscalationChain'] ?? 0) as num;

      final sendAnyway = await _showSafetyCoachDialog(
        suggestion:
            safety.suggestion ??
            (escalationChain >= 4
                ? 'This keeps feeling tense. Before sending, try writing what you mean in a calmer way.'
                : escalationChain >= 2
                ? 'This chat seems to be getting tense. Can we slow it down and try again kindly?'
                : 'Can we try that again kindly?'),
        reason:
            safety.reason ??
            (escalationChain >= 4
                ? 'Natter is noticing repeated tense messages in this chat.'
                : escalationChain >= 2
                ? 'This conversation may need a calmer moment.'
                : 'That message could hurt someone’s feelings.'),
      );

      if (!mounted) return;

      if (sendAnyway) {
        state.recordCoachedMessageSentAnyway();

        await state.conversationsRef().doc(widget.conversationId).update({
          'spikeHeat': FieldValue.increment(1),
          'lastSpikeHeatAt': FieldValue.serverTimestamp(),
          'lastSpikeHeatReason': 'protected_delivery',
        });

        await state.addConversationEscalation(
          conversationId: widget.conversationId,
          amount: 2,
          reason: 'protected_delivery',
        );

        await state.recordEscalationEvent(
          conversationId: widget.conversationId,
          severity: 3,
          reason: 'protected_delivery',
        );

        if (state.activeParentId != null && state.activeChildId != null) {
          await state.recordChildSignal(
            parentId: state.activeParentId!,
            childId: state.activeChildId!,
            signal: ChildSignalEvent(
              type: 'safetyCoach',
              context: 'sent_with_protected_delivery',
              severity: 'gentle',
              category: 'coaching',
              time: DateTime.now(),
            ),
          );
        }

        if (state.activeChildId != null && otherChildId.isNotEmpty) {
          await state.recordTargetingConcern(
            conversationId: widget.conversationId,
            senderChildId: state.activeChildId!,
            targetChildId: otherChildId,
            reason: 'sent_after_coaching',
          );
        }

        if (state.alertsSafetyCoach) {
          state.addAlert(
            AlertEvent(
              type: AlertType.safetyCoach,
              message: 'A coached message was sent with protected delivery.',
            ),
          );
        }

        await _sendMessageNow(text, flagged: true);
      } else {
        state.recordKindRewrite();

        await state.recordConversationOutcome(
          conversationId: widget.conversationId,
          outcome: 'kind_rewrite',
        );

        if (state.activeParentId != null && state.activeChildId != null) {
          await state.recordChildSignal(
            parentId: state.activeParentId!,
            childId: state.activeChildId!,
            signal: ChildSignalEvent(
              type: 'safetyCoach',
              context: 'rewrite_used',
              severity: 'gentle',
              category: 'positive',
              time: DateTime.now(),
            ),
          );
        }

        if (state.alertsSafetyCoach) {
          state.addAlert(
            AlertEvent(
              type: AlertType.safetyCoach,
              message: 'A message was rewritten kindly.',
            ),
          );
        }

        setState(() {
          feedback = 'Nice pause. Try rewriting your message kindly 💛';
        });
      }
      return;
    }

    // This attempt passed without triggering the safety coach.
    // It is not proof that earlier guidance was unnecessary.
    await _sendMessageNow(
      text,
      journeySendRoute: _journeyGuidanceSession.routeForAttempt(
        protectedDelivery: false,
      ),
    );
  }

  @override
  void dispose() {
    _sendLockTimer?.cancel();
    _scrollController.dispose();
    _stallTimer?.cancel();
    controller.dispose();
    _bannerTimer?.cancel();
    _friendshipStageCelebrationTimer?.cancel();
    super.dispose();
    _burstCoachHideTimer?.cancel();
    _targetingCoachHideTimer?.cancel();
    _continuedTargetingCoachHideTimer?.cancel();
  }

  Timer? _typingTimer;
  bool _isTyping = false;

  Future<void> _handleTyping() async {
    final state = AppStateScope.of(context);

    if (!_isTyping) {
      _isTyping = true;

      await state.setTyping(conversationId: widget.conversationId);
    }

    _typingTimer?.cancel();

    _typingTimer = Timer(const Duration(seconds: 2), () async {
      _isTyping = false;

      await state.clearTyping(conversationId: widget.conversationId);
    });
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final ap = t.period == DayPeriod.am ? 'am' : 'pm';
    return '$h:$m$ap';
  }

  String? _kindnessStreakMessage(AppState state) {
    if (state.kindnessStreak >= 10) {
      return '🚀 Kindness Rocket! ${state.kindnessStreak} kind messages in a row';
    }
    if (state.kindnessStreak >= 5) {
      return '💛 Heart Starter! ${state.kindnessStreak} kind messages in a row';
    }
    if (state.kindnessStreak >= 3) {
      return '🔥 Kindness Streak: ${state.kindnessStreak}';
    }
    return null;
  }

  bool _isNearBottom() {
    if (!_scrollController.hasClients) return true;

    final position = _scrollController.position;
    final distanceFromBottom = position.maxScrollExtent - position.pixels;

    return distanceFromBottom < 80;
  }

  bool _canSend = true;

  DateTime? _sendLockedUntil;
  Timer? _sendLockTimer;

  bool _justClearedExpiredPause = false;

  num _lastPausedForHeat = 0;

  bool get _isSendLocked {
    if (_sendLockedUntil == null) return false;
    return DateTime.now().isBefore(_sendLockedUntil!);
  }

  void _startSendPause({num? pausedForHeat}) {
    _sendLockTimer?.cancel();

    setState(() {
      _sendLockedUntil = DateTime.now().add(const Duration(seconds: 20));

      feedback = 'Take a short pause before replying.';
    });

    AppStateScope.of(
      context,
    ).conversationsRef().doc(widget.conversationId).set({
      'sendPauseUntil': Timestamp.fromDate(_sendLockedUntil!),

      if (pausedForHeat != null) 'lastPausedForHeat': pausedForHeat,
    }, SetOptions(merge: true));

    _sendLockTimer = Timer(const Duration(seconds: 20), () {
      if (!mounted) return;

      setState(() {
        _sendLockedUntil = null;
        feedback = null;
      });

      AppStateScope.of(
        context,
      ).conversationsRef().doc(widget.conversationId).set({
        'sendPauseUntil': FieldValue.delete(),
      }, SetOptions(merge: true));
      final state = AppStateScope.of(context);

      if (state.activeParentId != null && state.activeChildId != null) {
        unawaited(
          state.recordChildSignal(
            parentId: state.activeParentId!,
            childId: state.activeChildId!,
            signal: ChildSignalEvent(
              type: 'pauseRespected',
              context: 'pause_respected',
              severity: 'gentle',
              category: 'positive',
              time: DateTime.now(),
            ),
          ),
        );
      }
    });
  }

  double get _sendPauseProgress {
    if (_sendLockedUntil == null) return 0;

    final totalMs = const Duration(seconds: 20).inMilliseconds;
    final remainingMs = _sendLockedUntil!
        .difference(DateTime.now())
        .inMilliseconds;

    return (remainingMs / totalMs).clamp(0.0, 1.0);
  }

  String _smoothedBanner(String activeBanner) {
    const minimumDisplay = Duration(seconds: 3);

    if (_displayedBanner == 'pause' && activeBanner != 'pause') {
      _displayedBanner = activeBanner;
      _bannerShownAt = DateTime.now();
      return _displayedBanner;
    }

    if (activeBanner == 'pause' || activeBanner == 'none') {
      _displayedBanner = activeBanner;
      _bannerShownAt = DateTime.now();
      _bannerTimer?.cancel();
      return _displayedBanner;
    }

    if (_displayedBanner == 'none') {
      _displayedBanner = activeBanner;
      _bannerShownAt = DateTime.now();
      return _displayedBanner;
    }

    if (activeBanner == _displayedBanner) {
      return _displayedBanner;
    }

    final shownAt = _bannerShownAt;
    final hasShownLongEnough =
        shownAt == null || DateTime.now().difference(shownAt) >= minimumDisplay;

    if (hasShownLongEnough || activeBanner == 'pause') {
      _displayedBanner = activeBanner;
      _bannerShownAt = DateTime.now();
    } else {
      _bannerTimer?.cancel();
      _bannerTimer = Timer(minimumDisplay, () {
        if (!mounted) return;
        setState(() {
          _displayedBanner = activeBanner;
          _bannerShownAt = DateTime.now();
        });
      });
    }

    return _displayedBanner;
  }

  Future<void> _clearExpiredSendPause() async {
    if (_sendLockedUntil == null) return;

    final hasExpired = !DateTime.now().isBefore(_sendLockedUntil!);

    if (!hasExpired) return;

    _sendLockTimer?.cancel();

    setState(() {
      _sendLockedUntil = null;

      if (feedback == 'Take a short pause before replying.') {
        feedback = null;
      }
    });

    final state = AppStateScope.of(context);

    if (state.activeParentId != null && state.activeChildId != null) {
      await state.recordChildSignal(
        parentId: state.activeParentId!,
        childId: state.activeChildId!,
        signal: ChildSignalEvent(
          type: 'pauseRespected',
          context: 'pause_respected',
          severity: 'gentle',
          category: 'positive',
          time: DateTime.now(),
        ),
      );
    }
  }

  Widget _buildRecoveryChip({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withOpacity(0.22)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.88),
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String friendshipEmoji(String band) {
    switch (band) {
      case 'flourishing':
        return '✨';
      case 'trusted':
        return '🌳';
      case 'strong':
        return '🌿';
      case 'growing':
        return '🌱';
      default:
        return '🌰';
    }
  }

  String friendshipLabel(String band) {
    switch (band) {
      case 'flourishing':
        return 'Flourishing friendship';
      case 'trusted':
        return 'Trusted friendship';
      case 'strong':
        return 'Strong friendship';
      case 'growing':
        return 'Growing friendship';
      default:
        return 'Seedling friendship';
    }
  }

  String friendshipStageCelebrationText(String previousStage, String stage) {
    switch (stage) {
      case 'growing':
        return 'You and ${widget.contactName} have started making memories together.';
      case 'strong':
        return 'There have been encouraging moments in your friendship.';
      case 'trusted':
        return 'Your friendship story has reached another chapter.';
      case 'flourishing':
        return 'Look at the moments becoming part of your story together.';
      default:
        return 'Every friendship has its own story.';
    }
  }

  String _friendshipStageTitle() {
    switch (_lastCelebratedStage) {
      case 'growing':
        return 'Growing together';
      case 'strong':
        return 'A growing connection';
      case 'trusted':
        return 'A new chapter';
      case 'flourishing':
        return 'So much to remember';
      default:
        return 'A friendship moment';
    }
  }

  String _friendshipStageIcon() {
    switch (_lastCelebratedStage) {
      case 'growing':
        return '🌱';
      case 'strong':
        return '🌿';
      case 'trusted':
        return '🌳';
      case 'flourishing':
        return '✨';
      default:
        return '🌱';
    }
  }

  Future<void> _openFriendshipMoment(
    AppState state,
    FriendshipMomentNotice notice,
  ) async {
    if (_openingFriendshipMoment) return;
    _openingFriendshipMoment = true;
    _showFriendshipStageCelebration(notice.previousStage, notice.stage);
    try {
      await state.acknowledgeFriendshipMoment(
        conversationId: widget.conversationId,
        expectedVersion: notice.version,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save this moment. Please try again.'),
          ),
        );
      }
    } finally {
      _openingFriendshipMoment = false;
    }
  }

  void _showFriendshipStageCelebration(
    String previousStage,
    String currentStage,
  ) {
    _friendshipStageCelebrationTimer?.cancel();

    setState(() {
      _friendshipStageCelebration = friendshipStageCelebrationText(
        previousStage,
        currentStage,
      );
      _friendshipStageCelebrationVisible = true;
      _lastCelebratedStage = currentStage;
    });

    _friendshipStageCelebrationTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;

      setState(() {
        _friendshipStageCelebrationVisible = false;
      });

      Future.delayed(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        setState(() {
          _friendshipStageCelebration = null;
        });
      });
    });
  }

  bool _friendshipStageCelebrationVisible = false;

  Widget _buildFriendshipMilestoneCard() {
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _friendshipStageCelebrationVisible ? 1 : 0,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOut,
          child: ColoredBox(
            color: NatterBrand.navy.withValues(alpha: 0.76),
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: NatterChildTheme.screenHorizontalPadding,
                  vertical: NatterChildTheme.spaceXl,
                ),
                child: AnimatedScale(
                  scale: _friendshipStageCelebrationVisible ? 1 : 0.96,
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 390),
                    child: NatterChildSurface(
                      style: NatterChildSurfaceStyle.hero,
                      borderRadius: NatterChildTheme.radiusHero,
                      padding: const EdgeInsets.fromLTRB(24, 26, 24, 26),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final colour in const [
                                NatterBrand.blue,
                                NatterBrand.pink,
                                NatterBrand.green,
                              ])
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.only(right: 5),
                                  decoration: BoxDecoration(
                                    color: colour,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              const SizedBox(width: 8),
                              const Text(
                                'A FRIENDSHIP MOMENT',
                                style: TextStyle(
                                  color: NatterChildTheme.textMuted,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: NatterChildTheme.space2Xl),
                          Container(
                            height: 68,
                            width: 68,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: NatterChildTheme.surfaceQuiet.withValues(
                                alpha: 0.60,
                              ),
                              border: Border.all(
                                color: NatterChildTheme.borderStrong,
                              ),
                            ),
                            child: Text(
                              _friendshipStageIcon(),
                              style: const TextStyle(fontSize: 32),
                            ),
                          ),
                          const SizedBox(height: NatterChildTheme.spaceXl),
                          Text(
                            _friendshipStageTitle(),
                            textAlign: TextAlign.center,
                            style: NatterChildTheme.heroTitle.copyWith(
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: NatterChildTheme.spaceMd),
                          Text(
                            _friendshipStageCelebration ?? '',
                            textAlign: TextAlign.center,
                            style: NatterChildTheme.body.copyWith(
                              color: NatterChildTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: NatterChildTheme.space2Xl),
                          Container(
                            height: 1,
                            color: NatterChildTheme.borderStrong,
                          ),
                          const SizedBox(height: NatterChildTheme.spaceLg),
                          Text(
                            'Part of your story with ${widget.contactName}',
                            textAlign: TextAlign.center,
                            style: NatterChildTheme.caption.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final quiet = state.isQuietNow();
    final friend = state.getFriendByName(widget.contactName);

    return Stack(
      children: [
        const Positioned.fill(child: NatterChildBackground()),
        Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            toolbarHeight: 76,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            actions: [
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: _conversationStream,
                builder: (context, snapshot) {
                  final notice = FriendshipMomentNotice.fromConversationData(
                    snapshot.data?.data(),
                  );
                  if (notice == null ||
                      !notice.isPendingFor(state.activeChildId)) {
                    return const SizedBox.shrink();
                  }

                  return IconButton(
                    key: const ValueKey('friendship-moment-invitation'),
                    tooltip: 'Open friendship moment',
                    icon: Image.asset(
                      'assets/natter-bubble.webp',
                      width: 32,
                      height: 34,
                      filterQuality: FilterQuality.medium,
                    ),
                    onPressed: () async {
                      await _openFriendshipMoment(state, notice);
                    },
                  );
                },
              ),
            ],
            title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: _conversationStream,
              builder: (context, snapshot) {
                final data = snapshot.data?.data() ?? {};

                final friendshipHealth = (data['friendshipHealth'] ?? 0) as num;

                final repairMomentum = (data['repairMomentum'] ?? 0) as num;

                final band = state.friendshipHealthBand(
                  friendshipHealth: friendshipHealth,
                  repairMomentum: repairMomentum,
                );

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.contactName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          calmRoute(
                            FriendshipJourneyScreen(
                              friendshipId: widget.friendshipId,
                              friendName: widget.contactName,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.035),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: NatterChildTheme.connect.withValues(
                              alpha: 0.14,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${friendshipEmoji(band)} ${friendshipLabel(band)}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.82),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: Colors.white.withValues(alpha: 0.42),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    if (quiet)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                        padding: const EdgeInsets.fromLTRB(14, 11, 16, 11),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.055),
                              NatterChildTheme.connect.withValues(alpha: 0.055),
                              Colors.white.withValues(alpha: 0.025),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: NatterChildTheme.connect.withValues(
                              alpha: 0.18,
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: NatterChildTheme.connect.withValues(
                                alpha: 0.07,
                              ),
                              blurRadius: 18,
                              spreadRadius: -3,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: NatterChildTheme.connect.withValues(
                                  alpha: 0.10,
                                ),
                                border: Border.all(
                                  color: NatterChildTheme.connect.withValues(
                                    alpha: 0.24,
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: NatterChildTheme.connect.withValues(
                                      alpha: 0.12,
                                    ),
                                    blurRadius: 14,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.schedule_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'QUIET TIME',
                                    style: TextStyle(
                                      color: NatterChildTheme.connect
                                          .withValues(alpha: 0.92),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Messages are paused for now',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.nightlight_round,
                                      size: 14,
                                      color: NatterChildTheme.connect
                                          .withValues(alpha: 0.56),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _formatTime(state.quietStart),
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.78,
                                        ),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.wb_twilight_rounded,
                                      size: 15,
                                      color: NatterChildTheme.connect
                                          .withValues(alpha: 0.56),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _formatTime(state.quietEnd),
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.78,
                                        ),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    if (feedback != null)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        margin: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              feedback == 'Take a short pause before replying.'
                              ? Color.lerp(
                                  const Color(0xFF081A34),
                                  NatterBrand.pink,
                                  0.10,
                                )!.withValues(alpha: 0.97)
                              : const Color(0xFF21345C),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                feedback ==
                                    'Take a short pause before replying.'
                                ? NatterBrand.pink.withValues(alpha: 0.32)
                                : Colors.white.withValues(alpha: 0.08),
                            width:
                                feedback ==
                                    'Take a short pause before replying.'
                                ? 1.2
                                : 1,
                          ),
                          boxShadow:
                              feedback == 'Take a short pause before replying.'
                              ? [
                                  BoxShadow(
                                    color: NatterBrand.pink.withValues(
                                      alpha: 0.09,
                                    ),
                                    blurRadius: 16,
                                    spreadRadius: -2,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : [],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (feedback ==
                                'Take a short pause before replying.') ...[
                              Icon(
                                Icons.pause_circle_filled_rounded,
                                color: NatterBrand.pink.withValues(alpha: 0.94),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                feedback!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 15,
                                  height: 1.25,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: _conversationStream,
                      builder: (context, conversationSnapshot) {
                        final conversationData =
                            conversationSnapshot.data?.data() ?? {};
                        final pauseUntil = conversationData['sendPauseUntil'];
                        final hasFirestorePauseField = pauseUntil is Timestamp;

                        final hasActiveFirestorePause =
                            hasFirestorePauseField &&
                            DateTime.now().isBefore(pauseUntil.toDate());

                        if (pauseUntil is Timestamp) {
                          final pauseUntilDate = pauseUntil.toDate();

                          if (DateTime.now().isBefore(pauseUntilDate)) {
                            if (_sendLockedUntil != pauseUntilDate) {
                              _sendLockTimer?.cancel();

                              setState(() {
                                _sendLockedUntil = pauseUntilDate;
                              });

                              final remaining = pauseUntilDate.difference(
                                DateTime.now(),
                              );

                              _sendLockTimer = Timer(remaining, () {
                                if (!mounted) return;

                                setState(() {
                                  _sendLockedUntil = null;
                                  feedback = null;
                                });

                                AppStateScope.of(context)
                                    .conversationsRef()
                                    .doc(widget.conversationId)
                                    .set({
                                      'sendPauseUntil': FieldValue.delete(),
                                    }, SetOptions(merge: true));
                              });
                            }
                          } else {
                            if (_sendLockedUntil != null) {
                              setState(() {
                                _sendLockedUntil = null;
                                feedback = null;
                              });
                            }

                            _justClearedExpiredPause = true;

                            Future.delayed(const Duration(seconds: 2), () {
                              if (!mounted) return;
                              _justClearedExpiredPause = false;
                            });

                            AppStateScope.of(
                              context,
                            ).conversationsRef().doc(widget.conversationId).set(
                              {'sendPauseUntil': FieldValue.delete()},
                              SetOptions(merge: true),
                            );
                          }
                        }

                        final blockedByChildIds = List<String>.from(
                          conversationData['blockedByChildIds'] ?? const [],
                        );

                        final isBlockedByMe = blockedByChildIds.contains(
                          state.activeChildId,
                        );

                        String otherChildId = '';
                        final participantChildIds = List<String>.from(
                          conversationData['participantChildIds'] ?? const [],
                        );
                        for (final id in participantChildIds) {
                          if (id != state.activeChildId) {
                            otherChildId = id;
                            break;
                          }
                        }

                        final isBlockedByOther =
                            otherChildId.isNotEmpty &&
                            blockedByChildIds.contains(otherChildId);

                        return Column(
                          children: [
                            if (isBlockedByMe)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  12,
                                ),
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  14,
                                  14,
                                  14,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      NatterBrand.pink.withValues(alpha: 0.10),
                                      Colors.white.withValues(alpha: 0.045),
                                      Colors.white.withValues(alpha: 0.025),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: NatterBrand.pink.withValues(
                                      alpha: 0.28,
                                    ),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: NatterBrand.pink.withValues(
                                        alpha: 0.08,
                                      ),
                                      blurRadius: 20,
                                      spreadRadius: -3,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: NatterBrand.pink.withValues(
                                          alpha: 0.11,
                                        ),
                                        border: Border.all(
                                          color: NatterBrand.pink.withValues(
                                            alpha: 0.34,
                                          ),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.block_rounded,
                                        color: Colors.white,
                                        size: 21,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'PAUSED CONNECTION',
                                            style: TextStyle(
                                              color: NatterBrand.pink
                                                  .withValues(alpha: 0.94),
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 1.15,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'This conversation is blocked',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'You can unblock when you are ready.',
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.64,
                                              ),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    OutlinedButton(
                                      onPressed: () async {
                                        await state.unblockFriendship(
                                          friendshipId: widget.friendshipId,
                                          conversationId: widget.conversationId,
                                        );

                                        if (!mounted) return;

                                        setState(() {
                                          feedback =
                                              '${widget.contactName} has been unblocked.';
                                        });
                                      },
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        backgroundColor: NatterChildTheme
                                            .connect
                                            .withValues(alpha: 0.10),
                                        side: BorderSide(
                                          color: NatterChildTheme.connect
                                              .withValues(alpha: 0.38),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                      ),
                                      child: const Text(
                                        'Unblock',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (isBlockedByOther)
                              Container(
                                width: double.infinity,
                                margin: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  12,
                                ),
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  13,
                                  14,
                                  13,
                                ),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Colors.white.withValues(alpha: 0.050),
                                      NatterBrand.pink.withValues(alpha: 0.055),
                                      Colors.white.withValues(alpha: 0.022),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: NatterBrand.pink.withValues(
                                      alpha: 0.20,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: NatterBrand.pink.withValues(
                                          alpha: 0.09,
                                        ),
                                        border: Border.all(
                                          color: NatterBrand.pink.withValues(
                                            alpha: 0.24,
                                          ),
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.lock_outline_rounded,
                                        color: Colors.white,
                                        size: 19,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Text(
                                            'This conversation is unavailable right now',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            'Messages cannot be sent in this chat at the moment.',
                                            style: TextStyle(
                                              color: Colors.white.withValues(
                                                alpha: 0.62,
                                              ),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        );
                      },
                    ),

                    if (_kindnessStreakMessage(state) != null)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF32486A),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          _kindnessStreakMessage(state)!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),

                    Expanded(
                      child: StreamBuilder<List<Map<String, dynamic>>>(
                        stream: _chatMessagesStream,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  'Chat error: ${snapshot.error}',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            );
                          }

                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }

                          final firestoreMessages = snapshot.data ?? [];

                          if (firestoreMessages.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF1C2A48,
                                    ).withOpacity(0.88),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.10),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: NatterBrand.blue.withOpacity(
                                          0.18,
                                        ),
                                        blurRadius: 18,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Image.asset(
                                        'assets/chirp_prompt.png',
                                        height: 62,
                                        width: 62,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Start your chat with ${widget.contactName}',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'A kind "Hello" is a good place to start 💛',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.72),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }
                          return ListView.builder(
                            controller: _scrollController,
                            reverse: true,
                            padding: const EdgeInsets.all(14),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            itemCount: firestoreMessages.length,
                            itemBuilder: (_, i) {
                              final data = firestoreMessages[i];
                              final state = AppStateScope.of(context);
                              final messageId = (data['id'] ?? '') as String;
                              final isMe =
                                  data['senderUid'] == state.activeChildId;
                              final isFlagged = data['isFlagged'] == true;
                              final text = (data['text'] ?? '') as String;
                              final receiverAction =
                                  (data['receiverAction'] ?? '') as String;

                              final msg = _Msg(
                                fromMe: isMe,
                                text: text,
                                isFlagged: isFlagged,
                                isRevealed: receiverAction == 'read',
                                isHidden:
                                    receiverAction == 'not_now' ||
                                    receiverAction == 'blocked',
                              );

                              return RepaintBoundary(
                                child: KeyedSubtree(
                                  key: ValueKey(messageId),
                                  child: _Bubble(
                                    msg: msg,
                                    onTap: () {},
                                    onReveal: () async {
                                      await state
                                          .revealFlaggedConversationMessage(
                                            conversationId:
                                                widget.conversationId,
                                            messageId: messageId,
                                          );
                                    },
                                    onHide: () async {
                                      await state
                                          .hideFlaggedConversationMessage(
                                            conversationId:
                                                widget.conversationId,
                                            messageId: messageId,
                                          );
                                    },
                                    onBlock: () async {
                                      await state
                                          .blockAfterFlaggedConversationMessage(
                                            conversationId:
                                                widget.conversationId,
                                            messageId: messageId,
                                          );

                                      await state.blockFriendship(
                                        friendshipId: widget.friendshipId,
                                        conversationId: widget.conversationId,
                                      );

                                      if (!mounted) return;

                                      setState(() {
                                        feedback =
                                            '${widget.contactName} has been blocked.';
                                      });
                                    },
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),

                    StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: _conversationStream,
                      builder: (context, conversationSnapshot) {
                        final conversationData =
                            conversationSnapshot.data?.data() ?? {};

                        final blockedByChildIds = List<String>.from(
                          conversationData['blockedByChildIds'] ?? const [],
                        );

                        final isBlockedByMe = blockedByChildIds.contains(
                          state.activeChildId,
                        );

                        String otherChildId = '';
                        final participantChildIds = List<String>.from(
                          conversationData['participantChildIds'] ?? const [],
                        );
                        for (final id in participantChildIds) {
                          if (id != state.activeChildId) {
                            otherChildId = id;
                            break;
                          }
                        }

                        final isBlockedByOther =
                            otherChildId.isNotEmpty &&
                            blockedByChildIds.contains(otherChildId);

                        final spikeHeat =
                            (conversationData['spikeHeat'] ?? 0) as num;

                        final escalationScore =
                            (conversationData['conversationEscalationScore'] ??
                                    0)
                                as num;

                        final repairMomentum =
                            (conversationData['repairMomentum'] ?? 0) as num;

                        final toneBand = state.conversationToneBand(
                          spikeHeat: spikeHeat,
                          escalationScore: escalationScore,
                          repairMomentum: repairMomentum,
                        );

                        final hasRecovered =
                            (toneBand == 'cooling' || toneBand == 'calm') &&
                            repairMomentum >= 3;

                        final recoveryTriggeredAt =
                            (conversationData['lastRepairAt'] as Timestamp?)
                                ?.toDate();

                        final recoveryAlreadyLogged =
                            conversationData['conversationRecoveredLogged'] ==
                            true;

                        if ((toneBand == 'heated' || toneBand == 'pause') &&
                            recoveryAlreadyLogged) {
                          WidgetsBinding.instance.addPostFrameCallback((
                            _,
                          ) async {
                            if (!mounted) return;

                            await AppStateScope.of(
                              context,
                            ).conversationsRef().doc(widget.conversationId).set(
                              {'conversationRecoveredLogged': false},
                              SetOptions(merge: true),
                            );
                          });
                        }

                        if (hasRecovered &&
                            !recoveryAlreadyLogged &&
                            recoveryTriggeredAt != null &&
                            (_lastRecoverySignalAt == null ||
                                recoveryTriggeredAt.isAfter(
                                  _lastRecoverySignalAt!,
                                ))) {
                          _lastRecoverySignalAt = recoveryTriggeredAt;

                          WidgetsBinding.instance.addPostFrameCallback((
                            _,
                          ) async {
                            if (!mounted) return;

                            final state = AppStateScope.of(context);

                            await state
                                .conversationsRef()
                                .doc(widget.conversationId)
                                .set({
                                  'conversationRecoveredLogged': true,
                                }, SetOptions(merge: true));

                            await state.recordConversationOutcome(
                              conversationId: widget.conversationId,
                              outcome: 'conversation_recovered',
                            );

                            if (state.activeParentId != null &&
                                state.activeChildId != null) {
                              await state.recordChildSignal(
                                parentId: state.activeParentId!,
                                childId: state.activeChildId!,
                                signal: ChildSignalEvent(
                                  type: 'conversationRecovered',
                                  context: 'conversation_recovered',
                                  severity: 'gentle',
                                  category: 'positive',
                                  time: DateTime.now(),
                                ),
                              );
                            }
                          });
                        }

                        final recoveryState = state.conversationRecoveryState(
                          spikeHeat: spikeHeat,
                          repairMomentum: repairMomentum,
                          escalationScore: escalationScore,
                        );

                        final lastPausedForHeat =
                            (conversationData['lastPausedForHeat'] ?? -1)
                                as num;

                        final pauseUntil = conversationData['sendPauseUntil'];

                        final hasFirestorePauseField = pauseUntil is Timestamp;

                        final hasActiveFirestorePause =
                            hasFirestorePauseField &&
                            DateTime.now().isBefore(pauseUntil.toDate());

                        if (toneBand == 'pause' &&
                            !_justClearedExpiredPause &&
                            !hasFirestorePauseField &&
                            spikeHeat > lastPausedForHeat &&
                            !_isSendLocked) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted || _isSendLocked) return;

                            _startSendPause(pausedForHeat: spikeHeat);
                          });
                        }

                        final escalationDirection =
                            (conversationData['lastEscalationDirection'] ?? '')
                                .toString();

                        final escalationChain =
                            (conversationData['recentEscalationChain'] ?? 0)
                                as num;

                        final activeBanner = state.activeConversationBanner(
                          toneBand: toneBand,
                          escalationDirection: escalationDirection,
                          escalationChain: escalationChain,
                          repairMomentum: repairMomentum,
                          isSendLocked: _isSendLocked,
                          burstCoachActive: _burstCoachVisible,
                          targetingCoachActive: _targetingCoachVisible,
                          continuedTargetingCoachActive:
                              _continuedTargetingCoachVisible,
                        );

                        final displayedBanner = _smoothedBanner(activeBanner);

                        final burstTriggeredAt =
                            (conversationData['burstCoachTriggeredAt']
                                    as Timestamp?)
                                ?.toDate();

                        final isFreshBurst =
                            burstTriggeredAt != null &&
                            DateTime.now()
                                    .difference(burstTriggeredAt)
                                    .inSeconds <=
                                8;

                        if (isFreshBurst &&
                            (_lastBurstCoachShownAt == null ||
                                burstTriggeredAt.isAfter(
                                  _lastBurstCoachShownAt!,
                                ))) {
                          _lastBurstCoachShownAt = burstTriggeredAt;

                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;

                            setState(() {
                              _burstCoachVisible = true;
                              _displayedBanner = 'burst';
                              _bannerShownAt = DateTime.now();
                            });

                            _burstCoachHideTimer?.cancel();

                            _burstCoachHideTimer = Timer(
                              const Duration(seconds: 5),
                              () {
                                if (!mounted) return;

                                setState(() {
                                  _burstCoachVisible = false;

                                  if (_displayedBanner == 'burst') {
                                    _displayedBanner = 'none';
                                  }

                                  _bannerShownAt = DateTime.now();
                                });
                              },
                            );
                          });
                        }

                        final targetingTriggeredAt =
                            (conversationData['repeatedTargetingTriggeredAt']
                                    as Timestamp?)
                                ?.toDate();

                        final isFreshTargeting =
                            targetingTriggeredAt != null &&
                            DateTime.now()
                                    .difference(targetingTriggeredAt)
                                    .inSeconds <=
                                8;

                        if (isFreshTargeting &&
                            (_lastTargetingCoachShownAt == null ||
                                targetingTriggeredAt.isAfter(
                                  _lastTargetingCoachShownAt!,
                                ))) {
                          _lastTargetingCoachShownAt = targetingTriggeredAt;

                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;

                            setState(() {
                              _targetingCoachVisible = true;
                              _displayedBanner = 'targeting';
                              _bannerShownAt = DateTime.now();
                            });

                            _targetingCoachHideTimer?.cancel();

                            _targetingCoachHideTimer = Timer(
                              const Duration(seconds: 5),
                              () {
                                if (!mounted) return;

                                setState(() {
                                  _targetingCoachVisible = false;

                                  if (_displayedBanner == 'targeting') {
                                    _displayedBanner = 'none';
                                  }

                                  _bannerShownAt = DateTime.now();
                                });
                              },
                            );
                          });
                        }

                        final continuedTargetingTriggeredAt =
                            (conversationData['continuedTargetingTriggeredAt']
                                    as Timestamp?)
                                ?.toDate();

                        final isFreshContinuedTargeting =
                            continuedTargetingTriggeredAt != null &&
                            DateTime.now()
                                    .difference(continuedTargetingTriggeredAt)
                                    .inSeconds <=
                                8;

                        if (isFreshContinuedTargeting &&
                            (_lastContinuedTargetingCoachShownAt == null ||
                                continuedTargetingTriggeredAt.isAfter(
                                  _lastContinuedTargetingCoachShownAt!,
                                ))) {
                          _lastContinuedTargetingCoachShownAt =
                              continuedTargetingTriggeredAt;

                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (!mounted) return;

                            setState(() {
                              _continuedTargetingCoachVisible = true;
                              _displayedBanner = 'continued_targeting';
                              _bannerShownAt = DateTime.now();
                            });

                            _continuedTargetingCoachHideTimer?.cancel();

                            _continuedTargetingCoachHideTimer = Timer(
                              const Duration(seconds: 6),
                              () {
                                if (!mounted) return;

                                setState(() {
                                  _continuedTargetingCoachVisible = false;

                                  if (_displayedBanner ==
                                      'continued_targeting') {
                                    _displayedBanner = 'none';
                                  }

                                  _bannerShownAt = DateTime.now();
                                });
                              },
                            );
                          });
                        }

                        return Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (otherChildId.isNotEmpty)
                                StreamBuilder<
                                  DocumentSnapshot<Map<String, dynamic>>
                                >(
                                  stream: _typingPresenceFor(otherChildId),
                                  builder: (context, typingSnapshot) {
                                    if (!typingSnapshot.hasData ||
                                        typingSnapshot.data?.exists != true) {
                                      return const SizedBox.shrink();
                                    }

                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Text(
                                        '${widget.contactName} is thinking of a reply…',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.6),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              if (displayedBanner == 'worsening')
                                const _ConversationCoachCard(
                                  accent: NatterBrand.pink,
                                  icon: Icons.favorite_rounded,
                                  label: 'CHECK IN',
                                  message:
                                      'This chat seems to be getting more tense. Let’s slow things down 💛',
                                ),
                              if (displayedBanner == 'warming')
                                const _ConversationCoachCard(
                                  accent: NatterChildTheme.connect,
                                  icon: Icons.wb_twilight_rounded,
                                  label: 'TAKE A MOMENT',
                                  message:
                                      'This chat is getting a little tense. Take a moment before replying.',
                                ),
                              if (displayedBanner == 'heated')
                                const _ConversationCoachCard(
                                  accent: NatterBrand.pink,
                                  icon: Icons.favorite_border_rounded,
                                  label: 'SLOW IT DOWN',
                                  message:
                                      'This chat feels heated. Let’s slow it down before replying.',
                                ),
                              if (displayedBanner == 'burst')
                                const _ConversationCoachCard(
                                  accent: NatterChildTheme.connect,
                                  icon: Icons.hourglass_bottom_rounded,
                                  label: 'GIVE IT SPACE',
                                  message:
                                      'You’ve sent a few messages quickly. Give your friend a chance to reply 💛',
                                ),
                              if (displayedBanner == 'targeting')
                                const _ConversationCoachCard(
                                  accent: NatterBrand.pink,
                                  icon: Icons.favorite_border_rounded,
                                  label: 'FRIENDSHIP RESET',
                                  message:
                                      'This friendship may need a reset. A kind message can help turn things around 💛',
                                ),
                              if (displayedBanner == 'continued_targeting')
                                const _ConversationCoachCard(
                                  accent: NatterBrand.pink,
                                  icon: Icons.pause_circle_outline_rounded,
                                  label: 'TIME TO RESET',
                                  message:
                                      'This chat still feels difficult. It might be time to pause and reset 💛',
                                ),
                              if (displayedBanner == 'cooling')
                                const _ConversationCoachCard(
                                  accent: NatterBrand.green,
                                  icon: Icons.eco_rounded,
                                  label: 'SETTLING',
                                  message:
                                      'This chat is settling. Keep going calmly 💛',
                                ),
                              if (displayedBanner == 'pause')
                                const _ConversationCoachCard(
                                  accent: NatterBrand.pink,
                                  icon: Icons.pause_rounded,
                                  label: 'NATTER PAUSE',
                                  message:
                                      'Take a short pause — this chat will reopen shortly.',
                                  stronger: true,
                                ),
                              Row(
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      color: NatterChildTheme.connect
                                          .withValues(alpha: 0.10),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: NatterChildTheme.connect
                                            .withValues(alpha: 0.30),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: NatterChildTheme.connect
                                              .withValues(alpha: 0.13),
                                          blurRadius: 16,
                                          spreadRadius: -2,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.lightbulb_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      onPressed: _pickStarter,
                                      tooltip: 'Conversation Starter',
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: controller,
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      keyboardType: TextInputType.multiline,
                                      textInputAction: TextInputAction.send,
                                      enabled:
                                          !isBlockedByMe && !isBlockedByOther,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Type a message',
                                        hintStyle: TextStyle(
                                          color: Colors.white.withOpacity(0.55),
                                          fontWeight: FontWeight.w600,
                                        ),
                                        filled: true,
                                        fillColor: const Color(
                                          0xFF102744,
                                        ).withValues(alpha: 0.82),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 18,
                                              vertical: 13,
                                            ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          borderSide: BorderSide(
                                            color: Colors.white.withValues(
                                              alpha: 0.09,
                                            ),
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          borderSide: BorderSide(
                                            color: NatterChildTheme.connect
                                                .withValues(alpha: 0.68),
                                            width: 1.4,
                                          ),
                                        ),
                                      ),
                                      onChanged: (_) => _handleTyping(),
                                      onSubmitted: (_) {
                                        if (!isBlockedByMe &&
                                            !isBlockedByOther &&
                                            _canSend)
                                          _send();
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap:
                                        (isBlockedByMe ||
                                            isBlockedByOther ||
                                            !_canSend ||
                                            _isSendLocked)
                                        ? null
                                        : _send,
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      width: 50,
                                      height: 50,
                                      decoration: BoxDecoration(
                                        color:
                                            (isBlockedByMe ||
                                                isBlockedByOther ||
                                                !_canSend ||
                                                _isSendLocked)
                                            ? Colors.white.withValues(
                                                alpha: 0.10,
                                              )
                                            : NatterBrand.green.withValues(
                                                alpha: 0.92,
                                              ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: _isSendLocked
                                              ? NatterBrand.pink.withValues(
                                                  alpha: 0.42,
                                                )
                                              : Colors.transparent,
                                        ),
                                        boxShadow:
                                            (isBlockedByMe ||
                                                isBlockedByOther ||
                                                !_canSend ||
                                                _isSendLocked)
                                            ? []
                                            : [
                                                BoxShadow(
                                                  color: NatterBrand.green
                                                      .withValues(alpha: 0.22),
                                                  blurRadius: 16,
                                                  spreadRadius: -2,
                                                  offset: const Offset(0, 4),
                                                ),
                                              ],
                                      ),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          if (_isSendLocked)
                                            SizedBox(
                                              width: 42,
                                              height: 42,
                                              child: TweenAnimationBuilder<double>(
                                                tween: Tween<double>(
                                                  begin: _sendPauseProgress,
                                                  end: 0,
                                                ),
                                                duration:
                                                    _sendLockedUntil == null
                                                    ? Duration.zero
                                                    : _sendLockedUntil!
                                                          .difference(
                                                            DateTime.now(),
                                                          ),
                                                builder: (context, value, child) {
                                                  return CircularProgressIndicator(
                                                    value: value,
                                                    strokeWidth: 3,
                                                    backgroundColor: Colors
                                                        .white
                                                        .withOpacity(0.12),
                                                    valueColor:
                                                        AlwaysStoppedAnimation<
                                                          Color
                                                        >(
                                                          NatterBrand.pink
                                                              .withValues(
                                                                alpha: 0.90,
                                                              ),
                                                        ),
                                                  );
                                                },
                                              ),
                                            ),
                                          Icon(
                                            _isSendLocked
                                                ? Icons.pause_rounded
                                                : Icons.send_rounded,
                                            color:
                                                (isBlockedByMe ||
                                                    isBlockedByOther ||
                                                    !_canSend ||
                                                    _isSendLocked)
                                                ? Colors.white.withOpacity(0.58)
                                                : Colors.black,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (_friendshipStageCelebration != null)
                _buildFriendshipMilestoneCard(),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConversationCoachCard extends StatelessWidget {
  final Color accent;
  final IconData icon;
  final String label;
  final String message;
  final bool stronger;

  const _ConversationCoachCard({
    required this.accent,
    required this.icon,
    required this.label,
    required this.message,
    this.stronger = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(13, 11, 14, 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(
              const Color(0xFF081A34),
              accent,
              stronger ? 0.14 : 0.08,
            )!.withValues(alpha: 0.96),
            const Color(0xFF07182F).withValues(alpha: 0.94),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: accent.withValues(alpha: stronger ? 0.38 : 0.24),
          width: stronger ? 1.3 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: stronger ? 0.11 : 0.055),
            blurRadius: stronger ? 20 : 14,
            spreadRadius: -3,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.10),
              border: Border.all(color: accent.withValues(alpha: 0.28)),
            ),
            child: Icon(icon, color: accent.withValues(alpha: 0.94), size: 19),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: accent.withValues(alpha: 0.94),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.05,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.86),
                    fontSize: 12.5,
                    fontWeight: stronger ? FontWeight.w800 : FontWeight.w700,
                    height: 1.30,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Msg {
  final bool fromMe;
  final String text;
  String? reaction;
  bool isFlagged;
  bool isRevealed;
  bool isHidden;
  final bool isSystem;

  _Msg({
    required this.fromMe,
    required this.text,
    this.reaction,
    this.isFlagged = false,
    this.isRevealed = false,
    this.isHidden = false,
    this.isSystem = false,
  });
}

class _Bubble extends StatelessWidget {
  final _Msg msg;
  final VoidCallback? onTap;
  final VoidCallback? onReveal;
  final VoidCallback? onHide;
  final VoidCallback? onBlock;

  const _Bubble({
    required this.msg,
    this.onTap,
    this.onReveal,
    this.onHide,
    this.onBlock,
  });

  @override
  Widget build(BuildContext context) {
    final align = msg.fromMe ? Alignment.centerRight : Alignment.centerLeft;

    final bubbleColor = msg.fromMe
        ? const Color(0xFF184D82).withValues(alpha: 0.88)
        : const Color(0xFF132844).withValues(alpha: 0.90);

    if (msg.isHidden) {
      return const SizedBox.shrink();
    }

    if (msg.isSystem) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.fromLTRB(13, 10, 14, 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                NatterChildTheme.connect.withValues(alpha: 0.075),
                Colors.white.withValues(alpha: 0.028),
                const Color(0xFF081A34).withValues(alpha: 0.72),
              ],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: NatterChildTheme.connect.withValues(alpha: 0.20),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                size: 14,
                color: NatterChildTheme.connect.withValues(alpha: 0.82),
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  msg.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final showProtectedCard = !msg.fromMe && msg.isFlagged && !msg.isRevealed;

    return Align(
      alignment: align,
      child: Column(
        crossAxisAlignment: msg.fromMe
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          if (showProtectedCard)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 13),
              constraints: const BoxConstraints(maxWidth: 420),
              decoration: BoxDecoration(
                color: Color.lerp(
                  const Color(0xFF081A34),
                  NatterBrand.pink,
                  0.10,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: NatterBrand.pink.withValues(alpha: 0.34),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: NatterBrand.pink.withValues(alpha: 0.10),
                    blurRadius: 20,
                    spreadRadius: -3,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: NatterBrand.pink.withValues(alpha: 0.10),
                          border: Border.all(
                            color: NatterBrand.pink.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Icon(
                          Icons.shield_outlined,
                          color: NatterBrand.pink.withValues(alpha: 0.94),
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PROTECTED DELIVERY',
                              style: TextStyle(
                                color: NatterBrand.pink.withValues(alpha: 0.94),
                                fontWeight: FontWeight.w900,
                                fontSize: 9.5,
                                letterSpacing: 1.05,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'This message might not feel kind.',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'You are in control. Choose what feels best for you.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.70),
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton(
                        onPressed: onReveal,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: NatterBrand.pink.withValues(
                            alpha: 0.92,
                          ),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text(
                          'Read it',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: onHide,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.14),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text(
                          'Not now',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      OutlinedButton(
                        onPressed: onBlock,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: NatterBrand.pink.withValues(alpha: 0.28),
                          ),
                          backgroundColor: NatterBrand.pink.withValues(
                            alpha: 0.05,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: const Text(
                          'Block contact',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            GestureDetector(
              onTap: msg.fromMe ? null : onTap,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 14,
                ),
                constraints: const BoxConstraints(maxWidth: 420),
                decoration: BoxDecoration(
                  color: msg.isFlagged && !msg.fromMe
                      ? const Color(0xFF0B2038).withValues(alpha: 0.94)
                      : bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(22),
                    topRight: const Radius.circular(22),
                    bottomLeft: Radius.circular(msg.fromMe ? 22 : 10),
                    bottomRight: Radius.circular(msg.fromMe ? 10 : 22),
                  ),
                  border: msg.isFlagged
                      ? Border.all(
                          color: NatterBrand.pink.withValues(
                            alpha: msg.fromMe ? 0.72 : 0.38,
                          ),
                          width: msg.fromMe ? 1.6 : 1.2,
                        )
                      : Border.all(
                          color: msg.fromMe
                              ? NatterChildTheme.connect.withValues(alpha: 0.34)
                              : Colors.white.withValues(alpha: 0.09),
                          width: 1.0,
                        ),
                  boxShadow: msg.isFlagged
                      ? [
                          BoxShadow(
                            color: NatterBrand.pink.withValues(
                              alpha: msg.fromMe ? 0.18 : 0.09,
                            ),
                            blurRadius: msg.fromMe ? 18 : 16,
                            spreadRadius: msg.fromMe ? -1 : -3,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : msg.fromMe
                      ? [
                          BoxShadow(
                            color: NatterChildTheme.connect.withValues(
                              alpha: 0.12,
                            ),
                            blurRadius: 14,
                            spreadRadius: -3,
                            offset: const Offset(0, 5),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.09),
                            blurRadius: 10,
                            spreadRadius: -4,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (msg.isFlagged && !msg.fromMe)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              size: 13,
                              color: NatterBrand.pink.withValues(alpha: 0.88),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'MESSAGE CHECK',
                              style: TextStyle(
                                color: NatterBrand.pink.withValues(alpha: 0.92),
                                fontWeight: FontWeight.w900,
                                fontSize: 9.5,
                                letterSpacing: 1.05,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Text(
                      msg.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (msg.reaction != null && !showProtectedCard)
            Padding(
              padding: const EdgeInsets.only(top: 2, left: 4, right: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0C203A).withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: msg.fromMe
                        ? NatterChildTheme.connect.withValues(alpha: 0.22)
                        : Colors.white.withValues(alpha: 0.10),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      spreadRadius: -4,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  msg.reaction!,
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class BadgeCard extends StatelessWidget {
  final String name;
  final NatterBadge badge;

  const BadgeCard({super.key, required this.name, required this.badge});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF243F6B).withOpacity(0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: badge.color.withOpacity(0.28)),
        boxShadow: [
          BoxShadow(
            color: badge.color.withOpacity(0.16),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: badge.color.withOpacity(0.16),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: badge.color.withOpacity(0.38)),
            ),
            child: Icon(badge.icon, color: badge.color, size: 30),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  badge.description.isEmpty
                      ? 'Awarded to $name'
                      : badge.description,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.80),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PeaceIndicatorCard extends StatelessWidget {
  final AppState state;

  const _PeaceIndicatorCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return BrandCard(
      child: Column(
        children: [
          Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              color: state.peaceColor.withOpacity(0.18),
              shape: BoxShape.circle,
              border: Border.all(
                color: state.peaceColor.withOpacity(0.7),
                width: 3,
              ),
            ),
            child: Center(
              child: Icon(
                Icons.favorite_rounded,
                color: state.peaceColor,
                size: 44,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Parent Peace',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            state.peaceStatus,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: state.peaceColor,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'A quick view of how things are going.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.84),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _KindnessScoreCard extends StatelessWidget {
  final AppState state;

  const _KindnessScoreCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return BrandCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Kindness Score',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                state.kindnessScore.toString(),
                style: const TextStyle(
                  color: NatterBrand.yellow,
                  fontWeight: FontWeight.w900,
                  fontSize: 42,
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: Text(
                  '/100',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: state.kindnessScore / 100,
              minHeight: 12,
              backgroundColor: Colors.white.withOpacity(0.14),
              valueColor: AlwaysStoppedAnimation<Color>(
                state.kindnessScore >= 80
                    ? NatterBrand.green
                    : state.kindnessScore >= 50
                    ? NatterBrand.yellow
                    : NatterBrand.pink,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Built from kindness rewrites, streaks, and safety events.',
            style: TextStyle(
              color: Colors.white.withOpacity(0.84),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class ParentBrandScaffold extends StatelessWidget {
  const ParentBrandScaffold({
    super.key,
    this.appBar,
    required this.child,
    this.worldStage,
  });

  final PreferredSizeWidget? appBar;
  final Widget child;

  /// When supplied, this parent screen lives inside NatterWorld.
  ///
  /// When null, the existing ParentSpaceBackground remains in use,
  /// so older parent screens are unaffected while we migrate them
  /// gradually.
  final NatterWorldStage? worldStage;

  @override
  Widget build(BuildContext context) {
    final body = worldStage == null
        ? ParentSpaceBackground(child: child)
        : NatterWorld(stage: worldStage!, child: child);

    return Scaffold(
      backgroundColor: worldStage?.skyColours.first ?? const Color(0xFF0A3554),
      extendBodyBehindAppBar: worldStage != null,
      appBar: appBar,
      body: body,
    );
  }
}

class ParentOnboardingScreen extends StatefulWidget {
  const ParentOnboardingScreen({super.key});

  @override
  State<ParentOnboardingScreen> createState() => _ParentOnboardingScreenState();
}

class _ParentOnboardingScreenState extends State<ParentOnboardingScreen> {
  int step = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    final pages = [
      const _ParentIntroCard(
        title: 'Welcome to Natter',
        body:
            'Natter helps children learn kind, safe communication before they move into wider digital spaces.',
        imagePath: 'assets/owliver_hello.png',
      ),
      const _ParentIntroCard(
        title: 'What you control',
        body:
            'You approve friends, set quiet hours, and receive gentle insight into how your child is building positive digital habits.',
        imagePath: 'assets/owliver_teaching.png',
      ),
      const _ParentIntroCard(
        title: 'How it works',
        body:
            'Your child chats in a supported space. Natter encourages kindness, helps with tricky messages, and celebrates healthy communication.',
        imagePath: 'assets/owliver_thinking.png',
      ),
    ];

    final isLast = step == pages.length - 1;

    return BrandScaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Parent Introduction'),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(child: pages[step]),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                pages.length,
                (index) => Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: index == step
                        ? NatterBrand.yellow
                        : Colors.white.withOpacity(0.25),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (step > 0)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          step -= 1;
                        });
                      },
                      child: const Text('Back'),
                    ),
                  ),
                if (step > 0) const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (isLast) {
                        state.hasSeenParentOnboarding = true;

                        Navigator.pushReplacement(
                          context,
                          calmRoute(const ParentDashboardScreen()),
                        );
                      } else {
                        setState(() {
                          step += 1;
                        });
                      }
                    },
                    child: Text(isLast ? 'Open Parent Controls' : 'Next'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ParentIntroCard extends StatelessWidget {
  final String title;
  final String body;
  final String imagePath;

  const _ParentIntroCard({
    required this.title,
    required this.body,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    return BrandCard(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(imagePath, height: 300, fit: BoxFit.contain),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 24,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class ParentDashboardScreen extends StatelessWidget {
  const ParentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final hasRite =
        state.lastName != null &&
        state.lastPromises.isNotEmpty &&
        state.lastBadge != null;

    return ParentBrandScaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const BrandedAppBarTitle(title: 'Parent Controls'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          TextButton(
            onPressed: () => state.clearAlerts(),
            child: const Text(
              'Clear Alerts',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _PeaceIndicatorCard(state: state),
          const SizedBox(height: 14),
          _KindnessScoreCard(state: state),
          const SizedBox(height: 14),
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'At a glance',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _StatTile(
                      label: 'Approved',
                      value: state.approvedContacts.length.toString(),
                    ),
                    _StatTile(
                      label: 'Pending',
                      value: state.pendingRequests.length.toString(),
                    ),
                    _StatTile(
                      label: 'Quiet Hours',
                      value: state.quietHoursEnabled ? 'ON' : 'OFF',
                    ),
                    _StatTile(
                      label: 'Alerts',
                      value: state.alerts.length.toString(),
                    ),
                    _StatTile(label: 'Level', value: state.currentLevel.title),
                    if (state.isGraduated) const SizedBox(height: 6),
                    if (state.isGraduated)
                      const Text(
                        'Graduation status: Complete 🎓',
                        style: TextStyle(
                          color: NatterBrand.yellow,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (hasRite) ...[
            BrandCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rite of Passage',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${state.lastName} earned:',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  BadgeCard(name: state.lastName!, badge: state.lastBadge!),
                  const SizedBox(height: 12),
                  Text(
                    'Promises:',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: state.lastPromises
                        .map(
                          (p) => Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 8,
                              horizontal: 12,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.18),
                              ),
                            ),
                            child: Text(
                              p,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Controls',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => Navigator.push(
                    context,
                    calmRoute(const ParentContactsScreen()),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: NatterBrand.green,
                    foregroundColor: Colors.black,
                  ),
                  child: Text(
                    'Contacts (${state.pendingRequests.length} pending)',
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Open a child profile first to edit their quiet hours.',
                        ),
                      ),
                    );
                  },
                  child: const Text('Rules & Alerts'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Progress',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Current level: ${state.currentLevel.title}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kind rewrites: ${state.kindnessRewrites}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.86),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kindness streak: ${state.kindnessStreak}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.86),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Kindness stars: ${state.kindnessStars}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.86),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.favorite_rounded,
                      color: NatterBrand.yellow,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Parent Peace Dashboard',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _StatTile(
                  label: "Positive messages",
                  value: state.positiveMessages.toString(),
                ),

                _StatTile(
                  label: "Kindness rewrites",
                  value: state.kindnessRewrites.toString(),
                ),

                _StatTile(
                  label: "Blocked attempts",
                  value: state.blockedAttempts.toString(),
                ),

                _StatTile(
                  label: "Quiet Hours attempts",
                  value: state.quietHoursAttempts.toString(),
                ),

                _StatTile(
                  label: "Coach prompts",
                  value: state.coachPrompts.toString(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.timeline_rounded,
                      color: NatterBrand.yellow,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'Recent Activity (no message reading)',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (state.alerts.isEmpty)
                  Text(
                    'No recent concerns right now.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  ...state.alerts.take(6).map((a) => _AlertRow(event: a)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;

  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 24,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertRow extends StatelessWidget {
  final AlertEvent event;
  const _AlertRow({required this.event});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;

    switch (event.type) {
      case AlertType.blockedWord:
        icon = Icons.block_rounded;
        color = NatterBrand.yellow;
        break;
      case AlertType.quietHours:
        icon = Icons.nights_stay_rounded;
        color = Colors.white;
        break;
      case AlertType.contactRequest:
        icon = Icons.person_add_alt_1_rounded;
        color = NatterBrand.green;
        break;
      case AlertType.safetyCoach:
        icon = Icons.favorite_rounded;
        color = NatterBrand.pink;
        break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.10),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.16)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.45)),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                event.message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Private parent-child conversation. This never participates in the
/// child-to-child friendship, journey or behavioural scoring pipelines.
/// A compact unread counter shared by the child's Home card and the parent
/// messaging action. The stream identities remain stable across rebuilds.
class FamilyUnreadCount extends StatefulWidget {
  const FamilyUnreadCount({
    super.key,
    required this.parentId,
    required this.childId,
    required this.asParent,
    required this.builder,
  });

  final String parentId;
  final String childId;
  final bool asParent;
  final Widget Function(BuildContext, int) builder;

  @override
  State<FamilyUnreadCount> createState() => _FamilyUnreadCountState();
}

class _FamilyUnreadCountState extends State<FamilyUnreadCount> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> _messageStream;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> _readStream;

  void _subscribe() {
    final repository = FamilyMessageRepository(
      parentId: widget.parentId,
      childId: widget.childId,
    );
    _messageStream = repository.watchMessages();
    _readStream = repository.watchReadState(asParent: widget.asParent);
  }

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant FamilyUnreadCount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.parentId != widget.parentId ||
        oldWidget.childId != widget.childId ||
        oldWidget.asParent != widget.asParent) {
      _subscribe();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _readStream,
      builder: (context, readSnapshot) {
        final rawLastRead = readSnapshot.data?.data()?['lastReadAt'];
        final lastReadAt = rawLastRead is Timestamp ? rawLastRead : null;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _messageStream,
          builder: (context, messageSnapshot) {
            if (readSnapshot.hasError || messageSnapshot.hasError ||
                !readSnapshot.hasData || !messageSnapshot.hasData) {
              return widget.builder(context, 0);
            }
            final items = messageSnapshot.data?.docs ?? [];
            final unread = countUnreadFamilyMessages(
              items.map((doc) => doc.data()),
              asParent: widget.asParent,
              lastReadAt: lastReadAt,
            );
            return widget.builder(context, unread);
          },
        );
      },
    );
  }
}

/// Solid, legible badge for unread family messages on the parent card.
class FamilyUnreadBadge extends StatelessWidget {
  const FamilyUnreadBadge({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      width: 25,
      height: 25,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        // An opaque fill keeps the message button border from showing through.
        color: const Color(0xFF276AA5),
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFF162C4B),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: NatterChildTheme.connect.withValues(alpha: 0.24),
            blurRadius: 8,
          ),
        ],
      ),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class FamilyConversationScreen extends StatefulWidget {
  const FamilyConversationScreen({
    super.key,
    required this.parentId,
    required this.childId,
    required this.title,
    required this.isParent,
  });

  final String parentId;
  final String childId;
  final String title;
  final bool isParent;

  @override
  State<FamilyConversationScreen> createState() =>
      _FamilyConversationScreenState();
}

class _FamilyConversationScreenState extends State<FamilyConversationScreen> {
  final TextEditingController _draft = TextEditingController();
  late final FamilyMessageRepository _messages;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _messageStream;
  bool _sending = false;
  bool _markingRead = false;
  String? _lastMarkedIncomingId;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    _messages = FamilyMessageRepository(
      parentId: widget.parentId,
      childId: widget.childId,
    );
    _messageStream = _messages.watchMessages();
    _draft.addListener(_refreshSendButton);
  }

  void _refreshSendButton() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _draft.removeListener(_refreshSendButton);
    _draft.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final text = _draft.text.trim();
    if (text.isEmpty) return;

    // Home remains available during Quiet Hours: children can always
    // message their linked grown-up, independently of friendship limits.

    setState(() {
      _sending = true;
      _feedback = null;
    });

    try {
      await _messages.sendMessage(text: text, asParent: widget.isParent);
      if (!mounted) return;
      if (_draft.text.trim() == text) _draft.clear();
    } catch (error) {
      debugPrint('Natter family message send failed: $error');
      if (!mounted) return;
      setState(() {
        _feedback = 'Message not sent. Your words are still here to retry.';
      });
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _messageBubble(Map<String, dynamic> message) {
    final isMine = familyMessageIsMine(message, asParent: widget.isParent);
    final content = (message['text'] ?? '').toString();

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isMine
              ? const Color(0xFF1C507A)
              : const Color(0xFF1B2E4D),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isMine ? 20 : 7),
            bottomRight: Radius.circular(isMine ? 7 : 20),
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.11),
          ),
        ),
        child: Text(
          content,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            height: 1.35,
          ),
        ),
      ),
    );
  }

  /// Mark only received messages as read, once the thread is visible. A
  /// marker is owned by this participant and cannot clear another's unread.
  void _scheduleReadMarker(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> items,
  ) {
    if (_markingRead || !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    QueryDocumentSnapshot<Map<String, dynamic>>? latestIncoming;
    for (final doc in items) {
      if (!familyMessageIsMine(doc.data(), asParent: widget.isParent) &&
          doc.data()['createdAt'] is Timestamp) {
        latestIncoming = doc;
        break;
      }
    }
    if (latestIncoming == null ||
        latestIncoming.id == _lastMarkedIncomingId) return;

    _markingRead = true;
    _lastMarkedIncomingId = latestIncoming.id;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) {
        _markingRead = false;
        _lastMarkedIncomingId = null;
        return;
      }
      try {
        await _messages.markRead(asParent: widget.isParent);
      } catch (error) {
        debugPrint('Natter family read marker failed: $error');
      } finally {
        _markingRead = false;
        if (mounted) setState(() {});
      }
    });
  }

  Widget _thread() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _messageStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Messages could not load. Please try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = snapshot.data?.docs ?? [];
        if (items.isNotEmpty) _scheduleReadMarker(items);
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Text(
                widget.isParent
                    ? 'Say hello to ${widget.title}. Your family chat starts here.'
                    : 'A little place to talk to your grown-up. Say hello!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                  height: 1.5,
                ),
              ),
            ),
          );
        }
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
          itemCount: items.length,
          itemBuilder: (context, index) => _messageBubble(items[index].data()),
        );
      },
    );
  }

  Widget _composer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF08172F).withValues(alpha: 0.94),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.09),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_feedback != null) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _feedback!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFF2C9DB),
                    fontSize: 13,
                  ),
                ),
              ),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _draft,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: 5000,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'Type a message',
                      hintStyle: const TextStyle(color: Colors.white60),
                      filled: true,
                      fillColor: const Color(0xFF152A48),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  tooltip: 'Send family message',
                  onPressed: _sending || _draft.text.trim().isEmpty
                      ? null
                      : _send,
                  style: IconButton.styleFrom(
                    backgroundColor: NatterBrand.green,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                        NatterBrand.green.withValues(alpha: 0.30),
                  ),
                  icon: _sending
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.black87,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title.trim().isEmpty
        ? (widget.isParent ? 'Family messages' : 'Home')
        : widget.title;
    final body = Column(
      children: [
        Expanded(child: _thread()),
        _composer(),
      ],
    );
    final bar = AppBar(
      backgroundColor: Colors.transparent,
      centerTitle: true,
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          Text(
            widget.isParent ? 'Family messages' : 'Your grown-up',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white70,
            ),
          ),
        ],
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Icon(
            widget.isParent
                ? Icons.chat_bubble_outline_rounded
                : Icons.home_rounded,
            color: widget.isParent ? NatterBrand.blue : NatterBrand.yellow,
          ),
        ),
      ],
    );

    if (widget.isParent) {
      return ParentBrandScaffold(
        worldStage: NatterWorldStage.parentMorning,
        appBar: bar,
        child: SafeArea(child: body),
      );
    }
    return BrandScaffold(
      background: const NatterChildBackground(),
      appBar: bar,
      child: body,
    );
  }
}

class ParentContactsScreen extends StatelessWidget {
  const ParentContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return BrandScaffold(
      appBar: AppBar(
        title: const BrandedAppBarTitle(title: 'Contacts'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pending requests',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 10),
                if (state.pendingRequests.isEmpty)
                  Text(
                    'None right now.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontWeight: FontWeight.w700,
                    ),
                  )
                else
                  ...state.pendingRequests.map((name) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.16),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: NatterBrand.yellow.withOpacity(
                                0.35,
                              ),
                              child: Text(
                                name.substring(0, 1),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                state.approveContact(name);
                                if (state.alertsContactRequest) {
                                  state.addAlert(
                                    AlertEvent(
                                      type: AlertType.contactRequest,
                                      message: 'Approved contact: $name',
                                    ),
                                  );
                                }
                              },
                              child: const Text(
                                'Approve',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
          const SizedBox(height: 14),
          BrandCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Approved contacts',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: state.approvedContacts
                      .map(
                        (friend) => Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 12,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.16),
                            ),
                          ),
                          child: Text(
                            friend.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<TimeOfDay?> _showNatterWorldTimeSheet({
  required BuildContext context,
  required TimeOfDay initialTime,
  required bool isStart,
}) {
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF06112E).withOpacity(0.72),
    builder: (sheetContext) {
      return _NatterWorldTimeSheet(initialTime: initialTime, isStart: isStart);
    },
  );
}

class _NatterWorldTimeSheet extends StatefulWidget {
  const _NatterWorldTimeSheet({
    required this.initialTime,
    required this.isStart,
  });

  final TimeOfDay initialTime;
  final bool isStart;

  @override
  State<_NatterWorldTimeSheet> createState() => _NatterWorldTimeSheetState();
}

class _NatterWorldTimeSheetState extends State<_NatterWorldTimeSheet> {
  late int _selectedHour;
  late int _selectedMinute;
  late bool _selectedIsPm;

  bool _manualEntry = false;
  String? _manualError;

  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  late TextEditingController _hourTextController;
  late TextEditingController _minuteTextController;

  late FocusNode _hourFocus;
  late FocusNode _minuteFocus;

  Color get _accent => widget.isStart ? NatterBrand.pink : NatterBrand.yellow;

  NatterGlowTone get _glow =>
      widget.isStart ? NatterGlowTone.protect : NatterGlowTone.hope;

  NatterWorldStage get _worldStage => widget.isStart
      ? NatterWorldStage.quietEvening
      : NatterWorldStage.quietMorning;

  @override
  void initState() {
    super.initState();

    final initialHour = widget.initialTime.hourOfPeriod == 0
        ? 12
        : widget.initialTime.hourOfPeriod;

    _selectedHour = initialHour;
    _selectedMinute = widget.initialTime.minute;
    _selectedIsPm = widget.initialTime.period == DayPeriod.pm;

    _hourController = FixedExtentScrollController(
      initialItem: _selectedHour - 1,
    );

    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );

    _hourTextController = TextEditingController(text: _selectedHour.toString());

    _minuteTextController = TextEditingController(
      text: _selectedMinute.toString().padLeft(2, '0'),
    );

    _hourFocus = FocusNode();
    _minuteFocus = FocusNode();
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();

    _hourTextController.dispose();
    _minuteTextController.dispose();

    _hourFocus.dispose();
    _minuteFocus.dispose();

    super.dispose();
  }

  TimeOfDay get _currentTime {
    var hour24 = _selectedHour % 12;

    if (_selectedIsPm) {
      hour24 += 12;
    }

    return TimeOfDay(hour: hour24, minute: _selectedMinute);
  }

  String _displayTime(BuildContext context) {
    return MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(_currentTime, alwaysUse24HourFormat: false);
  }

  void _beginManualEntry() {
    _hourTextController.text = _selectedHour.toString();

    _minuteTextController.text = _selectedMinute.toString().padLeft(2, '0');

    setState(() {
      _manualEntry = true;
      _manualError = null;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _hourFocus.requestFocus();

      _hourTextController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _hourTextController.text.length,
      );
    });
  }

  bool _applyManualEntry() {
    final hour = int.tryParse(_hourTextController.text.trim());

    final minute = int.tryParse(_minuteTextController.text.trim());

    if (hour == null ||
        minute == null ||
        hour < 1 ||
        hour > 12 ||
        minute < 0 ||
        minute > 59) {
      setState(() {
        _manualError = 'Use 1–12 for the hour and 00–59 for the minutes.';
      });

      return false;
    }

    setState(() {
      _selectedHour = hour;
      _selectedMinute = minute;
      _manualEntry = false;
      _manualError = null;
    });

    if (_hourController.hasClients) {
      _hourController.jumpToItem(_selectedHour - 1);
    }

    if (_minuteController.hasClients) {
      _minuteController.jumpToItem(_selectedMinute);
    }

    FocusScope.of(context).unfocus();

    return true;
  }

  void _setPeriod(bool isPm) {
    setState(() {
      _selectedIsPm = isPm;
    });
  }

  Widget _timeWheel({
    required FixedExtentScrollController controller,
    required int itemCount,
    required int selectedIndex,
    required String Function(int index) labelForIndex,
    required ValueChanged<int> onChanged,
  }) {
    return SizedBox(
      height: 138,
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: 44,
        physics: const FixedExtentScrollPhysics(),
        diameterRatio: 1.7,
        perspective: 0.002,
        squeeze: 1.04,
        onSelectedItemChanged: onChanged,
        childDelegate: ListWheelChildBuilderDelegate(
          childCount: itemCount,
          builder: (context, index) {
            final selected = index == selectedIndex;

            return Center(
              child: Text(
                labelForIndex(index),
                style: TextStyle(
                  color: selected
                      ? Colors.white
                      : Colors.white.withOpacity(0.28),
                  fontSize: selected ? 22 : 16,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _periodButton({required String label, required bool isPm}) {
    final selected = _selectedIsPm == isPm;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          _setPeriod(isPm);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? _accent.withOpacity(0.12)
                : Colors.white.withOpacity(0.035),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? _accent.withOpacity(0.34)
                  : Colors.white.withOpacity(0.09),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: _accent.withOpacity(0.08),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white.withOpacity(0.52),
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _manualDecoration(String hint) {
    return InputDecoration(
      counterText: '',
      hintText: hint,
      hintStyle: TextStyle(color: Colors.white.withOpacity(0.28)),
      filled: true,
      fillColor: Colors.white.withOpacity(0.075),
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _accent.withOpacity(0.60), width: 1.5),
      ),
    );
  }

  Widget _manualTimeEntry() {
    return Column(
      children: [
        Text(
          'Enter a time',
          style: TextStyle(
            color: Colors.white.withOpacity(0.62),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 10),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 86,
              child: TextField(
                controller: _hourTextController,
                focusNode: _hourFocus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                maxLength: 2,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
                decoration: _manualDecoration('10'),
                onSubmitted: (_) {
                  _minuteFocus.requestFocus();
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                ':',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.72),
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),

            SizedBox(
              width: 86,
              child: TextField(
                controller: _minuteTextController,
                focusNode: _minuteFocus,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                maxLength: 2,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
                decoration: _manualDecoration('00'),
                onSubmitted: (_) {
                  _applyManualEntry();
                },
              ),
            ),
          ],
        ),

        if (_manualError != null) ...[
          const SizedBox(height: 8),

          Text(
            _manualError!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: NatterBrand.yellow,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],

        TextButton(
          onPressed: _applyManualEntry,
          child: const Text(
            'Done',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }

  Widget _timeReadout() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _beginManualEntry,
      child: Column(
        children: [
          Text(
            _displayTime(context),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),

          const SizedBox(height: 7),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.edit_rounded,
                color: Colors.white.withOpacity(0.42),
                size: 14,
              ),

              const SizedBox(width: 6),

              Text(
                'Tap to enter a time',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.48),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _selectorSurface() {
    return NatterSurface(
      style: NatterSurfaceStyle.primary,
      padding: const EdgeInsets.all(16),
      borderRadius: 24,
      child: Column(
        children: [
          SizedBox(
            height: 138,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 4,
                  right: 4,
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: _accent.withOpacity(0.075),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: _accent.withOpacity(0.20)),
                      boxShadow: [
                        BoxShadow(
                          color: _accent.withOpacity(0.05),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),

                Row(
                  children: [
                    Expanded(
                      child: _timeWheel(
                        controller: _hourController,
                        itemCount: 12,
                        selectedIndex: _selectedHour - 1,
                        labelForIndex: (index) => '${index + 1}',
                        onChanged: (index) {
                          setState(() {
                            _selectedHour = index + 1;

                            _hourTextController.text = _selectedHour.toString();
                          });
                        },
                      ),
                    ),

                    Text(
                      ':',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.58),
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),

                    Expanded(
                      child: _timeWheel(
                        controller: _minuteController,
                        itemCount: 60,
                        selectedIndex: _selectedMinute,
                        labelForIndex: (index) =>
                            index.toString().padLeft(2, '0'),
                        onChanged: (index) {
                          setState(() {
                            _selectedMinute = index;

                            _minuteTextController.text = _selectedMinute
                                .toString()
                                .padLeft(2, '0');
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              _periodButton(label: 'AM', isPm: false),

              const SizedBox(width: 10),

              _periodButton(label: 'PM', isPm: true),
            ],
          ),
        ],
      ),
    );
  }

  void _setTime() {
    if (_manualEntry && !_applyManualEntry()) {
      return;
    }

    Navigator.of(context).pop(_currentTime);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    final availableHeight =
        media.size.height - media.padding.top - media.padding.bottom;

    final targetHeight = availableHeight * 0.76;

    final keyboardInset = media.viewInsets.bottom;

    final remainingHeight = availableHeight - keyboardInset - 12;

    final sheetHeight = keyboardInset > 0 && remainingHeight < targetHeight
        ? remainingHeight
        : targetHeight;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Align(
        alignment: Alignment.center,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: SizedBox(
            width: double.infinity,
            height: sheetHeight,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(34),
                border: Border.all(color: Colors.white.withOpacity(0.14)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.28),
                    blurRadius: 34,
                    offset: const Offset(0, 16),
                  ),
                  BoxShadow(
                    color: _accent.withOpacity(0.08),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: NatterWorld(
                stage: _worldStage,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              const Color(0x14291C43),
                              const Color(0x2606112E),
                            ],
                            stops: const [0, 0.60, 1],
                          ),
                        ),
                      ),
                    ),

                    Column(
                      children: [
                        const SizedBox(height: 12),

                        Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                          child: Row(
                            children: [
                              NatterIconBadge(
                                icon: widget.isStart
                                    ? Icons.nightlight_round
                                    : Icons.wb_twilight_rounded,
                                accent: Colors.white,
                                glow: _glow,
                                size: 46,
                                iconSize: 21,
                              ),

                              const SizedBox(width: 14),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.isStart
                                          ? 'Quiet Time starts'
                                          : 'Quiet Time ends',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),

                                    const SizedBox(height: 4),

                                    Text(
                                      widget.isStart
                                          ? 'Choose when messages pause.'
                                          : 'Choose when Natter becomes available again.',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.68),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 18),

                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                            child: Column(
                              children: [
                                if (_manualEntry)
                                  _manualTimeEntry()
                                else
                                  _timeReadout(),

                                const SizedBox(height: 20),

                                _selectorSurface(),

                                const SizedBox(height: 18),

                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 52,
                                        child: TextButton(
                                          onPressed: () {
                                            Navigator.of(context).pop();
                                          },
                                          style: TextButton.styleFrom(
                                            foregroundColor: Colors.white
                                                .withOpacity(0.70),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(17),
                                            ),
                                          ),
                                          child: const Text(
                                            'Cancel',
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 12),

                                    Expanded(
                                      flex: 2,
                                      child: SizedBox(
                                        height: 52,
                                        child: FilledButton(
                                          onPressed: _setTime,
                                          style: FilledButton.styleFrom(
                                            backgroundColor: _accent
                                                .withOpacity(0.16),
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            side: BorderSide(
                                              color: _accent.withOpacity(0.38),
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(17),
                                            ),
                                          ),
                                          child: const Text(
                                            'Set time',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 4),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuietTimeBoundaryButton extends StatelessWidget {
  const _QuietTimeBoundaryButton({
    required this.time,
    required this.isStart,
    required this.onTap,
  });

  final TimeOfDay time;
  final bool isStart;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = isStart ? NatterBrand.pink : NatterBrand.yellow;

    final glow = isStart ? NatterGlowTone.protect : NatterGlowTone.hope;

    final formattedTime = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(time, alwaysUse24HourFormat: false);

    return NatterSurface(
      style: NatterSurfaceStyle.quiet,
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      glow: glow,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NatterIconBadge(
                icon: isStart
                    ? Icons.nightlight_round
                    : Icons.wb_twilight_rounded,
                accent: Colors.white,
                glow: glow,
                size: 36,
                iconSize: 17,
              ),

              const Spacer(),

              Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.46),
                size: 20,
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            isStart ? 'Starts' : 'Ends',
            style: TextStyle(
              color: Colors.white.withOpacity(0.62),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            formattedTime,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),

          const SizedBox(height: 8),

          Container(
            width: 28,
            height: 2,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.62),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }
}

class ParentRulesScreen extends StatefulWidget {
  final String parentId;
  final String childId;

  const ParentRulesScreen({
    super.key,
    required this.parentId,
    required this.childId,
  });

  @override
  State<ParentRulesScreen> createState() => _ParentRulesScreenState();
}

class _ParentRulesScreenState extends State<ParentRulesScreen> {
  bool _loading = true;
  bool _quietHoursEnabled = false;
  bool _linkedDevice = false;
  String _childName = 'Your child';
  TimeOfDay _quietStart = const TimeOfDay(hour: 20, minute: 0);
  TimeOfDay _quietEnd = const TimeOfDay(hour: 7, minute: 0);

  @override
  void initState() {
    super.initState();
    _loadQuietHours();
  }

  Future<void> _loadQuietHours() async {
    final snap = await FirebaseFirestore.instance
        .collection('parents')
        .doc(widget.parentId)
        .collection('children')
        .doc(widget.childId)
        .get();

    final data = snap.data() ?? {};

    if (!mounted) return;

    setState(() {
      _quietHoursEnabled = data['quietHoursEnabled'] == true;
      _linkedDevice = data['linkedDevice'] == true;
      _childName = (data['name'] ?? 'Your child').toString();
      _quietStart = TimeOfDay(
        hour: (data['quietStartHour'] ?? 20) as int,
        minute: (data['quietStartMinute'] ?? 0) as int,
      );
      _quietEnd = TimeOfDay(
        hour: (data['quietEndHour'] ?? 7) as int,
        minute: (data['quietEndMinute'] ?? 0) as int,
      );
      _loading = false;
    });
  }

  Future<void> _releaseChildDeviceLink() async {
    await FirebaseFirestore.instance
        .collection('parents')
        .doc(widget.parentId)
        .collection('children')
        .doc(widget.childId)
        .update({'linkedDevice': false, 'linkedAuthUid': null});

    if (!mounted) return;

    setState(() {
      _linkedDevice = false;
    });
  }

  Future<void> _confirmReleaseChildDeviceLink() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0xFF06112E).withValues(alpha: 0.78),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 30,
          ),
          child: Container(
            width: double.infinity,
            height: 390,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.32),
                  blurRadius: 34,
                  offset: const Offset(0, 16),
                ),
                BoxShadow(
                  color: NatterBrand.green.withValues(alpha: 0.08),
                  blurRadius: 28,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: NatterWorld(
              stage: NatterWorldStage.parentMorning,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            const Color(0x1606112E),
                            const Color(0x2E06112E),
                            const Color(0x5206112E),
                          ],
                          stops: const [0, 0.58, 1],
                        ),
                      ),
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
                    child: Column(
                      children: [
                        const NatterIconBadge(
                          icon: Icons.devices_rounded,
                          accent: NatterBrand.green,
                          glow: NatterGlowTone.grow,
                          size: 52,
                          iconSize: 24,
                        ),

                        const SizedBox(height: 18),

                        const Text(
                          'Use a different device?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          'We’ll make $_childName’s child code ready '
                          'to use again. Nothing from their Natter '
                          'journey will be removed — their profile, '
                          'friendships and progress will stay exactly '
                          'where they are.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.48,
                          ),
                        ),

                        const Spacer(),

                        Column(
                          children: [
                            SizedBox(
                              width: 260,
                              height: 52,
                              child: FilledButton(
                                onPressed: () {
                                  Navigator.pop(dialogContext, true);
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: NatterBrand.green,
                                  foregroundColor: NatterBrand.navy,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(17),
                                  ),
                                ),
                                child: const Text(
                                  'Make code ready',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 6),

                            TextButton(
                              onPressed: () {
                                Navigator.pop(dialogContext, false);
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white.withValues(
                                  alpha: 0.72,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                  vertical: 10,
                                ),
                              ),
                              child: const Text(
                                'Not yet',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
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
          ),
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _releaseChildDeviceLink();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$_childName’s code is ready to use on another device.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Natter couldn’t get the child code ready right now. '
            'Please try again.',
          ),
        ),
      );
    }
  }

  Future<void> _saveQuietHours() async {
    await FirebaseFirestore.instance
        .collection('parents')
        .doc(widget.parentId)
        .collection('children')
        .doc(widget.childId)
        .set({
          'quietHoursEnabled': _quietHoursEnabled,
          'quietStartHour': _quietStart.hour,
          'quietStartMinute': _quietStart.minute,
          'quietEndHour': _quietEnd.hour,
          'quietEndMinute': _quietEnd.minute,
          'quietUpdatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  Future<TimeOfDay?> _showNatterTimePicker({
    required TimeOfDay initialTime,
    required String helpText,
  }) {
    return showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: helpText,
      cancelText: 'Cancel',
      confirmText: 'Set',
      builder: (context, child) {
        final baseTheme = Theme.of(context);

        return Theme(
          data: baseTheme.copyWith(
            colorScheme: baseTheme.colorScheme.copyWith(
              primary: NatterBrand.pink,
              onPrimary: Colors.white,
              surface: const Color(0xFF172442),
              onSurface: Colors.white,
            ),

            timePickerTheme: TimePickerThemeData(
              backgroundColor: const Color(0xFF172442),

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),

              helpTextStyle: TextStyle(
                color: Colors.white.withOpacity(0.72),
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),

              hourMinuteShape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),

              hourMinuteColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return NatterBrand.pink.withOpacity(0.18);
                }

                return Colors.white.withOpacity(0.07);
              }),

              hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return NatterBrand.pink;
                }

                return Colors.white;
              }),

              dayPeriodColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return NatterBrand.pink.withOpacity(0.20);
                }

                return Colors.white.withOpacity(0.06);
              }),

              dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }

                return Colors.white.withOpacity(0.70);
              }),

              dialBackgroundColor: Colors.white.withOpacity(0.055),

              dialHandColor: NatterBrand.pink,

              dialTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }

                return Colors.white.withOpacity(0.84);
              }),

              entryModeIconColor: Colors.white.withOpacity(0.70),
            ),

            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: NatterBrand.pink,
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
          child: child!,
        );
      },
    );
  }

  Future<TimeOfDay?> _showNatterTimeSheet({
    required TimeOfDay initialTime,
    required bool isStart,
  }) async {
    final initialHour = initialTime.hourOfPeriod == 0
        ? 12
        : initialTime.hourOfPeriod;

    int selectedHour = initialHour;
    int selectedMinute = initialTime.minute;
    bool selectedIsPm = initialTime.period == DayPeriod.pm;

    bool manualEntry = false;
    String? manualError;

    final hourController = FixedExtentScrollController(
      initialItem: selectedHour - 1,
    );

    final minuteController = FixedExtentScrollController(
      initialItem: selectedMinute,
    );

    final hourTextController = TextEditingController(
      text: selectedHour.toString(),
    );

    final minuteTextController = TextEditingController(
      text: selectedMinute.toString().padLeft(2, '0'),
    );

    final hourFocus = FocusNode();
    final minuteFocus = FocusNode();

    final accent = isStart ? NatterBrand.pink : NatterBrand.yellow;

    final glow = isStart ? NatterGlowTone.protect : NatterGlowTone.hope;

    try {
      return await showModalBottomSheet<TimeOfDay>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        barrierColor: const Color(0xFF06112E).withOpacity(0.58),
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              TimeOfDay currentTime() {
                var hour24 = selectedHour % 12;

                if (selectedIsPm) {
                  hour24 += 12;
                }

                return TimeOfDay(hour: hour24, minute: selectedMinute);
              }

              String displayTime() {
                return MaterialLocalizations.of(
                  context,
                ).formatTimeOfDay(currentTime(), alwaysUse24HourFormat: false);
              }

              bool applyManualEntry() {
                final hour = int.tryParse(hourTextController.text.trim());

                final minute = int.tryParse(minuteTextController.text.trim());

                if (hour == null ||
                    minute == null ||
                    hour < 1 ||
                    hour > 12 ||
                    minute < 0 ||
                    minute > 59) {
                  setSheetState(() {
                    manualError =
                        'Use 1–12 for the hour and 00–59 for the minutes.';
                  });
                  return false;
                }

                setSheetState(() {
                  selectedHour = hour;
                  selectedMinute = minute;
                  manualEntry = false;
                  manualError = null;
                });

                if (hourController.hasClients) {
                  hourController.jumpToItem(selectedHour - 1);
                }

                if (minuteController.hasClients) {
                  minuteController.jumpToItem(selectedMinute);
                }

                FocusScope.of(context).unfocus();

                return true;
              }

              Widget timeWheel({
                required FixedExtentScrollController controller,
                required int itemCount,
                required int selectedIndex,
                required String Function(int index) labelForIndex,
                required ValueChanged<int> onChanged,
              }) {
                return SizedBox(
                  height: 150,
                  child: ListWheelScrollView.useDelegate(
                    controller: controller,
                    itemExtent: 46,
                    physics: const FixedExtentScrollPhysics(),
                    diameterRatio: 1.75,
                    perspective: 0.002,
                    squeeze: 1.02,
                    onSelectedItemChanged: onChanged,
                    childDelegate: ListWheelChildBuilderDelegate(
                      childCount: itemCount,
                      builder: (context, index) {
                        final selected = index == selectedIndex;

                        return Center(
                          child: Text(
                            labelForIndex(index),
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : Colors.white.withOpacity(0.28),
                              fontSize: selected ? 21 : 16,
                              fontWeight: selected
                                  ? FontWeight.w900
                                  : FontWeight.w700,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              }

              Widget periodButton({required String label, required bool isPm}) {
                final selected = selectedIsPm == isPm;

                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setSheetState(() {
                        selectedIsPm = isPm;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? accent.withOpacity(0.12)
                            : Colors.white.withOpacity(0.035),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: selected
                              ? accent.withOpacity(0.34)
                              : Colors.white.withOpacity(0.08),
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: accent.withOpacity(0.07),
                                  blurRadius: 14,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        label,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : Colors.white.withOpacity(0.52),
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return AnimatedPadding(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: NatterSurface(
                    style: NatterSurfaceStyle.quiet,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    borderRadius: 32,
                    glow: glow,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.20),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),

                        const SizedBox(height: 20),

                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            NatterIconBadge(
                              icon: isStart
                                  ? Icons.nightlight_round
                                  : Icons.wb_twilight_rounded,
                              accent: Colors.white,
                              glow: glow,
                              size: 46,
                              iconSize: 21,
                            ),

                            const SizedBox(width: 14),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isStart
                                        ? 'Quiet Time starts'
                                        : 'Quiet Time ends',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),

                                  const SizedBox(height: 4),

                                  Text(
                                    isStart
                                        ? 'Choose when messages pause.'
                                        : 'Choose when Natter becomes available again.',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.64),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 26),

                        if (!manualEntry)
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              hourTextController.text = selectedHour.toString();

                              minuteTextController.text = selectedMinute
                                  .toString()
                                  .padLeft(2, '0');

                              setSheetState(() {
                                manualEntry = true;
                                manualError = null;
                              });

                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                hourFocus.requestFocus();
                                hourTextController.selection = TextSelection(
                                  baseOffset: 0,
                                  extentOffset: hourTextController.text.length,
                                );
                              });
                            },
                            child: Column(
                              children: [
                                Text(
                                  displayTime(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 38,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.8,
                                  ),
                                ),

                                const SizedBox(height: 7),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.edit_rounded,
                                      color: Colors.white.withOpacity(0.42),
                                      size: 14,
                                    ),

                                    const SizedBox(width: 6),

                                    Text(
                                      'Tap to enter a time',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.46),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          )
                        else
                          Column(
                            children: [
                              Text(
                                'Enter a time',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.58),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),

                              const SizedBox(height: 10),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 86,
                                    child: TextField(
                                      controller: hourTextController,
                                      focusNode: hourFocus,
                                      keyboardType: TextInputType.number,
                                      textInputAction: TextInputAction.next,
                                      maxLength: 2,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                      ),
                                      decoration: InputDecoration(
                                        counterText: '',
                                        hintText: '10',
                                        hintStyle: TextStyle(
                                          color: Colors.white.withOpacity(0.26),
                                        ),
                                        filled: true,
                                        fillColor: Colors.white.withOpacity(
                                          0.055,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          borderSide: BorderSide(
                                            color: accent.withOpacity(0.20),
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          borderSide: BorderSide(
                                            color: accent.withOpacity(0.52),
                                          ),
                                        ),
                                      ),
                                      onSubmitted: (_) {
                                        minuteFocus.requestFocus();
                                      },
                                    ),
                                  ),

                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      ':',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.70),
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),

                                  SizedBox(
                                    width: 86,
                                    child: TextField(
                                      controller: minuteTextController,
                                      focusNode: minuteFocus,
                                      keyboardType: TextInputType.number,
                                      textInputAction: TextInputAction.done,
                                      maxLength: 2,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                      ),
                                      decoration: InputDecoration(
                                        counterText: '',
                                        hintText: '00',
                                        hintStyle: TextStyle(
                                          color: Colors.white.withOpacity(0.26),
                                        ),
                                        filled: true,
                                        fillColor: Colors.white.withOpacity(
                                          0.055,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              vertical: 12,
                                            ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          borderSide: BorderSide(
                                            color: accent.withOpacity(0.20),
                                          ),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          borderSide: BorderSide(
                                            color: accent.withOpacity(0.52),
                                          ),
                                        ),
                                      ),
                                      onSubmitted: (_) {
                                        applyManualEntry();
                                      },
                                    ),
                                  ),
                                ],
                              ),

                              if (manualError != null) ...[
                                const SizedBox(height: 8),

                                Text(
                                  manualError!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: NatterBrand.yellow,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],

                              const SizedBox(height: 8),

                              TextButton(
                                onPressed: applyManualEntry,
                                child: const Text(
                                  'Done',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),

                        const SizedBox(height: 22),

                        SizedBox(
                          height: 154,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                left: 6,
                                right: 6,
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: accent.withOpacity(0.075),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: accent.withOpacity(0.18),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: accent.withOpacity(0.045),
                                        blurRadius: 16,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              Row(
                                children: [
                                  Expanded(
                                    child: timeWheel(
                                      controller: hourController,
                                      itemCount: 12,
                                      selectedIndex: selectedHour - 1,
                                      labelForIndex: (index) => '${index + 1}',
                                      onChanged: (index) {
                                        setSheetState(() {
                                          selectedHour = index + 1;

                                          hourTextController.text = selectedHour
                                              .toString();
                                        });
                                      },
                                    ),
                                  ),

                                  Text(
                                    ':',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.52),
                                      fontSize: 23,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),

                                  Expanded(
                                    child: timeWheel(
                                      controller: minuteController,
                                      itemCount: 60,
                                      selectedIndex: selectedMinute,
                                      labelForIndex: (index) =>
                                          index.toString().padLeft(2, '0'),
                                      onChanged: (index) {
                                        setSheetState(() {
                                          selectedMinute = index;

                                          minuteTextController.text =
                                              selectedMinute.toString().padLeft(
                                                2,
                                                '0',
                                              );
                                        });
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            periodButton(label: 'AM', isPm: false),

                            const SizedBox(width: 10),

                            periodButton(label: 'PM', isPm: true),
                          ],
                        ),

                        const SizedBox(height: 24),

                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 52,
                                child: TextButton(
                                  onPressed: () {
                                    Navigator.of(sheetContext).pop();
                                  },
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white.withOpacity(
                                      0.66,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(17),
                                    ),
                                  ),
                                  child: const Text(
                                    'Cancel',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 12),

                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: 52,
                                child: FilledButton(
                                  onPressed: () {
                                    if (manualEntry && !applyManualEntry()) {
                                      return;
                                    }

                                    Navigator.of(
                                      sheetContext,
                                    ).pop(currentTime());
                                  },
                                  style: FilledButton.styleFrom(
                                    backgroundColor: accent.withOpacity(0.15),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    side: BorderSide(
                                      color: accent.withOpacity(0.38),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(17),
                                    ),
                                  ),
                                  child: const Text(
                                    'Set time',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      hourController.dispose();
      minuteController.dispose();

      hourTextController.dispose();
      minuteTextController.dispose();

      hourFocus.dispose();
      minuteFocus.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return NatterScreenScaffold(
      worldStage: NatterWorldStage.parentMorning,
      onBack: () {
        Navigator.pop(context);
      },
      showLogo: true,
      logoSize: 42,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),

                const NatterScreenHeader(
                  title: 'Rules & Quiet Time',
                  subtitle:
                      'Set gentle boundaries and understand how Natter supports them.',
                  compact: true,
                ),

                const SizedBox(height: 28),

                NatterSurface(
                  style: NatterSurfaceStyle.primary,
                  padding: const EdgeInsets.all(22),
                  borderRadius: 26,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NatterSectionHeader(
                        title: 'Quiet Hours',
                        subtitle:
                            'Create a calm daily window for rest and family time.',
                      ),

                      const SizedBox(height: 18),

                      NatterSurface(
                        style: NatterSurfaceStyle.quiet,
                        padding: EdgeInsets.zero,
                        borderRadius: 22,
                        child: SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          value: _quietHoursEnabled,
                          onChanged: (value) async {
                            setState(() {
                              _quietHoursEnabled = value;
                            });
                            await _saveQuietHours();
                          },
                          activeThumbColor: Colors.white,
                          activeTrackColor: NatterBrand.pink.withOpacity(0.60),
                          secondary: const NatterIconBadge(
                            icon: Icons.schedule_rounded,
                            accent: Colors.white,
                            size: 40,
                            iconSize: 18,
                          ),
                          title: const Text(
                            'Enable Quiet Hours',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          subtitle: Text(
                            'Messages can’t be sent during this time.',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.68),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          Expanded(
                            child: _QuietTimeBoundaryButton(
                              time: _quietStart,
                              isStart: true,
                              onTap: () async {
                                final picked = await _showNatterWorldTimeSheet(
                                  context: context,
                                  initialTime: _quietStart,
                                  isStart: true,
                                );

                                if (picked != null) {
                                  setState(() {
                                    _quietStart = picked;
                                  });
                                  await _saveQuietHours();
                                }
                              },
                            ),
                          ),

                          const SizedBox(width: 10),

                          Expanded(
                            child: _QuietTimeBoundaryButton(
                              time: _quietEnd,
                              isStart: false,
                              onTap: () async {
                                final picked = await _showNatterWorldTimeSheet(
                                  context: context,
                                  initialTime: _quietEnd,
                                  isStart: false,
                                );

                                if (picked != null) {
                                  setState(() {
                                    _quietEnd = picked;
                                  });
                                  await _saveQuietHours();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                NatterSurface(
                  style: NatterSurfaceStyle.primary,
                  padding: const EdgeInsets.all(22),
                  borderRadius: 26,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NatterSectionHeader(
                        title: 'Device access',
                        subtitle: 'Keep your child’s Natter journey connected.',
                      ),

                      const SizedBox(height: 18),

                      NatterSurface(
                        style: NatterSurfaceStyle.quiet,
                        padding: const EdgeInsets.all(18),
                        borderRadius: 22,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NatterIconBadge(
                              icon: _linkedDevice
                                  ? Icons.phone_android_rounded
                                  : Icons.phonelink_off_rounded,
                              accent: _linkedDevice
                                  ? NatterBrand.green
                                  : Colors.white,
                              glow: _linkedDevice
                                  ? NatterGlowTone.grow
                                  : NatterGlowTone.protect,
                              size: 42,
                              iconSize: 19,
                            ),

                            const SizedBox(width: 14),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _linkedDevice
                                        ? 'Connected and ready'
                                        : 'Ready to connect',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),

                                  const SizedBox(height: 6),

                                  Text(
                                    _linkedDevice
                                        ? 'If $_childName gets a new phone or needs Natter '
                                              'set up again, you can make their child code '
                                              'ready to use on another device. Their profile, '
                                              'friendships and journey will stay just as they are.'
                                        : '$_childName can use their existing child code '
                                              'on another device and pick up right where '
                                              'they left off.',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.70,
                                      ),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      height: 1.45,
                                    ),
                                  ),

                                  if (_linkedDevice) ...[
                                    const SizedBox(height: 16),

                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            _confirmReleaseChildDeviceLink,
                                        icon: const Icon(
                                          Icons.swap_horiz_rounded,
                                        ),
                                        label: const Text(
                                          'Use a different device',
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          side: BorderSide(
                                            color: Colors.white.withValues(
                                              alpha: 0.18,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 14,
                                            horizontal: 16,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                NatterSurface(
                  style: NatterSurfaceStyle.quiet,
                  padding: const EdgeInsets.all(20),
                  borderRadius: 24,
                  glow: NatterGlowTone.protect,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const NatterIconBadge(
                        icon: Icons.shield_rounded,
                        accent: Colors.white,
                        glow: NatterGlowTone.protect,
                        size: 42,
                        iconSize: 19,
                      ),

                      const SizedBox(width: 14),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'What Natter notices',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),

                            const SizedBox(height: 8),

                            Text(
                              'Natter can notice certain patterns — such as when '
                              'Quiet Time is tested or when extra guidance is offered.',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.76),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                height: 1.45,
                              ),
                            ),

                            const SizedBox(height: 10),

                            Text(
                              'These moments help build a calm picture of growth '
                              'without showing your child’s private conversations.',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.66),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class ChirpDialogCard extends StatelessWidget {
  final String imagePath;
  final String message;
  final String buttonText;
  final VoidCallback onPressed;

  const ChirpDialogCard({
    super.key,
    required this.imagePath,
    required this.message,
    required this.buttonText,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.78),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(imagePath, height: 140, fit: BoxFit.contain),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onPressed,
                child: Text(buttonText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeButton extends StatelessWidget {
  final String label;
  final TimeOfDay time;
  final VoidCallback onPick;

  const _TimeButton({
    required this.label,
    required this.time,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final m = time.minute.toString().padLeft(2, '0');
    final ap = time.period == DayPeriod.am ? 'am' : 'pm';
    final txt = '$h:$m$ap';

    return OutlinedButton(
      onPressed: onPick,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: Colors.white.withOpacity(0.22)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            txt,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
