import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_format.dart';
import '../../domain/entities/recurring_checklist_entity.dart';
import '../../domain/services/budget_calculator.dart';

/// Modul Rutinitas Gajian (Auto-Checklist Money Routing antar rekening)
/// Tersinkronisasi real-time antara suami dan istri.
class PaydayRoutingSection extends StatelessWidget {
  final List<RoutingGroupSummary> groups;
  final VoidCallback onAddChecklist;
  final ValueChanged<RecurringChecklistEntity> onToggle;
  final ValueChanged<RecurringChecklistEntity> onEdit;
  final ValueChanged<RecurringChecklistEntity> onDelete;

  const PaydayRoutingSection({
    super.key,
    required this.groups,
    required this.onAddChecklist,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Rutinitas Gajian (Money Routing)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Checklist transfer antar rekening awal bulan, sinkron real-time',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: onAddChecklist,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentTerracotta,
                foregroundColor: Colors.white,
                minimumSize: const Size(44, 44),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (groups.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: AppColors.cashlessSurface,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.swap_horiz_rounded,
                    color: AppColors.cashlessText,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Belum Ada Rutinitas Transfer Bulan Ini',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Buat daftar seperti TF BTN ke BCA untuk Internet, IPL + Air, dan Emas Pegadaian.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: onAddChecklist,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Buat Checklist Transfer Pertama'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Column(
            children: groups.map(_buildRouteGroupCard).toList(),
          ),
      ],
    );
  }

  Widget _buildRouteGroupCard(RoutingGroupSummary group) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: group.isAllCompleted ? AppColors.accentGreen : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.routeGroup,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${group.sourceAccount} -> ${group.destinationAccount} • ${group.completedCount}/${group.totalCount} selesai',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: group.isAllCompleted
                      ? AppColors.cashSurface
                      : AppColors.cashlessSurface,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  HomeyFormatters.rupiah(group.totalAmount),
                  style: HomeyFormatters.tabular(
                    TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: group.isAllCompleted
                          ? AppColors.cashText
                          : AppColors.cashlessText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: group.progressRatio,
              minHeight: 6,
              backgroundColor: AppColors.background,
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.accentGreen,
              ),
            ),
          ),
          const SizedBox(height: 10),
          ...group.items.map(_buildChecklistRow),
        ],
      ),
    );
  }

  Widget _buildChecklistRow(RecurringChecklistEntity item) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: item.isCompleted ? AppColors.cashSurface : AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.isCompleted
              ? AppColors.accentGreen.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: InkWell(
        onTap: () => onToggle(item),
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: Checkbox(
                    value: item.isCompleted,
                    activeColor: AppColors.accentGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    onChanged: (_) => onToggle(item),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: item.isCompleted
                              ? AppColors.cashText
                              : AppColors.textPrimary,
                          decoration: item.isCompleted
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      if (item.notes != null && item.notes!.isNotEmpty)
                        Text(
                          item.notes!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  HomeyFormatters.rupiah(item.amount),
                  style: HomeyFormatters.tabular(
                    TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: item.isCompleted
                          ? AppColors.cashText
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  onSelected: (action) {
                    if (action == 'edit') onEdit(item);
                    if (action == 'delete') onDelete(item);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Ubah')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
