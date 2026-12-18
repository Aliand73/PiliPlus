import 'dart:async';

import 'package:PiliPlus/utils/storage.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';

/// 广告卡片过滤规则、净化日志与弹幕空降解析（本地、自用）
abstract final class AdBlock {
  static Box get _setting => GStorage.setting;

  static const Set<String> _adCardGoto = <String>{
    'ad_av',
    'ad_web_s',
    'ad_web',
    'cm',
    'ad',
  };

  static const Set<String> _adCardTypes = <String>{
    'cm',
    'cm_v2',
    'ad',
    'ad_av',
    'ad_web_s',
    'ad_web',
  };

  static bool get enabled =>
      _setting.get(SettingBoxKey.adBlockEnable, defaultValue: true);

  static bool get filterRecommend =>
      enabled && _setting.get(SettingBoxKey.adBlockRecommend, defaultValue: true);

  static bool get filterRecommendExtra =>
      enabled &&
      _setting.get(SettingBoxKey.adBlockRecommendExtra, defaultValue: true);

  static bool get filterRelated =>
      enabled && _setting.get(SettingBoxKey.adBlockRelated, defaultValue: true);

  static bool get filterSearch =>
      enabled && _setting.get(SettingBoxKey.adBlockSearch, defaultValue: true);

  static bool get filterDynamic =>
      enabled && _setting.get(SettingBoxKey.adBlockDynamic, defaultValue: true);

  static bool get filterReply =>
      enabled && _setting.get(SettingBoxKey.adBlockReply, defaultValue: true);

  static bool get dmFallback =>
      _setting.get(SettingBoxKey.adBlockDmFallback, defaultValue: true);

  static int get dmMinVotes =>
      _setting.get(SettingBoxKey.adBlockDmMinVotes, defaultValue: 2);

  static int get dmRange =>
      _setting.get(SettingBoxKey.adBlockDmRange, defaultValue: 300);

  static bool get dmAuto =>
      _setting.get(SettingBoxKey.adBlockDmAuto, defaultValue: true);

  static const List<String> defaultDmKeywords = [
    '指挥部',
    '航班',
    '工程',
    '空降',
    '坐标',
    '直达',
  ];

  static List<String> get dmKeywords {
    final raw = _setting.get(SettingBoxKey.adBlockDmKeywords, defaultValue: '');
    if (raw is String && raw.trim().isNotEmpty) {
      final list = raw
          .split(RegExp(r'[,，|\s]+'))
          .where((e) => e.trim().isNotEmpty)
          .toList();
      if (list.isNotEmpty) return list;
    }
    return defaultDmKeywords;
  }

  static bool _hasAdInfo(dynamic i) {
    if (i is! Map) return false;
    final adInfo = i['ad_info'];
    if (adInfo == null) return false;
    if (adInfo is Map && adInfo.isEmpty) return false;
    if (adInfo is String && adInfo.isEmpty) return false;
    return true;
  }

  static bool _isAdFlag(dynamic i) {
    if (i is! Map) return false;
    final goto = i['card_goto'] ?? i['goto'];
    if (goto is String && _adCardGoto.contains(goto)) return true;
    final cardType = i['card_type'];
    if (cardType is String && _adCardTypes.contains(cardType)) return true;
    if (i['is_ad'] == true) return true;
    return false;
  }

  /// App 推荐流 /x/v2/feed/index
  static bool filterAppRcmdItem(dynamic i) {
    if (!filterRecommend) return false;
    if (_isAdFlag(i) || _hasAdInfo(i)) {
      final map = i is Map ? i : const <String, dynamic>{};
      log('推荐流', '已过滤 App 卡片 goto=${map['card_goto'] ?? map['goto']} card_type=${map['card_type'] ?? '-'}');
      return true;
    }
    if (filterRecommendExtra &&
        i is Map &&
        i['card_type'] is String &&
        (i['card_type'] as String).contains('cm')) {
      log('推荐流', '已过滤 App 卡片 card_type=${i['card_type']}');
      return true;
    }
    return false;
  }

