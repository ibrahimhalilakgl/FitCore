// P-8.7 – S25 Öğrencilerim ekranı
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/router/route_names.dart';
import '../../core/theme/spacing.dart';
import '../../core/utils/date_utils.dart';
import '../../core/utils/slot_utils.dart';
import '../../models/trainer_client.dart';
import '../../providers/appointment/client_providers.dart';
import '../../widgets/async_value_view.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/search_field.dart';
import '../../widgets/user_avatar.dart';

class ClientsScreen extends ConsumerStatefulWidget {
  const ClientsScreen({super.key});

  @override
  ConsumerState<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends ConsumerState<ClientsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final clients = ref
        .watch(myClientsProvider)
        .whenData((all) => TrainerFilters.clients(all, search: _search));
    return Scaffold(
      appBar: AppBar(title: Text(Routes.trainerClients.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(Spacing.screen),
              child: SearchField(
                hintText: 'Öğrenci adına göre ara',
                onChanged: (value) => setState(() => _search = value),
              ),
            ),
            Expanded(
              child: AsyncValueView<List<TrainerClient>>(
                value: clients,
                onRetry: () => ref.invalidate(myClientsProvider),
                isEmpty: (items) => items.isEmpty,
                empty: _search.isEmpty
                    ? const EmptyState(
                        icon: Icons.groups_outlined,
                        title: 'Henüz öğrenciniz yok',
                        description:
                            'Bir üyenin randevusunu onayladığınızda o üye '
                            'öğrenciniz olur.',
                      )
                    : const EmptyState(
                        icon: Icons.search_off,
                        title: AppStrings.noSearchResults,
                      ),
                builder: (items) => ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final client = items[index];
                    return ListTile(
                      leading: UserAvatar(name: client.memberName),
                      title: Text(
                        client.memberName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        'Başlangıç: ${AppDateUtils.date(client.startedAt)}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(
                        Routes.trainerClientDetail.location({
                          'memberId': client.memberId,
                        }),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
