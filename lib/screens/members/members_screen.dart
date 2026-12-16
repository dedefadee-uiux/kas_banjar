import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/kas_summaries.dart';
import '../../models/member.dart';
import '../../providers/kas_provider.dart';
import '../../services/formatters.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_controls.dart';
import '../../widgets/list_tiles.dart';
import '../../widgets/state_views.dart';
import 'member_detail_screen.dart';
import 'member_form_screen.dart';

enum _MemberFilter { all, active, inactive }

class MembersScreen extends StatefulWidget {
  const MembersScreen({super.key});

  @override
  State<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends State<MembersScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  _MemberFilter _filter = _MemberFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Member> _applyFilters(List<Member> members) {
    return members.where((m) {
      if (_filter == _MemberFilter.active && !m.isActive) return false;
      if (_filter == _MemberFilter.inactive && m.isActive) return false;
      if (_query.trim().isNotEmpty) {
        return m.name.toLowerCase().contains(_query.trim().toLowerCase());
      }
      return true;
    }).toList();
  }

  String _subtitleForMember(KasProvider provider, Member member) {
    if (!member.isActive) return 'Tidak ada tagihan baru';
    final unpaidCount = provider.unpaidCountForMember(member.id!);
    if (unpaidCount > 0) return '$unpaidCount tagihan belum lunas';
    final currentInv = provider.currentPeriodInvoiceForMember(member.id!);
    if (currentInv != null && currentInv.status == InvoiceStatus.paid) {
      final shortPeriod =
          '${AppFormatters.shortMonthNames[currentInv.invoice.month - 1]} ${currentInv.invoice.year}';
      return 'Iuran $shortPeriod lunas';
    }
    return 'Tidak ada tunggakan';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KasProvider>();
    final allMembers = provider.members;
    final activeCount = allMembers.where((m) => m.isActive).length;
    final filtered = _applyFilters(allMembers);

    return Scaffold(
      body: SafeArea(
        child: provider.isLoading && allMembers.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.screen),
                child: LoadingListSkeleton(itemCount: 6),
              )
            : provider.errorMessage != null && allMembers.isEmpty
                ? ErrorStateView(
                    message: provider.errorMessage!,
                    onRetry: provider.refreshAll,
                  )
                : RefreshIndicator(
                    onRefresh: provider.refreshAll,
                    child: ListView(
                      padding: const EdgeInsets.all(AppSpacing.screen),
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Data Anggota',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Kelola daftar warga banjar',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const MemberFormScreen(),
                                  ),
                                );
                              },
                              borderRadius:
                                  BorderRadius.circular(AppRadius.pill),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add_rounded,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _MemberCountCard(
                                label: 'Total Anggota',
                                count: allMembers.length,
                                dark: false,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _MemberCountCard(
                                label: 'Anggota Aktif',
                                count: activeCount,
                                dark: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        AppSearchField(
                          controller: _searchController,
                          hintText: 'Cari nama anggota...',
                          onChanged: (val) => setState(() => _query = val),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChipItem(
                                label: 'Semua',
                                selected: _filter == _MemberFilter.all,
                                onTap: () =>
                                    setState(() => _filter = _MemberFilter.all),
                              ),
                              const SizedBox(width: 8),
                              _FilterChipItem(
                                label: 'Aktif',
                                selected: _filter == _MemberFilter.active,
                                onTap: () => setState(
                                  () => _filter = _MemberFilter.active,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _FilterChipItem(
                                label: 'Tidak Aktif',
                                selected: _filter == _MemberFilter.inactive,
                                onTap: () => setState(
                                  () => _filter = _MemberFilter.inactive,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (allMembers.isEmpty)
                          EmptyStateView(
                            icon: Icons.groups_outlined,
                            title: 'Belum ada anggota',
                            message:
                                'Tambahkan data anggota banjar pertama Anda untuk mulai mencatat iuran.',
                            actionLabel: 'Tambah Anggota',
                            onAction: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const MemberFormScreen(),
                                ),
                              );
                            },
                          )
                        else if (filtered.isEmpty)
                          EmptyStateView(
                            icon: Icons.person_search_outlined,
                            message: 'Anggota tidak ditemukan',
                            actionLabel:
                                _query.isNotEmpty ? 'Hapus Pencarian' : null,
                            onAction: _query.isNotEmpty
                                ? () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  }
                                : null,
                          )
                        else
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, idx) {
                              final member = filtered[idx];
                              return MemberListTile(
                                member: member,
                                highlightAvatar: idx == 0 && member.isActive,
                                statusSubtitle:
                                    _subtitleForMember(provider, member),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => MemberDetailScreen(
                                        memberId: member.id!,
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _MemberCountCard extends StatelessWidget {
  final String label;
  final int count;
  final bool dark;

  const _MemberCountCard({
    required this.label,
    required this.count,
    required this.dark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        color: dark ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: dark ? const Color(0xFFB5B5BE) : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: dark ? Colors.white : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
