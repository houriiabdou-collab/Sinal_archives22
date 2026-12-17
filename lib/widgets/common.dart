import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const blue = Color(0xFF0D47A1);

Widget page(List<Widget> children) => Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: children),
      ),
    );

Widget codeField(TextEditingController c, String label, {int max = 6}) =>
    Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        controller: c,
        obscureText: true,
        maxLength: max,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
      ),
    );
