import 'package:PiliPlus/adblock/adblock.dart';
import 'package:PiliPlus/common/widgets/scaffold/simple_scaffold.dart';
import 'package:PiliPlus/common/widgets/view_sliver_safe_area.dart';
import 'package:material_ui/material_ui.dart';

class CleanLogPage extends StatefulWidget {
  const CleanLogPage({super.key});

  @override
  State<CleanLogPage> createState() => _CleanLogPageState();
}

class _CleanLogPageState extends State<CleanLogPage> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: const Text('净化日志'),
        actions: [
          TextButton(
            onPressed: () {
              AdBlock.clearLogs();
              setState(() {});
            },
            child: const Text('清空'),
          ),
        ],
      ),
      body: ValueListenableBuilder<List<String>>(
        valueListenable: AdBlock.logs,
        builder: (context, logs, _) {
          if (logs.isEmpty) {
            return const Center(
              child: Text(
                '暂无记录，刷新首页或播放视频后再来看',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }
          final items = logs.toList();
          return CustomScrollView(
            slivers: [
              ViewSliverSafeArea.bottom(
                left: true,
                right: true,
                sliver: SliverList.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: theme.colorScheme.outline.withValues(alpha: 0.12),
                  ),
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    child: Text(
                      items[index],
                      style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
