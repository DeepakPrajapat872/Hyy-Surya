import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_picker/image_picker.dart';
import '../services/ultron_brain.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final Uint8List? image;
  ChatMessage({required this.text, required this.isUser, this.image});
}

class UltronScreen extends StatefulWidget {
  const UltronScreen({super.key});

  @override
  State<UltronScreen> createState() => _UltronScreenState();
}

class _UltronScreenState extends State<UltronScreen> {
  final UltronBrain _brain = UltronBrain();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final ImagePicker _picker = ImagePicker();

  final List<ChatMessage> _messages = [];
  Uint8List? _selectedImage;
  bool _isLoading = false;
  bool _isListening = false;
  bool _voiceOutputEnabled = true;

  @override
  void initState() {
    super.initState();
    _initSystems();
    _messages.add(ChatMessage(
      text: 'Ultron v2.0 online. Vision aur Voice modules active hain, Boss. Kya hukm hai?',
      isUser: false,
    ));
  }

  Future<void> _initSystems() async {
    await [Permission.microphone, Permission.camera].request();
    await _speech.initialize();
    await _tts.setLanguage('hi-IN');
    await _tts.setSpeechRate(0.52);
    await _tts.setPitch(0.85);
  }

  Future<void> _speak(String text) async {
    if (!_voiceOutputEnabled) return;
    final cleanText = text.replaceAll(RegExp(r'[*#`]'), '');
    await _tts.speak(cleanText);
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? file = await _picker.pickImage(source: source, imageQuality: 70);
    if (file != null) {
      final bytes = await file.readAsBytes();
      setState(() => _selectedImage = bytes);
    }
  }

  void _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    } else {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (result) {
            setState(() => _controller.text = result.recognizedWords);
            if (result.finalResult) {
              setState(() => _isListening = false);
              _sendMessage();
            }
          },
        );
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    final image = _selectedImage;
    if ((text.isEmpty && image == null) || _isLoading) return;

    await _tts.stop();
    setState(() {
      _messages.add(ChatMessage(
        text: text.isEmpty ? '[Image Sent]' : text,
        isUser: true,
        image: image,
      ));
      _controller.clear();
      _selectedImage = null;
      _isLoading = true;
    });
    _scrollToBottom();

    final reply = await _brain.askUltron(text, imageBytes: image);

    setState(() {
      _messages.add(ChatMessage(text: reply, isUser: false));
      _isLoading = false;
    });
    _scrollToBottom();
    _speak(reply);
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E17),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        elevation: 4,
        shadowColor: Colors.redAccent.withOpacity(0.4),
        title: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: Colors.redAccent,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: Colors.redAccent, blurRadius: 8)],
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'U L T R O N  2.0',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 2.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _voiceOutputEnabled ? Icons.volume_up : Icons.volume_off,
              color: _voiceOutputEnabled ? Colors.redAccent : Colors.grey,
            ),
            onPressed: () {
              setState(() => _voiceOutputEnabled = !_voiceOutputEnabled);
              if (!_voiceOutputEnabled) _tts.stop();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                return Align(
                  alignment:
                      msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    padding: const EdgeInsets.all(12),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.78,
                    ),
                    decoration: BoxDecoration(
                      color: msg.isUser
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF1A1118),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: msg.isUser
                            ? Colors.cyanAccent.withOpacity(0.4)
                            : Colors.redAccent.withOpacity(0.6),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (msg.image != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.memory(msg.image!, height: 160),
                            ),
                          ),
                        Text(
                          msg.text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text(
                'ULTRON ANALYZING...',
                style: TextStyle(
                  color: Colors.redAccent,
                  letterSpacing: 2,
                  fontSize: 12,
                ),
              ),
            ),
          if (_selectedImage != null)
            Container(
              color: const Color(0xFF111827),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  Image.memory(_selectedImage!, height: 50, width: 50, fit: BoxFit.cover),
                  const SizedBox(width: 10),
                  const Text('Image ready to scan', style: TextStyle(color: Colors.cyanAccent)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.redAccent),
                    onPressed: () => setState(() => _selectedImage = null),
                  )
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            color: const Color(0xFF111827),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.camera_alt, color: Colors.cyanAccent),
                  onPressed: () => _pickImage(ImageSource.camera),
                ),
                IconButton(
                  icon: const Icon(Icons.photo, color: Colors.cyanAccent),
                  onPressed: () => _pickImage(ImageSource.gallery),
                ),
                GestureDetector(
                  onTap: _toggleListening,
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        _isListening ? Colors.redAccent : const Color(0xFF1E293B),
                    child: Icon(
                      _isListening ? Icons.mic : Icons.mic_none,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: _isListening ? 'Sun raha hoon...' : 'Command...',
                      hintStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: const Color(0xFF1E293B),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.redAccent,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 16),
                    onPressed: _sendMessage,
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

