// lib/utils/palette.dart
// Single source of truth for the app's blue & white (light) theme.
import 'package:flutter/material.dart';

class Pal {
  Pal._();

  static const Color bg       = Color(0xFFF5F8FD); // page background (very light blue-white)
  static const Color bgMid    = Color(0xFFEAF1FB); // sheets / secondary surfaces
  static const Color card     = Color(0xFFFFFFFF); // cards, inputs
  static const Color cardHi   = Color(0xFFD9E4F5); // borders, dividers, chips
  static const Color blue     = Color(0xFF1565C0); // primary brand blue
  static const Color blueDark = Color(0xFF0D47A1); // gradient end / pressed
  static const Color blueSoft = Color(0xFFE3EEFC); // tinted fills
  static const Color gold     = Color(0xFFF59E0B); // accent (readable on white)
  static const Color text     = Color(0xFF0F1B33); // primary text
  static const Color textDim  = Color(0xFF64748B); // secondary text
}
