import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shimmer/shimmer.dart';

typedef ConnectivityChecker = Future<List<ConnectivityResult>> Function();
typedef ConnectivityStreamFactory = Stream<List<ConnectivityResult>> Function();
typedef BannerAdLoader = Future<Widget?> Function(
  BuildContext context,
  void Function() onFailed,
);

/// Displays a bottom banner ad with a shimmer placeholder when connected.
///
/// Behavior:
/// - Offline (`ConnectivityResult.none`): collapses immediately (no shimmer).
/// - Online: shows a shimmer placeholder while loading the ad.
/// - Slow/low network: waits up to [timeoutDuration] (default 8 seconds),
///   then cancels the load and collapses the shimmer.
/// - Ad loaded in time: replaces shimmer with the banner ad.
class BottomBannerAd extends StatefulWidget {
  final Duration timeoutDuration;
  final String? adUnitId;

  @visibleForTesting
  final ConnectivityChecker? connectivityChecker;

  @visibleForTesting
  final ConnectivityStreamFactory? connectivityStreamFactory;

  @visibleForTesting
  final BannerAdLoader? adLoader;

  const BottomBannerAd({
    super.key,
    this.timeoutDuration = const Duration(seconds: 8),
    this.adUnitId,
    this.connectivityChecker,
    this.connectivityStreamFactory,
    this.adLoader,
  });

  /// Official Google AdMob test banner unit IDs for safe development.
  /// Replace with your production Ad Unit IDs before release.
  static String get defaultAdUnitId {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return 'ca-app-pub-3940256099942544/2934735716';
    }
    return 'ca-app-pub-3940256099942544/6300978111';
  }

  static bool get _isSupportedMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  State<BottomBannerAd> createState() => _BottomBannerAdState();
}

enum _AdSlotState { checking, loading, loaded, collapsed }

class _BottomBannerAdState extends State<BottomBannerAd> {
  static const double _shimmerHeight = 56;

  _AdSlotState _state = _AdSlotState.checking;
  Timer? _timeoutTimer;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  BannerAd? _bannerAd;
  Widget? _customAdWidget;
  int _requestId = 0;

  bool get _hasNetworkSupport =>
      widget.connectivityChecker != null ||
      BottomBannerAd._isSupportedMobilePlatform;

  @override
  void initState() {
    super.initState();
    _initConnectivityAndLoad();
  }

  @override
  void dispose() {
    _requestId++;
    _timeoutTimer?.cancel();
    _connectivitySub?.cancel();
    _disposeBannerAd();
    super.dispose();
  }

  void _disposeBannerAd() {
    _bannerAd?.dispose();
    _bannerAd = null;
    _customAdWidget = null;
  }

  bool _isConnected(List<ConnectivityResult> results) {
    return results.isNotEmpty &&
        results.any((result) => result != ConnectivityResult.none);
  }

  Future<void> _initConnectivityAndLoad() async {
    if (!_hasNetworkSupport && widget.adLoader == null) {
      _collapse();
      return;
    }

    try {
      final Stream<List<ConnectivityResult>> stream =
          widget.connectivityStreamFactory?.call() ??
              Connectivity().onConnectivityChanged;
      _connectivitySub = stream.listen(
        _handleConnectivityChange,
        onError: (Object _) {},
      );
    } catch (_) {
      // Ignore missing connectivity stream on unsupported platforms.
    }

    await _checkAndStartLoad();
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    if (!mounted) {
      return;
    }
    if (!_isConnected(results)) {
      _collapse();
      return;
    }
    if (_state == _AdSlotState.collapsed) {
      _startLoading();
    }
  }

  Future<void> _checkAndStartLoad() async {
    final int currentRequest = _requestId;
    bool connected = false;
    try {
      final List<ConnectivityResult> results = widget.connectivityChecker != null
          ? await widget.connectivityChecker!()
          : await Connectivity().checkConnectivity();
      connected = _isConnected(results);
    } catch (_) {
      connected = false;
    }

    if (!mounted || currentRequest != _requestId) {
      return;
    }

    if (!connected) {
      _collapse();
      return;
    }

    _startLoading();
  }

