import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:clipboard/clipboard.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const platform = MethodChannel('onnx_runtime_channel');
  String _lastChecked = "";
  bool _dialogVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => checkClipboardAndDetect());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkClipboardAndDetect();
    }
  }

  Future<void> checkClipboardAndDetect() async {
    final text = await FlutterClipboard.paste();
    if (text.isEmpty || text == _lastChecked || _dialogVisible) return;
    _lastChecked = text;

    try {
      final String result = await platform.invokeMethod('detectPhishing', {"url": text});
      showLocalizedFeedback(result, text);
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => const AlertDialog(
            title: Text("ত্রুটি"),
            content: Text("ডেটেকশন ব্যর্থ হয়েছে।"),
          ),
        );
      }
    }
  }

  void showLocalizedFeedback(String result, String url) {
    final isPhishing = result.contains("phishing");
    final title = isPhishing ? "⚠️ বিপদজনক লিংক" : "✅ নিরাপদ লিংক";
    final message = isPhishing
        ? "এই লিংকটি সন্দেহজনক:\n\n$url\n\nঅনুগ্রহ করে সতর্ক থাকুন।"
        : "এই লিংকটি নিরাপদ:\n\n$url";

    _dialogVisible = true;

    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (context) => AlertDialog(
          backgroundColor: isPhishing ? Colors.red[100] : Colors.green[100],
          title: Text(title, style: TextStyle(color: isPhishing ? Colors.red[800] : Colors.green[800])),
          content: Text(message, style: const TextStyle(fontSize: 16)),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _dialogVisible = false;
              },
              child: const Text("ঠিক আছে"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'ক্লিপবোর্ডে কপি করা লিংক যাচাই করা হচ্ছে...',
          style: TextStyle(fontSize: 18),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
