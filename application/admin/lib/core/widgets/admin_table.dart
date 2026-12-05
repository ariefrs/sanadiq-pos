import 'package:flutter/material.dart';

/// Kartu tabel admin: Card + scroll horizontal + DataTable.
class AdminTable extends StatelessWidget {
  const AdminTable({super.key, required this.columns, required this.rows});

  final List<DataColumn> columns;
  final List<DataRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 24,
          horizontalMargin: 20,
          columns: columns,
          rows: rows,
        ),
      ),
    );
  }
}