import 'dart:math' as math;

import 'package:e_haikals/data/services/currency_service.dart';
import 'package:e_haikals/ui/core/aurora_background.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Modes available from the liquid hold-switcher on the `=` key.
enum CalculatorMode { math, curs, date }

/// Pure Dart recursive-descent mathematical expression evaluator.
class MathEvaluator {
  static double evaluate(String raw) {
    final cleaned = raw
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll(' ', '')
        .toLowerCase();
    if (cleaned.isEmpty) return 0;
    final parser = _ExprParser(cleaned);
    final val = parser.parseExpression();
    if (!parser.isAtEnd) {
      throw const FormatException('Token tidak dikenal');
    }
    return val;
  }

  static String formatResult(double val) {
    if (val.isNaN || val.isInfinite) return 'Error';
    if ((val - val.roundToDouble()).abs() < 1e-10 && val.abs() < 1e14) {
      return val.round().toString();
    }
    final str = val.toStringAsPrecision(10);
    if (str.contains('.')) {
      return str.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    return str;
  }
}

class _ExprParser {
  _ExprParser(this.input);
  final String input;
  int pos = 0;

  bool get isAtEnd => pos >= input.length;
  String get peek => isAtEnd ? '' : input[pos];

  bool _eat(String ch) {
    if (!isAtEnd && input[pos] == ch) {
      pos++;
      return true;
    }
    return false;
  }

  double parseExpression() {
    var x = parseTerm();
    while (true) {
      if (_eat('+')) {
        x += parseTerm();
      } else if (_eat('-')) {
        x -= parseTerm();
      } else {
        break;
      }
    }
    return x;
  }

  double parseTerm() {
    var x = parseFactor();
    while (true) {
      if (_eat('*')) {
        x *= parseFactor();
      } else if (_eat('/')) {
        x /= parseFactor();
      } else if (_eat('%')) {
        x %= parseFactor();
      } else {
        break;
      }
    }
    return x;
  }

  double parseFactor() {
    if (_eat('+')) return parseFactor();
    if (_eat('-')) return -parseFactor();

    double x;
    final startPos = pos;

    if (_eat('(')) {
      x = parseExpression();
      if (!_eat(')')) {
        throw const FormatException('Kurung tutup hilang');
      }
    } else if (_isDigitOrDot(peek)) {
      while (!isAtEnd && _isDigitOrDot(peek)) {
        pos++;
      }
      x = double.parse(input.substring(startPos, pos));
    } else if (_isAlpha(peek)) {
      while (!isAtEnd && _isAlpha(peek)) {
        pos++;
      }
      final name = input.substring(startPos, pos);
      if (name == 'pi') {
        x = math.pi;
      } else if (name == 'e') {
        x = math.e;
      } else if (_eat('(')) {
        final arg = parseExpression();
        if (!_eat(')')) throw const FormatException('Kurung tutup fungsi hilang');
        x = _evalFunc(name, arg);
      } else {
        final arg = parseFactor();
        x = _evalFunc(name, arg);
      }
    } else {
      throw const FormatException('Ekspresi tidak valid');
    }

    if (_eat('^')) {
      x = math.pow(x, parseFactor()).toDouble();
    }
    return x;
  }

  double _evalFunc(String name, double arg) {
    switch (name) {
      case 'sqrt':
        return math.sqrt(arg);
      case 'sin':
        return math.sin(arg * math.pi / 180.0);
      case 'cos':
        return math.cos(arg * math.pi / 180.0);
      case 'tan':
        return math.tan(arg * math.pi / 180.0);
      case 'ln':
        return math.log(arg);
      case 'log':
        return math.log(arg) / math.ln10;
      default:
        throw FormatException('Fungsi $name tidak dikenal');
    }
  }

  bool _isDigitOrDot(String ch) =>
      ch.isNotEmpty && ((ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) || ch == '.');

  bool _isAlpha(String ch) =>
      ch.isNotEmpty && ch.codeUnitAt(0) >= 97 && ch.codeUnitAt(0) <= 122;
}

/// Pure date/day gap calculation helper with Indonesian formatting.
class DateGapResult {
  const DateGapResult({
    required this.signedDays,
    required this.totalDays,
    required this.years,
    required this.months,
    required this.days,
    required this.weeks,
    required this.remainingDays,
    required this.workdays,
    required this.hours,
    required this.startWeekday,
    required this.endWeekday,
  });

  final int signedDays;
  final int totalDays;
  final int years;
  final int months;
  final int days;
  final int weeks;
  final int remainingDays;
  final int workdays;
  final int hours;
  final String startWeekday;
  final String endWeekday;

  String get humanBreakdown {
    final parts = <String>[];
    if (years > 0) parts.add('$years thn');
    if (months > 0) parts.add('$months bln');
    if (days > 0 || parts.isEmpty) parts.add('$days hari');
    return parts.join(', ');
  }
}

class DateGapCalculator {
  static const List<String> _weekdays = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _monthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _monthsFull = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

