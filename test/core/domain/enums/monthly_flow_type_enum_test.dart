import 'package:flutter_test/flutter_test.dart';
import 'package:ithring_vest/core/domain/enums/monthly_flow_type_enum.dart';

void main() {
  group( 'MonthlyFlowTypeEnum', () {
    test( 'should list revenues, expenses and investments', () {
      // Act / Assert
      expect(MonthlyFlowTypeEnum.values.map((value) => value.name), ["revenues", "expenses", "investments"]);
    } );
  } );
}
