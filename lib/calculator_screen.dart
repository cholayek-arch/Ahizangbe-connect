import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'styles.dart';
import 'l10n.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {

  String _display = "0";
  String _expression = "";
  double? _first;
  String? _operator;
  bool _reset = false;

  final List<String> _history = [];

  String _formatNum(double n) {
    if (n % 1 == 0) return n.toInt().toString();
    // Limite à 2 chiffres après la virgule comme demandé par l'utilisateur
    String s = n.toStringAsFixed(2);
    while (s.contains('.') && (s.endsWith('0') || s.endsWith('.'))) {
      s = s.substring(0, s.length - 1);
    }
    return s;
  }

  /// ================= LOGIQUE =================

  /// Calcule le résultat de l'opération en cours et met à jour [_display].
  /// Utilisé à la fois pour les pressions sur [=] et pour le chaînage
  /// d'opérateurs (ex: 5 + 3 × …).
  void _calculateResult() {
    if (_first == null || _operator == null) return;

    final double second = double.tryParse(_display) ?? 0;
    double result = 0;

    switch (_operator) {
      case "+": result = _first! + second; break;
      case "-": result = _first! - second; break;
      case "×": result = _first! * second; break;
      case "÷": result = second != 0 ? _first! / second : 0; break;
    }

    _display = _formatNum(result);

    _first = result;
    _reset = true;
  }

  void _onTap(String key) {

    HapticFeedback.lightImpact();

    setState(() {

      if (key == "AC") {
        _display = "0";
        _expression = "";
        _first = null;
        _operator = null;
        _reset = false;
        return;
      }

      if (key == "⌫") {
        if (_display.length > 1) {
          _display = _display.substring(0, _display.length - 1);
        } else {
          _display = "0";
        }
        if (_operator != null) {
          _expression = "$_first $_operator $_display";
        }
        return;
      }

      if (["+", "-", "×", "÷"].contains(key)) {
        if (_operator != null && !_reset) {
          // Chaînage : calculer d'abord avant d'enregistrer le nouvel opérateur
          _calculateResult();
        }
        _first = double.tryParse(_display);
        _operator = key;
        _expression = "$_display $key ";
        _reset = true;
        return;
      }

      if (key == "%") {
        final double value = double.tryParse(_display) ?? 0;
        _display = (value / 100).toString();
        if (_operator != null) {
          _expression = "$_first $_operator $_display";
        }
        return;
      }

      if (key == "=") {
        if (_first == null || _operator == null) return;

        final double second = double.tryParse(_display) ?? 0;
        final String prevExpression = "${_formatNum(_first!)} $_operator ${_formatNum(second)}";

        // B2 : déléguer à _calculateResult() — logique unifiée, plus de duplication
        _calculateResult();

        _history.add("$prevExpression = $_display");
        _expression = "$prevExpression =";
        _operator = null;
        _first = null;
        return;
      }

      if (key == ".") {
        if (!_display.contains(".")) {
          _display += ".";
        }
        return;
      }

      if (_display == "0" || _reset) {
        _display = key;
        _reset = false;
      } else {
        _display += key;
      }

      // Mettre à jour l'expression en temps réel si on a un opérateur
      if (_operator != null) {
        _expression = "$_first $_operator $_display";
      }

    });
  }

  /// ================= UI =================

  @override
  Widget build(BuildContext context) {

    final width = MediaQuery.of(context).size.width;
    final isTablet = width > 600;

    final displayFont = isTablet ? 64.0 : width * 0.13;
    final buttonFont = isTablet ? 28.0 : 22.0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      body: SafeArea(
        child: Column(
          children: [

            /// TOP BAR
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [

                  Text(
                    L10n.of(context).translate('calculator_title'),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),

                  IconButton(
                    icon: const Icon(Icons.history),
                    onPressed: _showHistory,
                  )
                ],
              ),
            ),

            /// EXPRESSION
            if (_expression.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    _expression,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: AppColors.textLight(context).withValues(alpha: 0.7),
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

            /// DISPLAY
            Expanded(
              flex: 2,
              child: Container(
                alignment: Alignment.bottomRight,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _display,
                    style: TextStyle(
                      fontSize: displayFont,
                      fontWeight: FontWeight.w400,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                ),
              ),
            ),

            /// KEYBOARD
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _row(["AC","⌫","%","÷"], buttonFont),
                    _row(["7","8","9","×"], buttonFont),
                    _row(["4","5","6","-"], buttonFont),
                    _row(["1","2","3","+"], buttonFont),
                    _row(["0",".","="], buttonFont),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(List<String> keys, double fontSize) {
    return Expanded(
      child: Row(
        children: keys.map((key) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _AnimatedButton(
                onTap: () => _onTap(key),
                child: _buildButtonUI(key, fontSize),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildButtonUI(String key, double fontSize) {

    bool isOperator = ["+","-","×","÷","%"].contains(key);
    bool isEqual = key == "=";

    final primary = AppColors.accentSage;
    final cardColor = AppColors.surface(context);

    return Container(
      decoration: BoxDecoration(
        color: isEqual ? primary : (isOperator ? primary.withValues(alpha: 0.12) : cardColor),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.3 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        key,
        style: GoogleFonts.outfit(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: (isEqual || isOperator) ? (isEqual ? Colors.white : primary) : AppColors.textMain(context),
        ),
      ),
    );
  }

  void _restoreCalculation(String entry) {
    final parts = entry.split(" ");
    if (parts.length >= 5) {
      setState(() {
        final double? f = double.tryParse(parts[0]);
        if (f != null) {
          _first = f;
          _operator = parts[1];
          _display = parts[2];
          _expression = "${_formatNum(f)} $_operator ";
          _reset = false;
        }
      });
    }
  }

  /// ================= HISTORY =================

  void _showHistory() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(24),
          height: 450,
          decoration: BoxDecoration(
             color: Theme.of(context).scaffoldBackgroundColor,
             borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   Text(
                    L10n.of(context).translate('history_title'),
                    style: GoogleFonts.outfit(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  )
                ],
              ),

              const SizedBox(height: 20),

              Expanded(
                child: _history.isEmpty
                    ? Center(
                        child: Text(
                          L10n.of(context).translate('no_history'),
                          style: TextStyle(color: AppColors.textLight(context)),
                        ),
                      )
                    : ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        itemCount: _history.length,
                        itemBuilder: (_, i) {
                          final entry = _history[i];
                          return Card(
                            elevation: 0,
                            margin: const EdgeInsets.only(bottom: 12),
                            color: AppColors.surface(context),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                              title: Text(
                                entry,
                                style: GoogleFonts.outfit(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              trailing: const Icon(Icons.keyboard_return_rounded, size: 20),
                              onTap: () {
                                _restoreCalculation(entry);
                                Navigator.pop(context);
                              },
                            ),
                          );
                        },
                      ),
              )
            ],
          ),
        );
      },
    );
  }
}

/// ================= ANIMATED BUTTON =================

class _AnimatedButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;

  const _AnimatedButton({
    required this.child,
    required this.onTap,
  });

  @override
  State<_AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<_AnimatedButton> {

  double _scale = 1.0;

  void _onTapDown(TapDownDetails details) {
    setState(() => _scale = 0.94);
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _scale = 1.0);
  }

  void _onTapCancel() {
    setState(() => _scale = 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