  static String weekdayName(DateTime d) => _weekdays[d.weekday - 1];

  static String formatShort(DateTime d) =>
      '${d.day} ${_monthsShort[d.month - 1]} ${d.year}';

  static String formatFull(DateTime d) =>
      '${weekdayName(d)}, ${d.day} ${_monthsFull[d.month - 1]} ${d.year}';

  static DateTime shiftDate(DateTime base, int deltaDays) {
    final utc = dateOnly(base).add(Duration(days: deltaDays));
    return DateTime(utc.year, utc.month, utc.day);
  }

  static DateGapResult computeGap(DateTime rawStart, DateTime rawEnd) {
    final a = dateOnly(rawStart);
    final b = dateOnly(rawEnd);
    final signedDays = b.difference(a).inDays;
    final totalDays = signedDays.abs();

    final start = signedDays >= 0 ? a : b;
    final end = signedDays >= 0 ? b : a;

    // Exact calendar years, months, days breakdown
    var years = end.year - start.year;
    var months = end.month - start.month;
    var days = end.day - start.day;
    if (days < 0) {
      months -= 1;
      final prevMonthEnd = DateTime.utc(end.year, end.month, 0);
      days += prevMonthEnd.day;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }

    // Count weekdays (Mon-Fri) between start (exclusive) and end (inclusive)
    var workdays = 0;
    if (totalDays > 0) {
      final fullWeeks = totalDays ~/ 7;
      workdays = fullWeeks * 5;
      final rem = totalDays % 7;
      for (var i = 1; i <= rem; i++) {
        final wd = start.add(Duration(days: fullWeeks * 7 + i)).weekday;
        if (wd >= DateTime.monday && wd <= DateTime.friday) {
          workdays += 1;
        }
      }
    }

    return DateGapResult(
      signedDays: signedDays,
      totalDays: totalDays,
      years: years,
      months: months,
      days: days,
      weeks: totalDays ~/ 7,
      remainingDays: totalDays % 7,
      workdays: workdays,
      hours: totalDays * 24,
      startWeekday: weekdayName(a),
      endWeekday: weekdayName(b),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({
    super.key,
    this.initialCurrencyMode = false,
    this.initialMode,
  });

  final bool initialCurrencyMode;
  final CalculatorMode? initialMode;

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  late CalculatorMode _currentMode = widget.initialMode ??
      (widget.initialCurrencyMode ? CalculatorMode.curs : CalculatorMode.math);

  String get _title {
    switch (_currentMode) {
      case CalculatorMode.math:
        return 'Kalkulator';
      case CalculatorMode.curs:
        return 'Kurs Mata Uang';
      case CalculatorMode.date:
        return 'Kalkulator Tanggal';
    }
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    return Scaffold(
      body: AuroraMeshBackground(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Fib.f21, Fib.f13, Fib.f21, Fib.f8),
                child: Row(
                  children: [
                    NeumorphicButton(
                      borderRadius: 14,
                      minHeight: 42,
                      padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f8),
                      onTap: () => Navigator.pop(context),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.arrow_back_rounded, size: 18, color: AppColors.textOf(context)),
                        ],
                      ),
                    ),
                    const SizedBox(width: Fib.f13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _title,
                            style: AppTypography.heading(context, size: 20, weight: FontWeight.w800),
                          ),
                          Text(
                            'Tahan = lalu geser: Math • Curs • Tanggal',
                            style: AppTypography.body(context, size: 11, color: muted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(Fib.f21, Fib.f8, Fib.f21, Fib.f13),
                  child: AestheticCalculator(
                    initialCurrencyMode: widget.initialCurrencyMode,
                    initialMode: widget.initialMode,
                    fullScreen: true,
                    onModeChanged: (m) {
                      if (mounted && m != _currentMode) {
                        setState(() => _currentMode = m);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AestheticCalculator extends StatefulWidget {
  const AestheticCalculator({
    super.key,
    this.initialCurrencyMode = false,
    this.initialMode,
    this.fullScreen = false,
    this.onModeChanged,
  });

  final bool initialCurrencyMode;
  final CalculatorMode? initialMode;
  final bool fullScreen;
  final ValueChanged<CalculatorMode>? onModeChanged;

  @override
  State<AestheticCalculator> createState() => _AestheticCalculatorState();
}

class _AestheticCalculatorState extends State<AestheticCalculator>
    with SingleTickerProviderStateMixin {
  final CurrencyService _currencyService = CurrencyService();

  late CalculatorMode _mode = widget.initialMode ??
      (widget.initialCurrencyMode ? CalculatorMode.curs : CalculatorMode.math);
  bool _scientific = false;
  String _expression = '';
  String _result = '0';

  // Liquid hold-switcher animation state (continuous index 0.0 .. 2.0)
  bool _showHoldSwitchPopup = false;
  bool _isDraggingLiquid = false;
  double _liquidPos = 0.0;
  double _liquidVelocityStretch = 0.0;
  double _longPressStartPos = 0.0;
  late final AnimationController _liquidAnimCtrl;
  Animation<double>? _liquidTween;

  // Currency state
  String _fromCurrency = 'USD';
  String _toCurrency = 'IDR';
  CurrencyRatesSnapshot _rates = const CurrencyRatesSnapshot(
    base: 'USD',
    rates: {'USD': 1.0, 'IDR': 16250.0},
    updatedLabel: 'Memuat kurs...',
    isLive: false,
  );
  bool _loadingRates = false;

  // Date calculator state
  bool _dateShiftSubMode = false; // false = Selisih Hari, true = Tambah/Kurang Hari
  late DateTime _startDate = DateGapCalculator.shiftDate(DateTime.now(), 0);
  late DateTime _endDate = DateGapCalculator.shiftDate(DateTime.now(), 7);
  bool _dateShiftAdd = true;
  String _dayDeltaInput = '7';

  final List<String> _history = [];

  @override
  void initState() {
    super.initState();
    _liquidPos = _mode.index.toDouble();
    _liquidAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..addListener(() {
        final anim = _liquidTween;
        if (anim != null && mounted) {
          setState(() {
            _liquidPos = anim.value.clamp(0.0, 2.0);
            _liquidVelocityStretch = math.sin(_liquidAnimCtrl.value * math.pi) * 0.14;
          });
        }
      });
    _initCurrencyState();
  }

  @override
  void dispose() {
    _liquidAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _initCurrencyState() async {
    final pair = await _currencyService.getLastPair();
    final cached = await _currencyService.loadCachedOrFallback();
    if (!mounted) return;
    setState(() {
      _fromCurrency = pair.from;
      _toCurrency = pair.to;
      _rates = cached;
      if (_mode != CalculatorMode.math) _scientific = false;
    });
    _refreshRates();
  }

  Future<void> _refreshRates() async {
    if (_loadingRates) return;
    setState(() => _loadingRates = true);
    final live = await _currencyService.fetchLiveRates();
    if (!mounted) return;
    setState(() {
      _rates = live;
      _loadingRates = false;
    });
  }

  void _animateLiquidTo(CalculatorMode target) {
    final end = target.index.toDouble();
    _liquidTween = Tween<double>(begin: _liquidPos, end: end).animate(
      CurvedAnimation(parent: _liquidAnimCtrl, curve: Curves.easeOutBack),
    );
    _liquidAnimCtrl.forward(from: 0.0);
  }

  Future<void> _setMode(CalculatorMode next, {bool closePopup = false}) async {
    final changed = next != _mode;
    if (changed) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _mode = next;
      if (next != CalculatorMode.math) _scientific = false;
      if (closePopup) _showHoldSwitchPopup = false;
      _isDraggingLiquid = false;
      _liquidVelocityStretch = 0.0;
    });
    _animateLiquidTo(next);
    widget.onModeChanged?.call(next);
    if (next == CalculatorMode.curs && !_rates.isLive) {
      await _refreshRates();
    }
  }

  void _openHoldSwitcher() {
    HapticFeedback.heavyImpact();
    _liquidAnimCtrl.stop();
    setState(() {
      _showHoldSwitchPopup = true;
      _isDraggingLiquid = false;
      _liquidPos = _mode.index.toDouble();
      _longPressStartPos = _liquidPos;
      _liquidVelocityStretch = 0.0;
    });
  }

  void _updateLiquidDrag(double normalizedDelta) {
    final next = (_liquidPos + normalizedDelta).clamp(0.0, 2.0);
    final nearestIdx = next.round().clamp(0, 2);
    final frac = (next - next.floor()).clamp(0.0, 1.0);
    if (nearestIdx != _mode.index) {
      HapticFeedback.selectionClick();
      final switched = CalculatorMode.values[nearestIdx];
      _mode = switched;
      if (switched != CalculatorMode.math) _scientific = false;
      widget.onModeChanged?.call(switched);
    }
    setState(() {
      _isDraggingLiquid = true;
      _liquidPos = next;
      _liquidVelocityStretch = math.sin(frac * math.pi) * 0.24;
    });
  }

  void _finishLiquidDrag({bool closePopup = false}) {
    final nearest = CalculatorMode.values[_liquidPos.round().clamp(0, 2)];
    _setMode(nearest, closePopup: closePopup);
  }

  void _append(String token) {
    setState(() {
      if (_showHoldSwitchPopup) _showHoldSwitchPopup = false;
      if (_mode == CalculatorMode.date && _dateShiftSubMode) {
        if (RegExp(r'^[0-9]+$').hasMatch(token)) {
          final next = (_dayDeltaInput == '0' ? token : '$_dayDeltaInput$token');
          if (next.length <= 5) _dayDeltaInput = next;
        }
        return;
      }
      _expression += token;
      _tryLiveEvaluate();
    });
  }

  void _clear() {
    setState(() {
      _showHoldSwitchPopup = false;
      if (_mode == CalculatorMode.date && _dateShiftSubMode) {
        _dayDeltaInput = '0';
        return;
      }
      _expression = '';
      _result = '0';
    });
  }

  void _backspace() {
    setState(() {
      _showHoldSwitchPopup = false;
      if (_mode == CalculatorMode.date && _dateShiftSubMode) {
        _dayDeltaInput = _dayDeltaInput.length <= 1
            ? '0'
            : _dayDeltaInput.substring(0, _dayDeltaInput.length - 1);
        return;
      }
      if (_expression.isEmpty) return;
      _expression = _expression.substring(0, _expression.length - 1);
      _tryLiveEvaluate();
    });
  }

  double get _numericSourceValue {
    if (_expression.isEmpty) return 0.0;
    try {
      final v = MathEvaluator.evaluate(_expression);
      return (v.isNaN || v.isInfinite) ? 0.0 : v;
    } catch (_) {
      return double.tryParse(_result) ?? 0.0;
    }
  }

  String _convertedDisplayString() {
    final rate = _rates.rateFor(_fromCurrency, _toCurrency);
    if (rate == null) return '—';
    final amount = _numericSourceValue * rate;
    final info = CurrencyService.supportedCurrencies.firstWhere(
      (c) => c.code == _toCurrency,
      orElse: () => CurrencyInfo(code: _toCurrency, name: _toCurrency, symbol: _toCurrency),
    );
    return '${info.symbol} ${CurrencyService.formatCurrencyValue(amount, _toCurrency)}';
  }

  void _commit() {
    if (_mode == CalculatorMode.date) {
      setState(() => _showHoldSwitchPopup = false);
      if (_dateShiftSubMode) {
        final days = int.tryParse(_dayDeltaInput) ?? 0;
        final shifted = DateGapCalculator.shiftDate(_startDate, _dateShiftAdd ? days : -days);
        setState(() {
          _history.insert(0, '${DateGapCalculator.formatShort(_startDate)} ${_dateShiftAdd ? '+' : '−'} $days hr = ${DateGapCalculator.formatShort(shifted)}');
          if (_history.length > 6) _history.removeLast();
        });
      }
      return;
    }
    if (_expression.isEmpty) return;
    try {
      final val = MathEvaluator.evaluate(_expression);
      final formatted = MathEvaluator.formatResult(val);
      setState(() {
        _showHoldSwitchPopup = false;
        if (_mode == CalculatorMode.curs) {
          _result = formatted;
          _history.insert(0, '$formatted $_fromCurrency = ${_convertedDisplayString()}');
        } else {
          _history.insert(0, '$_expression = $formatted');
          _result = formatted;
          _expression = formatted == 'Error' ? '' : formatted;
        }
        if (_history.length > 6) _history.removeLast();
      });
    } catch (_) {
      setState(() => _result = 'Error');
    }
  }

  void _tryLiveEvaluate() {
    if (_expression.isEmpty) {
      _result = '0';
      return;
    }
    try {
      final val = MathEvaluator.evaluate(_expression);
      _result = MathEvaluator.formatResult(val);
    } catch (_) {
      // Incomplete expression while typing
    }
  }

  Future<void> _swapCurrencies() async {
    final nextFrom = _toCurrency;
    final nextTo = _fromCurrency;
    setState(() {
      _fromCurrency = nextFrom;
      _toCurrency = nextTo;
    });
    await _currencyService.saveLastPair(from: nextFrom, to: nextTo);
  }

  Future<void> _pickCurrency({required bool isSource}) async {
    final current = isSource ? _fromCurrency : _toCurrency;
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => ClaySheetFrame(
        title: isSource ? 'Pilih Mata Uang Asal' : 'Pilih Mata Uang Tujuan',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: CurrencyService.supportedCurrencies.map((c) {
            final active = c.code == current;
            return ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: Fib.f8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Fib.f13)),
              tileColor: active ? AppColors.accentSoftOf(ctx) : null,
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: active ? AppColors.primary : AppColors.insetSurfaceOf(ctx),
                child: Text(
                  c.symbol,
                  style: AppTypography.mono(
                    ctx,
                    size: 11,
                    color: active ? Colors.white : AppColors.textOf(ctx),
                  ),
                ),
              ),
              title: Text('${c.code} • ${c.name}', style: AppTypography.heading(ctx, size: 13.5)),
              trailing: active ? const Icon(Icons.check_rounded, color: AppColors.primary) : null,
              onTap: () => Navigator.pop(ctx, c.code),
            );
          }).toList(),
        ),
      ),
    );
    if (selected == null || selected == current) return;
    setState(() {
      if (isSource) {
        _fromCurrency = selected;
      } else {
        _toCurrency = selected;
      }
    });
    await _currencyService.saveLastPair(from: _fromCurrency, to: _toCurrency);
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : _endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: DateTime(2150),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  Widget _buildModeChipRow(BuildContext context, Color muted) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (_mode != CalculatorMode.math) {
                        _mode = CalculatorMode.math;
                        _animateLiquidTo(CalculatorMode.math);
                        widget.onModeChanged?.call(CalculatorMode.math);
                      } else {
                        _scientific = !_scientific;
                      }
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: Fib.f8, vertical: Fib.f5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Fib.f13),
                      gradient: _mode == CalculatorMode.math && _scientific
                          ? AppColors.accentGradient
                          : null,
                      color: _mode == CalculatorMode.math && _scientific
                          ? null
                          : (_mode == CalculatorMode.math
                              ? AppColors.accentSoftOf(context)
                              : AppColors.insetSurfaceOf(context)),
                    ),
                    child: Text(
                      _mode == CalculatorMode.math && _scientific ? 'Ilmiah' : 'Math',
                      style: AppTypography.mono(
                        context,
                        size: 10.5,
                        color: _mode == CalculatorMode.math && _scientific
                            ? Colors.white
                            : AppColors.accentInkOf(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => _setMode(CalculatorMode.curs),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: Fib.f8, vertical: Fib.f5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Fib.f13),
                      gradient: _mode == CalculatorMode.curs ? AppColors.accentGradient : null,
                      color: _mode == CalculatorMode.curs
                          ? null
                          : AppColors.insetSurfaceOf(context),
                    ),
                    child: Text(
                      _mode == CalculatorMode.curs ? '$_fromCurrency>$_toCurrency' : 'Curs',
                      style: AppTypography.mono(
                        context,
                        size: 10.5,
                        color: _mode == CalculatorMode.curs
                            ? Colors.white
                            : AppColors.accentInkOf(context),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onTap: () => _setMode(CalculatorMode.date),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: Fib.f8, vertical: Fib.f5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(Fib.f13),
                      gradient: _mode == CalculatorMode.date ? AppColors.accentGradient : null,
                      color: _mode == CalculatorMode.date
                          ? null
                          : AppColors.insetSurfaceOf(context),
                    ),
                    child: Text(
                      'Tanggal',
                      style: AppTypography.mono(
                        context,
                        size: 10.5,
                        color: _mode == CalculatorMode.date
                            ? Colors.white
                            : AppColors.accentInkOf(context),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_history.isNotEmpty)
          Flexible(
            child: Padding(
              padding: const EdgeInsets.only(left: Fib.f8),
              child: Text(
                _history.first,
                style: AppTypography.mono(context, size: 9.5, color: muted),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDateCard(BuildContext context, Color muted) {
    final gap = DateGapCalculator.computeGap(_startDate, _endDate);
    final deltaDays = int.tryParse(_dayDeltaInput) ?? 0;
    final shifted = DateGapCalculator.shiftDate(_startDate, _dateShiftAdd ? deltaDays : -deltaDays);
    final headline = gap.signedDays == 0
        ? 'Hari yang sama!'
        : gap.signedDays > 0
            ? '${gap.totalDays} hari lagi'
            : '${gap.totalDays} hari lalu';

    return ClayCard(
      padding: const EdgeInsets.all(Fib.f13),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildModeChipRow(context, muted),
            const SizedBox(height: Fib.f13),
            // Sub-mode switcher: Selisih Hari vs Tambah/Kurang
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: AppColors.insetSurfaceOf(context),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _dateShiftSubMode = false),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: !_dateShiftSubMode ? AppColors.accentGradient : null,
                        ),
                        child: Text(
                          'Selisih Hari',
                          textAlign: TextAlign.center,
                          style: AppTypography.body(
                            context,
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: !_dateShiftSubMode ? Colors.white : muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _dateShiftSubMode = true),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          gradient: _dateShiftSubMode ? AppColors.accentGradient : null,
                        ),
                        child: Text(
                          'Tambah / Kurang',
                          textAlign: TextAlign.center,
                          style: AppTypography.body(
                            context,
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: _dateShiftSubMode ? Colors.white : muted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Fib.f13),

            if (!_dateShiftSubMode) ...[
              Row(
                children: [
                  Expanded(
                    child: _DatePickTile(
                      label: 'TANGGAL AWAL',
                      date: _startDate,
                      onTap: () => _pickDate(isStart: true),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Tukar tanggal',
                    icon: Icon(Icons.swap_horiz_rounded, color: AppColors.accentOf(context)),
                    onPressed: () {
                      setState(() {
                        final tmp = _startDate;
                        _startDate = _endDate;
                        _endDate = tmp;
                      });
                    },
                  ),
                  Expanded(
                    child: _DatePickTile(
                      label: 'TANGGAL AKHIR',
                      date: _endDate,
                      onTap: () => _pickDate(isStart: false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Fib.f8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: Text('Hari Ini', style: AppTypography.body(context, size: 10.5)),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => _startDate = DateGapCalculator.shiftDate(DateTime.now(), 0)),
                  ),
                  for (final add in const [7, 30, 100])
                    ActionChip(
                      label: Text('+$add hr', style: AppTypography.body(context, size: 10.5)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _endDate = DateGapCalculator.shiftDate(_startDate, add)),
                    ),
                ],
              ),
              const SizedBox(height: Fib.f13),
              Container(
                padding: const EdgeInsets.all(Fib.f13),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: AppColors.accentSoftOf(context),
                ),
                child: Column(
                  children: [
                    Text(
                      headline,
                      style: AppTypography.heading(context, size: 28, color: AppColors.accentInkOf(context)),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      gap.humanBreakdown,
                      style: AppTypography.mono(context, size: 11.5, color: AppColors.accentInkOf(context)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Fib.f13),
              Row(
                children: [
                  Expanded(child: _StatPill(label: 'MINGGU', value: '${gap.weeks} mg ${gap.remainingDays} hr')),
                  const SizedBox(width: 8),
                  Expanded(child: _StatPill(label: 'HARI KERJA', value: '${gap.workdays} hari')),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _StatPill(label: 'TOTAL JAM', value: '${gap.hours} jam')),
                  const SizedBox(width: 8),
                  Expanded(child: _StatPill(label: 'HARI', value: '${gap.startWeekday} → ${gap.endWeekday}')),
                ],
              ),
            ] else ...[
              _DatePickTile(
                label: 'TANGGAL DASAR',
                date: _startDate,
                onTap: () => _pickDate(isStart: true),
              ),
              const SizedBox(height: Fib.f8),
              Row(
                children: [
                  ChoiceChip(
                    selected: _dateShiftAdd,
                    label: const Text('+ Tambah'),
                    onSelected: (_) => setState(() => _dateShiftAdd = true),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    selected: !_dateShiftAdd,
                    label: const Text('− Kurang'),
                    onSelected: (_) => setState(() => _dateShiftAdd = false),
                  ),
                  const Spacer(),
                  Text(
                    '$_dayDeltaInput hari',
                    style: AppTypography.heading(context, size: 18, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final n in const ['7', '30', '90', '100', '365'])
                    ActionChip(
                      label: Text('$n hr', style: AppTypography.body(context, size: 10.5)),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => setState(() => _dayDeltaInput = n),
                    ),
                ],
              ),
              const SizedBox(height: Fib.f8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: AppColors.accentSoftOf(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${_dateShiftAdd ? '+' : '−'} $deltaDays hari dari ${DateGapCalculator.formatShort(_startDate)}',
                      style: AppTypography.mono(context, size: 10, color: muted),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        DateGapCalculator.formatFull(shifted),
                        style: AppTypography.heading(context, size: 22, color: AppColors.accentInkOf(context)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEqualsButton(double keyMinHeight) {
    final btn = NeumorphicButton(
      isPrimary: true,
      minHeight: keyMinHeight,
      borderRadius: Fib.f21,
      accentGlow: AppColors.primary,
      onTap: _commit,
      child: Text(
        '=',
        style: AppTypography.heading(context, size: 19, color: Colors.white),
      ),
    );
    return GestureDetector(
      onLongPressStart: (_) => _openHoldSwitcher(),
      onLongPressMoveUpdate: (details) {
        final mapped = (_longPressStartPos + details.offsetFromOrigin.dx / 86.0).clamp(0.0, 2.0);
        final delta = mapped - _liquidPos;
        if (delta.abs() > 0.001) {
          _updateLiquidDrag(delta);
        }
      },
      onLongPressEnd: (_) {
        if (_isDraggingLiquid) {
          _finishLiquidDrag(closePopup: false);
        }
      },
      child: btn,
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    final rate = _rates.rateFor(_fromCurrency, _toCurrency);

    Widget buildBody(double keyMinHeight) {
      final isDateGapOnly = _mode == CalculatorMode.date && !_dateShiftSubMode;

      final Widget topCard = _mode == CalculatorMode.date
          ? _buildDateCard(context, muted)
          : ClayCard(
              padding: const EdgeInsets.all(Fib.f21),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildModeChipRow(context, muted),
                  if (_mode == CalculatorMode.curs) ...[
                    const SizedBox(height: Fib.f13),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: Fib.f8, vertical: Fib.f8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: AppColors.insetSurfaceOf(context),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _pickCurrency(isSource: true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f5),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: AppColors.surfaceOf(context),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_fromCurrency, style: AppTypography.heading(context, size: 13)),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.expand_more_rounded, size: 14),
                                ],
                              ),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.swap_horiz_rounded, size: 18, color: AppColors.accentOf(context)),
                            onPressed: _swapCurrencies,
                          ),
                          GestureDetector(
                            onTap: () => _pickCurrency(isSource: false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: Fib.f5),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: AppColors.surfaceOf(context),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_toCurrency, style: AppTypography.heading(context, size: 13)),
                                  const SizedBox(width: 2),
                                  const Icon(Icons.expand_more_rounded, size: 14),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: _refreshRates,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_loadingRates)
                                  const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(strokeWidth: 1.8),
                                  )
                                else
                                  Icon(
                                    Icons.refresh_rounded,
                                    size: 14,
                                    color: _rates.isLive ? AppColors.emerald : muted,
                                  ),
                                const SizedBox(width: 4),
                                Text(
                                  _rates.updatedLabel,
                                  style: AppTypography.mono(
                                    context,
                                    size: 9.5,
                                    color: _rates.isLive ? AppColors.emerald : muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (rate != null) ...[
                      const SizedBox(height: Fib.f5),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '1 $_fromCurrency = ${CurrencyService.formatCurrencyValue(rate, _toCurrency)} $_toCurrency',
                          style: AppTypography.mono(context, size: 10.5, color: muted),
                        ),
                      ),
                    ],
                  ],
                  if (widget.fullScreen) const Spacer() else const SizedBox(height: Fib.f13),
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      _expression.isEmpty
                          ? (_mode == CalculatorMode.curs ? '0 $_fromCurrency' : '0')
                          : (_mode == CalculatorMode.curs
                              ? '$_expression $_fromCurrency  (= $_result)'
                              : _expression),
                      textAlign: TextAlign.right,
                      style: AppTypography.mono(
                        context,
                        size: widget.fullScreen ? 17 : 15,
                        color: muted,
                      ),
                      maxLines: widget.fullScreen ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: Fib.f5),
                  SizedBox(
                    width: double.infinity,
                    child: FittedBox(
                      alignment: Alignment.centerRight,
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _mode == CalculatorMode.curs ? _convertedDisplayString() : _result,
                        style: AppTypography.heading(
                          context,
                          size: widget.fullScreen ? 46 : 36,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );

      final keypadRows = _mode == CalculatorMode.date
          ? [
              ['7', '8', '9', '⌫'],
              ['4', '5', '6', 'C'],
              ['1', '2', '3', '00'],
              ['0', '='],
            ]
          : [
              ['C', '⌫', '%', '÷'],
              ['7', '8', '9', '×'],
              ['4', '5', '6', '−'],
              ['1', '2', '3', '+'],
              ['00', '0', '.', '='],
            ];

      return Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: widget.fullScreen ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (widget.fullScreen) Expanded(child: topCard) else topCard,
              const SizedBox(height: Fib.f13),

              if (_scientific && _mode == CalculatorMode.math) ...[
                Row(
                  children: [
                    for (final fn in ['sin(', 'cos(', 'tan(', 'sqrt(', '^'])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: NeumorphicButton(
                            borderRadius: Fib.f13,
                            padding: const EdgeInsets.symmetric(vertical: Fib.f8),
                            onTap: () => _append(fn),
                            child: Text(
                              fn.replaceAll('(', ''),
                              style: AppTypography.mono(
                                context,
                                size: 12,
                                color: AppColors.accentInkOf(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Fib.f8),
                Row(
                  children: [
                    for (final fn in ['(', ')', 'pi', 'log(', 'ln('])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: NeumorphicButton(
                            borderRadius: Fib.f13,
                            padding: const EdgeInsets.symmetric(vertical: Fib.f8),
                            onTap: () => _append(fn),
                            child: Text(
                              fn.replaceAll('(', ''),
                              style: AppTypography.mono(context, size: 12, color: AppColors.violet),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Fib.f8),
              ],

              if (isDateGapOnly)
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: ClayCard(
                        padding: const EdgeInsets.symmetric(horizontal: Fib.f13, vertical: 14),
                        borderRadius: Fib.f21,
                        child: Row(
                          children: [
                            Icon(Icons.swipe_rounded, size: 18, color: muted),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Tahan = lalu geser untuk ganti Math / Curs / Tanggal',
                                style: AppTypography.body(context, size: 11, color: muted),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: _buildEqualsButton(keyMinHeight)),
                  ],
                )
              else
                ...keypadRows.map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: Fib.f8),
                    child: Row(
                      children: row.map((keyLabel) {
                        final isEquals = keyLabel == '=';
                        final isOp = ['÷', '×', '−', '+', '%'].contains(keyLabel);
                        final isClear = keyLabel == 'C' || keyLabel == '⌫';

                        Color? textColor;
                        Color? glow;
                        if (isEquals) {
                          textColor = Colors.white;
                          glow = AppColors.primary;
                        } else if (isOp) {
                          textColor = AppColors.accentOf(context);
                        } else if (isClear) {
                          textColor = AppColors.rose;
                        }

                        final widgetBtn = isEquals
                            ? _buildEqualsButton(keyMinHeight)
                            : NeumorphicButton(
                                minHeight: keyMinHeight,
                                borderRadius: Fib.f21,
                                accentGlow: glow,
                                onTap: () {
                                  if (keyLabel == 'C') {
                                    _clear();
                                  } else if (keyLabel == '⌫') {
                                    _backspace();
                                  } else {
                                    _append(keyLabel);
                                  }
                                },
                                child: Text(
                                  keyLabel,
                                  style: AppTypography.heading(context, size: 19, color: textColor),
                                ),
                              );

                        return Expanded(
                          flex: (_mode == CalculatorMode.date && row.length == 2 && keyLabel == '0')
                              ? 3
                              : 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: widgetBtn,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
            ],
          ),

          // Liquid 3-mode sliding popup when `=` is held
          if (_showHoldSwitchPopup)
            Positioned(
              left: 4,
              right: 4,
              bottom: keyMinHeight + Fib.f21,
              child: _LiquidModeSwitcher(
                liquidPos: _liquidPos,
                stretchFactor: _liquidVelocityStretch,
                onSelect: (mode) => _setMode(mode, closePopup: false),
                onDragUpdate: _updateLiquidDrag,
                onDragEnd: () => _finishLiquidDrag(closePopup: false),
                onClose: () => setState(() => _showHoldSwitchPopup = false),
              ),
            ),
        ],
      );
    }

    if (!widget.fullScreen) {
      return buildBody(ThumbRule.comfortable);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final minH = constraints.maxHeight >= 660 ? 64.0 : 52.0;
        return SizedBox(
          height: constraints.maxHeight,
          child: buildBody(minH),
        );
      },
    );
  }
}

class _LiquidModeSwitcher extends StatelessWidget {
  const _LiquidModeSwitcher({
    required this.liquidPos,
    required this.stretchFactor,
    required this.onSelect,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.onClose,
  });

  final double liquidPos; // 0.0 .. 2.0
  final double stretchFactor; // 0.0 .. 0.24
  final ValueChanged<CalculatorMode> onSelect;
  final ValueChanged<double> onDragUpdate;
  final VoidCallback onDragEnd;
  final VoidCallback onClose;

  static const _items = [
    (mode: CalculatorMode.math, label: 'Math', icon: Icons.calculate_rounded),
    (mode: CalculatorMode.curs, label: 'Curs', icon: Icons.currency_exchange_rounded),
    (mode: CalculatorMode.date, label: 'Tanggal', icon: Icons.calendar_month_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = AppColors.mutedOf(context);

    return ClayCard(
      accented: true,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      borderRadius: 22,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const SizedBox(width: 6),
              Text(
                'GESER MODE KALKULATOR',
                style: AppTypography.mono(context, size: 9, color: muted),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onClose,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(Icons.close_rounded, size: 16, color: muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              const pad = 4.0;
              const trackHeight = 46.0;
              final innerWidth = constraints.maxWidth - pad * 2;
              final slotW = innerWidth / 3.0;
              final pillExtraW = slotW * stretchFactor;
              final pillW = (slotW + pillExtraW).clamp(slotW, innerWidth);
              final centerX = pad + (liquidPos + 0.5) * slotW;
              final pillLeft = (centerX - pillW / 2.0).clamp(pad, constraints.maxWidth - pad - pillW);
              final pillHeight = (trackHeight - pad * 2) * (1.0 - stretchFactor * 0.28);
              final pillTop = (trackHeight - pillHeight) / 2.0;

              return GestureDetector(
                onHorizontalDragUpdate: (d) {
                  if (slotW > 0) onDragUpdate(d.delta.dx / slotW);
                },
                onHorizontalDragEnd: (_) => onDragEnd(),
                child: Container(
                  height: trackHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(trackHeight / 2),
                    color: AppColors.insetSurfaceOf(context),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.08)
                          : AppColors.lightShadowTint.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Glossy liquid sliding `isActive` indicator
                      Positioned(
                        left: pillLeft,
                        top: pillTop,
                        width: pillW,
                        height: pillHeight,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(pillHeight / 2),
                            gradient: AppColors.accentGradient,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.36),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                              margin: const EdgeInsets.fromLTRB(10, 3, 10, 0),
                              height: 6,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.white.withValues(alpha: 0.38),
                                    Colors.white.withValues(alpha: 0.04),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // 3 interactive labels with smooth active color blending
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: pad),
                          child: Row(
                            children: [
                              for (var i = 0; i < _items.length; i++)
                                Expanded(
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => onSelect(_items[i].mode),
                                    child: Builder(
                                      builder: (context) {
                                        final proximity = (1.0 - (liquidPos - i).abs()).clamp(0.0, 1.0);
                                        final fg = Color.lerp(
                                          AppColors.textOf(context),
                                          Colors.white,
                                          proximity,
                                        );
                                        return Center(
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(_items[i].icon, size: 15, color: fg),
                                              const SizedBox(width: 4),
                                              Text(
                                                _items[i].label,
                                                style: AppTypography.heading(
                                                  context,
                                                  size: 12,
                                                  color: fg,
                                                  weight: proximity > 0.5 ? FontWeight.w800 : FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DatePickTile extends StatelessWidget {
  const _DatePickTile({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: AppColors.insetSurfaceOf(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppTypography.mono(context, size: 8.5, color: muted)),
            const SizedBox(height: 2),
            Text(
              DateGapCalculator.formatShort(date),
              style: AppTypography.heading(context, size: 13.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              DateGapCalculator.weekdayName(date),
              style: AppTypography.body(context, size: 10.5, color: AppColors.accentInkOf(context)),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.mutedOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: AppColors.insetSurfaceOf(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.mono(context, size: 8.5, color: muted)),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTypography.body(context, size: 11.5, weight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
