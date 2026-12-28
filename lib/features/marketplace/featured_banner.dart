import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/network/asset_url.dart';
import '../../core/theme/fama_theme.dart';
import '../../models/ad.dart';
import '../../services/ad_service.dart';
import '../ads/ad_widgets.dart';

class FeaturedBanner extends StatefulWidget {
  const FeaturedBanner({super.key, this.compact = false});
  final bool compact;

  @override
  State<FeaturedBanner> createState() => _FeaturedBannerState();
}

class _FeaturedBannerState extends State<FeaturedBanner> {
  final _service = AdService();
  late Future<List<AdItem>> _future;
  int _index = 0;
  Timer? _rotateTimer;
  Timer? _refreshTimer;
  List<AdItem> _ads = const [];

  @override
  void initState() {
    super.initState();
    _future = _load();
    // Rotate approved campaigns automatically and pick up newly approved
    // adverts without requiring the user to restart the app or re-login.
    _rotateTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (!mounted || _ads.length < 2) return;
      setState(() => _index = (_index + 1) % _ads.length);
    });
    _refreshTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (!mounted) return;
      setState(() => _future = _load());
    });
  }

  Future<List<AdItem>> _load() async {
    try {
      final ads = await _service.fetchAds();
      _ads = ads;
      return ads;
    } catch (_) {
      return _ads;
    }
  }

  @override
  void dispose() {
    _rotateTimer?.cancel();
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<AdItem>>(
      future: _future,
      builder: (context, snapshot) {
        final ads = snapshot.data ?? _ads;
        if (ads.isEmpty) return const SizedBox.shrink();

        final ad = ads[_index % ads.length];
        final imageUrl = storageUrl(ad.imagePath);

        return GestureDetector(
          onTap: () => showAdDetail(context, ad, recordClick: true),
          child: Container(
            height: widget.compact ? 132 : 180,
            margin: EdgeInsets.symmetric(
              horizontal: 4,
              vertical: widget.compact ? 4 : 8,
            ),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (imageUrl != null)
                  CachedNetworkImage(
                    imageUrl: imageUrl,
                    fit: BoxFit.contain,
                    errorWidget: (_, __, ___) => Container(color: FamaColors.primaryContainer),
                  )
                else
                  Container(color: FamaColors.primaryContainer),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black87],
                      stops: [0.35, 1.0],
                    ),
                  ),
                ),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 20,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: FamaColors.secondaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'PROMOTED ON FAMA',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: FamaColors.onSecondaryContainer,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ad.displayTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: widget.compact ? 14 : 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (!widget.compact && ad.description.trim().isNotEmpty && ad.description.trim() != ad.displayTitle)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            ad.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
                if (ads.length > 1)
                  Positioned(
                    right: 12,
                    top: 12,
                    child: Row(
                      children: List.generate(
                        ads.length,
                        (i) => GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            setState(() => _index = i);
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == _index % ads.length
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.4),
                            ),
                          ),
                        ),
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
}
