import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../config/app_config.dart';
import '../../services/purchase_service.dart';
import '../theme/tokens.dart';
import '../widgets/pressable.dart';
import 'sheet_kit.dart';

enum PaywallMode { offer, unlock }

/// The paywall from the reference. Only reachable when [paywallEnabled].
/// Prices come from [PurchaseService.plans]; nothing is hard-coded.
class PaywallContent extends StatefulWidget {
  const PaywallContent({
    super.key,
    required this.mode,
    required this.service,
    required this.onClose,
  });
  final PaywallMode mode;
  final PurchaseService service;
  final VoidCallback onClose;

  @override
  State<PaywallContent> createState() => _PaywallContentState();
}

class _PaywallContentState extends State<PaywallContent> {
  List<Plan>? _plans;
  String _sel = 'annual';

  @override
  void initState() {
    super.initState();
    widget.service.plans().then((p) {
      if (mounted) setState(() => _plans = p);
    });
  }

  Plan? _plan(String id) => _plans?.where((p) => p.id == id).firstOrNull;

  @override
  Widget build(BuildContext context) {
    final offer = widget.mode == PaywallMode.offer;
    final cta = switch (_sel) {
      'annual' => offer ? 'Lock in this price' : 'Choose annual',
      'lifetime' => 'Get $appName forever',
      _ => 'Choose weekly',
    };
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFFFFFFF),
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, c) {
          final h = c.maxHeight;
          return Stack(
            children: [
              if (offer) ...[
                Positioned(
                  left: 0,
                  right: 0,
                  top: 53,
                  child: Center(child: _pill('ONE-TIME OFFER')),
                ),
                Positioned(
                  left: 28,
                  right: 28,
                  top: 88,
                  height: 340,
                  child: _Poster(),
                ),
              ] else ...[
                Positioned(
                  left: 0,
                  right: 0,
                  top: 73,
                  child: Center(
                    child: Text(
                      'UNLIMITED\n${appName.toUpperCase()}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: Fonts.rounded,
                        fontWeight: FontWeight.w900,
                        fontSize: 40,
                        height: 1.1,
                        color: Tokens.pink,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 273,
                  child: SvgPicture.asset(
                    'assets/art/paywall_party.svg',
                    height: 186,
                  ),
                ),
              ],
              Positioned(
                right: 8,
                top: 8,
                child: CloseX(
                  onTap: widget.onClose,
                  bg: const Color(0xFFF0F0F0),
                  fg: const Color(0xFF8E8E8E),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 150,
                child: _plans == null
                    ? const SizedBox(height: 150)
                    : Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: _card('weekly', 'Weekly')),
                              const SizedBox(width: 10),
                              Expanded(child: _card('lifetime', 'Lifetime')),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _card('annual', 'Annual', wide: true),
                        ],
                      ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: h > 700 ? 86 : 70,
                child: BigButton(
                  label: cta,
                  onTap: () async {
                    final ok = await widget.service.buy(_sel);
                    if (ok) widget.onClose();
                  },
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 24,
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: widget.service.restore,
                          child: Text('Restore', style: _legal),
                        ),
                        const SizedBox(width: 24),
                        Text('Terms', style: _legal),
                        const SizedBox(width: 24),
                        Text('Privacy', style: _legal),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Subscriptions renew automatically until canceled.\nLifetime is a one-time purchase.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: Fonts.text,
                        fontSize: 8,
                        height: 1.3,
                        color: const Color(0xFFACACAC),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  TextStyle get _legal => TextStyle(
    fontFamily: Fonts.text,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: const Color(0xFF8E8E8E),
  );

  Widget _pill(String s) => Container(
    height: 23,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Tokens.pink,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      s,
      style: const TextStyle(
        fontFamily: Fonts.rounded,
        fontWeight: FontWeight.w800,
        fontSize: 10,
        letterSpacing: .5,
        color: Color(0xFFFFFFFF),
      ),
    ),
  );

  Widget _card(String id, String name, {bool wide = false}) {
    final p = _plan(id);
    final sel = _sel == id;
    return Pressable(
      onTap: () => setState(() => _sel = id),
      semanticLabel: '$name ${p?.price ?? ''}${sel ? ', selected' : ''}',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        height: wide ? 64 : 78,
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFFCF8D5) : const Color(0xFFF4F4F4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: sel ? const Color(0xFFEFD84A) : const Color(0x00000000),
            width: 2,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: wide
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.center,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontFamily: Fonts.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: sheetText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    p?.price ?? '—',
                    style: TextStyle(
                      fontFamily: Fonts.text,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: sheetText,
                    ),
                  ),
                  if (p != null && p.note.isNotEmpty)
                    Text(
                      p.note,
                      style: TextStyle(
                        fontFamily: Fonts.text,
                        fontSize: 10.5,
                        color: const Color(0xFF6E6E6E),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: sel ? const Color(0xFFF5D63A) : null,
                border: sel
                    ? null
                    : Border.all(color: const Color(0xFFBDBDBD), width: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 4,
          right: 4,
          top: 26,
          bottom: 0,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF2C80F),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1F000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          top: 58,
          child: Text(
            '33% OFF\nANNUAL\nFOREVER',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: Fonts.rounded,
              fontWeight: FontWeight.w900,
              fontSize: 58,
              height: 1,
              letterSpacing: -2,
              color: Color(0xFFD62E2E),
              shadows: [Shadow(color: Color(0xFF9E1B1B), offset: Offset(0, 3))],
            ),
          ),
        ),
        Positioned(
          left: 52,
          right: 45,
          top: 256,
          child: Transform.rotate(
            angle: -.07,
            child: Container(
              height: 62,
              alignment: Alignment.center,
              color: const Color(0xFFF6EBD2),
              child: const Text(
                'No sneaky “first year only” tricks',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Caveat',
                  fontWeight: FontWeight.w700,
                  fontSize: 21,
                  color: Color(0xFF222222),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
