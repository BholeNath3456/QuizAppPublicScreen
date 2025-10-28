import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../../config/colors.dart';
import '../../models/result_model.dart';
import '../../widgets/gradient_button.dart';
import 'detailed_analysis_screen.dart';
import 'start_quiz_screen.dart';

class QuizResultScreenWithAd extends StatefulWidget {
  final QuizResult result;

  const QuizResultScreenWithAd({
    Key? key,
    required this.result,
  }) : super(key: key);

  @override
  State<QuizResultScreenWithAd> createState() => _QuizResultScreenWithAdState();
}

class _QuizResultScreenWithAdState extends State<QuizResultScreenWithAd> {
  RewardedInterstitialAd? _rewardedInterstitialAd;
  RewardedInterstitialAd? _detailedAnalysisAd;
  bool _showResults = false;
  bool _isLoadingAd = true;
  bool _adFailed = false;

  // Test IDs for Rewarded Interstitial Ads
  static const String _adUnitId = 'ca-app-pub-3940256099942544/5354046379';
  static const String _detailedAnalysisAdUnitId = 'ca-app-pub-3940256099942544/6978759869';

  @override
  void initState() {
    super.initState();
    _loadRewardedInterstitialAd();
  }

  Future<void> _loadRewardedInterstitialAd() async {
    setState(() {
      _isLoadingAd = true;
      _adFailed = false;
    });

    try {
      await RewardedInterstitialAd.load(
        adUnitId: _adUnitId,
        request: const AdRequest(),
        rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            print('✅ Rewarded Interstitial Ad loaded successfully');
            _rewardedInterstitialAd = ad;

            _rewardedInterstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
              onAdShowedFullScreenContent: (ad) {
                print('📺 Ad showed fullscreen content');
              },
              onAdDismissedFullScreenContent: (ad) {
                print('❌ Ad dismissed fullscreen content');
                ad.dispose();
                if (mounted) {
                  setState(() {
                    _showResults = true;
                  });
                }
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                print('❌ Ad failed to show: $error');
                ad.dispose();
                if (mounted) {
                  setState(() {
                    _showResults = true;
                  });
                }
              },
            );

            setState(() {
              _isLoadingAd = false;
              _adFailed = false;
            });
          },
          onAdFailedToLoad: (error) {
            print('❌ Rewarded Interstitial Ad failed to load: $error');
            setState(() {
              _isLoadingAd = false;
              _adFailed = true;
            });
          },
        ),
      );
    } catch (e) {
      print('❌ Error loading Rewarded Interstitial Ad: $e');
      setState(() {
        _isLoadingAd = false;
        _adFailed = true;
      });
    }
  }

  Future<void> _watchAdAndShowResults() async {
    if (_isLoadingAd) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ad is still loading, please wait...'),
          backgroundColor: AppColors.warningYellow,
        ),
      );
      return;
    }

    if (_adFailed || _rewardedInterstitialAd == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ad not available. Showing results...'),
          backgroundColor: AppColors.warningYellow,
        ),
      );
      setState(() {
        _showResults = true;
      });
      return;
    }

    print('📺 Showing Rewarded Interstitial Ad...');
    await _rewardedInterstitialAd!.show(
      onUserEarnedReward: (ad, reward) {
        print('🎁 User earned reward: ${reward.amount} ${reward.type}');
      },
    );
  }

  Future<void> _loadDetailedAnalysisAd() async {
    try {
      await RewardedInterstitialAd.load(
        adUnitId: _detailedAnalysisAdUnitId,
        request: const AdRequest(),
        rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            print('✅ Detailed Analysis Ad loaded successfully');
            _detailedAnalysisAd = ad;

            _detailedAnalysisAd!.fullScreenContentCallback = FullScreenContentCallback(
              onAdShowedFullScreenContent: (ad) {
                print('📺 Detailed Analysis Ad showed fullscreen content');
              },
              onAdDismissedFullScreenContent: (ad) {
                print('❌ Detailed Analysis Ad dismissed');
                ad.dispose();
                _navigateToDetailedAnalysis();
              },
              onAdFailedToShowFullScreenContent: (ad, error) {
                print('❌ Detailed Analysis Ad failed to show: $error');
                ad.dispose();
                _navigateToDetailedAnalysis();
              },
            );
          },
          onAdFailedToLoad: (error) {
            print('❌ Detailed Analysis Ad failed to load: $error');
            _detailedAnalysisAd = null;
          },
        ),
      );
    } catch (e) {
      print('❌ Error loading Detailed Analysis Ad: $e');
      _detailedAnalysisAd = null;
    }
  }

  Future<void> _showDetailedAnalysisWithAd() async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(
          color: AppColors.primaryPurple,
        ),
      ),
    );

    // Load the ad
    await _loadDetailedAnalysisAd();

    // Wait a bit to ensure ad is fully loaded
    await Future.delayed(const Duration(milliseconds: 800));

    // Close loading dialog
    if (mounted) Navigator.pop(context);

    if (_detailedAnalysisAd != null) {
      // Show ad
      print('📺 Showing Detailed Analysis Rewarded Interstitial Ad...');
      await _detailedAnalysisAd!.show(
        onUserEarnedReward: (ad, reward) {
          print('🎁 User earned reward for detailed analysis: ${reward.amount} ${reward.type}');
        },
      );
    } else {
      // Ad not available, show message and navigate anyway
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ad not available. Showing detailed analysis...'),
            backgroundColor: AppColors.warningYellow,
          ),
        );
        _navigateToDetailedAnalysis();
      }
    }
  }

  void _navigateToDetailedAnalysis() {
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DetailedAnalysisScreen(
            result: widget.result,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _rewardedInterstitialAd?.dispose();
    _detailedAnalysisAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const StartQuizScreen()),
              (route) => false,
        );
        return false;
      },
      child: Scaffold(
        backgroundColor: AppColors.backgroundColor,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close, color: AppColors.textPrimary),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const StartQuizScreen()),
                    (route) => false,
              );
            },
          ),
          title: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.access_time, size: 20, color: AppColors.primaryPurple),
              const SizedBox(width: 8),
              Text(
                widget.result.formattedTimeTaken,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          centerTitle: true,
          actions: const [SizedBox(width: 48)],
        ),
        body: _showResults ? _buildResultsView() : _buildAdPromptView(),
      ),
    );
  }

  Widget _buildAdPromptView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_circle_outline,
              size: 80,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Quiz Completed!',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'Watch a short video to see your results',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          if (_isLoadingAd) ...[
            const CircularProgressIndicator(
              color: AppColors.primaryPurple,
            ),
            const SizedBox(height: 16),
            const Text(
              'Loading ad...',
              style: TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
          ] else ...[
            GradientButton(
              text: _adFailed ? 'View Results' : 'Watch Ad & View Results',
              icon: _adFailed ? Icons.arrow_forward : Icons.play_arrow,
              onPressed: _watchAdAndShowResults,
            ),
            const SizedBox(height: 16),
            if (_adFailed)
              Text(
                'Note: Ad could not be loaded',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary.withOpacity(0.7),
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultsView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Text(
            'Quiz Result',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 32),
          // Circular Progress
          SizedBox(
            width: 200,
            height: 200,
            child: CustomPaint(
              painter: CircularProgressPainter(
                percentage: widget.result.percentage,
                color: _getPerformanceColor(widget.result.percentage),
              ),
              child: Center(
                child: Text(
                  '${widget.result.percentage.toInt()}%',
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: _getPerformanceColor(widget.result.percentage),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Performance Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: _getPerformanceColor(widget.result.percentage).withOpacity(0.1),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _getPerformanceIcon(widget.result.percentage),
                  color: _getPerformanceColor(widget.result.percentage),
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  widget.result.performanceLevel,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _getPerformanceColor(widget.result.percentage),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          // Score Breakdown
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _buildScoreItem(
                    'Correct',
                    widget.result.correctAnswers,
                    AppColors.successGreen,
                    Icons.check_circle,
                  ),
                ),
                Container(width: 1, height: 60, color: AppColors.backgroundColor),
                Expanded(
                  child: _buildScoreItem(
                    'Wrong',
                    widget.result.wrongAnswers,
                    AppColors.errorRed,
                    Icons.cancel,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          GradientButton(
            text: 'Detailed Analysis',
            icon: Icons.analytics,
            onPressed: _showDetailedAnalysisWithAd,
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const StartQuizScreen()),
                    (route) => false,
              );
            },
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 56),
              side: const BorderSide(color: AppColors.primaryPurple, width: 2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Try Again',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryPurple,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreItem(String label, int value, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value.toString(),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Color _getPerformanceColor(double percentage) {
    if (percentage >= 80) return AppColors.successGreen;
    if (percentage >= 50) return AppColors.warningYellow;
    return AppColors.errorRed;
  }

  IconData _getPerformanceIcon(double percentage) {
    if (percentage >= 80) return Icons.emoji_events;
    if (percentage >= 50) return Icons.thumb_up;
    return Icons.restart_alt;
  }
}

class CircularProgressPainter extends CustomPainter {
  final double percentage;
  final Color color;

  CircularProgressPainter({required this.percentage, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final backgroundPaint = Paint()
      ..color = AppColors.backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;

    canvas.drawCircle(center, radius, backgroundPaint);

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * (percentage / 100);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(CircularProgressPainter oldDelegate) {
    return oldDelegate.percentage != percentage || oldDelegate.color != color;
  }
}