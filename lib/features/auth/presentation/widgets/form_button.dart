import 'package:flutter/material.dart';

class FormButton extends StatelessWidget {
  final String buttonName;
  final VoidCallback functionName;
  const FormButton({
    super.key,
    required this.buttonName,
    required this.functionName,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(onPressed: functionName, child: Text(buttonName));
  }
}
