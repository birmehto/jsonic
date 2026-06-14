import 'package:flutter/material.dart';

class TableView extends StatelessWidget {
  const TableView({super.key, required this.data, required this.fontSize});
  final dynamic data;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    if (data is! List || data.isEmpty) {
      final cs = Theme.of(context).colorScheme;
      if (data is! List) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.table_chart_outlined,
                size: 48,
                color: cs.onSurfaceVariant.withValues(alpha: 0.3),
              ),
              const SizedBox(height: 12),
              Text(
                'Table view requires a JSON array of objects',
                style: TextStyle(color: cs.onSurfaceVariant),
              ),
            ],
          ),
        );
      }
      return const Center(child: Text('No objects in array'));
    }

    final rows = data as List;
    if (rows.isEmpty) return const Center(child: Text('No objects in array'));

    final first = rows.first;
    final keys = first is Map ? first.keys.toList() : <String>[];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: DataTable(
          columns: keys
              .map(
                (k) => DataColumn(
                  label: Text(
                    k.toString(),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: fontSize,
                    ),
                  ),
                ),
              )
              .toList(),
          rows: rows.map((row) {
            if (row is! Map) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(row.toString(), style: TextStyle(fontSize: fontSize)),
                  ),
                ],
              );
            }
            return DataRow(
              cells: keys
                  .map(
                    (k) => DataCell(
                      Text(
                        row[k]?.toString() ?? '',
                        style: TextStyle(fontSize: fontSize),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
            );
          }).toList(),
        ),
      ),
    );
  }
}
