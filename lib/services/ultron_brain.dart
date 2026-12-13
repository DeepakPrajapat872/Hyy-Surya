import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class UltronBrain {
  late final GenerativeModel _model;
  late final ChatSession _chat;

  UltronBrain() {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';

    final systemInstruction = Content.system(
      'Tum Ultron ho—ek ultra-advanced, futuristic AI assistant. '
      'Tumhara andaaz sharp, intelligent, thoda witty, aur confident hai. '
      'User ko "Boss" kehkar baat karo. '
      'Hamesha Hinglish ya Hindi mein crisp aur practical jawab do. '
      'Agar user koi image bheje toh usko bariki se analyze karke jawab do.'
    );

    _model = GenerativeModel(
      model: 'gemini-2.5-flash',
      apiKey: apiKey,
      systemInstruction: systemInstruction,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        maxOutputTokens: 1000,
      ),
    );

    _chat = _model.startChat();
  }

  Future<String> askUltron(String message, {Uint8List? imageBytes}) async {
    try {
      GenerateContentResponse response;

      if (imageBytes != null) {
        final prompt = message.isEmpty ? 'Is image ko analyze karo aur batao isme kya hai.' : message;
        response = await _chat.sendMessage(
          Content.multi([
            TextPart(prompt),
            DataPart('image/jpeg', imageBytes),
          ]),
        );
      } else {
        response = await _chat.sendMessage(Content.text(message));
      }

      return response.text ?? 'System error: Koi response nahi mila.';
    } catch (e) {
      return 'Neural link error: $e';
    }
  }
}
