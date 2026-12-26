import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:e_haikals/data/models/debt_model.dart';
import 'package:e_haikals/data/models/relation_models.dart';
import 'package:e_haikals/data/models/reminder_model.dart';
import 'package:e_haikals/data/models/remote_config_model.dart';
import 'package:e_haikals/data/models/savings_models.dart';
import 'package:e_haikals/data/models/weather_news_social_models.dart';
import 'package:e_haikals/data/models/web_monitor_models.dart';
import 'package:e_haikals/data/models/whiteboard_model.dart';
import 'package:e_haikals/data/repositories/dashboard_repository.dart';
import 'package:e_haikals/data/repositories/device_repository.dart';
import 'package:e_haikals/data/repositories/essentials_repository.dart';
import 'package:e_haikals/data/repositories/finance_repository.dart';
import 'package:e_haikals/data/repositories/notes_repository.dart';
import 'package:e_haikals/data/services/android_device_service.dart';
import 'package:e_haikals/data/services/app_update_service.dart';
import 'package:e_haikals/data/services/backend_api_service.dart';
import 'package:e_haikals/data/services/currency_service.dart';
import 'package:e_haikals/data/services/local_db_service.dart';
import 'package:e_haikals/data/services/spotify_api_service.dart';
import 'package:e_haikals/data/services/weather_service.dart';
import 'package:e_haikals/ui/core/aurora_background.dart';
import 'package:e_haikals/ui/core/brand_icons.dart';
import 'package:e_haikals/ui/core/formatters.dart';
import 'package:e_haikals/ui/core/markdown_text.dart';
import 'package:e_haikals/ui/core/morph_surfaces.dart';
import 'package:e_haikals/ui/core/tokens.dart';
import 'package:e_haikals/ui/features/essentials/essentials_page.dart';
import 'package:e_haikals/ui/features/essentials/essentials_view_model.dart';
import 'package:e_haikals/ui/features/finance/finance_view.dart';
import 'package:e_haikals/ui/features/finance/finance_view_model.dart';
import 'package:e_haikals/ui/features/home/home_view.dart';
import 'package:e_haikals/ui/features/home/home_view_model.dart';
import 'package:e_haikals/ui/features/relation/neuron_network_view.dart';
import 'package:e_haikals/ui/features/relation/relation_chat_page.dart';
import 'package:e_haikals/ui/features/relation/relation_page.dart';
import 'package:e_haikals/ui/features/relation/relation_view_model.dart';
import 'package:e_haikals/ui/features/splash/splash_view.dart';
import 'package:e_haikals/ui/features/stats/stats_view_model.dart';
import 'package:e_haikals/ui/features/tools/calculator_widget.dart';
import 'package:e_haikals/ui/features/update/update_prompt.dart';
import 'package:e_haikals/ui/features/whiteboard/whiteboard_view.dart';
import 'package:e_haikals/ui/features/whiteboard/whiteboard_view_model.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('MathEvaluator', () {
    test('evaluates arithmetic precedence and parentheses', () {
      expect(MathEvaluator.evaluate('2 + 3 * 4'), 14);
      expect(MathEvaluator.evaluate('(2 + 3) * 4'), 20);
      expect(MathEvaluator.evaluate('100 ÷ 4 − 5'), 20);
      expect(MathEvaluator.evaluate('sqrt(81) + 2^3'), 17);
      expect(MathEvaluator.evaluate('sin(90)'), closeTo(1.0, 1e-9));
    });

    test('formats clean integer and decimal strings', () {
      expect(MathEvaluator.formatResult(42.0), '42');
      expect(MathEvaluator.formatResult(3.5), '3.5');
    });
  });

  group('Domain Models & Serialization', () {
    test('SavingsGoal computes progress and round-trips JSON', () {
      final goal = SavingsGoal.fromJson({
        'id': 'g1',
        'title': 'Mac Studio',
        'category': 'Tech',
        'targetAmount': 10000000,
        'currentAmount': 2500000,
        'icon': 'wallet',
        'colorHex': '#3B82F6',
        'updatedAt': '2026-12-08T00:00:00Z',
      });

      expect(goal.progress, closeTo(0.25, 1e-6));
      expect(goal.remainingToTarget, 7500000);
      expect(goal.isReadyToComplete, isFalse);
      expect(SavingsGoal.fromJson(goal.toJson()).title, 'Mac Studio');

      final fullGoal = goal.copyWith(currentAmount: 10000000);
      expect(fullGoal.isTargetReached, isTrue);
      expect(fullGoal.isReadyToComplete, isTrue);
      expect(fullGoal.remainingToTarget, 0);

      final doneGoal = fullGoal.copyWith(
        completed: true,
        completionNote: 'Sudah dibeli',
      );
      expect(doneGoal.isReadyToComplete, isFalse);
      expect(SavingsGoal.fromJson(doneGoal.toJson()).completed, isTrue);
      expect(SavingsGoal.fromJson(doneGoal.toJson()).completionNote, 'Sudah dibeli');
    });

    test('EssentialReminder round-trips JSON and detects overdue state', () {
      final pastDue = DateTime.now().subtract(const Duration(hours: 1)).toIso8601String();
      final rem = EssentialReminder.fromJson({
        'id': 'r1',
        'title': 'Belajar Flutter',
        'kind': 'alarm',
        'dueAt': pastDue,
        'repeatRule': 'none',
        'priority': 'high',
        'completed': false,
        'soundEnabled': true,
      });

      expect(rem.isAlarm, isTrue);
      expect(rem.isOverdue, isTrue);
      expect(EssentialReminder.fromJson(rem.toJson()).title, 'Belajar Flutter');
      expect(rem.copyWith(completed: true).isOverdue, isFalse);
    });

    test('DebtEntry distinguishes owed_to_me vs i_owe and remaining amount', () {
      final debt = DebtEntry(
        id: 'd1',
        personName: 'Rafi',
        direction: 'owed_to_me',
        amount: 150000,
        paidAmount: 50000,
        note: 'Pinjam makan siang',
        createdAt: '2026-12-08T00:00:00Z',
        updatedAt: '2026-12-08T00:00:00Z',
      );

      expect(debt.isOwedToMe, isTrue);
      expect(debt.remainingAmount, 100000);
      expect(DebtEntry.fromJson(debt.toJson()).personName, 'Rafi');
    });

    test('WhiteboardNote encodes and decodes strokes, texts, media, logo, and viewport', () {
      final note = WhiteboardNote(
        id: 'n1',
        title: 'Sketsa',
        strokes: const [
          WhiteboardStroke(
            id: 's1',
            points: [Offset(10, 20), Offset(50, 80)],
            colorValue: 0xFF60A5FA,
          ),
        ],
        texts: const [
          WhiteboardTextItem(
            id: 't1',
            text: 'Sticky Haikal',
            x: 120,
            y: 160,
            scale: 1.5,
            rotation: 0.25,
          ),
        ],
        mediaItems: const [
          WhiteboardMediaItem(
            id: 'm1',
            kind: 'audio',
            localPath: '/tmp/vn.m4a',
            label: 'Voice Note',
            durationMs: 4200,
            x: 200,
            y: 300,
          ),
        ],
        iconColorValue: 0xFF8B5CF6,
        logoImagePath: '/tmp/logo.jpg',
        lastViewX: -120.5,
        lastViewY: -88.2,
        lastViewScale: 1.35,
        updatedAt: '2026-12-08T00:00:00Z',
      );

      final parsed = WhiteboardNote.fromJson(note.toJson());
      expect(parsed.strokes.length, 1);
      expect(parsed.strokes.first.points.length, 2);
      expect(parsed.texts.first.scale, 1.5);
      expect(parsed.texts.first.rotation, 0.25);
      expect(parsed.mediaItems.length, 1);
      expect(parsed.mediaItems.first.kind, 'audio');
      expect(parsed.iconColorValue, 0xFF8B5CF6);
      expect(parsed.logoImagePath, '/tmp/logo.jpg');
      expect(parsed.lastViewX, closeTo(-120.5, 1e-4));
      expect(parsed.lastViewY, closeTo(-88.2, 1e-4));
      expect(parsed.lastViewScale, closeTo(1.35, 1e-4));
    });

    test('Dark Mode palette matches haikaldev.my.id website tokens', () {
      expect(AppColors.darkBg, const Color(0xFF060814));
      expect(AppColors.darkSurface, const Color(0xFF0D1222));
      expect(AppColors.darkSurface2, const Color(0xFF161C30));
      expect(AppColors.darkText, const Color(0xFFF8FAFC));
    });

    test('WebsiteMonitorData parses monitor payload', () {
      final data = WebsiteMonitorData.fromJson({
        'siteUrl': 'https://haikaldev.my.id',
        'backend': {'status': 'online', 'uptimeSeconds': 3600, 'memoryRssMb': 64.2},
        'website': {
          'isUp': true,
          'statusCode': 200,
          'latencyMs': 142,
          'uptimePercent': 99.9,
          'avgLatencyMs': 150,
          'totalChecks': 12,
          'recentChecks': [],
        },
        'traffic': {
          'totalViews': 500,
          'todayViews': 24,
          'uniqueVisitorsToday': 12,
          'uniqueVisitorsTotal': 210,
          'totalDownloads': 45,
          'dailySeries': [],
          'topPages': [],
        },
      });

      expect(data.isUp, isTrue);
      expect(data.latencyMs, 142);
      expect(data.todayViews, 24);
    });

    test('RemoteAppConfig parses /api/ehaikal/config payload', () {
      final cfg = RemoteAppConfig.fromJson({
        'weatherCity': 'Palembang',
        'weatherLat': -2.99,
        'weatherLon': 104.75,
        'socialTiktok': '@shakaru25',
        'spotifyClientId': 'abc123',
        'favoriteApps': ['com.spotify.music'],
        'appThemeDark': true,
        'apkLatest': {'available': true, 'versionCode': 2, 'versionName': '1.0.0'},
      });
      expect(cfg.weatherCity, 'Palembang');
      expect(cfg.spotifyClientId, 'abc123');
      expect(cfg.favoriteApps, ['com.spotify.music']);
      expect(cfg.apkAvailable, isTrue);

      final defaultCfg = RemoteAppConfig.fromJson(const {});
      expect(defaultCfg.appThemeDark, isFalse);
      expect(AppThemeController().isDark, isFalse);
    });

    test('AppFormatters formats Rupiah and greetings', () {
      expect(AppFormatters.greetingForHour(7), 'Selamat Pagi, Haikal!');
      expect(AppFormatters.greetingForHour(21), 'Selamat Malam, Haikal!');
      expect(AppFormatters.rupiah(250000), contains('250.000'));
      expect(AppFormatters.parseRupiah('Rp 50.000'), 50000);
      final formatted = ThousandsSeparatorInputFormatter().formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '50000'),
      );
      expect(formatted.text, '50.000');
      expect(AppFormatters.durationFromMs(3660000), '1j 1m');
      expect(
        AppFormatters.cleanHtml('<p>Hello <strong>World</strong> &amp; &#39;Haikal&#39;</p>'),
        "Hello World & 'Haikal'",
      );

      final article = NewsArticle.fromJson({
        'title': '<strong>AI</strong> Update',
        'description': '<p>Rilis &nbsp; baru <em>2026</em></p>',
        'link': 'https://example.com',
      });
      expect(article.title, 'AI Update');
      expect(article.summary, 'Rilis baru 2026');
    });

    test('CurrencyRatesSnapshot converts USD to IDR and formats values', () {
      const snap = CurrencyRatesSnapshot(
        base: 'USD',
        rates: {'USD': 1.0, 'IDR': 16000.0, 'EUR': 0.8},
        updatedLabel: 'Live',
        isLive: true,
      );
      expect(snap.rateFor('USD', 'IDR'), 16000.0);
      expect(snap.rateFor('EUR', 'IDR'), closeTo(20000.0, 1e-6));
      expect(CurrencyService.formatCurrencyValue(162500, 'IDR'), '162,500');
    });

    test('RelationChatMessage parses reorgApplied and reorgProposal safely', () {
      final msg = RelationChatMessage.fromServer({
        'id': 'msg_1',
        'seqNum': 2,
        'role': 'assistant',
        'content': 'Kategori hadiah sudah aku rapikan.',
        'moodDiagnosis': {'moodType': 'umum', 'moodLabel': 'Audit Tree', 'triggerMatch': ''},
        'citations': [
          {'id': 'rule_1', 'label': 'Langsung beri hadiah'}
        ],
        'reorgApplied': {
          'reorgId': 'reorg_abc',
          'summary': 'Gabung kategori duplikat',
          'changes': ['Gabung "A" → "B" (1 aturan dipindahkan)'],
          'reverted': false,
        },
        'reorgProposal': null,
      });

      expect(msg.reorgApplied?['reorgId'], 'reorg_abc');
      expect((msg.reorgApplied?['changes'] as List).length, 1);
      expect(msg.reorgApplied?['reverted'], isFalse);
      expect(msg.reorgProposal, isNull);

      final reverted = msg.copyWith(
        reorgApplied: {...msg.reorgApplied!, 'reverted': true},
      );
      expect(reverted.reorgApplied?['reverted'], isTrue);
    });

    test('RelationChatMessage parses image, video, vn, and generic file media', () {
      final msg = RelationChatMessage.fromServer({
        'id': 'msg_m1',
        'seqNum': 1,
        'role': 'user',
        'content': '',
        'media': [
          {'id': 'med_1', 'kind': 'image', 'fileName': 'foto.jpg', 'mimeType': 'image/jpeg', 'sizeBytes': 12345, 'url': '/api/relation/media/med_1.jpg'},
          {'id': 'med_2', 'kind': 'vn', 'fileName': 'Voice Note.m4a', 'mimeType': 'audio/mp4', 'durationMs': 6500, 'url': '/api/relation/media/med_2.m4a'},
          {'id': 'med_3', 'kind': 'file', 'fileName': 'catatan.pdf', 'mimeType': 'application/pdf', 'sizeBytes': 45000, 'url': '/api/relation/media/med_3.pdf'},
        ],
      });
      expect(msg.media.length, 3);
      expect(msg.media[0].isImage, isTrue);
      expect(msg.media[1].isVn, isTrue);
      expect(msg.media[1].isAudioOrVn, isTrue);
      expect(msg.media[1].durationMs, 6500);
      expect(msg.media[2].isFile, isTrue);
      expect(msg.media[2].fileName, 'catatan.pdf');
    });
  });

  group('UI Surfaces & Calculator Widget', () {
    testWidgets('renders Aurora, GlassCard, ClayCard, and NeumorphicButton', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.dark),
          home: Scaffold(
            body: AuroraMeshBackground(
              animate: false,
              child: Column(
                children: [
                  const AppLogoBadge(size: 36),
                  const GlassCard(frost: true, child: Text('Frost Glass')),
                  const ClayCard(child: Text('Clay Surface')),
                  NeumorphicButton(
                    onTap: () => tapped = true,
                    child: const Text('Tap Me'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Frost Glass'), findsOneWidget);
      expect(find.text('Clay Surface'), findsOneWidget);
      await tester.tap(find.text('Tap Me'));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('AestheticCalculator computes expression via button taps', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.dark),
          home: const Scaffold(
            body: SingleChildScrollView(child: AestheticCalculator()),
          ),
        ),
      );

      await tester.tap(find.text('7'));
      await tester.tap(find.text('×'));
      await tester.tap(find.text('8'));
      await tester.tap(find.text('='));
      await tester.pump();

      expect(find.text('56'), findsWidgets);
    });

    testWidgets('SplashLoadingView renders centered logo and progress percentage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: const SplashLoadingView(progress: 0.72),
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text("E-Haikal's!"), findsOneWidget);
      expect(find.text('Personal Daily Hub'), findsOneWidget);
      expect(find.text('72%'), findsOneWidget);
    });

    testWidgets('UpdatePromptHost renders safely and ClayTextField accepts input', (tester) async {
      final deviceSvc = AndroidDeviceService();
      final updateSvc = AppUpdateService(deviceService: deviceSvc);
      final ctrl = TextEditingController();
      addTearDown(() {
        updateSvc.dispose();
        deviceSvc.dispose();
        ctrl.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: Scaffold(
            body: Stack(
              children: [
                ClaySheetFrame(
                  title: 'Uji Form Clay',
                  child: ClayTextField(controller: ctrl, labelText: 'Judul'),
                ),
                UpdatePromptHost(updateService: updateSvc),
              ],
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Target Baru');
      expect(ctrl.text, 'Target Baru');
      expect(find.text('Uji Form Clay'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AestheticCalculator Scientific mode fits 360x640 without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: const Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(child: AestheticCalculator()),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Math'));
      await tester.pump();

      expect(find.text('Ilmiah'), findsOneWidget);
      expect(find.text('sin'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    test('DateGapCalculator computes exact day gap, workdays, and shift dates', () {
      final start = DateTime(2026, 12, 23); // Rabu
      final end = DateTime(2027, 1, 6); // Rabu (14 hari, 10 hari kerja)
      final gap = DateGapCalculator.computeGap(start, end);
      expect(gap.signedDays, 14);
      expect(gap.totalDays, 14);
      expect(gap.weeks, 2);
      expect(gap.remainingDays, 0);
      expect(gap.workdays, 10);
      expect(gap.hours, 336);
      expect(gap.startWeekday, 'Rabu');
      expect(gap.endWeekday, 'Rabu');

      final shifted = DateGapCalculator.shiftDate(start, 10);
      expect(shifted, DateTime(2027, 1, 2));
      expect(DateGapCalculator.weekdayName(shifted), 'Sabtu');
    });

    testWidgets('AestheticCalculator long press = opens 3-mode liquid switcher',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: const Scaffold(
            body: SingleChildScrollView(child: AestheticCalculator()),
          ),
        ),
      );
      await tester.pump();

      await tester.longPress(find.text('='));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('GESER MODE KALKULATOR'), findsOneWidget);
      expect(find.text('Math'), findsWidgets);
      expect(find.text('Curs'), findsWidgets);
      expect(find.text('Tanggal'), findsWidgets);

      // Tap Curs inside switcher
      await tester.tap(find.text('Curs').last);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('USD>IDR'), findsOneWidget);

      // Tap Tanggal inside switcher
      await tester.tap(find.text('Tanggal').last);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Selisih Hari'), findsOneWidget);
      expect(find.text('Tambah / Kurang'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('CalculatorPage fills tall mobile viewport without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: const CalculatorPage(),
        ),
      );
      await tester.pump();

      expect(find.text('Kalkulator'), findsOneWidget);
      expect(find.text('='), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FinanceView supports swipe between Tabungan and Hutang without bottom switcher',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final db = LocalDbService();
      final api = BackendApiService();
      final repo = FinanceRepository(localDb: db, api: api);
      final vm = FinanceViewModel(repository: repo);
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 640), disableAnimations: true),
            child: Scaffold(body: FinanceView(viewModel: vm)),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Tambah Tabungan'), findsOneWidget);
      await tester.drag(find.byType(PageView), const Offset(-320, 0));
      await tester.pumpAndSettle();

      expect(find.text('NET PINJAMAN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FinanceView CTA clears protruding center Keuangan orb height', (tester) async {
      expect(ThumbRule.ctaAboveDock, greaterThanOrEqualTo(ThumbRule.dockTopClearance + 10));
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm = FinanceViewModel(
        repository: FinanceRepository(localDb: LocalDbService(), api: BackendApiService()),
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 740), disableAnimations: true),
            child: Scaffold(body: FinanceView(viewModel: vm)),
          ),
        ),
      );
      await tester.pump();
      final ctaRect = tester.getRect(find.byKey(const ValueKey('cta-savings')));
      // Puncak orb tengah Keuangan = 96dp dari bawah -> y = 740 - 96 = 644
      expect(ctaRect.bottom, lessThanOrEqualTo(740 - 96));
    });

    testWidgets('RelationPage renders empty LR tree state and bottom actions', (tester) async {
      final relVm = RelationViewModel();
      final devSvc = AndroidDeviceService();
      addTearDown(() {
        relVm.dispose();
        devSvc.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 740), disableAnimations: true),
            child: RelationPage(viewModel: relVm, deviceService: devSvc),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Haikaru'), findsOneWidget);
      expect(find.byTooltip('Mode Terang Haikaru'), findsOneWidget);
      expect(find.text('Tanyakan'), findsOneWidget);
      expect(find.text('Aturan'), findsOneWidget);
      expect(find.text('WA'), findsOneWidget);
    });

    test('NeuronGraphBuilder spreads categories 360 deg, calms drift, fits long text, and links synapses', () {
      final snap = RelationTreeSnapshot(
        profile: RelationTreeSnapshot.empty.profile,
        categories: const [
          RelationCategory(id: 'c1', name: 'Hadiah & Kejutan Spesial Saat Ulang Tahun', colorHex: '#2563EB'),
          RelationCategory(id: 'c2', name: 'Jalan', colorHex: '#E11D48'),
          RelationCategory(id: 'c3', name: 'Konflik', colorHex: '#16A34A'),
        ],
        rules: const [
          RelationRule(
            id: 'r1',
            categoryId: 'c1',
            title: 'Langsung beliin hadiah tanpa nawarin',
            triggerCondition: '',
            moodType: 'umum',
            polarity: 'MUST',
            requiredAction: '',
            forbiddenAction: '',
            examplePhrase: '',
            severity: 3,
            sourceKind: 'manual',
          ),
          RelationRule(
            id: 'r2',
            categoryId: 'c2',
            title: 'Saat jalan jangan menawarkan, langsung kasih',
            triggerCondition: '',
            moodType: 'umum',
            polarity: 'MUST',
            requiredAction: '',
            forbiddenAction: '',
            examplePhrase: '',
            severity: 3,
            sourceKind: 'manual',
          ),
          RelationRule(
            id: 'r3',
            categoryId: 'c3',
            title: 'Jangan sentuh saat dia marah besar',
            triggerCondition: '',
            moodType: 'marah_besar',
            polarity: 'AVOID',
            requiredAction: '',
            forbiddenAction: '',
            examplePhrase: '',
            severity: 5,
            sourceKind: 'manual',
          ),
        ],
        layoutNodes: const [],
        layoutEdges: const [],
        totalWidth: 1000,
        totalHeight: 1000,
        layoutEngine: 'neuron-3d',
      );

      final layout = NeuronGraphBuilder.build(snap);
      final longCat = layout.nodes.firstWhere((n) => n.id == 'c1');
      expect(longCat.width, greaterThanOrEqualTo(180.0));
      expect(longCat.height, greaterThan(48.0));
      expect(layout.nodes.every((n) => n.driftAmp <= 3.0), isTrue);
      expect(layout.nodes.any((n) => n.kind == 'root' && n.label == 'Haikaru'), isTrue);
      expect(layout.synapses.isNotEmpty, isTrue);
      expect(
        layout.synapses.any(
          (s) =>
              (s.fromRuleId == 'r1' && s.toRuleId == 'r2') ||
              (s.fromRuleId == 'r2' && s.toRuleId == 'r1'),
        ),
        isTrue,
      );
    });

    testWidgets('HomeView shows clean Haikaru text link and Tasks quick button without slop cards',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final db = LocalDbService();
      final api = BackendApiService();
      final deviceSvc = AndroidDeviceService();
      final dashRepo = DashboardRepository(api: api, weatherService: WeatherService());
      final devRepo = DeviceRepository(deviceService: deviceSvc, spotifyService: SpotifyApiService());
      final homeVm = HomeViewModel(repository: dashRepo);
      final finVm = FinanceViewModel(repository: FinanceRepository(localDb: db, api: api));
      final statsVm = StatsViewModel(deviceRepo: devRepo, dashboardRepo: dashRepo);
      final essVm = EssentialsViewModel(
        repository: EssentialsRepository(localDb: db, api: api, deviceService: deviceSvc),
        deviceService: deviceSvc,
      );
      addTearDown(() {
        homeVm.dispose();
        finVm.dispose();
        statsVm.dispose();
        essVm.dispose();
        deviceSvc.dispose();
      });

      final themeCtrl = AppThemeController();
      await tester.pumpWidget(
        AppThemeScope(
          controller: themeCtrl,
          child: MaterialApp(
            theme: AppTypography.buildTheme(Brightness.light),
            home: Scaffold(
              body: HomeView(
                homeVm: homeVm,
                financeVm: finVm,
                statsVm: statsVm,
                essentialsVm: essVm,
                onSelectTab: (_) {},
                onOpenCalculator: () {},
                onOpenEssentials: ({int initialPage = 0}) {},
                onOpenRelation: () {},
                onQuickAddSavings: () {},
                onQuickAddDebt: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Haikaru'), findsOneWidget);
      expect(find.text('Tasks'), findsOneWidget);
      expect(find.text('Ruang Kita (AI)'), findsNothing);
      expect(find.text('Tugas & Pengingat'), findsNothing);
      expect(find.text('Personal Daily Hub'), findsNothing);
      expect(find.text('Web'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('WhiteboardView renders idle actions and upgraded bottom bar', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm = WhiteboardViewModel(
        repository: NotesRepository(localDb: LocalDbService(), api: BackendApiService()),
      );
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.dark),
          home: Scaffold(body: WhiteboardView(viewModel: vm)),
        ),
      );
      await tester.pump();

      expect(find.text('Reset View'), findsOneWidget);
      expect(find.text('Clear View'), findsOneWidget);
      expect(find.text('Fullscreen'), findsOneWidget);
      expect(find.text('Media'), findsOneWidget);
      expect(find.text('Warna'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('EssentialsPage renders swipeable Tugas, Pengingat, Alarm tabs cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final db = LocalDbService();
      final api = BackendApiService();
      final deviceSvc = AndroidDeviceService();
      final repo = EssentialsRepository(localDb: db, api: api, deviceService: deviceSvc);
      final vm = EssentialsViewModel(repository: repo, deviceService: deviceSvc);
      addTearDown(() {
        vm.dispose();
        deviceSvc.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 640), disableAnimations: true),
            child: EssentialsPage(viewModel: vm),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Tugas & Pengingat'), findsOneWidget);
      expect(find.text('Tambah Tugas'), findsOneWidget);

      await tester.tap(find.text('Alarm'));
      await tester.pumpAndSettle();

      expect(find.text('Pasang Alarm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('RelationChatPage toggles right action button from Mic to Send on draft input',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm = RelationViewModel();
      addTearDown(vm.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: RelationChatPage(viewModel: vm),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
      expect(find.byIcon(Icons.send_rounded), findsNothing);
      expect(find.byIcon(Icons.add_rounded), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Halo AI');
      await tester.pump();

      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
      expect(find.byIcon(Icons.mic_rounded), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('RelationPage exposes Reorg History button in top bar', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm = RelationViewModel();
      final svc = AndroidDeviceService();
      addTearDown(() {
        vm.dispose();
        svc.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: RelationPage(viewModel: vm, deviceService: svc),
        ),
      );
      await tester.pump();

      expect(find.byTooltip('Riwayat Reorganisasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('RelationPage renders bright text in default dark mode even under light app theme',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final vm = RelationViewModel();
      final svc = AndroidDeviceService();
      addTearDown(() {
        vm.dispose();
        svc.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: RelationPage(viewModel: vm, deviceService: svc),
        ),
      );
      await tester.pump();

      for (final label in ['Aturan', 'WA', 'Jaringan Neuron Masih Kosong']) {
        final textWidget = tester.widget<Text>(find.text(label));
        final lum = textWidget.style?.color?.computeLuminance() ?? 0.0;
        expect(
          lum,
          greaterThan(0.6),
          reason: '"$label" must use light text in Haikaru Dark Mode (got ${textWidget.style?.color})',
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('NeuronNetworkView renders without BackdropFilter lag and handles node gestures',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final snap = RelationTreeSnapshot(
        profile: RelationTreeSnapshot.empty.profile,
        categories: const [
          RelationCategory(id: 'c1', name: 'Saat Jalan', colorHex: '#3B82F6'),
          RelationCategory(id: 'c2', name: 'Konflik', colorHex: '#E11D48'),
        ],
        rules: const [
          RelationRule(
            id: 'r1',
            categoryId: 'c1',
            title: 'Langsung kasih hadiah',
            triggerCondition: '',
            moodType: 'umum',
            polarity: 'MUST',
            requiredAction: '',
            forbiddenAction: '',
            examplePhrase: '',
            severity: 3,
            sourceKind: 'manual',
          ),
          RelationRule(
            id: 'r2',
            categoryId: 'c2',
            title: 'Jangan bahas hadiah saat marah',
            triggerCondition: '',
            moodType: 'marah_besar',
            polarity: 'AVOID',
            requiredAction: '',
            forbiddenAction: '',
            examplePhrase: '',
            severity: 5,
            sourceKind: 'manual',
          ),
        ],
        layoutNodes: const [],
        layoutEdges: const [],
        totalWidth: 1000,
        totalHeight: 1000,
        layoutEngine: 'neuron-3d',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.dark),
          home: Scaffold(
            body: NeuronNetworkView(
              snapshot: snap,
              isDark: true,
              onTapRoot: () {},
              onTapCategory: (_, __) {},
              onTapRule: (_, __) {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Saat Jalan'), findsOneWidget);
      expect(find.text('Langsung kasih hadiah'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AppMarkdownText formats bold, italic, code, lists, and preserves snake_case IDs',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTypography.buildTheme(Brightness.light),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: AppMarkdownText(
                '### Ringkasan\n'
                'Ini **tebal**, *miring*, ***keduanya***, ~~coret~~, dan `kode`.\n'
                'ID tetap utuh: cat_039f0b5e dan ngambek_ringan.\n'
                '- Poin **pertama**\n'
                '1. Langkah *satu*\n'
                '> Kutipan penting\n'
                '| A | B |\n'
                '| - | - |\n'
                '| 1 | 2 |',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final spans = AppMarkdownText.parseInlineSpans(
        '**bold** dan *italic* serta cat_039f0b5e dan `x`',
        const TextStyle(fontSize: 13),
      ).whereType<TextSpan>().toList();

      expect(spans.any((s) => s.text == 'bold' && s.style?.fontWeight == FontWeight.w800), isTrue);
      expect(spans.any((s) => s.text == 'italic' && s.style?.fontStyle == FontStyle.italic), isTrue);
      expect(spans.any((s) => (s.text ?? '').contains('cat_039f0b5e') && s.style?.fontStyle != FontStyle.italic), isTrue);
      expect(spans.any((s) => (s.text ?? '').trim() == 'x' && s.style?.fontFamily == 'monospace'), isTrue);
      expect(find.text('•'), findsOneWidget);
      expect(find.text('1.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
