import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/storage_service.dart';
import '../services/llm_service.dart';
import '../services/translation_service.dart';
import 'home_screen.dart';
import 'settings_screen.dart';
import 'history_screen.dart';
import 'restaurant_list_screen.dart';
import 'multi_camera_screen.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final _storageService = StorageService();
  final _llmService = LLMService();
  final _picker = ImagePicker();
  
  bool _isAnalyzing = false;
  String _currentUiLanguage = 'zh';

  @override
  void initState() {
    super.initState();
    _loadUiLanguage();
  }

  Future<void> _loadUiLanguage() async {
    final lang = await _storageService.getUiLanguage();
    if (mounted) {
      setState(() {
        _currentUiLanguage = lang;
      });
    }
  }
  
  Future<void> _refreshSettings() async {
    await _loadUiLanguage();
  }

  Future<void> _handleImageSelection(ImageSource source) async {
    final hasKey = await _storageService.hasApiKey();
    String t(String key) => TranslationService.get(key, _currentUiLanguage);

    if (!hasKey) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(t('api_key_missing_title')),
          content: Text(t('api_key_missing_message')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(t('cancel')),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsScreen()),
                );
                if (result == true) _refreshSettings();
              },
              child: Text(t('settings')),
            ),
          ],
        ),
      );
      return;
    }

    try {
      List<String> imagePaths = [];
      
      if (source == ImageSource.gallery) {
        final List<XFile> images = await _picker.pickMultiImage();
        if (images.isEmpty) return;
        imagePaths = images.map((e) => e.path).toList();
      } else {
        // Camera - Use MultiCameraScreen
        if (!mounted) return;
        final List<XFile>? capturedImages = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => MultiCameraScreen(uiLanguage: _currentUiLanguage)),
        );
        
        if (capturedImages == null || capturedImages.isEmpty) return;
        imagePaths = capturedImages.map((e) => e.path).toList();
      }

      if (imagePaths.isEmpty) return;

      setState(() {
        _isAnalyzing = true;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t('analyzing')),
          duration: const Duration(seconds: 20), 
        ),
      );

      // Step 1: Analyze Structure with ALL images
      final menuStructure = await _llmService.analyzeMenuStructure(imagePaths);

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      // Step 2: Navigate to HomeScreen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => HomeScreen(
            menuResult: menuStructure,
            imagePaths: imagePaths, // Pass list
          ),
        ),
      );

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Error"),
          content: Text(e.toString()),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String t(String key) => TranslationService.get(key, _currentUiLanguage);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Colors.grey),
            tooltip: t('history'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.grey),
            tooltip: t('settings'),
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
              if (result == true) _refreshSettings();
            },
          ),
        ],
      ),
      body: _isAnalyzing 
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Colors.orange),
                  const SizedBox(height: 20),
                  Text(t('analyzing'), style: const TextStyle(color: Colors.grey)),
                ],
              ),
            )
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Spacer(flex: 1),
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE0B2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.restaurant_menu, 
                        color: Colors.deepOrange,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      t('app_title'),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1C1E),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t('app_subtitle'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF757575),
                      ),
                    ),
                    const Spacer(flex: 2),
                    GestureDetector(
                      onTap: () => _handleImageSelection(ImageSource.camera),
                      child: CustomPaint(
                        painter: DashedBorderPainter(
                          color: Colors.orange.shade300,
                          strokeWidth: 1.5,
                          gap: 6,
                          dash: 8,
                          radius: 16,
                        ),
                        child: Container(
                          width: double.infinity,
                          height: 160,
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.02),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.camera_alt_outlined,
                                  size: 40, color: Colors.deepOrange),
                              const SizedBox(height: 12),
                              Text(
                                t('take_photo'),
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[800],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: () => _handleImageSelection(ImageSource.gallery),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey[800],
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        minimumSize: const Size(double.infinity, 60),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.upload_file_outlined, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            t('upload_gallery'),
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RestaurantListScreen(uiLanguage: _currentUiLanguage),
                          ),
                        );
                      },
                      icon: const Icon(Icons.location_on_outlined, color: Colors.deepOrange),
                      label: Text(
                        t('find_restaurants'),
                        style: const TextStyle(
                          color: Colors.deepOrange,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const Spacer(flex: 3),
                    const Text(
                      "Powered by Multi-modal LLM",
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }
}

class DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double gap;
  final double dash;
  final double radius;

  DashedBorderPainter({
    this.color = Colors.black,
    this.strokeWidth = 1.0,
    this.gap = 5.0,
    this.dash = 5.0,
    this.radius = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final Path path = Path();
    path.addRRect(RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Radius.circular(radius),
    ));

    final PathMetrics pathMetrics = path.computeMetrics();
    for (PathMetric pathMetric in pathMetrics) {
      double distance = 0.0;
      while (distance < pathMetric.length) {
        canvas.drawPath(
          pathMetric.extractPath(distance, distance + dash),
          paint,
        );
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