  void _startLoading() {
    _timeoutTimer?.cancel();
    _disposeBannerAd();
    final int currentRequest = ++_requestId;

    setState(() {
      _state = _AdSlotState.loading;
    });

    // Collapse shimmer after 8 seconds if network is slow and ad hasn't loaded.
    _timeoutTimer = Timer(widget.timeoutDuration, () {
      if (!mounted || currentRequest != _requestId) {
        return;
      }
      if (_state == _AdSlotState.loading) {
        _collapse();
      }
    });

    if (widget.adLoader != null) {
      widget.adLoader!(
        context,
        () {
          if (mounted && currentRequest == _requestId) {
            _collapse();
          }
        },
      ).then((adWidget) {
        if (!mounted || currentRequest != _requestId) {
          return;
        }
        _timeoutTimer?.cancel();
        if (adWidget == null) {
          _collapse();
          return;
        }
        setState(() {
          _customAdWidget = adWidget;
          _state = _AdSlotState.loaded;
        });
      }).catchError((Object _) {
        if (mounted && currentRequest == _requestId) {
          _collapse();
        }
      });
      return;
    }

    if (!BottomBannerAd._isSupportedMobilePlatform) {
      _collapse();
      return;
    }

    try {
      final BannerAd ad = BannerAd(
        adUnitId: widget.adUnitId ?? BottomBannerAd.defaultAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (Ad loadedAd) {
            if (!mounted || currentRequest != _requestId) {
              loadedAd.dispose();
              return;
            }
            _timeoutTimer?.cancel();
            setState(() {
              _bannerAd = loadedAd as BannerAd;
              _state = _AdSlotState.loaded;
            });
          },
          onAdFailedToLoad: (Ad failedAd, LoadAdError error) {
            failedAd.dispose();
            if (!mounted || currentRequest != _requestId) {
              return;
            }
            _collapse();
          },
        ),
      );
      _bannerAd = ad;
      ad.load();
    } catch (_) {
      _collapse();
    }
  }

  void _collapse() {
    _timeoutTimer?.cancel();
    _disposeBannerAd();
    if (!mounted) {
      _state = _AdSlotState.collapsed;
      return;
    }
    if (_state != _AdSlotState.collapsed) {
      setState(() {
        _state = _AdSlotState.collapsed;
      });
    }
  }

  Widget _buildShimmer(bool isDark) {
    final Color barBg =
        isDark ? const Color(0xFF0B1426) : const Color(0xFFF3F6FB);
    final Color borderColor =
        isDark ? const Color(0xFF1E3156) : const Color(0xFFDCE5F2);
    final Color baseColor =
        isDark ? const Color(0xFF152441) : const Color(0xFFE2E8F0);
    final Color highlightColor =
        isDark ? const Color(0xFF233961) : const Color(0xFFF8FAFC);

    return Container(
      key: const Key('banner_ad_shimmer'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: barBg,
        border: Border(top: BorderSide(color: borderColor, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: _shimmerHeight,
          width: double.infinity,
          child: Shimmer.fromColors(
            baseColor: baseColor,
            highlightColor: highlightColor,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: baseColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 11,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: baseColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 9,
                          width: 140,
                          decoration: BoxDecoration(
                            color: baseColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 58,
                    height: 28,
                    decoration: BoxDecoration(
                      color: baseColor,
                      borderRadius: BorderRadius.circular(14),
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

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    if (_state == _AdSlotState.loading) {
      return _buildShimmer(isDark);
    }

    if (_state == _AdSlotState.loaded) {
      final Color barBg =
          isDark ? const Color(0xFF0B1426) : const Color(0xFFF3F6FB);
      final Color borderColor =
          isDark ? const Color(0xFF1E3156) : const Color(0xFFDCE5F2);

      final Widget adContent = _customAdWidget ??
          (_bannerAd != null
              ? SizedBox(
                  width: _bannerAd!.size.width.toDouble(),
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                )
              : const SizedBox.shrink());

      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: barBg,
          border: Border(top: BorderSide(color: borderColor, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1.0,
            child: adContent,
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