  /// Web 推荐流 /x/web-interface/index/top/feed/rcmd
  static bool filterWebRcmdItem(dynamic i) {
    if (!filterRecommend) return false;
    if (_hasAdInfo(i)) {
      final map = i is Map ? i : const <String, dynamic>{};
      log('推荐流', '已过滤 Web 卡片 ad_info（goto=${map['goto'] ?? '-'}）');
      return true;
    }
    if (filterRecommendExtra &&
        i is Map &&
        i['card_type'] is String &&
        _adCardTypes.contains(i['card_type'])) {
      log('推荐流', '已过滤 Web 卡片 card_type=${i['card_type']}');
      return true;
    }
    return false;
  }

  /// 相关推荐（web JSON / gRPC 解析后的模型字段均可传入 Map）
  static bool filterRelatedItem(dynamic i) {
    if (!filterRelated) return false;
    if (_hasAdInfo(i)) {
      log('相关推荐', '已过滤 ad_info 推广条目');
      return true;
    }
    if (_isAdFlag(i)) {
      final map = i is Map ? i : const <String, dynamic>{};
      log('相关推荐', '已过滤 ${map['card_goto'] ?? map['goto'] ?? map['card_type'] ?? 'ad'}');
      return true;
    }
    if (i is Map) {
      final relateType = i['relate_card_type'] ?? i['relateCardType'];
      if (relateType is num && const {4, 5, 6, 7, 11}.contains(relateType.toInt())) {
        log('相关推荐', '已过滤 relate_card_type=$relateType（创作推广）');
        return true;
      }
      if (i['cm_stock'] != null) {
        log('相关推荐', '已过滤 cm_stock 商业推广');
        return true;
      }
      final basic = i['basic_info'] ?? i['basicInfo'];
      if (basic is Map && basic['unique_id'] != null) {
        log('相关推荐', '已过滤 unique_id 推广条目');
        return true;
      }
    }
    return false;
  }

  static bool filterSearchItem(dynamic i) {
    if (!filterSearch) return false;
    if (_hasAdInfo(i) || _isAdFlag(i)) {
      log('搜索', '已过滤搜索推广条目');
      return true;
    }
    if (i is Map) {
      final adFlag = i['ad'] ?? i['is_ad'] ?? i['isAd'];
      if (adFlag == true || adFlag == 1) {
        log('搜索', '已过滤搜索推广条目');
        return true;
      }
    }
    return false;
  }

  static bool filterDynamicItem(dynamic i) {
    if (!filterDynamic) return false;
    if (_hasAdInfo(i) || _isAdFlag(i)) {
      log('动态', '已过滤动态广告卡片');
      return true;
    }
    return false;
  }

  static bool filterReplyItem(dynamic i) {
    if (!filterReply) return false;
    if (_hasAdInfo(i)) {
      log('评论', '已过滤评论广告/商业卡');
      return true;
    }
    if (i is Map) {
      final biz = i['biz_type'] ?? i['bizType'];
      if (biz is num && biz > 0 && (i['goods'] != null || i['ad_info'] != null)) {
        log('评论', '已过滤评论商业卡 biz_type=$biz');
        return true;
      }
    }
    return false;
  }

  // ---------- 净化日志 ----------
  static final ValueNotifier<List<String>> logs = ValueNotifier(_readLogs());

  static List<String> _readLogs() {
    try {
      final raw = GStorage.setting.get(SettingBoxKey.adBlockLogs);
      if (raw is List) return raw.map((e) => e.toString()).toList();
    } catch (_) {}
    return <String>[];
  }

  static String _now() {
    final d = DateTime.now();
    String p(int v) => v.toString().padLeft(2, '0');
    return '${p(d.hour)}:${p(d.minute)}:${p(d.second)}';
  }

  static void log(String category, String message) {
    final entry = '[${_now()}] [命中] $category · $message';
    final list = <String>[entry, ...logs.value];
    if (list.length > 80) list.removeRange(80, list.length);
    logs.value = list;
    try {
      GStorage.setting.put(SettingBoxKey.adBlockLogs, list);
    } catch (_) {}
  }

  static int get hitCount => logs.value.length;

  static void clearLogs() {
    logs.value = <String>[];
    try {
      GStorage.setting.put(SettingBoxKey.adBlockLogs, <String>[]);
    } catch (_) {}
  }

  // ---------- 弹幕关键词兜底 ----------
  static final ValueNotifier<DmSuggestion?> dmSuggestion =
      ValueNotifier<DmSuggestion?>(null);

