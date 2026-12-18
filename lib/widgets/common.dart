import 'package:flutter/material.dart';

const blue = Color(0xFF0D47A1);
const navy = Color(0xFF0A1F5C);
const lightBg = Color(0xFFF2F6FD);

const blueGradient = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1976D2), navy],
  ),
);

const titleStyle =
    TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: navy);
