import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/order.dart';
import '../theme/app_colors.dart';

class OrderTimeline extends StatelessWidget {
  final List<OrderStatusUpdate> statusHistory;
  final OrderStatus currentStatus;

  const OrderTimeline({
    super.key,
    required this.statusHistory,
    required this.currentStatus,
  });

  static const _allStatuses = [
    OrderStatus.confirmed,
    OrderStatus.preparing,
    OrderStatus.inTransit,
    OrderStatus.delivered,
  ];

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd/MM/yyyy • HH:mm');

    return Column(
      children: List.generate(_allStatuses.length, (index) {
        final status = _allStatuses[index];
        final update = statusHistory
            .cast<OrderStatusUpdate?>()
            .firstWhere((u) => u!.status == status, orElse: () => null);
        final isCompleted = update != null;
        final isCurrent = status == currentStatus;
        final isLast = index == _allStatuses.length - 1;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isCompleted
                        ? AppColors.primary
                        : AppColors.border,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isCompleted ? Icons.check : Icons.circle_outlined,
                    color: isCompleted ? Colors.white : AppColors.textHint,
                    size: 18,
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 50,
                    color: isCompleted
                        ? AppColors.primary
                        : AppColors.border,
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isCurrent
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isCompleted
                            ? AppColors.textPrimary
                            : AppColors.textHint,
                      ),
                    ),
                    if (update != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        dateFormat.format(update.timestamp),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    if (update?.description != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        update!.description!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                    if (!isCompleted && status == OrderStatus.delivered)
                      const Text(
                        'Em breve',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textHint,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      }),
    );
  }
}
