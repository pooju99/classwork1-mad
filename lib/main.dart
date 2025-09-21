// CW #01 – CSC 4360/6370
// Counter + Image Toggle (with animation) + Theme Toggle
// Graduate requirement: persist state with SharedPreferences + Reset with confirmation

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

/// Root widget that controls light/dark theme dynamically.
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _isDarkMode = false;

  void _toggleTheme() => setState(() => _isDarkMode = !_isDarkMode);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CW #01',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: HomePage(
        isDarkMode: _isDarkMode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

/// Home page with counter, animated image toggle, theme toggle button, and graduate "Reset".
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  // --- App state ---
  int _counter = 0;
  bool _isFirstImage = true;

  // --- Assets ---
  static const String _imageA = 'assets/images/image_a.png';
  static const String _imageB = 'assets/images/image_b.png';

  // --- Persistence keys ---
  static const String _kCounterKey = 'counter';
  static const String _kImageKey = 'isFirstImage';

  // --- Animation ---
  late final AnimationController _controller;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();

    // Animation setup (Guidelines #2: AnimationController + CurvedAnimation + FadeTransition)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
    _controller.value = 1.0; // Start fully visible

    // Load persisted state (Graduate requirement)
    _loadState();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // --- Persistence: load on startup ---
  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _counter = prefs.getInt(_kCounterKey) ?? 0;
      _isFirstImage = prefs.getBool(_kImageKey) ?? true;
    });
  }

  // --- Persistence: save whenever state changes ---
  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kCounterKey, _counter);
    await prefs.setBool(_kImageKey, _isFirstImage);
  }

  // Task 1: Counter increment
  void _incrementCounter() {
    setState(() => _counter++);
    _saveState();
  }

  // Task 2 + Guidelines #2: Image toggle with fade animation
  // _toggleImage: toggles image and starts the animation.
  Future<void> _toggleImage() async {
    if (_controller.isAnimating) return; // guard re-entrancy

    // Fade out current image, swap, then fade in
    await _controller.reverse(from: 1.0);
    setState(() => _isFirstImage = !_isFirstImage);
    await _controller.forward();
    _saveState();
  }

  // Graduate: confirmation + full reset (in-memory + SharedPreferences)
  Future<void> _confirmAndReset() async {
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset all data?'),
        content: const Text(
          'This will set the counter to 0, revert the image, and clear saved values.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (shouldReset == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kCounterKey);
      await prefs.remove(_kImageKey);

      setState(() {
        _counter = 0;
        _isFirstImage = true;
      });

      if (mounted && _controller.status != AnimationStatus.completed) {
        _controller.forward(); // ensure visible
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CW #01 – Counter + Image Toggle'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated image card
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  child: SizedBox(
                    width: 320,
                    height: 220,
                    child: Center(
                      child: FadeTransition(
                        opacity: _fade,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.asset(
                            _isFirstImage ? _imageA : _imageB,
                            fit: BoxFit.contain,
                            // Helpful fallback so the app still runs without assets during dev
                            errorBuilder: (context, _, __) => const Icon(
                              Icons.image_not_supported_outlined,
                              size: 72,
                            ),
                            semanticLabel:
                                _isFirstImage ? 'Image A' : 'Image B',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Counter display
                Text(
                  'Counter',
                  style: textTheme.titleMedium,
                ),
                Text(
                  '$_counter',
                  style: textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 20),

                // Buttons section (Increment, Toggle Image, Toggle Theme, Reset)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    ElevatedButton.icon(
                      onPressed: _incrementCounter,
                      icon: const Icon(Icons.add),
                      label: const Text('Increment'),
                    ),
                    ElevatedButton.icon(
                      onPressed: () => _toggleImage(),
                      icon: const Icon(Icons.swap_horiz),
                      label: const Text('Toggle Image'),
                    ),
                    // Spec: "Add another Button ... switch between light and dark themes dynamically"
                    OutlinedButton.icon(
                      onPressed: widget.onToggleTheme,
                      icon: Icon(
                        widget.isDarkMode
                            ? Icons.light_mode
                            : Icons.dark_mode_outlined,
                      ),
                      label: const Text('Toggle Theme'),
                    ),
                    // Graduate reset: visually distinct (uses error color)
                    ElevatedButton.icon(
                      onPressed: () => _confirmAndReset(),
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Reset'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            Theme.of(context).colorScheme.errorContainer,
                        foregroundColor:
                            Theme.of(context).colorScheme.onErrorContainer,
                      ),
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