  static final RegExp _badRe = RegExp(r'呼叫|在哪|怎么|什么|吗|呢|[?？]');
  static final RegExp _colonRe = RegExp(r'(\d{1,2})[:：](\d{2})');
  static final RegExp _minSecRe = RegExp(r'(\d{1,2})分(\d{1,2})秒');

  static int? parseDmSeconds(String text) {
    if (_badRe.hasMatch(text)) return null;
    final keywords = dmKeywords;
    final hasKw = keywords.any(text.contains);
    final cm = _colonRe.firstMatch(text);
    if (cm != null) {
      final m = int.parse(cm.group(1)!);
      final s = int.parse(cm.group(2)!);
      if (s < 60 && m <= 30) return m * 60 + s;
    }
    final ms = _minSecRe.firstMatch(text);
    if (ms != null) {
      final m = int.parse(ms.group(1)!);
      final s = int.parse(ms.group(2)!);
      if (s < 60) return m * 60 + s;
    }
    if (!hasKw) return null;
    final esc = keywords.map(RegExp.escape).join('|');
    final dm = RegExp(r'([0-9]{2,4})\s*(?=' + esc + ')').firstMatch(text);
    if (dm != null) {
      final d = dm.group(1)!;
      if (d.length >= 3) {
        final s = int.parse(d.substring(d.length - 2));
        final m = int.parse(d.substring(0, d.length - 2));
        if (s < 60 && m <= 30) return m * 60 + s;
      } else {
        final sec = int.parse(d);
        if (sec <= 120) return sec;
      }
    }
    return null;
  }

  static void scanDanmaku(List<({String text, int progressMs})> elems) {
    final range = dmRange;
    final buckets = <int, List<({int target, String text})>>{};
    for (final e in elems) {
      if (e.text.isEmpty || e.progressMs > range * 1000) continue;
      final sec = parseDmSeconds(e.text);
      if (sec == null || sec <= 15 || sec > range) continue;
      final bucket = (sec / 4).round() * 4;
      (buckets[bucket] ??= <({int target, String text})>[]).add((
        target: sec,
        text: e.text,
      ));
    }
    int? bestTarget;
    var bestVotes = 0;
    String sample = '';
    for (final list in buckets.values) {
      if (list.length > bestVotes) {
        bestVotes = list.length;
        bestTarget = list.first.target;
        sample = list.first.text;
      }
    }
    final minVotes = dmMinVotes;
    if (bestTarget != null && bestVotes >= minVotes) {
      final s = DmSuggestion(seconds: bestTarget, votes: bestVotes, sample: sample);
      if (dmSuggestion.value?.seconds != s.seconds || dmSuggestion.value?.votes != s.votes) {
        dmSuggestion.value = s;
        log('弹幕兜底', '识别到空降点 ${fmtSeconds(s.seconds)}（${s.votes} 条弹幕，如“${s.sample}”）');
      }
    } else {
      if (dmSuggestion.value != null) dmSuggestion.value = null;
    }
  }

  static void resetDanmaku() {
    dmSuggestion.value = null;
  }

  static String fmtSeconds(int sec) {
    final m = sec ~/ 60;
    final s = sec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  // ---------- 空降节点 ----------
  static const List<({String url, String label})> presetNodes = [
    (url: 'https://bsb.rhinelab.top', label: '阿里云 ESA'),
    (url: 'https://bsb.prts.cc', label: '主节点 SG'),
    (url: 'https://bsb.mugendaimewtype.com', label: '主节点 Cloudflare'),
    (url: 'https://120-25-171-215.sslip.io', label: 'CN-GZ'),
    (url: 'https://bili.vps-hz2-ali.wzjer.com', label: 'CN'),
    (url: 'https://bsb.konfan.cn', label: 'CN'),
  ];

  static Future<int?> testNode(String baseUrl) async {
    final sw = Stopwatch()..start();
    try {
      final url = baseUrl.replaceAll(RegExp(r'/+$'), '');
      final res = await Dio().get(
        '$url/api/ready',
        options: Options(
          receiveTimeout: const Duration(seconds: 4),
          sendTimeout: const Duration(seconds: 4),
          validateStatus: (s) => s != null && s < 500,
        ),
      );
      if (res.statusCode == 200) return sw.elapsedMilliseconds;
    } catch (_) {}
    return null;
  }
}

class DmSuggestion {
  const DmSuggestion({
    required this.seconds,
    required this.votes,
    required this.sample,
  });

  final int seconds;
  final int votes;
  final String sample;
}
