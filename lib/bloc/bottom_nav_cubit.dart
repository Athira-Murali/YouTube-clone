import 'package:flutter_bloc/flutter_bloc.dart';

import '../view/home/app_tab.dart';

class BottomNavCubit extends Cubit<AppTab> {
  BottomNavCubit({AppTab initialTab = AppTab.home}) : super(initialTab);

  void select(AppTab tab) {
    if (state != tab) emit(tab);
  }
}
