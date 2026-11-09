import 'package:flutter/material.dart';
import 'user_files.dart';
import 'videos.dart';
import 'widgets/study_flow_filter.dart';

/// Aulas: separa a playlist de vídeos (YouTube) dos arquivos de aula
/// (PDF, TXT e Markdown) em duas abas independentes e montadas sob demanda.
class Lessons extends StatefulWidget {
  const Lessons({super.key});
  @override
  State<Lessons> createState() => _LessonsState();
}

class _LessonsState extends State<Lessons> {
  int _selected = 0;
  final _visited = <int>{0};

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: 0,
                      icon: Icon(Icons.playlist_play_rounded),
                      label: Text('Playlist de vídeos'),
                    ),
                    ButtonSegment(
                      value: 1,
                      icon: Icon(Icons.folder_open_outlined),
                      label: Text('Arquivos de aula'),
                    ),
                  ],
                  selected: {_selected},
                  onSelectionChanged: (v) => setState(() {
                    _selected = v.first;
                    _visited.add(_selected);
                  }),
                ),
              ),
              if (_selected == 0) ...[
                const SizedBox(width: 10),
                const Expanded(child: StudyFlowFilter(compact: true)),
              ],
            ],
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _selected,
            children: [
              TickerMode(
                enabled: _selected == 0,
                child: const Videos(showFilter: false),
              ),
              _visited.contains(1)
                  ? TickerMode(
                      enabled: _selected == 1,
                      child: const UserFiles(),
                    )
                  : const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );
  }
}
