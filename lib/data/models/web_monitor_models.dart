class UptimePoint {
  const UptimePoint({
    required this.statusCode,
    required this.latencyMs,
    required this.isUp,
    required this.checkedAt,
  });

  final int statusCode;
  final int latencyMs;
  final bool isUp;
  final String checkedAt;

  factory UptimePoint.fromJson(Map<String, dynamic> json) {
    return UptimePoint(
      statusCode: (json['status_code'] as num?)?.toInt() ?? 0,
      latencyMs: (json['latency_ms'] as num?)?.toInt() ?? 0,
      isUp: json['is_up'] == 1 || json['is_up'] == true,
      checkedAt: json['checked_at']?.toString() ?? '',
    );
  }
}

class TrafficDayPoint {
  const TrafficDayPoint({
    required this.day,
    required this.views,
    required this.visitors,
  });

  final String day;
  final int views;
  final int visitors;

  factory TrafficDayPoint.fromJson(Map<String, dynamic> json) {
    return TrafficDayPoint(
      day: json['day']?.toString() ?? '',
      views: (json['views'] as num?)?.toInt() ?? 0,
      visitors: (json['visitors'] as num?)?.toInt() ?? 0,
    );
  }
}

class TopPageItem {
  const TopPageItem({required this.path, required this.views});
  final String path;
  final int views;

  factory TopPageItem.fromJson(Map<String, dynamic> json) {
    return TopPageItem(
      path: json['path']?.toString() ?? '/',
      views: (json['views'] as num?)?.toInt() ?? 0,
    );
  }
}

class WebsiteMonitorData {
  const WebsiteMonitorData({
    required this.siteUrl,
    required this.backendOnline,
    required this.backendUptimeSeconds,
    required this.backendMemoryMb,
    required this.isUp,
    required this.statusCode,
    required this.latencyMs,
    required this.uptimePercent,
    required this.avgLatencyMs,
    required this.totalChecks,
    required this.recentChecks,
    required this.totalViews,
    required this.todayViews,
    required this.uniqueVisitorsToday,
    required this.uniqueVisitorsTotal,
    required this.totalDownloads,
    required this.dailySeries,
    required this.topPages,
  });

  final String siteUrl;
  final bool backendOnline;
  final int backendUptimeSeconds;
  final double backendMemoryMb;
  final bool isUp;
  final int statusCode;
  final int latencyMs;
  final double uptimePercent;
  final int avgLatencyMs;
  final int totalChecks;
  final List<UptimePoint> recentChecks;
  final int totalViews;
  final int todayViews;
  final int uniqueVisitorsToday;
  final int uniqueVisitorsTotal;
  final int totalDownloads;
  final List<TrafficDayPoint> dailySeries;
  final List<TopPageItem> topPages;

  factory WebsiteMonitorData.fromJson(Map<String, dynamic> json) {
    final backend = json['backend'] as Map<String, dynamic>? ?? const {};
    final website = json['website'] as Map<String, dynamic>? ?? const {};
    final traffic = json['traffic'] as Map<String, dynamic>? ?? const {};

    return WebsiteMonitorData(
      siteUrl: json['siteUrl']?.toString() ?? 'https://haikaldev.my.id',
      backendOnline: backend['status'] == 'online',
      backendUptimeSeconds: (backend['uptimeSeconds'] as num?)?.toInt() ?? 0,
      backendMemoryMb: (backend['memoryRssMb'] as num?)?.toDouble() ?? 0.0,
      isUp: website['isUp'] == true,
      statusCode: (website['statusCode'] as num?)?.toInt() ?? 0,
      latencyMs: (website['latencyMs'] as num?)?.toInt() ?? 0,
      uptimePercent: (website['uptimePercent'] as num?)?.toDouble() ?? 100.0,
      avgLatencyMs: (website['avgLatencyMs'] as num?)?.toInt() ?? 0,
      totalChecks: (website['totalChecks'] as num?)?.toInt() ?? 0,
      recentChecks: (website['recentChecks'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(UptimePoint.fromJson)
          .toList(),
      totalViews: (traffic['totalViews'] as num?)?.toInt() ?? 0,
      todayViews: (traffic['todayViews'] as num?)?.toInt() ?? 0,
      uniqueVisitorsToday: (traffic['uniqueVisitorsToday'] as num?)?.toInt() ?? 0,
      uniqueVisitorsTotal: (traffic['uniqueVisitorsTotal'] as num?)?.toInt() ?? 0,
      totalDownloads: (traffic['totalDownloads'] as num?)?.toInt() ?? 0,
      dailySeries: (traffic['dailySeries'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(TrafficDayPoint.fromJson)
          .toList(),
      topPages: (traffic['topPages'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(TopPageItem.fromJson)
          .toList(),
    );
  }
}
