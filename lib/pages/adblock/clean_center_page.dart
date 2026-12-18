import 'package:PiliPlus/adblock/adblock.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:PiliPlus/pages/setting/models/model.dart';
import 'package:PiliPlus/utils/storage_key.dart';
import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class CleanCenterPage extends StatefulWidget {
  const CleanCenterPage({super.key});

  @override
  State<CleanCenterPage> createState() => _CleanCenterPageState();
}

class _CleanCenterPageState extends State<CleanCenterPage> {
  Widget _section(ThemeData theme, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
    child: Text(
      text,
      style: theme.textTheme.labelLarge?.copyWith(
        color: theme.colorScheme.primary,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _statCard(ThemeData theme) => ValueListenableBuilder<List<String>>(
    valueListenable: AdBlock.logs,
    builder: (context, logs, _) {
      final cs = theme.colorScheme;
      return Container(
        margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${logs.length}',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '最近命中记录',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                '净化日志保留最近 80 条，记录过滤的卡片类型和空降来源；真机排查漏网广告时直接截图即可。',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: cs.onPrimaryContainer,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = <Widget>[
      _statCard(theme),
      SwitchModel(
        title: '净化模式',
        subtitle: '总开关：关闭后下列过滤全部暂停',
        leading: const Icon(Icons.auto_awesome_outlined),
        setKey: SettingBoxKey.adBlockEnable,
        defaultVal: true,
      ).widget,
      _section(theme, '推荐流'),
      SwitchModel(
        title: '推荐流广告卡片',
        subtitle: 'ad_av / ad_web_s / ad_info 非空 / cm_v2',
        leading: const Icon(Icons.block_outlined),
        setKey: SettingBoxKey.adBlockRecommend,
        defaultVal: true,
      ).widget,
      SwitchModel(
        title: '活动大图与推广卡片',
        subtitle: 'card_type 为 cm / cm_v2 等推广卡片',
        leading: const Icon(Icons.crop_landscape_outlined),
        setKey: SettingBoxKey.adBlockRecommendExtra,
        defaultVal: true,
      ).widget,
      _section(theme, '相关推荐与搜索'),
      SwitchModel(
        title: '相关推荐「创作推广」',
        subtitle: 'web 接口 ad_info；gRPC relate_card_type 4/5/6/7/11',
        leading: const Icon(Icons.video_library_outlined),
        setKey: SettingBoxKey.adBlockRelated,
        defaultVal: true,
      ).widget,
      SwitchModel(
        title: '搜索结果推广条目',
        subtitle: '视频 / 用户 / 番剧结果里的推广条目',
        leading: const Icon(Icons.search_outlined),
        setKey: SettingBoxKey.adBlockSearch,
        defaultVal: true,
      ).widget,
      _section(theme, '动态与评论'),
      NormalModel(
        title: '带货动态与评论屏蔽',
        subtitle: '沿用 PiliPlus 上游已有开关（动态设置 / 评论设置）',
        leading: const Icon(Icons.dynamic_feed_outlined),
        getTrailing: (_) => const Icon(Icons.chevron_right),
        onTap: (_, _) => Get.toNamed('/setting'),
      ).widget,
      _section(theme, '视频内跳过'),
      NormalModel(
        title: '空降助手',
        getSubtitle: () => '当前节点：${Pref.blockServer}',
        leading: const Icon(Icons.fast_forward_outlined),
        getTrailing: (_) => const Icon(Icons.chevron_right),
        onTap: (_, _) => Get.toNamed('/sponsorBlock'),
      ).widget,
      SwitchModel(
        title: '无标注时用弹幕兜底',
        subtitle: '空降助手没有片段、超时或关闭时，扫弹幕关键词找空降点',
        leading: const Icon(Icons.subtitles_outlined),
        setKey: SettingBoxKey.adBlockDmFallback,
        defaultVal: true,
        onChanged: (_) => AdBlock.resetDanmaku(),
      ).widget,
      NormalModel(
        title: '弹幕兜底设置',
        subtitle: '阈值、扫描范围与关键词，在空降助手页底部',
        leading: const Icon(Icons.tune),
        getTrailing: (_) => const Icon(Icons.chevron_right),
        onTap: (_, _) => Get.toNamed('/sponsorBlock'),
      ).widget,
      _section(theme, '日志'),
      NormalModel(
        title: '净化日志',
        subtitle: '看最近过滤了哪些类型、哪一层跳过',
        leading: const Icon(Icons.receipt_long_outlined),
        getTrailing: (_) => const Icon(Icons.chevron_right),
        onTap: (_, _) => Get.toNamed('/adBlockLog'),
      ).widget,
    ];
    return SimpleScaffold(
      appBar: AppBar(title: const Text('净化中心')),
      body: CustomScrollView(
        slivers: [
          ViewSliverSafeArea.bottom(
            left: true,
            right: true,
            minBottom: 24,
            sliver: SliverList.builder(
              itemCount: items.length,
              itemBuilder: (context, index) => items[index],
            ),
          ),
        ],
      ),
    );
  }
}
