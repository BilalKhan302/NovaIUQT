import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:iuqt/app/core/extensions/context_extensions.dart';
import 'package:iuqt/app/core/routing/app_routes.dart';
import 'package:iuqt/app/core/theme/tone.dart';
import 'package:iuqt/app/shared/widgets/module_page.dart';

const _discoverIcons =
    'assets/iuqt_icons/chatModuleIcons/discover_main_screen';

class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void later() => context.showMessage(l10n.featureNotReady);
    void contacts() => context.push(AppRoutes.contacts);
    return TabGradientPage(
      title: l10n.navDiscover,
      children: [
        ModuleCard(
          child: ModuleMenuRow(
            color: const Color(0xFF8B5CF6),
            mark: const _DiscoverIcon(
              asset: '$_discoverIcons/my_circle_icon.svg',
              fallback: Icons.groups_rounded,
            ),
            chevronAsset: '$_discoverIcons/arrow_icon.svg',
            title: l10n.discoverCircleTitle,
            subtitle: l10n.discoverCircleBody,
            onTap: contacts,
          ),
        ),
        ModuleCard(
          child: ModuleMenuRow(
            color: const Color(0xFFF5A524),
            mark: const _DiscoverIcon(
              asset: '$_discoverIcons/global_community_icon.svg',
              fallback: Icons.public,
            ),
            chevronAsset: '$_discoverIcons/arrow_icon.svg',
            title: l10n.discoverWorldTitle,
            subtitle: l10n.discoverWorldBody,
            onTap: later,
          ),
        ),
        ModuleCard(
          child: ModuleMenuRow(
            color: const Color(0xFFFF8C32),
            mark: const _DiscoverIcon(
              asset: '$_discoverIcons/self_media_icon.svg',
              fallback: Icons.image_outlined,
            ),
            chevronAsset: '$_discoverIcons/arrow_icon.svg',
            title: l10n.discoverMediaTitle,
            subtitle: l10n.discoverMediaBody,
            onTap: later,
          ),
        ),
        ModuleCard(
          child: ModuleMenuRow(
            color: const Color(0xFF7B61FF),
            mark: const _DiscoverIcon(
              asset: '$_discoverIcons/drift_bottle_icon.svg',
              fallback: Icons.lightbulb_outline,
            ),
            chevronAsset: '$_discoverIcons/arrow_icon.svg',
            title: l10n.discoverBottleTitle,
            subtitle: l10n.discoverBottleBody,
            onTap: later,
          ),
        ),
        ModuleCard(
          child: ModuleMenuRow(
            color: const Color(0xFF3DDC84),
            mark: const _DiscoverIcon(
              asset: '$_discoverIcons/game_icon.svg',
              fallback: Icons.sports_esports,
            ),
            chevronAsset: '$_discoverIcons/arrow_icon.svg',
            title: l10n.discoverGameTitle,
            subtitle: l10n.discoverGameBody,
            onTap: later,
          ),
        ),
        ModuleCard(
          child: ModuleMenuRow(
            color: const Color(0xFF22D3EE),
            mark: const _DiscoverIcon(
              asset: '$_discoverIcons/tool_box_icon.svg',
              fallback: Icons.grid_view_rounded,
            ),
            chevronAsset: '$_discoverIcons/arrow_icon.svg',
            title: l10n.discoverToolsTitle,
            subtitle: l10n.discoverToolsBody,
            onTap: later,
          ),
        ),
        ModuleCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 4.h),
                child: Text(
                  l10n.discoverShop,
                  style: TextStyle(
                    color: toneInk(context, const Color(0xFF2A2158)),
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              ModuleMenuRow(
                color: const Color(0xFFFF5A6A),
                mark: const _DiscoverIcon(
                  asset: '$_discoverIcons/shop_icon.svg',
                  fallback: Icons.shopping_cart,
                ),
                chevronAsset: '$_discoverIcons/arrow_icon.svg',
                title: l10n.discoverMallTitle,
                subtitle: l10n.discoverMallBody,
                onTap: later,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Glyph {
  const _Glyph.png(this.bytes) : svg = false, blank = false;
  const _Glyph.svg() : bytes = null, svg = true, blank = false;
  const _Glyph.blank() : bytes = null, svg = false, blank = true;

  final Uint8List? bytes;
  final bool svg;
  final bool blank;
}

class _DiscoverIcon extends StatefulWidget {
  const _DiscoverIcon({required this.asset, required this.fallback});

  final String asset;
  final IconData fallback;

  @override
  State<_DiscoverIcon> createState() => _DiscoverIconState();
}

class _DiscoverIconState extends State<_DiscoverIcon> {
  static final Map<String, _Glyph> _cache = {};
  _Glyph? _glyph;

  @override
  void initState() {
    super.initState();
    final cached = _cache[widget.asset];
    if (cached != null) {
      _glyph = cached;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle.loadString(widget.asset);
    final image = RegExp(
      r'data:image/png;base64,([A-Za-z0-9+/=\r\n]+)',
    ).firstMatch(raw);
    final _Glyph glyph;
    if (image != null) {
      glyph = _Glyph.png(
        base64Decode(image.group(1)!.replaceAll(RegExp(r'\s'), '')),
      );
    } else if (raw.contains('<path') || raw.contains('<line')) {
      glyph = const _Glyph.svg();
    } else {
      glyph = const _Glyph.blank();
    }
    _cache[widget.asset] = glyph;
    if (!mounted) return;
    setState(() => _glyph = glyph);
  }

  @override
  Widget build(BuildContext context) {
    final glyph = _glyph;
    final fallback = Icon(widget.fallback, color: Colors.white, size: 22.r);
    if (glyph == null || glyph.blank) return fallback;
    if (glyph.svg) {
      return SvgPicture.asset(
        widget.asset,
        width: 24.r,
        height: 24.r,
        fit: BoxFit.contain,
      );
    }
    return ClipOval(
      child: Image.memory(
        glyph.bytes!,
        width: 28.r,
        height: 28.r,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}
