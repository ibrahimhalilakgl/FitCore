// P-5.3 – S11 Salon listesi ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/theme/theme_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/gym_rules.dart';
import '../../models/gym.dart';
import '../../providers/gym/gym_list_controller.dart';
import '../../widgets/app_dropdown.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/search_field.dart';

class GymListScreen extends ConsumerStatefulWidget {
  const GymListScreen({super.key});

  /// Şehir süzgecinde "tüm şehirler" seçeneği.
  static const String allCities = '';

  @override
  ConsumerState<GymListScreen> createState() => _GymListScreenState();
}

class _GymListScreenState extends ConsumerState<GymListScreen> {
  String _search = '';
  String _city = GymListScreen.allCities;

  @override
  Widget build(BuildContext context) {
    final GymListFilter filter = (
      search: _search,
      city: _city == GymListScreen.allCities ? null : _city,
    );
    final gyms = ref.watch(activeGymsProvider(filter));
    final isFiltered = _search.isNotEmpty || filter.city != null;

    return Scaffold(
      appBar: AppBar(title: Text(Routes.gymList.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.screen,
                Spacing.sm,
                Spacing.screen,
                Spacing.sm,
              ),
              child: Column(
                children: [
                  SearchField(
                    hintText: 'Salon adına göre ara',
                    onChanged: (value) => setState(() => _search = value),
                  ),
                  const SizedBox(height: Spacing.sm),
                  AppDropdown<String>(
                    label: 'Şehir',
                    value: _city,
                    items: {
                      GymListScreen.allCities: 'Tüm şehirler',
                      for (final city in AppConstants.cities) city: city,
                    },
                    onChanged: (value) => setState(
                      () => _city = value ?? GymListScreen.allCities,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AsyncValueView<List<Gym>>(
                value: gyms,
                onRetry: () => ref.invalidate(activeGymsProvider(filter)),
                isEmpty: (items) => items.isEmpty,
                empty: EmptyState(
                  icon: Icons.store_outlined,
                  title: isFiltered
                      ? AppStrings.noSearchResults
                      : 'Henüz kayıtlı salon yok',
                ),
                builder: (items) => ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) => _GymTile(gym: items[index]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GymTile extends StatelessWidget {
  const _GymTile({required this.gym});

  final Gym gym;

  @override
  Widget build(BuildContext context) {
    // Baş harf avatarı salonun kendi tema rengindedir.
    final color = ThemeColors.fromHex(gym.themeColor);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        child: Text(Formatters.initials(gym.name)),
      ),
      title: Text(gym.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${gym.city} • ${GymHours.todayText(gym.workingHours, DateTime.now())}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(Routes.gymDetail.location({'gymId': gym.id})),
    );
  }
}
