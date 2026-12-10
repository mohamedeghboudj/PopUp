import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import 'requests_view.dart';

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MarketplaceCubit, List<RentalRequest>>(
        builder: (context, requests) => RequestsView(requests: requests),
      );
}
