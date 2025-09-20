import 'package:flutter/material.dart';

const appName = 'Ai Assistant';

late Size mq;
final PageController c = PageController();


// String apiKey = 'sk-proj-...'; // <-- Comment API key khi push lên git

// ModelsLab configuration
// Put your personal ModelsLab API key here.
// Example: modelsLabApiKey = 'ml-xxxxxxxxxxxxxxxxxxxxxxxxxxxx';
// String modelsLabApiKey = '...'; // <-- Comment API key khi push lên git

// If true, when ModelsLab fails (e.g., out of credits),
// the app will try free providers to keep the UX flowing.
bool enableImageFallback = true;